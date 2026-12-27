# battle/sh192-reserved-ids 判决（EDITOR）

| 项 | 值 |
| --- | --- |
| 日期 | 2026-12-28 |
| 基线 HEAD | `bdf4a8db0` |
| 触发 | B-5（用户显式 `battle: sh192-reserved-ids`） |
| 席位 | proposer=DEV；opposition=REV；evidence=VERIFY；judge=EDITOR |
| 对方案 A | **`rejected`**：按 `claim.md` 现文本，J-1…J-4 均不成立（HEAD 生成 C 中 `__ct_*` 标识符为 0，A 的计数前提消失；且目标 `ct_int_*` 不消除 181 个 `__*_vptr`） |
| 对方案 B | **不采**：B 的“内部非 ABI 生成名”迁移集为空；窄 B 只改 Ct 源内置拼写，对生成 C 的 C99 保留名收益为 0，且 SH-132 已明确暂留该边界 |
| 本轮处置 | **C（最小修订 C′）**：本轮不实施 `__ct_*` 迁移；先修正 SH-192 卡面计量、拆分残留项、登记 spec/D-064 漂移；任何发射名/保留前缀契约变更须先有新的 accepted D-<n> |
| 实施 / 窗口 | 本轮无源码实施；`__ct_*` 清理不占 D-64 窗口 **01-19～01-23**（该窗留给 D-112 前置声明实施）；任何后续清理 owner=DEV，另排窗口 |
| 生效范围 | 仅 SH-192 的 `__ct_*` / 生成 C 保留标识符切片与卡面登记；不改 spec、D-064/D-031/D-002、ABI、seed、源码、测试 |
| 本席写入 | 仅 `battle/sh192-reserved-ids/verdict.md`；未改 claim/counter/verify、源码、卡、主规范 |

判决: rejected（主张 A）；本轮处置 C（最小修订 C′）

> 本判决**不是**新的 accepted 决策，不修改 D-064/D-031/D-002，也不授权修改语言保留前缀、
> 规范发射名承诺、ABI、seed 或 `--emit-c` 产物。涉及这些面的实施必须先取得新的 accepted
> D-<n>（§7.12.1 的追加注记 + `superseded-by`，或新 D-<n>）；不得以本判决或 SH-192 卡
> 单独充当授权。规范 §7.9 的判决结论为：**主张 A `rejected`；本轮处置 C**。

## 0 事实基线：本席采纳证据席的三项事实

证据席 `verify.json` 的 J-1/J-2（及 J-3 的 ABI 面）复现了本案最关键的三项事实；本席独立
重跑后全部采纳，并把计量口径钉死如下：

1. **HEAD 生成 C 中以 `__ct_` 开头的 C 标识符为 0。**
   seed `bootstrap/`（128 `.c` + 130 `.h`，258 文件）中词首 `__ct_` 共 **26** 次，全部位于
   字符串字面量（编译器保留前缀诊断、legacy 别名比较；`BuildChecks.c:547`、
   `EmitWriters.c:4839-4859`、`Symbols.c:488`、`EmitterCore.c:61` 等），排除引号行后为 0。
   `__ct_` **子串** 146 次（13 个文件），其中 120 次是 `Vec_...__ct__...` 这类 mangle 内部
   标记，标识符不以 `__` 开头，不是 C99 保留标识符。
2. **卡面 1,834 是历史子串计数，不是 HEAD 的标识符数。**
   v1.7.11 seed 的 `__ct_` 子串为 **1,860**，词首命中 **26** 次（同样是字面量）；
   `1,860 − 26 = 1,834`，与卡面“本地实测 1,834（报告基线 1,860）”精确吻合。卡的错误在于
   把这个历史**子串**数字写成 HEAD 的“`__ct_*` 保留标识符”数量。
3. **真正剩下的 C99 保留名不是 `__ct_*`。**
   seed 词法级扫描（去注释/字符串）得 `__` 标识符 **6,709 次 / 185 个不同名**，其中：
   - **181 个不同的 `__*_vptr`**（7,495 次）是生成 C 的结构体成员名
     （如 `.__symbols_structops_vptr`、`.__emit_emitexprops_vptr`），双下划线在
     C99 §7.1.3 下**任何用途**都保留；
   - `__attribute__` **924** 次（token 化；原文 grep 1,157 次，含注释/字符串）是 GNU 扩展
     token，SH-192 另有“非标准 attribute”条目；
   - 另有文件作用域单下划线名（当前发射的 `_ct_init`、`_ct_cl_tramp_*`、`_ct_cl_env_*`）；
     C99 §7.1.3 的“文件作用域所有 `_` 开头保留”同样适用，故改到 `_ct_*` 也不是清理。
   - 反证席的 7,607 与证据席的 6,709 是 raw grep 与 token 化口径不同，结论都成立：
     **`__ct_*` 之外的保留名仍在数千量级（6,709–7,607，视口径）。**

本席独立复核的 HEAD 侧结果：

| 计量（HEAD `bdf4a8db0`） | 命令/口径 | 实测 |
| --- | --- | --- |
| seed `__ct_` 子串 | `grep -rho '__ct_' bootstrap/` | 146（13 文件） |
| seed 词首 `__ct_` | `grep -rhoE '(^|[^A-Za-z0-9_])__ct_[A-Za-z0-9_]*' bootstrap/` | 26（全在字面量；非字面量行 0） |
| token 化 `__` | 258 文件去注释/字符串后扫标识符 | 6,709 次 / 185 不同；`__ct_` 0（1 个字符串内扫描伪影，`LowerExpr.c:1769`） |
| `__*_vptr` | `grep -rhoE '__[A-Za-z0-9_]+_vptr' bootstrap/` | 181 个不同名 / 7,495 次 |
| `__attribute__` | token 化 / 原文 | 924 / 1,157 |
| `_ct_*` | token 化 | 约 2,820 次（含块作用域 `_ct_tmp` 与文件作用域 `_ct_init`/`_ct_cl_*`） |
| v1.7.11 seed `__ct_` | `git grep -o '__ct_' v1.7.11 -- bootstrap` | 1,860 子串 / 26 词首 |
| ABI | `test/modules/p39_lib/lib.expected.abi.h`、`expected.internal` | 3 个导出 `ct_add`/`ct_name`/`ct_point_x`，`ABI_HASH 0x9a138d92`；0 处 `__ct_` |
| 文档/决策 | `grep -c '__ct_'` | spec 中文 46 / 英文 49；D-031 2；D-064 2 |
| 发射名现状 | 发射器源码 | `_ct_tmp`（`selfhost/ct-ast/lir/LModule.type.ct:535`）、`_ct_init`/`_ct_i`（`selfhost/ct-ast/emit/DeclWriter.type.ct:1072-1074`）、`_ct_cl_tramp_*`/`_ct_cl_env_*`（`selfhost/ct-ast/emit/DeclWriter.type.ct:2220-2246`） |

**必须同时记住的既有边界**：SH-132 卡（状态 `verified`）记录 CQ-12 在生成物侧完成
（`__ct_*` 0，`check-ast.sh`/`sh132_cleanup.sh` 的 CQ-12 门禁），并明确“`lib/core` 源级
`__ct_elem_*`/`__ct_Box_*` 标记暂保留（冻结 seed 的自举兼容层），它们不出现在生成 C；
生成物侧的 `__ct_*` 为 0”（`issues/selfhost/sh132-emitter-cleanup.md:55,84-85,117-118`；
门禁见 `test/ast/sh132_cleanup.sh:163-180`）。**A 不是补齐 SH-132 CQ-12 的未完成项：
生成物侧早已收敛，A 要动的是 SH-132 明确暂留的源级标记和语言保留前缀。**

## 1 判据 × 证据（逐条二元判定）

| 判据 | A | B | C（本轮处置） | 判定依据 |
| --- | --- | --- | --- | --- |
| J-1 真实数量/分布可复现，区分内部与 ABI | **不成立**：作为“需迁移的 `__ct_*` 标识符”前提为 0；计量虽可复现，结论与 A 相反 | **不成立**：“内部非 ABI 生成名”迁移集为空 | **成立**：按修正后的计量登记 | 证据席 J-1；claim E1.1–E1.5；counter E1.1–E1.5；本席复核 |
| J-2 是否真正消除 C99 保留标识符、还剩哪些 `__` 名 | **不成立**：0 个 `__ct_*` 可迁；181 个 `__*_vptr`、`__attribute__`、文件作用域 `_ct_*` 仍在；`_ct_` 目标仍保留 | **不成立**：同 A，且 B 的例外集合无对象 | **成立（只登记，不宣称消除）** | 证据席 J-2；claim E1.5；counter E1.4；本席 token 扫描 |
| J-3 ABI/决策/用户兼容 | **不成立**：ABI 不变，但语言保留前缀、诊断与 5 个负例、R10/p30 门禁及 D-064/spec 承诺是可见契约；须新 accepted D，A 的“无需新 ADR”错误 | **不成立/不采**：ABI 例外无对象；窄 B 不改 ABI，但无生成 C 收益 | **成立**：C 不改 ABI/契约；不产生新的 accepted 承诺 | 证据席 J-3；D-064:45,98；D-112:13-14；§7.12.1 |
| J-4 成本/窗口/owner/新决策 | **不成立**：低估 spec 95 处 + 新 D + seed 重签；且 A 需新 D | **不成立**：B 迁移集空；窄 B 无收益且 SH-132 已暂留 | **成立**：0 代码 + 登记；owner/window/条件明确 | 证据席 J-4；本席复核 |

**总体**：主张 A 不满足全部判据，按 §7.9 判 `rejected`；B 作为路线无可迁移对象，不采；
本轮采 C（最小修订 C′）。claim 自己的 J-2 自评写“部分成立”，而 §7.9 要求主张席方案满足
**全部**判据——这已足以否定 A，不能以“部分成立 + 重新命名争点”转成 upheld。

### 1.1 J-1：可复现的是计量，不是 A 的前提

- 两边与证据席的 E1 命令在 HEAD 上均能复现；差异只在口径（子串 / 词首 / token 化），
  本席复核数值一致。证据席未重建 HEAD seed 二进制、未跑实机生成探针，属于已声明的未测面
  （见 §4），不改变静态 seed 与发射器文本的事实。
- A 的 E1.2 正确解释了 1,834 的来源；A 的 E1.5 也承认以 `__ct_` 开头的生成标识符为 0。
  因此 A 的 J-1 前提已经由 A 自己否掉。A 随后把争点改成“命名族收敛 / 消除三套前缀并存”，
  这是**新争点**：它不能用 J-1 的“可复现”判据代替 J-1 的“真实数量”结论，也不能用
  “SH-132 CQ-12 未完成”来论证（SH-132 记录相反，见 §0 末段）。
- 反证席 F-2 说“1,834 按任何合理口径都不能复现”**过强**：按 v1.7.11 子串并扣除 26 个
  词首字面量命中即可精确复现 1,834。正确的登记是“口径错误、锚点过期”，不是“数字无来源”。
- B 的“迁移内部非 ABI 生成名”在本 HEAD 上没有对象：生成 C 已无 `__ct_` 标识符，证据席 J-1
  也如此复现。

### 1.2 J-2：A/B 都不能消除保留标识符（C 必须如实承认）

- A 选 `ct_int_*` 的一个优点是避开前导下划线；但它**不改变**以下事实：HEAD 生成 C 已有
  0 个 `__ct_*` 标识符，A 的“修复 C99 违规”收益为 0；181 个 `__*_vptr`（成员名）与
  `__attribute__` 完全不在 A 的范围；当前发射的文件作用域 `_ct_init`、`_ct_cl_tramp_*`、
  `_ct_cl_env_*` 亦为保留名。若 A 扩到这些名字，范围就超出本卡 `__ct_*` 切片，需要新的
  决策与代价评估，不能在 A 内静默扩围（claim §6 也已承认这一点）。
- A 若选 `_ct_*` 更不成立：文件作用域 `_` 开头在 C99 §7.1.3 下仍保留；counter 的 F-4
  证据（`DeclWriter.type.ct:1072` 等）成立。
- 因此 J-2 的答案是：A/B 都不消除；C 登记“未消除”，并列出真实残留
  （181 `__*_vptr` + `__attribute__` + 文件作用域 `_ct_*` + spec/D-064 文本漂移）。
  C **不宣称** C99 合规，也不关闭 SH-192 的保留标识符条目。

### 1.3 J-3：ABI 不是问题；语言可见契约与 accepted D 才是问题

- **ABI 面两边一致**：`.abi.h` 仅 `ct_add`/`ct_name`/`ct_point_x`，`ABI_HASH 0x9a138d92`，
  `expected.internal` 全是 `ct_*`；A/B 的“ABI 例外”都没有对象。A 不新增/删除导出符号
  这一点可信。
- **但 A 不是“纯内部 hygiene”**：
  1. `__ct_` 是语言层保留前缀（`selfhost/ct-ast/grammar/ParseSupport.h.ct:1014-1015`；
     `Symbols.type.ct:1779/1841/2040`；`CNameOps.reserved_name` 只查 `__ct_`，
     `Symbols.type.ct:3202-3205`），并有 5 个负例与门禁
     （`reserved_global_name.ct`、`reserved_fn_name.ct`、`reserved_type_name.ct`、
     `reserved_field_name.ct`、`into_recv_reserved.ct`；R10/p30 在
     `selfhost/check-ast.sh:6266-6272,9843-9846`）。改保留前缀是用户可见变更，且 A 新增
     `ct_int_` 保留会使用户原本合法的 `ct_int_*` 名字变非法（本仓 live 面扫描为 0，但外部
     用户未测，不能宣称“不使任何原先合法的程序变非法”）。
  2. A 的 E5 说“`__ct_*` 用户标识符仍因通用 C 保留规则被拒（不再依赖专用分支）”与代码不符：
     `ParseSupport.h.ct:1016-1025` 对通用 `__`/`_大写` 名只发 **warning**
     （`declaration name ... is reserved for the C implementation`），硬错误来自
     `:1014` 的专用 `__ct_` 分支。若只把该分支改成 `ct_int_`，`__ct_*` 用户声明会变成
     仅告警，5 个负例与 R10/p30 会按现有期望失败。A 要么保留 `__ct_` 的显式硬拒绝，要么
     明确接受行为 laxing；两者都不是“顺手项”，需要新决策与负例重钉。
  3. **accepted 决策**：D-064:45,98 明文要求 `T * __ct_tmpN`，语言规范
     `docs/language-spec.md:533,541-543,550,619,622,909` 仍写 `__ct_tmpN`/`__ct_i`/
     `__ct_init`/`__ct_cl_*`；而当前发射器发 `_ct_tmp`/`_ct_i`/`_ct_init`/`_ct_cl_*`。
     A 的“同步 D-002/D-031/D-064 引用”如果只是改文本，违反 §7.12.1 A-1…A-3（结论四段
     只读，只能追加注记并指向新 `superseded-by` D）；如果是重新承诺发射名，则是新的
     accepted 决策。D-112:13-14 的先例明确：触及 accepted 决策/发射契约须先有新 accepted
     D-<n>。D-064 的签收层含 USER（`docs/decisions/D-064.md` 文件头），替代承诺还要按该
     签收层办理。
- 结论：A 对 J-3 不成立（ABI 无变更不等于契约无变更）；B 窄形式虽不动语言前缀，但仍需
  决定是否解除 SH-132 的源级内置名暂留，且不解决 C99；C 不需改任何契约，成立。

### 1.4 J-4：成本、窗口与决策层级

| 路线 | 最低 live 规模（不含历史记录） | 门槛 / 回退 | 结论 |
| --- | --- | --- | --- |
| A 全量 | 约 **59 文件 / 426 处**：spec 中英 95、D-064/D-031 4（D-002 只作历史注记，不逐字改写）、selfhost 11 文件/39、lib 5/51、test 23/85、seed 13/146、examples 2/2；另 seed 258 文件两轮重签、5 个负例、R10/p30、sh132 CQ-12、check-seed/check-all 19 gates/p88/census/p39/goldens | 需**新 accepted D**（语言前缀/发射名）+ D-064 追加注记；回退须 revert + 重生成 seed；一旦新 D 已 accepted，回退还要再出取代记录（A-1） | 不成立 / 不采 |
| B 窄（只改 Ct 源内置拼写） | lib 5/51 + `EmitWriters.h.ct:4974-4998` 6 个比较串 + seed 13/146；**生成 C 0 变化** | 需两轮自举；SH-132:117-118 已明确为冻结 seed 兼容层暂留，无红证要求现在解除 | 不采 |
| C（本轮登记） | **0 源码 / 0 seed / 0 门禁改动**；卡面修正 + 本判决 + 登记所需的 D/后续决策 | 无回退面 | 采（C′） |

- 全仓口径下 docs 为 99 文件/869（其中 spec 95）、issues 30/139、battle 182（含本场）；
  但历史 review/battle/issue 记录不是 A 应逐字改写的面，不能把“全仓 1,514 处”都算作
  A 的实现义务；即便如此，A 的 E4“15–17 文件/80–120 行”仍漏掉 spec 95 处、新 D 与
  seed 全量重签，故 E4 不完整。
- 窗口：SH-192 卡 `:9` 的 **01-19～01-23**（D-64 2026-12-22 USER 提前）按卡面与 D-112
  安排给前置声明 A 的实施（`issues/selfhost/sh192-codegen-hygiene-backlog.md:154`，owner=DEV）。
  本案 C 不实施，**不得把本案的零收益清理塞进该窗口**；若未来有新 D，后续清理仍由 DEV
  在另排窗口执行。
- **是否需新 accepted D**：见 §2。简要结论：卡面事实更正**不需要**新 D；但**解决
  spec/D-064 的 `__ct_tmp` 漂移**、或任何未来 A 型实现，**需要**新 accepted D
  （并可能分两层：本庭 C 结论的记录 D，与发射名契约的取代 D）。A 的“无需新 ADR”不成立。
- claim §5 退让的“A 最小化版本”（只改 lib 内置名 + EmitWriters 别名 + seed，不动保留
  前缀与负例）实质就是 §1.4 的窄 B：它对生成 C 的 C99 保留名收益为 0，且与 SH-132
  明确暂留源级标记的决定冲突，本席同样不采；若将来要做，应作为独立命名一致性小切片，
  不能借本案的 J-1/J-2 指标通过。

## 2 SH-192 卡与 spec/decision 的 `__ct_tmp` 漂移：怎么登记、要不要新 D

### 2.1 漂移是什么（与本庭争点不同）

- 当前发射器：`_ct_tmp`（`selfhost/ct-ast/lir/LModule.type.ct:535`）、`_ct_init`/`_ct_i`
  （`DeclWriter.type.ct:1072-1074`）、`_ct_cl_tramp_*`/`_ct_cl_env_*`
  （`DeclWriter.type.ct:2220-2246`）。
- 文档/决策：`docs/language-spec.md:533,541-543,550,619,622,909` 仍写
  `__ct_tmpN`/`__ct_i`/`__ct_init`/`__ct_cl_tramp_0`/`__ct_cl_env_0`；
  `docs/decisions/D-064.md:45,98` 仍以 `__ct_tmpN` 为验收要求。
- 这不是 A 造成的，也不是本庭要现在“修 C 违规”：SH-132 CQ-12（2026-12-03，`verified`）
  已将生成内部名统一为 `_ct_*`，规范/D-064 未同步；D-031:47,89 的“无 `__ct_*` 临时”
  是缺席断言（当前仍成立，因为实际发射 `_ct_tmp`）；D-002 的 `__ct_init` 是历史证据，
  不应改写。
- 因此卡面要修两类不同错误：①1,834 是历史**子串**而非 HEAD 标识符（§0）；②spec/D-064
  的**发射名承诺**与实现漂移（本节）。

### 2.2 登记与决策层级

1. **卡面登记（不需要新 accepted D）**：由 SH-192 owner（DEV）在卡上更正 `:17-18` 的计量、
   拆分“已完成/规则/真保留名/规范漂移”条目、保留 `open` 与 P3；EDITOR/REQ 复核。
   建议原文见 §3。卡不是契约，改卡不产生 D。
2. **本庭结论的记录（T6，通常需要新的 accepted D）**：按 7.12 的形式由 REQ/EDITOR 记一份
   D-<n>（与 D-111 记录 VLA 判 B 的先例同类），写明：C 结论、生成 C 0 标识符、1,834 口径、
   SH-132 已完成部分、残项拆分、未来契约变更须新 D。该 D **不修改** D-064/D-031/D-002。
3. **发射名契约的取代（需要独立的新 accepted D，本庭不产生）**：若要把规范/D-064 改为
   当前 `_ct_*` 或改到更干净的 `ct_int_*`，必须新立 D-<m>，因为 D-064 是 accepted 且把
   `__ct_tmpN` 写进验收。按 §7.12.1 A-1…A-3：
   - 不得原地改 D-064 的 verdict/criteria/rationale/invalidation；
   - 在 D-064 末尾追加 `## 追加注记`：`superseded-by: D-<m>`、`date`、`what-changed`；
   - D-064 的签收层含 USER，替代承诺须走该签收层；D-031/D-002 不因本项改写；
   - spec 中英 95 处与发射器/seed/goldens 在同一批次对齐（若只改文档而不改实现，也需要
     新 D 明确选当前 `_ct_*` 为规范拼写）。
   本席建议该 D 的 scope 覆盖“文件作用域生成名 + `__*_vptr` 成员名”的 C99 命名方案，
   而不是只处理 `__ct_tmp` 一个名字，否则会重复迁移；但这是**下一份 D/battle 的 scope**，
   不是本庭的授权，也不得借此在本轮实施。
4. **哪些不是新 D 能做的事**：本判决不能替代上述 D；SH-192 卡也不能。任何把发射名或
   规范拼写改成新方案的提交，若没有 D-<m>，按 D-112 先例属越权。

### 2.3 本轮实施与窗口

- **本轮不实施**（C′）：不改 `selfhost/**`、`lib/**`、`test/**`、`docs/**`、`issues/**`
  或 seed（本庭禁止触碰路径本来就排除这些；本席只写本文件）。
- **owner**：卡面登记 = SH-192 owner（DEV）+ EDITOR/REQ 复核；本庭记录 D = REQ 起草 /
  EDITOR 签收；未来命名 D = REQ 起草，EDITOR + D-064 签收层（USER）签收，REVIEW 复核；
  任何实现 = DEV，另排窗口。
- **窗口**：01-19～01-23 留给 D-112 前置声明实施；本项不占窗。若 01-19～01-23 结束时
  仍无新的命名 D，SH-192 的 `__ct_*`/保留名条目保持 open 与现有登记，不自动关闭，也不得
  以“窗口已过”为由删除。
- **成本（C）**：0 源码/测试/seed/门禁改动；一次卡面记录 + 本判决 + 一份 D 记录（若 T6
  采用）；回退仅需撤回卡面记录（不影响代码）。相对 A 的约 59 文件/426 处 live 规模 +
  seed 重签 + 新 D，C 是本轮唯一与现有 accepted 契约相容的最低成本处置。

### 2.4 重开 / 失效条件

任一成立即须重开本切片或由 EDITOR 新裁：

1. **新 accepted D-<m>** 授权生成 C 命名方案（含 `__ct_tmp` 规范对齐、`_ct_` 文件作用域名、
   `__*_vptr` 成员名或语言保留前缀），并给出目标拼写、签收层与回退；届时按该 D 重开，
   不沿用本判决。
2. **新的发射路径证据**：单文件/`--emit-c`、`--ir=off`、LIR 路径或任一生成的 C 出现词首
   `__ct_` 标识符（本案证据席的 F-9 / 反证 P-5 未测，本席也不冒充已测）；这会局部恢复 A
   的 J-1 前提，须按新路径重算并另裁。
3. **C99 严格门禁/平台要求落地**：若 CI 新增 `-std=c99 -pedantic-errors`、非 GNU 编译器
   必选路径，或用户要求“生成 C 无 C99 保留标识符”，使 181 `__*_vptr`、`__attribute__`、
   文件作用域 `_ct_*` 成为真实红灯，则本项优先级由 P3 上升，必须走新的 D/battle（不能
   只迁 `__ct_*`）。
4. **SH-132 的自举兼容边界解除**：当冻结 seed 不再需要 `__ct_elem_*`/`__ct_Box_*` 源级
   拼写时，可另立小切片评估窄 B；它仍不带来 C99 收益，只作为命名一致性清理。
5. **用户/所有者明确指令**，或发现 `ct_int_*`/新目标拼写被外部代码大量占用，或
   `__ct_*` 前缀不再作为语言保留前缀；按新指令另裁。
6. 若决定把 vtable `__*_vptr` 与 `__ct_*` 同批改名（claim §6 已把它列为不可静默扩的
   风险），本庭的 C 结论失效，须按新范围重开并重算成本。

在上述任一条出现前，C′ 持续有效：SH-192 保持 open、P3、无源码实施；不得把本项报告为
“已消除 `__ct_*`”或“C99 合规已达成”。

## 3 C′ 执行合同（建议写入 SH-192 卡的原文；本席未改卡）

> **`__ct_*` 保留标识符切片（2026-12-28，battle `sh192-reserved-ids` 判 C）**
>
> 本切片按 C 路线：本轮不改源码/测试/seed/规范/决策；SH-192 保持 **open**、P3。
>
> - **事实修正（HEAD `bdf4a8db0`）**：seed 生成 C 中以 `__ct_` 开头的 C 标识符为 **0**；
>   词首 `__ct_` 的 26 次全部是字符串字面量（诊断/legacy 别名比较），`__ct_` 子串 146
>   （13 文件）。卡面 `:17-18` 的 1,834 是 v1.7.11 子串 1,860 扣除 26 个词首字面量后的
>   历史计数，不是 HEAD 标识符数；今后不得作为 `__ct_*` 标识符基线引用。
> - **已完成**：SH-132 CQ-12 已把生成内部名收敛为 `_ct_*`，门禁保证生成 C 的 `__ct_*` = 0
>   （`test/ast/sh132_cleanup.sh:163-180`）；`lib/core` 源级 `__ct_elem_*`/`__ct_Box_*`
>   是 SH-132 明确暂留的冻结 seed 自举兼容层，不出现在生成 C
>   （`issues/selfhost/sh132-emitter-cleanup.md:117-118`）。
> - **残项拆分（均不得从卡面删除）**：
>   1. **规范/D-064 漂移**：spec 中英 46/49 处、D-031 2、D-064 2 仍写 `__ct_tmpN`/
>      `__ct_i`/`__ct_init`/`__ct_cl_*`，实现发 `_ct_*`；登记为“需新 accepted D”，
>      不得以本卡或本案判决直接改 D-064/规范；
>   2. **语言保留前缀**：`__ct_` 诊断、5 个 `reserved_*`/`into_recv_reserved` 负例、
>      R10/p30 门禁保持现状；
>   3. **真正的 C99 保留名**：181 个 `__*_vptr` 成员名（7,495 次）、文件作用域
>      `_ct_init`/`_ct_cl_tramp_*`/`_ct_cl_env_*`、`__attribute__`（另有 attribute 条目）
>      → 另立条目/battle；不在 `__ct_*` 切片内静默处理；
>   4. **Ct 源内置拼写**：SH-132 已暂留，另议。
> - **本轮结论**：A 不成立、B 迁移集为空、C 采；不占 D-64 窗口 01-19～01-23。
> - **owner**：卡面记录 SH-192 owner（DEV）落盘，EDITOR/REQ 复核；T6 记录 D 与后续命名
>   D 按 §2.3；链接 `battle/sh192-reserved-ids/verdict.md`。

**编辑边界**：

- 卡面 `:6` 的 P3、`:7` 的 open、`:17-18` 的旧描述都保留原文并在其后加上述修正注记，
  不得删除旧计数或把卡关闭。
- 不把 SH-192 的其余切片（前置声明、attribute、CT_ROR、VLA、pass-3）纳入本项。
- 不在本项中改 `docs/language-spec*.md`、`docs/decisions/D-064.md`、`.abi.h`、
  `ct_runtime.*`、seed 或任何 gate；这些须按 §2.2 的新 D 单独做。

## 4 证据与程序的复核（不改写他人产物）

- **证据席事实采纳**：§0 的三项事实与本席重跑一致；verify 的 J-1 明确 0 标识符、1,834
  为 1860−26 子串、J-2 明确 181 个 `__*_vptr` 与 `__attribute__` 残留，均被本判决正面
  采用，不做淡化。
- **claim 的事实/程序问题**：
  1. claim E2 引 `issues/selfhost/sh132-emitter-cleanup.md:21` 的 CQ-12 需求并推断
     “收敛尚未完成”，与同卡 `:55,84-85,117-118` 的 `verified` 结论相反；
     真正未落地的是 `const self`（`:113-116`）与暂留的源级标记，不是生成 C 的 `__ct_*`。
  2. claim E5 的“`__ct_*` 仍会被通用 C 保留规则拒绝”与 `ParseSupport.h.ct:1016-1025` 的
     告警实现不符（见 §1.3）。
  3. claim E4 未计 spec 95 处与新 accepted D；其“无需新 ADR”与 D-064/D-112 先例冲突。
- **counter 的事实/过头处**：
  1. F-2“1,834 不能按任何合理口径复现”过强；正确为 v1.7.11 的 1,860−26。
  2. counter 的 F-9/P-5 等未测面在 counter 自己也已声明（未重跑单文件/其他发射形态）；
     本判决只采其已复现部分；其 F-1/F-3/F-4/F-6/F-7 的核心事实与证据席一致。
  3. counter 自报约 36 次工具调用，超过 §7.11 的 30 次默认预算。本席记为程序偏差；
     本判决不依赖超出部分的新事实（关键事实双方一致且证据席独立复现），故不再开第四轮、
     不升级用户。后续席次应严格执行预算。
- **E5 对象**：claim 与 counter 的 E5 引用的是 `question.md` 的方案原文而不是对方
  `claim.md`/`counter.md` 原文（先后写入的时间差）；实质 steelman 均存在，本席按双方
  实际最强论点复核，不以此否定任何一方。
- **未验证面（不冒充）**：证据席未重建 HEAD seed 二进制、未跑单文件/`--emit-c`/`--ir`
  实机探针、未重跑 p39 `--lib`/ABI_HASH 与 check-all；本席的结论基于 committed seed +
  发射器源码 + accepted 契约文本。上述未测面已列入 §2.4 重开条件。
- **本席独立命令**（摘要）：`grep`/`python` 词法扫描 HEAD seed 得 146/26/0、6,709/185
  dunder、181/7,495 `__*_vptr`、924 `__attribute__`（token）；`git grep` v1.7.11 得
  1,860 子串 / 26 词首；`grep -c '__ct_'` 得 spec 46/49、D-031 2、D-064 2；核对
  `_ct_tmp`/`_ct_init`/`_ct_i`/`_ct_cl_*` 发射点与 `check-ast.sh` 的 R10/p30 门禁。

## 5 生效范围

**生效范围**：仅 `battle/sh192-reserved-ids` 的 J-1…J-4 判决、SH-192 卡的
`__ct_*`/生成 C 保留标识符切片登记，以及本判决明确写出的重开条件。范围外不得引用本判决；
不得据本判决改 `docs/language-spec*.md`、`docs/decisions/D-064.md`、`D-031`、`D-002`、
ABI、seed、`selfhost/**`、`test/**`、`issues/**` 或任何门禁（登记动作按 §3 由 owner 执行）。

**结论**：主张 A `rejected`；B 不采；本轮采 C（最小修订 C′），即“本轮不实施，先修正计量、
拆分残留、登记规范/决策漂移；发射名或语言前缀的任何改变须先有新 accepted D-<n>”。

## 6 归档前置（非实体判决）

- **verify.json schema 与当前裁判校验不匹配**：按 `tools/check-battle.py:251-275`，T4 要求
  顶层 `environment`、`evidence`（含 id/command/output/exit/reproduced）与 `checks`
  （有 `verdict.md` 时非空）。当前 `verify.json` 只有 `J-1`…`J-4` 分段与 `submissions`；
  顶层 `evidence` 缺失、顶层 `checks` 缺失。本席按权限未改证据席产物，需证据席在归档前
  补/重发（不改变本判决对 J-1…J-4 的判定）。
- **verify.json 的 sides_filed 过期**：`submissions`/`overall` 写“claim.md/counter.md 是
  seat stubs、no E1-E5”，与磁盘上已完成的两份文件不符。时间戳显示 counter 00:44:28、
  verify 00:45:47、claim 00:45:52（verify 生成早于 claim 落盘，可能也早于 counter 被发现）。
  本判决基于两份实际文件；证据席应重发或追加注记，使 verify 引用真实 claim/counter。
- **E5 顺序与预算**：见 §4；不影响判决，但应在归档记录中保留。
- `bash tools/battle.sh check sh192-reserved-ids` 当前会因缺顶层 `evidence`/`checks` 无法通过；
  `tools/battle.sh close` 要求 check 与 verdict 同时成立。需证据席/调度方处理后才能归档。
- 本席未 commit/push；未改 `claim.md`、`counter.md`、`verify.json`、源码、卡、主规范。
