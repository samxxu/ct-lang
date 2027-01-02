# SH-152 · 类型级 OO 契约：22 个行为类型仍有自由实例/工厂

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（type-level API / OO 契约） |
| 定性 | **结构债 + 检测缺口**：unit 级对象化通过，但类型级自由实例/工厂仍在 |
| 严重度 | **P1**（系统性的对象边界失真；不是单个运行期 bug） |
| 锚点 | `0aff40a2d`（v1.4.1，2026-12-09） |
| 依据 | [类型级审计](../../docs/reviews/2026-12-09-selfhost-type-oo-audit.md) · [REF-3b 计划](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3b-type-level-oo.md) |
| 状态 | **verified** |
| 提出 | REVIEW，2026-12-09 |
| owner | ARCH（类型边界）/ DEV（对象化）/ REV（门禁复核） |
| next | T0 类型级基线 + 门禁；T1–T4 见计划；不改源码前先签 T0 |

## 现象

`selfhost/types.tsv` 的 379 个类型中，85 个是行为类型；仍存在：

- 22 个行为类型有同模块自由实例或全局工厂；
- 406 个同模块自由实例函数；
- 14 个全局工厂/单例入口；
- 5 个过程式类型（0 方法）：`TokenStream`（52 自由）、`Symbols`（39）、`Diag`（34）、`ct_PsSem`（1）、`ct_CheckOpts`（1）；
- 17 个混合对象，含 `ParseSupport`（82）、`Expr`（66）、`Emitter`（33）、`Memory`（30）、`Stmt`（18）等。

典型：

- `Arena`：1 方法、6 自由实例、`arena_get` 工厂；
- `TokenStream`：0 方法、52 自由、`token_stream` 工厂，且 `ts_tok_cstr` 的 `cbuf` 无 release/复制规则；
- `Parser`：13 方法，但入口仍是 `parse_get` 自由工厂。

## 根因

不是“文件大”，而是验收口径停在 unit 级：

- `free_fn_check` 是 unit 级基线，允许 1,818 条 legacy；
- `types.tsv` 只分类，不约束“行为必须方法化”；
- 没有类型级门禁把 `foo(struct T *self, ...)` 和 `T_new` 判红；
- REF-3 O0–O6 完成后，类型边界仍未闭合。

## 期望

请按 [REF-3b 计划](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3b-type-level-oo.md)：

| 阶段 | 内容 |
| --- | --- |
| T0 | 类型级基线 + `type-level` 门禁 + 5 条负例；不源码 |
| T1 | Arena/TokenStream/Diag/Cache/Init/Reg 等低风险对象 |
| T2 | Memory/Lexer/Stmt/MapBuild/Module/Driver |
| T3 | ParseSupport/Expr/Parser/Emitter |
| T4 | 收口审计 |

硬规则：

- 行为类型：工厂为静态方法，实例为方法；
- 同模块不允许 `foo(struct T *self, ...)` 自由实例；不允许 `T_new` 自由工厂；
- 纯函数用静态方法/明确 namespace，不允许 `ct-free: pure` 继续全局化；
- **一个项目只有一个 ABI 文件**，只有它的自由函数豁免；
- `main`、C 回调/分发、生成、测试可窄例外；
- 不新增 `g_*`、不新增 import 环、不新增 `int unused` 空壳。

## 验收

- 22 个候选清零，或逐条有 row/ffi/入口理由；
- T0 的 5 条负例全红；
- `Arena`/`TokenStream`/`Diag`/`Symbols`/`ParseSupport` 样板通过；
- 类型级门禁只缩不涨；
- 全量 check-all/seed/goldens/诊断逐字；
- 不 bump/不 tag；与用户语法/C ABI 解耦。

## 与既有条目

- `SH-137` 只完成了 unit 级修正；本条目是类型级追加验收，**不把 SH-137 的 verified 当作类型级完成**；
- `LANG-58` 负责 C ABI 生成与唯一 ABI 文件；本条目负责 Ct 内部类型 API。

## 处置（DEV，2026-12-09）

**T0/T1 已完成**；状态字段不由 DEV 改，等 REV 复核。基线
`978197834`（v1.5.0），分支 `issue/ref3b`（不 push、不 bump、不 tag）。

| 项 | 结果 |
| --- | --- |
| T0 门禁 | `tools/gates/type_level_check.py` 落库，挂 `tools/check.sh g1`（不新增门禁号） |
| T0 基线 | `tools/gates/type-level-baseline.tsv` pin 30 个行为类型（22 候选 + 8 空行为类型），头 `# baseline: 978197834`；只缩不涨 |
| T0 例外 | `tools/gates/type-level-exceptions.tsv` 按 `(path,function)` 登记（当前空）；`main.ct`/`.m.ct` 结构性豁免；生成 `<base>.abi.c` 不在源 API |
| T0 负例 | `--selftest` 13 例：自由实例、自由工厂、`pure` 伪装、`.ct` 冒名 ABI、新空行为类型、基线 +1、拒绝抬高基线 —— 7 红；生成 ABI/`.m.ct ffi`/clean/已 pin/基线收缩 —— 6 绿 |

```console
$ python3 tools/gates/type_level_check.py --selftest
type_level_check selftest: ok (13 fixture(s): 7 negative(s) red, 6 exemption/green(s), shrink-only ratchet)
$ python3 tools/gates/type_level_check.py --report | grep -c '^[a-z]'
30
$ python3 tools/gates/type_level_check.py
type_level_check: OK (85 behaviour type(s), 30 pinned type(s), 0 new free instance/factory)
$ bash tools/check.sh g1
g1: OK (phase IDs all v<M>-PH-<n>, window W2; 79 card(s), 79 ledger row(s))
type_level_check: OK (85 behaviour type(s), 30 pinned type(s), 0 new free instance/factory)
```

### T1 计数

| 项 | 结果 |
| --- | --- |
| 清零类型 | `Arena`、`TokenStream`、`Diag`、`Cache`、`Init`、`AdtReg`、`ImplReg`、`InstReg`、`TmplReg`（9 个） |
| 基线 | 30 pin → 21 pin（只删不涨） |
| 方法化 | Arena 6→1 私有；TokenStream 52 自由 + 工厂；Diag 34 自由 + 工厂；Cache/Init 各 1 工厂；4 个 Reg 共 6 自由 |
| 调用点 | TokenStream 约 2,500 处（21 单元 + `main.ct`）改为方法调用 |
| 生成面 | 发射 C 165405 行；Lexer 6 / Arena 5 / Symbols 10 externals 未变 |
| 回归 | 两轮 fixpoint 字节一致；`w2_lex`/`w4_diag_two` rc=0；check-ast 全绿 |

```console
$ python3 tools/gates/type_level_check.py
type_level_check: OK (85 behaviour type(s), 21 pinned type(s), 0 new free instance/factory)
$ bash test/ast/p88_metrics.sh <ct-ast>
p88metrics: 9 passed, 0 failed
```

### 最终门禁（T0+T1，2026-12-09）

基线 `978197834`（v1.5.0）；分支 `issue/ref3b`；版本未动、未 push、未 tag。
分片提交：T0 红 `6688c1933` / T0 绿 `fdc87687f`；Arena `cfe320a80`；
Cache `df15523d9`；Init `cb3fd9ce6`；*Reg `fedf4154f`；Diag `4e7ad0ce8`；
TokenStream `8d7acb275`；探针 `2e310c993`；seed `d940b81df`。

```console
$ bash selfhost/check-all.sh
== summary: 168 passed, 0 failed ==            # gate 7 pkg
== summary: 1882 passed, 0 failed, 7 skipped == # gate 8 check-ast
check-goldens-ast: 33/33                       # gate 12
check-seed: OK (123 .c + 125 .h, two rebuild rounds byte-identical,
              hand-edit negative red)          # gate 13
security probes: 10 PASS, 0 EXPECTED-FAIL      # gate 14
check-all: OK (10 hard gates green)
$ G7_SANITIZERS=1 bash tools/check.sh g7
check-sanitizers: OK (721 checks, no sanitizer report)
g7: OK (secret scan 0 hits; check-warnings green, sanitizers green)
$ bash tools/check.sh g1
type_level_check: OK (85 behaviour type(s), 21 pinned type(s),
                     0 new free instance/factory)
```

### T2 处置（DEV，2026-12-09）

基线 `f6e8b3ae3`（v1.5.0，分支 `issue/ref3b2`；不 push、不 bump、不 tag）。
T2 的 6 个类型从 21 pin 缩到 16 pin；仅 `Stmt/map_fold_num` 1 条递归遗留。

| 分片 | 提交 | 结果 |
| --- | --- | --- |
| MapBuild（7 + 工厂） | `5af6fbb82` | 方法进 `MapBuildParseOps`；`MapBuild::get` |
| Driver（8） | `cc970c276` | 方法进 `DriverOps`；`struct Command` 前移以消 -Wvisibility |
| Lexer（11 + 工厂） | `621196e0a` | 固有 `impl Lexer` + 依序；`Lexer::get`；`LexOps.next` 包装删除 |
| Stmt（17/18 + 工厂） | `0a57c074c` | 按 5 个定义单元分份固有 `impl Stmt`；`Stmt::get`；留 `map_fold_num` |
| Module（11 + 工厂） | `7eb09b503` | 方法进 `ModuleOps`；`(&g_module)->` 改 `g_module.` |
| Memory（30 + 工厂） | `c27861f84` | 固有 `impl Memory` + 依序；`Memory::get` |
| seed + 度量 | `85d2cfb6c` | seed 再生；`p88_metrics` 165405 → 165584 |

```console
$ python3 tools/gates/type_level_check.py
type_level_check: OK (85 behaviour type(s), 16 pinned type(s), 0 new free instance/factory)
$ python3 test/ref1/check_type_caps.py
check_type_caps: ok (8 behaviour type(s) within 12/12)
$ bash selfhost/check-seed.sh
check-seed: OK (123 .c + 125 .h, two rebuild rounds byte-identical, hand-edit negative red)
$ bash test/ast/p88_metrics.sh <ct-ast>
p88metrics: 9 passed, 0 failed
```

`map_fold_num` 未清零的理由（未完成项，不计入 REF-3b 完成）：直接递归；
Ct 无方法前向声明，固有方法不能自递归，放 trait 会给 `Stmt` 加第 13 个
trait 方法、撞 R6 的 12 方法上限（`check_type_caps` 红）。留作第 16 个 pin，
后续按“迭代改写或用户签字放宽 R6 上限”二选一。

### T2 最终门禁（2026-12-09）

```console
$ bash selfhost/check-all.sh        # TMPDIR 在仓外，见下
== summary: 168 passed, 0 failed ==              # gate 7 pkg
== summary: 1882 passed, 0 failed, 7 skipped ==  # gate 8 check-ast
check-warnings: 756 ok, 0 failed                 # gate 9
check-semantics: OK (24 assertions)              # gate 10
check-docs: OK (...)                             # gate 11
check-goldens-ast: 33/33                         # gate 12
check-seed: OK (123 .c + 125 .h, two rebuild rounds byte-identical,
              hand-edit negative red)            # gate 13
security probes: 10 PASS, 0 EXPECTED-FAIL        # gate 14
check-all: OK (10 hard gates green)
$ G7_SANITIZERS=1 bash tools/check.sh g7
check-sanitizers: OK (721 checks, no sanitizer report)
g7: OK (secret scan 0 hits; check-warnings green, sanitizers green)
$ bash test/ast/p86_tokens.sh <ct-ast> <emitted>
p86tokens: 29 passed, 0 failed
$ bash test/ast/p86_docs.sh <ct-ast>
p86docs: 23 passed, 0 failed
```

环境注意：`check-all` 的临时目录必须在仓外（`/tmp/...`）。`test/
c-boundary-wrap.sh` 只对“仓外临时副本”放行 `--c-boundary=allow`；若把
`TMPDIR` 指到仓内 `.temp/`，`check-ast` 的 40 余个 C 互操作夹具会被当成
仓内文件按 strict 拒绝（`a strict C boundary forbids '#include'`），
`sh130` 也会因绝对/相对路径判据报红。这不是产品回归；换回仓外 TMPDIR
后同一提交 10 门全绿。

### T3 处置（DEV，2026-12-09）

基线 `f6e8b3ae3`（T2 后，v1.5.0；不 push、不 bump、不 tag）。T3 的 4 个
类型清零，基线 16 pin → 12 pin：

| 分片 | 提交 | 结果 |
| --- | --- | --- |
| ParseSupport（82 + 工厂） | `e956533fd` | 79 实例进固有 `impl ParseSupport`；3 个递归 helper + `opaque_value_type` 进 `SupportOps` trait；`ParseSupport::get` |
| Emitter（33） | `f9c05f405` | 5 个定义单元各一份固有 `impl Emitter`；DeclWriter/ShellWriter 调用改对象 |
| Expr（69 + 工厂） | `856a05164` | 10 个单元各一份固有 `impl Expr`；3 个闭包树遍历改显式 `Vec<int>` 栈；`Expr::get` |
| Parser（工厂） | `d31b11ef9` | `Parser::get` |

递归处置：`ps_str_escape_class(_at)` / `ps_iface_src_local` /
`opaque_value_type` 进 `SupportOps` trait（原型即前向声明）；
`closure_walk(_shadow/_mutate)` 改显式栈，保持原 DFS 顺序。

### T4 处置（DEV，2026-12-09）

T4 把 12 pin 清零到 **0 pin**；`type_level-baseline.tsv` 只剩头，
`type-level-exceptions.tsv` 按 D-045 facade 登记 10 条：

| 项 | 结果 |
| --- | --- |
| `Symbols`（39 + 1 工厂） | 26 个无消费者的 unit-local 转发入口删除；3 个共享行读取 helper 移到 `FnRegistry` / `ParseCtx` / `AdtTable`；`impl_match` → `ImplOps` trait；`symbols_new` 保留为 D-045 facade（另有静态 `Symbols::new`） |
| `Stmt/map_fold_num` | 直接递归挂到子对象 `ct_StmtSwitch` 的 `StmtSwitch` trait；`Stmt` 自身不改 12 方法上限 |
| `ct_CheckOpts` | `ct_check_entry_reset` → `ct_CheckOpts.reset` |
| `ct_PsSem` | `ps_bind_sem` → `ct_PsSem::bind` 静态方法 |
| 6 个空行为类型 | `ct_PsLeakHooks` / `ct_PsMemProbe` / `ct_PsOwnHooks` / `ct_PsTyExtra` / `ct_PsTyHooks` / `ct_CheckPoint` 是纯数据（函数指针表 / 输出记录），`types.tsv` 改 `row`；行为类型 85 → 79 |
| `ct_ParseTrait` / `ct_StmtAgg` | 本有 trait 方法；旧门禁被 impl 前的多行 `#define` 干扰读成 0 方法。T4 修 `type_level_check` 的归属逻辑（按 impl 行）并加回归 fixture |

**10 条 `ffi` 例外（逐条理由见文件）**：9 个 Symbols 表访问器 +
`symbols_new`。它们就是 D-045 的十个 facade；调用方把返回的表指针直接当
接收者链式使用（`sym_scope(s)->find_var()`）。改成方法后结果是“临时值”，
Ct 的 AST 路径（`CT_LIR=0`，TIR shadow 探针）报 “a method call on a
temporary ...”，而自由函数返回值允许。收敛要么在调用点落临时变量
（约 1,500 处）、要么放宽 AST 路径的接收者规则；两者都会改 C 面或用户可见
语义，故本轮逐条登记。

门禁/探针同步：`type_level_check.py` 的方法归属 + 1 条回归 fixture
（14 例）；`test/ast/p87_parser.sh` 跟随 `ctype_*` 方法形态；
`test/ast/p86_tokens.sh` 跟随 `self->tok_view`；
`test/ast/test25_unit_{expr,emitter}.c` 改调方法符号；
`test/ref1/check_check_entry.py` 改为 `ct_CheckOpts.reset`；
`docs/history/p88_metrics.md` live pin 更新（Emitter.h.ct 1741 行、发射 C
165981 行）。

```console
$ python3 tools/gates/type_level_check.py
type_level_check: OK (79 behaviour type(s), 0 pinned type(s), 0 new free instance/factory)
$ python3 tools/gates/type_level_check.py --selftest
type_level_check selftest: ok (14 fixture(s): 7 negative(s) red, 6 exemption/green(s), shrink-only ratchet)
$ python3 tools/gates/free_fn_check.py
free_fn_check: OK (98 unit(s), 1425 legacy free function(s), 64 tagged exception(s))
$ python3 test/ref1/check_type_caps.py
check_type_caps: ok (8 behaviour type(s) within 12/12)
$ python3 tools/sym_layout_check.py --check
sym_layout: 10 facade(s); complete: B1,B2,B3,B4,B5; pending: -
$ bash selfhost/check-seed.sh
check-seed: OK (123 .c + 125 .h, two rebuild rounds byte-identical, hand-edit negative red)
$ G7_SANITIZERS=1 bash tools/check.sh g7
g7: OK (secret scan 0 hits; check-warnings green, sanitizers green)
```

全量：`check-all` 10 门、seed 两轮、goldens、pkg、security、sanitizer 全绿
（证据见下方最终门禁段）。**REF-3b 的 T3/T4 完成；本条未改 status，等 REV
复核。**

### 最终门禁（T3+T4，2026-12-09/10）

基线 `d26996fa8`（T2 后）；T4 HEAD `0170bef44` + `c4adb6962`（symbols_new
原型）。分片：ParseSupport `e956533fd`、Emitter `f9c05f405`、Expr
`856a05164`、Parser `d31b11ef9`、T4 `0170bef44` / `c4adb6962`。
不 push、不 bump、不 tag。

`TMPDIR=/tmp/dsh-ref3b3`（仓外）、`CT_C_BOUNDARY=allow`（test/cases 的
C 互操作夹具）：

```console
$ bash selfhost/check-all.sh
== summary: 168 passed, 0 failed ==                 # gate 7 pkg
== summary: 1882 passed, 0 failed, 7 skipped ==     # gate 8 check-ast
check-warnings: 756 ok, 0 failed                     # gate 9
check-semantics: OK (24 assertions)                  # gate 10
check-docs: OK (6170 links, v1.5.0, 10 hard gates)   # gate 11
check-goldens-ast: 33/33                             # gate 12
check-seed: OK (123 .c + 125 .h, two rebuild rounds byte-identical,
              hand-edit negative red)                # gate 13
security probes: 10 PASS, 0 EXPECTED-FAIL            # gate 14
lib-contract: OK (27 checks)                         # gate 15
check-all: OK (10 hard gates green)

$ G7_SANITIZERS=1 bash tools/check.sh g7
check-sanitizers: OK (721 checks, no sanitizer report)
g7: OK (secret scan 0 hits; check-warnings green, sanitizers green)

$ bash tools/check.sh g1
free_fn_check: OK (98 unit(s), 1425 legacy free function(s), 64 tagged exception(s))
type_level_check: OK (79 behaviour type(s), 0 pinned type(s), 0 new free instance/factory)

$ bash tools/check.sh g2 ; bash tools/check.sh g8 ; bash tools/check.sh g9
g2: OK (9 interface doc(s), 25 ACC row(s))
g8: OK (PN-2 version coherence; 9 legacy offsets)
g9: OK (spec 1.18.0, sha256 27a6456db1b1…, in-repo full copy)

$ python3 tools/sym_layout_check.py --check
sym_layout: 10 facade(s); complete: B1,B2,B3,B4,B5; pending: -
$ python3 tools/sym_layout_check.py --selftest
sym_layout selftest: OK (6 negatives red)
```

TIR shadow（`CT_LIR=0`，gate 8 的 S1b-S1）已在 1882 内通过；p87/p88/p86
探针同步后全绿。**REF-3b 的 T3/T4 完成；本条未改 status，等 REV 复核。**
