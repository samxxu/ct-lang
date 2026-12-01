# SEC-14 · 安装器跟随预置符号链接覆盖文件

| 项 | 值 |
| --- | --- |
| 模块 | security / install |
| 定性 | 本地写入面：符号链接跟随 |
| 严重度 | **Medium（S2）** |
| 优先级 | **P2** |
| 状态 | **open** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [install.sh:143](../../install.sh#L143) |
| 任务卡 | [F14](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F14） |
| 报告项 | [SEC-14](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | 待修复（open）。修复后在「处置」段记录提交/测试，状态保持 `open` 直到 REV 复核为 `verified`。 |

## 现象

`install.sh` 用 `cat > "$prefix/ct"` 跟随预置符号链接，覆盖任意文件。

## 证据

`prefix/ct -> victim`；安装后 victim 被启动器内容覆盖，installer `exit=0`。

## 根因

`install.sh:143-169` 直接重定向写。

## 修复建议

写前 `test ! -L`；写临时文件后 `mv -f` 原子替换；所有 prefix 写入统一 helper。本卡后置于 F02a（同一 `install.sh`），复用其安全写 helper（O9）。

## 验收判据

预置链接时安装报错且 victim 不变；正常安装成功；`check-install` 绿。

## 处置

- 已实现（2026-12-01）：安装器在写入 prefix / payload 前 `test -L` 拒绝符号链接，链接存在即报错，victim 不被改写。
- 提交 `81c88b5b`；`bash selfhost/check-install.sh` 绿（正常安装路径成功）。

## 关联

- 任务卡 F14（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 SEC-14（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：B3（P2）

