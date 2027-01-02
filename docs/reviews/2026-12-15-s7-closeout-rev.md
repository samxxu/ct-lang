# S7 收口 REV 复核记录（2026-12-15）

> 中文 · REV 席位复核。单会话偏离下为席位记录；D-14 原定 REV 窗 12-18～24，
> 本次按 USER 2026-12-15「一路跑完」指示**提前复核已入库证据**，12-18～24 窗
> 内新增项另行追加。判定凭独立复现，非沿用 DEV 结论。

## 1 复现基线

- 编译器：`ct v1.7.15`，由 tip `679996b8b` 经 `selfhost/seed-ct.sh build` 重建；
- 夹具：`test/ast/sh182_inherent_selfrec.sh`、`test/ast/sh182_static_recv.sh`；
- 回滚：`git revert -n 4c5182cf5`（SH-210 实现）。

## 2 逐条结论

| 项 | 复现命令 | 结果 | 判定 |
| --- | --- | --- | --- |
| SH-182（三批） | `sh test/ast/sh182_inherent_selfrec.sh ct` | 3/3 OK（inherent 自递归 + 局部对照 + trait vptr 正例） | `verified` |
| SH-210（AST/LIR 单次求值） | `sh test/ast/sh182_static_recv.sh ct` + `CT_LIR=0` 逐字节 + revert 抽验 | 夹具 OK；两路径逐字节一致；revert 后守卫移除、abort 恢复 | `verified` |
| SH-211（emit2 出库） | `git ls-files \| grep -c '^emit2/'` | 0；`.gitignore` 含 `emit2/` | `verified` |
| SH-204（pend 未初始化） | `grep pend_ls ParseUnit.h.ct` + seed 重建告警计数 | `= -1` 声明处初始化；`-Wmaybe-uninitialized` 0 命中 | `verified` |
| S6-03（OwnHost 合并） | `grep OwnHost type-cap-baseline.tsv` | `semantics OwnHost host 26 17` 在册；ABI 复核 [2026-12-14 报告](2026-12-14-oo-s6-04-abi-rev.md) PASS | 已 verified（前窗） |
| S7-01/02/03 | 任务板 §7/§14 + `ef84ca8e5` 终链 check-all | DEV 侧证据齐，见 §14 | done（判定见下） |
| S7-04 单批可 revert | 见 SH-210 revert 抽验 | 通过 | 抽验通过 |

## 3 未覆盖声明（诚实边界）

1. 本次为**提前抽验**：完整 revert 演练（S7-01 两提交逆序、S7-02 单提交）DEV 侧已录
   `/tmp/s703all2.log`（会话临时件，已随 CI-22 教训固化到 [evidence](evidence/2026-12-14-v1712-chains.txt)
   的对应链），本 REV 未逐条重放历史 revert，仅抽 SH-210 一批实证单提交可 revert；
2. S7-02 代码迁移（LowerSession 160 / Parser 38）本窗只出 **ARCH 裁定**（见
   [容量备料](https://github.com/samxxu/ct-governance/blob/main/docs/planning/s7-02-capacity-prep.md) §5），未执行代码，故不收口——
   其执行与收口归裁定的分批程序；
3. 12-18～24 REV 窗若需正式化，本记录可作为首批复现底稿。

- 复核：REV（2026-12-15，本会话席位）
- 签收：EDITOR（2026-12-15，本会话席位，单会话偏离）
