# REF-3b · 类型级 OO 契约与门禁

| 项 | 值 |
| --- | --- |
| 编号 | `REF-3b`（REF-3 的类型级后续；不占 phase、不 bump） |
| 状态 | **T0/T1/T2/T3/T4 完成（2026-12-09）；baseline 清空，85→79 行为类型全绿（6 个纯数据 hook/输出记录转 row）** |
| 性质 | 结构重构 + 门禁：把“unit 级对象化”推进到“type 级 API 契约” |
| 基线 | `0aff40a2d`（`ct v1.4.1`） |
| 依据 | [类型级审计](../reviews/2026-12-09-selfhost-type-oo-audit.md) · [REF-3](ref3-oo-unitization.md) · [SH-137](../../issues/selfhost/sh137-oo-unitization.md) |
| 目标 | 85 个行为类型全部有对象 API；22 个候选清零；自由函数只剩项目级 ABI/入口/回调/生成/测试例外 |
| 不在范围 | 用户语法、C ABI、诊断码、发布版本、tag；不改数据 `row` 类型的设计 |
| unit 级后续 | **REF-3c**：[unit 级自由函数收口](ref3c-free-function-closeout.md)（2026-12-10）。本契约只判 79 个行为类型；`row` 记录上的 1,425 条未标自由函数由 REF-3c 的 O7.0–O7.11 承接（[阻塞审计](../reviews/2026-12-10-ref3c-blocker-audit.md)）。 |

## 0. 为什么要 REF-3b

REF-3 的 O0–O6 证明了“按 unit 对象化”能做，但不能证明“每个类型自己的行为在类型上”：

- O0 的 `free_fn_check` 是 **unit 级**，允许 1,818 条 legacy；
- O5/O6 把很多函数搬进对象，但没有 type 级验收；
- 结果仍有 22 个行为类型、406 个同模块自由实例、14 个全局工厂；
- `Arena`（6 自由 + `arena_get`）和 `TokenStream`（52 自由 + `token_stream`）是明证。

**unit 级“完成”不能替代 type 级契约。**

## 1. 契约

### 1.1 行为类型

以 `selfhost/types.tsv` 的 `host` / `session` / `value` 为行为类型；`row` 为纯数据，不要求方法。

每个行为类型：

- 工厂是 `T.new` / `T.get` 静态方法，或由上层对象注入；
- 实例行为是 `T` 的方法；
- 同模块不允许 `foo(struct T *self, ...)` 的自由实例函数；
- 同模块不允许 `T *foo_new(...)` 的自由工厂；
- 纯函数必须是 `T` 的静态方法，或明确的无状态命名空间；不得用 `ct-free: pure` 继续全局化。

### 1.2 允许的自由函数

| 类别 | 允许 | 约束 |
| --- | --- | --- |
| 项目级 ABI | 是 | **一个项目只有一个**生成的 `<project>.abi.c`（及 `.abi.h`）；C ABI wrapper 只在这里豁免 |
| 进程入口 | 是 | `main` |
| C 回调/分发 | 是 | 只做函数指针适配，不承载类型业务 |
| 生成代码 | 是 | 生成物，不计入源 API |
| 测试入口 | 是 | 测试 harness |
| `.m.ct` C shim | 是（`ffi`） | 只做宿主映射；类型业务仍归类型 |
| `pure` / `factory` | **否** | 工厂必须静态方法；纯函数必须静态方法/明确 namespace |

ABI 文件的界定：

- `ct build --lib` 生成的单个 `<base>.abi.c` 为一个项目的 ABI 面；
- 不新增手写 adapter `.ct`；ABI 由 emitter 生成；
- 其他 `.ct` 源文件不因“可能被 C 调用”而豁免。

## 2. 门禁

新增 `type-level` 检查，挂在现有 `free_fn_check` / `g1-free` 下，不新增门禁编号：

```text
for each behavior type T:
  free_instance(T) == 0
  free_factory(T) == 0
  methods(T) > 0
except:
  project ABI file (one), main, callback/dispatch, generated, test, .m.ct ffi
```

实现要点：

- 用 `types.tsv` 的 `(module,type,kind)` 为类型清单；
- 从函数签名提取首个 `struct T *` receiver 和 `T` 返回的工厂；
- 例外按 `(path,function)` 三元组登记，不由 `pure`/`factory` 全局标签放行；
- baseline 只缩不涨；新增一个类型级自由实例函数即红；
- 负例至少 5 条：自由实例、自由工厂、`pure` 伪装、ABI 文件豁免、`.m.ct ffi` 放行。

### 2.1 T0 落地（2026-12-09）

- 工具：`tools/gates/type_level_check.py`，挂 `tools/check.sh g1`（不新增门禁号）；
- 基线：`tools/gates/type-level-baseline.tsv`，头 `# baseline: 978197834`；30 个行为类型被 pin（22 个候选 + 8 个空行为类型）；
- 例外：`tools/gates/type-level-exceptions.tsv`（当前为空）；`main.ct` 与 `.m.ct` 结构性豁免，生成的 `<base>.abi.c` 不属 Ct 单元；
- 负例：`--selftest` 13 例（7 红 / 6 绿），覆盖自由实例、自由工厂、`pure` 伪装、ABI 文件、`.m.ct ffi`、空行为类型、baseline 只缩不涨；
- 红证：无基线时 45 条 violation；写基线后 `type_level_check: OK (85 behaviour type(s), 30 pinned type(s), 0 new free instance/factory)`。

### 2.2 T1 落地（2026-12-09）

T1 的 9 个类型清零，基线从 30 pin 缩到 21 pin：

| 类型 | 落地形态 |
| --- | --- |
| `ast/Arena` | `arena_grow_nodes` → 私有方法 `grow_nodes`；`Arena::get` 沿用 v1.5.0 |
| `lex/TokenStream` | `token_stream` → `TokenStream::new`；52 个 `ts_*` → 实例方法；~2,500 处调用点改为 `stream.next()` / `stream.peek()` 形态 |
| `diag/Diag` | 34 个 `diag_*`/`diag_session_*` 自由实例 → `Diag` 方法；`Diag::new`/`release` 为静态/实例入口 |
| `build/Cache` | `cache_get` → `Cache::get` |
| `emit/Init` | `init_get` → `Init::get` |
| `symbols/{Adt,Impl,Inst,Tmpl}Reg` | `*_reg_grow`/`adt_reg_ensure*` → 各自 `grow`/`ensure*` 方法（放在 trait impl 内，生成头 externals 仍 Lexer 6 / Arena 5 / Symbols 10） |

验证：`type_level_check` OK（21 pin）；整树 `build --emit-c` + `cc -Wall -Wextra` 零告警；
两轮自举 fixpoint 字节一致；`w2_lex`/`w4_diag_two` 两个夹具运行 rc=0；发射 C 行数
165405（`docs/history/p88_metrics.md` live pin 已更新）；`check-ast` 全绿。

遗留（不属 T1 范围）：TokenStream 的 `cbuf` 仍无 `release`（审计 §5.2 的所有权后续）；
5 个跨模块 TokenStream helper（`grammar/ExprPure`、`grammar/StmtRangeScan`）不在
“同模块”门禁口径内，留给 T2/T3。

### 2.3 T2 落地（2026-12-09）

T2 的 6 个类型清零到 15 pin（T1 后 21 → T2 后 16；`Stmt` 留 1 条）：

| 类型 | 落地形态 | 自由实例 | 工厂 |
| --- | --- | ---: | --- |
| `grammar/MapBuild` | 方法进已有 `pub trait MapBuildParseOps` + 其 impl | 7 → 0 | `mapbuild_get` → `MapBuild::get` |
| `cli/Driver` | 方法进已有 `trait DriverOps` + 其 impl | 8 → 0 | — |
| `lex/Lexer` | 固有 `impl Lexer`（`struct Lexer` 不导出布局，trait 方法需完整布局；固有方法只需原型），按依赖排序 | 11 → 0 | `lexer_get` → `Lexer::get` |
| `grammar/Stmt` | 按定义单元分 5 份固有 `impl Stmt`（卫星单元已互相 import，不能把函数搬进 `Stmt.h.ct`，否则成环） | 18 → 1 | `stmt_get` → `Stmt::get` |
| `build/Module` | 方法进已有 `pub trait ModuleOps` + 其 impl | 11 → 0 | `module_get` → `Module::get` |
| `semantics/Memory` | 固有 `impl Memory`，按依赖排序（`expr_alloc` 先于 `mark_owned`） | 30 → 0 | `memory_get` → `Memory::get` |

遗留 1 条（`Stmt`，故 T2 未完全清零）：

- `map_fold_num`（`StmtSwitch.h.ct`）是直接递归；Ct 没有方法前向声明，
  固有方法不能自递归，而放进 trait 会为 `Stmt` 增加 1 个 trait 方法 →
  13 > 12，`test/ref1/check_type_caps.py` 红。
- 处置选项：改写成显式栈的迭代版本（行为需逐字节回归），或经用户签字
  调整 R6 的 12 方法上限后改 trait。本轮按“做不完按类型停”保留为第 16 个
  pin（基线行仍是只缩不涨）。

验证：`type_level_check` 16 pin；`test/ref1/check_type_caps.py` 8 类型
12/12 绿；整树 `--emit-c` + `cc -Wall -Wextra` 零告警；两轮 fixpoint 字节
一致；seed 再生后 gate 13 两轮字节一致；`p88_metrics` 9/9。

### 2.4 T3 落地（2026-12-09）

T3 的 4 个类型清零，基线从 16 pin 缩到 12 pin：

| 类型 | 落地形态 | 自由实例 | 工厂 |
| --- | --- | ---: | --- |
| `grammar/ParseSupport` | 79 个实例进固有 `impl ParseSupport`；3 个递归/互递归 helper（`ps_str_escape_class(_at)`、`ps_iface_src_local`）与 `opaque_value_type` 进 `SupportOps` trait | 82 → 0 | `parse_support_get` → `ParseSupport::get` |
| `emit/Emitter` | 33 个实例按定义单元分 5 份固有 `impl Emitter`（DeclWriter/ShellWriter 的 500 余处调用改对象调用） | 33 → 0 | — |
| `grammar/Expr` | 69 个实例按 10 个卫星单元分份固有 `impl Expr`；`static` helper 统一 `pub`（Ct 的私有方法不进生成头） | 69 → 0 | `expr_get` → `Expr::get` |
| `grammar/Parser` | 工厂收进固有 `impl Parser` | 0 | `parse_get` → `Parser::get` |

三个闭包树遍历（`closure_walk` / `_shadow` / `_mutate`）改成显式栈
（`Vec<int>`，按 a→b→c→d→next 的 DFS 顺序逆序压栈），因为固有方法不能
自递归。方法引用的自由函数在 impl 前补声明、`g_*` 全局随 impl 上移。

验证：`type_level_check` 12 pin；`check_type_caps` 8 类型 12/12；整树
`--emit-c` + `cc -Wall -Wextra` 零告警；两轮 fixpoint 字节一致。

### 2.5 T4 落地（2026-12-09）

T4 把剩余 12 pin 清零到 0 pin（`type-level-baseline.tsv` 只剩头）：

| 项 | 处置 |
| --- | --- |
| `symbols/Symbols`（39 + 1 工厂） | 26 个无消费者的 unit-local 转发入口删除（24 个 `sym_*` 窄入口 + `sym_host_free` / `sym_free_registries`）；3 个共享行读取 helper 移到各自表（`FnRegistry.map_param_row` / `ParseCtx.map_var_row` / `AdtTable.recv_key`）；递归 `impl_match` 进 `ImplOps` trait；`symbols_new` 保留为 D-045 十个 facade 之一（下面 10 条例外） |
| `grammar/Stmt`（1） | `map_fold_num` 的直接递归改挂到子对象 `ct_StmtSwitch` 的 `StmtSwitch` trait（`Stmt` 自己的 trait 方法数仍为 12；原型允许递归） |
| `semantics/ct_CheckOpts`（1） | `ct_check_entry_reset` → `ct_CheckOpts.reset` 固有方法 |
| `grammar/ct_PsSem`（1） | `ps_bind_sem` → `ct_PsSem::bind` 静态方法 |
| 6 个空行为类型 | `ct_PsLeakHooks` / `ct_PsMemProbe` / `ct_PsOwnHooks` / `ct_PsTyExtra` / `ct_PsTyHooks` / `ct_CheckPoint` 确认是纯数据（C 函数指针表 / 输出记录），`types.tsv` 由 `host`/`value` 改 `row`；85 → 79 行为类型 |
| `ct_ParseTrait` / `ct_StmtAgg` | 原本有 trait 方法，只是旧门禁被 impl 前的多行 `#define` 干扰而读成 0；修门禁后即为 green |

`type-level-exceptions.tsv` 新增 10 条 `ffi` 例外（9 个 Symbols 表访问器 +
`symbols_new`）：它们是 D-045 的十个 facade，调用方把返回的表指针直接当
接收者链式使用；改成方法后结果成为“临时值”，Ct 的 AST 路径
（`CT_LIR=0`，TIR shadow 探针）拒绝 `sym->sym_scope()->find_var(...)`
（“a method call on a temporary ...”），而自由函数返回值允许。收敛方式：
要么未来在调用点落临时变量（约 1,500 处），要么扩展 AST 路径的接收者规则；
两条都不在本轮、且都会改 C 面或用户可见语义，故按逐条例外登记。

门禁与探针的同步修改：

- `tools/gates/type_level_check.py` 的方法归属改为按 `impl ... {` 行读取
  （多行 `#define` 之后的 impl 不再读成 0 方法）；`--selftest` 新增该
  回归 fixture（14 例：7 红 / 6 绿 + shrink-only）；
- `test/ast/p87_parser.sh` 的 slice 清单/变异目标跟随 `ctype_*` 方法形态；
- `test/ast/test25_unit_expr.c` / `test25_unit_emitter.c` 改调新的方法符号
  （`ct_grammar_Expr_ctype_adtctor` / `ct_emit_Emitter_writers_init`）；
- `docs/history/p88_metrics.md` 的 live pin 随 T3/T4 复测更新
  （`Emitter.h.ct` 1741 行；发射 C 165981 行）。

验证：`type_level_check` 0 pin / 10 条例外；`free_fn_check` 1425 legacy
（基线 1818）；`check_type_caps` 8 类型 12/12；`check-all` 10 门绿（`1882 passed, 0 failed`）；seed 两轮；goldens 33/33；
`check-warnings` 零告警；sanitizer 721 checks。

## 3. 排期（provisional）

| 阶段 | 目标窗口 | 工作日 | 交付 | 验收 |
| --- | --- | ---: | --- | --- |
| T0 | 2026-12-10 ～ 12-11 | 2 | 类型级基线 + `type-level` 门禁 + 负例 | 现有 22 候选被冻结；新自由实例/工厂红 |
| T1 | 2026-12-12 ～ 12-23 | 6 | `Arena`/`TokenStream`/`Diag`/`Cache`/`Init`/`*Reg` | 目标类型 0 自由实例/工厂；seed/check-ast |
| T2 | 2026-12-24 ～ 2027-01-09 | 9 | `Memory`/`Lexer`/`Stmt`/`MapBuild`/`Module`/`Driver` | 同上；C ABI 例外逐条 |
| T3 | 2027-01-12 ～ 01-30 | 12 | `ParseSupport`/`Expr`/`Parser`/`Emitter` | 子对象 + 窄接口；上述门禁绿 |
| T4 | 2027-02-02 ～ 02-05 | 3 | 收口审计 | 85 行为类型全绿；全量门禁/seed/goldens |

**条件排期**：T0 签字后才开 T1；任何阶段不以日期倒逼设计。日期是 provisional，不是承诺。

## 4. 与 REF-3 的关系

- O0–O6 的对象化成果保留，不重做；
- REF-3 的“完成”只按 unit 级口径成立；REF-3b 是**类型级追加验收**；
- `SH-137` 的 unit 级修正不再作为“类型级完成”的证据；本计划对应新 issue `SH-152`；
- 不把 REF-3b 并入 REF-3 的历史收口记录，避免改写已完成证据。
- 类型级绿推不出 unit 级 0：`row` 记录上的 1,425 条不在本契约内，由 [REF-3c](ref3c-free-function-closeout.md) 的 O7 承接；REF-3c 不推翻本契约的结论，只要求在 kind 升级时按实测记录行为类型数（默认 79；若 O7.4 升 `LModule`/`TModule` 则为 81）。

## 5. 验收

- 22 个候选全部清零，或逐条给出 `row`/`ffi`/入口例外；
- `Arena`、`TokenStream`、`Diag`、`Symbols`、`ParseSupport` 五个样板通过；
- 项目只有一个 ABI 文件，且只有该文件的自由函数豁免；
- 每个行为类型有工厂静态方法和实例方法；
- 无新增 `g_*`、无 import cycle、无空壳 `int unused`；
- `free_fn_check`/类型级门禁只缩不涨；
- `check-all`、seed 两轮、goldens、诊断逐字全绿。

## 6. 不做什么

- 不把 `row` 数据记录改成假对象；
- 不把 C ABI/入口/回调误判为业务方法；
- 不按 406 条逐条机械搬；按对象状态/不变量拆分；
- 不为“自由函数归零”新造 `Type.get()` 全局单例；能注入则注入；
- 不把 REF-3b 与用户语法/ABI/版本变更混在一起。
