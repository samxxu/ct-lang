# 对《内置容器的两项能力缺口》提案的评估

> 评估对象：`ct-json` 仓 `docs/proposals/2026-11-30-ct-lang-aggregate-containers.md`（提出方仓内提案，本仓不复制该文件）。
> 核对基线：本仓 `main`（v1.2.0，`bfa16b91`，C16 S1a 已 verified）。
> 方法：用已安装 `ct v1.2.0` 实跑提案夹具 + 追加对照；读 `lib/core` 与 `selfhost/ct-ast` 定位根因；
> 用临时 `CT_CORE_DIR` 副本做 2 行探针验证“最小修复面”；ASan 验证漏报的内存安全后果。不改源码。
> 结论先行：**A 成立且比提案描述更严重（只要写出 `Vec<Node>` / `Map<K,Node>` 就编译失败，
> 与 `push` / 返回 / 调用点无关）；B 不成立（`Map.entry(i)` 已存在且是 O(1)），真正缺的是文档与
> 可发现性**。同一守卫还有反向漏洞：`N b = a;` 声明初始化绕过硬错，ASan 实测 use-after-free。
> 处置：A + 反向漏洞并作 **LANG-36**（P1，**v1.2.0 tag 前**，所有者 2026-11-30 裁定为原欠账）；
> B 转 **DOC-117**（P2，已 `verified`）。
> 提案作者无需改稿；编号与排期由本仓决定。

## 1 A 项复核（聚合体元素）

### 1.1 提案断言全部复现

| 夹具 | 提案断言 | 本仓实跑（`ct build`） |
| --- | --- | --- |
| `Vec<String>` + `push` | 通过 | `rc=0` |
| `Vec<Node>` + `push(n)` | 失败 | `error: whole-struct assignment would shallow-copy its owning String field…` |
| `Vec<Node>` + `push(make())` | 失败 | 同一诊断 |
| `Map<String, Node>` + `put` | 失败 | 同一诊断 |
| `Map<String,int>` + `at(0)` | 失败（形参是键） | `error: argument 1: expected 'struct Str', got 'int'` |
| `Vec<Node *>` | 通过 | `rc=0` |

### 1.2 比提案更准确的定位

追加对照（提案未做）：

| 对照 | 结果 |
| --- | --- |
| `Vec<Plain>`（无 owning 字段的 struct） | `rc=0` |
| `Vec<Option<String>>` | **失败**（内置 Option 也中招） |
| `Map<int, String>`（句柄作值） | `rc=0` |
| **只声明不调用**：`Vec<Node> v = {}; return v.len();` | **失败**，诊断点在 `lib/core/Vec.h.ct:230` |
| **只声明不调用**：`Map<String, Node> m = {};` | **失败**，诊断点在同单元 `Map.from` 的 `old = e[hit].value;` |
| `Node n = make();`（不经容器） | `rc=0`（README“函数调用视为移交”成立） |

结论：失败不在 `push` / `put` 的调用点，也不在“返回再 push”。**泛型实例化会把容器全部方法体
一起发射**，其中两处“整结构赋值语句”触发守卫，于是任何 `Vec<T>` / `Map<K,T>`（T 为含 owning
字段的聚合体）在声明时即失败。提案 §1A 的括号说明（“失败点在容器内部”）是对的。

### 1.3 根因

- 守卫：[`sb_struct_assign_check`](../../selfhost/ct-ast/backend/emit/EmitWriters.h.ct)（`EmitExpr.h.ct:6052-6073`）按**语法形状**判定：
  `N_ASSIGN` + 左值 `N_VAR` + 类型是“含 owning 字段的 struct” + 右值是 place（`VAR` / `MEMBER` /
  `INDEX` / `DEREF` …）→ 硬错。它不区分“用户别名拷贝”与“容器把元素搬进存储”。
- 命中的两处语句：[`Vec.h.ct:230`](../../lib/core/Vec.h.ct)（`pop` 的 `z = d[self->h->len];`）
  与同单元 `Map.from` 的 `old = e[hit].value;`。
- 与既定口径冲突：[SH-102](../../issues/selfhost/sh102-p80-auto-retain-not-implemented.md#L500-L513) 明确
  “泛型实例里 `T` 位置的局部只按容器 glue 的显式协议处理”；元素 glue 也确实生成了
  `<Inst>__elem_retain` / `__elem_release`（`EmitShell.h.ct:1406-1439`），
  所以“聚合体作元素”是**设计内能力**，当前是守卫误报。
- 影响既有承诺：[LANG-28](../../issues/lang/lang-28-json-tree-b.md) 的验收第 1 条要求“递归 `Vec<JsonNode>` /
  `Map<String,JsonNode>` 生成 C 可编译”，当前不满足。

### 1.4 最小修复面（探针，不是实现建议）

把 `lib/core` 复制到临时目录，只把上述两条赋值改成 `memcpy` 后：

| 用例 | `CT_CORE_DIR=/tmp/core2` 结果 |
| --- | --- |
| `Vec<Node>` 仅声明 | `rc=0` |
| `Vec<Node>.push(n)` | `rc=0` |
| `Vec<Node>.push(make())` | `rc=0` |
| `Map<String, Node>.put` | `rc=0` |

即 `Node_retain` / `Node_release` 等 glue 都已存在，**唯一阻断是两条被守卫的赋值语句**。
但库内 `memcpy` 只是绕过守卫的形状判定，不解决“用户泛型 + 声明初始化”同一族问题；候选方向
（REQ 不裁定，交 DEV/ARCH）：①按 SH-102 口径，对“泛型参数类型局部”在实例体内豁免守卫；
②提供显式 move 原语供容器/库使用；③仅内置层豁免。三者都要避免把“用户别名拷贝”误放行。

## 2 A 项的反向漏洞（提案未提，同族）

守卫只看**赋值语句**。声明初始化形式未覆盖：

```ct
struct N { String s; }
int main(void) {
    N a = {};
    a.s = str_dup("x");
    N b = a;          /* 无诊断，生成 C 是 struct N b = a; 浅拷贝 */
    b.s.release();
    a.s.release();    /* 第二次 release */
    return 0;
}
```

- `ct build`：`rc=0`；
- 发射 C：`struct N a…; struct N b = a;`，无 `retain`；
- ASan：`heap-use-after-free … in String_release`（第二次 release 读已释放的 8 字节头）。

即“该拒的没拒、该放的没放”是同一形状判定的一对缺口；修 A 时若只做豁免，会把这条漏洞留在原地，
必须同时把初始化形式纳入判定（或给出显式 move 语法，让“搬移”与“别名”可区分）。

## 3 B 项复核（Map 按下标）

**提案的前提不成立：入口已存在。**

- [`Vec.h.ct:684`](../../lib/core/Vec.h.ct)：`pub MapEntry<K,V> entry(int i)`，按插入序返回第 i 个
  条目，越界返回零条目，O(1)。
- [spec §4.52.1 内置容器方法速查](../language-spec.md#4521-内置容器方法速查) 已列
  `entry(int) -> MapEntry<K,V>`。
- 实测 `Map<String,int> m; m.entry(1).value` 输出正确值；容器随后被释放时，编译器按借用视图
  拒绝对 `entry` 结果的继续使用（`a borrowed view is invalidated by a later mutation of its
  container`），所有权边界是明确的。
- `at(K)` 是**键**入口，提案拿 `at(0)` 当索引用，是命名误导的真实来源。

所以 B 不是能力缺口，是**文档/可发现性缺口**：`lib/core/README.md` 的
[§取用契约](../../lib/core/README.md#L162-L167) 只列 `get` / `at` / `has`，`entry` 只在 `foreach`
一句里出现；没有一处说明“按位置取条目 = `entry(i)`、O(1)、返回借用视图、容器变更即失效”。
照提案加新 API 会与既有 `entry` 重复。

## 4 附带观察（不属本提案，单独登记）

`Vec<String>.push(str_dup("x"))` 与 `Vec<Node>.push(make())` 在容器 `release` 后各余 1 个 live
String（`ct_str_live_count()`：1）。后者不是聚合体特有：临时句柄实参同样泄漏。属“临时 owning
实参在调用后未释放”的既有行为，与 A 的编译阻断分开计，不并入 LANG-36 的判据（仅要求“不新增泄漏”）。

## 5 结论与处置

| 项 | 判定 | 处置 |
| --- | --- | --- |
| A 聚合体元素 | **成立，P1**；比提案描述更广（声明即失败、`Vec<Option<String>>` 中招、阻断 LANG-28 验收） | [LANG-36](../../issues/lang/lang-36-owning-aggregate-container-elements.md)，**v1.2.0 tag 前** |
| A′ 声明初始化漏报 | **成立，P1**（ASan use-after-free） | 并入 LANG-36 第二半判据 |
| B Map 按下标 | **不成立**（`entry(i)` 已存在） | [DOC-117](../../issues/docs/doc-117-map-entry-by-index-docs.md)，已 `verified` |
| 临时实参泄漏 | 既有、非本提案 | 观察项，暂不立卡 |

排期口径（所有者 2026-11-30 裁定）：**LANG-36 进 v1.2.0，tag 前完成**——“这本来就是原先的欠账”
（SH-102 / LANG-28 的支持面）。顺序：S1 → S2 → S3 → 8 门 + seed + goldens → `p85`/`p88` 重钉 →
**dist 重出（D1 重开，现有 `cebf79e9…` 作废）** → 所有者手工 tag（D3）。DOC-117 已在 v1.2.0
批次内 `verified`，不再另排。
