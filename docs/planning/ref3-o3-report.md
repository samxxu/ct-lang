# REF-3 O3 · 发射器 writer 对象化执行报告（M0–M4）

| 项 | 值 |
| --- | --- |
| 范围 | `g_plan` 清除（M1）；`EmitShell` → `WriterContext`/`ShellWriter`（M2）；`EmitDecl` → `DeclWriter`（M3）；`EmitEntry` → `EntryWriter`（M4） |
| 基线 | `e6a3abf5e`（v1.4.0，O3 M1/M2 报告） |
| 分支 | `issue/ref3o3b`（不 push） |
| 性质 | 纯结构重构；不改用户语法、诊断、生成 C 字节、用户可见 C ABI |
| 设计 | [ref3-o3-emit-design.md](ref3-o3-emit-design.md) |
| 状态 | **M0–M4 已交付（2026-12-09）；O3 收口** |
| 验收 | `python3 test/ref3/check_emit_objects.py`；`selfhost/check-all.sh`；`selfhost/check-seed.sh`；`selfhost/check-sanitizers.sh` |

## 1 M0 红（结构夹具）

`test/ref3/check_emit_objects.py` 分 stage 1–4，对应设计 §3 的四片。M0 提交
先固定“对象边界”断言；M3/M4 开工前又把真正要交付的状态补进夹具（父提交
`e6a3abf5e` 上执行）：

- stage 3：`DeclWriter` 必须带 `ctx` 与 `life_proto_seen` / `nlife_proto` /
  `adt_layout_state` / `adt_layout_cap` / `inst_layout_state` /
  `inst_layout_cap`；四个 `g_*` 状态全局必须消失。
- stage 4：`EntryWriter` 必须带 `program` / `sym` / `arena` / `lay_units` /
  `lay_lives` / `nlay` / `emit_layout` / `lib_root` / `abi_n` / `abi_exports`；
  `g_ee` 必须消失。

`7423b8492`（`test(ref3): O3 M3/M4 红`）在 baseline 上给出红证：
`FAIL (4 of 22)`，`emit/EmitDecl.h.ct` / `emit/EmitEntry.h.ct` 尚未更名且
`DeclWriter.h.ct` / `EntryWriter.h.ct` 不存在。行为侧在基线树上确认 12 个产物
sha256 与夹具表一致——红的是对象边界，不是产品差异。

## 2 M1 · `g_plan` 清除（`99665c4af`）

- `LModulePlan` 声明前移，`LModule` 增加 `struct LModulePlan plan;` 字段；
  `lmod_reset` 先保存、memset 后写回，plan 仍按 S8 契约跨 per-unit reset 存活。
- `lir/LModule.type.ct` 的 `static struct LModulePlan g_plan` 删除，全部读写改
  `g_lir.plan`；`lmod_plan_get()` 返回 `&g_lir.plan`（writer 注入点）。
- `emit/EmitShell.h.ct` 的 `pub struct LModulePlan *g_plan` 删除。发射侧只有
  `ct_emit_bind_plan` 一处赋值、没有读者；同一条死管道
  `ct_emit_entry_bind_plan` / `emit_boundary_bind_plan` 及 Module 调用一并删除。

结果：源码中 `g_plan` **2 处 → 0 处**；plan 归对象字段，删掉 6 行死管道。

## 3 M2 · `WriterContext` + `ShellWriter`（`843f3ac9e`）

- `emit/EmitterCore.type.ct` 新增 `pub struct WriterContext`：`host`、`plan`、
  `out`、`path`、`unit`、`header`、`slice_used`。它是 writer 与 facade 之间的
  注入缝；`plan` 由构造方注入，writer 不改写它。
- `emit/EmitShell.h.ct` 更名 `emit/ShellWriter.type.ct`；`int unused` 空壳删除。
  `ShellWriter` 只持有 `struct WriterContext *ctx` 与 `struct DeclWriter *decl`，
  方法表拆成 5 个窄 trait；每个 `impl` 块 ≤600 行（实测 444/363/279/591/515）。
- 46 个 `foo(struct Emitter *self, ...)` 自由函数改为方法；宿主状态访问改为
  `self->ctx->host->...`；同单元互调用改为 `self->method(...)`；跨单元
  `DeclWriter`/`EmitWriters` 调用传对象。
- `Emitter` facade 在 `emit_program`/`emit_unit`/`ct_emit_unit_header` 构造
  `WriterContext` + `DeclWriter` + `ShellWriter`，文件生命周期仍归 facade。
- `g_slice_used` 从 shell 单元移到 `Emitter`，经 `WriterContext.slice_used` 注入。
- 4 个错误/不变量适配方法（`wfail`/`wfail_from`/`wfail_from_col`/
  `winvariant_check`）各一行，把 host 指针交给 facade，无策略。

结果：shell 单元自由函数 **46 → 0**，空壳 **1 → 0**，跨单元 `g_slice_used`
读取 **1 → 0**。

## 4 M3 · `DeclWriter`（`4a391de72`）

`emit/EmitDecl.h.ct` 是 `int unused` 空壳 + `Emitter *` 自由函数 + 4 个文件级
状态全局。M3 改为对象：

- 单元更名 `emit/DeclWriter.type.ct`。`DeclWriter` 持有 `WriterContext *ctx`、
  `life_proto_seen[256]` / `nlife_proto`（retain/release 原型去重）与
  `adt_layout_state/cap`、`inst_layout_state/cap`（layout 闭包）。
  `g_life_proto_seen`、`g_nlife_proto`、`g_adt_layout_state`、
  `g_inst_layout_state`、`g_inst_layout_cap` 全部删除；`init()` 置零，方法读写
  对象字段。
- **自由函数 46 → 0**：全部定义改为方法，按职责拆成 6 个窄 trait：
  `DeclWriterOps`（状态/lifecycle/错误适配）、`DeclTypeOps`（`emit_type_decl`
  与六个 `em_decl_*` 切片/ADT 布局）、`DeclSurfaceOps`（globals/traits/maps/
  link/unit init）、`DeclImplOps`（impl 行与 `emit_impls`）、`DeclInstOps`
  （instance/ADT/closure glue）、`DeclEmitOps`（closure/default method）。
  互递归 helper 由 trait 方法表解决（Ct 无方法前向声明）；每个 impl 实测
  115/537/277/585/461/183 行，均 ≤600（夹具逐块校验）。
- `Emitter` 在三个产品入口构造 `DeclWriter` 并注入同一 `WriterContext`；
  `ShellWriter` 增加 `decl` 指针，声明调用改为 `self->decl->…`。
  `dfail`/`dfail_from` 是一行 facade 适配，无策略。
- 更名同步 `module.toml`、`types.tsv`、`p88_emit` 单元表、
  `b4_layout_check`、`lower_layout_check`、ref1/ref4 基线；p88 pin
  `emitter_after` 1728→1734（Emitter.h.ct 新增 writer 构造）。

## 5 M4 · `EntryWriter`（`931b9f8ee`）

`emit/EmitEntry.h.ct` 的规划上下文是文件级 `struct ct_EmitCtx g_ee`，行为是
42 个 `ct_EmitCtx *` 规划函数 + 27 个导出壳；header 闭包另带
`g_plan_hdr_state/cap/unit` 三个全局。M4 改为对象：

- 单元更名 `emit/EntryWriter.h.ct`。`EntryWriter` 直接持有绑定一次的上下文
  （`program`、`sym`、`arena`、`lay_units`、`lay_lives`、`nlay`、
  `emit_layout`、`lib_root`、`abi_n`、`abi_exports`）与 header 闭包状态
  （`plan_hdr_state/cap/unit`）。`ct_EmitCtx` 与 `g_ee` 删除；
  `bind()` 置 `plan_hdr_unit = -1`，`plan_reset()` 同样复位该 scratch。
- 42 个规划函数改为方法；27 个导出壳改为对象方法（`bind`、`plan_reset`、
  `plan_program`、`plan_abi`、`plan_map`、`plan_model`、`unit_needs_layer`、
  `unit_dead_builtin`、`inst_layout_owner`、`program`、`header`、`map`、
  `model`、`unit`、`unit_header`、`last_error`、`error_line`、`error_col`、
  `set_path`、`bind_units`、`bind_io_mask`、`clear_builtins`、`add_builtin`、
  `no_write`、`ntmp`、`set_user_trim`、`set_lir_body_hook`），按职责拆成 6 个
  窄 trait：`EntryWriterOps`、`EntryLayerOps`、`EntryShellOps`、
  `EntrySurfaceOps`、`EntryPlanOps`、`EntryGlueOps`；每个 impl 实测
  133/494/413/367/403/157 行，均 ≤600。
- 16 个无状态 grammar / spelling 适配器保留文件级自由函数并打
  `ct-free: pure`（不持入口状态）；`ee_lir_body` 作为
  `set_lir_body_hook` 的函数指针同理。入口对象只剩绑定上下文与 scratch。
- `build/EmitBoundary.type.ct` 持有唯一的 `static struct EntryWriter g_entry`，
  逐入口调用对象方法；对 `build/Module` 的 `emit_boundary_*` 纯数据签名不变。
- 更名同步 `module.toml`、`types.tsv`（`EmitEntry` row → `EntryWriter` value，
  删 `ct_EmitCtx` session 行）、`test/ref1/check_emit_entry.py`、two_instance
  夹具；p88 pin `emitted_after` 155995→156188。

## 6 对象与不变量

| 对象 | 落名 | 状态 |
| --- | --- | --- |
| `WriterContext` | `emit/EmitterCore.type.ct` | 产品上下文；纯数据、无 vtable |
| `ShellWriter` | `emit/ShellWriter.type.ct` + 5 个窄 trait | `ctx`、`decl`、46 个方法 |
| `DeclWriter` | `emit/DeclWriter.type.ct` + 6 个窄 trait | `ctx` + 去重/layout 状态，46 个方法 |
| `EntryWriter` | `emit/EntryWriter.h.ct` + 6 个窄 trait | 绑定上下文 + header scratch，69 个方法 |
| `LModule` | `lir/LModuleTypes.type.ct` | 新增 `plan` 字段；`lmod_reset` 保存/恢复 |

不变量：plan 跨 reset 存活且由 LModule 拥有；writer 只读 `ctx->plan`；一次
产品写入内 `ctx->out` 与 `host->env.out` 一致；`ctx->header` 与产品类别一致；
所有 writer 方法都在自己的对象/上下文上渲染，不读文件级 `g_*`；writer 对象只含
指针/标量，无嵌套 vptr 值字段（O2 M2b 的 LIR seam 约束）。

## 7 逐字节证据

`test/ref3/check_emit_objects.py --behaviour-only` 从当前源码重建 ct-ast
（seed → emit → cc），四组入口的 12 个产物 sha256 与基线逐字节一致：

| case | 入口 | 固定产物 |
| --- | --- | --- |
| S1 | `ct --emit-c` | `out.c` |
| S2 | `ct build --emit-c=single` | `greeter.c` |
| S3 | `ct build --emit-c=multi` | `main.c`、`ct_runtime.c/.h` |
| S4 | 默认 `ct build` | `greeter.c`、`Vec.c`、`String.c`、`Str.c`、三个 `.h` |

另外钉住一条诊断转录（`test/ast/errors/L31_14_assign.ct`，stderr sha256
`1c949289…`）与 S4 产物运行输出。M3、M4 各跑一次，均 **12/12 + 诊断 + 运行
输出一致**。`check-goldens-ast`（`CT_C_BOUNDARY=allow`）33/33；`test/ir/run.sh`
17 checks OK（含 `--ir=on` 自举树逐字节）。门禁在 `/tmp` 下的独立 TMPDIR 运行：
harness 把历史 fixture 复制到临时目录，若 TMPDIR 落在仓库内会被严格 C 边界
（仓库语料禁 `#include`）误判，与本片改动无关。

## 8 门禁（M4 最终树）

| 门禁 | 结果 |
| --- | --- |
| `check-all.sh` | **OK（10 道硬门禁绿）** |
| gate 1 `test/run.sh` | 4 passed, 0 failed |
| gate 7 `test/pkg/run.sh` | 168 passed, 0 failed |
| gate 8 `check-ast.sh` | **1860 passed, 0 failed, 7 skipped** |
| gate 9 `check-warnings.sh` | 748 ok, 0 failed |
| gate 10 `check-semantics.sh` | OK（24 assertions） |
| gate 11 `test/docs/check-docs.py` | OK（6079 links；旧 `EmitDecl`/`EmitEntry` 链接改到新单元并去掉失效行锚） |
| gate 12 `check-goldens-ast.sh` | 33/33（archive-manifest 46 files） |
| gate 13 `check-seed.sh` | OK：123 `.c` + 125 `.h`，两轮重建逐字节，手改负例红 |
| gate 14 `test/security/run.sh` | 10 PASS, 0 EXPECTED-FAIL |
| gate 15 `test/ast/lib_contract.sh` | 27 checks |
| `check-sanitizers.sh` | **OK（712 checks，无 sanitizer 报告）** |
| `test/ref3/check_emit_objects.py` | stage 4：31 checks；behaviour 4 checks |
| `p88_emit` / `p88_metrics` | 76 slices / 420 arms；9 passed，pin 1728→1734、155995→156188 |
| `tools/b4_layout_check.py` / `lower_layout_check.py` | `--check` 与 `--selftest` OK |
| `test/ref1/check_emit_entry.py` | OK（EntryWriter 拥有 plan context，Module 无 emit/lir 边） |

## 9 提交

| 提交 | 内容 |
| --- | --- |
| `ae33f1d90` | O3 设计（对象边界、分片、Ct 约束） |
| `6e8b4947c` | M0 红：结构夹具 + 基线红证（M1 前身） |
| `99665c4af` | M1：plan 归 `LModule` 字段，清 `g_plan` 双位置与死管道 |
| `843f3ac9e` | M2：`WriterContext` + `ShellWriter`，shell 自由函数 46→0 |
| `7423b8492` | M3/M4 红：`DeclWriter`/`EntryWriter` 状态归对象断言 |
| `4a391de72` | M3：`DeclWriter`，`EmitDecl` 自由函数 46→0，状态入字段 |
| `931b9f8ee` | M4：`EntryWriter`，`ct_EmitCtx g_ee` 归对象，69 个方法 |
| `2f2520fbe` | p88 夹具适配 `DeclWriter` 方法对象（76 切片/420 arms 保持） |
| 本报告提交 | 报告、计划/roadmap 状态 |

## 10 未完成 / 边界

1. **`EmitWriters` 未对象化**（7,661 行递归簇）：归 O6，本片只由
   `ShellWriter` 调用。
2. **264 处 `lmod_plan_*()` getter 未逐点换参**：`WriterContext.plan` 已是显式
   注入点，逐点改成 `plan->row_count()` 属 O6 的 plan 对象化（设计 §4）。
3. `EntryWriter` 保留 16 个无状态 `ct-free: pure` 自由函数（grammar/spelling
   适配），不持入口状态；这与设计 §2 的“对象只持有状态”一致。
4. `DeclWriter` 的 layout 数组与 `EntryWriter` 的 header scratch 仍用
   realloc，进程生命周期内不释放（与改造前全局行为一致）。
5. 未 push、未 bump、未打 tag；`bootstrap/ct-ast` 在 M3/M4 两个提交内各重生成
   一次，seed 为源码定点。
