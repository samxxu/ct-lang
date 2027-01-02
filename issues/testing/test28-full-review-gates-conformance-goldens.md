# TEST-28 · 全项目评审：门禁硬阻断、conformance、golden 与 TSan

| 项 | 值 |
| --- | --- |
| 模块 | testing（门禁/夹具；不改产品行为） |
| 定性 | 测试与门禁缺口 |
| 严重度 | **High（P1，FR-03）**；FR-08/09/19 为 P2/P3 |
| 锚点 | `a00c8037`；[全项目评审](../../docs/reviews/2026-12-01-full-project-review.md) FR-03/08/09/19；[评估](../../docs/reviews/2026-12-01-full-project-review-assessment.md) |
| 状态 | **deferred** |
| 窗口 | **v1.3.5（已排期，2026-12-07）**：FR-09 golden/负例诊断断言 + FR-19 TSan/gates；**v1.2.4 已交付部分**（FR-03 安全硬门禁 + FR-08 conformance + `test/errors` 驱动）；FR-09/FR-19 见 §8 |
| 负责人 | DEV（门禁/夹具）；REV（覆盖复核） |
| 依据 | 安全套件 10 PASS 仍 `|| true`；`perf-sec08` 无调用点；`test/errors` 61 组无驱动；静态 golden 25 个（2026-12-04 口径，现 33）；TSan 仅 2 夹具 |
| 关联 | [F00 探针](../security/sec-01-scope-table-oob.md)、`selfhost/check-all.sh`、`test/security/perf-sec08.sh`、`.github/workflows/nightly.yml` |

> **2026-12-07 重排**：本卡残余改排 `v1.3.5`；下文 `v1.2.11` 为当时的历史口径。

> **2026-12-10 状态口径（修正）**：front-matter/表格 `status` 只写状态词（G6）；
> 交付边界写在正文——FR-03/FR-08 已交付，FR-09 已拆 [TEST-33](test33-fr09-coverage-matrix.md)
> 并由该卡交付矩阵/工具，FR-19 仍待。
>
> FR-09 已拆 [TEST-33](test33-fr09-coverage-matrix.md)，
> 本卡的 FR-09 部分以 TEST-33 的矩阵与 `tools/fr09_matrix.py` 为准；§6.2/§8.2 里的
> 「静态 golden 25」是 2026-12-04 快照（2026-12-10：33 个 `test/cases` 静态 golden，
> 另有 SH-130 的 emit golden 目录），“365 裸负例”已于同批钉到 365/365。TEST-33 交付不代表本卡整体 `verified`：
> FR-19 仍待，本卡维持 `deferred`，等 REV 按 §8.2 的触发条件整体复核。

## 1 范围

1. **FR-03 硬阻断**：
   - `test/security/run.sh` 从 `|| true` 转为硬门禁；失败必须让 `check-all.sh` 非 0。
   - `test/security/perf-sec08.sh` 接入 nightly（或独立定时 job），失败可告警/阻断按阈值定。
   - `test/errors/` 61 组恢复驱动，或删除并订正 README；不得继续“有夹具无驱动”。
2. **FR-08 conformance**：`test/conformance/` 当前 40 个文件全是包格式；二选一：更名 `test/package-conformance`，或新增语言条款 conformance 子层。
3. **FR-09 golden/负例**：扩大 `test/goldens/ast` 静态 golden；365 个裸负例至少加诊断码断言（关键文案继续 `grep -Fq`）。
4. **FR-19 TSan/gates**：补充 TSan 夹具；`test/gates` 5 个负例至少全部进 CI，不只 1 个。

## 2 处置

- FR-03 先做：安全套件已 10 PASS，转硬门禁成本最低；`|| true` 删除后跑一次 `check-all.sh` 确认退出码。
- `test/errors` 与 FR-08 的“恢复/删除/更名/新增”需要用户拍板，见评估 §5；拍板前不删夹具、不改 CI 触发。
- golden/负例按模块分批补，每批只加断言不加新特性。

## 3 验收

- `check-all.sh` 在安全探针失败时返回非 0；成功时仍全绿。
- nightly 有 `perf-sec08` 的实际调用点；日志可见 50k 中位与倍率。
- `test/errors` 要么有驱动且全绿，要么不存在且 README 不再引用。
- 语言 conformance 与包 conformance 的目录名/README 不再误导。
- 新增 golden/负例断言在 `check-ast.sh` 中可复跑。

## 4 依赖与风险

- FR-03 会改变合并门禁行为，必须先确认 CI 环境能跑安全套件（59.7s，含 ASAN/工具链 skip 逻辑）。
- FR-08 的“新增语言 conformance”是长期工程，不能与 `test/errors` 清理混成一批。

## 5 执行记录

- **FR-03 安全硬门禁（完成）**：`selfhost/check-all.sh` 删除 `test/security/run.sh || true`，
  改为第 9 道 `run_gate`；探针失败（含 EXPECTED-FAIL 仍复现）或套件缺失都会让整体非零
  （fail-closed）。macOS 实测 `10 PASS, 0 EXPECTED-FAIL`，`check-all` 末行
  `check-all: OK (9 hard gates green)`。
- **FR-03 nightly（完成）**：`.github/workflows/nightly.yml` 新增 `perf-sec08` 作业，跑
  12.5k/25k/50k 三档并输出中位与倍率；阈值见 [TEST-29](test29-perf-sec08-threshold.md)。
- **FR-03 `test/errors`（待所有者拍板）**：`test/errors/` 现有 122 个文件（61 组）仍无驱动，
  按卡片 §2 需在“恢复驱动 / 删除并订正 README”之间裁定；本批不改夹具、不改 CI 触发。
- **FR-08（完成）**：按所有者裁定采用更名方案，`test/conformance/` → `test/package-conformance/`。同步更新了门禁脚本 `test/ast/p83_conformance.sh`、数据目录内 `pkg/run.sh`、`pkg/reference.sh`、`pkg/v1/README.md` 的自引用，以及现行契约 `docs/planning/ct-pkg-get-contract.md`。历史记录（`docs/phases/v0-PH-83`、`docs/phases/v1-PH-2`、`docs/reviews/2026-11-21-phase83-rev-verdict.md`、`issues/packages/pkg-*`、`docs/planning/j6-evidence/p1_2.csv`）保持原样，它们是各自日期的快照，不改写。语言 conformance 子层归 **v1.2.11**（FR-09/19）。
- **FR-09/FR-19（不在本批）**：语言 conformance 子层、扩大静态 golden 与 TSan 夹具按卡归
  **v1.2.11**；本批只做 FR-03。FR-09 的矩阵部分已拆 **TEST-33**（2026-12-10）。

## 6 REV 复核（2026-12-04，基线 `d4e7b5990` / v1.2.6）：保持 open

> 完整报告：[2026-12-04-v124-leftover-open-audit.md](../../docs/reviews/2026-12-04-v124-leftover-open-audit.md) §5。
> 本次只追加复核证据，不改 §1–§5 的范围与判据，不改代码/版本/tag。

### 6.1 已通过

| 范围 | 结果 | 证据 |
| --- | --- | --- |
| FR-03 安全硬门禁 | **通过** | `selfhost/check-all.sh:135-145` 用 `run_gate` 调 `test/security/run.sh`；本次实跑 `security probes: 10 PASS, 0 EXPECTED-FAIL`、`security probes: OK`（exit 0）；套件缺失也 `fail=1` |
| FR-08 conformance 更名 | **通过** | `test/package-conformance/` 存在，`test/ast/p83_conformance.sh` 与 `docs/planning/ct-pkg-get-contract.md` 自引用已同步；历史快照未改 |

### 6.2 未过（保持 open 的三条）

| 缺口 | 证据 | 影响 |
| --- | --- | --- |
| FR-03 `test/errors` 仍无驱动 | `ls test/errors \| wc -l` = **122**（61 组 `.ct` + `.expected-err`），无 runner 引用；README 未订正 | 本卡 §3 要求「有驱动且全绿，或不存在且 README 不再引用」，两条都未达成；§5 自记「待所有者拍板」 |
| FR-03 perf nightly 在 HEAD 必红 | `.github/workflows/nightly.yml:72-85` 的 `perf-sec08` job 存在，但 `test/security/perf-sec08.sh` 在当前 HEAD 退出 1：`ct check` 对 12.5k struct 报 `the direct-cycle analysis covers only the first 256 struct rows`（SH-128 的 `CYCLE_ROWS` 窗口在 `ct check` 升 error） | 定时任务一跑即红，§3 的「nightly 有实际调用点、日志可见中位与倍率」不成立；详见 [TEST-29](test29-perf-sec08-threshold.md) §7 |
| FR-09/FR-19 未做 | 卡片 §5 明确移交 v1.2.11；静态 golden 仍 25 个 `test/goldens/ast`，`test/gates` 只 1 个进 CI | 不在 v1.2.4 交付范围，但本卡整体验收未完成 |

### 6.3 收口条件

1. `test/errors` 按所有者裁定二选一（补驱动 / 删除并订正 README），留证据；
2. 修复 `perf-sec08` 在 `ct check` 下的 cycle 窗口冲突（与 TEST-29 同一处），nightly 至少成功一次；
3. FR-09/19 在 v1.2.11 落地后，再按卡整体复核。

## 7 DEV 处置（2026-12-04，基线 `bc9b62c69` / v1.2.6）

> front-matter `status` 不动（维持 `open`；等 REV 复核）。未改版本/tag，未 push。

### 7.1 `test/errors`（已完成）

- 红：`74c63fdd0`（新增 `run.sh` / `retired.tsv` / `README.md`，挂 `check-ast.sh`；
  在 baseline 的 stale `.expected-err` 上 32 条 FAIL）。
- 绿：`4cef7f6c7`（35 组 active 对齐当前诊断；26 组 retired 逐条理由；新增
  `selftest.sh` 证明 accepted / wrong-pin 两个负例会让驱动变红）。
- 实跑：

```console
$ sh test/errors/run.sh .temp/tmp/ct-new
test/errors: 35 active, 26 retired (of 61 pairs)
test/errors: OK
$ sh test/errors/selftest.sh .temp/tmp/ct-new
test/errors selftest: OK
```

`test/errors` 不再“有夹具无驱动”；26 组 retired 是明确拆分移交（文件保留为
L0 历史证据，理由在 `retired.tsv`），不是静默跳过。

### 7.2 `perf-sec08` 在 HEAD 必红（已修）

根因是 SH-128 的 256 行 cycle 窗口；修复 `69f488aa8` 后三档绿，
见 [TEST-29](test29-perf-sec08-threshold.md) §8。nightly 的调用点
（`.github/workflows/nightly.yml:72-85`）不变；CI 样本仍 pending。

### 7.3 FR-09/19

仍按卡片 §5 归 **v1.2.11**（语言 conformance 子层、扩大静态 golden、TSan
夹具、`test/gates` 5 个负例进 CI）。本批未做，不把 `open` 提前关闭。

## 8 收口（DEFERRED，2026-12-04）

> 本卡按「已交付部分补证据、未完成部分如实延后」处置，front-matter 转 `deferred`，
> **不置 `verified`**。版本仍 `1.2.6`；未改代码、未 bump、未 tag。

### 8.1 已交付部分与证据

| 范围 | 结果 | 证据 |
| --- | --- | --- |
| FR-03 安全套件硬门禁 | **已交付** | `selfhost/check-all.sh:135-145` 用 `run_gate` 调 `test/security/run.sh`；实跑 `security probes: 10 PASS, 0 EXPECTED-FAIL`、`security probes: OK`（exit 0）；套件缺失也 `fail=1` |
| FR-03 nightly `perf-sec08` | **已交付调用点** | `.github/workflows/nightly.yml:72-85`；三档 12.5k/25k/50k 与倍率输出见 [TEST-29](test29-perf-sec08-threshold.md) |
| FR-03 `perf-sec08` 在 `ct check` 下必红 | **已修** | SH-128 动态成环图（HEAD 链 `3496ba5de` 红 → `1db2ea75d` 修复）；三档 exit 0，见 TEST-29 §8 |
| FR-03 `test/errors` 驱动 | **已交付** | `313ee4b57`（红，仅测试）/ `ee646e2f3`（绿）；`test/errors/run.sh` → `35 active, 26 retired (of 61 pairs)`、`test/errors: OK`；`selftest.sh` 证 accepted / wrong-pin 两负例会变红 |
| FR-08 conformance 更名 | **已交付** | `test/package-conformance/` 存在；`test/ast/p83_conformance.sh` 与 `docs/planning/ct-pkg-get-contract.md` 自引用已同步；语言 conformance 子层另计 |

证据链说明：§7 引用的 `74c63fdd0` / `4cef7f6c7` 来自旁支 `issue/fullrev`，本 worktree 等价
提交为 `313ee4b57` / `ee646e2f3`（树逐字节相同，见
[fullrev 报告 §9](../../docs/reviews/2026-12-04-fullrev-leftovers-rev.md)）。

### 8.2 未完成部分（如实延后，不伪造 verified）

| 缺口 | 现状 | 归属 |
| --- | --- | --- |
| FR-09 静态 golden 扩大 | `test/goldens/ast` 仍 **25** 个；gate 12 `25/25` | 原 v1.2.11 测试批 |
| FR-09 负例诊断码断言 | 365 个裸负例只部分加诊断码；关键文案仍 `grep -Fq` | 同上 |
| FR-19 TSan 夹具 | 仍 2 个 TSan 夹具 | 同上 |
| FR-19 `test/gates` 进 CI | 6 个 `*_test.sh`，`ci.yml` 只跑 `version_coherence_test.sh`（1/6） | 同上 |
| 语言 conformance 子层 | 无；`test/package-conformance/` 是包合同，不是语言条款 | 同上 |

**延后触发条件（二选一，任一命中即重开本卡）**：

1. 下一测试批（原映射的 `v1.2.11` 号）开工，开始交付 FR-09/FR-19 任一项；
2. 语言 conformance / golden / TSan 被单独立卡，本卡转为新卡的父条目并在新卡关闭。

在此之前本卡保持 `deferred`；`1.3.0` 的交付范围**不包含**上述缺口，不得在 `1.3.0`
收口记录里把它们算作已交付。

### 8.3 结论

FR-03 与 FR-08 的已交付部分有独立证据（硬门禁、驱动、更名、SH-128 修复）；FR-09/19
未完成，按上方触发条件延后。本卡整体 **`deferred`**，不是 `verified`。

## 9 2026-12-07 环境复核：FR-19 的障碍已清除

| 项 | 实测 | 结论 |
| --- | --- | --- |
| `test/gates/*_test.sh` | `.github/workflows/ci.yml` 的 governance 步骤跑 `for t in test/gates/*_test.sh`；当前 6 个 fixture 全在 CI | gates 接入已完成 |
| nightly TSan | `.github/workflows/nightly.yml` 有 `tsan` job，`bash selfhost/check-tsan.sh` | 已有 CI 调用点 |
| 本机 TSan | `bash selfhost/check-tsan.sh` → `check-tsan: 2 passed, 0 failed` | 环境可用，不再是阻塞 |
| static goldens | `test/goldens/ast` 当前 **26** 个（报告基线 25） | 数量仍不足，属 FR-09 |

**结论：FR-19 的 gates/TSan 接入已完成；TEST-28 剩余的真正工作是 FR-09 的
golden 扩大与 365 个裸负例诊断码断言，不是缺 Linux/TSan 环境。**

因此 v1.3.5 不应再把“环境不可用”列为 TEST-28 障碍；下一项按 FR-09 单独排。

> **FR-09 覆盖口径（2026-12-07）**：以 [FR-09 覆盖矩阵](https://github.com/samxxu/ct-governance/blob/main/docs/planning/fr09-coverage-matrix.md) 为准；验收单位是 capabilities/诊断码行，不是 365 个夹具数。

## 10 DEV 处置（2026-12-07，基线 `1eadf651521b572742a43ffdea547d46f425c49b` / v1.3.4）

> front-matter `status` 不动（维持 `deferred`，等 REV 复核）。未 bump 版本、未打 tag、未 push；
> `bootstrap/` 未手改。本段只补 FR-09；FR-19 的结论见 §9。

### 10.1 FR-09 静态 golden：25 → 33

§9 的「26 个」把 `test/goldens/ast/sh130/` 目录也算进了条目数；gate 12 实际比较的
是 25 份 `.c`。本批新增 8 个 `test/cases/*.ct` 与对应静态 golden：

| 用例 | 覆盖构造 |
| --- | --- |
| `29_generics` | 泛型函数、用户泛型 struct 的 `impl<T>` |
| `30_adt_match` | ADT、语句/表达式 `match`、payload 绑定、`_` |
| `31_closures` | 闭包 `(fn, env)`、创建点捕获、循环快照 |
| `32_defer_errdefer` | `defer` LIFO、`errdefer` 的 `$` 与错误返回 |
| `33_own_drop` | `own` + `Drop`、显式 `delete` 与作用域自动 drop |
| `34_loops` | `loop(n)`、`loop(a..b)`、`foreach`、`break`/`continue` |
| `36_generic_trait` | 参数化 trait、`impl<T>`、`T: Trait` 约束的泛型函数 |
| `38_error_try` | `err:` 返回与 `?` 传播 |

同步项：`test/goldens/ast/29..38_*.c`（10 份，当前 ct-ast 生成）、
`test/probes/p85_corpus_sha.tsv` 87→95 行、`test/run.sh` 用例计数 25→33、
`test/goldens/selftest-goldens-ast.sh` 期望计数改为按 `test/cases/*.ct` 实算、
`test/cases/33_own_drop.ct` 按既有 C 边界白名单登记 `#include <stdlib.h>` 理由。

### 10.2 FR-09 负例诊断码断言：365/365

- `test/ast/errors/diag-codes.tsv`：362 个裸负例全部入表；其中 27 个
  「非 `E-PARSE-999`」的具体码同时用 `grep -Fq` 钉关键文案
  （`E-PARSE-001/004/006/012/014/023`、`E-LOWER-001`、`E-MEM-001`、`W-TYPE-002`）；
  其余 335 个当前落在 `E-PARSE-999` 兜底，只钉码。
- `test/ast/test28_diag_codes.sh`：对每个裸负例再跑一次 `--diag-codes`，从诊断行尾
  取 `[<code>]` 与表比对；默认 `require_all=1`（少一个 fixture 即红），
  `TEST28_DIAG_REQUIRE_ALL=0` 保留宽松模式。已挂进 `check-ast.sh` gate 8。
- 3 个 `p37_sig_*` 是 compile 模式 warning-only（不在裸负例循环内），
  `test/ast/p37_probe.sh` 的 build/compile/check 三路已加 `--diag-codes` 并断言
  `[W-TRAIT-002]`。
- 合计：362 + 3 = **365/365** 个负例都有诊断码断言。

### 10.3 红/绿提交

| 批 | 红提交（baseline） | 绿提交 | 红证摘要 |
| --- | --- | --- | --- |
| golden | `9a081eaec`（`1eadf6515`） | `cbcf4d6a1` | `check-goldens-ast: FAIL (25/35 passed, 10 failure(s))`，10 条 `golden missing` |
| 关键码 | `a76373bae`（`cbcf4d6a1`） | `8e0d26699` | `0/362 pinned, 27 specifically coded, unpinned=27` |
| 全量码 | `5b3410c71`（`8e0d26699`） | `1ae7b140c` | `27/362 pinned, unpinned=335` |
| p37 三例 | `de450155b`（`1ae7b140c`） | `98d73f20e` | 6 条 `missing the [W-TRAIT-002] code`（3 fixture × build/compile） |

### 10.4 门禁（本批实跑）

| 门禁 | 命令 | 结果 |
| --- | --- | --- |
| check-all | `bash selfhost/check-all.sh` | `check-all: OK (10 hard gates green)`，exit 0 |
| check-ast | gate 8（含新探头） | `1856 passed, 0 failed, 6 skipped`；`TEST-28 diag codes (362/362 pinned, 27 specifically coded)` |
| static goldens | gate 12 | `check-goldens-ast: 33/33`；`check-emit-goldens: 4/4`；`archive-manifest: OK (46 files)` |
| golden 负例 | `bash test/goldens/selftest-goldens-ast.sh <ct>` | `OK goldens-ast/selftest (changed/missing/extra red, clean/version-normalised green)` |
| warnings | gate 9 | `check-warnings: 748 ok, 0 failed` |
| seed | gate 13 | `check-seed: OK (122 .c + 124 .h, two rebuild rounds byte-identical, hand-edit negative red)` |
| pkg | gate 7 | `test/pkg/run.sh` 通过（见 check-all gate 7） |
| security | gate 14 | `security probes: 10 PASS, 0 EXPECTED-FAIL` |
| docs | gate 11 | `check-docs: OK (... v1.3.4, 10 hard gates ... 63 diagnostic code(s) ...)` |
| sanitizer | `bash selfhost/check-sanitizers.sh <ct>` | `check-sanitizers: OK (711 checks, no sanitizer report)` |
| J-7 | `bash test/ref1/j7_baseline.sh <ct>` | `j7_baseline: 3 passed, 0 failed` |

### 10.5 边界与未完成

- 335 个兜底码仍是 `E-PARSE-999`：本批只加断言，不把具体诊断重新归类；那会改动
  诊断 registry 与编译器行为，属另一项工作，不能在 FR-09 的「只加断言」批次里顺手做。
- 版本保持 `1.3.4`；未 bump、未 tag、未 push。`test/errors` 驱动范围未新开（沿用 §7）。
- `test/README.md` 的裸负例口径已同步为本批的 365（362 + 3 warning-only）与码断言说明。
>

> 2026-12-07 复核：35（`Vec/Map/String`）与 37（`map` 实例绑定）的静态 golden 在 GCC/clang 间出现 `String.Drop` 原型与空行差异，暂移出 golden 集；运行时用例保留在 v1.3.6 再评估。
