# LANG-63 · 破坏性语法变更的弃用窗政策

| 项 | 值 |
| --- | --- |
| 模块 | process / language |
| 定性 | 流程改进：breaking change 必须有弃用/迁移 |
| 严重度 | P2 |
| 锚点 | `v1.7.0`，2026-12-11 |
| 状态 | **open**（政策 proposed，待 EDITOR 签） |
| 窗口 | backlog；与下一个 MAJOR/MINOR 规划绑定 |
| 来源 | [Antigravity 处置](../../docs/reviews/2026-12-11-antigravity-disposition.md) |

## 1 现象

`v1.5.0` 把静态调用 `Type.name()` 硬切到 `Type::name()`，无弃用窗；
用户在 minor 内遇到 breaking syntax。

## 2 目标

- 破坏性语法变更至少一个 MINOR 的 warning 过渡；
- 提供 `ct migrate` 或固定 sed 配方；
- CHANGELOG 明确 breaking；
- 例外需 decision + 用户签字。

## 3 验收

- 政策写入版本/变更流程文档；
- 下一次 breaking change 有 warning/migration 证据；
- 不允许“minor 直接硬切”作为默认；
- 旧写法 warning 文案固定。

## 4 政策草案

- 弃用窗：1 个 MINOR warning，下个 MAJOR 硬切；
- 政策文本：[docs/process/breaking-change-policy.md](../../docs/process/breaking-change-policy.md)；
- 例外必须有 decision + USER 签字；
- 未签前 LANG-63 不关闭。

## 5 不做

- 不追溯改写 v1.5.0 历史；
- 不为所有变更强制 deprecation；
- 不改已发布 tag。
