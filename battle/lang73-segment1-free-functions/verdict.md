# battle/lang73-segment1-free-functions 裁决（EDITOR）

判决：**采 B**：Driver/Diag 保持 `.h.ct`，段 1 只迁其余 11 个无顶层函数的单元；修订段 1 清单、count 与 readiness。callback/ffi 顶层函数不得为段 1 改名而擅自方法化或去标签；Driver/Diag 的迁移留待 M1/B6 或后续明确决策。

## 理由

- Q1 已签收 callback/ffi 定义留在 `.h.ct`，其旧“`.h.ct` 归零”措辞已承认需要迁移设计重写；
- `.type.ct` 硬拒绝顶层函数；硬迁 13 会直接失败；
- 方法化 4 个历史入口会扩大 SH-209/SH-195 的范围，且触及外部入口/hook；
- 段 1 的实际可机械集合为 11；先完成 11 并为 Driver/Diag 留记录，是风险最小路径。

## 后续

1. 修订 `lang73-segment1-readiness.md` 的 13 清单与段计划（11 个迁移 + Driver/Diag 保留及原因）；
2. 段 1 只迁 11；复跑 check-seed/g1/相关门禁；
3. Driver/Diag 的 callback/ffi 函数待 M1/B6 单独立项处理，不静默方法化。
