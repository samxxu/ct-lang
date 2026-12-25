判决：B —— 保留 4 个双栖名字，落盘“单实现 + 内联 .type.ct + 无 .trait.ct”的限时命名例外；不改源码/seed、不建 .trait.ct、不改 loader，D-37 折叠落地或第二实现出现即失效。

# battle/sh219-trait-names 裁判判决（EDITOR）

- HEAD：`8ce39c4a0`；依据：`question.md`、`claim.md`、`counter.md`、`verify.json`（E01–E15）。
- 结论：**B**。A 的候选名检查（J-3）通过，但 J-4 在本窗口无法核对；C 的 J-6 因窗口/卡面/前置依赖不闭合。B 是唯一能在不触碰 `selfhost/**`/`bootstrap/**`/`lib/**`/`test/**` 的前提下落盘、且例外可被机械核对的当前处置。
- **B 不取代 D-37**：4 个 trait 仍在 SH-209 的折叠清单上，折叠仍是终态。B 只是折叠前的命名桥，到期即删；B 也不裁断 SH-218（拆 trait 成环）与 SH-220（Ops 命名）的后续决定。

## 1. 判决矩阵

| 判据 | 判定 | 依据（verify） | 判定说明 |
| --- | --- | --- | --- |
| J-1 | 不成立 | E02,E04,E06,E14,E15 | 单实现半句成立：4/4 各恰 1 个 `impl`，且无独立 `.trait.ct`（E02,E06,E09）。但按原复合判据，“方法帽而存在”不成立：`EmitOps` 在 HEAD 仅 5 个方法、`pub trait ExprOps` 不存在（E04,E15），`type_cap_report --json` 根本不报告 trait 行（E04），故不能复核“因宿主方法帽而保留”。B 只采用“单实现/内联/无 `.trait.ct`”这一事实基础，不把帽成因写进规范或卡。 |
| J-2 | 成立 | E01,E07,E08 | B 不改任何公共类型、单元名或 `import`：4 个类型名的 `import` 文件数为 3/7/11/9，全仓引用文件数为 46/60/73/65（`selfhost/ct-ast` 内 6/9/14/11），全部保持。A 对照：只改 trait 位置、不动类型/单元/导入，但需改 6 个源文件/12 行。 |
| J-3 | 成立 | claim E1-2；counter E1；verify E13 | 仅作 A 对照：4 个候选名 `InvariantChecker`/`BindingChecker`/`TraitInstanceParser`/`TrySuffixResolver` 在双方 E1 中均 0 命中，且无 `Ops`/`Core`/`Aux`/`Mgr` 后缀（E13 只对照了旧 `*Ops` 提案）。verify.json 因 `question.md` 未列候选名而把 J-3 记为 SKIP（limitations[0]），独立复核应在实施前补做；`SH-220` 的 ARCH 全局名单未定稿，A 的命名仍未终局。 |
| J-4 | 无法判定 | E01,E09,E10 | A 未实施：工作树无源码改动（E01），seed 重签两轮、`check-seed`、`check-all` 均未运行，且本 battle 禁止 `selfhost/**`/`bootstrap/**`/`test/**`。trait 名确已进入生成 C（E10），A 的代价至少为 6 个源文件/12 行 + 1 个测试文件/3 行 + seed（trait 专属口径 18 文件/107 行、通名口径 35 文件/160 行、MANIFEST 相关行 8 或 ≥18），不能预记为绿。 |
| J-5 | 成立 | E06,E09,E11,E12 | 按本判决 §3，例外可写成固定 4 对名单 + 三条生效条件 + 两条主要失效条件，并由白名单检查机械复核；现状 `docs/language-spec.md` §1 无此例外、`SH-219` 卡仍写“跟随 D-37”（E11,E12），所以这是 B 的实施内容，不把未落盘状态记为已完成。 |
| J-6 | 不成立 | E02,E06,E09,E11 | 折叠覆盖的前提成立：4 个 trait 均单实现且无 `.trait.ct`，impl 宿主不是同名 struct，折叠后名字交集可消失。但 J-6 的通过方式还要求窗口/卡面一致：SH-209 窗 01-19～23、D-37 设计窗 01-27～02-06、D-41“先晋升后折叠”、SH-219 卡 04-27～05-08 互相冲突；且折叠依赖 ctc 固有方法递归（counter E2 引 `StmtCore.type.ct:115-116`），HEAD 未具备。故 C 在 HEAD 不闭合。 |

## 2. 理由

### 2.1 B 的事实基础成立，且例外范围比原题更窄

- 4 个 trait 均恰有 1 个 impl（E02），均无独立 `<Name>.trait.ct`（E09）；impl 宿主分别为 `Emitter`、`ExprCallCheck`、`ExprOptionalHost`、`ExprTypesHost`，不是同名 struct（E03）。今天的双栖只是“同名标识符”，不是文件级同基名冲突。
- `docs/language-spec.md:226` 本来就允许单一实现 trait 留在宿主的 `.type.ct`；同基名互斥约束的是文件家族（`X.a.ct` 与 `X.b.ct`），本例外不触碰它。LANG-73 迁移已结束且未把这 4 个 trait 拆成 `.trait.ct`；B 也不创建任何 `.trait.ct`，因此与 LANG-73 规则不冲突。
- B 真正要豁免的不是文件规则，而是 `SH-219`/`SH-220` 拟议的 `trait 名 ∩ 类型名 = ∅` 命名门禁（counter E2 引 `issues/selfhost/sh220-trait-ops-naming.md:84,93`、`issues/selfhost/sh219-trait-type-name-collision.md:89`）。把这一点写清楚，例外就不会外溢到 loader、文件布局或 `.trait.ct` 晋升。
- **必须删除原 B 理由中的“方法帽拆出的小 trait”**：它在 HEAD 已不成立（E04/E15）。ARCH 已在 counter 中自行修订，本判决采纳修订后的三条事实条件。
- B 不是给“单实现 trait”永久发许可证：`docs/language-spec.md:2267-2268` 的 D-39 方向不变，折叠仍是删掉这 4 个 trait 的终态。B 只是在折叠前不让一个尚未落地的命名门禁误伤 4 个已知内联单实现 trait。

### 2.2 为什么不选 A

- A 的命名本身没有撞名（J-3 成立；不因撞名否决 A），且能立刻让 `trait∩type` 门禁变绿，并提前化解未来第二实现晋升时的同基名障碍。这是 A 的真实优点，应承认。
- 但 A 的 J-4 在本窗口不可核对：seed 重签、`check-seed`、`check-all` 都没跑，且本 battle 禁止触碰 `selfhost/**`/`bootstrap/**`/`test/**`；它至少是一次“6 源文件/12 行 + 3 测试行 + 18～35 个 seed 文件”的完整批次，不是“12 行”就能收口。
- A 的主要收益是避免一个尚未发生的 D-39 事件；4 个 trait 按 D-37 终究会被折叠删除，A 改出的新名字也会随之删除，折叠时同一批 trait 还要再经历一次 seed 变更。它不解决“单实现 trait 制度性债”，只提前付了一次改名费。
- 4 个候选名只证明“与 HEAD 现状不冲突”，`SH-220` 的 ARCH 全局名单仍可能占用同名；A 需要先拿到命名权威的定稿，再在可实现窗口重跑 J-4。
- 因此 A 是备用路线，不是本窗口的处置。若命名门禁被要求“落地即零例外”，再另开实现窗选择 A，并以本判决 J-3 的四个候选名（或 SH-220 定稿名）重做 J-4；不能把未验证的 A 直接判绿。

### 2.3 为什么不选 C

- C 的终态判断正确：D-37 折叠确实覆盖这 4 个单实现 trait（E02,E06,E09；`issues/selfhost/sh219-trait-type-name-collision.md:99,110`），折叠后名字交集自然消失。C 不是错的终点，本判决也不取消它。
- 但 C 以“本窗口等折叠”为处置时，J-6 的窗口/卡面一致性不成立：D-64 把 SH-209 提前到 01-19～23（E11），D-37 的设计窗是 01-27～02-06，D-41 写“先晋升后折叠”，而 `SH-219` 卡仍写 04-27～05-08（E11）；同一卡还在 D-64 被放进 12-23～01-16 的审计小卡窗（verify J-6）。因此“现在不改、不写例外，等 SH-209”既无法给出本审计窗的结论，也无法把卡的“后续”窗和 SH-209 实际窗对上。
- C 还依赖 HEAD 不具备的 ctc 固有方法递归（counter E2 引 `selfhost/ct-ast/grammar/StmtCore.type.ct:115-116`；`EmitInvariant` 的自递归见 claim E2 引 `EmitInvariant.type.ct:211`）。折叠可能晚于窗口，等待不是确定期限。
- “C 零例外”在当前门禁口径下也不成立：若 `trait∩type=∅` 门禁先落地，这 4 对仍会红，要么为它们开白名单（就是 B 的例外，只是没写成规范文本），要么门禁无法使用。C 是把选择推迟到门禁或折叠落地的那一刻，并没有消除选择。

### 2.4 唯一判决的落点

B 的可适用判据为 J-2、J-5（均成立），其前提“单实现/内联/无 `.trait.ct`”已被 E02/E06/E09 复核；J-1 的帽半句已过期并被 B 修订版剔除，不影响 B 的运作条件。A 卡在 J-4（无法判定），C 卡在 J-6（不成立），所以本窗口判 **B**。B 到期后自动回到 C 的终态（D-37），不需要第二次投票。

## 3. 实施边界（B）

### 3.1 例外恰好覆盖 4 对名字

| 对 | trait（声明位置） | 同名 struct（声明位置） | 唯一 impl（宿主） |
| --- | --- | --- | --- |
| 1 | `EmitInvariant` `selfhost/ct-ast/emit/EmitterCore.type.ct:135` | `EmitInvariant` `selfhost/ct-ast/emit/EmitInvariant.type.ct:144` | `Emitter`（`EmitInvariant.type.ct:149`） |
| 2 | `ExprBinding` `selfhost/ct-ast/grammar/ExprCore.type.ct:393` | `ExprBinding` `selfhost/ct-ast/grammar/ExprBinding.type.ct:118` | `ExprCallCheck`（`ExprCallCheck.type.ct:244`） |
| 3 | `ExprTraitInst` `selfhost/ct-ast/grammar/ExprCore.type.ct:290` | `ExprTraitInst` `selfhost/ct-ast/grammar/ExprTraitInst.type.ct:114` | `ExprOptionalHost`（`ExprOptional.type.ct:374`） |
| 4 | `ExprTry` `selfhost/ct-ast/grammar/ExprCore.type.ct:378` | `ExprTry` `selfhost/ct-ast/grammar/ExprTry.type.ct:114` | `ExprTypesHost`（`ExprTypes.h.ct:897`） |

只此四对，不扩张、不增补、不授权其他同名 trait/type。

### 3.2 生效条件与失效条件

生效条件（须同时为真，并在每次引用例外时复核）：

1. 该 trait 恰有 **1** 个 impl；
2. trait 声明内联在其宿主 `.type.ct` 中（不是独立 `.trait.ct`）；
3. 仓库中不存在同名 `<Name>.trait.ct`，且不存在同基名文件冲突；
4. 该对仍登记在 SH-219 卡中，且 SH-220 的命名名单未把这 4 个名字分配给新的 trait/type。

例外只豁免“trait 名 ∩ 类型名”的标识符交集；**不豁免** `X.trait.ct` 与 `X.type.ct` 的同基名互斥，**不改** loader/`ct_root_find`，**不创建** `.trait.ct`。

失效条件（任一命中，例外立即失效）：

1. **D-37 折叠落地**：4 个 trait 任一被折叠删除；全部删除后整段例外删掉。
2. **第二实现出现**（D-39 晋升）：不得以旧例外保留同名再建 `.trait.ct`；必须先改名或先折叠。
3. 出现 `impl` 数不等于 1、trait 不在内联位置、或出现 `<Name>.trait.ct` 等条件破坏。
4. SH-220 命名名单需要占用这些名字（说明它们是新的命名冲突，须重新裁定，不能沿用旧例外）。

### 3.3 规范/卡/ADR 要落什么

1. **`docs/language-spec.md` §1**（现文 221–228 附近，单实现 trait 可随宿主留在 `.type.ct` 的条文之后）：
   - 明文定义该限时例外：单一实现、内联 `.type.ct`、无同名 `.trait.ct` 的 trait 可与同名额 struct 共用标识符，直到 D-37 折叠落地或第二实现出现；
   - 写出“不改变同基名互斥、不改 loader、不据此创建 `.trait.ct`”；
   - 引用 SH-219 与 ADR；**不得使用“方法帽”作为理由**；
   - 明确清单之外仍按 `trait 名 ∩ 类型名 = ∅` 检查。
2. **`issues/selfhost/sh219-trait-type-name-collision.md`**：
   - 新增“处置（B：限时命名例外）”段，列 4 对名字、生效/失效条件、本判决与 ADR 链接；
   - 把“后续”段从旧窗 04-27～05-08 同步到当前 SH-209 窗（D-64：01-19～23）或明确引用当前 master schedule；指出 D-37 设计窗 01-27～02-06、D-41“先晋升后折叠”与实施窗仍需 ARCH 对齐；不得保留互相矛盾的窗口文本；
   - 记录 SH-218、SH-220 仍是独立后续。
3. **`issues/selfhost/sh220-trait-ops-naming.md`**：
   - 在拟议的 `trait∩type` 命名门禁（84/93 行）处写明这 4 对是唯一的条件白名单；4 个名字都不带 `Ops` 后缀，不属于 Ops 改名对象；
   - 全局命名名单不得把这 4 个名字分配给新 trait/type。
4. **`docs/decisions/D-<n>.md`**：由 EDITOR 按 §7.12 记录 B、证据、条件、失效触发、关联 battle；`battle.sh close` 以该 ADR 归档。

### 3.4 是否需要新增扫描门禁

需要**一条**，且只需这一条：把 SH-219/SH-220 拟议的 `trait 名 ∩ 类型名 = ∅` 命名门禁落成可执行检查（若现有命名检查已覆盖交集，则在该检查内加白名单；否则新增该门禁，不另起第二套）。

- 交集减去白名单必须为空；白名单恰为 §3.1 的 4 对，没有“再放宽”的开关。
- 每个白名单条目必须同时验证：`impl` 数恰为 1、trait 声明在 `.type.ct`、无 `<Name>.trait.ct`；任一不满足即红。
- 白名单条目对应的 trait/type 已不存在（例如折叠之后），也应报“陈旧白名单”红，强制清理；这是自动失效的执行方式。
- 门禁只读 `selfhost` 源码与命名清单，不检查/不改变 loader 行为。其测试与实现属于 SH-220/门禁的落地工作，不阻塞本判决的文本落盘；但在门禁落地前，B 的验收使用只读核对（`impl` 计数、`git ls-files '*.trait.ct'`、4 对名字存在且类型导入不变）。
- 门禁归属：ARCH 冻结白名单与失效条件；DEV/SH-220 实现；EDITOR 核对文本与门禁一致。不得先落一条无白名单的硬红门禁。

### 3.5 谁执行、不得做什么

- **ARCH**：规范 §1 例外条文、SH-220 白名单/门禁规则；确认不改 loader。
- **DEV**：SH-219 卡的处置段与窗口同步；门禁/测试若需落地，按 SH-220 的实现窗执行。
- **EDITOR**：ADR、`battle.sh close`、最终一致性核对。
- **本 battle 期间**只可写本目录的两个判决文件；不得改源码/卡/规范；实施的源码/文档改动由上述后续执行方在独立改动中完成。

### 3.6 seed/测试影响

B 本身：**源码 0 行、seed 0 重签、测试 0 行、`.trait.ct` 0 新增**。只有规范、卡、ADR（以及门禁落地时的工具/测试）文本变更；回退只需删除相应文本/白名单项。与 A 的对照见 §2.2。

## 4. 后续

1. 本判决落盘后，先由 ARCH 在规范 §1 与 SH-220 处写 §3.3 的文本，由 DEV 在 SH-219 卡写处置段；EDITOR 核对后写 ADR 并 close。未写规范/卡文本前，不得把 B 说成已生效。
2. 门禁落地时按 §3.4 加白名单与条件校验；验收命令至少覆盖：4 个 `impl` 计数均为 1、无 `<Name>.trait.ct`、交集除四对外为空、四个类型名和导入不变。若门禁不在本窗实施，B 不因此阻塞。
3. 每次以下事件触发复核：SH-209 折叠开始/落地、任一 trait 出现第二实现、SH-220 最终命名名单定稿。由 ARCH 监测、DEV 更新文本；命中失效条件立即删例外或改名/折叠。
4. ARCH 必须单独对齐 D-37 设计窗（01-27～02-06）、D-64 的 SH-209 窗（01-19～23）、D-41“先晋升后折叠”、SH-219 卡旧窗（04-27～05-08）以及 D-64 的审计小卡窗（12-23～01-16）。这是 SH-209 的排期修正，不影响 B 的命名例外生效，但不得以 B 掩盖窗口矛盾。
5. 折叠落地后：从规范 §1 删除例外段、从命名门禁删除 4 条白名单、在 SH-219 卡记录“已由 D-37 消除”，并关闭本 ADR；残留白名单应被门禁报红。
6. 若所有者要求“命名门禁零例外后才可运行”，按 §2.2 重开 A 的独立实现窗：采用 `InvariantChecker`/`BindingChecker`/`TraitInstanceParser`/`TrySuffixResolver`（须先与 SH-220 最终名单核对），执行 6 源文件/12 行改动、测试 3 行、seed 重签与 `check-seed` 两轮，并重新验证 J-4；不能沿用本判决的 B 白名单。
7. 本判决不关闭 SH-218、SH-220；B 的到期和折叠落地也不自动关闭它们。

## 5. 证据索引

- 单实现与 trait 普查：E02、E06；无 `.trait.ct`：E09。
- 方法帽已过期/工具不报 trait：E04、E14、E15。
- 类型名与导入面：E07、E08。
- trait 名进入 seed 符号：E10。
- 窗口与卡面冲突：E11；规范目前无此例外：E12。
- A 候选名的现状冲突检查：claim E1-2、counter E1（verify.json 的 J-3 为 SKIP，独立复核待实施前补做）。

附记：`question.md` 的 J-3 通过方式里 `\\|` 未按 Markdown 表格转义，`battle.sh verdict` 生成的该行为断裂行；本判决矩阵已按原意补全，未修改 `question.md`。
