# TEST-30 · 生成 C 质量门禁 G1–G4 + baseline + golden 快照

| 项 | 值 |
| --- | --- |
| 模块 | testing（生成 C 质量回归） |
| 定性 | 门禁/基线/回归，不是语言特性 |
| 严重度 | **High（P1；没有门禁则 SH-130/131/132 无法防回退）** |
| 锚点 | `a5c249c9`；[生成 C 质量评审](../../docs/reviews/2026-12-02-generated-c-quality-review.md) §6；[评估](../../docs/reviews/2026-12-02-generated-c-quality-review-assessment.md) §3 |
| 状态 | **open** |
| 窗口 | **v1.2.12** |
| 负责人 | TEST（脚本）；DEV（emit 配合）；VERIFY（baseline）；REV（阈值签收） |
| 依据 | 默认 build 57 个全局 `T`；单文件 1,381 行/`main` 1,371；重复 include/原型；`__ct_sret` 18 处；仓库无 `.clang-format` |
| 关联 | [SH-130](../selfhost/sh130-single-file-emit-layout.md)、[SH-131](../selfhost/sh131-codegen-portability-symbols.md)、[SH-132](../selfhost/sh132-emitter-cleanup.md)、[TEST-28](test28-full-review-gates-conformance-goldens.md) |

## 1 范围

1. **脚本**：新增 `selfhost/check-codegen-quality.sh`，输入 15 个语料，输出 G1–G4 计数与失败明细。
2. **G1 警告**：`-std=c11 -Wall -Wextra -Wpedantic` 首期目标 0；扩展集（shadow/conversion/sign-conversion/cast-qual/write-strings/strict-prototypes/unreachable-code）先 baseline，只降不升。
3. **G2 符号**：`nm -g --defined-only` 统计 `T`；可执行目标仅 `main`，库目标仅 `pub`；baseline 57 → 逐步下降。
4. **G3 确定性**：同输入两次 `--emit-c` 到不同目录，路径归一后 `cmp`；先修绝对路径再设为硬门禁。
5. **G4 结构 lint**：重复 include/原型、`__ct_sret`/`__ct_ret`、列 0 裸块、`$` 标识符、行宽统计（软）。
6. **baseline**：`test/codegen-baseline.tsv` 记录每项当前计数；升级阈值必须在评审报告写明理由。
7. **golden**：固定 3 个样例的生成 C 快照入库，发射器改动需人工看 diff。

## 2 处置

- 先以 `--soft` 模式接入 `check-all.sh`：只报告不失败；G2/G3 在 baseline 建立后转硬。
- **不采纳**“前奏 ≤20%”与“行宽 >120 列 ≤0.5%”作为硬阈值；前者由 SH-130 的结构目标替代，后者只做软统计（评估 §4）。
- **不启用** `clang-format --dry-run`：仓库无 `.clang-format`，规则未定稿前不进 CI。
- 可读性 1–5 评分不进门禁；季度 3 样例人工抽样另记。

## 3 验收判据

- `selfhost/check-codegen-quality.sh` 在 15 个语料上可重复运行，输出四类计数与明细。
- `test/codegen-baseline.tsv` 入库；G1/G2/G4 连续两次运行计数一致（无随机红）。
- `check-all.sh` 有明确调用点；soft 阶段不阻塞，转硬后探针失败必须非 0。
- 3 个 golden 快照入库并与 `check-goldens-ast` 的更新流程一致。

## 4 风险与依赖

- 与 [TEST-28](test28-full-review-gates-conformance-goldens.md) 共用 `check-all.sh` 与 golden 机制，需避免双重计数。
- 架构列车 `v1.2.7–v1.2.11` 要求生成 C 逐字节不变，baseline 不会漂移；SH-130/131/132 才开始改变计数。
