# v1.3.5 · deferred 收口计划（维护 patch，不占 phase）

| 项 | 值 |
| --- | --- |
| 版本 | `1.3.5`（PATCH） |
| 状态 | **✅ 完成（2026-12-07，tag `v1.3.5` → `a00547302`；GitHub Release 资产齐全）**；T22-H 真板仍归 HW-1 |
| 性质 | 维护 patch；不新增语言特性、不改 C ABI、不占 phase |
| 范围 | DOC-116、TEST-28、TEST-29、TEST-30、PKG-16、TEST-22（硬件门控） |
| 依据 | [roadmap](../roadmap.md) · [需求池](requirements-pool.md) · 各卡处置记录 |

## 1 目标与边界

- 收口当前 6 个 `deferred` 卡：**PKG-16 已于 2026-12-07 提前完成（verified）**，其余 5 项按本计划执行。
- 每项独立红/绿证据，可单独 revert；不混 REF 重构提交。
- **TEST-22 拆成两项**：T22-S（Renode 软件模拟，v1.3.5 完成）与 T22-H（真板，归 HW-1）；T22-H 无板不伪造完成，也不计入 1.3.5 完成项。
- **PKG-16 依赖 index 仓书面回复**：回复到位才转 `verified`；未到位则记录“未确认 + 日期”，保持 `deferred`。

## 2 工作项

| 卡 | 残余内容 | 交付物 | 前置 / 依赖 | 完成判据 |
| --- | --- | --- | --- | --- |
| [DOC-116](../../issues/docs/doc-116-english-full-retranslation.md) | 英文文档全文重译 | E1 中文定稿冻结（**已完成**，见 [冻结清单](zh-doc-freeze-v135.md)）→ E2 全文重译 → E3 锚点/链接/EN 断言 → E4 REV 签收 | E1 已满足；E2 可开工 | 每份 `*.en.md` 结构对齐；`check-docs` EN 断言绿；REV 抽查通过 |
| [TEST-28](../../issues/testing/test28-full-review-gates-conformance-goldens.md) | **覆盖口径见 [FR-09 矩阵](fr09-coverage-matrix.md)**；**FR-19 已完成/已核**（6 个 gate fixture 全进 CI；nightly TSan；本机 TSan 2/2）；余 **FR-09** 静态 golden 扩大 + 裸负例诊断码断言 | FR-09 的 golden/负例批次 | FR-09 无需新环境；`check-ast.sh` 可复跑 | goldens 扩到目标集合；365 裸负例至少加诊断码断言；`check-ast` 绿 |
| [TEST-29](../../issues/testing/test29-perf-sec08-threshold.md) | **完成（2026-12-07）**：nightly `47782593954` 样本入卡（2.04× / 2.02×） | nightly 样本 | GitHub Actions runner | `verified` |
| [TEST-30](../../issues/testing/test30-codegen-quality-gates.md) | **完成（2026-12-07）**：GCC 基线 91 行已入库；跨机 Linux 行按非阻断提示 | `test/codegen-baseline.tsv` gcc 行 | Linux/GCC runner | 无 `NO-BASELINE`；`verified` |
| [PKG-16](../../issues/packages/pkg-16-external-baseline-and-schedule.md) | ✅ **已完成（2026-12-07，提前）**：C-1…C-3 已书面确认 | 契约 §11/§12 已回填 | index 仓书面回复 | 已转 `verified` |
| [TEST-22](../../issues/testing/test22-dma-real-transfer-hardware-gated.md) | DMA 真板搬运 | **T22-S**：Renode 软件模拟（DMA→USART2 字节比对）；**T22-H**：真板证据 | T22-S 只需 Renode + arm-none-eabi-gcc；T22-H 需 STM32F4 真板 + USART2 对端 | T22-S 在 v1.3.5 完成；T22-H 有板才做，无板保持 `deferred`/HW-1 |

## 3 顺序

1. 先做所有者裁定：TEST-28 的 `test/errors` 口径、DOC-116 的中文文档冻结。
2. 准备环境：Linux/GCC、TSan、nightly。
3. 并行推进 TEST-28/29/30；DOC-116 按 E1→E4 串行；PKG-16 已完成，不再占工位。
4. T22-S 用 Renode 在 v1.3.5 完成；T22-H 只在真板到位时启动，否则归 HW-1。
5. 全量门禁通过后切 `1.3.5`。

## 4 版本与并行

- issues 修复可随时插入；若 hotfix 先用掉 `1.3.5`，本批顺延到下一个 patch 号。
- `1.3.5` 不阻塞语言/重构工作，也不重开 REF-1/REF-2。
- 文档与测试项不改变运行时行为；版本号只表示维护收口。

## 5 非目标

- 不新增语言特性、不改 C ABI、不做重构搬家。
- 不为 TEST-22 伪造硬件证据；不为 PKG-16 代替 index 排期。
- 不把英文镜像当 normative。

## 6 风险

| 风险 | 处置 |
| --- | --- |
| 中文文档未冻结，DOC-116 无法开工 | E1 未过则本项保持 `deferred`，不先改英文 |
| CI/Linux/TSan 环境不可用 | 记录环境缺口，保持 `deferred`，不伪造数字 |
| index 仓不回复 PKG-16 | 记录“未确认 + 预计日期”，不转 `verified` |
| 无真板 | T22-S 仍可用 Renode 完成；T22-H 转 `HW-1`，不计入 1.3.5 完成 |
