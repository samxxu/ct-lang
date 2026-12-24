# LANG-62 · 生命周期/悬垂诊断加强

| 项 | 值 |
| --- | --- |
| 模块 | language（类型/借用诊断） |
| 定性 | 改进方向：局部生命周期诊断，不引入 borrow checker |
| 严重度 | P2 |
| 锚点 | `v1.7.0`，2026-12-11 |
| 状态 | **open** |
| 窗口 | **M4 窗 03-23～04-30**（D-68 2026-12-24 前移，原 provisional 06-22～07-31；设计输入 01-27～02-06 不变；依赖 M3 窗 02-12～03-06） |
| 来源 | [Antigravity 处置](../../docs/reviews/2026-12-11-antigravity-disposition.md) |

## 1 现象

- `Str`、slice、interface 值可悬垂；
- 非 immortal `Str` 进容器目前只有 warning；
- 调用方可能保存借用视图越过 owner 生命周期。

## 2 目标

- 加强 `Str`/slice/interface 的**局部**逃逸/生命周期诊断；
- 容器存非 owning 视图维持 warning（1.x 不收紧为硬错）；
- 明确“借用不得跨 owner 生命周期”的契约；
- **不做 borrow checker**，只做局部、可判定的诊断；跨过程/跨单元显式列为非目标。

## 3 验收

> 口径：按 LANG-70 D1–D8（USER 2026-12-12 确认），见 [memory-model](../../docs/memory-model.md) §7。

- 返回局部 owning 视图、临时接收者视图返回/绑定局部：固定 warning（`ct check` 升 error）；
- 非 immortal `Str` 存 `Vec`/`Option`/ADT/全局/`static`：维持 warning，不升级硬错；
- 安全形态（owner 在作用域内、immortal 字面量、参数/字段借用）不误报；
- 与 `borrow`/`Handback` 契约一致；
- 不改 C ABI、不改 `Str` 布局；
- `goto` 跨 `own` 在 M4 改硬错；跨过程/跨单元生命周期明确不做；
- 正负例（含“跨过程不被诊断”负例）。

## 4 不做

- 不做完整借用检查器；
- 不追踪跨线程生命周期；
- 不改 `Str` 布局；
- 不把 warning 全部升 error。
