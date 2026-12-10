# SH-154 · `system/popen` 外部命令调用的注入面审计

| 项 | 值 |
| --- | --- |
| 模块 | selfhost / build / pkg |
| 严重度 | P1（安全审计） |
| 状态 | **open** |
| 窗口 | **F4：12-15～12-17 审计** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 来源 | [Antigravity 源码审计](../../docs/reviews/2026-12-11-antigravity-source-audit-evaluation.md) A-4 |

## 现象

构建/包管理器通过 shell 字符串调用 `cc`、`git` 等外部工具，使用 `system/popen`。
`CcCommand` 对 flags 做了分词/元字符拒绝，但其他调用点未逐一证明。

## 目标

- 枚举所有 `system/popen` 调用；
- 判断路径/参数是否可被用户输入影响；
- 证明 `cc`/`git` 调用不具备命令注入；
- 必要时改为 `fork/execvp` 或严格转义。

## 验收

- 调用点清单：位置、输入来源、是否 shell；
- 恶意路径/参数负例；
- 不可注入的证据或修复；
- 不改变正常构建/包行为。
