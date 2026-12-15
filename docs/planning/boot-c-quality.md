# BOOT-C-QUALITY · bootstrap 生成 C 质量门禁

| 项 | 值 |
| --- | --- |
| 基线 | `v1.7.0` tag `d667b3d7d` 的生成 C |
| Owner | 见 [D-086](../decisions/D-086.md)：dev-v136 / evidence-p39-2 / review-p42 |
| 状态 | 已定方向（2026-12-10）；待基线 |
| 对象 | `bootstrap/ct-ast/**/*.c` / `*.h`（不含 `.abi.*`、`.shim.*`、第三方） |
| 门禁 | `selfhost/check-all.sh` 第 16 道 `check-c-quality.sh` |
| 原则 | 不手改 bootstrap；finding → emitter/Ct 源；硬/软分离 |
| B1 策略 | [D-078](../decisions/D-078.md)：基础 -Werror 硬；严格告警 baseline |
| B2 策略 | [D-079](../decisions/D-079.md)：P1 硬、P2 baseline、unconfirmed 单列 |
| 算法质量 | [D-083](../decisions/D-083.md)：8 个热点 + ALG + 基准；试点后扩充到所有 |
| CQ-1 | [D-084](../decisions/D-084.md)：报告+棘轮，不硬红 |
| 执行决策 | [D-085](../decisions/D-085.md)：禁用 API/CERT 映射/tools 归属/owner |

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
| B3 | 01-26 ～ 01-30 | 确定性/ABI 分开后接 CQ-1 软指标 |
| B4 | 01-19 起 | 热点算法 `ALG` + benchmark |

## 4 不做什么

- 不手改 bootstrap；
- 不把 `.abi.c` 混进来；
- 不整包 MISRA/NASA；
- 不把 94 条告警变 94 个 issue。
