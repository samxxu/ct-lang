# SH-209 · 架构卫生 backlog（有状态伪命名空间 / 未声明依赖 / 内部 void* / 伪 ffi-entry）

| 项 | 值 |
| --- | --- |
| 模块 | selfhost/ct-ast（多文件）+ ctc（固有方法递归） |
| 严重度 | P2/P3（卫生 backlog，不阻塞在途） |
| 状态 | **open** |
| 窗口 | **S7 后队列**（2027-07-06 起定序；须在 S6/S7 收口后动工防改名冲突；已并入 [S7 后队列定序草案](../../docs/planning/post-oo-queue-ordering.md) **P3 波次**——DG-14 随 LANG-73 M1） |
| 锚点 | `68c345c71`，2026-12-14 |
| 来源 | 2026-12-14 狗粮化评审 DG-09/DG-10/DG-11/DG-14（[评审报告](../../docs/reviews/2026-12-14-selfhost-dogfooding-review.md) §B/§D/§G） |

## 内容（四子项）

1. **DG-09 有状态伪命名空间**：55 个零字段 struct 直接读写文件级 `g_*`（最大 `ct_PkgCommandNs` 312 方法→`g_pkg`），对 `check-naming.py` 的 `ns_behavior=0` 隐形——迁移为真实例对象持有字段；**99.4% 单实现 trait**（唯一多实现 `FieldRowOps`）源于 12 方法帽与递归 vtable 变通——需 ctc 支持固有方法递归调用后塌缩；
2. **DG-10 未声明依赖**：`lir` import `grammar::Parser`（CallTemps）但 `lir/module.toml` 未声明——改经 `LowerConfig`/`LowerEntry` 传递；
3. **DG-11 内部 void\* 与跨边界 free 阶梯**：307 处内部 `void *`（63.2%）→ 类型化指针/`FILE *`；56 个零本地分配却反复 `free()` 的函数（`StmtMatch:1925` 22 连 free）→ `String` + `errdefer`；
4. **DG-14 伪 ffi/entry**：32 个无外部 C 调用方的内部包装（13 `ct_amalgam_*` + 19 `ct_module_*`）→ 方法化，随 LANG-73 M1 设计一并评估。

## 验收

- 每子项独立验收：`ns` 迁移后 `check-naming`/`g1` 全绿；`lir/module.toml` 与 import 一致；`void *` 内部计数下降；伪标签清零；
- 与 SH-195（D2/D3/D4）、SH-207（types.tsv）定序协调，避免同文件双线改。
