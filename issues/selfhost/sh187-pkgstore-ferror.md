# SH-187 · PkgStore 拷贝循环未查 `ferror()`（读错误当 EOF）

| 项 | 值 |
| --- | --- |
| 模块 | pkg / PkgStore |
| 严重度 | P2（健壮性：I/O 错误被静默当成功） |
| 状态 | **open** |
| 窗口 | **审计快赢包**（GATE-SEC 窗前置段，见 §5.2；[D-094](../../docs/decisions/D-094.md)） |
| 锚点 | `v1.7.11` worktree，2026-12-13 |
| 来源 | [bootstrap C 审计处置](../../docs/reviews/2026-12-13-bootstrap-c-audit-disposition.md) R-8（外部报告 P2-7，本地复核确认） |

## 现象

`bootstrap/ct-ast/PkgStore.c:1203` 起的文件拷贝循环：`fread()` 返回 0 即退出
循环并 `return 0`（成功）；全文件 0 处 `ferror()`。源文件读错误（权限、I/O 故障）
被静默当作 EOF，产生截断的目标文件且安装报告成功。

## 修复方向

循环退出后检查 `if (ferror(in)) { fclose(in); fclose(out); return -1; }`
（上游 `pkg/PkgStore.h.ct`）。

## 验收

- 读错误注入负例（不可读源文件）→ 拷贝返回非 0 且不产出截断文件；
- 正常拷贝行为逐字节不变；
- 上游 `.ct` 修改 + seed 再生成；`check-all` 绿。
