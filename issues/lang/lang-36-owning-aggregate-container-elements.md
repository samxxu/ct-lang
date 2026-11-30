# LANG-36 · 含 owning 字段的聚合体不能作 `Vec` / `Map` 元素

| 项 | 值 |
| --- | --- |
| 模块 | lang / selfhost（整结构赋值守卫、泛型实例发射）+ `lib/core`（`Vec` / `Map` 内部搬移） |
| 定性 | 缺陷（守卫误报阻断合法实例化 + 守卫漏报造成内存不安全） |
| 严重度 | **High**（阻断“AST / JSON 树 / 配置树 + owning 字符串”这一整类用法；漏报侧 ASan 实测 UAF） |
| 锚点 | 2026-11-30（跨项目提案 `ct-json` `docs/proposals/2026-11-30-ct-lang-aggregate-containers.md`） |
| 依据 | [提案评估](../../docs/reviews/2026-11-30-aggregate-containers-proposal-eval.md)（本仓独立复现 + ASan）；[SH-102](../selfhost/sh102-p80-auto-retain-not-implemented.md) 的“泛型实例里 `T` 位置局部按容器 glue 协议处理” |
| 状态 | verified |
| 负责人 | ARCH（定 move 口径）→ DEV（实现）→ REV（复核） |
| 交付窗口 | **v1.2.0（tag 前）**——所有者 2026-11-30 裁定：“不要排期到 1.3，在 1.2 中完成。这本来就是原先的欠账。” 落地代价：编译器 / seed 重生成、8 门 + seed + goldens、`p85` / `p88` 重钉、dist 重出（D1 重新打开） |
| 关联 | [LANG-28](lang-28-json-tree-b.md) 验收第 1 条（`Vec<JsonNode>` / `Map<String,JsonNode>` 可编译）当前不满足；`D-013` / `D-015` 的所有权口径不改 |
| 处置证据 | DEV 2026-11-30（起点 `47593381`），**sha 全部为最终 HEAD `d792428f` 的祖先**（刷新前后 `git patch-id --stable` 逐对相同，见 §8.2 O1）：S1 红 `b19043e8` → 绿 `d2832660`；S2 红 `27c67c7c` → 绿 `c8e69db0`；探针隔离 `cb5d5beb`；S1b 红 `809f34c2` → 绿 `75014940`；S1c 红 `6a044523` → 绿 `06b6150c`；S3 夹具 `4a1d66ce`；F1（REV 打回）红 `c5ce8b55` → 绿 `00897dc0`（父 `a431b85b`）；F2（REV 二轮）红 `d948149f` → 绿 `85e4ecd6`（父 `97ded610`）；F3（REV3 阻断）红 `5d103425` → 绿 `ed4ffd65`（父 `06e11642`）；F4（REV3 残留）红 `0009f62b` → 绿 `0563ae6b`（父 `ed4ffd65`）；复核报告 [2026-11-30-lang36-rev5.md](../../docs/reviews/2026-11-30-lang36-rev5.md)（REV，非作者，`d792428f`：**F3 / F4 verified，S1–S3 verified，J1–J8 通过，LANG-36 可 `verified`**）；门禁 `check-all: OK (8 hard gates green)`、`check-ast 1803 passed, 0 failed, 6 skipped`、3 轮 fixpoint、`check-seed` 两轮、goldens 25/25、warnings 630/0、docs 48 码 + selftest 16、`g1` / `g6` / `g8` 全 OK（末行见 §8.1）；EDITOR 签收 2026-11-30（非作者，只落状态与证据，§8.3）；逐片证据见 §7、§7.7–§7.10 |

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

## 7 处置（DEV，2026-11-30；S1 → S2 → S3，v1.2.0 tag 前）

### 7.1 提交表（`issue/lang36`，起点 `47593381`）

| 片 | 红证提交 | 实现提交 | 交付 |
| --- | --- | --- | --- |
| S1 误报 | `b19043e8` `test(ct-ast): LANG-36 S1 红` | `d2832660` `fix(ct-ast): LANG-36 S1 …` | 守卫豁免（仅内置 Vec/Map 的 `T`/`K`/`V` 位置）+ 字段级元素 glue + 嵌套实例布局；`bootstrap/` 与 p88 pin 同批 |
| S2 漏报 | `27c67c7c` `test(ct-ast): LANG-36 S2 红` | `c8e69db0` `fix(ct-ast): LANG-36 S2 …` | 声明初始化硬错 + `E-LANG-001` 登记 + 可执行文案；`bootstrap/` 与 p88 pin 同批 |
| S1b 嵌套实例 | `809f34c2` `test(ct-ast): LANG-36 S1b 红` | `75014940` `fix(ct-ast): LANG-36 S1b …` | 同模板单元内的嵌套实例元素归属（`Vec<Vec<Node>>`）；`bootstrap/` 与 p88 pin 同批 |
| S1c ADT 元素 | `6a044523` `test(ct-ast): LANG-36 S1c 红` | `06b6150c` `fix(ct-ast): LANG-36 S1c …` | 非泛型 ADT 元素的实例归属；`ct build` 支持 `Vec<JsonNode>` / `Map<String,JsonNode>` |
| S3 夹具/文档 | —（探针在 S1/S2 提交内） | `e411903d` + 本提交；`4a1d66ce` 补泛型 ADT 夹具 | spec §4.52.1 / §4.70、`lib/core/README` 中英、本处置段；探针基础设施 `cb5d5beb` |
| F3 容器 body 作用域 | `5d103425` `test(ct-ast): LANG-36 F3 红` | `ed4ffd65` `fix(ct-ast): LANG-36 F3 …` | `Emitter.cbody` 作用域标志 + `impl_emit_method` 保存 / 恢复 ginst、`emit_unit_body` 入口清零；7 负例 + 1 正例；`bootstrap/` 与 p88 pin 同批 |
| F4 条件 / 逗号右值 | `0009f62b` `test(ct-ast): LANG-36 F4 红` | `0563ae6b` `fix(ct-ast): LANG-36 F4 …` | AST `sb_rhs_place` / `sb_ret_place_unsafe` + LIR `lw_tir_rhs_place`；4 负例 + 1 正例；`bootstrap/` 与 p88 pin 同批 |

### 7.2 S1 误报：红 → 绿

红证 baseline `47593381`（S1 实现前）：

```console
$ bash test/ast/lang36_s1.sh <baseline ct-ast>
FAIL lang36-s1: vec_node build
FAIL lang36-s1: map_node build
FAIL lang36-s1: vec_opt_str build
FAIL lang36-s1: vec_node compile
FAIL lang36-s1: map_node compile
FAIL lang36-s1: vec_opt_str compile
  ok    lang36/json_tree compile
  ok    lang36/json_tree.c compiles
lang36_s1: 2 passed, 6 failed          # exit 1
```

失败原文：`error: whole-struct assignment would shallow-copy its owning String
field; assign the field individually or use an explicit protocol`，位置落在
`lib/core/Vec.h.ct` 的 `z = d[self->h->len];`（与 `Map.from` 的
`old = e[hit].value;`）。

实现（与 §2 S1 候选 1 / SH-102 一致）：

- `sb_struct_assign_check` 只对**内置 `Vec` / `Map` 实例体内**的 `T` / `K` / `V`
  位置局部豁免（`sb_container_glue_body` 看实例名 `Vec_*` / `Map_*`）；用户泛型
  实例与具体类型别名不放行。
- **关键补充（与 §1.3 的假设不同）**：实测 plain struct 没有自动生成的
  `Node_retain` / `Node_release`；`elem_has_life` 只认用户声明的
  `retain`/`release` 对或 ADT/容器/String 协议。只豁免守卫会让 push/pop 变成
  **静默浅拷贝**（比现状更危险），所以同时让编译器按字段生成元素胶水：
  `elem_type_owns` / `elem_field_owns` 判定，`elem_emit_life_at` 递归发射
  逐字段 retain / release（`String`、按值容器、`Box`、owning ADT、嵌套聚合体）；
  元素自带协议时仍绑定用户的那一对。
- `Option<String>` 这类嵌套实例作元素时，`inst_arg_foreign` 让容器实例随命名
  单元发射，`ct build` 不再对不完整类型发射函数体。S1b 补上同一模板单元内的
  同类情形（`Vec<Vec<Node>>`：外层与内层都是 `Vec_*`，但内层实例由命名单元
  发射），并把 `inst_arg_foreign` 提前到同单元早退之前。S1c 再把非泛型 ADT
  元素（`Vec<JsonNode>` / `Map<String,JsonNode>`）的实例体按 ADT 声明单元归属，
  build 模式与 compile 模式一致。

绿证（S1 实现后）：

```console
$ bash test/ast/lang36_s1.sh <new ct-ast>
  ok    lang36/vec_node build
  ok    lang36/map_node build
  ok    lang36/vec_opt_str build
  ok    lang36/vec_node compile
  ok    lang36/map_node compile
  ok    lang36/vec_opt_str compile
  ok    lang36/vec_nested build
  ok    lang36/vec_nested compile
  ok    lang36/json_tree build
  ok    lang36/json_tree compile
  ok    lang36/json_tree.c compiles
  ok    lang36/vec_gadt build
  ok    lang36/vec_gadt compile
lang36_s1: 13 passed, 0 failed
```

S1b 红证（`809f34c2`，实现前；原文误引记录该红证的 docs 提交 `e411903d`，见 §8.2 O1）：`FAIL lang36-s1: vec_nested build`，
`lib/core/Vec.h.ct:37:50: error: subscript of pointer to incomplete type
'struct Vec_Node'`，9 passed / 1 failed。S1c 红证（`6a044523`，实现前；原文误引记录提交 `07ecd0c7`，同 O1）：
`FAIL lang36-s1: json_tree build`（`-Wvisibility` + conflicting types
`Vec_JsonNode_from`），10 passed / 1 failed。

夹具逐条对应 J1–J4/J7：`Vec<Node>` / `Map<String,Node>` 的声明、`push`（含
`push(make())`）、`pop`、`set`、`get` / `at`、`foreach`、`put` / `get` /
`remove` / `entry` 取值逐字节正确；`release()` 后 `ct_str_live_count()` 回到
基线（`live=0`，含 `Vec<Option<String>>`）；递归
`Vec<JsonNode>` / `Map<String,JsonNode>` 的生成 C 通过 `cc -c`。

### 7.3 S2 漏报：红 → 绿

红证 baseline `d2832660`（S2 实现前）：

```console
$ bash test/ast/lang36_s2.sh <ct>
FAIL lang36-s2: decl_copy (declaration initialiser)
FAIL lang36-s2: assign_copy (explicit alias assignment)
FAIL lang36-s2: assign_copy text
FAIL lang36-s2: generic_alias (concrete alias inside a user generic)
  ok    lang36/decl_ok is ASan-clean
lang36_s2: 1 passed, 4 failed          # exit 1
```

`decl_copy.ct` 在基线编译器的 ASan 产物上实测：

```
ERROR: AddressSanitizer: heap-use-after-free ... READ of size 4
    #0 ... in String_release String.h.ct:224
    #1 ... in main decl_copy.ct:21
freed by thread T0 here:
    #1 ... in String_release String.h.ct:230
    #2 ... in main decl_copy.ct:20
```

实现（§2 S2 的“硬错”分支，改动最小）：

- 新增 `sb_struct_decl_check`：声明初始化 `N b = a;` 与 `N_ASSIGN` 同一判定，
  并覆盖 `for` 初始化器的每个 declarator；同一豁免边界（仅内置 Vec/Map 的
  类型参数位置）。
- 新诊断码 `E-LANG-001`，同批登记 `docs/diagnostics/codes.md` /
  `codes.en.md`，`Diag.h.ct` 把赋值与声明两种文案映射到同一码。
- 文案可执行：赋值为
  `whole-struct assignment would shallow-copy its owning String field; copy each
  owning field explicitly (for example dst.s = src.s.copy())`；声明为
  `whole-struct declaration initialiser would shallow-copy …`。不再出现
  “explicit protocol”。

绿证：

```console
$ bash test/ast/lang36_s2.sh <new ct-ast>
  ok    lang36/decl_copy rejected
  ok    lang36/assign_copy rejected
  ok    lang36/alias text is executable
  ok    lang36/generic_alias rejected
  ok    lang36/decl_ok is ASan-clean
lang36_s2: 5 passed, 0 failed
```

`decl_ok.ct` 走“调用结果初始化 + `a.s.copy()` 逐字段复制”，ASan 无报告；
`b = a` 与用户泛型里的具体别名仍硬错，满足 J5 / J6 与 §3“不改用户别名规则”。

### 7.4 S3 夹具与文档

- 夹具：`test/ast/lang36/` 8 个（`vec_node` / `map_node` / `vec_opt_str` /
  `json_tree` / `decl_copy` / `assign_copy` / `decl_ok` / `generic_alias`），
  探针 `test/ast/lang36_s1.sh`（13 checks）与 `test/ast/lang36_s2.sh`
  （5 checks）接入 `check-ast`；S3 另补 `vec_gadt`（`Vec<Opt<String>>`，
  `4a1d66ce`，实现已就绪、无行为改动）。F1 另补 4 个形参夹具，
  `lang36_s2.sh` 增至 9 checks（§7.7）。
- 文档：spec §4.52.1 增加“聚合体元素（LANG-36）”支持面与 move 边界；
  §4.70 的复制/retain 段补元素 glue 与 `E-LANG-001`；`lib/core/README` 中英
  同步“聚合体元素”与取用契约；错误文案改为可执行的逐字段复制。
- 不改 `D-013` / `D-015`，不改版本号、不打 tag（所有者 D3）。

### 7.5 门禁（最终树，2026-11-30）

| 门 | 结果 |
| --- | --- |
| `selfhost/check-all.sh` | `check-all: OK (8 hard gates green)` |
| gate 1 `test/run.sh` | 4 passed, 0 failed |
| gate 8 `check-ast.sh` | `1803 passed, 0 failed, 6 skipped`；含 `lang36/s1`、`lang36/s2` |
| 3 轮不动点 | `CT_FIXPOINT_ROUNDS=3 bash selfhost/check-ast.sh --fixpoint-only <ct>` → `fixpoint: 3 rounds byte-identical` |
| gate 9 `check-warnings.sh` | `630 ok, 0 failed` |
| gate 12 goldens | `check-goldens-ast: 25/25` |
| gate 13 seed | `check-seed: OK (73 .c + 75 .h, two rebuild rounds byte-identical, hand-edit negative red)` |
| gate 11 docs | `check-docs: OK (… 48 diagnostic code(s) …)`；`--selftest` OK（16 cases） |
| `p85` / `p88` pin | `p88_metrics: 9 passed, 0 failed`；`emitted_after` 101379 → 101618（S1）→ 101667（S2）→ 101670（S1b）→ 101684（S1c）；p85 inventory / m0 按 PH-85 快照仍绿 |
| `tools/check.sh g1` / `g6` / `g8` | 全 OK |
| 计数 | 诊断码 47 → 48；check-ast `1801 passed / 1 failed`（首跑，唯一红是夹具 eval-order lint）→ `1803 passed / 0 failed / 6 skipped`；种子 73 `.c` + 75 `.h`；p88 `emitted_after` 101379 → 101684 |

### 7.6 未覆盖与边界（登记，不阻断本卡判据）

1. 非 owning 的泛型 ADT 实例且实参全是标量时（如 `Vec<Opt<int>>`），
   `ct build` 仍受模块布局限制（实例体落在模板单元、布局在命名单元）。该形态
   在 LANG-36 前就存在，且不在本卡判据内（它没有 owning 字段，整结构守卫从未
   拦它）；本卡的 owning 聚合体（含 `Vec<Opt<String>>`、`Vec<JsonNode>`）已
   在 build 与 compile 两条路径通过。若后续需要，按“泛型 ADT 元素实例布局”
   单独立卡。
2. “临时 owning 实参在调用后不释放”是既有行为（评估 §4 已单列）；S3 的泄漏
   断言按“不新增泄漏”口径取基线，`push(make())` 只断言取值正确。
3. `Option.release()` 仍是 no-op（D34-8 的按值载荷口径，本卡不改 D-013 /
   D-015）；容器胶水按字段接管 Some 载荷的引用，容器外的源 `Option` 仍需作者
   按字段释放（与 `String` 的显式协议一致，`vec_opt_str` 夹具即此写法）。
4. 元素类型声明了自己的 `retain` / `release` 对时，容器绑定该对；元素内部的
   显式 `impl Drop` 不在字段级 glue 的覆盖内（需要时按“元素类型自带协议”写
   `retain`/`release`）。

### 7.7 S2 / F1（REV 打回）：形参 place 的整结构拷贝

| 项 | 值 |
| --- | --- |
| 红证提交 | `c5ce8b55` `test(ct-ast): LANG-36 F1 红`（父 `a431b85b`） |
| 实现提交 | `00897dc0` `fix(ct-ast): LANG-36 F1 形参 place 整结构拷贝硬错` |
| 夹具 | `param_decl_copy.ct` / `param_assign_copy.ct` / `param_for_copy.ct` / `param_ok.ct`；`lang36_s2.sh` 增 3 负 1 正，负例同时校验 `ct build` 与 `ct compile` |
| 交付 | `Lower.h.ct` 的 `lw_owning_struct_place` + 声明/赋值两处 `lw_abort`（回退 AST 守卫）；`bootstrap/` 与 p88 pin 同批 |

**根因（与 REV §4.4 的线索不同）。** 形参 place 在 AST 上是 `N_VAR`，不是
`N_RAW`；`sb_struct_decl_check` / `sb_struct_assign_check` 本身就能拦。基线
`CT_LIR=0` 下三形状都报 `E-LANG-001`：

```console
$ CT_LIR=0 <baseline ct-ast> build param_decl.ct -o /tmp/x
param_decl.ct:2:1: error: whole-struct declaration initialiser would shallow-copy … [E-LANG-001]
$ CT_LIR=0 <baseline ct-ast> build param_assign.ct -o /tmp/x
param_assign.ct:2:1: error: whole-struct assignment would shallow-copy … [E-LANG-001]
$ CT_LIR=0 <baseline ct-ast> build param_for.ct -o /tmp/x
param_for.ct:2:1: error: whole-struct declaration initialiser would shallow-copy … [E-LANG-001]
```

默认路径下这三个函数体被 LIR body seam（`ct_lir_try_body`）整段打印，不经过
AST 守卫，才是 `ct build` / `ct compile` 都 `rc=0` 的原因。`N_RAW` 只由花括号
初值（`N b = {}`，`aux=1`）/ 复合字面量 / `_Generic` 产生，整体加入 place
白名单会把 `{}` 一并放行（REV §4.4 亦有同样提醒），所以不改白名单。

**修复。** LIR 对“按值、含直接 `String` 字段的聚合体 + 右值为 place”的声明
初始化（含 `for` 初始化器）与普通赋值调用 `lw_abort`，让函数回退 AST 写者，
诊断仍由 `E-LANG-001` 唯一发射；`N b = {}` 与 `N b = make()` 不是 place，
继续留在 LIR。`lw_owning_struct_place` 复用 `lw_tir_is_place` /
`lw_struct_has_owning_field`，与 AST 的 `sb_owning_struct_type` 同口径。

**红证**（`c5ce8b55` 正文，baseline `a431b85b`）：

```console
$ bash test/ast/lang36_s2.sh <baseline ct-ast>
  ok    lang36/decl_copy rejected
  ok    lang36/assign_copy rejected
  ok    lang36/alias text is executable
  ok    lang36/generic_alias rejected
  ok    lang36/decl_ok is ASan-clean
  ok    lang36/param_ok is ASan-clean
FAIL lang36-s2: param_decl_copy (declaration initialiser from a parameter)
FAIL lang36-s2: param_assign_copy (explicit alias from a parameter)
FAIL lang36-s2: param_for_copy (for initialiser from a parameter)
lang36_s2: 6 passed, 3 failed
退出码: 1
```

基线 `param_decl_copy` 编译产物的 ASan：

```console
ERROR: AddressSanitizer: heap-use-after-free on address 0x602000000970 … READ of size 4
    #0 … in String_release pd.c:457
freed by thread T0 here:
    #1 … in String_release pd.c:463
    #2 … in f pd.c:1184
```

**绿证**（`00897dc0`）：

```console
$ bash test/ast/lang36_s2.sh <ct-seed>
  ok    lang36/decl_copy rejected
  ok    lang36/param_decl_copy rejected
  ok    lang36/assign_copy rejected
  ok    lang36/param_assign_copy rejected
  ok    lang36/param_for_copy rejected
  ok    lang36/alias text is executable
  ok    lang36/generic_alias rejected
  ok    lang36/decl_ok is ASan-clean
  ok    lang36/param_ok is ASan-clean
lang36_s2: 9 passed, 0 failed

$ bash test/ast/lang36_s1.sh <ct-seed>
  lang36_s1: 13 passed, 0 failed
```

`param_ok.ct` 同时覆盖 `N b = make()`（调用结果）、`N c = {}` / `N d = {}`
（花括号初值）与 `c.s = a.s.copy()`（逐字段复制）；`-fsanitize=address` 无
报告，`live=0`。REV 探针 `s2_param` / `s2_assign_param` / `s2_for_param` /
`s2_fn_param_block` / `s2_fn_param_named_x` / `s2_fn_param_struct_spell` /
`s2_param_afterdecl` / `s2_param_notfirst` / `s2_method_param` / `s2_ret_param`
全部改为 `rc=1` + `E-LANG-001`；`s2_for_ok` 仍 `rc=0`；`s2_vecfield`
（`Vec` 字段，REV O1）仍 `rc=0`，不在 F1 面内。

**门禁（最终树）。**

| 门 | 结果 |
| --- | --- |
| `selfhost/check-all.sh` | `check-all: OK (8 hard gates green)` |
| gate 1 `test/run.sh` | `4 passed, 0 failed` |
| gate 8 `check-ast.sh` | `1803 passed, 0 failed, 6 skipped`；含 `lang36/s1`、`lang36/s2` |
| 3 轮不动点 | `fixpoint: 3 rounds byte-identical` |
| gate 9 warnings | `630 ok, 0 failed` |
| gate 10 semantics | `OK (24 assertions)` |
| gate 11 docs | `check-docs: OK (… 48 diagnostic code(s) …)` |
| gate 12 goldens | `check-goldens-ast: 25/25` |
| gate 13 seed | `check-seed: OK (73 .c + 75 .h, two rebuild rounds byte-identical, hand-edit negative red)` |
| p88 | `p88metrics: 9 passed, 0 failed`；`emitted_after` 101684 -> 101705 |
| `test/ir/run.sh` | `OK (85 corpus byte-identical, …, selfhost=1)` |
| `g1` / `g6` / `g8` | 全 OK（`g6` 的 `open=1` 仍是本卡，DEV 不改 `status`） |

**边界。** 只覆盖“直接 `String` 字段”的聚合体（沿用既有
`sb_owning_struct_type` 口径；REV O1 的 `Vec` 字段聚合体仍不在守卫内，不属
F1）；成员 / 解引用目标与整结构 `return` 形状由 F2 覆盖（§7.8）；不改用户
别名规则，不改 `D-013` / `D-015`，不改版本号、不打 tag。

### 7.8 S2 / F2（REV 二轮）：return、赋值表达式与非局部目标

| 项 | 值 |
| --- | --- |
| 红证提交 | `d948149f` `test(ct-ast): LANG-36 F2 红`（父 `97ded610`） |
| 实现提交 | `85e4ecd6` `fix(ct-ast): LANG-36 F2 同一 owning 聚合体浅拷贝硬错` |
| 夹具 | `ret_param_copy.ct` / `ret_method_copy.ct` / `ret_global_copy.ct` / `ret_member_copy.ct` / `ret_deref_copy.ct` / `ret_static_copy.ct` / `for_assign_copy.ct` / `deref_lhs_copy.ct` / `member_lhs_copy.ct`；正例 `ret_ok.ct` / `target_ok.ct`；`lang36_s2.sh` 增至 20 checks |
| 交付 | `EmitExpr.h.ct` 的 `sb_struct_return_check` + 赋值守卫扩展与 inline/expr 调用点；`Lower.h.ct` 的 `lw_ret_unsafe_place` / `lw_container_body` / 表达式赋值守卫；`Diag.h.ct` 的 `whole-struct return` → `E-LANG-001`；形状文档与码表；`bootstrap/` 与 p88 pin 同批 |

**REV 二轮未过项（§5）。** 裸 `return a;` 的形参 / 方法返回、`for (b = a, …)`
的赋值型初始化器、`*out = a` / `h->n = a` 三个同源残留都还是 `rc=0` + ASan
`heap-use-after-free`；F1 只关了声明 / 赋值语句 / 声明式 for 初始化器。

**根因。** 三条守卫各自漏在不同 seam：

1. `return`：`em_node_ret` 的 SH-102 只对 `sb_value_type_owns` 成立（`String` /
   `U16String` / owning ADT），含 `String` 字段的按值聚合体不在这个集合里，
   于是既没有 sret / retain，也没有 `lw_own_kind` 对应的 `ret_own`；生成 C
   直接 `return a;`。局部变量返回是 move（局部不释放），但形参 / 全局 /
   static / 成员 / 解引用 / 下标 place 仍由源持有，调用方 release 即 UAF。
2. `for (b = a, …)`：`sb_struct_assign_check` 只挂在 `N_ASSIGN` **语句**
   路径；`for` 初始化器走 `em_inline_assign` / `em_expr_assign`，LIR 侧
   `TS_EXPR` 也只检查顶层语句赋值，表达式里的 `TK_ASSIGN` 漏过。
3. `*out = a` / `h->n = a`：AST 守卫把左值限定为 `N_VAR`，LIR 守卫同样只看
   `TK_NAME_LOCAL` / `TK_NAME_GLOBAL`，非局部目标整体不在判定面内。

**修复。**

- AST：`sb_struct_assign_check` 的左值扩到 `N_MEMBER` / `N_ARROW` /
  `N_DEREF` / `N_INDEX` / `N_SLICE_INDEX`，并在 `em_inline_assign` /
  `em_expr_assign` 两个表达式写者入口调用；编译器内部 `__ct_` 行
  （match yield 等）跳过。
- AST：新增 `sb_struct_return_check`（`em_node_ret` 入口）。局部 `N_VAR`
  行是 move，放行；形参 / 全局 / static / 成员 / 箭头 / 解引用 / 下标 place
  硬错，文案 `whole-struct return would shallow-copy …`，同一 `E-LANG-001`
  与逐字段复制指引。形参与 static 的区分落在 `g_sb.lparam` / `g_sb.lstatic`
  行标记（`sb_push_params` / `sb_decl` 写入）；`sym->find_var` 不含函数形参，
  不能单独用来判。
- AST：`sb_container_glue_body` 的 `Vec_` / `Map_` 实例体整段豁免（元素 move
  与 `get` / `pop` 的按值借用是容器协议）；用户泛型实例不豁免。
- LIR：`TS_RET` 用 `lw_ret_unsafe_place` 判定后 `lw_abort("Lstructret")`；
  `lw_expr` 的 `TK_ASSIGN` 补表达式路径判定；`TS_EXPR` 的左值从
  `TK_NAME_LOCAL` / `TK_NAME_GLOBAL` 扩到全部 `lw_tir_is_place`；`Vec_` /
  `Map_` 实例体由 `lw_container_body` 豁免，保证与 AST 的判定面一致。
- 诊断：`Diag.h.ct` 把 `whole-struct return` 映射到 `E-LANG-001`；码表与
  spec §4.52.1 / §4.70、`lib/core/README` 中英同步“非局部整结构 return 硬错、
  局部 return 按 move”。

**红证**（`d948149f` 正文，baseline `97ded610`）：

```console
$ bash test/ast/lang36_s2.sh <baseline ct-ast>
  ok    lang36/decl_copy rejected
  ok    lang36/param_decl_copy rejected
  ok    lang36/assign_copy rejected
  ok    lang36/param_assign_copy rejected
  ok    lang36/param_for_copy rejected
FAIL lang36-s2: ret_param_copy (bare return of a parameter)
FAIL lang36-s2: ret_method_copy (method return of a parameter)
FAIL lang36-s2: ret_global_copy (return of a global)
FAIL lang36-s2: ret_member_copy (return of an arrow member)
FAIL lang36-s2: ret_deref_copy (return of a deref place)
FAIL lang36-s2: ret_static_copy (return of a block-scope static)
FAIL lang36-s2: for_assign_copy (assignment in a for initialiser)
FAIL lang36-s2: deref_lhs_copy (whole-struct write through a deref target)
FAIL lang36-s2: member_lhs_copy (whole-struct write through an arrow member)
  ok    lang36/alias text is executable
  ok    lang36/generic_alias rejected
  ok    lang36/decl_ok is ASan-clean
  ok    lang36/param_ok is ASan-clean
  ok    lang36/ret_ok is ASan-clean
  ok    lang36/target_ok is ASan-clean
lang36_s2: 11 passed, 9 failed
退出码: 1
```

基线四个代表形状的 ASan（`-fsanitize=address -g`，`detect_leaks=0`）：

```console
ERROR: AddressSanitizer: heap-use-after-free on address 0x602000000970 …
    #0 … in String_release
SUMMARY: AddressSanitizer: heap-use-after-free … in String_release
```

**绿证**（`85e4ecd6`）：

```console
$ bash test/ast/lang36_s2.sh <new ct-ast>
  … 20 行 ok（9 个新负例 + 既有 6 负例 + 文案 + 4 个正例）…
lang36_s2: 20 passed, 0 failed

$ bash test/ast/lang36_s1.sh <new ct-ast>
lang36_s1: 13 passed, 0 failed
```

`ret_ok.ct` 覆盖 `return make()`、`N n = make(); return n`（局部 move）、
`return ret_local()` 与逐字段 copy 后返回；`target_ok.ct` 覆盖
`h->n = make()`、`*out = make()`、`for (b = make(), …)`；两者 ASan 无报告、
`live=0`。`CT_LIR=0` 下 9 个新负例同样 `rc=1`，文案相同。

**门禁（最终树）。**

| 门 | 结果 |
| --- | --- |
| `selfhost/check-all.sh` | `check-all: OK (8 hard gates green)`；`EXIT=0` |
| gate 1 `test/run.sh` | `test/run: 4 passed, 0 failed` |
| gate 8 `check-ast.sh` | ``1803 passed, 0 failed, 6 skipped`` |
| 3 轮不动点 | `fixpoint: 3 rounds byte-identical` |
| gate 9 warnings | `check-warnings: 630 ok, 0 failed` |
| gate 10 semantics | `check-semantics: OK (24 assertions)` |
| gate 11 docs | `check-docs: OK (48 diagnostic code(s))` |
| gate 12 goldens | `check-goldens-ast: 25/25`（`CT_C_BOUNDARY=allow`，语料包的既有边界） |
| gate 13 seed | `check-seed: OK (73 .c + 75 .h, two rebuild rounds byte-identical, hand-edit negative red)` |
| p88 | `p88metrics: 9 passed, 0 failed`；`emitted_after` 101705 -> 101870 |
| `test/ir/run.sh` | `ir: OK (85 corpus byte-identical, …, selfhost=1)` |
| `g1` / `g6` / `g8` | 全 OK（`g6` 的 `open=1` 仍是本卡，DEV 不改 `status`） |

**边界。** 仍是“直接 `String` 字段”的聚合体（`sb_owning_struct_type` 口径）；
`Vec` / 其它 owning 嵌套字段的聚合体（REV O1）不在本卡守卫内。非局部整结构
`return` 选择硬错而不是自动 retain：编译器没有为普通聚合体生成 whole-value
`retain` / `release` 对，逐字段复制或从调用结果返回是唯一安全的可执行替代。
局部 `return a` 保持 move（REV §4.1 `p_local_return` 的 ASan-clean / `live=0`
证据），不误伤。内置 `Vec` / `Map` 实例体的元素 glue 整段豁免（`get` / `pop`
的按值借用是容器协议）；用户泛型实例不豁免。不改用户别名规则，不改
`D-013` / `D-015`，不改版本号、不打 tag。

### 7.9 S2 / F3（REV3 阻断）：容器 body 豁免泄漏到整单元

| 项 | 值 |
| --- | --- |
| 红证提交 | `5d103425` `test(ct-ast): LANG-36 F3 红`（父 `06e11642`） |
| 实现提交 | `ed4ffd65` `fix(ct-ast): LANG-36 F3 容器 body 豁免按方法作用域` |
| 夹具 | `vec_then_decl.ct` / `vec_then_assign.ct` / `vec_then_return.ct` / `vec_then_target.ct` / `map_then_decl.ct` / `vecint_then_decl.ct` / `multi/lib/lib.h.ct` + `multi/main.ct`；正例 `vec_then_ok.ct`；`lang36_s2.sh` 增至 28 checks |
| 交付 | `EmitterCore.h.ct` 的 `cbody` 字段；`sb_container_glue_body` 只读作用域标志；`impl_emit_method` 外层 wrapper 保存 / 恢复 `ginst` / `gtname` / `gtntparam` / `cbody`，并只在实例方法体发射期间置位；`emit_unit_body` 入口清零；`bootstrap/` 与 p88 pin 同批 |

**根因。** `sb_container_glue_body` 读全局 `self->ginst`；`impl_inst_bind` 在发射
`Vec_*` / `Map_*` 实例方法时把它绑上，方法体结束后不复位；`emit_unit_body`
先 impl 后普通函数，跨单元也不清空。于是任何用过容器的单元（含非 owning 的
`Vec<int>`，以及 import 了内部用 `Vec` 的模块的单元）里，声明 / 赋值 / return
三个守卫在入口 `return 0`，`N b = a` 一类用户别名 rc=0，ASan 实测
`heap-use-after-free`。这是 F2 引入的回归：基线 `97ded610` 对这些形状报
`E-LANG-001`（REV3 §3.1）。

**修复。** 豁免改为**方法作用域**：`cbody` 只在 `impl_emit_method` 发射内置容器
实例方法体时置位，wrapper 在返回（含错误路径）后恢复外层 generic 实例状态；
`gtparam` / `gtarg` 是 `impl_inst_bind` 会重分配的行块，不跨调用保存指针。
`emit_unit_body` 入口再清一次，保证实例绑定不跨单元。容器体内原有的元素 move /
`get` / `pop` 按值借用豁免不变（`lang36_s1` 13/13 仍绿）。

**红证**（`5d103425` 正文，baseline `06e11642`，实现前）：

```console
$ bash test/ast/lang36_s2.sh <baseline ct-ast>
FAIL lang36-s2: vec_then_decl (declaration after a Vec instance)
FAIL lang36-s2: vec_then_assign (assignment after a Vec instance)
FAIL lang36-s2: vec_then_return (return after a Vec instance)
FAIL lang36-s2: vec_then_target (deref target after a Vec instance)
FAIL lang36-s2: map_then_decl (declaration after a Map instance)
FAIL lang36-s2: vecint_then_decl (declaration after a non-owning Vec<int>)
FAIL lang36-s2: multi_container (declaration after an importing dependency's Vec)
lang36_s2: 21 passed, 7 failed
退出码: 1
```

基线 `n_vec_then_decl` 的 ASan 原文（`ct <file> -o x.c` 后
`cc -fsanitize=address`）：

```console
ERROR: AddressSanitizer: heap-use-after-free on address 0x602000000970
READ of size 4 … #0 … in String_release n_vec_then_decl.c:677
    #1 … in main n_vec_then_decl.c:1409
freed by thread T0 here:
    #2 … in main n_vec_then_decl.c:1408
```

**绿证**（`ed4ffd65`）：

```console
$ bash test/ast/lang36_s2.sh <new ct-ast>
  … 28 行 ok（7 个 F3 负例 + 既有 16 checks + 5 个正例）…
lang36_s2: 28 passed, 0 failed

$ bash test/ast/lang36_s1.sh <new ct-ast>
lang36_s1: 13 passed, 0 failed

$ CT_LIR=0 <new ct-ast> build --diag-codes …（7 个 F3 负例）
rc=1，全部 [E-LANG-001]
```

**门禁（`ed4ffd65` 树）。** `check-all: OK (8 hard gates green)`；`test/run` 4/0；
`check-ast` `1803 passed, 0 failed, 6 skipped`（含 `lang36/s1`、`lang36/s2`、
`p88/*`）；3 轮 `fixpoint: 3 rounds byte-identical`；warnings 630/0；semantics
24 assertions；docs 48 codes；goldens 25/25；seed `73 .c + 75 .h` 两轮逐字节；
acceptance 20/0；p88 `emitted_after` 101870 → 101884，`Emitter.h.ct` 1610 → 1611。
`bootstrap/` 与 p88 pin 同批。

**边界。** 只把豁免收回到方法作用域，没有改动 F2 的容器体口径（`get` / `pop`
的按值借用仍是容器协议）；不豁免用户泛型实例；不改 `D-013` / `D-015`、不改
用户别名规则、不改版本号、不打 tag。

### 7.10 S2 / F4（REV3 残留）：条件 / 逗号右值

| 项 | 值 |
| --- | --- |
| 红证提交 | `0009f62b` `test(ct-ast): LANG-36 F4 红`（父 `ed4ffd65`） |
| 实现提交 | `0563ae6b` `fix(ct-ast): LANG-36 F4 条件 / 逗号右值纳入 place 判定` |
| 夹具 | `decl_ternary.ct` / `assign_ternary.ct` / `decl_comma.ct` / `ternary_return.ct`；正例 `ternary_ok.ct`；`lang36_s2.sh` 增至 33 checks |
| 交付 | AST `sb_rhs_place`（声明 / 赋值）+ `sb_ret_place_unsafe`（return）；LIR `lw_tir_rhs_place`；`bootstrap/` 与 p88 pin 同批 |

**根因。** 三个守卫只把 `N_VAR` / `N_MEMBER` / `N_ARROW` / `N_DEREF` /
`N_INDEX` / `N_SLICE_INDEX` 当 place，条件表达式（`N_TERN`）与逗号表达式
（`N_BIN` + `B_COMMA`）被当成调用结果 / 花括号 / 字面量放行；LIR 侧
`lw_tir_is_place` 同样只认直接 place，于是 LIR 先打印浅拷贝，AST 守卫看不到。

**修复。** 右值 / 返回值的 place 判定改为递归：条件表达式取两臂（任一臂是
place 即拒绝）、逗号表达式取末项、`(N)a` 取操作数。`return` 的直接 `N_VAR`
仍按局部 move 放行，但条件 / 逗号的臂不享受该 move（`sb_ret_move` 只标记直接
`N_VAR`，臂上的局部仍会在作用域结束释放）。AST 与 LIR 同口径，正例
`c ? make() : make()`（声明 / 赋值 / return）与逗号末项为调用结果时仍放行。

**红证**（`0009f62b` 正文，baseline `ed4ffd65`，实现前）：

```console
$ bash test/ast/lang36_s2.sh <ct-ast-f3>
FAIL lang36-s2: decl_ternary (declaration from a conditional place)
FAIL lang36-s2: assign_ternary (deref target from a conditional place)
FAIL lang36-s2: decl_comma (declaration from a comma place)
FAIL lang36-s2: ternary_return (conditional return of a place)
lang36_s2: 29 passed, 4 failed
退出码: 1
```

基线 `decl_ternary` / `ternary_return` 的 ASan 原文：

```console
ERROR: AddressSanitizer: heap-use-after-free on address 0x602000000970
READ of size 4 … #0 … in String_release decl_ternary.c:457
```

**绿证**（`0563ae6b`）：

```console
$ bash test/ast/lang36_s2.sh <new ct-ast>
lang36_s2: 33 passed, 0 failed

$ bash test/ast/lang36_s1.sh <new ct-ast>
lang36_s1: 13 passed, 0 failed

$ CT_LIR=0 <new ct-ast> build --diag-codes …（4 个 F4 负例）
rc=1，全部 [E-LANG-001]
```

**门禁（`0563ae6b` 树）。** `check-all: OK (8 hard gates green)`；`test/run` 4/0；
`check-ast` `1803 passed, 0 failed, 6 skipped`（含 `lang36/s1`、`lang36/s2`、
`p88/*`）；3 轮 `fixpoint: 3 rounds byte-identical`；warnings 630/0；semantics
24 assertions；docs 48 codes；goldens 25/25；seed `73 .c + 75 .h` 两轮逐字节；
acceptance 20/0；`g1` / `g6` / `g8` 全 OK；p88 `emitted_after` 101884 → 101942，
`Emitter.h.ct` 仍 1611。`bootstrap/` 与 p88 pin 同批。

**边界。** 只覆盖“直接 `String` 字段”的按值聚合体（沿用 `sb_owning_struct_type`
口径）；用户显式别名规则不变；条件 / 逗号的臂只要有一臂是 place 就拒绝，
`c ? make() : make()` 这类全 fresh 分支不误伤；不改 `D-013` / `D-015`、不改版本号、
不打 tag。

## 8 处置签收与观察登记（EDITOR，2026-11-30，非作者）

> 依据 REV5 报告 §0 / §9 的判定（F3 / F4 verified、S1–S3 verified、J1–J8 通过、LANG-36 可 `verified`）。
> 本段只落 `状态` 与 `处置证据`、刷新 §7 的证据 sha（等价映射）、追加签收；不改 §1–§4 判据与范围，
> 不改源码 / `bootstrap/` / 版本 / `D-013` / `D-015`，不 push / 不打 tag / 不重出 dist。
> 结论归 REV（独立复现 + 逐条对照），本段不替代复核。

### 8.1 最终证据（HEAD 可达）与门禁

基线：分支 `issue/lang36edit` HEAD `d792428f`；下表 sha 均经 `git merge-base --is-ancestor <sha> HEAD`
核对为真（O1 的 patch-id 对照见 §8.2）。

| 片 | 红证（HEAD 可达） | 实现（HEAD 可达） | REV5 判定 |
| --- | --- | --- | --- |
| S1 误报 | `b19043e8` | `d2832660` | §4 / §9 verified |
| S2 漏报 | `27c67c7c` | `c8e69db0` | §5 / §9 verified |
| S1b 嵌套实例 | `809f34c2` | `75014940` | §4（`Vec<Vec<Node>>`） |
| S1c ADT 元素 | `6a044523` | `06b6150c` | §4 J7（`Vec<JsonNode>`） |
| S3 夹具 / 文档 | —（`4a1d66ce` 补泛型 ADT 夹具） | `e411903d`（move 边界与支持面） | §6 / §9 verified |
| F1 形参 place | `c5ce8b55` | `00897dc0` | §5 |
| F2 return / 赋值 / 非局部目标 | `d948149f` | `85e4ecd6` | §5 |
| F3 容器 body 作用域 | `5d103425` | `ed4ffd65` | §2 / §9 verified：七形状 + 方法内 / 跨单元边界在 4 入口全 `rc=1` + `E-LANG-001`；基线 `06e11642` ASan UAF |
| F4 条件 / 逗号右值 | `0009f62b` | `0563ae6b` | §3 / §9 verified：四形状全硬错，`c ? make() : make()` 正例 ASan clean |
| 探针隔离 | `cb5d5beb` | — | §1（独立探针 `.temp/rev5/probes/**`） |

门禁末行（REV5 §7 独立复跑；EDITOR 在本树复跑 `check-docs` / `g1` / `g6`）：

```console
$ python3 test/docs/check-docs.py | tail -2
spec pin: skipped (spec not found)
check-docs: OK (4311 relative links in 517 files, 2164 fragment(s) in 917 Markdown files, v1.2.0, 8 hard gates, 73 phase status, ... 48 diagnostic code(s), 640 EN link(s) in 24 English mirror(s))
$ python3 test/docs/check-docs.py --selftest | tail -1
english-mirror selftest: OK (16 cases)
$ bash tools/check.sh g1 | tail -2
g1: OK (phase IDs all v<M>-PH-<n>, window W2; 77 card(s), 77 ledger row(s))
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
$ bash tools/check.sh g6 | tail -1
g6: OK (346 issues; verified=326 rejected=13 deferred=4 superseded=3)
```

计数：`check-ast` **1803 passed / 0 failed / 6 skipped**（REV3 的 `1802/0/7` 是沙箱网络超时导致的
skip，`0 failed` 不变）；p88 `emitted_after` 101870 → 101884（F3）→ 101942（F4）。

### 8.2 观察登记（O1–O4）

| # | 项 | 登记（本卡口径） |
| --- | --- | --- |
| O1 | SHA 等价 / 刷新 | 原文 §7、§7.7–§7.10 的红绿 sha 来自 `issue/lang36` / `fix` / `fix2` / `fix3` 链，`git patch-id --stable` 与本树等价但不在 HEAD 祖先链（T-7 要求证据可追溯）。已把全文证据 sha 刷新为 HEAD `d792428f` 可达值，逐对 patch-id 相同：`48e9477d`≡`b19043e8`、`63c4fcdc`≡`d2832660`、`969c3b7d`≡`27c67c7c`、`0eb0202c`≡`c8e69db0`、`b34cb523`≡`cb5d5beb`、`e6ca4e44`≡`809f34c2`、`1ee239cd`≡`75014940`、`acccd44e`≡`6a044523`、`dad625ee`≡`06b6150c`、`03b0d5b7`≡`4a1d66ce`、`b1201470`≡`c5ce8b55`、`2c52254b`≡`00897dc0`、`44fd4687`≡`d948149f`、`5fa2d1da`≡`85e4ecd6`、`8657e94b`≡`5d103425`、`6ac8ff82`≡`ed4ffd65`、`04cf8cac`≡`0009f62b`、`9d393004`≡`0563ae6b`；S1b / S1c 红证原误引记录提交（`ff28c7da`≡`e411903d`、`caf2a640`≡`07ecd0c7`），已改引实际红证提交。不改判据、不改代码。 |
| O2 | 用户类型以 `Vec_` / `Map_` 开头时的豁免边界 | **另立 + 边界**：REV5 §8 O2 实测 `struct Vec_Thing` 的 `impl` 方法内 `N b = a` 因 `cbody` 按实例名前缀置位被豁免（build `rc=0`、ASan UAF），同名对照 `struct Thing` 则 `rc=1` + `E-LANG-001`；基线 `06e11642` 同，属 LANG-36 之前既有的命名冲突，不在 J1–J7 枚举形状内。本卡登记为**已知边界**（豁免按实例名前缀键控）；另立条目由 REQ / REV 立案（`open` 权在 REQ / REV，EDITOR 不代立，5.4），由新条目裁定“保留 `Vec_` / `Map_` 前缀”或“按来源而非名字判定”，并覆盖 `impl Vec<N> { … }` 在基线与本树都 `rc=139` 的既有崩溃。 |
| O3 | 丢弃的临时聚合体不释放 | **既有，本卡不修**：`make(); make();`、`(make(), make())` 左项的 `live=1` / `live=2` 在基线与本树相同，是 §7.6 第 2 条已登记的“临时 owning 实参”既有行为；§3 明确“不顺手解决”，正例均以调用结果接收，不入 J1–J8，不阻断本卡。 |
| O4 | spec / README 的 “`(N)a` 取操作数” | **文档 nit，不阻断**：聚合体 cast 本身更早被类型检查拒绝（`a cast target must be a scalar or pointer type, got 'struct N'`），该句当前不可执行但不与实现冲突；留作文档 nit（可择机改为“若将来允许聚合体 cast”或删去），不属本卡判据，不另立缺陷。 |

### 8.3 签收

| 项 | 值 |
| --- | --- |
| 状态变更 | `open` → `verified`（2026-11-30） |
| 依据 | [2026-11-30-lang36-rev5.md](../../docs/reviews/2026-11-30-lang36-rev5.md) §0 / §2 / §3 / §4 / §5 / §9：F3 / F4 verified、S1–S3 verified、J1–J8 通过；REV 独立构建（本树 `bootstrap/ct-ast` + `seed-ct.sh`）、基线 `06e11642` 对照、4 入口复跑 |
| 签收人 | EDITOR（非作者，2026-11-30）：只改 `状态`、`处置证据` 与 §7 的证据 sha（等价刷新），追加本段；未参与 LANG-36 实现 |
| 未做 | 不改源码 / `lib/core` / `bootstrap/` / 版本号 / `D-013` / `D-015`；不 push / 不打 tag / 不重出 dist（D1 仍归 DEV，见 s10 §13）；不代立 O2 条目 |
| 再复核触发 | ①O2 另立条目落地且改动豁免判定键；②D1 重出 dist 后的 podman 冒烟结果；③`bootstrap/` 或 p88 pin 再变动导致本卡证据失效 |
