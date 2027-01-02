# v1-PH-2 · S10 收口清单（已执行，2026-11-27）

> 中文。REQ 起草 2026-11-27，锚点 `3c92e20d`。
> 依据：[卡 §2 S10](card.md)、[E-V3-11](card.md#3-退出判据)、
> 卡内「S10 的版本纪律」注。
> 本文是**施工用清单**，不是新的退出判据；判据以卡为准。**S10 已执行**：结果与原始输出见
> [卡 §6–§7](card.md)；本文件只保留施工口径与待所有者事项。

## 1 当前快照（2026-11-27）

| 项 | 状态 |
| --- | --- |
| S0–S8 尾、S8c、S9 | 已入库；S8r2 单文件默认 LIR、known-gap 清零；S8 尾 D5/D6/外壳落盘（`Emitter.h.ct` 9872→1545）；S8 收尾 D-013 真 lowering（自举 1638/1638、语料 498/498）与外壳行化（882 夹具 0 差异） |
| S8 §5 签字 | **已完成（`0e2edb15`，2026-11-28）**：两份 S8 文档 REV 均「复核通过」，dogfooding §3.7 可读性通过，`D-030` 转 `accepted` |
| S8a（LANG-31，可砍） | **改为必做（2026-11-28 撤回 deferred）**：issue 转回 `open`，施工卡已有；与 I2 共用 D-028 解析表 |
| I2（接口值下标） | **新纳入 1.2**（E-V3-9e）：未开工，先出 ADR（拟 `D-034`）并裁定 I2-Q2–Q4 |
| S8b 剩余 | §3.6 已补 D6/D4/D2 行块/D3a–c；**R1/R2 已完成**（`6ba2a627` Pkg 53→51、`1d93fd77` Symbols 41→24；审计表 `docs/design/s8b-rem-audit.tsv`）；R3/R4/R5–R7/R8 待开 |
| 未关闭 issue | DESIGN-1、TEST-27 已于 2026-11-28 转 `verified`（EDITOR 签收，见 Q-11） |
| ADR | `D-030`、`D-032` 已 `accepted`；`D-031`（I1）与 `D-034`（I2）待立 |
| 判据 | `E-V3-10` 已由 [CR-V3-1](card.md#8-判据变更记录) 改写为「selfhost/ct-ast 与 lib/core 各一处 manifest allow」；实施卡 [D032-C1](https://github.com/samxxu/ct-governance/blob/main/docs/design/d032-internal-c-boundary-construction.md) 已交 |

## 2 开工闸（不清零不进 S10）

| # | 前置 | 判据 | 负责人 |
| --- | --- | --- | --- |
| G-1 | S8r2 + S8 尾签字 | [差异清单 §5](../../reviews/2026-11-27-s8-ir2-diff-list.md#5-签字) 有 DEV 证据行（含 S8 尾）与 REV「通过」行，且注明「回退 ≠ 已降级」 | DEV → REV |
| G-2 | S8b 生成 C 可读性 | REVIEW 签字（E-V3-9b）；REQ 2026-11-28 已裁定方案 A（条件通过、保留 SH-123），待 REV 补 `dogfooding §3.8` 最终计数与抽查后签 | REV |
| G-3 | S8b 剩余处置 | D2 符号表 / D3 / D4 / D6 二选一：做完，或由所有者裁定 deferred 并写入本文 §6 | 所有者 |
| G-4 | S8a 去留 | 同上：做（E-V3-9d）或整体 deferred（卡允许） | 所有者 |
| G-5 | `D-030` 签收 | 状态改 `accepted`，签收行非作者席位 | REV |
| G-6 | DESIGN-1 / TEST-27 | 转 `verified` 或明确 deferred，附证据 | REQ / REV |

## 3 版本 bump 清单

**原则**：源码、golden、版本串分提交；先 bump 后重基线，重基线单独提交。

| # | 对象 | 动作 | 数量 |
| --- | --- | --- | --- |
| V-1 | `selfhost/ct-ast/main.ct` | `CTC_VERSION "1.1.0"` → `"1.2.0"` | 1 处 |
| V-2 | seed | `bash selfhost/gen-seed.sh`，整目录 + `bootstrap/MANIFEST.sha256` 提交；两轮逐字节 | `bootstrap/ct-ast/**`（含 `main.c` 版本串） |
| V-3 | `test/goldens/ast/**` | 25 份静态 golden 的 banner 随版本变化，按既有重基线流程重生成（不手改） | 25 |
| V-4 | `test/cases/**` | `.expected.c` / `.expected.h` banner 重生成 | 50 |
| V-5 | 版本断言脚本 | `test/ast/p80_docs.sh`、`p81_box.sh`、`p82_docs.sh`、`p83_verify.sh`、`p83_legacy.sh`、`pkg19_20_rows.sh` 里的 `1.1.0`/`v1.1.0` 字面量 | 6 个脚本 |
| V-6 | 其他带版本串的夹具 | `test/modules/p39_lib`、`test/conformance/pkg/v1/index` | 2 |
| V-7 | 文档 | `README.md`（头行与两处「v1.1.0 的实测」）、`docs/README.md` 头行、`docs/roadmap.md` 的 v1-PH-2 行（收口版本 `v1.2.0`、状态 ✅、单元格只写索引） | 3 |
| V-8 | 卡 | v1-PH-2 卡状态转「完成」，§7 收口表补齐 E-V3-1…11 | 1 |
| V-9 | 流水账 | `docs/history/phase-log.md` 版本记录表加 `v1.2.0` 行 | 1 |
| V-10 | 指标 pin | `p88 live pin`、`test/ir/README.md` 覆盖率若随版本或代码变化，同批校准 | 视实测 |
| V-11 | [stable-subset](../../stable-subset.md) 分档更新 | 为本期新能力补行或改档：自定义下标协议（D-028）、函子签名（D-029）、`Str`/`String` 的 `print`/`println`（D-030）、`c-boundary` 默认 strict（S9）；泛型 ADT 行已标「v1.2.0 起」 | 4 条 |

**V-3 例外**：若 25 份 golden 与版本无关（实测确认），则跳过，并在 S10 记录里写明「实测无 banner」。不要凭印象跳过。

## 4 冷/热构建（不立项）

按 [roadmap 未排期项](../../roadmap.md) 的口径，在 S10 收口提交上各测一次，写入流水账：

| # | 动作 | 记录 |
| --- | --- | --- |
| C-1 | 冷构建：清 build cache 后 `ct build`（或等价入口）计时 | 用时、机器、commit |
| C-2 | 热构建：同树连跑第二次计时 | 同上，并给出冷/热比值 |
| C-3 | 结论 | 只记录不设门禁；异常时进需求池，不在 S10 修 |

## 5 分发产物

| # | 动作 | 判据 |
| --- | --- | --- |
| P-1 | Linux x86-64 上 `bash selfhost/make-dist.sh` | `dist/ct-linux-x64.tar.gz` + `.sha256`；**dist 不入 git** |
| P-2 | 产物自检 | `tar -tzf` 得 `ct` 与 `ctc` 链接；`./ct -v` == `1.2.0`；`sha256sum -c` 通过 |
| P-3 | 冒烟 | 用产物编译并运行 `examples/50_ref_out`、`examples/52_box_new`（与 `release.yml` 同款断言） |
| P-4 | 文档 | `docs/dist.md` 的示例版本串与稳定 URL 不需改（`v<MAJOR>.<MINOR>.<PATCH>`）；如示例写死旧版本，同批更新 |

## 6 收口记录必写内容

S10 提交里的收口记录（卡 §7 或流水账）必须回答，缺一不算收口：

1. **S8a 去留**：做了 → 附 E-V3-9d 证据；没做 → 记 `deferred`、理由与触发条件（卡已授权）。
2. **S8b 剩余**：D2 符号表 / D3 / D4 / D6 各自「已做 / 不做 + 理由」，附最终 LOC 与计数（自由函数 / `realloc` / `snprintf` / 判别式 / `Vec` / `Result`）。
3. **S8 §3d 剩余边界**：[差异清单 §3d](../../reviews/2026-11-27-s8-ir2-diff-list.md#3d-仍未做剩余清单) 四条照抄一遍——外壳未完全 LModule 化、「回退改真修复」技术债、覆盖率数字、"回退 ≠ 已降级"。
4. **issue 收口**：DESIGN-1、TEST-27、LANG-31（或 deferred）、LANG-30（已 `verified`）逐条状态。
5. **ADR**：`D-030`（及 S8a 若做的 `D-031`）状态。
6. **门禁原始输出**：§7 每一项的末行。

## 7 门禁矩阵（S10 提交前全绿）

| 门禁 | 命令 | 期望 |
| --- | --- | --- |
| 全量 | `bash selfhost/check-all.sh` | 全绿（门数按当期实际，卡上写 8/9 时以脚本输出为准） |
| 语料 | `bash selfhost/check-ast.sh <ct>` | fixpoint，0 失败 |
| 静态 golden | `bash selfhost/check-goldens-ast.sh` | 25/25 逐字节 |
| seed | `bash selfhost/check-seed.sh` | 两轮逐字节 |
| 告警 | `bash selfhost/check-warnings.sh` | 0 条 |
| sanitizers | `bash selfhost/check-sanitizers.sh` | 无报告 |
| 文档 | `python3 test/docs/check-docs.py` + `--selftest` | OK |
| 台账 | `bash tools/check.sh g6` | OK，无 `open` 残留（或 deferred 有记录） |
| 治理 | `bash tools/check.sh g0 && bash tools/check.sh g1 && bash tools/check.sh g8` | OK |

## 8 禁止项

- **不自动打 tag、不自动发 release**：annotated tag 与 GitHub Release 由所有者手工验证后创建（卡内版本纪律）。
- 不在同一提交里混「版本串 bump」与「语义/实现改动」。
- 不改已发布 tag，不改 `test/archive/**`。
- 不为凑绿改判据；判据冲突就地停并改卡。

## 9 建议提交切分

1. `chore(seed): v1.2.0 前 seed 重生成`（若与版本无关的代码已定）
2. `chore(release): CTC_VERSION 1.2.0 与 25+50 份 golden 重基线`
3. `docs(release): README / docs/README / roadmap / 卡 / 流水账 v1.2.0`
4. `docs(release): S10 收口记录（S8a、S8b、§3d、issue、门禁输出）`

## 10 待所有者裁定

| # | 问题 | 影响 |
| --- | --- | --- |
| O-1 | S8a（LANG-31）做还是 deferred | **本轮结论：deferred**（卡已授权可砍）；未做 `D-031`，触发条件见卡 §6 |
| O-2 | S8b 剩余 D2 符号表 / D3 / D4 / D6 做多少 | **所有者 2026-11-28 裁定：按方案 A 补完**。施工卡 [s8b-remaining-construction](https://github.com/samxxu/ct-governance/blob/main/docs/design/s8b-remaining-construction.md)（`S8B-REM-1`）：D2 三大表（`funcs`/`vars`/`structs`）、D3 两域（`Pkg` 53 / `Symbols` 41）、D4 判别式；D6 已完成。E-V3-9b 待收官后转「通过」 |
| O-3 | `v1.2.0` 的 tag 与 release 何时手工执行 | **待所有者**；精确命令与校验项见卡 §7.5 |

## 11 执行结果（2026-11-27）

| 项 | 结果 |
| --- | --- |
| 版本 | `CTC_VERSION 1.2.0`；README / docs/README / AGENTS / roadmap / phase-log / stable-subset 同步 |
| seed | 73 `.c` + 140 `.h` 重生成；`check-seed` 两轮逐字节 + 手改负例红 |
| stable-subset | v1.2 冻结：下标协议、函子、`print`/`println`、默认 strict 入「已冻结」；6 个到期条目转档；保留 1 条「冻结中」 |
| 冷/热构建 | 4.17s / 3.47s（比值 0.83）；只记录，不设门禁 |
| dist | `ct-linux-x64.tar.gz`（static musl，ELF x86-64）；sha256 `94269e42915be9701d655c2d3db1efc0b72fc7db6833e37a9337690266e2d85d`；2,262,035 B；不入 git；冒烟已在 podman linux/amd64 通过（含 lib/core 13 文件；QEMU 资产仍无） |
| 门禁 | `check-all` 8 门、`check-seed`、sanitizers 662、`check-docs`、`g0/g1/g6/g8`、`test/ir` 15 checks |
| tag/release | **未创建**（按所有者版本纪律）；手工命令见卡 §7.5 |

## 12 收口后队列（2026-11-28）

> 1.2.0 已提交、未打 tag。以下是收口后的排队项，**按前置排序**；写者一栏是唯一可动该文件集的席位。
> 状态词只用：`待签` / `待开` / `进行中` / `已完成` / `登记`。
> **角色边界（所有者 2026-11-28）**：REV 只写评审报告与样例代码，不改其它文档或代码；
> 产物头部的状态落笔由 EDITOR（或该产物的作者席位）执行，REV 只出评审结论。
>
> **设计与签收（所有者 2026-11-28 补充裁定）**：**ARCH 不得缺位**——按工程规范
> [§3.4 架构（ARCH）](../../spec/ai-coding-workflow.md#34-架构arch)，技术选型、技术可行性与
> 架构设计归 ARCH；ADR 由 ARCH 起草，**EDITOR 审核签收**（非作者席位），签收后由
> **REQ 安排具体任务与排期**；REV 只出评审结论与样例代码。ADR 未签收前，DEV 不得按该设计动代码。
>
> **非阻塞原则**：REQ 的文档同步（spec §4.66 / c-shim-contract）与 REV 的评审都**不进入
> DEV 的提交前置**；DEV 可连续 M1 → M2 → M3，也可让 S8B 的 R3–R8 与 D032-C1 并行
> （文件集不重叠）。任何一项若被写成"等 REQ 复核"或"等 REV 签字才能开工"，即视为排程错误。
>
> **DEV 无阻塞确认（2026-11-28，REQ 复核）**：DEV 队列里**没有任何一项以 REQ/REV/EDITOR 的
> 未完成动作作为开工前置**。逐项核过：
> - **I2（Q-8）**：`D-034` 已 `accepted`；诊断码口径已定（用 §2 文案、不新增 `E-` 码，需编码时
>   同提交补 `codes.md`）；`.h.ct` 的标记只涉及源码解析（build 读源码，不需要预编译头）；
>   `index` 可复用 `Parser.h.ct:4059` 的后置 `mut` 识别位；I2-5 的 spec §4.80 由 REQ 落、不占 DEV。
> - **I1 附条件探针（C1–C4）**：独立测试任务，不依赖任何签字，可与 I2 并行。
> - **发版（D1–D3）**：排在 I2 之后，不是 DEV 当前开工前置。
> - **并行文件集**：I2 只动 `selfhost/frontend/{parse,sym}`、`backend/{lir,emit}`、`test/ast`；
>   与 REV 的 `docs/reviews`、EDITOR 的 `docs/**` 不重叠。
> - **工作区提示**：当前有未提交的 `bootstrap/ct-ast/{Parser.c,Symbols.h}` 与 `MANIFEST.sha256`
>   （非 REQ 改动，未触碰）；若属 DEV 的 seed 重生成中间态，按 DEV 自己的提交节奏处理即可，
>   不构成 REQ 前置。
>
> **REQ 复核记录（2026-11-28）**：R1/R2 审计表 `docs/design/s8b-rem-audit.tsv` 已复核——
> 53 + 17 处逐条归桶齐全（38 带界拷贝 / 2 a / 1 c / 7 d / 5 vsnprintf / 17 b），
> 与提交信息一致；小瑕：`Pkg.h.ct:3270` 的 function 列写成 `install_main`，实为
> `pkg_official_resolve`，不阻塞。
>
> **REQ 验收记录（D-032 M1–M3，2026-11-28）**：M1 `feb6caa5`、M2 `981f2ee9`、
> M3 `653dec09`。实测 shim：selfhost 66 → 3、lib/core 8 → 0、`bootstrap/ct-ast` 68 → 3
> （合计 74 → 3，seed 侧 5 → 3）。`--show-c-boundary`：lib/core 8 个单元与 `utf16/` 子树
> 均 `allow`，`test/cases`、`examples` 仍 `strict`；三个负例（删包根清单 → 全回 strict；
> `lib/core/utf16/ct.pkg: c-boundary = strict` → 该子树 strict、根单元仍 allow；包外 allow
> 不外溢）经 `test/ast/p65_policy.sh` 与临时副本独立复测通过。门禁：`p65_regression`、
> `p65_policy`、`CT_C_BOUNDARY=allow check-goldens-ast` 25/25、`check-seed` 两轮逐字节
> （73 .c + 75 .h）全绿。剩余：REV 只读复核（不改状态），状态由 EDITOR 落。

| # | 事项 | 状态 | 写者 / 批者 | 前置 | 依据 |
| --- | --- | --- | --- | --- | --- |
| Q-1 | D-032 设计签收（内部层 C 边界豁免） | **已完成** | REV | 无（ADR 已 `proposed`） | [D-032](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-032.md)、[签收包](../../reviews/2026-11-28-signoff-package.md) |
| Q-2 | D032-C1 实施 M1（`c_boundary_for`/`leaks_for` 同源解析 + 两处 `ct.pkg`） | **已完成**（`feb6caa5`） | DEV | — | [施工卡](https://github.com/samxxu/ct-governance/blob/main/docs/design/d032-internal-c-boundary-construction.md) |
| Q-3 | D032-C1 实施 M2（selfhost 63 个 shim 退场） | **已完成**（`981f2ee9`，66 → 3） | DEV | — | 同上 |
| Q-4 | D032-C1 实施 M3（lib/core 8 个 shim 退场，含 utf16 子树） | **已完成**（`653dec09`，8 → 0；seed 5 → 3；REQ 验收见下） | DEV | Q-3 | 同上 |
| Q-5 | S8B-REM-1 R1/R2（Pkg 2 处、Symbols 17 处） | **已完成**（`6ba2a627`、`1d93fd77`） | DEV | 无 | [S8B 施工卡](https://github.com/samxxu/ct-governance/blob/main/docs/design/s8b-remaining-construction.md)、[审计表](../../design/s8b-rem-audit.tsv) |
| Q-6 | S8B-REM-1 R3/R4（取值 API、lock 字段）与 R5–R7（三大表）、R8（判别式） | **已完成**（R3 `e23338db`、R4 `75fcb698`、R5 `9a0312a0`、R6 `3026f9bb`、R7 `233727d5`、R8 `bd252782`；realloc 96→87） | DEV | **无**（R1/R2 审计已由 REQ 复核；c/d 类由 DEV 自判，REQ 事后验收） | 同上 §3、[审计表](../../design/s8b-rem-audit.tsv) |
| Q-7 | S8「拼写表迁 `LModulePlan`」 | **ADR 已无条件签收**（`D-033` `accepted`，`23eaab8d`）；实施排 `v1-PH-3`（v1.3.0） | ARCH 起草（已完成）→ **EDITOR 签收（已完成）** → REQ 排实施切片 → DEV | 无（实施前置 S8B R8 已完成） | [D-033](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-033.md)、[REQ-SPELL-1](../../planning/requirements-pool.md)、差异清单 §3d |
| Q-8 | I2 接口值下标（两阶段） | **已完成**（I2-1…I2-5 已落；REQ 验收 2026-11-28 通过；余 REV 报告入库与 EDITOR 状态） | ARCH 起草 `D-034`（已 accepted）→ EDITOR 签收 → REQ 排期 → DEV（已交付） | 施工卡 [I2-C1](https://github.com/samxxu/ct-governance/blob/main/docs/design/i2-interface-subscript-construction.md) §9；起草输入见 [D-034 输入包](https://github.com/samxxu/ct-governance/blob/main/docs/design/i2-d034-drafting-input.md) | [REQ-I2-1](../../planning/requirements-pool.md)、[RFC 评估 §3.1](../../reviews/2026-11-27-indexable-rfc-evaluation.md) |
| Q-9 | dist 产物冒烟 | **已完成**（`0911029a`；本地方案 B 复跑通过，见下注） | DEV（CI/构建） | 无 | 卡 §7.3；口径见本节末注 |
| Q-10 | `v1.2.0` annotated tag + release | 待开（仅所有者） | 所有者 | 收口提交已推送；§7.5 五项校验 | 卡 §7.5 |
| Q-11 | TEST-27 / DESIGN-1 状态 | **已完成**（EDITOR 签收 2026-11-28：两 issue 均 `verified`；依据 [REVIEW 复核报告](../../reviews/2026-11-28-q11-test27-design1.md)） | **REV 出评审结论 → EDITOR 签状态**（T-8：状态词由 REVIEW 写、EDITOR 签） | 证据包 | 本文 §1 |
| Q-12 | LANG-31（常量键折叠，I1） | **已完成**（D-031 accepted + issue verified；附条件 C1–C4 补测 `4df6568a`，`check-ast 1754/0`） | DEV 初稿 → ARCH 技术审定（已完成）→ **EDITOR 签收** → REQ 排期 → DEV（T1–T5 已完成） | spec §4.79（已落）；D-031 §8 附条件已补；签收口径已对齐（`f0ce1746` + `b4f3a568`） | [D-031](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-031.md)、[LANG-31](../../../issues/lang/lang-31-const-key-fold.md)、[REQ-INDEXFOLD-1](../../planning/requirements-pool.md) |
| Q-13 | 补 S8b R1/R2 的收官报告节（`dogfooding` §3.8：LOC/`snprintf` 前后、审计表引用） | **已完成**（`9eb519c4`） | DEV | **无** | [S8B 施工卡](https://github.com/samxxu/ct-governance/blob/main/docs/design/s8b-remaining-construction.md) §4 第 6 条 |
| Q-14 | T-8 门禁允许 EDITOR 签收 ADR（B1） | **已完成**（`f0ce1746`；待 EDITOR 审核） | REQ（所有者 2026-11-28 授权直接修复）→ EDITOR | 无 | 本节 Q-12 注；`test/docs/check-docs.py` |
| Q-15 | ADR 规范对齐（B2：`AGENTS §0.7` + 规范矩阵 + sha pin） | **已完成**（`b4f3a568`；待 EDITOR 审核） | REQ（所有者授权直接修复）→ EDITOR | 外部主规范副本需 EDITOR 后续同步（见注） | `AGENTS.md`、`docs/spec/ai-coding-workflow.md` |
| Q-16 | E-V3-9b 条件通过裁定（方案 A） | **已完成**（EDITOR 2026-11-28 落卡：E-V3-9b 通过（条件）） | REQ 裁定 → REV 出结论（已完成）→ EDITOR 落 card 状态 | 无 | [REV 报告](../../reviews/2026-11-28-ev39b-rev.md)；卡 §6 E-V3-9b |
| Q-17 | DOC-107 英文参考/实践/生态/工具（**tag 前置**，7,854 行 / 18 份） | **进行中**（S1–S4 已完成，余 S5 spec 4,127 行） | S3/S4：REQ 起 DEV 子 Agent（已完成）；S5：所有者派主 DEV；REV 抽查 → EDITOR 签收 | EN-0 已落；S5 另需 [DOC-108](../../../issues/docs/doc-108-clear-language-wrapper-sections.md)（Q-18） | [DOC-107 §2 排期](../../../issues/docs/doc-107-english-docs-reference-backlog.md#2-排期req-2026-11-29按建议顺序切-5-片) |
| Q-18 | DOC-108 清除 `## 中文` 空包装节（6 份）+ 导航索引补两行 | **已完成**（DOC-108 `verified`，`c857db26` 等） | DEV → EDITOR | 无 | [DOC-108](../../../issues/docs/doc-108-clear-language-wrapper-sections.md) |
| Q-19 | **SH-125 F1**：`make-dist.sh` 打包内置层 + 位置无关启动器 | **已完成**（SH-125 `verified`；`make-dist.sh` 含 `lib/core`） | DEV | — | [SH-125 §5](../../../issues/selfhost/sh125-installed-toolchain-builtin-layer.md) |
| Q-20 | **SH-125 F2**：`find_builtin()` 判定改权威来源（不再认路径拼写） | **已完成**（SH-125 `verified`，`90d68eb6`） | ARCH 定优先级 → DEV | — | 同上 |
| Q-21 | **LANG-33**：`CharStr` 迁入 `lib/core`（内置层宿主映射） | 待开（**tag 前置**，所有者 2026-11-29 纳入 1.2） | ARCH `D-036` → EDITOR 签 → DEV S1–S3 → REV → STD 0.21.0 | 无（编译器的 B1/B2 阻碍在本项内修） | [LANG-33](../../../issues/lang/lang-33-charstr-into-core.md) |
| Q-22 | **LANG-32**：模板字面量（T）+ 方法可变参数（V） | **已完成**（`verified`；期间派生 LANG-34 已修） | DEV → REV → EDITOR | — | [LANG-32](../../../issues/lang/lang-32-variadic-methods-and-print-template.md) |
| Q-23 | **LANG-35**：三类型 `print`/`println` 统一变参 + 系统 IO 透传 | **已完成**（`verified`；S1a 长串阈值 32 KB 经 REV 复审 verified，`check-all` 8 门绿） | DEV S1–S4 → REV | LANG-33、LANG-32 均已 `verified` | [LANG-35](../../../issues/lang/lang-35-unified-variadic-print.md) |
| Q-24 | **DOC-109**：文档样例改用现行 std 0.20.0 API（旧名清零） | **已完成**（`verified`；`747d2d9f` + `e3ffbe71`，EDITOR `ad48afa1`，REV 二审见 [报告](../../reviews/2026-11-30-doc-109-111-rev.md)） | DEV → REV → EDITOR | 无 | [DOC-109](../../../issues/docs/doc-109-stale-std-api-in-samples.md) |
| Q-25 | **DOC-110**：README/spec 的 LANG-33 事实同步（首屏、§3、§8、改名表） | **已完成**（`verified`；`1b875b6a` + T2b `6c8fac1a`，EDITOR `c87df250`） | DEV → REV → EDITOR | LANG-33 `verified` | [DOC-110](../../../issues/docs/doc-110-readme-lang33-fact-sync.md) |
| Q-26 | **DOC-111**：英文镜像 `print`/`println` 语义同步（LANG-35 / S1a） | **已完成**（`89aa6c34` 落地、REV verified；台账转 `superseded`，后续英文全量重译由 [DOC-116](../../../issues/docs/doc-116-english-full-retranslation.md) 承接） | DEV → REV | LANG-35 §7.10 F4 | [DOC-111](../../../issues/docs/doc-111-english-print-semantics-sync.md) |
| Q-27 | **LANG-36**：含 owning 字段的聚合体作 `Vec` / `Map` 元素（守卫误报 + 声明初始化漏报） | **已完成**（S1/S2/S3 + F1–F4 全 `verified`；REV5 `d792428f`，EDITOR 签收 `c53a171c`；dist 随 D1 重出 `94269e42…`） | ARCH 定 move 口径 → DEV → REV | SH-102 口径；阻断 LANG-28 验收第 1 条 | [LANG-36](../../../issues/lang/lang-36-owning-aggregate-container-elements.md) |
| Q-29 | **LANG-38**：内置层 `str_concat` / `str_dup` / `str_dup_len` 命名退场（REQ-STRNAME-1） | **已完成**（`verified`；实现 `b3e0eb05`、夹具补回 `f3a539a1`、REV 两轮） | ARCH → DEV → REV → EDITOR | 与 Q-28 同批；共用一次 pin 重钉与一次 dist 重出 | [LANG-38](../../../issues/lang/lang-38-builtin-string-helper-naming.md) |
| Q-28 | **LANG-37**：模板字面量缺值出口与流出口（`.format()` / `.print_to`，REQ-FMT-1） | **已完成**（`verified`；实现 `b3e0eb05`、REV 两轮、D1 dist `9c3db8e3…`） | ARCH 定签名 → DEV → REV → EDITOR | 无；D1 已随本项重出 | [LANG-37](../../../issues/lang/lang-37-template-literal-outlet.md) |
| Q-30 | **LANG-39**：尾随 `defer` 块内 `$` 别名在 struct 类型上失败（README 样例改写时踩出） | **已完成**（`verified`；实现 `44c6aa5d`、REV `92714e58`、EDITOR `aa2729aa`；D1 dist `9c3db8e3…`） | DEV → REV → EDITOR | 无 | [LANG-39](../../../issues/lang/lang-39-trailing-defer-dollar-struct.md) |
| Q-31 | **LANG-40**：实参位 `String` / 字面量 → `Str` 隐式零拷贝视图转换（REQ-STRVIEW） | **已完成**（`verified`；批次 B-B；最终链 红 `d4fbddf7` → 实现 `6b70a948` → README `acd4679c` → seed `a76a73af` → 处置 `93f54291`；REV `db7fe50d` 判 J1–J7 verified；EDITOR 签收见 [LANG-40 §6](../../../issues/lang/lang-40-string-str-implicit-view.md#6-处置签收editor2026-12-01非作者)） | ARCH（✅ 评估即签名基础）→ DEV → REV → EDITOR（✅） | 独立批；仅零拷贝方向，分配方向待 Q-32（LANG-41）开门后再议（不在本卡） | [LANG-40](../../../issues/lang/lang-40-string-str-implicit-view.md) |
| Q-32 | **LANG-41**：实参位表达式临时 owner 调用后释放（D34-8 档1） | **已完成**（`verified`；批次 B-C；红 `f2502bb1` → 实现 `ef60683d` → trait/inherent `079c8baa` → V5 `10f9ab86` → seed `ed65cc0e`/`632cfd08` → 处置 `d8451173`/`db766692`；REV 判 J1–J6 verified；EDITOR 签收见 [LANG-41 §6](../../../issues/lang/lang-41-arg-temp-owner-release.md#6-处置签收editor2026-12-01非作者)） | ARCH（✅）→ DEV → REV → EDITOR（✅） | **与 Q-33 同批硬约束**（评估 §3 档2 行：否则泄漏变悬垂） | [LANG-41](../../../issues/lang/lang-41-arg-temp-owner-release.md) |
| Q-33 | **LANG-42**：「返回借用视图」函数释放位次修正（D34-8 档2） | **已完成**（`verified`；批次 B-C；红 `46c033f5` → 实现 `12fe2e0b` → 同批 seed `ed65cc0e` → 处置 `62574e34`；REV 判 J1–J6 verified，p106 28/28、goldens 25/25 不变；EDITOR 签收见 [LANG-42 §6](../../../issues/lang/lang-42-view-return-release-order.md#6-处置签收editor2026-12-01非作者)） | ARCH（✅）→ DEV → REV → EDITOR（✅） | 与 Q-32 同批；规模 L；本轮实际无需 golden 重 bless（REV §8.3 观察 3）；SH-106 探针扩展 | [LANG-42](../../../issues/lang/lang-42-view-return-release-order.md) |
| Q-34 | **LANG-43**：Option/Result 值载荷自动释放（D34-8 档3） | **已完成**（**条件 `verified`**：J2–J5 verified、J1 机制 verified；卡面 J1 字面 `{1, s.to_string()}` 不可编译，登记为 U1 并补 spec §4.51 例外，不声称已修；批次 B-D；红 `9f73196d` → 实现 `62386367` → 收口 `23b6fe85` → 容器载荷 `835d59c0`；REV `db7fe50d`；EDITOR 签收见 [LANG-43 §6](../../../issues/lang/lang-43-option-result-payload-autodrop.md#6-处置签收editor2026-12-01非作者)） | ARCH（✅ P36 已评估=M）→ DEV → REV → EDITOR（✅） | 前置 P0 ✅ 关闭（[P36 报告](https://github.com/samxxu/ct-governance/blob/main/docs/design/2026-11-30-p36-generic-drop-arch-eval.md)：泛型 Drop 轴已交付，留 v1.2，无需回报裁决）；同批配套 `unwrap()` retain | [LANG-43](../../../issues/lang/lang-43-option-result-payload-autodrop.md) |
| Q-35 | **LANG-44**：局部 `Vec`/`Map`/`Box` 句柄作用域自动释放（D34-8 档4） | **已完成**（`verified`；批次 B-D；红 `e626896d` → 实现 `b8f6c30d` → 收口 `23b6fe85` → 原始句柄 `edd6214d` → seed `25f1bd74`/`8db32150`；REV 判 J1–J5 verified，LANG-27 零回归；EDITOR 签收见 [LANG-44 §6](../../../issues/lang/lang-44-local-container-autodrop.md#6-处置签收editor2026-12-01非作者)） | ARCH（✅）→ DEV → REV → EDITOR（✅） | 与 Q-34 同批；转手判定先按「保守不释放」漏放兜底 | [LANG-44](../../../issues/lang/lang-44-local-container-autodrop.md) |
| Q-36 | **LANG-45**：聚合初始化内方法调用的通用前端支持与边界诊断（REQ-AGGINIT a+b） | **已完成**（`verified`；红绿批次 `09bb773a` / `6fb84aa6`，REV `15215442`） | ARCH（✅）→ DEV → REV → EDITOR | a+b 均在 v1.2 交付：支持扁平局部聚合的方法调用载荷，不支持形态给 Ct 级诊断；无 b 档 v1.3 遗留；落地后重出 D1 | [LANG-45](../../../issues/lang/lang-45-agginit-call-diagnostic.md) |

> **Q-7 排期口径（2026-11-28）**：本条是架构债、无用户可见收益，**不进 1.2 窗口**
> （窗口已由 I1/I2 占满）；已明确排入 `v1-PH-3`（v1.3.0）；本 ADR 不改 1.2 版本。三步：
> ① 阶段 0（可立即并行、不占 DEV）ARCH 起草 `D-033`，定拼写表字段、不变量、作用域与
> "生成 C 逐字节不变"判据，**EDITOR 签收**后由 REQ 排期（ARCH 不得缺位，不再由 REQ/DEV 代笔）；
> 与 `D-034` 同批以减少往返；② 阶段 1 DEV 在 S8B-REM-1 R8 之后开工，切片为
> S1 盘点+拼写表字段 → S2 `write_abi_header` → S3 `emit_adt_life_defs`（差异清单里
> 原名 `emit_drop_defs`）→ S4 map prologue + 删残留 `sym->`，每片沿用 S8B §4 统一验收
> （`CT_C_BOUNDARY=allow` goldens 25/25、`check-ast`、自举 fixpoint 2 轮、`check-seed`
> 两轮、`check-all` 8 门、`check-warnings` 0）；③ 阶段 2 REV 只读复核 → EDITOR 落状态。
> 与 R5/R7（`Symbols` 表转 `Vec`）共用读取点，必须让它们先行。REQ 盘点输入：
> `backend/emit/**` 现约 361 处 `sym->`，本条只涉 ABI header / ADT 生命周期 / map prologue
> 三条路径，逐条清单由 S1 冻结。本条等待 ARCH **不阻塞** S8B R3–R8 与 I1。
>
> **Q-7 状态更新（2026-11-29）**：实施前置 **S8B-REM-1 R8 已完成**（`bd252782`）；
> **阶段 0 已交付**——[`D-033`](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-033.md) 由 ARCH 起草（`004d74ab`，222 行，`proposed`），
> 现等 **EDITOR 签收**。ARCH 实测推翻了一个旧口径：三条路径里只有 `write_abi_header` 有 13 处直接
> `sym->`；`emit_adt_life_defs` 与 `emit_map_prologues` 是 **0 处直接读取**，经 `ct_adts` 等共享 helper
> 间接取字面量——所以 S3/S4 的工作量在 helper 的入参改造，不在函数体替换。
> 「与 `D-034` 同批」的机会已随 D-034 accepted 消失；本条仍不进 1.2 窗口，实施排 `v1-PH-3`（v1.3.0）。
>
> **Q-8 排期口径（2026-11-28）**：完整排期表见 [I2-C1 §9](https://github.com/samxxu/ct-governance/blob/main/docs/design/i2-interface-subscript-construction.md)。
> 前置链：`D-034`（ARCH 起草）→ **EDITOR 签收** → REQ 排期 → **I2-1 语法位 → I2-2 只读解析检查
> （E-V3-9e）→ I2-3 发射与跨单元**，然后 **I2-4 写入（E-V3-9f）** → I2-5 文档样例
> （REQ 落 spec/glossary/matrix，DEV 给夹具与实测，REV 复核）。每片独立提交、片末
> `gen-seed.sh` + `check-seed`；`v1.2.0` tag 在 I1 与 I2 两阶段都落地后由所有者执行。
> 串行点：I1 的 `T1`/`T2` 与 I2-2 共用 D-028 解析表，**I1 先落、I2-2 再改同一函数**；
> 与 S8B R3–R8 文件集不重叠可并行。`D-034` 未签期间 DEV 继续 S8B、Q-13，不空转；
> **ARCH 不得缺位**（所有者 2026-11-28 裁定）：不再采用 REQ/DEV 代笔 ADR 的临时口径。
>
> **Q-8 ARCH 起草结果（2026-11-28，子 Agent 执行 ARCH 角色）**：`D-034` 已入库，D1–D10 全部定案——
> ① **D1=(i) 保持分裂**：具体类型只认固有 impl，接口值只认 trait 的 `index`（`JsonStore j` 即使
> 实现带 `index` 的 trait，`j["x"]` 仍按 D-028 拒绝）；② 标记仅在 trait 方法 `)` 后、`;` 前；
> ③ 接口值按键静态类型分派；④ 阶段一写形态一律拒；⑤ 阶段二**只有 trait 声明了
> `void set(K,V) index` 才可写**，否则编译期硬错（不存在运行期“只读实现”分支）；⑥ 所有权按签名；
> ⑦ `set` 仅 `void`；⑧ 同键重复硬错；⑨ 标记随 `pub trait` 进公开头；⑩ 不新增槽、不承诺 ABI。
> **技术更正**：字符串字面量静态类型是 `char *`，`s["name"]` 只命中 `get(char *) index`；
> RFC §3.1.1 已加更正注，I2-C1 §10 的夹具样例与负例已改。
> **已签收（`accepted`，2026-11-28）**。**诊断码口径（2026-11-28 定）**：沿用 I1 先例，
> 直接使用 `D-034 §2` 的冻结文案、**不新增 `E-` 码**；唯一例外是 DEV 若必须编码，需在
> **同一提交**补 `docs/diagnostics/codes.md` 对应行并注明“LANG-25 例外”。DEV 可据此开工。
>
> **Q-9 立项口径（所有者 2026-11-28 选 C）**：在 CI 增加一步——用 `selfhost/make-dist.sh`
> 产出 `ct-linux-x64.tar.gz`，**解包后用包内的 `ct`** 跑 `ct -v` 与 `examples/50_ref_out`
> （期望 `2 3 4`）、`examples/52_box_new`（期望 `4 4`）；测的是"上传的那份产物"，
> 不是 CI 重新构建的二进制。
>
> 本地复跑记录（**方案 B，2026-11-28**）：`zig cc -target x86_64-linux-musl -static` 交叉构建
> `ct-linux-x64.tar.gz`（sha256 `94269e42915be9701d655c2d3db1efc0b72fc7db6833e37a9337690266e2d85d`），
> 在 Podman `ct-ci:24.04` 容器内经 binfmt `qemu-x86_64` 运行包内 `ct`：`ct v1.2.0`、
> `50_ref_out → 2 3 4`、`52_box_new → 4 4` 全部通过。两个环境坑：① Podman VM 必须与
> `podman run` 在同一次终端会话内启动（会话结束 VM 即停，这是先前 `53316` 拒绝连接的原因）；
> ② 容器内从仓库根运行或设 `CT_CORE_DIR=<repo>/lib/core`，否则 `Str` 等内置类型找不到。
> CI 仍是最终判据；本地复跑只作提前验证。
>
> **Q-12 签收口径（所有者 2026-11-28 选定方案 a）**：ADR 走 **ARCH 技术审定 → 主编 EDITOR
> 签收 → REQ 排期**；`D-031` 已有 DEV 初稿（`b6fe515d`），按该路径转交。落地依赖两项前置：
> 1. **门禁扩展（已完成 `f0ce1746`，待 EDITOR 审核）**：`test/docs/check-docs.py` 的 T-8
>    原对 ADR 只接受 `REQ/REVIEW/USER`；现删去拒 `EDITOR` 的分支、报错文案改为
>    `EDITOR/REVIEW/USER`、docstring 同步。所有者 2026-11-28 授权 REQ 直接修复；
>    临时 ADR 探针（`签收：EDITOR`）跑 `check-docs` 通过后已删除；
> 2. **规范对齐（已完成 `b4f3a568`，待 EDITOR 审核）**：① [AGENTS.md §0.7](../../../AGENTS.md#07-主编签收项目加严t-8)
>    拆出 ADR 行（ARCH → EDITOR；battle 判决维持原行）；② [ai-coding-workflow §5.2](../../spec/ai-coding-workflow.md#52-矩阵)
>    的「决策记录」列同步拆分并加口径注；③ `docs/spec` 的 sha256 pin 已随副本更新。
>    **遗留**：外部主规范副本（`~/trae-ws/.ai-engineering/methodology/ai-coding-workflow.md`）不在本仓，
>    需 EDITOR 在下次 `sync-agents.sh` 前把同一改动带回主规范，否则刷新块会覆盖本仓口径。
> 门禁与规范已对齐；`D-031` 已由 ARCH 审定、EDITOR 签收（`accepted`）。
> 同一口径适用于 `D-033`（Q-7）与 `D-034`（Q-8，已签收）。
>
> **Q-15 规范改造口径（2026-11-28）**：工程规范正在拆分为 **AI engineering** 与 **engineering**
> 两份外链文件，`AGENTS.md` 将只保留项目自身特殊规定。本次落在本仓 `AGENTS §0.7` 与
> `docs/spec §5.2` 的口径（ADR = ARCH 写、EDITOR 签），在拆分完成后应落到 **engineering**
> 文档的对应节；旧主规范路径（`~/trae-ws/.ai-engineering/methodology/ai-coding-workflow.md`）
> 在拆分落地后作废。`docs/spec` 副本与 sha pin 的同步由 EDITOR 在拆分时一次完成。
>
> **Q-16 签字落点（2026-11-28，角色边界）**：E-V3-9b 的计数与复现命令由 REQ 记在
> [dogfooding §3.8.1](https://github.com/samxxu/ct-governance/blob/main/docs/planning/dogfooding.md)；**评审结论由 REV 写在 `docs/reviews/`**；
> `card §6` 的状态由 EDITOR 据 REV 结论落。REV 不改 planning 文档，避免与「REV 只写评审报告
> 与状态词」冲突。
>
> **Q-12 审定输入**：`D-031` 的 ARCH 技术审定包已备在
> [2026-11-28-d031-arch-review-packet](../../reviews/2026-11-28-d031-arch-review-packet.md)
> （四问 + 证据 + 边界/风险 + 待填结论）；ARCH 出结论后由 EDITOR 落签。
>
> **Q-12 REQ 验收（2026-11-28）**：`LANG-31` 的实现 T1–T5 已在 DEV 侧落地
> （`93b1bc2c`/`0c10bd2d`/`27becd9a`/`1ede1dce`，探针重钉 `9e4e87e4`），REQ 只读验收通过：
> 8 条探针（折叠 / 链式 / get 回退 / 三条负例 / 写形态 / Box 内部）+ `examples/70` 输出 `7 9`
> 且生成 C 无 `get`/临时；goldens 25/25、seed 两轮、`check-warnings` 622/0、`test/ir` 15 checks。
> **遗留（已闭）**：① `D-031` 已由 **EDITOR 落签**（2026-11-28，转 `accepted`；ARCH 技术审定
> 2026-11-28，接受附条件 C1–C4）；② issue 的 `verified` 已由 EDITOR 落（2026-11-28，依据 issue §7
> + D-031 §8）；③ 实现先于 ADR 签收，已在 [issue §7](../../../issues/lang/lang-31-const-key-fold.md#7-验收记录req2026-11-28) 如实登记。
> 附条件 C1–C4 仍由 DEV 后续补测，不阻塞。
>
> **Q-12 ARCH 审定结果（2026-11-28，子 Agent 执行 ARCH 角色）**：**接受、附条件 C1–C4**
> （临时量负例、`&p["x"]` 正例、前向声明探针、歧义仅“匹配且可见”的 private / 参数类型负例），
> R2 判定可接受（25 条用户语料 + 83 条 IR 语料零命中），要求把该 breaking 写入迁移项与 release note。
> 结论见 [D-031 §8](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-031.md)；附条件探针由 DEV 补、登记在
> [LANG-31 issue §7](../../../issues/lang/lang-31-const-key-fold.md#7-验收记录req2026-11-28)，不影响本次验收结论。
>
> **实施记录（2026-11-28，`0911029a`）**：`ci.yml` 新增 "distribution artefact smoke (Q-9)"
> 一步——`make-dist.sh --out /tmp/ct-dist` 出包、`tar -xzf` 解包、先跑包内 `ct -v`，
> 再用**包内 `ct`** 构建并运行 `examples/50_ref_out`（期望 `2 3 4`）与
> `examples/52_box_new`（期望 `4 4`）；期望不符即硬失败，不设跳过分支。本地已按方案 B
> 复跑通过（见上）；CI 首次运行仍是最终确认，若红先回退该步、不改判据。

**DEV 执行顺序（2026-11-28 排定，无外部阻塞）**

1. D-032 线：M1 ✅（`feb6caa5`）→ M2 ✅（`981f2ee9`）→ M3 ✅（`653dec09`，lib/core 8 → 0、
   seed 5 → 3）；**D032-C1 三片已全部落地**；REV 复核已出（评估 §1），D-032 签收包已更新为已签；
2. S8B R3–R8（Q-6）与 `dogfooding §3.8`（Q-13）：**均已完成**（R3 `e23338db` … R8 `bd252782`、
   §3.8 `9eb519c4`），DEV 侧无剩余动作；余 REVIEW 对 E-V3-9b 签字；
3. I1（Q-12）：**已完成**——DEV 实施 T1–T5、REQ 验收、ARCH 技术审定、**EDITOR 签收 `D-031`
   与 issue `verified`（均 2026-11-28）**；DEV 侧无剩余动作（附条件 C1–C4 的补探针另行补测）；
4. I2（Q-8）：**已完成**——I2-1…I2-5 全部落地（契约 `f8d180d0`、errata `1a9ecf5c`），
   REQ 验收 2026-11-28 通过；余 **REV 报告入库与 EDITOR 状态**，DEV 侧无剩余动作；
5. Q-7（拼写表）：**不进 1.2**，`D-033` 由 ARCH 起草、EDITOR 签收（与 `D-034` 同批更省往返）；
   实施排在 S8B R8 之后、`v1-PH-3`（v1.3.0），见本节 Q-7 注；
6. REQ 的 spec / c-shim-contract 同步（M3 后）与 REV 的复核都**不进 DEV 前置**。

## 13 `v1.2.0` 发版就绪清单（REQ，2026-11-28）

> 用途：tag 前的单一勾选表；只记录状态与证据，**不改判据**（判据仍以卡 §3/§8 为准）。
> 状态词：`✅` 已就绪 / `🟡` 待办（不阻塞 tag） / `⛔` 阻塞 tag。

| # | 项 | 状态 | 负责 | 证据 / 命令 |
| --- | --- | --- | --- | --- |
| A1 | I1 `LANG-31` 实现 T1–T5 | ✅ | DEV | `93b1bc2c`/`0c10bd2d`/`27becd9a`/`1ede1dce`；REQ 验收见 [issue §7](../../../issues/lang/lang-31-const-key-fold.md#7-验收记录req2026-11-28) |
| A2 | `D-031` ARCH 技术审定 + EDITOR 签收 | ✅ | EDITOR | `D-031` 已 `accepted`：ARCH 技术审定 2026-11-28（附条件 C1–C4，[§8](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-031.md)）；EDITOR 2026-11-28 签收（非作者席位） |
| A3 | `LANG-31` issue 转 `verified` | ✅ | EDITOR | issue 状态 `verified`（2026-11-28，依据 [§7](../../../issues/lang/lang-31-const-key-fold.md#7-验收记录req2026-11-28) + D-031 §8）；附条件 C1–C4 由 DEV 后续补测，不阻塞 |
| A4 | `D-034` 起草 + 签收 | ✅ | EDITOR | [D-034](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-034.md) 已 `accepted`：ARCH 起草 2026-11-28（D1=(i) 分裂、D1–D10 定案）；EDITOR 2026-11-28 签收 |
| A5 | I2 阶段一（只读，`E-V3-9e`） | ✅ | DEV | I2-1 `335967e0`/`38827fd1`、I2-2 `3c97e841`/`53a36b38`、I2-3 `0edda589`/`83f94ab7`；REQ 验收：`i2/syntax 7/7`、`i2/index 9/9`、goldens 25/25、warning 635/0、`test/ir` 15、example 71 一致 |
| A6 | I2 阶段二（写入，`E-V3-9f`） | ✅ | DEV | I2-4 `80ebe52f`/`e0ca032f`；`i2/write 7/7`（`void set(K,V) index`、只读 trait 写入=编译期硬错）；REV 附条件 F1/F2 已由 D-034 §8 errata 处置 |
| A7 | I2 文档（spec 新节 / 矩阵 / stable-subset） | ✅ | REQ/DEV | spec §4.80 `c78b5e86`；glossary、矩阵第 27 行、stable-subset 冻结行、tutorial §6.1 |
| B1 | T-8 门禁允许 EDITOR 签 ADR | ✅（待 EDITOR 审核） | REQ（所有者授权） | `f0ce1746`；临时 ADR 探针验证通过后删除 |
| B2 | `AGENTS.md` §0.7 + 规范矩阵 + `docs/spec` sha pin | ✅（待 EDITOR 审核） | REQ（所有者授权） | `b4f3a568`；`g0` 绿（`sync-agents.sh` 不在本机，块体等价比对被跳过） |
| B3 | D-032 REV 只读复核 + EDITOR 落状态 | ✅ | REV / EDITOR | M1–M3 已落地、REQ 验收全绿（shim 74 → 3）；REV 评估 §1 + 签收包已更新（`1f78480c`） |
| B4 | S8B R3–R8（Q-6）与 `dogfooding §3.8`（Q-13） | ✅ | DEV / REV | R3 `e23338db` … R8 `bd252782`、§3.8 `9eb519c4`；现测 `realloc` 87、`snprintf` 292（Pkg 43 / Symbols 24）；**REV 结论已出并已由 EDITOR 落卡（`cde1c425`；card §6 E-V3-9b = 通过（条件））** |
| B5 | 门禁全绿：8 门 / seed 两轮 / goldens 25/25 / warnings 0 / `test/ir` 15 / `check-docs` | ✅（I2 后已复跑） | DEV / REQ | 2026-11-28：goldens 25/25、seed 两轮、warnings 635/0、`test/ir` 84 语料/15 checks、`check-docs` OK；`check-ast` 1780/0（REV） |
| B6 | CI 首绿（含 Q-9 dist 冒烟） | 🟡 | DEV | `0911029a` 已入库；以首次 CI 结果为准 |
| C1 | `CTC_VERSION 1.2.0` | ✅ | — | `selfhost/ct-ast/main.ct` |
| C2 | `roadmap` 的 `v1-PH-2` 行转 ✅ | ✅ | REQ | roadmap v1-PH-2 行已转 ✅（2026-11-28） |
| C3 | I1 文档：spec §4.79 / 矩阵第 26 行 / stable-subset 冻结行 | ✅ | REQ | `367ba1a8` |
| C4 | I2 文档：spec 新节 / 矩阵行 / stable-subset 行 | ✅ | REQ/DEV | spec §4.80、glossary、矩阵第 27 行、stable-subset（`c78b5e86` 等） |
| C5 | 流水账 `v1.2.0` 行与收口记录补 I1/I2 | ✅ | EDITOR / REQ | [phase-log](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md) v1.2.0 行已追加；本文 §14 追加收口记录（2026-11-28） |
| C6 | `examples/README` 补 `70_const_key_fold` 索引行 | 🟡 | REV | `examples/` 不在 REQ 写权限内 |
| C7 | 文档入口大改：**DOC-101 + DOC-102**（同一批交付） | ✅ | DEV / EDITOR | 两者均 `verified`（DOC-101 `19e1fdbc`、DOC-102 `a4640f46`，EDITOR 签收，非作者）；同批交付的耦合项（章节号、`0.12` 片段引用、8 个片段删除）已随之落地；见 [DOC-101](../../../issues/docs/doc-101-readme-first-impression.md)、[DOC-102](../../../issues/docs/doc-102-tutorial-entry-structure.md) |
| C8 | spec 纠偏与覆盖总账：**DOC-103** | ✅ | DEV / REQ / REV | 状态 `verified`（`f67acc02`，REV 复核 [2026-11-28-doc-103-105-rev.md](../../reviews/2026-11-28-doc-103-105-rev.md)）；见 [DOC-103](../../../issues/docs/doc-103-spec-generation-and-coverage.md) |
| C9 | 导航/索引/结构：**DOC-104 + DOC-105** | ✅ | DEV / EDITOR | 两者均 `verified`（`f67acc02`）；见 [DOC-104](../../../issues/docs/doc-104-user-docs-refresh.md)、[DOC-105](../../../issues/docs/doc-105-docs-structure-scan.md) |
| C10 | 英文镜像入口/入门层：**DOC-106**（EN-0 门禁 + EN-1/EN-2 共 3,710 行） | ✅ | DEV / EDITOR / ARCH | `verified`（`fc9de2ea`）；EN-0 基础设施 `47bc07ae`（AGENTS §0.4、`docs/README` 两条约定、`check-docs` 成对/结构/链接断言），EN-2 `6ce5756d`；术语列无条件签收 `247231df`；现有 7 个英文镜像、`check-docs` 报 `395 EN link(s)`；见 [DOC-106](../../../issues/docs/doc-106-english-docs-parity.md) |
| C11 | 英文参考/实践/生态/工具：**DOC-107**（EN-3…EN-6 共 7,854 行 / 18 份） | ✅ | DEV / EDITOR / REV | `verified`；S1–S5 全部交付（`83aa9305`、`4061e587`、`cfba3bdc`、`65d59cfd` 及 spec 英译），24 个英文镜像、`check-docs` 报 632 EN link(s) |
| C12 | 清除 `## 中文` 空包装节 6 份 + 导航索引补两行：**DOC-108** | ✅ | DEV / EDITOR | `verified`（`c857db26` 等）；`grep '^## 中文$'` 已清零 |
| C13 | dist 打包带内置层：**SH-125 F1** | ✅ | DEV | `verified`；`make-dist.sh` 已含 `lib/core`，产物冒烟在 podman linux/amd64 通过 |
| C14 | `CharStr` 迁入 `lib/core`（内置层宿主映射）：**LANG-33** | ✅ | ARCH / DEV / REV / STD | ADR `D-036` **无条件签收**（`2cc89385`）；S1–S3 已落地；REV 复核通过（[报告](../../reviews/2026-11-29-lang33-rev.md)，`lang33_charstr` 19/19、`lang30_print` OK、goldens 25/25、seed 两轮、warnings 630/0、docs OK）；issue 已转 `verified`；std 0.21.0 删除为跨仓同批发布项 |
| C15 | 模板字面量（T）+ 方法可变参数（V）：**LANG-32** | ✅ | DEV / REV / EDITOR | ADR `D-035` **无条件签收**（`3dea6723`）；S1–S4 全部落地（S1 `51b5f96e`/`026589ca`、S2 `80fd48b3`/`9ed33ebe`、S3 `fd61ae0d`/`b3bfd71e`、S4 `87513d33`）；REV 两轮（`4f6da485`、`a0a56661`）判 F1–F10 关闭、S1–S4 `verified`；[LANG-32](../../../issues/lang/lang-32-variadic-methods-and-print-template.md) 已 `verified`；残余 F13 另立 [LANG-34](../../../issues/lang/lang-34-print-raw-initializer-paren-receiver.md)（P3，不阻断） |
| C16 | 三种字符串类型 `print()` / `println()` 统一为**变参 + 系统 IO 透传**：**LANG-35** | ✅ | DEV / REV | 所有者 2026-11-29 裁定三类型变参、行为完全一致、`vfprintf(stdout, …)` 一份实现；S1–S4 / F1 / F9 `verified`（rev3 `75b489e2`）；所有者 2026-11-30 追加 S1a 长串阈值 32 KB（`CT_STR_EMIT_STACK_CAP=32768`、`n>=cap` 走 `fwrite` 原样写出，spec §4.78 / tutorial §22.1 已写明），REV 复审 **S1a verified**（[报告](../../reviews/2026-11-30-lang35-s1a-rev.md)，`1a68a6cb`：p85/p88 语料重钉、`lang30` 断言放行 `fwrite`；`check-ast` 1800/0/7、`check-all: OK (8 hard gates green)`）；`lang35_print` **20 checks**（J8 四条，32767/32768 边界实跑）；见 [LANG-35](../../../issues/lang/lang-35-unified-variadic-print.md) §7.12 |
| C17 | 文档样例中的旧 std API（`checkEqInt` / `readFile` / `codepointCount` / `toLower` / `toInt` / `nowMs`）：**DOC-109** | ✅ | DEV / REV / EDITOR | `747d2d9f` 改名 + `e3ffbe71` 修 REV 未过项（Test / native OO 块可编译、`lowercase` 写 `out`、design 宿主表述、wave1 `now_ms`）；REV 二审 **verified**（[报告](../../reviews/2026-11-30-doc-109-111-rev.md)），EDITOR 落状态 `ad48afa1` |
| C18 | README / spec 的 LANG-33 事实同步（首屏、§3、§8、改名表）：**DOC-110** | ✅ | DEV / REV / EDITOR | `verified`（REV 复核 [2026-11-30-doc-110-rev.md](../../reviews/2026-11-30-doc-110-rev.md)、EDITOR `c87df250`）；实现 `1b875b6a`（首屏 `"Hello, Ct!".println()`、§3 补 `core::CharStr`、§8 补 std 0.20 / core / std 0.21 链、spec 中英改名表）+ T2b `6c8fac1a`（`{ptr,len}` 与打印截断两族语义）；`check-docs` OK、J1–J5 全过 |
| C19 | 英文镜像 `print`/`println` 语义同步：**DOC-111** | ✅ | DEV / REV | `89aa6c34` 已改 `language-spec.en.md` / `tutorial.en.md`，REV **verified**（同 C17 报告）；台账随后按英文全量重译计划规范为 `superseded`（[DOC-116](../../../issues/docs/doc-116-english-full-retranslation.md) 承接），内容已落地 |
| C20 | 含 owning 字段的聚合体作 `Vec` / `Map` 元素（守卫误报 + 声明初始化漏报）：**LANG-36** | ✅ | ARCH / DEV / REV / EDITOR | 所有者 2026-11-30 裁定 **进 1.2、tag 前完成**，已按期交付并 `verified`：REV5 报告 [2026-11-30-lang36-rev5.md](../../reviews/2026-11-30-lang36-rev5.md)（`d792428f`）判 **F3 / F4 verified、S1–S3 verified、J1–J8 通过**；F3 `5d103425`→`ed4ffd65`、F4 `0009f62b`→`0563ae6b`；门禁 `check-all: OK`、`check-ast 1803/0/6`、3 轮 fixpoint、seed 两轮、goldens 25/25；EDITOR 签收见 [LANG-36 §8](../../../issues/lang/lang-36-owning-aggregate-container-elements.md#8-处置签收与观察登记editor2026-11-30非作者)；O2 前缀冲突另立边界 |
| C21 | 模板字面量缺值出口（`.format()` 唯一入口 + `print` 回归透传）：**LANG-37** | ✅ | ARCH / DEV / REV / EDITOR | 所有者 2026-11-30 两次裁定：① “明显是 Template 的实现的 bug，不能拖到 1.3”；② “**template 归口为 format 方法解析，其他的都不要去改动它，就按照 string 的字面量来。print 一类的方法，保持透传到底层的 C 函数**”。交付 = `.format()`→`String`、`print`/`println` 移除模板解析、`Str`/`String` 增加 `print_to`/`println_to` 纯写出（命名按 spec §5.1 动词+介词+目标）；连带迁移 `lang32_t.sh` 29 行（D2.7 零分配断言随“只留 format”第三次裁定废止）与 spec §4.82 / `D-035.md` 触发位置。**交付与签收（2026-11-30）**：实现 `b3e0eb05`、seed/pin `118af582`；两轮 REV（[rev2](../../reviews/2026-11-30-lang37-38-rev2.md)）判 J1–J7 verified，D1 重出后 J8 关闭；EDITOR 签收见 [LANG-37 §9](../../../issues/lang/lang-37-template-literal-outlet.md#9-处置签收editor2026-11-30非作者)。见 [LANG-37](../../../issues/lang/lang-37-template-literal-outlet.md) / [REQ-FMT-1](../../../docs/planning/requirements-pool.md) |
| C22 | 内置层字符串辅助函数命名退场（`str_concat` / `str_dup` / `str_dup_len`）：**LANG-38** | ✅ | ARCH / DEV / REV / EDITOR | 所有者 2026-11-30：“**str_concat 这个名字不好吧，前面为什么还要 STR 呢？**”+“**这几个问题全部在 V1.2 中实现。不要推到 1.3。**”`str_concat`→`Str.concat`、`str_dup` 删除（= `to_string()`）、`str_dup_len` 删除（= `ct_str_alloc`）；116 处 / 73 个 `.ct` 文件（lang36 占 46 处，已排除 `String.h.ct` 自身；J1 用词边界口径避免误判 `ct_str_concat`）；两个发射点 `Lower.h.ct:2803` / `EmitInit.h.ct:286` 成对改；**必须与 C21 同批（一次 pin 重钉、一次 dist 重出）**。**交付与签收（2026-11-30）**：实现 `b3e0eb05`；`lang38_concat` 夹具补回 `f3a539a1`（与源分支红提交 `0f45ee5a` 夹具逐字节相同）；两轮 REV 第二轮判 J1–J6 verified；EDITOR 签收见 [LANG-38 §8](../../../issues/lang/lang-38-builtin-string-helper-naming.md#8-处置签收editor2026-11-30非作者)。见 [LANG-38](../../../issues/lang/lang-38-builtin-string-helper-naming.md) / [REQ-STRNAME-1](../../../docs/planning/requirements-pool.md) |
| C23 | 尾随 `defer` 块内 `$` 别名在 struct 类型上失败（tir verifier + unknown receiver type）：**LANG-39** | ✅ | DEV / REV / EDITOR | 所有者 2026-11-30：“**1.2 之前要把它给解决。**”根因：PH-40 R5 首版即「parse 后改写文本」设计（`b0b02fbc`，2026-11-13），`$` 先建为 `N_VAR text="$"`、块解析结束后才改写为声明名；但解析 `$.method()` 时 `var_type("$")` 查无返回 -1，N_MCALL trait 名留空且改写不重解析，发射端报 unknown receiver（verifier V3 `E-IR-103`）。修复面：① parse 前注册 `$` 为带声明类型临时别名（`StmtDefer.h.ct:196-251`）；② 改写后对空 trait N_MCALL 重跑解析（`Expr.h.ct:3590-3599`，更局部）。夹具盲区：既有 `$` 用例全为 int 值用法。见 [LANG-39](../../../issues/lang/lang-39-trailing-defer-dollar-struct.md) |
| C24 | 实参位 `String` / 字面量 → `Str` 隐式零拷贝视图转换（REQ-STRVIEW）：**LANG-40** | ✅ | ARCH / DEV / REV / EDITOR | 所有者 2026-11-30 裁定：「**不要推到 v1.3，v1.2，全部搞定这些。请做排期**」。仅零拷贝方向（评估 §4 第一行）；分配方向待 LANG-41 开门后再议（不在本卡）；负例硬错保留（`Str→String`、`String→char*`、U16、变参/`out`）；Z6 单向放宽（test/ast 0 断言冲突）。批次 B-B。**交付与签收（2026-12-01）**：`verified`，最终链 红 `d4fbddf7` → 实现 `6b70a948` → README `acd4679c` → seed `a76a73af` → 处置 `93f54291`；REV [2026-12-01-lang40-44-rev.md](../../reviews/2026-12-01-lang40-44-rev.md)（`db7fe50d`）判 J1–J7 verified；EDITOR 签收见 [LANG-40 §6](../../../issues/lang/lang-40-string-str-implicit-view.md#6-处置签收editor2026-12-01非作者)。见 [LANG-40](../../../issues/lang/lang-40-string-str-implicit-view.md) |
| C25 | 实参位表达式临时 owner 调用后释放（D34-8 档1）：**LANG-41** | ✅ | ARCH / DEV / REV / EDITOR | 路线=评估 §2（复用 outconv 语句表达式 + `try_release_payload` 先例 + hoist，100–180 行，规模 M）；判据=评估 §3 档1 草样（循环 `take(s.concat(…))` ×N 后 live 回基线 + ASan 绿）；**与 C26 同批硬约束**（否则泄漏变悬垂）。批次 B-C。**交付与签收（2026-12-01）**：`verified`，最终链 红 `f2502bb1` → 实现 `ef60683d` → trait/inherent `079c8baa` → V5 `10f9ab86` → seed `ed65cc0e`/`632cfd08`；REV 判 J1–J6 verified；EDITOR 签收见 [LANG-41 §6](../../../issues/lang/lang-41-arg-temp-owner-release.md#6-处置签收editor2026-12-01非作者)。见 [LANG-41](../../../issues/lang/lang-41-arg-temp-owner-release.md) |
| C26 | 「返回借用视图」函数释放位次修正（D34-8 档2）：**LANG-42** | ✅ | ARCH / DEV / REV / EDITOR | 现状 release 在 `return` 后不可达（=泄漏）；位次改为 `__ct_retN` 之后、临时量物化之前；规模 L；SH-106 探针扩展。与 C25 同批。批次 B-C。**交付与签收（2026-12-01）**：`verified`，最终链 红 `46c033f5` → 实现 `12fe2e0b` → 同批 seed `ed65cc0e`；REV 判 J1–J6 verified，`p106_str_escape 28/28`、goldens 25/25 不变（本轮实际无需重 bless）；EDITOR 签收见 [LANG-42 §6](../../../issues/lang/lang-42-view-return-release-order.md#6-处置签收editor2026-12-01非作者)。见 [LANG-42](../../../issues/lang/lang-42-view-return-release-order.md) |
| C27 | Option/Result 值载荷自动释放（D34-8 档3）：**LANG-43** | ✅ | ARCH / DEV / REV / EDITOR | `lib/core/Option.h.ct:13`、`Result.h.ct:13` 的 no-op 注释 removal；**前置 P0 ✅ 已关闭**（[P36 评估](https://github.com/samxxu/ct-governance/blob/main/docs/design/2026-11-30-p36-generic-drop-arch-eval.md) 2026-11-30：泛型 Drop 轴早已交付、胶水体已在、缺值-local 出口登记，规模 M，留 v1.2）；同批配套：`unwrap()` 浅拷贝别名改 retain。批次 B-D。**交付与签收（2026-12-01，条件 `verified`）**：J2–J5 verified、J1 机制 verified；卡面 J1 字面 `{1, s.to_string()}` 不可编译，登记为 U1 并补 spec §4.51 例外，**不声称已修**；最终链 红 `9f73196d` → 实现 `62386367` → 收口 `23b6fe85` → 容器载荷 `835d59c0`；REV [2026-12-01-lang40-44-rev.md](../../reviews/2026-12-01-lang40-44-rev.md) 判 J2–J5 verified；EDITOR 签收见 [LANG-43 §6](../../../issues/lang/lang-43-option-result-payload-autodrop.md#6-处置签收editor2026-12-01非作者)。见 [LANG-43](../../../issues/lang/lang-43-option-result-payload-autodrop.md) |
| C28 | 局部 `Vec`/`Map`/`Box` 句柄作用域自动释放（D34-8 档4）：**LANG-44** | ✅ | ARCH / DEV / REV / EDITOR | 判据=评估 §3 档4 草样（块尾 live=0 + 转手不重复 release）；转手判定先按「保守不释放」漏放兜底（spec:682-683）。批次 B-D。**交付与签收（2026-12-01）**：`verified`，最终链 红 `e626896d` → 实现 `b8f6c30d` → 收口 `23b6fe85` → 原始句柄 `edd6214d` → seed `25f1bd74`/`8db32150`；REV 判 J1–J5 verified、LANG-27 零回归；EDITOR 签收见 [LANG-44 §6](../../../issues/lang/lang-44-local-container-autodrop.md#6-处置签收editor2026-12-01非作者)。见 [LANG-44](../../../issues/lang/lang-44-local-container-autodrop.md) |
| C29 | 聚合初始化内方法调用的通用前端支持与边界诊断（REQ-AGGINIT a+b）：**LANG-45** | ✅ | ARCH / DEV / REV / EDITOR | 所有者 2026-12-01 最新裁定：「**A 和 B 都应该在 1.2 中完成，这应该是属于 bug，不要拖到后面。**」a+b 同卡、同为 v1.2.0 tag 前置：通用结构化通道支持 Option/Result/用户 struct 的扁平局部聚合方法调用载荷，保证 fresh move / place retain、自动释放与 AST/LIR 一致；不支持形态在 clang 前给稳定 Ct 级诊断。批次 B-E，无 b 档 v1.3 遗留。见 [LANG-45](../../../issues/lang/lang-45-agginit-call-diagnostic.md) |
| D1 | 从**最终源码**重出 dist 并更新 sha | ✅ | DEV | v1.2.4 最终树重出：`f261f1ad…`（1,010,620 B；release 资产 `ct-linux-x64.tar.gz`），podman linux/amd64 冒烟通过 |
| D2 | 分支推送（收口提交须在远端） | ✅ | 所有者 / DEV | `origin/main` 与本地一致（`9db14ea6`） |
| D3 | annotated tag `v1.2.0` + 五项校验 | ⛔ | 所有者 | 卡 §7.5 |
| D4 | GitHub Release 与资产（可选） | 🟡 | 所有者 | 卡 §7.5；资产 sha 与 D1 一致 |

**当前缺口结论（2026-12-03 更新）**：C14/C15/C16 已闭（LANG-33 / LANG-32 / LANG-35 均 `verified`，
C16 含 S1a 长串阈值 32 KB 与 J8，REV 复审 `check-all: OK (8 hard gates green)`）；
C18（DOC-110）、C19（DOC-111，内容已落地并复核，台账转 `superseded` 由 DOC-116 承接）已闭；
C17（DOC-109）已 `verified`（`e3ffbe71` 修复，EDITOR `ad48afa1`）；
C20 已闭（LANG-36 `verified`，REV5 `d792428f` + EDITOR 签收）；
**C21（LANG-37）与 C22（LANG-38）均已交付并 `verified`（2026-11-30）**：实现 `b3e0eb05`、
`lang38_concat` 夹具补回 `f3a539a1`；两轮 REV（[rev2](../../reviews/2026-11-30-lang37-38-rev2.md)）
判 **LANG-38 verified、LANG-37 J1–J7 verified**；
C23（LANG-39）经所有者裁定进 1.2 tag 前并已 `verified`；C24–C28（LANG-40…44）已于 2026-12-01
全部交付并 `verified`（LANG-43 为条件 verified：J2–J5 + J1 机制，J1 字面形态登记 U1 并补
spec §4.51 例外）；D1 曾从含 LANG-40…44 的树重出 `94269e42…`（2,262,035 B）并在 podman
linux/amd64 冒烟通过。C29（LANG-45）已于 2026-12-01 交付并 `verified`；v1.2.4 最终树已重出 dist
`f261f1ad…`（1,010,620 B），D1/D2 完成。**v1-PH-2 的仓库内任务全部完成；D3（`v1.2.0`
annotated tag）保留为所有者手工动作，后续 v1.2.x hotfix 已由 v1.2.1–v1.2.5 承接。**
所有者 2026-11-29 更新：英文由「方案 B 只做入门层」扩为**全量**——25 份消费者文档 12,591 行
的英文镜像全部在 v1.2.0 tag 前完成；其中 DOC-106（3,710 行）已闭，余 DOC-107（7,854 行）。
I1/I2 的实现、文档、验收与流水账收口均已完成；C2/C5 已闭；E-V3-9b 已由 EDITOR 落卡（通过（条件））。
Q-7（`D-033`）按裁定在 1.2 之后，排 `v1-PH-3`（v1.3.0），不进本清单。
>
> **所有者 2026-11-30 裁定（排期更新）**：「**不要推到 v1.3，v1.2，全部搞定这些。请做排期**」——
> D34-8 剩余面（档1–4）与 STRVIEW 零拷贝方向**全部进 v1.2 tag 前**，落卡 C24–C28 / Q-31–Q-35
> （[LANG-40](../../../issues/lang/lang-40-string-str-implicit-view.md)–[LANG-44](../../../issues/lang/lang-44-local-container-autodrop.md)）；
> 档5（全局）维持不做（设计口径即显式）。**批次结构**：B-A = LANG-39（最小，先行）；
> B-B = LANG-40；B-C = LANG-41 + LANG-42（**同批硬约束**：档1 与档2 必须同批落地——
> 档1 单独落地会让「返回借用视图」函数的现状泄漏变悬垂）；B-D = LANG-43 + LANG-44
> （LANG-43 前置 P36 专项 **✅ 已评估**（2026-11-30，[P36 报告](https://github.com/samxxu/ct-governance/blob/main/docs/design/2026-11-30-p36-generic-drop-arch-eval.md)：
> 规模 M、泛型 Drop 轴已交付、留 v1.2，`unwrap()` retain 为同批配套））；
> 收口 = 全门禁 + p85/p88/bootstrap 重钉 + D1 dist 重出 → D2 推送核对 → D3 所有者手工 tag。
> **重钉口径（统一）**：每批批内重 bless goldens + 重钉 seed 两轮并过 `check-all`；
> **p85/p88/bootstrap 重钉与 D1 dist 重出只在 v1.2 最终树做一次**（含 LANG-39/40/41/42/43/44/45 的树为准）。

## 14 追加收口记录（2026-11-28，I1 / I2）

> 用途：补 S10 收口时未含的两项语言面交付；判据以卡 §3/§8 与 D-031/D-034 为准。
> 本节只记事实与证据，不改判据。

| 项 | 交付 | 验收 / 证据 |
| --- | --- | --- |
| I1 常量键折叠 | T1 `93b1bc2c`、T2 `0c10bd2d`、T4 `27becd9a`、T5 `1ede1dce`；spec §4.79 | `D-031` accepted（ARCH 审定 + EDITOR 签收）；`LANG-31` verified；附条件 C1–C4 探针 `edfbf90e`/`4df6568a`；REQ 验收见 issue §7 |
| I2 阶段一（只读） | I2-1 `335967e0`/`38827fd1`、I2-2 `3c97e841`/`53a36b38`、I2-3 `0edda589`/`83f94ab7`；契约 `f8d180d0` | `E-V3-9e` 经 REV `verified`（[报告](../../reviews/2026-11-28-i2-rev.md)）；`i2/syntax 7/7`、`i2/index 9/9` |
| I2 阶段二（写入） | I2-4 `80ebe52f`/`e0ca032f`；`D-034` §8 errata `1a9ecf5c` + F1 修复 `a93e6701`/`2de60117`/`cbdf359c` | `E-V3-9f` 经 REV `verified`；`i2/write 7/7` |
| I2 文档 | I2-5 `c78b5e86`：spec §4.80、glossary、矩阵第 27 行、stable-subset、tutorial、`examples/71` | REQ 文档核对；`check-docs` OK |
| 门禁复跑（I2 后） | — | `check-goldens-ast` 25/25、`check-seed` 两轮、`check-warnings` 635/0、`test/ir` 84 语料/15 checks、`check-docs` OK；`check-ast` 1780/0（REV） |

**未闭（截至本节）**：`E-V3-9b` 已完成（条件通过，卡状态与 roadmap 已转 ✅）；dist 重出（D1）、
推送（D2）、所有者手工 tag（D3）；CI 首绿（B6）。Q-7 / `D-033` 按裁定在 1.2 之后，排 `v1-PH-3`（v1.3.0）。
（2026-12-01 更新：LANG-40…44 交付后 D1 曾重出 `94269e42…`、D2 曾推送；LANG-45 a+b 立案后
C29/D1/D2 已重开，当前状态见 §13「当前缺口结论」。）

## 15 `v1.2.5` 架构批记录（Q-7 归口，2026-12-03）

> 本节记录 `v1-PH-2` 之后、`v1.3` 取消后由 hotfix `v1.2.5` 承接的架构批；不改本卡
> 的 `v1.2.0` 收口判据，也不把 hotfix 记为 phase。

| 项 | 值 |
| --- | --- |
| 批次 | `v1.2.5` 架构批（Q-7 → SH-127 → SH-128 → SH-126 B1–B4） |
| 版本 | `CTC_VERSION` / README / docs / installer 均为 **1.2.5**；2026-12-03 仓库内收口，tag 由所有者执行 |
| Q-7 | S1–S4 已交付（`356071f6` / `c3b6f5ef` / `f540c803` / `663230cf`）；三条拼写路径零 `Symbols`、生成 C 逐字节不变；REV 通过（[报告](../../reviews/2026-12-03-q7-rev.md)），状态记 **完成** |
| SH-127 | `parse_postfix` 1653 → 136 行、`lw_one_stmt` 1016 → 67 行；LIR/emitter 镜像谓词 8 件对拍；REV 通过（[报告](../../reviews/2026-12-03-sh127-rev.md)） |
| SH-128 | W-MEM-007 容量窗口诊断、4096 `own` 可操作错误、分层棘轮 40→38 行 / 28→26 单元；REV 通过（[报告](../../reviews/2026-12-03-sh128-rev.md)） |
| SH-126 | D0/B0/B1/B2/B3/B4/B4e 全批交付；S10（match/有状态 planner/`Vec` 行表）与 S11（`dogfood_metrics` 18 域）落地；REV 通过（[B4e 报告](../../reviews/2026-12-03-sh126-b4e-rev.md)） |
| 未覆盖 | `own_decide` 仅 RETURN（DECL/ASSIGN/JUMP 仍走 `sb_*`）；`FldSnap` 保持 128 行快照；`parse_primary` / `build_main` 延后；容量表未动态化；`backend→frontend` 178 行未减 |
| 门禁 | `check-docs`、`g0/g1/g6/g8/g9` 见本批收口记录；`check-all` 由父会话跑；本记录不声称已跑全量 |

Q-7 原排 `v1-PH-3`（v1.3.0）；v1.3 取消后本批为 hotfix，不占 MINOR / phase。`v1-PH-3`
卡保留“已取消”历史，Q-7 完成状态见该卡头部与 [roadmap](../../roadmap.md)。

## 16 `v1.2.6` 代码生成批记录（2026-12-04）

> 本节记录 `v1.2.5` 之后的代码生成批；不改本卡的 `v1.2.0` 收口判据，也不把 hotfix
> 记为 phase。本记录只记事实、证据与边界，不声称已跑全量 `check-all`。

| 项 | 值 |
| --- | --- |
| 批次 | `v1.2.6` 代码生成批（LANG-50 → SH-130 → SH-131 → SH-132 → LANG-47） |
| 版本 | `CTC_VERSION` / README / docs / installer / p39 ABI banner 均为 **1.2.6**；2026-12-04 仓库内收口，tag 由所有者执行 |
| LANG-50 | 导出 `.h.ct` 按值使用布局不可见的泛型实例时在 Ct 阶段硬错（写头前、cc 之前）；5 个失败形态 × 3 断言绿、既有形态不回归；REV 通过（[报告](../../reviews/2026-12-03-lang50-rev.md)） |
| SH-130 | 默认 `--emit-c` 拆独立运行时、`=single` 单文件后置；方法/函数回溯标记取声明行；两形态确定性；REV 复核 O1 通过（[报告](../../reviews/2026-12-04-v126-fix-rev.md) §2） |
| SH-131 | GNU 语句表达式与 sret 脚手架清除、`static` + `ct_` 符号卫生；`sh131-portability: 26 passed, 0 failed`；REV 复核 O2 三路径通过，**A3 条件分支仍为 GNU 表达式边界**（[报告](../../reviews/2026-12-04-v126-fix-rev.md) §3.4） |
| SH-132 | defer 死代码、重复 release / include / 原型、聚合与空白、内部名与去自转换、P3 收敛；`sh132-cleanup: 14 passed, 0 failed`；**`const self` 未落地**、容量表未动态化 |
| LANG-47 | `Str.ptr` 改 `const char *`（布局/调用约定不变，**源码级不兼容、需全量重编**）；goldens / seed / codegen baseline 重生成；见 [CHANGELOG](../../../CHANGELOG.md) 与 issue 审计表 |
| 未覆盖 | SH-129（arena 首次容量）仍 `open`，未随本批；A3 条件内 `.format()`；`const self`；直接成环分析 256 行 / 64 出边窗口；`MAX_*` 容量表 |
| 门禁 | `check-docs`、`g0/g1/g6/g8/g9`、p39/p80/p81/p82、`check-seed` 两轮见本批收口记录；`check-all` 由父会话跑；本记录不声称已跑全量 |

批次内部顺序：LANG-50 先行（fail-closed 诊断），SH-130 / SH-131 / SH-132 依次改生成 C，
LANG-47 最后改 `Str` 契约并重生成派生 baseline。`v1.3.0`（LANG-51）仍按 D-037 等本批
诊断落地后开工。
