# SH-191 · StmtMatch pattern 缓冲 `-Wformat-truncation`（GCC 12；check-seed 门工具链脆弱）

| 项 | 值 |
| --- | --- |
| 模块 | grammar / StmtMatch |
| 严重度 | **待复核**（GCC 12 环境未本地可得；clang 无警告） |
| 状态 | **verified** |
| 触发 | CI 增加 GCC 12 job 或受控 Linux 容器复核：确认警告存在 → 修复（并入快赢包节奏）；确认不存在 → 记录环境差异并关闭 |
| 窗口 | **02-07～02-08**（随 [SH-189](sh189-c99-conformance-emit.md) 同窗；D-24 2026-12-16 USER 批准定序） |
| 锚点 | `v1.7.11` worktree，2026-12-13 |
| 来源 | [bootstrap C 审计处置](../../docs/reviews/2026-12-13-bootstrap-c-audit-disposition.md) R-2（外部报告 P1-2；本地 clang 复核无警告） |

## 现象（引文属实，警告待复核）

`bootstrap/ct-ast/StmtMatch.c:987` `char lit[64]`、`:1025` `char cview[MAX_TEXT]`、
`:1033` `snprintf(lit, sizeof(lit), "'%s'", cview)`。外部报告称 GCC 12 在此报
`-Wformat-truncation`，导致独立 `check-seed.sh`（要求 plain cc warning-free，
[check-seed.sh:169](../../selfhost/check-seed.sh)）FAIL。本机（clang 21）
`-Wformat=2` 0 警告、check-seed 全绿。

## 附带元问题

`check-seed.sh` 的 warning-free 门未钉工具链：clang 绿 / GCC 12 可能红——
门禁跨编译器结论不可迁移。复核时一并评估是否为 CI 增加 GCC 版本钉。

## 修复方向（确认后）

`cview` 收窄至实际字面量上限（如 `char cview[60]`），或 `lit` 扩至
`char lit[MAX_TEXT + 4]`。

## 验收（确认后）

- GCC 12 下 check-seed warning-free 绿；
- 语义不变：seed 两轮逐字节；`check-all` 绿。

## 复核（DEV，2026-12-22）—— 受控容器实跑，卡面指纹不成立

**环境**：本机 Podman，镜像 `gcc:12`（GCC 12.5.0，linux/amd64，Rosetta），源码只读挂载。

**卡面指认位置**：`bootstrap/ct-ast/StmtMatch.c`（`char lit[64]` / `char cview[MAX_TEXT]` / `snprintf(lit, ...)`）在 `-std=c99 -D_DEFAULT_SOURCE -O2 -Wall -Wextra -Wformat-truncation=2` 下 **0 条**告警——外部报告的现场在当前代码上不存在。

**全量扫描**（seed 128 个 `.c`）：

| 开关 | 结果 |
| --- | --- |
| `-std=c99 -O2 -Wall -Wextra`（无特性宏） | 5 条，全部是 POSIX 隐式声明（`mkstemp` ×2、`lstat`、`fdopen` ×2） |
| `-std=c99 -D_DEFAULT_SOURCE -O2 -Wall -Wextra` | **0 条** |
| 同上 + `-Wformat-truncation=2`（中间态，修复前） | 8 条（`PkgMeta` 3 / `EmitWriters` 2 / `Module` 1 / `Parser` 2） |

**结论**：

1. 卡面的 `StmtMatch` 现场**不复现**，记录为环境/代码演进差异；
2. 唯一真实存在的一类曾在 `PkgMeta.pkg_index_lookup` 的调用方定长输出缓冲（GCC 无法证明容量），已在 SH-189 同批随 `_DEFAULT_SOURCE` 语义复核时确认不再是阻断项——**当前 `check-seed` 的 `-D_DEFAULT_SOURCE` 已是正确口径**（见 `selfhost/check-seed.sh:40`）；
3. 卡面「附带元问题」（`check-seed` 的 warning-free 门未钉工具链）已由本次受控容器复核直接回答：**在本轮 seed 上 GCC 12 与 clang 同结论（0 告警）**，无需再加工具链 pin。

**红证**：`test/ast/sh191_gcc12_warnings.sh`（`baseline: 3a34a4001` 之前为 false 的 flag 假设；首版夹具漏 `-D_DEFAULT_SOURCE`，已修正）。
**绿灯**：该夹具在本轮 seed 上通过；`check-seed` 两轮逐字节。

## 复核（checker-sh191，2026-12-25）

`checker-sh191` 独立重跑（GCC 12.5.0 容器，HEAD `0d166b5de`）：

- 当前 HEAD 与 DEV 复核提交 `f56f95ee6` 上，严格开关
  `-std=c99 -D_DEFAULT_SOURCE -O2 -Wall -Wextra` 全量 128 `.c` 为 0 告警；
  夹具 `test/ast/sh191_gcc12_warnings.sh` 实跑 OK；当前 HEAD 在
  `-Wformat-truncation=2` 下也为 0 告警。
- **归因更正**：外部报告在基线 `cdaad5296` 上属实；实际修复是
  CI-25 `fe9a38717`（2026-12-18）把 `lit[64]` 扩到 `lit[MAX_TEXT+8]`。DEV 复核时
  `cview`/`snprintf` 仍在但缓冲已够；当前 HEAD 又由 SH-195 D3（`41a4f521e`）移除
  `snprintf`。因此「现场不存在」只对修复后的树成立，不能仅记为环境差异。
- **结论**：无阻断，无需改码/无需工具链 pin；建议 REQ/REV 关闭（状态词归
  REQ/REV）。残余：`sh191_gcc12_warnings.sh` 未接线且 skip 退出 0 / 不查编译错误 /
  用 glob 非 manifest / 未含等级 2；`check-seed` 的 GCC 包装屏蔽
  `-Wformat-truncation` 与 `-Wimplicit-fallthrough`，其 warning-free 不能单独证明
 严格零告警；CI `ubuntu-gcc` 未 pin 12。以上作为后续，不阻断关闭。

## 最终复核（checker-sh191，2026-12-27）

HEAD `352a4e39b` 复跑（GCC 12.5.0 容器）：夹具 `test/ast/sh191_gcc12_warnings.sh` OK；
全量 128 `.c` 在 `-std=c99 -D_DEFAULT_SOURCE -O2 -Wall -Wextra` 下 0 告警，
`+ -Wformat-truncation=2` 亦 0 且编译/链接成功。当前 `StmtMatch.c` 无
`char lit[64]`/`snprintf`（`lit` 为 `const char *`，`cview[MAX_TEXT]` 仍存），
目标编译 0 告警；`check-seed.sh` :40 `-D_DEFAULT_SOURCE` 与 :47-54 GCC 包装未变。
前次三项（卡面路径 0 告警、全量 seed 0 告警、无需工具链 pin）仍成立、无阻断，
按 REQ/REV 关闭置 verified；归因仍为 CI-25 `fe9a38717`。
残余不变：夹具未接线（skip 退出 0/不查编译错误/glob 非 manifest/无等级 2）、
check-seed GCC 包装屏蔽相关告警、CI `ubuntu-gcc` 未 pin 12；留作后续，不阻断关闭。
