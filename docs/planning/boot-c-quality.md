# BOOT-C-QUALITY · bootstrap 生成 C 质量门禁

| 项 | 值 |
| --- | --- |
| 基线 | `v1.7.0` tag `d667b3d7d` 的生成 C |
| Owner | 见 [D-086](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-086.md)：dev-v136 / evidence-p39-2 / review-p42 |
| 状态 | 已交付（2026-12-31，BOOT-C-B3/CQ-1）：`selfhost/check-c-quality.sh` 接 gate 16 |
| 对象 | `bootstrap/ct-ast/**/*.c` / `*.h`（不含 `.abi.*`、`.shim.*`、第三方） |
| 门禁 | `selfhost/check-all.sh` 第 16 道 `check-c-quality.sh` |
| 原则 | 不手改 bootstrap；finding → emitter/Ct 源；硬/软分离 |
| B1 策略 | [D-078](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-078.md)：基础 -Werror 硬；严格告警 baseline |
| B2 策略 | [D-079](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-079.md)：P1 硬、P2 baseline、unconfirmed 单列 |
| 算法质量 | [D-083](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-083.md)：8 个热点 + ALG + 基准；试点后扩充到所有 |
| CQ-1 | [D-084](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-084.md)：报告+棘轮，不硬红 |
| 执行决策 | [D-085](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-085.md)：禁用 API/CERT 映射/tools 归属/owner |

## 1 硬门禁

- C99，GCC + Clang；
- `-Wall -Wextra -Werror`；
- ASan + UBSan + LSan；
- 无新增 analyzer P1；
- 禁止 `strcpy`/`sprintf`/`gets` 等不安全 API；
- seed 两轮逐字节。

## 2 只降不升基线

- `-Wconversion` / `-Wcast-qual` / `-Wformat=2` / `-Wshadow` / `-Wstrict-prototypes` / `-Wmissing-prototypes`；
- clang analyzer / scan-build；
- cppcheck；
- 函数规模/分支/前奏（CQ-1 软门禁）。

基线：`tools/gates/c-quality-baseline.tsv`（待建），记录 `file/rule/count`。

## 3 行程序

| 阶段 | 日期 | 交付 |
| --- | --- | --- |
| B0 | 2027-01-16 ～ 01-18（归位定稿：[REV 裁决 6](rev-review-window-2026-12.md) 2026-12-15，让开 M2 01-01～12，落 GATE-SEC 窗前 3 天） | 基线盘点：告警/分析器/UB/泄漏/函数规模 |
| B1 | 2027-01-26 ～ 01-30（归位定稿：与本线 A3/B3 同窗，tools 并行线；[REV 裁决 6](rev-review-window-2026-12.md) 2026-12-15） | `check-c-quality.sh` + `-Werror` + ASan/UBSan/LSan |
| B2 | 2027-01-19 ～ 01-23 | analyzer/CERT 子集 baseline |
| B3 | 01-26 ～ 01-30 ✅ 2026-12-31 提前交付 | `check-c-quality.sh` 接 `check-all` gate 16；基线 `tools/gates/c-quality-baseline.tsv`；CQ-1 `--report` 软指标 |
| B4 | 01-19 起 | 热点算法 `ALG` + benchmark |

## 4 不做什么

- 不手改 bootstrap；
- 不把 `.abi.c` 混进来；
- 不整包 MISRA/NASA；
- 不把 94 条告警变 94 个 issue。

## 5 交付记录（2026-12-31）

- 门禁：`selfhost/check-c-quality.sh`，`selfhost/check-all.sh` 第 16 道；
- 硬项：C99 `-Wall -Wextra -Werror`（宿主可用的 GCC/Clang 家族，含 `gcc-N`/`clang-N` 探测）、
  禁用 API（D-085，`tools/gates/c-quality-scan.py`；新出现即红，存量 7 文件 16 处按基线只降，
  emitter 清理留后续）、严格告警只降不升基线（gcc 家族按 12/13/16 实测取最大值行）、
  ASan/UBSan 生成样例（Darwin 无 LSan，由 nightly `leaks` 覆盖）；
- 软项：CQ-1 可读性指标（函数 >500/>200 行、分支 >100、>120 列行、前奏行）
  报告与棘轮；`--report DIR` 输出 `quality-report.md/.json`（五类指标均入表/JSON）；
  不阻断构建（D-084）；
- 基线：`tools/gates/c-quality-baseline.tsv`（file/metric/value；含 clang 与 gcc 家族）；
- 负例：`test/gates/bootc_quality_wiring.sh`（注入 `strcpy` 变红、CQ-1 soft/strict、
  接线删除检测）；
- 残留：clang 全量 analyzer/cppcheck 扫描单次 >5 分钟，未放进 `check-all` 默认路径；
  B2 的 analyzer/CERT 全量 baseline 留作独立报告任务（禁 API / 格式串 / 严格告警已入硬门禁）。
