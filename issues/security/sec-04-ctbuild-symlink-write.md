# SEC-04 · `.ctbuild` 符号链接跟随导致任意文件写

| 项 | 值 |
| --- | --- |
| 模块 | security / selfhost（生成 C 落盘） |
| 定性 | 本地写入面：符号链接跟随 |
| 严重度 | **Medium（S2）** |
| 优先级 | **P2** |
| 状态 | **open** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [Emitter.h.ct:1295](../../selfhost/ct-ast/backend/emit/Emitter.h.ct#L1295)、[Module.h.ct:4523](../../selfhost/ct-ast/frontend/module/Module.h.ct#L4523) |
| 任务卡 | [F09](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F09） |
| 报告项 | [SEC-04](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | 待修复（open）。修复后在「处置」段记录提交/测试，状态保持 `open` 直到 REV 复核为 `verified`。 |

## 现象

`.ctbuild` 或其内 `.c` 为符号链接时，`ct build` 跟随链接覆盖目标文件。

## 证据

`.ctbuild/k.c -> ../victim.txt`；`ct build` 后 `victim.txt` 变成生成的 C 内容。

## 根因

`Emitter.h.ct:1295` 用 `fopen(..., "w")` 直接写；`Module.h.ct:4523` 的 shim 拷贝同理；目录本身也可为链接。

## 修复建议

写前 `lstat`，目标存在且非普通文件即报错；用 `O_CREAT|O_EXCL|O_NOFOLLOW` 或临时文件 + `rename`。

## 验收判据

预置链接时构建报错且 victim 不变；普通构建正常；全门禁绿。

## 处置

- 已实现（2026-12-01）：`.ctbuild` / 产物写入前拒绝符号链接，预置链接时构建失败且链接目标不被改写。
- 提交 `4af177c0`；`bash test/security/run.sh` 的 `SEC-04` PASS（`out/main.c` 预置链接后 victim 文本不变）。

## 关联

- 任务卡 F09（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 SEC-04（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：B3（P2）

