# LANG-71 · 显式 `unsafe` 边界

| 项 | 值 |
| --- | --- |
| 模块 | language / C boundary |
| 严重度 | P1 |
| 状态 | **open** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 窗口 | M3：02-01～02-12（provisional） |
| 来源 | [MEM-OWN](../../docs/planning/memory-model-roadmap.md) |

## 目标

把以下操作收进显式 `unsafe`：

- 裸指针解引用；
- C 函数调用；
- `#ct-raw`；
- 手工内存操作；
- FFI 回调 context。

## 验收

- safe 代码不能裸解引用；
- unsafe 块可搜索/审计；
- 不要求全量 Rust 生命周期；
- 与 `.m.ct`/`.shim` 边界一致；
- 负例/迁移窗。
