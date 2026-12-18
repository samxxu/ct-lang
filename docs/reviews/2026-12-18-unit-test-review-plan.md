# 单元测试评审计划（2026-12-18）

| 项 | 值 |
| --- | --- |
| 状态 | **草案（待用户敲定范围/口径后签字）** |
| 席位 | REVIEW |
| 基线 | 计划基线 `263a8ff25`（2026-12-18）；实际评审前必须再确认 clean commit |
| 范围 | `test/**` 的单元/行为测试与测试夹具、runner、gate 接线；不评审硬件真机 |
| 不改 | 评审阶段不改源码、不改测试夹具、不 bump、不 tag；发现另立 issue |
| 性质 | 测试质量与测试治理评审，不是编译器功能评审 |

## 0. 先确认一个事实

本仓库的 **`test/unit/` 只有一个历史文件**：

```text
test/unit/test_helpers.c
```

[test/README.md](../../test/README.md) 明确说 `unit/` 是 L0 历史夹具，**不再进 gate 1**。  
所以如果“单元测试”只按目录理解，实际可评审内容很少。

本计划建议把“单元测试”理解为：

> **编译器单元/行为测试层 + 这些测试的 runner、gate 接线、golden/负例夹具、测试自证与覆盖质量。**

不是只审 `test/unit/` 一个文件。

## 1. 现有测试版图（初扫，后续以脚本重算）

当前 `test/**` 初扫约：

- 3,134 个文件
- 392 个 `.sh`
- 1,541 个 `.ct`
- 142 个 C 夹具
- 61 个 `.py`

主要层：

| 层 | 目录/入口 | 作用 | 当前门禁状态 |
| --- | --- | --- | --- |
| L0 历史入口 | `test/run.sh` | seed 构建 → `test/cases` → 一个示例 | gate 1 |
| 行为探针 | `test/ast/**` | 一目录一程序，编译/运行/比对 | `check-ast.sh` gate 8 |
| 裸负例 | `test/ast/errors/**` | 362 个裸负例 + 3 个 warning-only | `check-ast.sh` gate 8 |
| 多单元探针 | `test/modules/**` | 跨单元/命名空间/多文件行为 | `check-ast.sh` gate 8 |
| 错误夹具 | `test/errors/**` | `errors/run.sh`，active/retired | `check-ast.sh` gate 8 |
| 模式用例 | `test/patterns/**` | 设计模式端到端 | `check-ast.sh` gate 8 |
| 结构重构回归 | `test/ref1`, `test/ref3`, `test/ref4` | 重构不回归的专项夹具 | 各自 runner / 部分未入 check-all |
| 包管理 | `test/pkg/**` | get/install/update/verify | gate 7 |
| 安全 | `test/security/**` | 安全探针 | gate 14 |
| 文档 | `test/docs/**` | 文档门禁、snippet、镜像 | gate 11 |
| 门禁自证 | `test/gates/**` | 负例/防盲接线 | check-all 的 13b/13c/13d 等 |
| 覆盖 | `test/coverage/**` | gcov 报告型 | 默认 report-only，失败才红 |
| fuzz | `test/fuzz/**` | 固定 seed 变异 | nightly，不是 check-all |
| 验收 | `test/acceptance/**` | PENDING/REGRESSION 探针 | 非阻断 |
| 硬件 | `test/hardware/**`, `baremetal-*` | 模拟/真机前置 | 不在本轮 |

## 2. 评审范围选项

### A. 只审 `test/unit/`

不推荐：

- 只有一个历史文件；
- 不在 gate；
- 不能代表当前编译器的测试质量。

### B. 编译器单元/行为测试层（推荐）

主范围：

- `test/cases`
- `test/ast`（含 `test/ast/errors`）
- `test/modules`
- `test/errors`
- `test/patterns`
- `test/ref1` / `test/ref3` / `test/ref4`
- `test/run.sh`、`selfhost/check-ast.sh`、`selfhost/check-semantics.sh`
- `selfhost/check-warnings.sh`、`selfhost/check-goldens-ast.sh`、`selfhost/check-seed.sh`
- `test/gates`、`test/docs` 中与测试门禁接线相关的部分
- `test/pkg`、`test/security`、`test/acceptance`、`test/fuzz`、`test/coverage`：作为**相邻质量层**做边界审计

不包含：

- 真实硬件/板级验证；
- 性能/功耗的硬件实测；
- 包生态外部仓库的实现。

### C. 全部测试系统

包含 hardware、baremetal、外部包、CI 全链路。  
范围更大，建议作为后续评审，不在本轮。

## 3. 评审问题

### Q1 覆盖与可追溯

- 每个 LANG/SH/phase 退出判据有没有测试？
- 正向/负向/边界/错误路径/所有权/ABI 各有多少测试？
- 哪些源码/行为没有被测试？`gcov` 未覆盖行与未映射需求清单是什么？
- `test/ref*`、`test/gates` 是专项自证，还是替代了通用覆盖？

### Q2 oracle 与断言强度

- golden/expected 由编译器生成后是否经过人工核对？
- 测试断言是“退出码 0”还是同时验证输出、C 编译、运行结果、诊断文本？
- 是否存在弱 oracle：只 grep 一行、只检查 rc、只检查前缀、只检查文件存在？
- 负例是否验证错误位置、错误码/文案、不会写产物、旧文件不变？
- `expected.c/.h/.out` 是否有来源记录/哈希/冻结边界？

### Q3 harness 正确性

- runner 的失败处理：`set -e`/`set -u`、rc 汇总、输出/错误分离、cleanup、临时目录；
- 缺失工具、编译失败、`SKIP`/exit 77、`CI` 环境差异是否会导致“假绿”；
- `TMPDIR`、`timeout`、shell（sh/bash/zsh）、locale、路径含空格、只读目录；
- 测试发现是否有重复/孤儿/未跑目录；编号与 gate 清单是否漂移。

### Q4 确定性与隔离

- 固定 seed、测试顺序、并行/串行、缓存、网络、git、时间、环境变量；
- 测试是否会写仓库、污染 `bootstrap`/`goldens`、留下临时文件；
- macOS 与 Linux/GCC 的 skip/fail 语义是否一致。

### Q5 门禁与 CI

- 哪些测试只是 nightly/报告型/非阻断：fuzz、coverage、acceptance、部分 ref*；
- 这些“未进门禁”的原因是否合理，是否有替代门禁；
- 测试自证（negative fixtures）是否覆盖 gate 本身，删除/漏传测试是否变红；
- 当前开放的 CI-25/26 类问题与本地先行规则是否一致。

### Q6 测试数据与维护

- `test/README.md` 的计数、目录数量、gate 映射是否过期；
- `archive/`、`errors/retired`、历史 `test/unit` 是否明确标注；
- 大量重复脚本/公共 prelude/helper 是否应抽取；
- golden 变更是否有 PR 说明、是否容易误改为“测试追着实现跑”。

## 4. 评审方法

### U0 基线冻结（0.5 天）

- 确认 clean commit（当前工作树有未提交变更，必须先冻结/协调）；
- 重算测试数量、runner、gate 映射；
- 记录当前 `check-all`/`check-ast`/`test/run.sh`/`pkg`/`security` 的 passed/skip/fail 与耗时；
- 不修改源码。

### U1 清单与追溯（1.5 天）

- 生成 `test-inventory.tsv`：文件、目录、层、runner、gate、fixture 类型、最后修改/owner（如可查）；
- 生成 `test-trace.tsv`：需求/issue/phase 退出判据 → 测试；
- 找出孤儿测试、未执行目录、重复/近似测试、只在一处存在的关键断言。

### U2 harness 静态审计（1 天）

- 逐个检查 gate 1/7/8/9/10/11/12/13/13b/13c/13d/14 的 runner；
- 检查 `test/run.sh`、`check-ast.sh`、`check-warnings.sh`、`check-goldens-ast.sh`、`check-seed.sh`；
- 检查 `test/unit` 历史入口、`archive`、`errors/retired`、`acceptance` 的边界说明；
- 用负例/缺工具/失败路径审查假绿可能。

### U3 oracle 与断言审计（1.5 天）

- 按风险抽样：
  - 所有权/drop/return/错误路径；
  - 解析/诊断/负例；
  - trait/ABI/跨 unit；
  - 生成 C 的 warning/golden/体积；
  - 包管理 lock/安全；
- 检查 expected 的来源与断言强度；
- 抽样重跑 plain compile、build、run、`-Wall -Wextra`、ASan/UBSan、golden diff。

### U4 覆盖与动态质量（1.5 天）

- 跑 `test/coverage/run.sh`，分析 gcov 覆盖与未覆盖模块；
- 跑 `test/fuzz/run.sh`，确认 seed、时间/输出上限、崩溃检测；
- 临时环境跑 acceptance PENDING，确认它们不代表 pass；
- 跑固定 seed/重复运行，检查确定性、skips、平台差异。

### U5 测试自证/变异（1 天）

- 用 **临时副本** 注入可控故障（如故意改 expected、删一个 runner 断言、改诊断输出），验证对应 gate 变红；
- 检查 gate 负例是否真的能变红，不修改当前工作树；
- 对不进门禁的 fuzz/coverage/acceptance 记录它们实际能阻止什么。

### U6 报告（1 天）

- 输出 findings，按测试风险分级：
  - **T0** 测试/门禁假绿或关键断言缺失；
  - **T1** 关键行为/错误路径无测试或 oracle 不可靠；
  - **T2** 覆盖/隔离/维护性问题；
  - **T3** 文档/计数/命名/历史夹具问题；
- 给出可执行的测试补充/门禁调整计划，不直接改测试。

## 5. 交付物

- 本计划（签署版）；
- `test/test-inventory.tsv`（或临时评审产物，按最终约定落库）；
- `test/test-trace.tsv`；
- 测试基线运行记录（命令、版本、退出码、passed/skip）；
- 覆盖率/未覆盖模块表；
- 评审报告：`docs/reviews/2026-12-18-unit-test-review.md`；
- findings/建议 issue 列表（不直接改实现）。

## 6. 初排期（待确认）

| 阶段 | 目标窗口 | 工作日 | 产物 |
| --- | --- | ---: | --- |
| U0 | 2026-12-18 | 0.5 | 基线/环境/当前计数 |
| U1 | 2026-12-19 ～ 12-20 | 1.5 | 测试清单/追溯矩阵 |
| U2 | 2026-12-21 | 1 | runner/gate 静态审计 |
| U3 | 2026-12-22 ～ 12-23 | 1.5 | oracle/断言审计 |
| U4 | 2026-12-24 ～ 12-25 | 1.5 | 覆盖/fuzz/acceptance/确定性 |
| U5 | 2026-12-26 | 1 | 测试自证/变异 |
| U6 | 2026-12-29 | 1 | 报告与建议 |

总计约 **8 人日**；不占 phase、不 bump、不打 tag、不触碰硬件。  
若只看 `test/unit`，范围会降到不足半天，但结论没有代表性。

## 7. 需要先敲定的 4 件事

1. **范围**：按推荐 B（编译器单元/行为测试层 + 相邻质量层），还是只审 `test/unit`，还是 C 全测试系统？
2. **基线**：当前工作树有未提交的 bootstrap/test golden 变更；是否先冻结到某个 clean commit（建议）？
3. **是否包含** `test/pkg` / `test/security` / `test/acceptance` / `test/fuzz` / `test/coverage` 这五个相邻层？
4. **输出口径**：只出报告，还是报告 + findings issue；是否授权在评审阶段运行全量门禁（不改代码）？

## 8. 默认建议

按 **B** 执行，基线冻结到 clean commit；包含五个相邻层做边界审计；先出报告和 findings issue，不直接改测试代码。  
评审重点不是“测试数量多不多”，而是：**关键行为是否有可靠 oracle、门禁是否真能变红、测试是否覆盖了实现的所有权/错误/ABI 边界。**
