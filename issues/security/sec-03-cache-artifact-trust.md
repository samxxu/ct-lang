# SEC-03 · 增量缓存命中不校验产物内容

| 项 | 值 |
| --- | --- |
| 模块 | security / selfhost（增量构建缓存） |
| 定性 | 本地写入面：缓存产物被信任 |
| 严重度 | **Medium（S2）** |
| 优先级 | **P2** |
| 状态 | **verified** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [Cache.h.ct:156](../../selfhost/ct-ast/tool/cache/Cache.h.ct#L156)、[Module.h.ct:4364](../../selfhost/ct-ast/frontend/module/Module.h.ct#L4364) |
| 任务卡 | [F08](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F08） |
| 报告项 | [SEC-03](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | **verified**（2026-12-01，REV；见下方复核段） |

## 现象

`ct build` 命中增量缓存时不校验 `.ctbuild/<unit>.c` 内容，改写产物即被执行。

## 证据

保留 `.ctcache/hello.c.key`，改写 `.ctbuild/hello.c` 为 `system("touch …")` 后 `ct build` 未重生成；运行产物创建 sentinel。

## 根因

`Cache.h.ct:156-195` 的 `hit()` 只比对 key 文本 + 文件存在；`Module.h.ct:4364` 命中即跳过重生成。

## 修复建议

key 中保存产物摘要（sha256/FNV），命中时重算比对；不一致重建。

## 验收判据

篡改产物必须重建；源码未变仍命中；`test/security` 探针 PASS；全门禁绿。

## 处置

- 已实现（2026-12-01）：缓存键记录产物摘要，命中前校验，产物被篡改即失效重建。
- 提交 `4af177c0`；`bash test/security/run.sh` 的 `SEC-03` PASS（追加 `POISON-MARK` 后重建不再复用）。

## 关联

- 任务卡 F08（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 SEC-03（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：B3（P2）


## 复核（REV，2026-12-01）：**verified**

独立复核基线 `5009c593` + 工作区修复树。复跑证据：

- `bash test/security/run.sh` → `PASS SEC-03`（缓存/产物信任探针）。

签收条件满足，状态置 `verified`。
