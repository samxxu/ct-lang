# battle/sh199-200-closeout 反证书（反对席 REV）

| 字段 | 值 |
| --- | --- |
| 争点 | SH-199/200 能否仅凭 D-64 ⑧「账面收口」直接翻 `verified`，还是必须先补独立 PATCH / SH-200 的 `fail_at` 注证 |
| 立场 | **反对 A，主张 B**（卡面验收是硬判据；D-64 ⑧ 不豁免独立 PATCH；SH-200 缺 `fail_at` 注入证据；未补之前不得 `verified`） |
| 证据环境 | HEAD `cb18cb971`，Darwin arm64，工作树只读；`battle/sh199-200-closeout/` 为未跟踪的庭审目录 |
| 重跑方式 | 下列命令全部 `cd /Users/samxx/dsh-ws/ct-lang` 后只读执行，不写源码/卡/主规范 |

**结论一句话**：D-64 ⑧ 是「排期重锚」里的一格账面动作，它所在排期行的判据本身就写着「各卡红/绿证 + 验收」；两卡的验收各自明列「独立 PATCH」，SH-200 还明列 `fail_at=60/43` 注入。HEAD 上两项均无记录，翻 `verified` 会同时制造 V-6 版本/状态不一致。**A 不成立，B 成立。**

---

## 1 A 的失效条件（逐条，可观测）

> 以下任一条在 HEAD 上成立，A（「D-64 ⑧ 已授权直接翻 verified」）即不能成立。七条全部已实测成立。

### C1 D-64 ⑧ 通篇没有「豁免验收 / 豁免 V-3 / 豁免 V-5」的字样

- **触发条件**：把 D-64 ⑧ 原文与两卡验收原文并读。
- **观测一（D-64）**：`docs/planning/task-dispatch-2026-12-13.md:61` 的 ⑧ 逐字为「**SH-224/225/199/200 账面收口（翻 verified）随批清**」；同格标题是「**排期整体重锚（2026-12-22 USER 批"同意，日期再调整"）**」，通篇是「提前/腾空/维持/随批穿插」的排期词，未出现「验收」二字，也未引用 V-3/V-5。
- **观测二（同一排期行的判据）**：`docs/planning/master-schedule.md:134` 是同一授权的落地行，其验收栏逐字为「**各卡红/绿证 + 验收**」；该行动作仍是「SH-224/225/199/200 账面收口随批」。**授权动作以「验收通过」为前提，而不是替代验收。**
- **结论**：一个排期动作 + 一个以验收为判据的行，不构成对两卡验收清单的文本豁免。若 USER 要免，需写下被免的条款与范围——本仓已有该写法（D-81 明写「一次性追溯不开先例」「不改 tag/版本/CHANGELOG」，`docs/planning/task-dispatch-2026-12-13.md:44`），D-64 ⑧ 两者皆无。

### C2 两卡把「独立 PATCH」写成了验收项本身

- **触发条件**：读两张卡的「验收」段。
- **观测**：`issues/selfhost/sh199-lower-session-deref-before-null.md:32` 为「seed 两轮逐字节；`check-all` 绿；**独立 PATCH**。」；`issues/selfhost/sh200-setsource-return-ignored-sigsegv.md:26` 同句，且 `:25` 另有「**OOM 注入 fail_at=60/43 复现红 → 修复后干净失败（rc≠0 无 SIGSEGV）**」。
- **结论**：这两项不是背景描述，是卡面为关闭该卡设的通过条件。A 若要直接翻 verified，必须先证明它们已满足；HEAD 上没有。

### C3 「独立 PATCH」在版本账上完全不存在

- **触发条件**：检查 `CTC_VERSION`、`CHANGELOG.md`、tag 与修复提交的关系。
- **观测**（原样输出见 E1-1）：两个修复提交均不在任何 tag 内；`CTC_VERSION` 仍 `1.9.0`；`v1.9.0..HEAD` 内 `CHANGELOG.md` 无任何改动；`CHANGELOG.md` 全文没有 SH-199/200 条目。
- **结论**：卡面 :32 的「独立 PATCH」= 0 次落地。修复提交不是 PATCH（无版本移动、无变更日志、无 tag 归属）。

### C4 SH-200 的 `fail_at=60/43` 原始输出不存在，现有夹具是静态源码检查

- **触发条件**：在仓库内找 `oom_inject` / `fail_at=60` / `fail_at=43` 的归档输出与夹具。
- **观测**（原样输出见 E1-2）：非卡、非 battle 范围内 `oom_inject` 零命中；唯一命中 `fail_at=60/43` 的是**记录缺口的** `docs/planning/check-ledger.md:28`；`test/ast/sh200_setsource_checked.sh` 自身不含 `oom`/`fail_at`/`DYLD` 任何词，运行只输出源码检查 OK。
- **结论**：卡面 :25 要的是「注入复现红 → 修复后干净失败」的运行证据；卡内自述与 checker 自建 DYLD 抽验（`issues/selfhost/sh200-setsource-return-ignored-sigsegv.md:75`）都不是卡面口径的 `fail_at=60/43` 原始记录。SH-200 缺的是**实证**，不只是「账面」；A 的「只差账面收口」在 SH-200 上直接为假。

### C5 `g8` 绿不能替「独立 PATCH」背书（门禁范围不含它）

- **触发条件**：把 `g8` 当证据引用前，先看它实现什么。
- **观测**：`bash tools/check.sh g8` 输出 `g8: OK (PN-2 version coherence; 9 legacy offsets)`、`rc=0`（E1-3）；但 `tools/gates/version_coherence.py:1` 起 docstring 只声明检查「phase tag 的 MINOR 是否等于 phase 号、phase 卡 `version-minor` 是否等于它」，实现里 `V-3/V-5/PATCH` 命中数为 0（E1-3）。同一份 `tools/check.sh` 把 g8 描述为「version coherence」。
- **结论**：g8 目前必绿，恰恰因为它根本不看「每个 fix 是否随本次提交 +PATCH」。拿 g8 绿证明 V-3/V-5 合规，是拿另一个门禁的结论。该门禁的盲区反而要求用人工/决策把缺口显式落地。

### C6 翻 verified 会造出 V-6 所定义的缺陷

- **触发条件**：卡状态显示已收口，但版本字段/变更日志不承认这两次修复。
- **观测**：`docs/spec/ai-coding-workflow.md:687`（V-6）：「代码里的版本字段必须与工程状态对得上，**任何不一致即缺陷**：立 `Issue` 并按一次 fix 处置（PATCH +1，V-3）；**不得记为历史遗留、不得 `deferred` 放着、不得只改一处凑绿**」。HEAD 上两处修复已入源码，但版本仍 `1.9.0`、CHANGELOG 无条目（C3）。
- **结论**：现在翻 verified，等于把一个已存在的 V-6 不一致固化进台账；V-6 明令禁止的正是「记为历史遗留 / deferred 放着」。A 的「留后续」与 V-6 的明文相反。

### C7 「留后续补 PATCH」不是自愈路径：V-5 与已推送历史互相卡住

- **触发条件**：假设先翻 verified，之后再「补」PATCH。
- **观测**：`docs/spec/ai-coding-workflow.md:686`（V-5）要求「版本号随它所标记的那次 fix … 在**同一提交**内移动；版本号不是独立事项，不另开提交」，且「只改版本号、不改任何行为或收口的提交 → 失败」。三个修复提交已推到 `origin/main`（E1-4），分支推送须用户显式指令（`AGENTS.md:150`）。因此：
  - 事后一个「只改版本 + CHANGELOG」的提交会被 V-5 判失败；
  - 改写历史去合并进原修复提交需要强推，规范无此授权；
  - 能走通的路只有：按 D-50/D-81 那种**明示决策**做前向收口，或由法庭把本判据落成书记豁免——两者都要**先有文本**，不能由「以后再说」代替。
- **结论**：A 把「留后续」当作零成本出口，实际把系统推入「想补也补不成」的状态。这正是必须**先**立规则/先补动作，而不能先翻状态的原因。

---

## 2 E1：命令 + 原始输出

### E1-1 版本/标签/变更日志：独立 PATCH 为零

```console
$ cd /Users/samxx/dsh-ws/ct-lang
$ git rev-parse --short HEAD
cb18cb971
$ echo "tags_containing_sh199_fix=$(git tag --contains cce806360 | wc -l | tr -d ' ')"
tags_containing_sh199_fix=0
$ echo "tags_containing_sh200_fix=$(git tag --contains 02ca2e091 | wc -l | tr -d ' ')"
tags_containing_sh200_fix=0
$ grep -n 'CTC_VERSION' selfhost/ct-ast/main.ct | head -1
72:#define CTC_VERSION "1.9.0"
$ git log --oneline v1.9.0..HEAD -- CHANGELOG.md
$ grep -n 'SH-199\|SH-200' CHANGELOG.md | head
$ echo "rc=$?"
rc=0
```

说明：两个 `git log`/`grep` 无输出（空），`tags_containing_*=0`。`CHANGELOG.md:5` 的最新一节仍是 `## v1.9.0（2026-12-22）`，其下无 SH-199/200 条目。

### E1-2 SH-200 的注入证据缺口：仓库内无归档、夹具是静态检查

```console
$ echo "g8_impl_hits=$(grep -c 'V-3\|V-5\|PATCH' tools/gates/version_coherence.py)"
g8_impl_hits=0
$ grep -n -E 'oom|fail_at|DYLD' test/ast/sh200_setsource_checked.sh || echo '(no oom/fail_at/DYLD token in fixture)'
(no oom/fail_at/DYLD token in fixture)
$ git grep -n 'fail_at=60\|fail_at=43' -- ':!issues/**' ':!battle/**'
docs/planning/check-ledger.md:28:| [SH-200](../../issues/selfhost/sh200-setsource-return-ignored-sigsegv.md) | 证据部分成立，保持 open（`checker-sh200`，2026-12-27）；硬缺口=独立 PATCH + OOM fail_at 实跑证据未归档 | `d397118a4` | 红/绿夹具仍成立，check-seed/check-all 19 gates 绿；修复提交 `02ca2e091`/`b4be0e099` 无版本动作，CHANGELOG 与 CTC_VERSION 仍 v1.9.0；卡面 fail_at=60/43 注入原始输出缺失，checker 自建 DYLD 注入仅作行为侧证 |
$ git grep -n 'oom_inject' -- ':!issues/**' ':!battle/**'
$ echo "rc=$?"
rc=1
$ sh test/ast/sh200_setsource_checked.sh
sh200: OK (2 set_source call site(s) checked, buffer freed on failure)
rc=0
```

说明：`fail_at` 的唯一命中是 check-ledger 自己写的「未归档」记录；`oom_inject` 在非卡非 battle 范围零命中（git grep 退出 1 = 无匹配）；夹具输出 OK 仅证明静态源码检查通过，不等于 `fail_at` 注入实跑。

### E1-3 g8 当前必绿，且它的范围不含 V-3/V-5

```console
$ bash tools/check.sh g8
g8: OK (PN-2 version coherence; 9 legacy offsets)
$ echo "EXIT=$?"
EXIT=0
```

stderr 原文：

```text
g8: warn: v0.66.0 PH-67: legacy offset MINOR=66 (ledger)
g8: warn: v0.67.0 PH-68: legacy offset MINOR=67 (ledger)
g8: warn: v0.68.0 PH-69: legacy offset MINOR=68 (ledger)
g8: warn: v0.69.0 PH-70: legacy offset MINOR=69 (ledger)
g8: warn: v0.70.0 PH-71: legacy offset MINOR=70 (ledger)
g8: warn: v0.71.0 PH-72: legacy offset MINOR=71 (ledger)
g8: warn: v0.72.0 PH-73: legacy offset MINOR=72 (ledger)
g8: warn: v0.73.0 PH-74: legacy offset MINOR=73 (ledger)
g8: warn: v0.74.0 PH-75: legacy offset MINOR=74 (ledger)
```

### E1-4 修复提交已在远端，历史不是本地草稿

```console
$ for c in cce806360 02ca2e091 b4be0e099; do echo -n "$c: "; git branch -r --contains $c | tr '\n' ' '; echo; done
cce806360: origin/HEAD -> origin/main origin/issue/sh195-d2-tagging origin/issue/sh195-d2-units origin/main 
02ca2e091: origin/HEAD -> origin/main origin/issue/sh195-d2-tagging origin/issue/sh195-d2-units origin/main 
b4be0e099: origin/HEAD -> origin/main origin/issue/sh195-d2-tagging origin/issue/sh195-d2-units origin/main 
```

### E1-5 环境

```console
$ uname -sm
Darwin arm64
$ git status --porcelain | head -1
?? battle/sh199-200-closeout/
```

---

## 3 E2：file:line 锚点

### 3.1 支持 B（反对 A）

| 锚点 | 内容要点 |
| --- | --- |
| `issues/selfhost/sh199-lower-session-deref-before-null.md:32` | 验收明列「独立 PATCH」 |
| `issues/selfhost/sh199-lower-session-deref-before-null.md:55` | 复核标题：「证据成立；独立 PATCH 未落，保持 open」 |
| `issues/selfhost/sh199-lower-session-deref-before-null.md:70` | 「缺口（保持 open）：卡面 :32 的『独立 PATCH』未做」 |
| `issues/selfhost/sh199-lower-session-deref-before-null.md:74` | 「『账面收口随批清』是排期授权，不豁免卡面验收」 |
| `issues/selfhost/sh200-setsource-return-ignored-sigsegv.md:25` | 验收明列 `fail_at=60/43` 注入红/绿 |
| `issues/selfhost/sh200-setsource-return-ignored-sigsegv.md:26` | 验收明列「独立 PATCH」 |
| `issues/selfhost/sh200-setsource-return-ignored-sigsegv.md:75` | 「`fail_at=60/43` 的注入红/绿原始输出」缺失，夹具不在库内 |
| `issues/selfhost/sh200-setsource-return-ignored-sigsegv.md:79` | D-64 ⑧「是收口授权，不豁免 :26 的独立 PATCH」 |
| `docs/planning/master-schedule.md:134` | 同一排期行动作的判据栏：「各卡红/绿证 + 验收」 |
| `docs/planning/check-ledger.md:27` | SH-199：「硬缺口=独立 PATCH 未落」「待 REV 豁免或补 PATCH」 |
| `docs/planning/check-ledger.md:28` | SH-200：「硬缺口=独立 PATCH + OOM fail_at 实跑证据未归档」 |
| `docs/spec/ai-coding-workflow.md:684` | V-3：PATCH 与 fix 一一对应，处置须 `fixed` |
| `docs/spec/ai-coding-workflow.md:686` | V-5：版本号与 fix 同提交移动，禁独立版本提交 |
| `docs/spec/ai-coding-workflow.md:687` | V-6：版本与状态不一致即缺陷，不得记为历史遗留/deferred |
| `tools/gates/version_coherence.py:1` | g8 自述范围只有 phase 号/DOM 一致性，无 V-3/V-5 |
| `selfhost/ct-ast/main.ct:72` | `CTC_VERSION "1.9.0"` |
| `CHANGELOG.md:5` | 最新一节仍是 v1.9.0 |
| `test/ast/sh200_setsource_checked.sh:1` | 夹具自述与实现都是源码检查，无 OOM 注入 |
| `AGENTS.md:150` | 分支推送仍须用户显式指令（事后改写/强推无授权） |
| `docs/planning/task-dispatch-2026-12-13.md:44` | D-81 先例：显式写「不改 tag/版本/CHANGELOG」「一次性」，说明真正豁免长什么样 |

### 3.2 不利于己方（必须承认的 A 侧证据）

| 锚点 | 内容要点 | 我方回应 |
| --- | --- | --- |
| `docs/planning/task-dispatch-2026-12-13.md:61` | D-64 ⑧ 确实写了「翻 verified」，且 USER 批准 | 批准的是排期与「账面收口」动作；同格未出现验收豁免字样（C1） |
| `issues/selfhost/sh224-template-format-single-alloc.md:172` | 前一轮确有「D-64 ……故本次账面收口获授权」的表述 | 该句是 SH-224 的收口记录，SH-224 的验收（A1–A4）已满足；它不能自动外推到有独立 PATCH 和 fail_at 硬项的 199/200 |
| `issues/selfhost/sh199-lower-session-deref-before-null.md:55` | checker 判「证据成立」，并自建 OOM 注入验证了 SH-199 行为侧 | SH-199 的实证确实成立，缺口只剩程序性的独立 PATCH；但该标题下半句就是「独立 PATCH 未落，保持 open」，不能据此翻 verified |
| `docs/spec/ai-coding-workflow.md:626` | 分支推送与远端发布须 USER 显式指令；修复合入后不再是本地草稿 | 这使「补同提交 PATCH」更难，但不改变卡面硬判据（C7） |

---

## 4 E3：可证伪预测

若 B 成立，下列只读命令在重跑时应得到右侧固定值；任一项偏离，即可一次性证伪 B 的事实前提：

```console
$ git tag --contains cce806360 | wc -l            # 预测 0
$ git tag --contains 02ca2e091 | wc -l            # 预测 0
$ git grep -c 'oom_inject' -- ':!issues/**' ':!battle/**'; echo rc=$?   # 预测无输出、rc=1
$ grep -c 'SH-199\|SH-200' CHANGELOG.md           # 预测 0
```

以及一条**反向**预测：即使把两卡状态改成 verified，`bash tools/check.sh g8` 仍会输出 `g8: OK`（因为门禁不含 V-3/V-5）。若改状态后 g8 变红，则我方 C5 被证伪（说明 g8 能查此项）。

相反，若未来出现以下任一事实，则 B 的「必须先补」前提被推翻：任一新 tag 包含 `cce806360` 或 `02ca2e091`；`CHANGELOG.md` 出现 SH-199/200 条目且 `CTC_VERSION` 移动；仓库内出现 `fail_at=60/43` 的归档原始输出。

---

## 5 E4：代价量化

### 5.1 A（直接翻 verified）

- **改动文件数/行数**：3 个文件——两张卡状态行（各 1 行）+ `docs/planning/check-ledger.md` 对应两行；约 3–10 行。
- **影响门禁**：不改源码，门禁无需重跑；`g6`（issue_ledger）只看 status 合法性会变绿；**但** `g4-version`/V-6 遗留不一致（修复已入源码而版本/CHANGELOG 不认），未来 phase 收口核对时仍需处理。
- **回退步骤**：把两卡状态改回 `open`、ledger 两行备注恢复；无需重编 seed。
- **不可回退项**：SH-200 的 `fail_at` 注入证据不会因此补出；V-6 不一致留在版本账上；按 C7，后续想补 PATCH 会与 V-5 和已推送历史冲突。

### 5.2 B（先补 PATCH / 证据再翻）

- **改动文件数/行数**：最小口径为 CHANGELOG + `CTC_VERSION` + 两卡 + ledger；但 `CTC_VERSION` 变动会牵动自举与版本落点：当前树有 **294 个**受控文件含 `1.9.0`；seed 为 **128 个 `.c` + 130 个 `.h`**；最近一次同类 PATCH 版本动作 `ca58e4a90`（v1.8.1）为 **278 文件、+563/−593**（`bootstrap/MANIFEST.sha256` 也随动）。因此现实成本约 **270–290 个文件**。
- **影响门禁**：`check-seed`（两轮逐字节）、`check-all`（19 hard gates）、`g4-version`、`g8-version`、`g6`，以及版本 banner 相关门禁；SH-200 还需补一次 `fail_at=60/43` 注入实跑并归档原始输出（当前无夹具，要自建并记录可复现命令）。V-7 明定 fix 不打 tag，若不在本次发版，就不涉及 phase tag/Release 五资产；若走发布，则还要 `PUBLISH_TAGS` 与 Release 流程。
- **回退步骤**：若版本动作已提交但未推分支，可 revert 该提交并重签 seed；若已 push，按 6.5 需用户指令再处理。**不能**靠删 tag 回滚已发布对象（历史 tag 不可回改）。
- **J-4 专项结论**：因修复提交已在 `origin/main`、且 V-5 禁止独立版本提交，「补 PATCH」**不能**以一个事后纯版本提交静默完成；必须先有明示决策（D-50/D-81 式）来指定前向收口方案，或在重开后的返工提交里连同真实行为改动一起移动版本。**可行，但不免费，且必须先有文本**——这正是 A 不能把「留后续」当零成本的原因。
- **风险提示**：B 的成本显著（≈270+ 文件、需重签 seed）。若 EDITOR/USER 认为成本高于收益，正确出口是按 §7.10 出 C 或登记书记豁免，而不是用 A 默认放行。

---

## 6 E5：对 A 最强论点的 steelman 回应

**A 最强论点原文（三处互证）**：

1. `docs/planning/task-dispatch-2026-12-13.md:61`：「⑧SH-224/225/199/200 账面收口（翻 verified）随批清。」标题为「排期整体重锚（2026-12-22 USER 批"同意，日期再调整"）」。
2. `issues/selfhost/sh224-template-format-single-alloc.md:172`：「D-64（`docs/planning/task-dispatch-2026-12-13.md:61` ⑧）明确 SH-224/225/199/200 账面收口（翻 verified）随批清，**故本次账面收口获授权**。」
3. `issues/selfhost/sh199-lower-session-deref-before-null.md:55`：「证据成立；独立 PATCH 未落」以及 checker 独立 OOM 注入成功。

**直接回应**：

1. **「获授权」的宾语是「账面收口」这个动作，不是「验收清单」。** 同一授权所在行的判据栏就是「各卡红/绿证 + 验收」（`docs/planning/master-schedule.md:134`）；授权一个动作不等于删除该动作的前置条件。文本上 D-64 ⑧ 没有出现「豁免」「V-3」「V-5」「acceptance」，不能从「翻 verified」反推「免验收」。
2. **本仓的豁免有固定写法，D-64 不是那个写法。** D-81 处理类似的历史缺口时，明确写「一次性追溯补卡」「不改 tag/版本/CHANGELOG」「一次性追溯不开先例」（`docs/planning/task-dispatch-2026-12-13.md:44`）。D-64 是排期重锚，通篇排期措辞，没有这种范围限定；把它当豁免会开一个无范围、无条款引用的先例。
3. **「证据成立」不等于「验收完成」。** SH-199 那句的同一标题就是「独立 PATCH 未落，保持 open」（`issues/selfhost/sh199-lower-session-deref-before-null.md:55`）。SH-199 的行为侧确已成立（优于我方需要承认的），但其卡面 :32 的第三项仍未满足；SH-200 更还缺卡面 :25 的注入实证（E1-2，仓库内无 `fail_at` 归档、夹具是静态检查），所以「只差账面」在 SH-200 上不成立。
4. **拿 g8 绿作合规证据是错位引用。** 该门禁自述只查 phase 号/卡 `version-minor` 一致性（`tools/gates/version_coherence.py:1`），实现含 V-3/V-5/PATCH 逻辑的行数为 0（E1-2）；所以它现在绿，恰恰不能证明「独立 PATCH 已满足」，反而说明该缺口不会被自动发现、需要显式处置。
5. **REV 豁免尚不存在，也不能由本席口默认。** `docs/planning/check-ledger.md:27` 写的是「待 REV 豁免或补 PATCH」——这是一个**尚未选择**的选项，不是既成事实。即便选择豁免，也必须是标明条款与范围的书记动作，并同时给出 V-6 不一致的处置；A 引 D-64 当作已有豁免，属于把「待办」读成「已办」。

**公平承认**：B 的代价不低（E4：≈270+ 文件、seed 重签、需要注入夹具）；如果 EDITOR 认为该成本不可接受，这正是一个应当由用户显式落下的豁免决定（§7.10 C 方案或 D-记录），而不是用排期格自动生效。**反对席的结论不建立在「B 便宜」上，而建立在「A 的豁免文本不存在、验收项确实未满足」上。**

---

## 7 结论与生效范围

- **J-1 不成立（对 A）**：D-64 ⑧ 无验收豁免；同排期行判据含「验收」。A 无法据此免掉两卡的验收。
- **J-2 不成立（对「已满足」）**：两卡「独立 PATCH」两者皆无（E1-1）。
- **J-3 不成立（对「已满足」）**：SH-200 的 `fail_at=60/43` 注入原始输出未归档，夹具为静态检查（E1-2）。
- **J-4**：可在不重写已推送历史的前提下补，但需明示决策解决 V-5 与已推送历史的冲突（E4.2/C7）；不是零成本、也不是自动路径。
- **主张结论**：**方案 A 应判 `rejected`；方案 B 成立。** 在补出独立 PATCH 与 SH-200 的 `fail_at` 注入证据之前，两卡保持 `open`，不得翻 `verified`。
- **生效范围**：仅 `SH-199`、`SH-200` 两卡的收口判据与 D-64 ⑧ 的解释；不否定两卡源码修复与红/绿夹具的有效性，不涉及 SH-224/225 已满足的收口，不重裁 SH-226 既有失败。

> 本席仅写 `battle/sh199-200-closeout/counter.md`；未改动源码、卡、主规范或其他文件。
