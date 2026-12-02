# TEST-30 · 生成 C 质量门禁 G1–G4 + baseline + golden 快照

| 项 | 值 |
| --- | --- |
| 模块 | testing（生成 C 质量回归） |
| 定性 | 门禁/基线/回归，不是语言特性 |
| 严重度 | **High（P1；没有门禁则 SH-130/131/132 无法防回退）** |
| 锚点 | `a5c249c9`；[生成 C 质量评审](../../docs/reviews/2026-12-02-generated-c-quality-review.md) §6；[评估](../../docs/reviews/2026-12-02-generated-c-quality-review-assessment.md) §3 |
| 状态 | **open** |
| 窗口 | **v1.2.4**（G1/G2 先建 baseline；G3/G4 随 v1.2.6 收紧） |
| 负责人 | TEST（脚本）；DEV（emit 配合）；VERIFY（baseline）；REV（阈值签收） |
| 依据 | 默认 build 57 个全局 `T`；单文件 1,381 行/`main` 1,371；重复 include/原型；`__ct_sret` 18 处；仓库无 `.clang-format` |
| 关联 | [SH-130](../selfhost/sh130-single-file-emit-layout.md)、[SH-131](../selfhost/sh131-codegen-portability-symbols.md)、[SH-132](../selfhost/sh132-emitter-cleanup.md)、[TEST-28](test28-full-review-gates-conformance-goldens.md) |

## 1 范围

1. **脚本**：新增 `selfhost/check-codegen-quality.sh`，输入 15 个语料，输出 G1–G4 计数与失败明细。
2. **G1 警告（2026-12-02 所有者拍板 A）**：
   - **T1 硬清零**：`-std=c11 -Wall -Wextra -Wpedantic` 在全部语料上必须 **0**，不放 baseline、不允许新增；
   - **T2 扩展集 ratchet**：`-Wshadow -Wconversion -Wsign-conversion -Wcast-qual -Wwrite-strings -Wstrict-prototypes -Wunreachable-code` 逐类记录基线（含 c11 下 `_Atomic` 的 20 条），只许降、不许升。
3. **基线记录方式**：`test/codegen-baseline.tsv` 每条一行，字段固定为
   `gate | corpus | compiler | compiler_version | std | flag_set | category | count | commit | date`；
   同一语料在 Linux GCC 与 macOS clang 各记一行，不跨编译器比较；计数取同一编译器连续 3 次运行的稳定值。
4. **ratchet 失败判据**：
   - T1 任一语料任一 warning > 0 → 直接失败；
   - T2 任一 `(corpus, compiler, category)` 计数 > 基线 → 失败；
   - 新增语料/新编译器没有基线行 → 失败（先补基线，不允许“未知”放行）；
   - 基线文件被修改但没有对应的计数变化说明或 REV 签收 → 失败；
   - 编译器升级导致计数变化，必须在同一提交记录升级前后两行并说明，禁止静默重基线。
3. **G2 符号**：`nm -g --defined-only` 统计 `T`；可执行目标仅 `main`，库目标仅 `pub`；baseline 57 → 逐步下降。
4. **G3 确定性（2026-12-02 所有者拍板 A）**：
   - **同机硬门禁**：同一输入两次 `--emit-c` 到不同目录，按下述规则归一后逐字节一致；
   - **路径归一规则**：把两次的输出目录、仓库根、`CT_CORE_DIR`、`/tmp` 前缀统一替换为 `<OUT>`/`<ROOT>`/`<CORE>`/`<TMP>`；`#line` 用相对路径或同一占位；不得靠忽略行号、时间戳或空格差异“凑绿”；
   - **跨机不阻断**：发布时抽一台不同系统（如 Linux x64）对固定 3 个样例做记录性比对，写入发布记录；差异只记录、不阻断发布，发现系统性差异再另立卡。
5. **G4 结构 lint**：重复 include/原型、`__ct_sret`/`__ct_ret`、列 0 裸块、`$` 标识符、行宽统计（软）。
6. **baseline**：`test/codegen-baseline.tsv` 记录每项当前计数；升级阈值必须在评审报告写明理由。
7. **golden**：固定 3 个样例的生成 C 快照入库，发射器改动需人工看 diff。

## 2 处置

- 先以 `--soft` 模式接入 `check-all.sh`：只报告不失败；G2/G3 在 baseline 建立后转硬。
- **G1 T1 从一开始就是硬门禁**（必须 0）；T2 先建 `test/codegen-baseline.tsv`，再按上表 ratchet。
- **G3 先修绝对路径，再转硬门禁**；跨机比对只在发布时记录，不进 `check-all`。
- 基线更新只能“降”：降基线随修复提交一起改；升基线必须单独提交并由 REV 在评审报告写明理由。
- **不采纳**“前奏 ≤20%”与“行宽 >120 列 ≤0.5%”作为硬阈值；前者由 SH-130 的结构目标替代，后者只做软统计（评估 §4）。
- **不启用** `clang-format --dry-run`：仓库无 `.clang-format`，规则未定稿前不进 CI。
- 可读性 1–5 评分不进门禁；季度 3 样例人工抽样另记。

## 3 验收判据

- `selfhost/check-codegen-quality.sh` 在 15 个语料上可重复运行，输出四类计数与明细。
- `test/codegen-baseline.tsv` 入库，字段齐全；G1/G2/G4 连续两次运行计数一致（无随机红）。
- G1 T1 全语料 0；T2 每条计数 ≤ 基线；触发 §1.4 任一失败判据时 `check-codegen-quality.sh` 非 0。
- G3 同机两次归一后 `cmp` 一致；发布 tag 附一条跨机记录（`test/codegen-cross-os.tsv`：tag、OS、compiler、sample、sha256、diff 摘要、date），缺失只提示、不阻断。
- `check-all.sh` 有明确调用点；soft 阶段不阻塞，转硬后探针失败必须非 0。
- 3 个 golden 快照入库并与 `check-goldens-ast` 的更新流程一致。

## 4 风险与依赖

- 与 [TEST-28](test28-full-review-gates-conformance-goldens.md) 共用 `check-all.sh` 与 golden 机制，需避免双重计数。
- 架构批 `v1.2.5` 要求生成 C 逐字节不变，baseline 不会漂移；`v1.2.6` 的 SH-130/131/132 才开始改变计数。
