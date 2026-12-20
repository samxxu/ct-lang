# REF-3 收口 · O5b / O6 S3 / SH-137 执行报告

> 中文

| 项 | 值 |
| --- | --- |
| 范围 | O5b：4 个 >600 行 facade + 15 个卫星空壳；O6 S3：262 处 `lmod_plan_*()` 逐点 plan 化；`types.tsv` 补齐；SH-137 收口（对象判据、600 行表、自由函数门槛、cycle 0） |
| 基线 | `9c2ac94ae`（v1.4.0，O6 S2 收口） |
| 分支 | `issue/ref3fin`（不 push、不 bump、不 tag） |
| 性质 | 纯结构重构；不改用户语法、诊断、生成 C 字节、用户可见 C ABI |
| 状态 | **O5b / O6 S3 / SH-137 四项交付完成（2026-12-09）** |
| 验收 | `check_600_lines.py`、`check_satellites.py`、`check_types_inventory.py`、`check_grammar_objects.py`、`check_emitwriters_objects.py --stage 3`、`free_fn_check.py`、`check-all.sh`、`check-seed.sh` |

## 1 O5b · 卫星空壳

`ExprStaticType`/`ExprTypes`/`StmtMatch` 等 15 个 SH-94 切片单元此前各有一个
`pub struct <Unit> { int unused; }` 占位。真实对象是 `ct_<Unit>`：layout 在
`ExprCore.h.ct`/`StmtCore.h.ct`（同族单元都看得见），单例与 `impl <Trait>` 在
切片单元。占位没有状态、没有行为，不是对象。

| 项 | 处置 |
| --- | --- |
| 15 个占位 | 删除；原位置写 `no-state` 理由并指认 companion `ct_<Unit>` |
| `unit-name-lint` | 增补 companion 规则：单元可由 `ct_<base>` 锚定（selftest 第 4 例正例）；两个真类型仍红 |
| 清单 | `types.tsv` 删 15 行、`grammar/module.toml` 删 15 个 `types` 项 |
| 证据 | `python3 test/ref3/check_satellites.py` → `OK (63 checks)` |

15 个单元：`ExprStaticType`/`ExprTypeParse`/`ExprInstantiate`/`ExprCallCheck`/
`ExprClosure`/`ExprSubscript`/`ExprOptional`/`ExprAdtCtor`/`ExprTypes`/
`StmtControl`/`StmtDefer`/`StmtLoop`/`StmtMatch`/`StmtSwitch`/`StmtUninit`。

其余 10 个同类 `{ int unused; }` 单元（`ExprBinding`/`ExprNewObject`/`ExprPure`/
`ExprRecvMut`/`ExprTraitInst`/`ExprTry`/`ExprTypeText`/`StmtRangeScan`/
`StmtRangeText`/`StmtScope`）**保留锚**，`no-state` 理由：它们的角色 trait 由另一
切片的 `ct_*` 对象实现（如 `impl ExprBinding for ct_ExprCallCheck`），单元本身
只剩 pure/glue 自由函数；删除锚需要为“纯函数单元”另立 lint 例外，超出 O5b
的 15 个空壳范围，登记为后续项。

## 2 O5b · 四个 facade 拆窄 trait

四个宽 impl 都在原单元内按**文件顺序的连续方法组**拆分：方法体零移动，
`Expr`/`Parser`/`Stmt` 的 `use` 列表列出全部窄 trait，跨单元调用点不变。
`ParseOps`、`ParseDeclOps`、`StmtOps` 保留原名（R3-2/W3 夹具钉住这些名字）。

| 宿主 | 原 impl | 拆分后 |
| --- | ---: | --- |
| `Expr` | `ExprOps` 1,630 | `ExprTemplateExpandOps` 376 + `ExprParseOps` 214 + `ExprIntoOps` 171 + `ExprPostfixParseOps` 468 + `ExprQualArgsOps` 405 |
| `Parser` | `ParseOps` 2,331 | `ParseOps` 497 + `ParseParamsOps` 286 + `ParseRecordDeclOps` 451 + `ParseTypedefOps` 374 + `ParseImplDeclOps` 481 + `ParseImplInstOps` 244 |
| `ct_ParseDecl` | `ParseDeclOps` 716 | `ParseDeclAheadOps` 243 + `ParseDeclOps` 423 + `ParseDeclDropOps` 53 |
| `Stmt` | `StmtOps` 1,364 | `StmtOps` 501 + `StmtFormOps` 333 + `StmtDeclNodeOps` 524 |

夹具改动：`check_grammar_objects.py` 不再 `skip_impl` 四个 facade，新增
`check_facade_split`（宽 impl 消失、每个窄 trait 有 impl、`use` 列表齐全、
每块 ≤600）。红证 16/91，绿证 91/91；行为四项逐字节不变（95 checks）。

## 3 O6 S3 · `lmod_plan_*()` 262 处逐点 plan 化

`LModulePlan` 原本已是对象（`LModule` 持有），但读取仍是
`LModule.h.ct` 的 21 个自由访问器，262 个调用点跨 7 个单元 import 宿主。

| 项 | 处置 |
| --- | --- |
| 访问器 | `LModulePlanOps` 与 layout 同放 `LModuleTypes.h.ct`；21 个 impl 方法留在 `LModule.h.ct`（`ct_lshellrow`/`lir_reserve` 是本单元私有） |
| 注入 | `EmitEnv.plan`（`ct_emit_bind` 注入，env 记录不占 `Emitter` 的 W5 12 字段）；`WriterContext.plan`（`shell_ctx_init` 注入）；`EntryWriter.plan`（`bind` 注入）；LowerEntry 四个 C 入口用唯一保留的 `lmod_plan_get()` |
| 调用点 | Shell 118 / Decl 53 / Entry 44 / Emitter 34 / Header 17 / LowerEntry 4 / EmitWriters 3 = 273 处（含注入读取）；writer 中已无自由访问器调用 |
| 证据 | `check_emitwriters_objects.py --stage 3` → `OK (101 checks)`；12 产物 sha256 逐字节不变 |

## 4 `types.tsv`

- 补 38 行：O6 的 28 个 `ct_Module*`/`ct_Emit*`、pkg 的 6 个 `ct_*`、
  `program/AbiMethod` + `AbiPlan`；同 38 个名字补进 4 个 `module.toml` 的 `types`。
- 去 6 行 `ct_Parse*` 重复（O5 合并残留）。
- O5b 再删 15 行空壳锚。最终 **379 行**（294 row / 35 host / 26 session /
  24 value），`module_check --types` 绿。
- 夹具 `test/ref3/check_types_inventory.py` 把该命令固定为 REF-3 验收入口。

## 5 SH-137 收口

### 5.1 对象判据 1–6 的落点

| 判据 | O5b/O6 S3 的落点 |
| --- | --- |
| 1 主对象 | `Expr`/`Parser`/`Stmt`/`LModulePlan`/`PkgInstall`/`ct_AmalgamTrim` 等宿主不变 |
| 2 状态/不变量 | plan 指针一次注入、只读；卫星 companion 单例；无新增 `g_*` |
| 3 行为在对象上 | facade 方法、21 个 plan 访问器、7 个宽 impl 的方法都在 `impl` 上 |
| 4 显式协作者 | `ExprSlices`/`ct_ParseSlices`/`ct_StmtSlices`/`ct_EmitSlices`/`ct_ModuleSlices`；S3 用注入指针 |
| 5 窄接口 | 4 个 facade → 17 个窄 trait；7 个宽 impl → 20 个窄 trait；`LModulePlanOps` 单表 |
| 6 文件边界服从对象边界 | 零新增单元、零新增 import 环 |

### 5.2 600 行 trait 表

全树扫描（`test/ref3/check_600_lines.py`）：**0 个 trait/impl 块 >600**。
历史 11 个宽块全部按窄 trait 拆分（处置均为“同一对象拆窄 trait”，无纯表例外）；
逐块 before/after 见 [ref3-sh137-600-table.tsv](ref3-sh137-600-table.tsv)。
`check_600_lines.py` 红证 7 块、绿证 0 块。

### 5.3 自由函数门槛

`tools/gates/free_fn_check.py` 落库并挂 `tools/check.sh g1`（`g1-free`）：

- 类别 `pure|factory|ffi|entry|test|callback`（`callback` 是 SH-137 的 C 回调类）；
- 标签必须紧贴函数、理由 ≥8 字符、不得出现在 impl 方法上、一函数最多一个；
- 基线棘轮 `tools/gates/ct-free-baseline.tsv`：104 单元 / 1,818 个未标自由函数；
  `--write-baseline` 只许降，`--ratchet` 只查基线 sha 之后改动的路径；
- 5 条负例在 `--selftest` 内（未标记 / 非法类别 / 占位理由 / 计数 +1 / 标在方法上）。

自由函数口径：O0-a 2,530 → 本次 **1,885**（inventory；1,818 未标 + 67 带标签）；
方法 365 → **1,103**。`g1` 原始输出：
`free_fn_check: OK (105 unit(s), 1818 legacy free function(s), 67 tagged exception(s))`。

### 5.4 cycle 0

`check_grammar_objects.py` 的 import 图扫描：135 单元、962 边、**0 环**。
S3 只新增 `lir::LModuleTypes::LModulePlan` 到 `ShellWriter`/`Emitter`/
`EntryWriter`/`LowerEntry` 的边；`LModuleTypes` 无 import，不闭新环。

## 6 逐字节 / 行为证据

两个 REF-3 行为夹具都从当前源码重建 ct-ast（seed → emit → cc），与基线
`9c2ac94ae` 比较。

```console
$ python3 test/ref3/check_grammar_objects.py
  ok    generated products are byte-identical to baseline (12 files)
  ok    diagnostic transcript is byte-identical to baseline
  ok    S4 product still runs and prints the expected output
check_grammar_objects: OK (95 checks)

$ python3 test/ref3/check_emitwriters_objects.py --stage 3
  ok    generated products are byte-identical to baseline (12 files)
  ok    diagnostic transcript is byte-identical to baseline
  ok    S4 product still runs and prints the expected output
check_emitwriters_objects: OK (101 checks)

$ python3 test/ref3/check_satellites.py         → OK (63 checks)
$ python3 test/ref3/check_types_inventory.py    → OK (379 row(s))
$ python3 test/ref3/check_600_lines.py          → OK (every block <= 600)
```

12 产物 sha256 与 O3/O4/O5/O6 同一张表（S1 `out.c`；S2 `greeter.c`；S3
`main.c`/`ct_runtime.c`/`ct_runtime.h`；S4 `greeter.c`/`Vec.c`/`String.c`/
`Str.c`/`Str.h`/`String_.h`/`Vec.h`）；诊断 transcript `1c949289…` 不变
（`L31_14_assign.ct`，rc=1）。

## 7 门禁

| 门禁 | 结果 |
| --- | --- |
| `check-all.sh` | **OK（10 道硬门禁绿）** |
| gate 1 `test/run.sh` | 4/0（L0 八层） |
| gate 7 pkg | `168 passed, 0 failed` |
| gate 8 `check-ast.sh` | `1860 passed, 0 failed, 7 skipped` |
| gate 9 `check-warnings.sh` | `748 ok, 0 failed` |
| gate 10 `check-semantics.sh` | `OK (24 assertions)` |
| gate 11 docs | `OK (6100 relative links / 664 files; v1.4.0; 10 hard gates)` |
| gate 12 goldens | `33/33` + emit goldens 4/4 |
| gate 13 `check-seed.sh` | `123 .c + 125 .h`，两轮 byte-identical，手改负例红 |
| gate 14 security | `10 PASS, 0 EXPECTED-FAIL` |
| gate 15 lib contract | `27 checks` |
| `check-codegen-quality.sh`（hard） | `OK (15 corpus, clang 21.0.0)`；portability 42/42 |
| `check-emit-size.sh`（hard） | `OK (37 checks)` |
| `check-sanitizers.sh` | `712 checks, no sanitizer report` |
| dogfood | `OK (16 domains)` |
| `tools/check.sh g0/g1/g4/g6/g8/g9` | 全 OK（g1 含 `g1-free`） |
| `module_check --types` | OK（379 行） |

### 7.1 原始输出

```console
$ bash selfhost/check-all.sh
check-all: OK (10 hard gates green)
$ bash selfhost/check-ast.sh
== summary: 1860 passed, 0 failed, 7 skipped ==
$ bash selfhost/check-warnings.sh
check-warnings: 748 ok, 0 failed
$ bash selfhost/check-seed.sh
check-seed: OK (123 .c + 125 .h, two rebuild rounds byte-identical, hand-edit negative red)
$ bash test/pkg/run.sh
== summary: 168 passed, 0 failed ==
$ bash test/security/run.sh
security probes: 10 PASS, 0 EXPECTED-FAIL
$ bash selfhost/check-sanitizers.sh
check-sanitizers: OK (712 checks, no sanitizer report)
$ bash selfhost/check-goldens-ast.sh
check-goldens-ast: 33/33
$ bash tools/check.sh g1
free_fn_check: OK (105 unit(s), 1818 legacy free function(s), 67 tagged exception(s))
```

## 8 提交

| sha | 内容 |
| --- | --- |
| `f6c8bfe9c` | 类型清单红 |
| `e23f2c780` | `types.tsv` 补 38 行并去重 |
| `d1522281e` | 卫星空壳红 |
| `ffd84df89` | 15 个空壳对象化 + lint companion 规则 |
| `4e99fd230` | facade 窄 trait 红 |
| `b368551f7` | Expr facade → 5 窄 trait |
| `f20b15553` | Parser/ParseDecl facade → 6 + 3 窄 trait |
| `54b6beeaa` | Stmt facade → 3 窄 trait |
| `1b44f32ff` | O6 S3 plan 化红 |
| `4caea5136` | plan 逐点化（21 方法 + 注入 + 262 调用点） |
| `15a988ff8` | `free_fn_check` 落库 + `g1-free` |
| `96c9a1cf6` | 600 行表红 |
| `7b2116dbe` | 7 个宽 impl 拆窄 trait（600 行表清零） |
| 本提交 | seed 重生成 + 本报告 + 计划/issue 状态 |

## 9 剩余 / 已知

1. **REF-1 `sh94_slice_audit.py` 已过期**：O5/O6 把 A1/A4–A7/B1/D1/D3 的方法
   移到别的单元/对象后，该表未同步（26 findings）。它不是门禁；本片不代改历史
   设计表，登记给 REF-1 维护。
2. **10 个同类锚保留**（§1 末）：unit-name-lint 尚无“纯函数单元”例外。
3. **`EmitterCore.h.ct` 14 个主类型**（原 baseline 记 13）与
   `program/AbiPlan.type.ct` 的 `AbiMethod`+`AbiPlan` 是既有 unit-name 债；
   已在 `tools/ref1-unit-name-baseline.tsv` 记录，不在 O5b 拆。
4. **自由函数仍有 1,818 个存量**：门槛是棘轮（只降不升），不是“归零”；
   15 个切片单元内的 static helper 仍在存量里。
5. 未 push、未 bump 版本、未打 tag；`bootstrap/ct-ast` 与 `MANIFEST.sha256`
   在收口提交内重生成，seed 两轮为源码定点。
