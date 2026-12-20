# REF-3 O4 · TBuilder 对象化执行报告

| 项 | 值 |
| --- | --- |
| 范围 | `tir/TBuilder.type.ct`：58 个 `tb_*` 自由函数 → 对象/子 builder 方法；状态归 `ct_TbState` |
| 基线 | `62c7df836`（v1.4.0，O3 收口） |
| 分支 | `issue/ref3o4`（不 push） |
| 性质 | 纯结构重构；不改用户语法、诊断、生成 C 字节、C ABI |
| 状态 | **已交付（2026-12-09）；O4 收口** |
| 验收 | `python3 test/ref3/check_tbuilder_objects.py`；`selfhost/check-all.sh`；`selfhost/check-seed.sh`；`selfhost/check-sanitizers.sh` |

## 1 M0 红（结构夹具）

`test/ref3/check_tbuilder_objects.py` 分 stage 1–4，对应四个对象切片；
第 5 项在每片都核对 import 图无环。`8e681de2c`（`test(ref3): O4 M0 红`）在
baseline 上给出红证 `FAIL (11 of 18)`：`ct_TbState`/`ct_TypeBuilder`/
`ct_ExprBuilder`/`ct_StmtBuilder`/`ct_BlockBuilder` 均不存在、`tb_*` 仍有 58 个、
`TBuilder` 仍是 `int unused` 之外的单体（无子 builder 字段）。同一次运行里
behaviour 四项全绿——红的是对象边界，不是产品差异。

```console
$ TMPDIR=<独立目录> python3 test/ref3/check_tbuilder_objects.py   # baseline 62c7df836
check_tbuilder_objects: FAIL (11 of 18)
  ok    generated products are byte-identical to baseline (12 files)
  ok    diagnostic transcript is byte-identical to baseline
  ok    the compiler import graph is acyclic (135 units, 962 edges)
```

## 2 对象与状态

改造后 `TBuilder.h.ct` 的对象图（全部在同一单元内，不新增 import 边）：

| 对象 | 状态 | 方法表（窄 trait） | impl 行数 |
| --- | --- | --- | ---: |
| `ct_TbState` | `ctx`、`m`、`unit`、`file`、`scope`、`func_decl`、`self_type`、`in_template`、`ret_type`、`mod_unit`、`stack`/`nstack`/`stackcap`、`failed` | `TbStateOps` | 118 |
| `ct_TypeBuilder` | 注入 `st`；类型推断与 trait 行 | `TypeBuilderOps` + `TypeAuxOps` | 446 + 120 |
| `ct_ExprBuilder` | 注入 `st`/`types`/`stmts`；表达式与 target | `ExprTargetOps` + `ExprBuilderOps` | 218 + 391 |
| `ct_StmtBuilder` | 注入 `st`/`types`/`exprs`/`blocks`；语句 | `StmtDeclOps` + `StmtBuilderOps` | 163 + 418 |
| `ct_BlockBuilder` | 注入 `st`/`stmts`；block 语句 | `BlockBuilderOps` | 42 |
| `TBuilder` | `ctx`（`BuildContext` 值）、`st`（`ct_TbState` 值）、`types`/`exprs`/`stmts`/`blocks` 四个子 builder（值） | `TBuilderOps` + `TBuilderDeclOps` | 253 + 351 |

- 58 个 `tb_*` 全部成为方法；文件内自由函数只剩 5 个 `ct_tir_*` C ABI 入口
  （`ct_tir_shadow_on`、`ct_tir_build_program`、`ct_tir_shadow_program`、
  `ct_tir_build_unit`、`ct_tir_shadow_unit`）。所有 impl 块 ≤600 行。
- `TBuilder` 不再 `memset` 整体：静态初值给出各对象 vptr（含嵌套子对象），
  `build()` 逐字段重置状态、注入四个子 builder 并读 `BuildContext`。
- scope 栈/查询（`push_scope`/`pop_scope`/`find_var`/`find_decl`/`find_unit`/
  `find_inst`/`line`/`col`/`reserve`）归 `ct_TbState`；类型推断、target、
  语句、block 分归对应子 builder。
- 状态集中在一个 `ct_TbState`，子 builder 是同一状态上的行为切面，而不是
  四个各自的状态机：一次 build 只有一条 walk 路径，`scope`/`func_decl`/
  `ret_type`/`in_template` 若拆成四份副本就要跨对象同步，正是“隐式共享
  状态”换了个位置。注入方式与 O3 的 `WriterContext` 相同。

## 3 互递归与前向（按调用图）

- 强连通簇是 表达式 ↔ 语句 ↔ block（`expr` 的 into/closure/match 子节点要
  走 `stmt`，`stmt` 处处要 `expr`，`stmt` 的 `N_BLOCK` 要 `block`，`block`
  逐个 `stmt`）。三者在同一单元内以对象引用互相调用，**不新增 import**；
  import 图 0 环（夹具每片断言）。
- Ct 的方法解析要求“指针变量”而不是成员链：跨对象调用统一写成
  `struct ct_X *x = self->x; x->method(...)`（`self->x->method()` 会报
  `no method ... for type`）。被调 struct 必须先完整声明；四个子 builder
  在文件顶部先 `pub struct ct_X;` 前向声明，保证生成的 C tag 带命名空间
  （`tir_ct_X`），否则嵌套字段会指向未限定 tag 并触发指针类型告警。
- `TBuilder` 值内嵌四个子 builder；Ct 为含 trait 的嵌套对象生成
  `.{字段}.__<trait>_vptr = &…` 初值，因此 `build()` 只重置字段、不清 vptr。

## 4 自由函数 / 对象计数

| 项 | 改造前 | 改造后 |
| --- | ---: | ---: |
| `tb_*` 自由函数 | 58 | **0** |
| `ct_tir_*` C ABI 入口 | 5 | 5（不变） |
| 对象 | `BuildContext` + `TBuilder`（单体） | 5 个行为对象 + `BuildContext` |
| 方法表 trait | 0 | 10 个窄 trait |
| 文件内 `impl` 最大块 | —（无 impl） | 446 行 |

## 5 逐字节 / 行为证据

同一夹具从当前源码重建 ct-ast（seed → emit → cc），与 baseline 逐字节比较：

- 12 个产物 sha256 全部相同（S1 `out.c`；S2 `greeter.c`；S3 `main.c`、
  `ct_runtime.c`、`ct_runtime.h`；S4 `greeter.c`、`Vec.c`、`String.c`、`Str.c`、
  `Str.h`、`String_.h`、`Vec.h`）；
- 诊断 transcript sha256 `1c949289…` 不变（`L31_14_assign.ct`，rc=1）；
- S4 产物运行输出与 `greeter.expected.out` 一致；
- `check-goldens-ast`、`test/ir/run.sh`、p88 语料在门禁里复跑（见 §6）。

## 6 门禁

| 门禁 | 结果 |
| --- | --- |
| `check-all.sh` | **OK（10 道硬门禁绿）**：gate 1 `test/run` 4/0；gate 7 pkg 168/0；gate 8 `check-ast` **1860 passed, 0 failed, 7 skipped**；gate 9 warnings 748/0；gate 10 semantics 24；gate 11 docs 6084 links；gate 12 goldens 33/33 + emit goldens 4/4；gate 13 seed 两轮；gate 14 security 10 PASS；gate 15 lib contract 27 |
| `check-seed.sh` | **OK**：manifest 123 `.c` + 125 `.h`、两轮 byte-identical、手改负例 red |
| `check-sanitizers.sh` | **OK（712 checks，无 sanitizer 报告）** |
| `test/ref3/check_tbuilder_objects.py` | **OK（35 checks）**：结构 31 + 行为 4 |
| `tools/b3_layout_check.py --check/--selftest` | OK（`no_init` 负例适配对象形态，判据不变） |
| `test/ast/p88_emit.sh` / `p88_metrics.sh` | 3/0；9/0（`emitted_after` 156188→157051） |

`tools/b3_layout_check.py` 的 `no_init` 负例原先替换 `tb->ctx.arena =`；对象化后
根对象在 `build()` 里写 `self->ctx.arena =`，负例字符串随实现同步，判据
（`BuildContext` 必须是字段、必须从三个协作者初始化）保持不变。

## 7 提交与未完成

| sha | 内容 |
| --- | --- |
| `8e681de2c` | M0 红：对象/子 builder 边界夹具 + 12 产物/诊断 characterization |
| 本提交 | O4 实现：58 个 `tb_*` → 10 个窄 trait 方法；`ct_TbState` + 四个子 builder；bootstrap 重生成；类型清单/双实例夹具/门禁适配 |

未完成 / 边界：

1. `TBuilder.h.ct` 仍是一个单元（3,079 行）：互递归簇拆到多单元会形成
   import 环（REF-3 B4），因此子 builder 只做同单元对象拆分；文件级拆分
   留给 O5/O6 的对象边界重排。
2. `ct_*` 前缀的子 builder 是单元内辅助记录（unit-name-lint 的 `ct_*` 例外）；
   `types.tsv` 与 `module.toml` 已登记（`TBuilder` 由 `row` 改 `host`，新增
   `ct_TbState`=session、四个子 builder=value）。`tir` 的 exports 窄面由
   “`TBuilder` 类型”改为“`ct_tir_*` 入口族 + `TModule` + `Verifier`”：
   对象化后 14 个方法是内部方法，消费者只调 `ct_tir_*` C ABI 入口，
   窄面应描述真实入口而不是对象本身。
3. scope 栈 `stack` 仍用 `realloc` 增长，进程生命周期内不释放（改造前同样
   不释放，行为不变）。
4. 未 push、未 bump 版本、未打 tag；`bootstrap/ct-ast` 与 `MANIFEST.sha256`
   在本提交内重生成，seed 为源码定点。
