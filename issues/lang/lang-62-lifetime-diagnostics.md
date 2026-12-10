# LANG-62 · 生命周期/悬垂诊断加强

| 项 | 值 |
| --- | --- |
| 模块 | language（类型/借用诊断） |
| 定性 | 改进方向：局部生命周期诊断，不引入 borrow checker |
| 严重度 | P2 |
| 锚点 | `v1.7.0`，2026-12-11 |
| 状态 | **open** |
| 窗口 | backlog；不插队 REF-3c/质量门禁 |
| 来源 | [Antigravity 处置](../../docs/reviews/2026-12-11-antigravity-disposition.md) |

## 1 现象

- `Str`、slice、interface 值可悬垂；
- 非 immortal `Str` 进容器目前只有 warning；
- 调用方可能保存借用视图越过 owner 生命周期。

## 2 目标

- 加强 `Str`/slice/interface 的逃逸/生命周期诊断；
- 容器存非 owning 视图逐步收紧；
- 明确“借用不得跨 owner 生命周期”的契约；
- **不做 borrow checker**，只做局部、可判定的诊断。

## 3 验收

- 返回/保存借用视图越过 owner：固定诊断；
- 容器存非 owning 视图：warn/error 口径明确；
- 安全形态（owner 在作用域内、immortal 字面量、参数/字段借用）不误报；
- 与 `borrow`/`Handback` 契约一致；
- 不改 C ABI；
- 正负例。

## 4 不做

- 不做完整借用检查器；
- 不追踪跨线程生命周期；
- 不改 `Str` 布局；
- 不把 warning 全部升 error。
