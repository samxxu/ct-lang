# LANG-36 · 含 owning 字段的聚合体不能作 `Vec` / `Map` 元素

| 项 | 值 |
| --- | --- |
| 模块 | lang / selfhost（整结构赋值守卫、泛型实例发射）+ `lib/core`（`Vec` / `Map` 内部搬移） |
| 定性 | 缺陷（守卫误报阻断合法实例化 + 守卫漏报造成内存不安全） |
| 严重度 | **High**（阻断“AST / JSON 树 / 配置树 + owning 字符串”这一整类用法；漏报侧 ASan 实测 UAF） |
| 锚点 | 2026-11-30（跨项目提案 `ct-json` `docs/proposals/2026-11-30-ct-lang-aggregate-containers.md`） |
| 依据 | [提案评估](../../docs/reviews/2026-11-30-aggregate-containers-proposal-eval.md)（本仓独立复现 + ASan）；[SH-102](../selfhost/sh102-p80-auto-retain-not-implemented.md) 的“泛型实例里 `T` 位置局部按容器 glue 协议处理” |
| 状态 | open |
| 负责人 | ARCH（定 move 口径）→ DEV（实现）→ REV（复核） |
| 交付窗口 | **v1.2.0（tag 前）**——所有者 2026-11-30 裁定：“不要排期到 1.3，在 1.2 中完成。这本来就是原先的欠账。” 落地代价：编译器 / seed 重生成、8 门 + seed + goldens、`p85` / `p88` 重钉、dist 重出（D1 重新打开） |
| 关联 | [LANG-28](lang-28-json-tree-b.md) 验收第 1 条（`Vec<JsonNode>` / `Map<String,JsonNode>` 可编译）当前不满足；`D-013` / `D-015` 的所有权口径不改 |

## 1 问题（两半同源）

### 1.1 误报：`Vec<T>` / `Map<K,T>` 只要 T 含 owning 字段就无法实例化

- 仅声明即失败：`Vec<Node> v = {};` / `Map<String, Node> m = {};`（`Node` 含 `String` 字段）
  报 `whole-struct assignment would shallow-copy its owning String field…`；
- 诊断点不在调用点：`lib/core/Vec.h.ct:230` 的 `z = d[self->h->len];`（`Vec.pop`）与同单元
  `Map.from` 的 `old = e[hit].value;`；
- 泛型实例化发射整个方法体，因此 `push` / `put` / 返回临时量都与失败无关；
- 对照：`Vec<Plain>`（无 owning 字段）、`Map<int, String>`、`Vec<Node *>` 均通过；
  `Vec<Option<String>>` 同样失败。

### 1.2 漏报：声明初始化绕过硬错，ASan 实测 use-after-free

```ct
struct N { String s; }
int main(void) {
    N a = {};  a.s = str_dup("x");
    N b = a;            /* 无诊断；发射 C: struct N b = a; 浅拷贝 */
    b.s.release();
    a.s.release();      /* 二次 release */
    return 0;
}
```

`ct build` `rc=0`；生成的 C 没有 `retain`；`-fsanitize=address` 报
`heap-use-after-free … in String_release`。同一守卫只覆盖 `N_ASSIGN`，
`N b = a;`（声明初始化）不在判定内。

### 1.3 口径依据

- [SH-102](../selfhost/sh102-p80-auto-retain-not-implemented.md)：“泛型实例里 `T` 位置的局部只按容器 glue 的
  显式协议处理”——容器内部搬移不应命中用户别名守卫；
- 元素 glue 已存在：`<Inst>__elem_retain` / `__elem_release`（`EmitShell.h.ct:1406-1439`），
  `Node_retain` / `Node_release` 也由编译器生成；
- 探针：把 `lib/core` 复制到临时目录，仅将上述两条赋值改为 `memcpy`，四个失败用例全部 `rc=0`，
  说明唯一阻断就是这两条被守卫的语句（**不是**实现建议）。

## 2 要求

### S1 误报侧

让 `Vec<T>` / `Map<K,V>` 在 T/V 是“含 owning 字段的聚合体”（struct / 内置 `Option` / ADT payload）
时可实例化并可用，至少覆盖 `push` / `pop` / `set` / `get` / `at` / `foreach` / `put` / `remove` /
`entry`。实现方向交 ARCH/DEV 裁定，候选：

1. 按 SH-102 口径，在泛型实例体内对“类型为泛型参数（`T` / `K` / `V`）的局部”豁免守卫；
2. 提供显式 move 原语（编译器内建或 `lib/core` 私有协议），容器内部只走它；
3. 仅对内置层来源的单元豁免（窄，但用户泛型仍受阻，需在文档写明边界）。

禁止把“用户显式别名拷贝”一并放行（S2 的判据必须同时成立）。

### S2 漏报侧

`N b = a;`（声明初始化，右值为 place）**要么**按 `N_ASSIGN` 同样硬错，**要么**给出显式、
文档化的搬移语法并明确“源失效”；无论哪种，必须有 ASan 用例证明不再 UAF。新增诊断码需同批登记
`docs/diagnostics/codes.md`。

### S3 测试与文档

- 夹具：`Vec<Node>` / `Map<String,Node>` 的声明、插入、取值、删除、遍历；`Vec<Option<String>>`；
  收尾释放后 `ct_str_live_count()` 不高于基线（**不新增泄漏**；既有“临时 owning 实参泄漏”另计，见评估 §4）；
- ASan 覆盖 S2 的正/负两侧；
- 回归 LANG-28 验收第 1 条（递归 `Vec<JsonNode>` / `Map<String,JsonNode>` 生成 C 可编译）；
- 文档：spec §4.52.1 / §4.70 明确“聚合体元素”的支持面与 move 边界；`lib/core/README` 同步；
  错误文案改为可执行的指引（当前 “use an explicit protocol” 在库内无法执行）；
- 编译器改动需重生成 `bootstrap/` 并重钉 `p85` / `p88` pin 与 `emitted_after`。

## 3 不做

- 不改用户可见的别名规则（`b = a` 仍硬错）；
- 不支持 `own` / `borrow` 进容器（既有硬错保留）；
- 不引入 GC / 跨过程生命周期分析；
- 不顺手解决“临时 owning 实参不释放”的既有泄漏（另立）。

## 4 判据

| # | 判据 |
| --- | --- |
| J1 | `Vec<Node> v = {};` 与 `Map<String, Node> m = {};`（`Node { int; String; }`）在 `ct build` / `ct compile` 均 `rc=0` |
| J2 | `push(n)`、`push(make())`、`pop()`、`set(0,n)`、`get(0)` / `at(0)`、`foreach` 的取值逐字节正确；`Map.put` / `get` / `remove` / `entry` 同理 |
| J3 | `Vec<Option<String>>` 可实例化并通过 J2 的等价子集 |
| J4 | 上述流程结束并 `release()` 容器后 `ct_str_live_count()` 与基线相同（不新增泄漏） |
| J5 | `N b = a;` 要么硬错（含新诊断码登记），要么按文档化 move 语法通过；`-fsanitize=address` 下无 UAF |
| J6 | 用户别名 `b = a` 仍硬错，且诊断文案可执行（不再是库内无法满足的 “explicit protocol”） |
| J7 | LANG-28 验收第 1 条的递归 `Vec<JsonNode>` / `Map<String,JsonNode>` 探针可编译 |
| J8 | 门禁：`check-all` 8 门、`check-ast` 0 failed + fixpoint、`check-seed` 两轮、goldens 25/25、`check-warnings` 0、`check-docs` + `--selftest`、`p85` / `p88` pin 与 `emitted_after` 同批重钉 |

## 5 关联

- 提案评估：[2026-11-30-aggregate-containers-proposal-eval.md](../../docs/reviews/2026-11-30-aggregate-containers-proposal-eval.md)；
- 口径：[SH-102](../selfhost/sh102-p80-auto-retain-not-implemented.md)、`D-013`、`D-015`；
- 阻断面：[LANG-28](lang-28-json-tree-b.md)；
- 文档侧：[DOC-117](../docs/doc-117-map-entry-by-index-docs.md)（`Map.entry(i)` 的公开说明，已 `verified`）。

## 6 窗口与顺序（v1.2.0 tag 前）

`S1 误报` → `S2 漏报` → `S3 夹具/文档` → 全门禁（J8）→ **重出 dist（D1 重开）** → 所有者手工 tag（D3）。

- 本卡落地会改 `lib/core`（若选库内方案）或编译器（若选守卫方案），两种都会使现有 dist
  `cebf79e9…` 失效，D1 必须在本卡之后再跑一次；
- 若采用编译器方案，`bootstrap/` 与 `p85` / `p88` pin 必须同批重生成，收口口径沿用 LANG-35 §7.6；
- 本卡不改 v1.2.0 版本号、不改 D-013 / D-015、不改用户别名硬错。
