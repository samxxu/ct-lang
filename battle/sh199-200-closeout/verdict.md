---
id: sh199-200-closeout
head: cb18cb971
round: 1
verdict: rejected
---

# battle/sh199-200-closeout 裁决（EDITOR）

- 争点：SH-199/200 能否**仅凭 D-64 ⑧「账面收口」**直接翻 `verified`（方案 A），还是必须先补
  独立 PATCH 与 SH-200 `fail_at=60/43` OOM 注入证据（方案 B）。
- 本席结论：**方案 A 不成立（`rejected`）；采方案 B 的收口前提**。两卡在补出「独立 PATCH 版本动作
  或同等级明示书面豁免」以及「SH-200 `fail_at=60/43` 注入实跑原始输出」之前保持 `open`，不得翻
  `verified`。不属于 §7.10 的 `undecidable`，无需 C 方案或 open-question。
- 本席只判成立与否，不投票、不代拟版本号；只写本 `verdict.md` 与 `verdict.matrix.md`，未改源码、
  卡、主规范、台账或门禁。

## 0 席位与证据质量

- 依据：`claim.md`（REQ，方案 A）、`counter.md`（REV，方案 B）、`verify.json`（证据席只读复跑）
  与 `question.md` 的 J-1…J-4。证据席已复现双方 E1/E2 的关键文本与版本事实；OOM 注入类
  **显式记 skip，未默绿**（`verify.json.skips`）。
- 本席对判决所倚事实作了只读复核（`task-dispatch-2026-12-13.md:61`、`master-schedule.md:134`、
  两卡验收段与复核段、`check-ledger.md:27-28`、`ai-coding-workflow.md` §5.4、V-3/V-5、D-48、
  D-81 原文），与 `verify.json` 一致。
- 证据充分性：双方 E1–E5 均在场且关键锚点可复现；`verify.json` 对「解读性争点（是否豁免）」
  不站边、对「注入实跑」记 skip，属正确留白，不影响本席按文本与权限规则作出判定。

## 1 本席复核的关键事实（只读）

| 事实 | 内容 | 锚点/证据 |
| --- | --- | --- |
| D-64 ⑧ 原文 | 「SH-224/225/199/200 账面收口（翻 verified）随批清」；所在 D-64 标题为「排期整体重锚（2026-12-22 USER 批"同意，日期再调整"）」 | `docs/planning/task-dispatch-2026-12-13.md:61` |
| 该排期行判据 | 同一授权落地行的判据栏仍是「各卡红/绿证 + 验收」 | `docs/planning/master-schedule.md:134` |
| 两卡验收 | SH-199：OOM 注入干净失败 / seed 两轮 / `check-all` 绿 / **独立 PATCH**；SH-200 另列**`fail_at=60/43` 注入红/绿** + 独立 PATCH | `issues/selfhost/sh199-…md:31-32`、`sh200-…md:25-26` |
| `verified` 权限 | 只 REV 可写，必备证据＝「独立复现 + 逐条对照」；USER 只能写 `rejected`/`deferred`、`wontfix` | `docs/spec/ai-coding-workflow.md` §5.4 |
| 版本事实 | `CTC_VERSION` 仍 `1.9.0`；`CHANGELOG.md` 无 SH-199/200 条目；v1.9.0 tag（`32883685e`，12-22 11:46）早于两修复提交（18:03/18:39）；无 tag 包含 `cce806360`/`02ca2e091` | `selfhost/ct-ast/main.ct:72`、`CHANGELOG.md:5`、`verify.json` J-2 |
| SH-200 注入证据 | 仓库内 `oom_inject` 零命中；`fail_at=60/43` 唯一命中是**记录缺口**的 check-ledger；夹具 `test/ast/sh200_setsource_checked.sh` 是静态源码检查 | `docs/planning/check-ledger.md:28`、`verify.json` J-3 |
| 既有批量授权 | D-48 A②「版本动作批量化——每个窗口收口时批量发版」；D-43⑨ SH-155/165/203/217 留 M1 批（12-25～01-02）补 CHANGELOG+tag；SH-203 即于 verified 后由 `ca58e4a90`（v1.8.1）批量补账 | `task-dispatch…:77,31`、`sh203-…md:191`、`verify.json` J-4 |
| 明示豁免的写法 | D-81 把范围写成「不改 tag/版本/CHANGELOG」「一次性追溯不开先例」；D-64 ⑧ 无任何范围/条款限定 | `task-dispatch…:44` |

## 2 逐条判据（J-1…J-4）

| ID | 判据 | 判定 | 理由（对照原文与权限） |
| --- | --- | --- | --- |
| J-1 | D-64 ⑧ 是否构成对 SH-199/200「独立 PATCH」验收的**明确豁免** | **不成立（对 A）** | ①D-64 ⑧ 只有「账面收口（翻 verified）随批清」的动作句，**无「豁免」「验收」或 V-3/V-5 字样**，且其同排期行的判据栏明写「各卡红/绿证 + 验收」——授权动作不等于删除前置条件。②`verified` 按 §5.4 **只能由 REV 写**，且必备「独立复现 + 逐条对照」；D-64 ⑧ 是 USER 的排期指令，不是 REV 的复核记录，也不满足「逐条对照」所需的证据项。③D-48 B 明定非机械类验收维持 REV 亲翻——本两卡含「独立 PATCH」与注入口径，属非机械类。④本仓明示豁免有 D-81 的固定写法（列明被改/不改项、限一次性、不开先例）；D-64 ⑧ 不具备。**结论：D-64 ⑧ 是排期/收口动作授权，不是验收豁免。** |
| J-2 | 两卡「独立 PATCH」是否已满足 | **不成立（未满足）** | 版本账面为空：`CTC_VERSION 1.9.0`、CHANGELOG 无条目、两修复提交晚于 v1.9.0 且不被任何 tag 包含（J-2 事实表）。本仓「独立 PATCH」的通行含义即**版本动作**（SH-202 卡写「独立 PATCH `1.8.1`（V-3…）」、SH-205 写「独立 PATCH v1.8.2」、SH-196 写「独立 PATCH（V-3，1.7.13 起各自 PATCH）」），并非常规意义上的「有独立修复提交」。SH-203 的「独立 PATCH（`eeeafb2ac`）✓ + 版本动作延后」是**REV 在 D-43 中明确签收并记录延后条件**的特例（`sh203-…md:191`），199/200 没有该记录，checker/台账反明记「独立 PATCH 未落 / 不豁免 / 待 REV 豁免或补 PATCH」（`check-ledger.md:27-28`）。SH-224 先例不适用：其验收已满足，非同类。**结论：未满足，不得以「已有修复提交」抵充。** |
| J-3 | SH-200 `fail_at=60/43` OOM 注入证据是否已归档并可复现 | **不成立（未归档；复现未证）** | 受控文件内无 `oom_inject.so`、无 `fail_at` 夹具、无原始输出；唯一 `fail_at=60/43` 文本是 check-ledger 自己的缺口行；`test/ast/sh200_setsource_checked.sh` 只做静态源码检查（`verify.json` J-3）。checker 自建 DYLD 注入（greeter 1..600 / match_adt 1..400 无 SIGSEGV）是**行为侧证**，卡面明断「非卡面 fail_at 口径，不能据以补绿」（`sh200-…md:75-77`）；证据席将重建实跑记 **skip**，故「可复现」亦未成立。SH-199 的 OOM 验收有 checker 独立注入记录（rc=1 无 SIGSEGV / 旧序 rc=139），本席认可其行为面；SH-199 当前硬缺口仅是独立 PATCH。**结论：SH-200 该项不得翻绿。** |
| J-4 | 若需补 PATCH，能否在不重写既有修复历史的前提下按 V-3/V-5 完成 | **成立（可执行，带明示条件）** | ①**不可**走「纯版本号独立提交」：V-5 明禁（`AGENTS.md:148`）；也**不可**改写已推送的 `cce806360`/`02ca2e091`/`b4be0e099`（需用户显式指令，红线 `AGENTS.md:150/171`）。②**可**走本仓已获 USER 授权的批量版本路径：D-48 A②「版本动作批量化…每个窗口收口时批量发版」+ D-43⑨（SH-155/165/203/217 留 M1 批补 CHANGELOG+tag）+ SH-203 已由 `ca58e4a90` 批量补账的先例（`verify.json` J-4 已复现）。③该路径是 V-5「同提交」的**批量授权例外**，不是原义；因此 199/200 **必须有一个明示记录**（批次决定 / REV 签收 / D-record）指定其归属与取号，不能由 D-64 ⑧ 的排期格自动推断。④`g8` 现不检查 V-3/V-5（`tools/gates/version_coherence.py:1`），不能用 g8 绿代替该明示处置。**结论：B 的 PATCH 要求有前向、非破坏性的可执行路径，但需以上明示处置；成本不低（counter E4：约 270–290 文件、需重签 seed），故也允许 USER 用书面豁免决定替代（见 §3 备选）。** |

> J-1→J-3 均不支持 A；J-4 证明 B 可执行且不必重写历史。故 **A rejected、B 成立为收口前提**。

## 3 裁定

### 裁定一：D-64 ⑧ 不是验收豁免，A 不能据此翻 `verified`

D-64 ⑧ 只授权「账面收口（翻 verified）」这一**排期动作**，未豁免任何卡面验收项；且
`verified` 的写作权与必备证据在 §5.4 归 REV（独立复现 + 逐条对照），不在 USER 的排期格。
同批 SH-224 能被授权翻账，是因为其验收已满足，不能外推为对 199/200 的豁免。D-81 证明了本仓
真正书面豁免的形态（列明不改项/范围/一次性），D-64 ⑧ 不是那个形态。

### 裁定二：两卡「独立 PATCH」未满足，SH-200 注入证据未归档

- SH-199：验收 J-3 相关行为面已成立，但 `:32` 的「独立 PATCH」为 0 次落地（无版本移动、无
  CHANGELOG、无 tag 归属）。check-ledger 与 checker 均已记「保持 open」。
- SH-200：`:26` 独立 PATCH 为 0，且 `:25` 的 `fail_at=60/43` 注入红/绿原始输出缺失、不可复现
  （证据席 skip）。

### 裁定三：B 的前向补救路径（owner / 触发 / 验收）

| # | 动作 | owner | 触发 | 验收判据 |
| --- | --- | --- | --- | --- |
| R1 | 重建并实跑 SH-200 `fail_at=60`（greeter）与 `fail_at=43`（match_adt）注入：未修基线复现红 → 当前修复树干净失败（rc≠0、无 SIGSEGV）；归档命令、注入器源码/哈希、环境、原始输出、退出码/信号 | DEV 执行；VERIFY/checker 独立复跑签收 | **立即，翻 verified 前**（与版本批次解耦，可先做） | 卡面 `:25` 可逐字对照；check-ledger 行改为已归档 |
| R2 | 独立 PATCH：(a) 按 D-48 A② 将 SH-199/200 纳入最近窗口收口批次（M1 窗 12-25～01-02；D-43⑨/D-50 机制），落 CHANGELOG + 版本动作（取号按 V-1/V-3 与批次决定，含 seed 重签）；**或** (b) 由 USER/REV 出具书面豁免 D-record，逐条列明被豁免条款、限 199/200、残余登记、一次性、失效条件 | DEV 执行 (a)；REV/planning 确认批次归属与取号；备选 (b) 由 USER 批、REV 落 D-record | **翻 verified 前**；批次路径随本/下一窗口收口 | 存在明示记录：或 CHANGELOG/tag/版本一致，或豁免 D-record 字段齐全（7.12） |
| R3 | 两卡 `status` → `verified`（仅 REV 写）、卡面追加处置/残余注记、check-ledger 对应两行同步 | REV（签收）＋ planning（台账） | R1 与 R2 均完成后 | §5.4「独立复现 + 逐条对照」逐项留存；台账两行不再有「硬缺口」 |
| R4 | 依 §7.12 落本次 battle 判决的决策记录（含生效范围、失效条件、本判定） | REQ/EDITOR（T6） | 收口时 | D-record 字段齐全 |

**备选（成本出口）**：若 USER 认为批量版本成本（约 270–290 文件、seed 重签）高于收益，
可由 USER/REV 出**书面豁免决定**（D-81 式：限定条款、限两卡、一次性、写残余与失效条件），
再由 REV 以该豁免作为 `verified` 的逐条对照依据；**这需要新文本，D-64 ⑧ 不能充当**。

### 裁定四：不采用 §7.10 的 C / open-question

J-1…J-4 均可判定：J-1～J-3 否证 A 的事实/权限前提，J-4 给出 B 的可执行前向路径。
不存在「证据不足以判定任一方向」或「判据不可测」；故按 §7.9 出 `rejected`，不升级用户、
不出 C、不登记 open-question。若后续出现明示豁免文本或 R1/R2 完成，本判决的效力随失效条件
转移，无需重开本庭。

## 4 生效范围

- **受影响**：仅 `issues/selfhost/sh199-lower-session-deref-before-null.md`、
  `issues/selfhost/sh200-setsource-return-ignored-sigsegv.md` 两卡的收口判据；D-64 ⑧ 在
  这两卡上的「翻 verified」解释；`docs/planning/check-ledger.md:27-28` 两行。
- **不受影响/不重裁**：两卡的源码修复提交（`cce806360`/`02ca2e091`/`b4be0e099`）与红/绿
  夹具、seed 两轮、`check-all` 19 门、CI `52058372078` 的有效性；SH-224 已满足验收的
  `verified`（不重开）；SH-225 已发 `v1.9.0`；SH-226 既有失败；D-64 ⑧ 对 SH-224/225 的适用。
- **范围外不得引用**：本判决不得被引作「允许在验收缺项下翻 verified」的先例，也不得被引作
  「CHANGELOG/版本可永久不落」的先例；它只确认「必须以明示路径补齐或明示豁免」。

## 5 失效条件（何种情况下本判决重开/需修订）

1. 出现 USER 或 REV 的**书面豁免 D-record**，逐条列明豁免 199/200 的「独立 PATCH」与/或
   `fail_at` 证据项——则对应判据的「未满足」被明示处置替代（仍须按 §5.4 由 REV 写 verified）。
2. 出现包含 `cce806360`/`02ca2e091` 的新 tag 且 `CTC_VERSION` 与 CHANGELOG 已随之移动——
   J-2 事实前提改变。
3. 卡/仓内出现 SH-200 `fail_at=60/43` 的归档原始输出与可复跑命令——J-3 事实前提改变。
4. 规范修订改变 V-3/V-5 或 §5.4 的权限/证据规则——须按新规范重新核对 J-1/J-2/J-4。
5. 若查明 SH-203 式「REV 已签收延后」的明示记录覆盖 199/200（当前 HEAD 不存在）——J-2 解释
   需重审。

## 6 与双方最强论点的对照（一句话）

- 对 A 最强点（USER 排期授权、SH-224 已翻账）：**授权的宾语是「账面收口」动作，不是验收清单；
  SH-224 是验收已满足的同类收口，不构成豁免；USER 也不是 `verified` 的写作者（§5.4）。**
- 对 B 最强点（验收硬判据、D-64 无豁免字样）：**成立；且 B 不要求重写已推送历史，可以按
  D-48 A②/D-43⑨ 的前向批量路径或明示豁免完成（J-4）。**

---

裁定：**A 不成立（`rejected`），B 成立为收口前提**。两卡保持 `open`，按 §3 R1→R2→R3
（或备选书面豁免）执行；`verified` 由 REV 在证据齐备后写。
