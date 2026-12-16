# LANG-69 · DX 工具链：LSP/fmt/test/tree-sitter

| 项 | 值 |
| --- | --- |
| 模块 | tooling / DX |
| 严重度 | P2（采用率） |
| 状态 | **open** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 触发 | deferred（[D-089](../../docs/decisions/D-089.md) 触发条件 + 最小起步；**T4**：SH-195 收口 + LANG-73 迁移完成即立项 `ct fmt` 定形步，post-oo 定序 P4） |
| 窗口 | **tools 线 01-22～01-24**（D-24 2026-12-16 USER 批准：SH-177/194/208 提前后腾空的窗；tools 线不占 selfhost 单写者；DX 基建起步范围见卡，`ct fmt` 定形步仍按 T4 触发） |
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
