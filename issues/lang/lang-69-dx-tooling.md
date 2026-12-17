# LANG-69 · DX 工具链：LSP/fmt/test/tree-sitter

| 项 | 值 |
| --- | --- |
| 模块 | tooling / DX |
| 严重度 | P2（采用率） |
| 状态 | **open** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 触发 | deferred（[D-089](../../docs/decisions/D-089.md) 触发条件 + 最小起步；**`ct fmt` MVP 定形已提前**：[D-34](../../docs/planning/task-dispatch-2026-12-13.md)/[D-35](../../docs/planning/task-dispatch-2026-12-13.md) 2026-12-17 USER 方案 A + 冲突修正——本窗内完成 MVP 定形（不含锁形）；首次全量锁形重锚 **03-06 迁移批收口**（源码线独占）；06-01～06-19 M3 后最终复核锁形） |
| 窗口 | **tools 线 01-22～01-28**（D-24 2026-12-16 USER 批准 + D-34 扩容：SH-177/194/208 提前后腾空的窗；tools 线不占 selfhost 单写者；窗内仅 fmt MVP 定形，锁形另锚 03-06） |
| 来源 | [现代性评估](../../docs/reviews/2026-12-11-antigravity-modernity-evaluation.md) |

## 背景

`editors/` 只有 README/LICENSE；无内置：

- LSP；
- `ct fmt`；
- `ct test`；
- `ct doc`；
- Tree-sitter grammar。

## 目标

- 最小 LSP：诊断、跳转、补全；
- `ct fmt`：稳定格式化；
- `ct test`：测试发现/运行；
- Tree-sitter/编辑器语法；
- 复用 `--diagnostics=json`/`--emit-model`。

## 验收

- VS Code/Neovim 至少一个客户端可用；
- 格式化幂等；
- 测试运行器零依赖；
- 不改变编译器语义。

## 优先级

先 LSP + fmt，再 test/tree-sitter。
