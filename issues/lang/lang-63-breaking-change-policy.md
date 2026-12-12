# LANG-63 · 破坏性语法变更的弃用窗政策

| 项 | 值 |
| --- | --- |
| 模块 | process / language |
| 定性 | 流程改进：breaking change 必须有弃用/迁移 |
| 严重度 | P2 |
| 锚点 | `v1.7.0`，2026-12-11 |
| 状态 | **open**（政策 proposed；EDITOR 2026-12-12 复核未签，见政策 §7） |
| 窗口 | backlog；与下一个 MAJOR/MINOR 规划绑定 |
| 来源 | [Antigravity 处置](../../docs/reviews/2026-12-11-antigravity-disposition.md) |

## 1 现象

`v1.5.0` 把静态调用 `Type.name()` 硬切到 `Type::name()`，无弃用窗；
用户在 minor 内遇到 breaking syntax。

## 2 目标

- 破坏性语法变更至少一个 MINOR 的 warning 过渡；
- 提供固定 sed 或手工迁移配方；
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

实现任务已按 [DEV 执行版](../../docs/planning/lang63-implementation.md) 派给 DEV。

DEV 已提交：

- `21dc6336b` 红测试；
- `b53be4eab` 实现。

证据：12 条定向测试全过；`g_deny_deprecated` 偏离已由 ARCH 接受并写入 §9。

LANG-63 在 REV 复核与 EDITOR 复签前保持 open。

## 7 REV 打回（2026-12-12）

- 判定：**reopened**；
- 原因：`p88/metrics` +66 由本改动引入，不是既有无关红；测试未进真门禁；
- 修复清单：[lang63-implementation.md §10](../../docs/planning/lang63-implementation.md)；
- 未修完不得关闭。

## 8 修复完成（DEV 2026-12-12）

- `0fa46fbc4`、`97a85be6c`、`94f7a1c8f`；
- `check-ast: 1894/0/6`；p88metrics 9/0；
- 12 条定向测试绿；测试已进 check-ast；
- REV 已 verified；政策改为 deny-only，待 EDITOR 复签。

## 5 不做

- 不追溯改写 v1.5.0 历史；
- 不为所有变更强制 deprecation；
- 不改已发布 tag。

## 6 EDITOR 复核（2026-12-12，未签）

本 issue 保持 **open**，政策保持 **proposed**。已收窄：删除 `--deny-warnings`/`--allow-deprecated`/`ct migrate`，改用 `--check-level=error`、固定 `deprecated:` 文本、手工配方。但 §5 负例仍不可运行：

- `ct check` 不接受 `--check-level`（只允许 `build`/`compile`）；
- `ct build --check-level=error` 对 `deprecated_warn` 不升级（`T a[]` 仍 warning、rc=0）；
- 实际 warning 没有 `deprecated:` 前缀；
- `T a[]` 在 `ct check` 下是 error；
- §5 的 `grep -v deprecated` 不是可失败断言。

详见 [政策 §7](../../docs/process/breaking-change-policy.md)。满足后由 EDITOR 复签，再由 REV 按台账规则关闭本 issue。
