# v1.0 / v1.1 发布路线

| 项 | 值 |
| --- | --- |
| 性质 | 产品发布路线；**v1.0 已发布，v1.1 规划中**，不占 phase、不 bump |
| 日期 | 2026-11-18（2026-11-24 更新：v1.0.0 已发布） |
| 基线 | `v1.0.0`（`v1-PH-0` 已收口；上一基线 `5605eb6c` / `v0.88.0`） |
| 依据 | [typecheck-semantic-plan](typecheck-semantic-plan.md)、[battle typecheck-1](../../battle/typecheck-1/verdict.md) |
| 结论 | **v1.0 已发布**（AST 主线 + seed cutover + B 检查器 opt-in）；**v1.1 先做 ct-ast 语法现代化（M1 切分），再把 A（strict 编译路径）默认升 `error`** |

> **v1.0 发布记录（2026-11-24）**：tag `v1.0.0`（annotated）；发布资产
> `ct-linux-x64.tar.gz` + `.sha256` 已上传 GitHub release；收口证据见
> [v1-PH-0 §6](../phases/v1-PH-0/card.md)；新 MAJOR 签字见 D-027。

## 0.1 v1.3.0（2026-12-04 发布；原 Q-7 已于 2026-12-02 移入 v1.2.5）

原 v1.3（只做 Q-7）于 2026-12-02 取消，Q-7 并入 hotfix **v1.2.5**，内容与判据不变：
架构债，不改用户语法/ABI/诊断，生成 C 逐字节不变；2026-12-03 已随 v1.2.5 架构批交付并通过
REV 复核（[报告](../reviews/2026-12-03-q7-rev.md)）。

2026-12-04，v1.3.0 以新的发布范围重新开卡并发布：**LANG-51 导出头 ABI 方向 C** +
**LANG-52 / D-039 字符串出口拆分** + **生成 C 体积批**（SH-133 / SH-135 / SH-136 /
TEST-31 / TEST-32；SH-134 `rejected`）。tag `v1.3.0` 指向 `994b604ef`，GitHub Release
含 linux-x64、源码包、SHA256 与签名。完整任务、退出判据与后续边界见
[v1-PH-3 卡](../phases/v1-PH-3/card.md) · [LANG-52](../../issues/lang/lang-52-print-data-channel.md)
· [D-039](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-039.md) · [roadmap](../roadmap.md)。

## 0.2 v1.3.1（已发布，2026-12-04）：v1-PH-3 第二阶段

v1.3.0 发布后留有生成 C 自用面的三个边界。2026-12-04 所有者决定**不新开 phase 4**，
把它们作为 [v1-PH-3 第二阶段](../phases/v1-PH-3/card.md) 收口，版本为 patch `v1.3.1`：

- [LANG-53](../../issues/lang/lang-53-emit-c-cleanup.md)（`verified`）：U2 用户段 `extern` 声明同裁；
  compile 模式按需 shim、不再整段展开 `*.shim.h`；用户单元 DCE（keep-set 摘要进入缓存键）。
- 任务映射：LANG-53 S1–S5 = v1-PH-3 的 S8–S12；顺序 S8 → S9 → S10 → S11 → S12；
  判据 E3-9…E3-15。
- `--lib` + `.abi.h` 契约面仍全量，不在本批裁剪；`--emit-c` 仍不是稳定 C ABI。
- 发布记录：tag `v1.3.1` → `2d444630f`；`CTC_VERSION` 1.3.1；E3-9…E3-15 通过；
  REV 复核见 [2026-12-04-lang53-rev](../reviews/2026-12-04-lang53-rev.md)。
- `v1.4.0` / [v1-PH-4](../phases/v1-PH-4/card.md) **已完成（2026-12-08，待 tag）**：trait C ABI adapter；S0 签收 → S1 文档 → S2–S4 适配器/测试 → S5 seed、版本与门禁。

## 0.3 v1.3.2（已发布，2026-12-06）：phase 3 PATCH

REF-1 G1 交付后，phase 3 内三个真实缺陷修复：

- PKG-26 A：默认构建检测 C11 构造并自动升 `-std=c11`。
- SH-131 A3：条件表达式 `.format()` 展开为 C99 语句，固定 `E-LOWER-003` 兜底。
- LANG-51 指针前向：`Vec<B *>`/`Map<String,B *>` 先发 tag。
- 发布记录：tag `v1.3.2`；`CTC_VERSION` 1.3.2；`check-all` 10 门绿。

## 0. 一句话

v1.0 = AST-only + 去掉旧管线 + B 检查器可用（opt-in）；v1.1 = 先用新语法重写 ct-ast 自身，
再把 A（全量类型/语义 strict）接到编译路径。**A 不在 v1.0，也不做“一次大爆炸”。**

## 1. v1.0：AST-only 收口

### 1.1 目标

- 开发主线只有 `selfhost/ct-ast/**`；
- `selfhost/l1/**`、`selfhost/l2/**` 不再参与构建、CI、golden、oracle；
- `ct build/compile` 仍不做全量类型检查；B 的 `ct check` 可用但 opt-in；
- 语言在 v1.0 冻结，后续只做兼容性修复/明确版本化变更。

### 1.2 必须先决定：bootstrap seed

“只有 AST 自举”不等于“零 seed”。从源码构建仍需要一个可信起点：

| 方案 | 内容 | 评价 |
| --- | --- | --- |
| A. 保留 L0 C seed | `selfhost/l0/ctc.c` 只做 bootstrap，不参与功能开发 | **推荐**；最小、可审计、可复现 |
| B. 生成 C seed | 从 ct-ast 生成一份 `bootstrap/ct-ast.c`，L0/L1/L2 全退 | 可行；体积大、生成物需冻结与审计 |
| C. 只发二进制 | 不提供源码自举 | 不推荐；破坏可复现/开源构建 |

**建议 v1.0 选 A 或 B；不要在没有 seed 的情况下删 L0。** L1/L2 可以移除/归档，L0 或生成 seed
必须保留。若“旧代码”指 L1/L2 旧管线，v1.0 可以做到；若连 L0 也删，必须选 B 并接受生成物入库。

> **已裁定（2026-11-23，[D-022](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-022.md)）：选 B 严格档。**
> `bootstrap/ct-ast/` 冻结 ct-ast 自身生成的 C（27 个 `.c`、约 50,945 行 / 2.3 MB），每个 release
> 重新生成；`install.sh` 直接 `cc seed → ct`；L1/L2 退出构建与门禁；L0 保留为参考 seed、不进构建。
> A 案实测不成立（L0 无 `import`）；B′（冻 L2 的 C）也不成立（L2 对 ADT/`match` 静默透传）。
> 卡与任务见 [`v1-PH-0`](../phases/v1-PH-0/card.md)。

### 1.3 v1.0 范围

| 项 | 内容 |
| --- | --- |
| 构建 | `install.sh` 改为 seed → ct-ast，不再 L1→L2；`ctc` 兼容别名保留 |
| 门禁 | gate 2/3/4/5 保留（L1/L2 作 oracle）；新增 gate 13 seed 重建（两轮逐字节）；`check-ast` / `ct-tour` 的 ct-ast 段改吃 seed |
| 代码 | L1/L2 **保留为回归 oracle**（2026-11-23 所有者：v1.0 先不清理）；ct-ast 的构建/安装改走 seed；删源码另立卡；`docs/agents` 同步 |
| 语言 | 冻结；B 的检查器 opt-in，不强制 |
| 迁移 | 旧工程仍用 v0.x 编译器；v1.0 不承诺接受所有旧内部语法 |
| 版本 | `v1.0.0` 是 MAJOR；按 [phase-numbering-major-reset](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/phase-numbering-major-reset.md) 用 `v1-PH-0`，`MINOR=0`；提案未生效前仍按旧规则登记 deviation |

### 1.4 退出条件

- 干净环境只靠 seed 能构建 ct-ast 并自举；
- 全量语料/示例通过 AST-only 门禁；
- ct-ast 的构建/安装只走 seed，L2 不再充当 ct-ast 的编译器；L1/L2 保留为 oracle、不进入安装路径；
- B1–B4 的检查器已可用，但默认不阻断 `ct build`；
- 版本/安装/文档/迁移说明齐全。

### 1.5 v1.0 发布前清单（2026-11-21 已定项）

> 来源：外部《v1.0 收口战役》提案评估（[2026-11-21 评估](../reviews/2026-11-21-v1-campaign-eval.md)）。
> 只收录**无争议**项；重写时序、A-strict 门禁、ADT 等见 §6，未定前不落计划。

| # | 事项 | 验收 | 跟踪 |
| --- | --- | --- | --- |
| V1-C1 | J-6 证据台账（P-1…P-6）+ J-3/J-4/J-5 逐张核对 | **本仓段**零 `缺失` / `部分`；外部段（P-3.6 / P-6.1–P-6.4）标 `外部`、转 std 包，不计入 v1.0 | [SH-104](../../issues/selfhost/sh104-j6-evidence-ledger.md) |
| V1-C2 | goldens 静态化（去 L1/L2 的前置） | 静态期望文件覆盖全部语料；`ct-ast vs 静态 golden` 可独立跑（ct-ast 只钉 `.c`；新增 gate 12） | [SH-105](../../issues/selfhost/sh105-goldens-static-freeze.md) |
| V1-C3 | SH-73 解除 + README §0.1 三断点闭环 | 完整路径可原样书写并钉入 `test/ast` | [SH-73](../../issues/selfhost/sh73-temp-receiver-dynamic-dispatch.md) |
| V1-C4 | 稳定子集冻结清单成文（三档 + 改动授权级别） | 成文且进 check-docs 断言 | [DOC-79](../../issues/docs/doc-79-stable-subset-freeze-list.md) |
| V1-C5 | 兼容承诺重述“不再是 C 超集” | README / spec / roadmap 三处同步 | [DOC-76](../../issues/docs/doc-76-no-longer-c-superset.md) |
| V1-C6 | 能力标签→spec 节号一致性断言 | check-docs 可机器判；版本只注入生成物/README，**不钉 spec 页首**（DOC-63） | [DOC-77](../../issues/docs/doc-77-capability-spec-section-assertions.md) |
| V1-C7 | 新特性文档核对（String/Str/切片/ref-out/box/new） | spec §4.68–§4.70 已存在；补 box/new/patterns 与一致性断言 | [DOC-78](../../issues/docs/doc-78-new-feature-docs-audit.md) |
| V1-C8 | 包体系收尾：第三方真实包 fixture + `ct index verify` 进 CI | 固定 fixture 可重放；CI 常规跑 | [PKG-17](../../issues/packages/pkg-17-third-party-fixture-ci.md) |

> **2026-11-23 所有者：v1.0 入口项全部放开为 `open`，按关键路径优先完成。**
> SH-104 已拆段（2026-11-23）：`P-3.6` / `P-6.1`–`P-6.4` 归 std 包，标 `外部`、不再阻塞本仓；
> v1.0 只要求**本仓段**零 `缺失` / `部分`（余 `P-3.5`、`P-5.2`–`P-5.6`、`J-4b`）。
> `P-1.3`（迁移 lint）保留 `阻塞`；所有者 2026-11-23 已裁定其归 v1.x、v1.0 可带此阻塞发布。
> SH-105 / SH-110 / PKG-17 / LANG-24 / DOC-86 已完成；`deferred` 不再作为等待状态。

### 1.6 v1.0 不包含（已定）

- 不在 v1.0 内重写 ct-ast（归 v1-pre：v0-PH-85…88，见 §2.3）；
- A 的**默认强制**不作为 v1.0 门禁（归 v1.1 S2）；但 **A 的机制**在 v0-PH-85 接线，
  **A 的证据**（全量 FP=0）是 v1.0 硬门禁（D2 = B+）；
- 不在本线内做 ADT/match；
- 不改语言语义、发射格式、命名契约。

## 2. v1-pre：编译器现代语法重写 + v1.1：A strict

> D1 已定（2026-11-21）：重写**不进 v1.0、也不推到 v1.1**，而是在 v0.x 序列里插入
> **v1-pre 阶段（v0-PH-85…v0-PH-88）**；D3 已定：**ADT/match（v0-PH-84）先行**，
> 重写用穷尽 match 替换 `node->kind` 判别。v1.0 在 v0-PH-88 之后发布，v1.1 只保留 A 默认强制。

### 2.1 为什么分四段

- **ADT 前置（v0-PH-84）**：最小 ADT/match，语言新增；为重写提供穷尽判别；
- **v1-pre（v0-PH-85…88）**：ct-ast 用最新语法重写，行为保持；大范围重构，必须独立隔离；
- **v1.0（v1-PH-0）**：AST-only 收口、去 L1/L2、证据台账；在重写之后做快照发布；
- **v1.1（v1-PH-1 / S2）**：A 默认强制，产品契约变更；
- **v1.2（v1-PH-2）**：Typed/Lowered IR 架构议题（先设计，不阻塞 v1.0/v1.1）。

这些阶段不塞进同一个 phase；各 phase 独立 bump MINOR（v0.84–v0.88）。

### 2.2 S1：ct-ast 语法现代化（v1-pre，v0-PH-85…88）

- 只改 `selfhost/ct-ast/**` 源码，不改用户可见语义/生成 C 行为；
- 用 v1.0 前已冻结的语法：`defer`/`?`/`foreach`/`own`/`borrow`/泛型/trait，以及 v0-PH-84 的最小 ADT/match；按适用性逐项采用；
- 先做 inventory（v0-PH-85）：哪些旧写法可用新特性替代、预计行数/风险；不“为用而用”；
- 每批任务保持：自举不动点、全量语料生成 C 不变、行为等价；
- **不依赖函子签名**（D4 已定）：检查器用既有闭包 / trait / 函数指针表达；
  S4 函子并入 `v1-PH-2` S3（2026-11-25 改判）；
- 出口：源码可读性/重复度指标改善；无用户可见变化；独立回退。

### 2.3 v1-pre 重写 train（v0-PH-84…88，D1/D3 已定）

| phase | 版本 | 内容 | 入口 | 出口 |
| --- | --- | --- | --- | --- |
| v0-PH-84 | v0.84.0 | **最小 ADT/match**：名义和类型 + 构造器负载 + 穷尽 match + 变量绑定 | v0-PH-83 收口 | tag 判别可机械替换为穷尽 match；漏分支进 golden 负例；合法语料零误报 |
| v0-PH-85 | v0.85.0 | inventory + 单切片 spike（门）+ **M0 粗切**（5–6 单元，零精细分类）+ **A 机制接线** | v0-PH-84 收口（含 S84e 文档一致性） | spike 报告 + M0 集合基线/映射 + 状态清单；A 机制可用且默认不变 |
| v0-PH-86 | v0.86.0 | 词法器重写（零拷贝 `Str` 切片；NUL/长度契约） | v0-PH-85 | 测试语料发射逐字节不变；自身发射允许差异（自举+ASan+行为测试） |
| v0-PH-87 | v0.87.0 | 解析器 + 检查器重写 | v0-PH-86 | 测试语料发射逐字节不变；诊断文本不变 |
| v0-PH-88 | v0.88.0 | 发射器重写 + 扩展自举不动点（轮数参数化） | v0-PH-87 | 每切片 2 轮、tag 前 3 轮逐字节一致；行数报告落 history |

> v0-PH-84 的 ADT 范围按 D3-A：**只做**名义和类型、负载、穷尽检查、变量绑定；
> 泛型 ADT、or 模式、嵌套模式登记为 v1.1+ 增量提案。若 spike 证明某类节点形态
> （如变长负载）无法覆盖，允许在 A 内增补该单一形态，不升级为泛型/全功能。
> **v0-PH-84 还包含 S84e 文档一致性**：范围由 [battle doc-consistency-1](../../battle/doc-consistency-1/question.md)
> 决定；v0-PH-85 入口要求它一起收口（详见 [v0-PH-84 §1.4/§2](../phases/v0-PH-84/card.md)）。

- 每张卡独立合入、独立回滚；同一时刻只允许一张施工卡；
- 任一阶段不通过，停在原地，不进入下一阶段；
- **不设 hard deadline**（D5 已定）：沿用项目“不承诺时间”口径，不用日历或 phase 数倒逼范围；
- **重写期冻结策略**（D6 已定 A）：从 v0-PH-85 开始到 v0-PH-88 收口，主线**只收 bugfix**，
  新特性暂停；每张重写卡独占合入，不做“特性 + rebase”并行。v0-PH-84 的 ADT 不在冻结窗口内。

### 2.4 A：机制 / 证据 / 默认值（D2 已定：B+）

> D2 已定（2026-11-21）：三件事解耦——**机制立即在 v0.x 落地，证据作为 v1.0 门禁，
> 默认值由 v1-pre 窗口证据决定**。C（把发布闸门绑在存量 FP 未知数上）不采纳。
>
> **2026-11-22 所有者修订**：类型检测强化提前，**不等 v1-pre**；B+ 强化与 CLI 默认 `warn`
> 同批落下一 v0.x（[SH-115](../../issues/selfhost/sh115-b-plus-strengthening.md)）。
> **2026-11-24 v1.1 S3**：全量语料 FP=0 证据（[SH-118](../../issues/selfhost/sh118-full-corpus-fp-zero.md)）达标，
> CLI 默认 `warn` → `error`；显式 `--check-level=off` 保留逃生。

| 层 | 内容 | 落点 |
| --- | --- | --- |
| **机制** | 把 B 的 checker 接进 build 路径，提供 `off / warn / error` 严重级别阶梯 | **已完成（v0-PH-85，v0.85.0）** |
| **强化** | 补静态映射/未知类型/函数指针字段/泛型与 ADT 的可判定缺口；同判定同文案 | **下一 v0.x（SH-115）** |
| **证据** | 全量语料 FP=0、固定漏报矩阵、123 个 import 单元、CFG/定值、编译时间 ≤+10%、诊断码稳定 | **v1.0 硬门禁**（v1-PH-0） |
| **默认值** | **v1-PH-1 S3 起 CLI 默认 `error`**（2026-11-24，FP=0 证据沿用 [SH-118](../../issues/selfhost/sh118-full-corpus-fp-zero.md)）；`--check-level=off` 保留逃生，回退“可用不默认”只需一次提交；v1-pre 的 **CI/发布门禁**在 FP=0 前 `warn`、FP=0 后 `error` | SH-115 + v1.1 S3 |

- **默认值不再等 v1-pre**：所有者 2026-11-22 决定强化提前；CLI 默认 `warn` 随 SH-115 落地，
  生成物不变，只多 `warning:` 行；v1.1 S3 再按 FP=0 证据把 CLI 默认升 `error`，要静默构建仍可
  显式 `--check-level=off`。
- **“可见”与“阻断”仍分开**：v1.0 的 CLI 默认 `warn` 只让问题可见；发布门禁的 `error` 与
  v1.0 的 FP=0 证据才是阻断条件。v1.1 S3 在证据达标后把默认本身升级为阻断。
- 机制必须在重写前就位：42.8k 行新代码要在“有检查”的环境里写，这是 A 的最大规模 dogfood；
- v1.0 承诺的是“**检查器可信**”（证据达标）与“默认可见”（`warn`），不是“默认强制”；
  v1.1 S3 才把默认升级为 `error`；
- 若 v1-pre 窗口证据不足，落到“可用但不默认”（D 回退），因机制已就位，顺延零成本；
- 普通 C 兼容模式保留；v1.2 起 **C 边界默认 strict**（V1 欠账：收回 v0-PH-65 的 pre-1.0 四目录豁免），C 互操作必须显式 allow（manifest / CLI / `.m.ct` / shim）。

### 2.5 A 的“工业级”定位

A 是**终局**，但 v1.1 只承诺“strict profile 可强制”，不承诺：
- Rust 级借用检查；
- 全 C UB/ABI/格式串检查；
- 所有历史 C 代码零迁移；
- 全局默认 strict。

### 2.6 重写前置细则（v0-PH-85 门）

> D1/D3 已定（§2.3）：v0-PH-84 先做 ADT/match，重写在 v0-PH-85…88；v1.0 之后只保留快照发布。
> 本节是 v0-PH-85 的执行细则，不改变 phase 划分。

1. **inventory 先行**：按子系统列出“旧写法 → 新特性 → 预计行数 → 风险”，不直接开写；
2. **单切片 spike**：先选一个子系统（建议词法器或发射器）做完整等价重写，产出：
   - 行数前后对比、编译耗时前后对比；
   - 全量 golden 逐字节一致的原始输出；
   - 暴露的 sharp edge 清单（如 `Str` 非 NUL 结尾与 `strcmp`/`%s` 的冲突）；
3. **spike 通过后才排后续切片**；不通过则退化为“按 inventory 逐项替换”，不承诺整体重写；
4. **自举回环复用现有门禁**（D8 已定 A）：`check-ast` 已有“自编译 + 重建逐字节一致”的
   不动点段；扩展它，不另造脚本。**轮数参数化**：日常/每切片 2 轮，v1.0 tag 前 3 轮，
   同一套比对逻辑，零代码分叉；
5. **依赖边界**：重写不得依赖未落地的语言特性（如 S4 函子）；确需依赖时先立特性卡。

### 2.7 单元切分 M0/M1（D-017 已定）

> 提案 v3 的落点：**M0 粗切并入 v0-PH-85，R 不变，M1 落 v1.1**。
> 完整裁定见 [D-017](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-017.md)、[评估](../reviews/2026-11-21-unit-split-eval.md)。

- **时序**：v0-PH-84 ADT → v0-PH-85 inventory+spike + **M0 粗切** + A 机制 → v0-PH-86–88 R → v1.0 → v1.1 S1 **M1 精细切分** → S2 A；
- **M0**：按子系统粗切 5–6 个单元，不做精细分类；目的是降低 R 期间 diff 噪声；
- **M1**：纯搬移落位，v1.1 第一个 stage；不影响 v1.0；
- **两级判据**：测试语料发射逐字节不变；编译器自身发射允许差异，靠自举不动点 + ASan + 行为测试；
- **集合基线**：每个命令有期望文件集合 + 旧→新映射；M0/M1 可有意变更，但同一 commit 更新基线；
- **J1**：函数体哈希集合不变 + 机械行白名单（import/include/声明重排）；
- **J4**：M 不新增 import 环；现状环清单先交，破环单独成案；
- **状态/命名**：先交文件级状态清单与归属规则；单元名 `<Subsystem><Role>.h.ct`（PascalCase、全局唯一）；
- **单写者**：M0/M1 期间同一时刻只有一个会话持有搬移分支；合入窗口要求 `check-all` 全绿；
- **事实修正**：函数/全局可先用后定义；类型/trait 必须先声明。token 的 `Str` 生命周期覆盖解析阶段。

## 3. 版本与 release train

| 里程碑 | phase | 版本 | 说明 |
| --- | --- | --- | --- |
| B 类型核心 | v0-PH-68 | v0.67.0 | opt-in |
| B 跨单元 | v0-PH-69 | v0.68.0 | opt-in |
| B CFG | v0-PH-70 | v0.69.0 | opt-in |
| B own/borrow | v0-PH-71 | v0.70.0 | opt-in |
| ADT/match（最小） | v0-PH-84 | v0.84.0 | 语言新增；只为重写提供穷尽判别 |
| v1-pre inventory+spike+M0 | v0-PH-85 | v0.85.0 | 门：通过才排后续；含 M0 粗切 + A 机制接线 |
| v1-pre 词法器 | v0-PH-86 | v0.86.0 | 行为保持；✅ 2026-11-21（零拷贝视图 + C API 迁移；S86c 范围裁定见 battle/p86-errorpath） |
| v1-pre 解析+检查 | v0-PH-87 | v0.87.0 | 行为保持；✅ 2026-11-21（按 kind 切片 + 单判别式；`switch→match` 字面项因 L2 引导链移交 v0-PH-88，见 battle/p87-kind-match） |
| v1-pre 发射器+回环 | v0-PH-88 | v0.88.0 | ✅ 2026-11-21（76 个发射器切片；fixpoint 日常 2 / tag 前 3 轮逐字节；字面 `match` 承接 `v1-PH-0`，见 battle/p88-emit-match） |
| v0.x B+ 强化 + CLI 默认 `warn` | 下一 v0.x（不占 v1.0） | 下一 v0.x | 补静态映射/未知类型/函数指针字段/泛型与 ADT 可判定缺口；同批把 CLI 默认 `off`→`warn`（[SH-115](../../issues/selfhost/sh115-b-plus-strengthening.md)） |
| v1.0 前内置层目录 `lib/core`（Stage 1） | 当前 pre 窗口（`v1-PH-0` 前） | v1.0 前 | **不等 v1.0 窗口**；REQ 就绪，待 DEV；`CT_CORE_DIR` + 一个 MINOR 回退；迁移卡见 [DOC-87](../../issues/docs/doc-87-lib-core-rename.md) |
| v1.0 前内置层 `namespace core`（Stage 2） | 当前 pre 窗口（Stage 1 之后） | v1.0 前 | 先补 spec §4.51/§4.70/§4.71 的命名空间与兼容窗条款，再独立提交；`core::Vec`/`core::String`/`core::box` + 根拼写一个 MINOR 别名（[DOC-87](../../issues/docs/doc-87-lib-core-rename.md) Stage 2） |
| v1.0 前内建 trait 可见声明 | 当前 pre 窗口（DOC-87 Stage 1 后） | v1.0 前 | `Drop` / `Handback` 声明入 `lib/core`；`AutoDrop` 不是 trait；parser 例外、无 vtable、`MAX_TRAITS` 计数不变（[LANG-23](../../issues/lang/lang-23-builtin-trait-declarations.md)） |
| v1.0 前语言名书写 `CT → Ct` | 当前 pre 窗口（文档批） | v1.0 前 | 先全量替换活跃散文，再开 `check-docs` ratchet；命令/路径/环境变量/历史目录豁免（[DOC-94](../../issues/docs/doc-94-ct-spelling.md)） |
| v1.0 前 `MAX_FUNCS` 动态增长 | 当前 pre 窗口 | v1.1 前 | 初始 512、按需翻倍、安全阀 65536（仅 OOM 保护）；**固定 512 不再是功能上限**；L2 冻结层例外（[提案](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-max-funcs-growth.md)、[SH-109](../../issues/selfhost/sh109-max-funcs-capacity.md)） |
| v1.0 AST-only | `v1-PH-0` | **v1.0.0** | 新 major 首相；`MINOR=0`；在 v0-PH-88 之后 |
| v1.0 命名清理 `Box<T>` | `v1-PH-0` | v1.0.0 | 规范拼写 `Box<T>`；`box<T>` 别名 + 弃用告警；独立提交，不混入 seed cutover（[LANG-24](../../issues/lang/lang-24-box-pascalcase-rename.md)） |
| v1.1 M1 精细切分 | `v1-PH-1 / S1` | v1.1 train | 纯搬移；不单独 bump |
| v1.1 容器级联释放 | `v1-PH-1` | v1.1 train | `Vec`/`Map` 字段进入 Drop 胶水（元素级联）；合入后 30 天按唤醒条件评估 JSON 树方案 B（[LANG-27](../../issues/lang/lang-27-container-cascade.md)） |
| v1.1 A 默认强制 | `v1-PH-1 / S3` | **v1.1.0** | ✅ 2026-11-24：CLI 默认由 `warn` 升 `error`（FP=0 证据沿用 SH-118/p118）；`off` 保留逃生，单提交可回退 |
| v1.1 lowering 不变量 | `v1-PH-1` | v1.1 train | 临时值/求值顺序/清理边的显式规则 + 发射前检查 + 6 类小 golden；不做完整 IR（[SH-111](../../issues/selfhost/sh111-lowering-invariants.md)） |
| v1.1 绑定点转换 ADR | `v1-PH-1` | v1.1 train | 宽松默认 + 严格 `.to<T>()`/`decode<T>` 边界；先 ADR；容量按 SH-109 动态增长，不再受 501/512 约束（[LANG-26](../../issues/lang/lang-26-binding-site-conversion.md)） |
| v1.1 内建单元判活边界 | `v1-PH-1` | v1.1 train | 6 组正负例锁住文本判活边界；小写导出漏判显式标注；语义图归 v1.2（[SH-113](../../issues/selfhost/sh113-builtin-live-boundary.md)） |
| v1.1 泛型模板先用后定义 | `v1-PH-1` | v1.1 train | 前向收集/延迟实例化，或专门诊断；先定方向再实施（[SH-114](../../issues/selfhost/sh114-generic-template-order.md)） |
| v1.1 删除 `box` 别名 | `v1-PH-1` | **v1.1.0** | `box<T>` 硬错并提示 `Box<T>`；独立提交、可回滚（[LANG-24](../../issues/lang/lang-24-box-pascalcase-rename.md)） |
| v1.1 C Shim Contract | `v1-PH-1` | v1.1 train | 正式契约：命名/头文件/所有权/错误码/ISR 上下文/ABI/测试；不新增语言关键字（[DOC-91](../../issues/docs/doc-91-c-shim-contract.md)） |
| v1.1 异步 / DMA 生命周期契约 | `v1-PH-1` | v1.1 train | 并入 DOC-91：提交即转移、完成即归还、ISR 可调用集、回调上下文；证据仍归 TEST-22（hardware-gated） |
| v1.1 C 互操作语义矩阵 | `v1-PH-1` | v1.1 train | 并入 guide 附录，逐项给 Ct 行为、边界与权威节；不新建平行规范（[DOC-92](../../issues/docs/doc-92-c-interop-semantics-matrix.md)） |
| v1.1 JSON 诊断 parse 通道 | `v1-PH-1` | v1.1 train | parse 错误输出与 warning/type 同构的 JSON；稳定 code 不在本项（[LANG-10](../../issues/lang/lang-10-machine-readable-diagnostics.md)） |
| v1.2 诊断 code registry | `v1-PH-2 / S0` | v1.2 train | 稳定 `E-*`/`W-*` code + registry；与 JSON 通道分开（[LANG-25](../../issues/lang/lang-25-diagnostic-code-registry.md)） |
| v1.2 Typed/Lowered IR | `v1-PH-2 / S1b + S8` | v1.2 train | **LIR 先行**：S1b 是总闸（TIR 视图 + LIR + 清理 CFG + 验证器）；S8 做 emitter 契约、语义图与自举切换（[SH-112](../../issues/selfhost/sh112-typed-ir-architecture.md)） |
| v1.2 单元收敛（SH-94 剩余） | `v1-PH-2 / S1a-1 + S8` | v1.2 train | 纯搬移：A/B/C 三阶段拆 Expr/Stmt；Emitter 只在 S1a-1 拆 D1–D3（hoist/invariant/init），D4–D6 等 S8 后按 LIR 形状做（[计划](../design/sh94-m1-core-layout.md#4-剩余拆分计划2026-11-25)） |
| v1.2 容量上限动态化 | `v1-PH-2 / S1a-0` | v1.2 train | 49 个 `Limits` + 8 个本地 + 14 处硬编码：全部收到形式上限 `CAP_LIMIT` / `TEXT_LIMIT` / `NODE_LIMIT`；只留深度/恢复保护（[清单](../planning/capacity-limits.md)） |
| v1.2 小欠账 | `v1-PH-2 / S0` | v1.2 train | ABI-3 / ABI-4 缺陷、CI-1 / CI-2 两个 nightly job、文档纠偏；缺陷可独立切 `v1.1.1` |
| v1.2 下标协议完整化 | `v1-PH-2 / S2` | v1.2 train | REQ-JSACCESS-1 → REQ-INDEX-1：参数类型匹配、读写/借写、`+=`/`++`/`&` 二值化 |
| v1.2 函子签名糖 | `v1-PH-2 / S3` | v1.2 train | `(A,B) => R`；先 ADR，再实现；原定 v1.1+ Wave 2（2026-11-25 改判） |
| v1.2 ADT 模式扩展 | `v1-PH-2 / S4–S6` | v1.2 train | 字面量/嵌套/结构体 → or/守卫 → 泛型 ADT；泛型 ADT 放最后 |
| v1.2 检查器深化 | `v1-PH-2 / S7` | v1.2 train | REQ-TYPE-1、REQ-MEM-2、P-1.3 迁移 lint；REQ-MEM-1 只复评 |
| v1.2 全局默认 strict（V1 欠账） | `v1-PH-2 / S9` | v1.2 train | 默认翻转；`selfhost/`、`lib/core/` 迁到边界单元并零 allow；`examples`/`test` 能迁则迁、C 互操作用例显式 allow；`ct migrate` 为旧包写 `c-boundary = allow` |
| v1.2 源码狗粮化 | `v1-PH-2 / S8b` | v1.2 train | 用最新特性压缩 selfhost `.ct`（方法化/容器化/`?`/`String`/`match`）；用户语料生成 C 逐字节不变，生成 C 只要求可读（[dogfooding](../planning/dogfooding.md)） |
| v1.2 样例与文档去指针化 | `v1-PH-2 / S8c` | v1.2 train | 每个特性 ≥1 样例（example + test + doc）；非 C 互操作样例去 `char *`/`->`/`malloc`；README/tutorial/guide/idioms/snippets 同步（[TEST-27](../../issues/testing/test27-feature-examples-pointer-free.md)） |
| v1.7 指针型临时接收者 | [`v1-PH-7`](../phases/v1-PH-7/card.md) | **v1.7.0** | 语言行为放宽（MINOR）：只放行指针型临时接收者，值型临时量仍拒；`E-LOWER-001` 文案/码与 C ABI 不变；解冻 REF-3c O7.6（[LANG-61](../../issues/lang/lang-61-method-on-temporary.md) / [D-064](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-064.md)）。**已收口（2026-12-10；未打 tag / 未 push）**，E7-1…E7-6 见卡 §3/§6 |

> **v1-PH-2 已开卡（2026-11-25，规划中）**：所有者同日裁定**不再单开 v1.3/v1.4/v1.5**，
> 存量欠账全部折进 [卡 §2](../phases/v1-PH-2/card.md) 的 S0–S10：**S1a-0 放开容量上限 →
> S1a-1 做 SH-94 剩余单元收敛 → S1b 落 LIR（总闸）**，整卡只 bump 一次 `v1.2.0`。

> **v1.2.0 版本纪律（2026-11-26 所有者）**：**不自动打 tag**。收口只提交 `CTC_VERSION 1.2.0`
> 与 dist；annotated tag / GitHub release 由所有者手工验证后执行。`release.yml` 只响应
> tag push 与 `workflow_dispatch`，不在 CI 内创建 tag。

> **发布前门禁（2026-12-02，v1.2.0/v1.2.1 事故后）**：打任何 release tag 前，必须先在 Linux 上
> 跑通与 `release.yml` 相同的静态构建与冒烟：`gh workflow run release-preflight.yml --ref main`
> （只构建，不签名、不产出 release）。preflight 未绿不得 `git tag`；失败即修，不得用 skip 或
> `|| true` 绕过。背景：`v1.2.0` 在 `-std=c99` 下因 glibc 隐藏 POSIX `lstat` 声明而构建失败，
> tag 已推但 release 未生成。跟踪卡：[PKG-18](../../issues/packages/pkg18-pre-release-linux-build-gate.md)。

> **v1-PH-1 已开卡（2026-11-24，规划中）**：施工清单以
> [卡 §2](../phases/v1-PH-1/card.md) 为准。本表里 SH-111 / SH-112 / SH-113 / SH-114、
> DOC-91 / DOC-92、LANG-10 已全部 `verified`，不重复施工；入口闸与阶段划分见
> [DOC-99](../../issues/docs/doc-99-v11-prework-tracker.md)（P-4 是 S2 的闸，P-5 并入 S3）。

> **包侧 / 外部工作不纳入本表**：例如 [PKG-24](../../issues/packages/pkg-24-json-node-arena.md)
> （JSON 节点包：arena + 索引、NodeVec/NodeMap、schema）由 std 包 / 外部仓交付；
> 本仓只维护 [LANG-26](../../issues/lang/lang-26-binding-site-conversion.md) 的绑定点转换 ADR
> 与接口需求，不把外部包的排期、验收或门禁写进 Ct 发布路线。

> 该编号依赖 [phase-numbering-major-reset](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/phase-numbering-major-reset.md)
> 被主规范受理。未受理前，v1.0/v1.1/v1.2 仍按旧规则登记 `major-release`/`release-train` deviation；
> 不手改 AGENTS 生成块。
>
> **容量顺序（2026-11-23 所有者改判）**：`MAX_FUNCS` 动态增长（初始 512、安全阀 65536）
> 提前到当前 pre 窗口，不再等 `v1-PH-1 / S0`；固定 512 不再是功能上限，
> `v1-PH-0` 不再设“新增顶层函数 ≤11”预算。安全阀 65536 只作 OOM 保护。
>
> **LANG-24 容量约束（2026-11-23 起解除）**：`Box<T>` 改名不再受 501/512 或 ≤11 预算限制；
> 仍要求复用既有类型读取路径，不引入不必要的顶层函数。
>
> **D2 唤醒条件（2026-11-21）**：SH-110 合入后 **48 小时内**启动 README §0.1 重测；
> 完成前保持“动态派发一行链当前被拒”。被阻塞项一律把唤醒条件写在本节，防止落地后遗忘。
>
> **DOC-87 Stage 1 唤醒（外部，2026-11-21）**：Stage 1 合入后启动 **STD 项目组配合清单**
> （`lib/core` 路径替换）；外部配合不随 DEV 批次自动发生，必须由 REQ 在合入后触发。
>
> **裸机证据（2026-11-22 定）**：Renode 冒烟 ≠ 真板；DMA 真搬运保持 TEST-22 hardware-gated，
> **不作为 v1.0/v1.1 发布门禁**。真板工程属外部里程碑；若启动，按“附件 + 日志/哈希”挂 v1.1，
> 不转成 CI 硬门禁。

## 4. 风险

| 风险 | 处置 |
| --- | --- |
| 删 L0 后无法自举 | 先定 seed 方案；A 或 B，不能空 |
| 删 L1/L2 丢 oracle | 用 seed 重建 + AST-only 行为等价；历史 tag 保留 |
| 语法现代化改变生成 C | 每批任务固定“用户可见输出不变”；自举不动点 |
| A 在 v1.1 被误当 sound | strict profile 文档写清边界；C 兼容模式保留 |
| v1.1 同时做重构和 A 太大 | 同一 `v1-PH-1` 的 S1/S2，独立任务/回退 |
| 版本规则冲突 | 先走 major-reset CR；未受理前登记 deviation，不绕过 `g1-version`/`g8-version` |

## 5. 建议顺序

1. 完成 B（v0-PH-68–71），保持 opt-in；
2. 开 `v0-PH-84`（v0.84.0）：最小 ADT/match；
3. 开 `v0-PH-85`（v0.85.0）：inventory + 单切片 spike（门）+ M0 粗切 + A 机制接线；
4. 依次开 `v0-PH-86` 词法器（✅ v0.86.0）、`v0-PH-87` 解析+检查（✅ v0.87.0；`match` 字面项随 v0-PH-88 的自举搬迁落地）、`v0-PH-88` 发射器+回环（✅ v0.88.0；v1-pre 收口）；
5. 开 `v1-PH-0`（v1.0），先定 seed，再退 L1/L2；
6. 开 `v1-PH-1 / S1`（M1 精细切分）→ `S2`（A 默认强制）（✅ v1.1.0）；
7. 开 `v1-PH-2`（v1.2，单卡 S0–S10）：小欠账 → 容量上限动态化（S1a-0）→ SH-94 单元收敛（S1a-1）→ IR-1（S1b 总闸）→ 下标协议 → 函子 → ADT 模式 → 检查器 → IR-2 → 源码狗粮化（S8b）→ 样例与文档去指针化（S8c）→ 全局默认 strict → 收口；
8. 全局默认 strict 在 v1.2 收回 v0-PH-65 的 pre-1.0 豁免并翻转默认；C 互操作改显式 allow，本路线到 `v1.2.0` 为止。

不建议把“去旧代码”“语法重写”“A 全量检查”塞进同一个 phase。

## 6. 争议项裁定记录（D1–D9 全部已定）

> 来源：外部《v1.0 收口战役》提案（2026-11-21）。**D1–D9 全部已定**，裁定已并入
> §1.3/§1.5/§1.6/§2；讨论记录见 [2026-11-21 评估](../reviews/2026-11-21-v1-campaign-eval.md)。
> 后续若需改判，按 D-014 式 ADR 或 battle 显式覆盖，不改本表历史。

| # | 争议 | 提案方主张 | 现行计划 | 需要决定 |
| --- | --- | --- | --- | --- |
| D1 | 重写是否提前到 v1.0 | 提前，v1.0 发布“两级自举 + 自证语法” | **已定**：ADT 先行（v0-PH-84），重写为 v1-pre（v0-PH-85…88），不进 v1.0、不推 v1.1 | — |
| D2 | A strict 与 v1.0 | 是（G4） | **已定 B+**：机制 v0-PH-85 接线；**下一 v0.x 起 CLI 默认 `warn`（SH-115，不等 v1-pre）**；证据 FP=0 为 v1.0 硬门禁；v1.1 S2 视证据升 `error`，不足则回退“可用不默认” | — |
| D3 | ADT/match 是否插入战役 | 可选先行，不阻塞 | **已定 B（A 范围）**：v0-PH-84 先做最小 ADT/match；泛型/or/嵌套留 v1.1+ | — |
| D4 | 重写是否可用函子签名 | 检查器用“闭包 + 函子” | **已定 A**：不依赖函子；用既有闭包/trait/函数指针；S4 仍留 v1.1+ Wave 2（**2026-11-25 改判：并入 `v1-PH-2` S3**） | — |
| D5 | hard deadline ≤6 phase | 建议 6 | **已定 A**：不设 deadline；失败就地停，不用时间/phase 数倒逼范围 | — |
| D6 | 重写期主线是否冻结 | 倾向不冻结 + 切片 rebase | **已定 A**：v0-PH-85–88 主线只收 bugfix，新特性暂停；切片独占合入 | — |
| D7 | G7 页首版本注入 | 页首注入版本 | **已定 A**：版本只注入 README/生成物，spec 页首保持 DOC-63；能力→节号断言进 check-docs（V1-C6） | — |
| D8 | 三轮自举是否新建 | 新建三轮回环 | **已定 A**：扩展现有 fixpoint，轮数参数化（日常 2 轮、tag 前 3 轮），不新建脚本 | — |
| D9 | 收益预估（-20~30%） | 按子系统估算 | **已定 A**：以 v0-PH-85 spike 实测为准，不承诺区间；行数/耗时报告落 history |

> 收敛方式：裁定先入本表与 roadmap，再开 phase 卡；未入库前不得在卡里提前落实现代码。
> 改判需显式 ADR/battle 覆盖，不改本表历史。
