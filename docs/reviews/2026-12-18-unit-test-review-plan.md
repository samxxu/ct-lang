# 单元测试评审计划（仅 `.ct` 夹具，2026-12-18 修订）

| 项 | 值 |
| --- | --- |
| 状态 | **草案（待用户敲定范围/基线/输出后签字）** |
| 席位 | REVIEW |
| 计划基线 | `263a8ff25`（2026-12-18）；实际评审前必须重新确认 clean commit |
| 范围 | **`.ct` 测试夹具及其配套 expected 文件**；不做 runner/CI/硬件/包管理/安全基础设施的全面审计 |
| 不改 | 评审阶段不改源码、不改测试、不 bump、不 tag；发现另立 issue |
| 性质 | 单元测试的语义覆盖、夹具质量、oracle 强度与语料维护评审 |

## 0. 先确认范围

本仓库的 `test/unit/` **没有 `.ct` 文件**；它只有一个历史 C 文件：

```text
test/unit/test_helpers.c
```

[test/README.md](../../test/README.md) 明确说它是 L0 历史夹具，不再进 gate 1。

因此，按“只审单元测试、主要针对 `.ct`”这个方向，建议把“单元测试”定义为：

> **`test/` 下以 `.ct` 为输入、验证编译器行为的测试夹具，以及和这些 `.ct` 直接配对的 expected/args/negative 断言文件。**

不把 shell runner、CI、包管理、安全、硬件和覆盖基础设施本身作为主评审对象；只在解释一个 `.ct` 如何被执行/判定时阅读必要的 runner 片段。

## 1. 建议纳入的目录

| 目录 | `.ct` 数量（初扫） | 判定 |
| --- | ---: | --- |
| `test/cases/**/*.ct` | 33 | 纳入：L0 编译 golden |
| `test/ast/**/*.ct`（含 `test/ast/errors`） | 1,057（其中 `errors` 411） | 纳入：主行为/负例 |
| `test/errors/**/*.ct` | 62 | 纳入：active/retired 负例 |
| `test/modules/**/*.ct` | 231 | 纳入：多单元/命名空间行为 |
| `test/patterns/**/*.ct` | 6 | 纳入：行为探针（数量少） |
| `test/ref1/**/*.ct`、`test/ref3/**/*.ct`、`test/ref4/**/*.ct` | 5 | 纳入：重构回归夹具 |
| `test/acceptance/**/*.ct` | 2 | **边界**：smoke/验收，不是单元测试 |
| `test/pkg/**/*.ct` | 16 | **排除**：包管理集成 |
| `test/security/**/*.ct` | 1 | **排除**：安全探针 |
| `test/fuzz/**` | 0（生成） | **排除**：变异/fuzz 语料 |
| `test/hardware/**`、`test/baremetal-*` | — | **排除**：模拟/硬件 |
| `test/unit/**` | 0 | 无 `.ct`，不纳入 |

数量会随仓库前进变化；实际评审以 U0 重算的清单为准。当前 `test/README.md` 的计数也有过期迹象（例如 `test/ast` 目录数），这是 U1 的核查项，不在开工前先下结论。

## 2. 要审什么

### Q1 语义覆盖

- 每个 `.ct` 测的是哪个语言/编译器行为？是否有对应正式需求/issue/phase 判据？
- 正向、负向、边界、错误路径、所有权/drop、ABI/跨单元、诊断位置/文案是否覆盖？
- 哪些 `.ct` 是重复的、重叠的、只测“能编译”的、或没有明确行为断言？
- 哪些 LANG/SH/phase 判据找不到 `.ct` 夹具？

### Q2 `.ct` 夹具质量

- 一个夹具是否只测一个主要行为，是否最小化；
- 是否依赖外部环境、路径、网络、locale、随机数、时间或未声明的 stdout；
- 是否使用未稳定的内部机制来伪造行为，导致测试和实现耦合；
- 是否有“测试通过但无法证明目标行为”的空壳（只 `return 0`、只编译、无输出断言）；
- 命名、编号、目录约定是否一致；`prog.ct`/`<case>.ct` 与 expected 是否成对。

### Q3 oracle 强度

- `.expected.out` 是否逐字比对 stdout/退出码，还是只检查某一前缀；
- `.expected.c`/`.h` 的 golden 来源是否为编译器生成、是否经过人工核对、是否可复现；
- 负例是否同时验证：
  - 非零退出；
  - 诊断位置；
  - 诊断码/关键文案；
  - 不写产物/不改旧文件（适用时）；
- 只 grep 一行、只看 `rc=0`、只看“文件存在”的弱 oracle 清单。

### Q4 语料维护

- 孤儿/未执行/重复/退役 `.ct`；
- `archive/`、`errors/retired`、历史 `test/unit` 的标记是否明确；
- expected 与 `.ct` 的配对是否完整；
- 大量相同 prelude/helper 是否应当抽取；
- `test/README` 与目录/计数/runner 映射是否漂移。

### Q5 测试自证（只针对 `.ct` 语义）

- 抽取一部分 `.ct`：在**临时副本**中故意破坏一个行为，确认对应 expected/runner 会变红；
- 只验证 `.ct` 夹具能否失败，不要求审完整 CI/runner 架构；
- 不修改当前工作树。

## 3. 方法

| 阶段 | 工作 | 产物 |
| --- | --- | --- |
| V0 | 冻结 clean commit；重算每个目录的 `.ct`/expected/args 配对和数量；确认工作树状态 | 基线记录 |
| V1 | 建 `.ct` 夹具清单；按语言特性/需求/phase 判据建覆盖矩阵；找缺口/重复/孤儿 | `test-ct-inventory.tsv`、`test-ct-trace.tsv` |
| V2 | 按风险抽样（解析/类型/diagnostics/所有权/ABI/跨单元/边界）逐类审 `.ct` 内容与最小性 | 夹具审计表 |
| V3 | 审 expected/oracle：stdout、退出码、诊断、golden 来源、弱断言 | oracle 审计表 |
| V4 | 检查 `.ct` 的确定性/隔离：环境、路径、输出来源、平台、随机/时间；必要时在临时环境重跑 | 复现记录 |
| V5 | 语料维护：孤儿/重复/retired/archive、命名编号、README 计数、expected 配对 | 语料清单 |
| V6 | 汇总 findings，按 T0–T3 分级，提出补测试/治理计划 | 评审报告 |

### 建议抽样口径

- 全量机器扫描全部 `.ct` 的路径/配对/规模/命名/引用；
- 人工深读按类别抽样：
  - 解析/语法；
  - 类型/泛型/trait；
  - 所有权/drop/return/错误路径；
  - ABI/跨单元/导出；
  - 诊断/负例；
  - 边界/容量/平台相关；
- 负例和高风险 `.ct` 优先；不做“每行都读”的机械承诺。

## 4. 交付物

- 本计划的签署版；
- `.ct` 清单/配对表（TSV）；
- 需求到 `.ct` 的追溯矩阵；
- oracle/弱断言清单；
- 评审报告：`docs/reviews/2026-12-18-unit-test-review.md`；
- findings/issues（由用户决定是否单独立项）。

## 5. 初排期（待确认）

| 阶段 | 目标窗口 | 工作日 |
| --- | --- | ---: |
| V0 | 2026-12-18 | 0.5 |
| V1 | 2026-12-19 | 1 |
| V2 | 2026-12-22 ～ 12-23 | 1.5 |
| V3 | 2026-12-24 | 1 |
| V4 | 2026-12-25 | 0.5 |
| V5 | 2026-12-26 | 0.5 |
| V6 | 2026-12-29 | 0.5 |

合计约 **5.5 人日**；不占 phase、不 bump、不打 tag、不触碰硬件。

## 6. 需要确认

1. **范围**：是否按上表纳入 `cases` / `ast`（含 `errors`）/ `errors` / `modules` / `patterns` / `ref1/ref3/ref4`，并把 `acceptance`、`pkg`、`security`、`fuzz`、`hardware` 排除？
2. **配套文件**：审 `.ct` 时是否同时审其 `.expected.out` / `.expected.c` / `.expected.h` / `.expected-err` / `.args`？（建议是；否则无法判断 oracle。）
3. **基线**：当前 HEAD 是 `7dbced58c`，工作树仍有未提交的 bootstrap/DeclWriter/ShellWriter/golden 变更；是否先冻结到一个 clean commit 再开始？
4. **输出**：只出评审报告，还是报告 + findings issues；评审过程中是否允许运行相关 `.ct` 子集（不改源码/测试）？

默认建议：**按本计划范围执行；`.ct` 必须连同 expected/args 一起审；先冻结 clean commit；只运行测试子集与必要的临时复现，不改测试。**
