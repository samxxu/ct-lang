# REF-3 O6 S1 · EmitWriters writer 子对象化执行报告

| 项 | 值 |
| --- | --- |
| 范围 | S1：`emit/EmitWriters.h.ct`（7.6k 行递归簇）180 个自由函数 → 19 个 `ct_Emit*` writer 子对象 + `EmitBuf` 对象；S2：`build/Module.h.ct` 74 个自由函数 → 9 个 `ct_Module*` 子对象，6 个文件级 `g_*` 清除 |
| 基线 | `8204c83f6`（v1.4.0，O5 收口） |
| 分支 | `issue/ref3o6`（不 push） |
| 性质 | 纯结构重构；不改用户语法、诊断、生成 C 字节、用户可见 C ABI |
| 状态 | **S1/S2 已交付（2026-12-09）；264 处 `lmod_plan_*` 逐点化的 S3 未开** |
| 验收 | `python3 test/ref3/check_emitwriters_objects.py`；`bash selfhost/check-all.sh`；`bash selfhost/check-seed.sh`；`bash selfhost/check-sanitizers.sh` |

## 1 问题

O0-a 把 `EmitWriters.h.ct` 记为最大的结构债（7,682 行、180 个自由函数）。
这些函数全部以 `struct Emitter *self` 为宿主并互相调用：表达式 writer、hoist
pass、初始化 writer、语句/模式/recipe writer、`ct_OwnHost` 回调和纯分类器在
一张 98 个节点的强连通图里（O6 实测 179 个定义、98 个节点的最大 SCC）。按文件
拆分必须新增 import 边，会形成环（REF-3 B4），所以 O6 的缝只能是**同单元对象
化**：宿主仍是 `Emitter`，行为搬进带回指的子对象，用对象指针互调。

## 2 对象边界

19 个 `ct_Emit*` 子对象，每个只持一个宿主回指（`void *e`）并用一个窄 trait
声明方法；`ct_EmitExpr` 另持旧文件级 scratch `g_oc_bypass_node`（改名
`bypass_node`）。单块 `impl` 全部 ≤600 行（SH-137）。

| 对象 | trait | 方法 | impl 行 | 职责 |
| --- | --- | ---: | ---: | --- |
| `ct_EmitHoist` | `EmitHoistOps` | 11 | 517 | hoist 扫描/发射、容量、`em_hoist_matches` |
| `ct_EmitCond` | `EmitCondOps` | 8 | 363 | 条件表达式语句化（`lower_*`） |
| `ct_EmitInit` | `EmitInitOps` | 5 | 349 | 初始化文本（赋值/范围/brace/map brace） |
| `ct_EmitExpr` | `EmitExprOps` | 11 | 490 | 表达式入口、outconv、argtemp、slice 形式 |
| `ct_EmitArgTemp` | `EmitArgTempOps` | 7 | 258 | 参数临时与 format 语句 |
| `ct_EmitInline` | `EmitInlineOps` | 12 | 489 | 字段/内联初始化 writer |
| `ct_EmitExprKind` | `EmitExprKindOps` | 28 | 573 | 表达式 kind 切片（PH-88 的 28 个 `em_expr_*`） |
| `ct_EmitCall` | `EmitCallOps` | 6 | 424 | 调用/方法调用前半 + 实际参数 |
| `ct_EmitCallTail` | `EmitCallTailOps` | 4 | 415 | 方法调用候选/尾部 |
| `ct_EmitTry` | `EmitTryOps` | 2 | 253 | `?`/try 的表达式与语句形式 |
| `ct_EmitStmtDecl` | `EmitStmtDeclOps` | 3 | 183 | 声明列表/声明链 |
| `ct_EmitFunc` | `EmitFuncOps` | 2 | 353 | 函数体与 return |
| `ct_EmitControl` | `EmitControlOps` | 7 | 391 | if/for/foreach/while/dowhile/loop/switch |
| `ct_EmitStmtMisc` | `EmitStmtMiscOps` | 15 | 419 | block/break/cont/defer/delete/goto/label/matseq/cond 行 |
| `ct_EmitMatch` | `EmitMatchOps` | 11 | 576 | match 分派、arm、or-pattern 绑定 |
| `ct_EmitRecipe` | `EmitRecipeOps` | 7 | 381 | map recipe 与实参替换 |
| `ct_EmitClosure` | `EmitClosureOps` | 5 | 82 | 闭包字面量发射 |
| `ct_EmitNode` | `EmitNodeOps` | 3 | 185 | 语句 kind 分派器 + 两个失败出口 |
| `ct_EmitSupport` | `EmitSupportOps` | 8 | 206 | overload 后缀、可见性、ADT 行、字符串/变量形式 |
| `EmitBuf` | `EmitBufOps` | 5 | 67 | 已有的文本缓冲对象，`eb_*` 归它 |

- 组合记录 `ct_EmitSlices` 是单元内单例 `static struct ct_EmitSlices g_slices;`
  （19 个指针字段），每个子对象一个 `static struct ct_EmitX g_<field>;`。
  与 O5 的 `ct_ExprSlices` 同形；不写进 `Emitter` 是为了不动 W5 的
  `Emitter <= 12 fields` 契约（`Emitter` 仍是 12 个字段、15 个方法）。
- 注入只有一个入口：`writers_init(struct Emitter *e)` 在 `ct_emit_bind` 里
  紧跟 `own_host_init` 调用，把宿主 `void *` 与 19 个对象指针一次性绑好。
  每个方法开头把 `self->e` 转回 `struct Emitter *`（`ct_host` / `e`），之后
  行为与旧自由函数逐句相同。
- 互递归仍是同文件对象指针互调：表达式 kind ↔ 调用/尾部 ↔ 语句/模式 ↔
  hoist/条件，没有新增 import 边；全树 import 环仍为 0。

## 3 状态与 `g_*`

- `g_oc_bypass_node`（文件级 scratch）删除，归 `ct_EmitExpr.bypass_node`；
  方法内以 `g_slices.expr->bypass_node` 读写。
- 新增的 `g_*` 只有对象单例（19 个 `g_<field>` + `g_slices`），与 O5 的
  `g_tmpl`…`g_chain` 同口径；`g_own_host`（既有 host 对象）与
  `g_body_hook`（跨单元回调缝）不动。
- `EmitBuf` 从纯数据记录变成真对象：`{ p, len, cap } use EmitBufOps`，
  `eb_int/eb_put/eb_row/eb_rows/eb_str` 是方法；调用点 `eb_x(&b, …)` /
  `eb_x(b, …)` 分别改为 `b.eb_x(…)` / `b->eb_x(…)`。

## 4 自由函数计数

| 项 | 重构前 | 重构后 |
| --- | ---: | ---: |
| `EmitWriters.h.ct` 自由函数 | 180 | **36** |
| 方法 | 0 | 158 |
| 子系统自由函数 / 方法总数（inventory） | 2,530 / 365（O0 基线） | **1,906 / 1,082** |

36 个残留逐类已标 `ct-free:`：

- 14 个 `ct_OwnHost` vtable 回调 `oh_*`（`(void *ctx, …)` 签名固定）——`callback`；
- `own_host` / `own_host_init` / `writers_init` 与 13 个跨单元薄 facade
  （`emit_node`、`emit_expr`、`emit_type_name(_dims)`、`emit_indent`、
  `emit_field`、`emit_hoists`、`hoist_rvalue`、`node_mentions`、
  `emit_overload_suffix`、`emit_raw_init`、`emit_range_init`、
  `ensure_reach`）——`entry`；
- 6 个纯字符串分类器（`cond_ctype_rank`、`em_cast_target_non_scalar`、
  `emit_find_group`、`path_base_ptr`、`map_copy_brackets`、
  `map_param_type_text`）——`pure`。

跨单元调用方（`DeclWriter`/`ShellWriter`/`Emitter`/`OwnershipPlanner`）
一个调用点都没有改：facade 保持原签名，内部转调
`g_slices.<writer>-><method>(…)`。用户可见 C ABI（`ct_emit_*` 入口）不变。

## 5 逐字节 / 行为证据

夹具从当前源码重建 ct-ast（seed → emit → cc），再与基线 `8204c83f6` 比较：

```console
$ python3 test/ref3/check_emitwriters_objects.py
  ok    generated products are byte-identical to baseline (12 files)
  ok    diagnostic transcript is byte-identical to baseline
  ok    S4 product still runs and prints the expected output
check_emitwriters_objects: OK (56 checks)
```

12 个产物的 sha256 与 O3/O4/O5 夹具同一张表（S1 `out.c`；S2 `greeter.c`；
S3 `main.c`/`ct_runtime.c`/`ct_runtime.h`；S4 `greeter.c`/`Vec.c`/`String.c`/
`Str.c`/`Str.h`/`String_.h`/`Vec.h`）；诊断 transcript sha256 `1c949289…`
不变（`L31_14_assign.ct`，rc=1）；S4 产物运行输出与 `greeter.expected.out`
一致。

## 6 门禁

| 门禁 | 结果 |
| --- | --- |
| `check-all.sh` | **OK（10 道硬门禁绿）** |
| gate 1 `test/run` | 4 passed, 0 failed |
| gate 7 pkg | 168 passed, 0 failed |
| gate 8 `check-ast` | 1860 passed, 0 failed, 7 skipped |
| gate 9 warnings | 748 ok, 0 failed |
| gate 10 semantics | 24 assertions |
| gate 11 docs | OK（6092 relative links / 663 files；v1.4.0；10 hard gates） |
| gate 12 goldens | 33/33 + emit goldens 4/4 |
| gate 13 seed | 123 `.c` + 125 `.h`，两轮 byte-identical，手改负例红 |
| gate 14 security | 10 PASS, 0 EXPECTED-FAIL |
| gate 15 lib contract | 27 checks |
| `check-sanitizers.sh` | **OK（712 checks，无 sanitizer 报告）** |

结构重构后同步校准的既有探针（判据不变，只换读取的形状）：

- `test/ast/p88_emit.sh`：缺失 `N_NUM` 分支的变异正则从自由函数调用改为
  `g_slices.exprkind->em_expr_num(…)`；切片清单仍 76、95 语料逐字节。
- `docs/history/p88_metrics.md`：`emitter_after` 1734→**1735**、
  `emitted_after` 159932→**164863**（S1 +3309 / S2 +1622：对象 vtable/
  转发/注入）；`p88_metrics` 9/0。
- `test/ast/test25_unit_emitter.c`：`em_expr_num` 不再导出，改为经
  `writers_init` + `emit_expr` 分派进入（N_NUM），3 个 harness 15/10/8
  项全过。
- `test/ast/lang38_concat.sh`：`ct_str_alloc(` 发射点 grep 接受宿主别名
  （`self`→`ct_host`），语义判据不变。

## 7 提交

| sha | 内容 |
| --- | --- |
| `268c69483` | S1 M0 红：`check_emitwriters_objects.py` + baseline 红证（28/31） |
| `6f7c248b9` | S1：19 个 writer 子对象 + `EmitBuf` 对象；夹具转绿；既有探针换形 |
| `d66bedecb` | S1 收口：seed 重生成、p88_metrics 1735/163241、报告 |
| `b048ae443` | S2 M0 红：Module 子对象夹具（13/68） |
| `ba87a27aa` | S2：9 个 `ct_Module*`、6 个 `g_*` 清除、自由函数 74→17 |
| 本提交 | S2 收口：seed 重生成（221,961 行）、p88_metrics 164863、报告 |

收口提交另含 `bootstrap/ct-ast` + `MANIFEST.sha256` 重生成（仍 123 `.c` +
125 `.h`，两轮 byte-identical）。

## 8 O6 S2 · Module 自由函数宿主对象化

`build/Module.h.ct` 的 74 个文件级函数里，63 个 `module_*`/`mod_*`/`br_*`/
`pkgroot_*` 是以 `struct Module *` 为宿主的自由函数；它们被 `impl ModuleOps`
的 10 个用例方法调用。S2 按职责收进 9 个 `ct_Module*` 子对象，`Module`
facade（`ModuleOps`）只保留用例方法并继续拥有 `build_main` 的阶段顺序。

| 对象 | trait | 方法 | impl 行 | 职责 |
| --- | --- | ---: | ---: | --- |
| `ct_ModulePaths` | `ModulePathOps` | 19 | ~380 | `ct.pkg` 根、内建层 provenance、`src_validate`、C boundary/leaks/IO 行 |
| `ct_ModuleScan` | `ModuleScanOps` | 10 | ~450 | import 闭包、`find_builtin`、unit 名/路径、Box 判定 |
| `ct_ModuleLayout` | `ModuleLayoutOps` | 8 | ~190 | layout owner、header form、drop 可见性、cache key |
| `ct_ModuleUnits` | `ModuleUnitsOps` | 12 | ~340 | unit 表增长、builtin slot、per-unit writer、命名冲突 |
| `ct_ModuleCc` | `ModuleCcOps` | 3 | ~190 | `-I`/`-D` 选项文本与 C std |
| `ct_ModuleOptions` | `ModuleOptionsOps` | 5 | ~410 | `br_options` 及其三个解析阶段 |
| `ct_ModuleBuild` | `ModuleBuildOps` | 2 | ~470 | `br_lib` / `br_amalgam` |
| `ct_ModuleLoad` | `ModuleLoadOps` | 5 | ~510 | prepare / load builtin / inputs / emit / cache |
| `ct_ModuleFinish` | `ModuleFinishOps` | 4 | ~200 | trim builtin / shim / ar objects / finish |

- 组合记录 `ct_ModuleSlices` 是单元内单例 `g_mslices`（9 个指针），
  `module_slices_init` 在 `ct_module_bind` 首行注入；每个对象一个
  `static struct ct_ModuleX g_<field>;`，与 S1 的 writer 记录同形。
- 方法名去掉冗余的 `module_`/`mod_` facade 前缀（对象已带命名空间），
  跨单元 facade 仍用旧名（`Driver.h.ct` 的 10 个调用点 0 改动）。
- **6 个文件级 `g_*` 清除**：`g_module_legacy_env_warned`/
  `g_module_legacy_path_warned` 归 `ct_ModuleScan` 的 `env_warned`/
  `path_warned`；`g_pkgroot_cwd/core/builtin` 归 `ct_ModulePaths` 的
  `cwd/core/builtin`；`g_units` 缓存块归 `ct_ModuleUnits.units`。
  `g_module` 仍是 `Module` 单例（与 `g_lir`/`g_expr` 同口径），不是 scratch。
- 自由函数 74 → **17**：10 个跨单元 facade、4 个 C ABI/单例入口
  （`ct_module_bind`/`ct_module_free_flags`/`ct_module_io_mask`/
  `module_get`）、`br_status_code` 纯解码器、`mod_visible_alias_reaches`
  回调（`UnitGraph` 遍历把函数指针交给 `parse_boundary_visible_aliases`）、
  `module_slices_init` 注入入口。除 `br_status_code`/回调外全部标
  `ct-free: entry`。
- `tools/b4_layout_check.py` 判据不变：`build_main` 仍按 8 个 `br_*` 阶段
  分派，S10 的 `br_copy_shim`/`br_ar_objects` 各恰好一份，`br_status_code`
  仍是 `kind == free`；`--check` 与 `--selftest` 均绿。

同 baseline 逐字节（同一张 12 产物表与同一份诊断 transcript）：

```console
$ python3 test/ref3/check_emitwriters_objects.py --stage 2
  ok    Module free-function residue is 17 entries
  ok    the old Module file-level state is gone (6 globals)
  ok    every Module writer impl block is <=600 lines
  ok    generated products are byte-identical to baseline (12 files)
  ok    diagnostic transcript is byte-identical to baseline
check_emitwriters_objects: OK (82 checks)
```

## 9 未完成 / 边界

2. **`lmod_plan_*()` 逐点 plan 化未做（O6 S3）**：任务卡口径 264 处，实测
   262 处调用点（ShellWriter 114 / DeclWriter 48 / EntryWriter 44 /
   Emitter 32 / EmitHeader 17 / LowerEntry 4 / EmitWriters 3）。O3 只做了 plan 的所有权与
   注入，getter 仍是 `LModule` 上的自由访问器。逐点改成
   `plan->row_count()` 需要给 writer 注入 `LModulePlan *` 并重写 264 个调用
   点，属 O6 S3；本片按任务卡“若在范围则做，否则记录”记为未做。
   **O6 S3 已收口（2026-12-09）**：[S3 报告](ref3-o5b-o6s3-report.md)。
3. **跨单元 facade 保留**：S1 的 13 个 + S2 的 10 个（`Driver.h.ct`）
   调用点未改，避免把 O6 扩成跨 7 个单元的接口迁移；facade 全部显式
   `ct-free: entry`，不是漏网自由函数。
4. **组合记录是单元单例而非宿主字段**：W5 夹具把 `Emitter` 钉在 ≤12 字段，
   Module 也保持既有 facade 形状；`g_slices`/`g_mslices` 与 O5 的
   `ct_ExprSlices` 同形。
5. **`p88_metrics` 仍只统计五个 kind 判别器的切片**：76 的清单口径未变；
   `em_expr_str`/`em_expr_var` 移到 `ct_EmitSupport` 后仍各只有一份。
6. **`module_check --types` 仍红**：`selfhost/types.tsv` 在 O6 之前就缺
   7 个类型（`pkg/ct_Cache`… `program/Abi*`），本片新增的 19 个 `ct_Emit*`
   也未登记；该项不是 check-all 门禁，按既有状态登记、不夹带修。
7. 未 push、未 bump 版本、未打 tag；`bootstrap/ct-ast` 与
   `MANIFEST.sha256` 在收口提交内重生成，seed 两轮为源码定点。
