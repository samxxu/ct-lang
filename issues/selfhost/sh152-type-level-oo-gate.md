# SH-152 · 类型级 OO 契约：22 个行为类型仍有自由实例/工厂

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（type-level API / OO 契约） |
| 定性 | **结构债 + 检测缺口**：unit 级对象化通过，但类型级自由实例/工厂仍在 |
| 严重度 | **P1**（系统性的对象边界失真；不是单个运行期 bug） |
| 锚点 | `0aff40a2d`（v1.4.1，2026-12-09） |
| 依据 | [类型级审计](../../docs/reviews/2026-12-09-selfhost-type-oo-audit.md) · [REF-3b 计划](../../docs/planning/ref3b-type-level-oo.md) |
| 状态 | **open** |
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

请按 [REF-3b 计划](../../docs/planning/ref3b-type-level-oo.md)：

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
