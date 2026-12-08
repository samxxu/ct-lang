# REF-3 O3 · 发射器 writer 对象化执行报告（M1/M2 部分交付）

| 项 | 值 |
| --- | --- |
| 范围 | `g_plan` 清除（M1）；`EmitShell` → `WriterContext`/`ShellWriter`（M2） |
| 基线 | `c0c968b14`（v1.4.0，O2 收口） |
| 分支 | `issue/ref3o3` |
| 性质 | 纯结构重构；不改用户语法、诊断、生成 C 字节、用户可见 C ABI |
| 设计 | [ref3-o3-emit-design.md](ref3-o3-emit-design.md) |
| 状态 | **M0/M1/M2 已交付；M3（`DeclWriter`）/M4（`EntryWriter`）未开** |
| 验收 | `python3 test/ref3/check_emit_objects.py`；`selfhost/check-all.sh`；`selfhost/check-seed.sh` |

## 1 M0 红（结构夹具）

`test/ref3/check_emit_objects.py` 分 stage 1–4，对应设计 §3 的四片。M0 提交
`212c43f7e` 在父提交 `d5a34613a` 的归档上运行 `--stage 4 --structure-only`：
**FAIL（15 of 15）**，原始输出在提交正文。行为侧在基线树上确认 12 个产物
sha256 与夹具表一致——红的是对象边界，不是产品差异。

## 2 M1 · `g_plan` 清除（`a137e7797`）

- `LModulePlan` 声明前移，`LModule` 增加 `struct LModulePlan plan;` 字段；
  `lmod_reset` 先保存、memset 后写回，plan 仍按 S8 契约跨 per-unit reset 存活。
- `lir/LModule.h.ct` 的 `static struct LModulePlan g_plan` 删除，全部读写改
  `g_lir.plan`；`lmod_plan_get()` 返回 `&g_lir.plan`（writer 注入点）。
- `emit/EmitShell.h.ct` 的 `pub struct LModulePlan *g_plan` 删除。发射侧只有
  `ct_emit_bind_plan` 一处赋值、没有读者；同一条死管道
  `ct_emit_entry_bind_plan` / `emit_boundary_bind_plan` 及 Module 调用一并删除。

结果：源码中 `g_plan` **2 处 → 0 处**；plan 归对象字段，删掉 6 行死管道。

## 3 M2 · `WriterContext` + `ShellWriter`

- `emit/EmitterCore.h.ct` 新增 `pub struct WriterContext`：`host`、`plan`、
  `out`、`path`、`unit`、`header`、`slice_used`。它是 writer 与 facade 之间的
  注入缝；`plan` 由构造方注入，writer 不改写它。
- `emit/EmitShell.h.ct` 更名 `emit/ShellWriter.h.ct`；`int unused` 空壳删除。
  `ShellWriter` 只持有 `struct WriterContext *ctx`，方法表拆成 5 个窄 trait：
  `ShellWriterOps`（产品/入口）、`ShellHeaderOps`（头文件可见性判断）、
  `ShellHeaderWriteOps`（头文件布局/正文）、`ShellCellOps`（Box/element/ADT/
  struct 发射）、`ShellGlueOps`（impl/instance glue）。每个 `impl` 块
  **≤600 行**（实测 444/363/279/591/515）。
- 46 个 `foo(struct Emitter *self, ...)` 自由函数改为方法；宿主状态访问改为
  `self->ctx->host->...`；同单元互调用改为 `self->method(...)`；跨单元
  `EmitDecl`/`EmitWriters` 调用传 `self->ctx->host`。Ct 的方法无前向声明，
  互递归 helper 由 trait 方法表解决（设计 §2）。
- `Emitter` facade 在 `emit_program`/`emit_unit`/`ct_emit_unit_header` 构造
  `WriterContext` + `ShellWriter`，文件生命周期仍归 facade（`.c` 由
  `emit_unit` 打开/关闭，`.h` 由 `write_unit_header` 自己打开/关闭）。
- `g_slice_used` 从 shell 单元移到 `Emitter`（facade 持有绑定），经
  `WriterContext.slice_used` 注入；shell 不再读跨单元全局。
- 4 个错误/不变量适配方法（`wfail`/`wfail_from`/`wfail_from_col`/
  `winvariant_check`）：Ct 只对指针变量解析 trait 方法，不对成员链解析；
  适配器各一行，把 host 指针交给 facade，无策略。

结果：shell 单元自由函数 **46 → 0**，空壳 **1 → 0**，跨单元 `g_slice_used`
读取 **1 → 0**。

## 4 对象与不变量

| 对象 | 落名 | 状态 |
| --- | --- | --- |
| `WriterContext` | `emit/EmitterCore.h.ct` | 产品上下文；纯数据、无 vtable |
| `ShellWriter` | `emit/ShellWriter.h.ct` + 5 个窄 trait | `ctx`、46 个方法；每个 impl ≤600 行 |
| `LModule` | `lir/LModuleTypes.h.ct` | 新增 `plan` 字段；`lmod_reset` 保存/恢复 |

不变量：plan 跨 reset 存活且由 LModule 拥有；writer 只读 `ctx->plan`；一次
产品写入内 `ctx->out` 与 `host->env.out` 一致；`ctx->header` 与产品类别一致；
所有 shell 方法都在 `ctx` 上渲染，不读文件级 `g_*`；writer 对象只含指针，
无嵌套 vptr 值字段（O2 M2b 的 LIR seam 约束）。

## 5 逐字节证据

`test/ref3/check_emit_objects.py --behaviour-only` 从当前源码重建 ct-ast
（seed → emit → cc），四组入口的 12 个产物 sha256 与基线逐字节一致：

| case | 入口 | 固定产物 |
| --- | --- | --- |
| S1 | `ct --emit-c` | `out.c` |
| S2 | `ct build --emit-c=single` | `greeter.c` |
| S3 | `ct build --emit-c=multi` | `main.c`、`ct_runtime.c/.h` |
| S4 | 默认 `ct build` | `greeter.c`、`Vec.c`、`String.c`、`Str.c`、三个 `.h` |

另外钉住一条诊断转录（`test/ast/errors/L31_14_assign.ct`，stderr sha256
`1c949289…`）与 S4 产物运行输出。`check-goldens-ast`（`CT_C_BOUNDARY=allow`）
33/33；`test/ir/run.sh` 17 checks OK（含 `--ir=on` 自举树逐字节）。

## 6 门禁

| 门禁（M2 最终树） | 结果 |
| --- | --- |
| `check-all.sh` | **OK（10 道硬门禁绿）** |
| gate 1 `test/run.sh` | 4 passed, 0 failed |
| gate 7 `test/pkg/run.sh` | 168 passed, 0 failed |
| gate 8 `check-ast.sh` | **1860 passed, 0 failed, 7 skipped** |
| gate 9 `check-warnings.sh` | 748 ok, 0 failed |
| gate 10 `check-semantics.sh` | OK（24 assertions） |
| gate 11 `test/docs/check-docs.py` | OK（6079 links；12 份历史 review 的旧路径链接改到新单元，去掉失效行锚） |
| gate 12 `check-goldens-ast.sh` | 33/33（archive-manifest 46 files） |
| gate 13 `check-seed.sh` | OK：123 `.c` + 125 `.h`，两轮重建逐字节，手改负例红 |
| gate 14 `test/security/run.sh` | 10 PASS, 0 EXPECTED-FAIL |
| gate 15 `test/ast/lib_contract.sh` | 27 checks |
| `check-sanitizers.sh` | 712 checks，无 sanitizer 报告 |
| `test/ir/run.sh` | OK（17 checks；TIR 130 units / LIR 123 units self-host 树逐字节） |
| `test/ref3/check_emit_objects.py` | stage 2 18 checks；behaviour 4 checks |
| `p88_metrics.sh` | 9 passed，0 failed（pin 1728 / 155995） |
| `check-codegen-quality` / `check-emit-size` | OK（15 corpus；37 checks） |
| `unit-name-lint` | 8 units，0 violation |
| `module_check --check --recursive` | 126 units / 14 modules / 0 cycle |

## 7 提交

| 提交 | 内容 |
| --- | --- |
| `d5a34613a` | O3 设计（对象边界、分片、Ct 约束） |
| `212c43f7e` | M0 红：结构夹具 + 基线红证 |
| `a137e7797` | M1：plan 归 `LModule` 字段，清 `g_plan` 双位置与死管道 |
| `b0053b78c` | M2：`WriterContext` + `ShellWriter`，shell 自由函数 46→0 |
| 本报告提交 | 报告、计划/roadmap 状态 |

## 8 未完成 / 边界

1. **M3 `DeclWriter` 未开**：`emit/EmitDecl.h.ct` 仍是 `int unused` 空壳 +
   57 个 `Emitter *` 自由函数；其 `g_life_proto_seen` / `g_adt_layout_state` /
   `g_inst_layout_state` 尚未归对象。夹具 stage 3 仍红。
2. **M4 `EntryWriter` 未开**：`emit/EmitEntry.h.ct` 的 `ct_EmitCtx g_ee` 仍是
   文件级上下文；夹具 stage 4 仍红。
3. **plan getter 注入未逐点替换**：264 处 `lmod_plan_*()` 仍读 LModule 对象上
   的访问器；`WriterContext.plan` 已是显式注入点，逐点改成
   `plan->row_count()` 归 O6 的 plan 对象化（设计 §4）。
4. `EmitWriters`（7,661 行递归簇）按计划归 O6，本片未动。
5. 未 push、未 bump、未打 tag。
