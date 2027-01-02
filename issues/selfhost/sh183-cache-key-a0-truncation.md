# SH-183 · Cache key `" A0"` 中段截断导致陈旧缓存命中

| 项 | 值 |
| --- | --- |
| 模块 | build / Cache |
| 严重度 | **P1**（正确性：陈旧缓存命中） |
| 状态 | **verified** |
> **状态更新（2026-12-22 planning 线径行，账实核查 R2）**：验收项逐条对应提交 c036c2439（红证）、008b8561e（修复 + seed 再生成）；REV 复核窗签收挂账。
| 窗口 | **审计快赢包**（GATE-SEC 窗前置段，见 §5.2；USER 批 2026-12-13，[D-094](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-094.md)） |
| 锚点 | `v1.7.11` worktree，2026-12-13 |
| 来源 | [bootstrap C 审计处置](../../docs/reviews/2026-12-13-bootstrap-c-audit-disposition.md) R-4（外部报告 P1-4，本地复核确认） |

## 现象

`bootstrap/ct-ast/Cache.c:600`（HEAD `155caf583` 复核 `:596`；上游 `selfhost/ct-ast/build/Cache.h.ct`）：

```c
amp = strstr(buf, " A0");
if (amp) { (*amp) = 0; w -= 3; }
```

`keep == 0` 时用 `strstr` 从头扫描截去 `" A0"` 尾注；但 `nsroot` 和 `path`
在格式串里先于尾注出现。路径中任意位置含子串 `" A0"`（如 `/work/Rev A0/app.ct`）
会把 key 从路径中间截断，丢掉后续 `S<mtime.size>`、`I<imports>`、`K<dep>` 字段，
造成不同输入命中同一 key 的**陈旧缓存**。

## 修复方向

- `keep == 0` 时直接从 `snprintf` 格式串省略 `" A%lu"`；或
- 从尾部截断（`buf + w - 3`），不从头部扫描。

**pass-2 审计补证（2026-12-13）**：报告补 live-repro——`/tmp/.../proj A0/` 下
Build1（`VERSION_1`）→ 改源 + mtime+5s → Build2 假命中仍输出 `VERSION_1`；
且确认为**默认 `ct build` 路径**（非 `--emit-c` 特例，`Module.c` keep==0 默认）。

## 验收

- 正例：路径含 `" A0"` 的构建→修改依赖→重建，缓存必须失效重算；
- 路径不含 `" A0"` 时行为与现状逐字节一致；
- 上游 `.ct` 修改后经 [gen-seed.sh](../../selfhost/gen-seed.sh) 再生成，禁手改 `bootstrap/ct-ast/`；
- `check-all` 绿；seed 两轮逐字节。

## 处置（DEV，2026-12-20）

- 修复：`Cache.key` 的 `keep == 0` 路径不再用 `strstr(buf, " A0")` 从头扫描，改为按 snprintf 的定长尾部 `w -= 3; buf[w] = 0` 去掉固定 ` A0` 组件；路径中的 `" A0"` 不再截断 key。
- 红证：`test/ast/sh183_cache_key_a0.sh`（`baseline: 5f93fe3b4`，修复前失败：`path truncated`）。
- 绿灯：`CT_HARNESS_TEMP_ALLOW=1 bash test/ast/sh183_cache_key_a0.sh <ct-ast>` 通过；`check-seed` 两轮逐字节；`check-all` 16 硬门禁通过（p88 当前 emitted_after 重 pin 为 193238）。
