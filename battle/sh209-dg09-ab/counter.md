# battle/sh209-dg09-ab 反对席（REV）— 否 A 的无条件形式，主张 B（退守 C）

- 席位：REV（反对席）。只负责证伪，不负责立新制；替代方案按 §7.10 另出。
- 本席写入：**仅本文件** `battle/sh209-dg09-ab/counter.md`。未改源码 / 卡 / 主规范 / 任何其它文件。
- 基线：`a7de49842`（工作树干净）；半成品树 `.temp/wt-sh209-dg09g`（同 head，含未提交的 ParseUnit 迁移）。
- 立场一句话：**A 的"无条件 +1"不是 D-117 口径内的一次定向调整，而是把 D-117 的两条不变量同时作废**——
  它既越过 E2 的"只降不增"，又越过 §快照仲裁的"任何片不得上调基线"。而 A 声称的"必然"在本席实测下**不成立**：
  `(a) 清零` 只需 `b` 不涨即可达成（`(b)` 甚至可由 130 降到 129），故不存在"必然互斥"。
  可行解是 B（放行承载 record，并把 `g_pucfg` 从单例存储改为 `get()` 内的函数局部 static，使 `(b)` **不增**）；
  若 B 因 type-cap 新增 pin 弃权，则退守 C（本片暂缓 + 改写重开条件），**不得**选 A。

---

## 0 先行纠正 question.md 的一处事实：A 方案内部自相矛盾

`battle/sh209-dg09-ab/question.md:24-25` 给 A 的写法是：

> 「(b) 基线随片前/片后**同值**记录（130→131 记作口径内的定向 +1），register 同步。」

"同值记录"与"130→131"互斥：130 与 131 不是同值。这句话暴露了 A 的真实代价——
它必须在**同一次动作**里既把实测值推过基线（130→131），又把基线文本改成 131 以让 gate 变绿。
这正是 D-117 与 `sh209-dg09-scope` §3.5 逐字禁止的动作（见 E2-1/E2-2）。本席据此把 A 拆成两半：

- **A-强（无条件）**：接受 +1，基线随之改动（或得到豁免）。→ 本席 **否**，见 §2 逐条失效条件。
- **A-弱（弱化版）**：(a) 清零且 (b) 不涨。→ 本席 **不反对**，但**这不是 A**，它就是 B 的机制（见 E3-1 实测）。
  若 DEV 愿在 D 里承认"承载 record 由 `get()` 内 static 持有、故 (b) 不增"，本席撤回对 B 的保留。

---

## E1 — 命令与原始输出（全部由本席亲自复跑，HEAD `a7de49842`）

**(1) 主树（HEAD，干净）——(a)=11、(b)=130、(b) 与扫描 diff=0**

```console
$ cd /Users/samxx/dsh-ws/ct-lang
$ python3 tools/check-dg09-scope.py --class a
dg09(a): a_mutable_defs=11  (target 0)  files=3 [info]
  selfhost/ct-ast/grammar/Mem2Writes.type.ct:71  mem2_args
  selfhost/ct-ast/grammar/Mem2Writes.type.ct:72  mem2_calls
  selfhost/ct-ast/grammar/ParseUnit.h.ct:83  g_pe_inited
  selfhost/ct-ast/grammar/ParseUnit.h.ct:94  g_ct_ncname
  selfhost/ct-ast/grammar/ParseUnit.h.ct:95  g_ct_cname_buf
  selfhost/ct-ast/grammar/ParseUnit.h.ct:96  g_ct_cname_len
  selfhost/ct-ast/source/Intern.h.ct:63  g_ct_dir_ncname
  selfhost/ct-ast/source/Intern.h.ct:100  g_iset
  selfhost/ct-ast/source/Intern.h.ct:101  g_ilen
  selfhost/ct-ast/source/Intern.h.ct:102  g_icap
  selfhost/ct-ast/source/Intern.h.ct:103  g_icount
dg09(a): ratchet ok (a=11 <= baseline=13, remaining=11)
$ python3 tools/check-dg09-scope.py --class b
dg09(b): b_mutable_defs=130  baseline=130  ns_stateful_types=26  baseline=26  files=55 [info]
dg09(b): ratchet ok
$ python3 tools/check-dg09-scope.py --register
dg09(b-register): rows=130  scan=130  diff=0
```

**(2) 半成品树 `.temp/wt-sh209-dg09g`——A 的形态把 (b) 顶过基线，两个硬门禁同时红**

```console
$ cd /Users/samxx/dsh-ws/ct-lang/.temp/wt-sh209-dg09g
$ python3 tools/check-dg09-scope.py --class a
dg09(a): a_mutable_defs=7  (target 0)  files=2 [info]
  selfhost/ct-ast/grammar/Mem2Writes.type.ct:71  mem2_args
  selfhost/ct-ast/grammar/Mem2Writes.type.ct:72  mem2_calls
  selfhost/ct-ast/source/Intern.h.ct:63  g_ct_dir_ncname
  selfhost/ct-ast/source/Intern.h.ct:100  g_iset
  selfhost/ct-ast/source/Intern.h.ct:101  g_ilen
  selfhost/ct-ast/source/Intern.h.ct:102  g_icap
  selfhost/ct-ast/source/Intern.h.ct:103  g_icount
dg09(a): ratchet ok (a=7 <= baseline=13, remaining=7)
$ python3 tools/check-dg09-scope.py --class b
dg09(b): b_mutable_defs=131  baseline=130  ns_stateful_types=26  baseline=26  files=55 [info]
dg09(b): VIOLATION b_mutable_defs=131 rose above baseline 130
$ python3 tools/check-dg09-scope.py --register
dg09(b-register): rows=131  scan=131  diff=4
  missing (in scan, not registered): selfhost/ct-ast/grammar/ParseUnit.h.ct:88 g_pucfg
  missing (in scan, not registered): selfhost/ct-ast/grammar/ParseUnit.h.ct:98 g_ct_cnames
  stale (registered, not in scan): selfhost/ct-ast/grammar/ParseUnit.h.ct:105 g_ct_cnames
  stale (registered, not in scan): selfhost/ct-ast/grammar/ParseUnit.h.ct:95 g_pucfg
```

退出码（`$?`）：

| 树 | `--class a` | `--class b` | `--register` |
| --- | --- | --- | --- |
| HEAD `a7de49842` | 1（a>0，未清零） | **0** | **0** |
| 半成品 `wt-sh209-dg09g` | 1（a=7>0） | **1（VIOLATION）** | **1（diff=4）** |

> **A 的真实交付物是：把 `--class b` 与 `--register` 两个 D-117 硬门禁由绿转红，而 `--class a` 仍为红（7 条未清）。**
> 本片没有任何一个门禁因 A 而变绿——这是 §2-E 的核心事实。

**(3) 半成品树自己的文档写着"两个门禁保持绿"——与实测相反**

```console
$ grep -n "class b. / .--register. stay green" tools/pucfg_state_check.py
22:and are NOT migrated here; `--class b` / `--register` stay green (the table
23:moves one line up, the (b) count does not rise).
$ grep -n "did not rise" test/ast/p209_pucfg_state.sh
23:#   * the DG-09 gate: no (a) row for this unit, a (b) count that did not rise,
```

即：A 的机检件**自称** `(b)` 不涨，实测 130→131。这不仅是口径分歧，而是**声明与产物直接冲突**；
按 §7.7 E2 的诚实要求，A 的 claim 目前含一条**与自身产物相反**的成文断言。

**(4) `get()` 内函数局部 static 实测不计入 (b)（本席自建夹具，`/tmp`，已删除；不改仓库）**

```console
$ # 夹具 A.ct：只有 get() 内 static struct Rec *r; 无文件作用域定义
$ python3 tools/check-dg09-scope.py --class b     # root=/tmp/dg09ab_fixture
dg09(b): b_mutable_defs=0  baseline=1  ns_stateful_types=0  baseline=0  files=0 [info]
$ # 追加 B.ct：static struct Rec2 g_r2;（文件作用域记录）
dg09(b): b_mutable_defs=1  baseline=1  ns_stateful_types=0  baseline=0  files=1 [info]
$ # 对照组 C.ct：四条裸标量 static int g_a; static int g_b; static char *g_c; static int g_d;
dg09(a): a_mutable_defs=4  (target 0)  files=1 [info]
  /tmp/dg09ab_fixture/selfhost/ct-ast/x/C.ct:1  g_a
  /tmp/dg09ab_fixture/selfhost/ct-ast/x/C.ct:2  g_b
  /tmp/dg09ab_fixture/selfhost/ct-ast/x/C.ct:3  g_c
  /tmp/dg09ab_fixture/selfhost/ct-ast/x/C.ct:4  g_d
dg09(a): VIOLATION a_mutable_defs=4 rose above baseline 1
```

结论（这三条是本席全部主张的量化底座）：

| 形态 | `(a)` | `(b)` | 是否触发 D-117 重开条件 #1 |
| --- | --- | --- | --- |
| 4 条裸标量（现状） | **4** | 0 | 否 |
| 1 个文件作用域承载 record（A） | **0** | **+1** | **是** |
| 1 个承载 record，由 `get()` 内 static 持有（B 可行形态） | **0** | **0** | **否** |

`(a)` 从 4 降到 0 与 `(b)` 上涨之间**没有必然联系**——联系只出现在"record 必须放在文件作用域"这一实现选择上。
而"record 必须放文件作用域"并非语言或工程约束：`selfhost/ct-ast/ast/StrPool.type.ct:42` 已是先例（见 E2-5）。

**(5) 前六片轨迹：(b) 从未被动过，ratchet 从未被改过一次**

```console
$ git log --oneline -- tools/gates/dg09-scope-baseline.tsv
76560d834 sh209(dg09): D-117 机检件——(a)/(b) 作用域扫描器、冻结基线与 (b) 登记表
$ git show 76560d834:tools/gates/dg09-scope-baseline.tsv | grep -E '^(a_mutable|b_mutable|ns_stateful)'
a_mutable_defs	13	definition	target 0; ratchet down (snapshot 3e6d11b8b)
b_mutable_defs	130	definition	only down (snapshot 3e6d11b8b)
ns_stateful_types	26	type	only down (snapshot 3e6d11b8b)
$ git show a7de49842:tools/gates/dg09-scope-baseline.tsv | grep -E '^(a_mutable|b_mutable|ns_stateful)'
a_mutable_defs	13	definition	target 0; ratchet down (snapshot 3e6d11b8b)
b_mutable_defs	130	definition	only down (snapshot 3e6d11b8b)
ns_stateful_types	26	type	only down (snapshot 3e6d11b8b)
```

**基线文件自建立以来只被提交过一次，六个片次（StrPool / Scratch / AbiPlan / LirPrint / Emitter / Diag）没有一次改动它。**
`(b)` 六片轨迹恒为 130（D-117 §片记录回填表逐行可核），`(a)` 13→12→11。
即：**"只降不增"迄今不是"从未被检验的条文"，而是"六个片次连续履行的实际不变量"。** A 若成立即为它的首次破例。

---

## E2 — `file:line` 锚点（含 4 条不利于本席）

### 不利于本席（先行交付，§7.7 要求）

- **E2-a（对 B 不利）**：B 的新类型若进 `tools/gates/type-cap-baseline.tsv`，需一行 pin。该文件当前**没有** `PuCfg` 行
  （`grep -n "PuCfg" tools/gates/type-cap-baseline.tsv` → rc=1，无输出），说明 `PuCfg` 目前为空 struct 未占 pin；
  B 新增承载类型后写 pin，会在台账里**新增一行**被后片阅读的债务项。
- **E2-b（对 B 不利）**：`tools/type_cap_report.py:23`——"a new `(module, type)` not in the baseline: `fields <= 12` and `methods <= 12`"。
  B 的承载 record 因此**受 12 字段帽约束**；ParseUnit 的 `(a)` 是 3 字段 + 1 个名字（`pe_inited`/`cname_rows`/`cname_src`/`cname_len`），
  余量足够，但 **Intern.h.ct 的 5 条 (a)（`g_ct_dir_ncname`/`g_iset`/`g_ilen`/`g_icap`/`g_icount`）与 Mem2Writes 的 2 条
  若合并进同一 record 则逼近帽值**——B 需按文件分 record，不能一刀切成"全局一个承载类型"。
- **E2-c（对 B 不利）**：B 的"新类型"要过 `oo-type-spec.tsv` / `types.tsv` / DDR 三处台账（第六片 `Diag` 的先例：
  加 1 字段就要改 `oo-type-spec.tsv` + DDR 节 + census），B 新增**类型**比 A 只加**字段**的台账面更大。
- **E2-d（对 B 不利，也是最硬的一条）**：`sh209-dg09-scope` §1.3 判 B（"本卡覆盖全部单例"）在本卡内不成立，
  理由之一是**"22 文件无 `get()`"**；本片 `ParseUnit.h.ct` 属于 `.h.ct` 家族，历史上被 `ParseEntry` / `ParseImpl`
  以静态路径调用，引入 `get()` 访问器正是第五片**刻意避免**的形态。B 需要一次明确的"允许本片引入 `get()`"的 D 授权。

### 有利于本席（A 的失效条件与 B 的可行性）

- **E2-1（D-117 ratchet 原文）**：`docs/decisions/D-117.md:17`——"**(b) 单例存储**（`struct X y` 值定义 ∪ `struct X *y` 句柄）：
  **只降不增（ratchet）**+ 逐条登记"。A 的 130→131 直接违反。
- **E2-2（D-117 快照仲裁原文）**：`docs/decisions/D-117.md:19-20`——"**此后任何片不得上调基线，上调即口径变更，须新 D**"。
  A 的"基线随片前/片后……记录"若把 130 改成 131，正是"上调基线"，须**新 D**；若不上调，则 gate 永久红（E1-2 实测）。
  **A 二者必居其一，没有第三条路。**
- **E2-3（立法基础：重开条件 #1）**：`docs/decisions/D-117.md:74` 起 §重开条件第 1 条 = "`b_mutable_defs` 或 `ns_stateful_types` 上涨"。
  与 `battle/sh209-dg09-scope/verdict.md` §3.6 第 1 条同文。**A 的形态逐字命中该条**（详见 §3 正面论证）。
- **E2-4（A 的产物与自述冲突）**：`wt-sh209-dg09g:tools/pucfg_state_check.py:22-23`、`wt-sh209-dg09g:test/ast/p209_pucfg_state.sh:23`
  两处成文声称 `(b)` 不涨 / 门禁保持绿；E1-2 实测 131 与两条 VIOLATION。**同一提交内自述否证自身。**
- **E2-5（`get()` 内 static 的合规先例）**：`selfhost/ct-ast/ast/StrPool.type.ct:42` 为 `get()` 内 `static struct StrPool *pool`；
  `sh209-dg09-scope/verdict.md` §1.5 与 D-117 §"前五片已交付形态一律合规"明写"**`get()` 内的 `static` 属函数作用域，不计入 (a)/(b)**"。
  → 这是 B 的**机制成本为零**的机检依据：只要承载 record 由 `get()` 返回，`(b)` 不涨、ratchet 不动。
- **E2-6（A 的"必然"用词与源码不符）**：`selfhost/ct-ast/grammar/ParseUnit.h.ct:83,94-96` 四条 (a) 的**全部**读者/写者都在
  `:108-209` 区间（`grep -n` 实测：108/109/110/111/113/129/182/184/185/186/208/209），而 `pub struct PuCfg` 定义在 **`:214`**；
  四条 `(a)` 的**声明**在 `:83,94-96`。即"读者在定义前、声明亦在定义前"**同时**成立，所以 A 的困境是
  **"声明必须前移而记录体必须在后"**这一**自选拓扑**造成的，不是语言事实。
- **E2-7（A 自认需要前向声明，最新编译器成立、旧 seed 不成立）**：`wt-sh209-dg09g:selfhost/ct-ast/grammar/ParseUnit.h.ct:87-88`
  为 `struct PuCfg;` + `static struct PuCfg g_pucfg;`；同文件 `:221-223` 注释自述
  "The body follows the pre-scan helpers: the tree is also read by the frozen seed … a body that precedes the store would read as
  an opaque temporary"。**A 依赖的正是 `battle/sh209-dg09-ab/question.md` 自己说"旧 seed 不成立"的那条路径**——A 成立 = 接受一条已声明不可移植的形态。

---

## 3 正面论证：A 成立是否等于「ratchet 形同虚设」？

这是 lead 点名要求正面回答的题。本席的答案是：**是，而且不是"削弱"，是"自我作废"**——理由分四步，每步可独立驳倒。

**第一步：ratchet 的判据单一，A 命中的正是它唯一的那条。**
D-117 `:17` 的 (b) 只有一条判据——数值不涨；D-117 `:74` 的重开条件 #1 只有一条判据——数值不涨。
`(b)` 没有第二个维度（登记表 E4 是"与扫描 diff=0"，只保证"数了"，不保证"少了"）。
因此 **"130→131" 在 D-117 里不存在中间解释**：它要么是违规，要么该条款不是条款。

**第二步：A 请求的"口径内定向 +1"没有可判定的边界，因而不是口径而是特权。**
任何上涨都可以被同一句式合法化："本项属实例化收敛，故记作口径内定向 +1"。
——本席用 E1-4 的夹具说明这不是修辞：**同一改动可以写成 4→0 且 (b)+1（A），也可以写成 4→0 且 (b)+0（B）**。
当"必然 +1"被实测证伪后，A 的"定向"就失去唯一性判据，只剩"我这次想涨"。
`sh209-dg09-scope` §3.6 第 6 条给出的正是**这类条文的失效形态**（"以未修缺陷为通过证据"），同源推理。

**第三步：A 同时废除"不得上调基线"，使 ratchet 连记账层都不剩。**
设 A 成立并落成先例。下一次上涨（例如 `Intern.h.ct` 的 5 条 (a)，E2-b 已显示它更可能撞 12 字段帽）：
DEV 只需再说一次"口径内定向 +1"→ 131→136。**基线的唯一作用就是在有人想涨时拦住他**；
当"想涨"本身成为合规理由，基线文件退化为**当前值的抄写**（`b_mutable_defs  N` 永远等于实测 `N`）。
此时 E2 判据在形式上仍然"通过"，但**通过率恒为 100%，与代码是否退步无关**——这就是"形同虚设"的技术定义，
也正是 §1.2 中 `ns_behavior` 被 REV F3 剔除的**同一罪名**（"恒真、不可证伪"）。
**A 主张者不能一边援引 F3 剔除 `ns_behavior`，一边亲手把 `b_mutable_defs` 变成第二个 `ns_behavior`。**

**第四步：A 不是"二选一里的次优"，而是"把已交付的六片一并追溯为可疑"。**
前六片的共同形态是"(a)↓ 而 (b) 恒 130"（E1-5）。若 A 的"实例化收敛必然 +1"作为规律成立，
则前六片**每一片都少记了一个不存在的 +1**，六片累计应为 130+6=136——但 `--register` 六次都是 diff=0、六次都是 130。
这说明：前六片**没有发生** A 声称的"必然"，它们用**已有记录承载**（`LirPrinter.k`、`EmitModes.slice_used`、`Diag.deny_deprecated`）
——**A 的"必然"只在"必须新建文件作用域存储"时才出现**，而 ParseUnit 恰恰**不需要**新建（E1-4/E2-5）。

> 因此正面结论：**A 成立 ⇔ ratchet 形同虚设**。两者不是"倾向"关系，而是"若且唯若"：
> 接受一次"口径内定向 +1"= 放弃唯一判据；放弃唯一判据 = ratchet 不再约束任何人。
> 若 EDITOR 认为 A 可采，则应同时在 D 里**明文废除 E2 与重开条件 #1**，而不是保留它们在台账上继续显示绿色——
> 一个显示绿色而永不生效的门禁，比没有门禁更坏。

---

## E3 — 可证伪预测（本席自设的失分点）

- **P1（B 可行，可立即检验）**：把 `wt-sh209-dg09g` 的 `static struct PuCfg g_pucfg;`（`:88`）改为 `get()` 内 static 句柄，
> 则 `python3 tools/check-dg09-scope.py --class b` 回到 `b_mutable_defs=130 baseline=130 … ratchet ok`，`--register` 回到 `diff=0`，
> 而 `--class a` 仍为 7（ParseUnit 4 条已清）。
> **若本席此预测失败（(b) 仍为 131），本席关于"B 不涨"的全部论证作废，退守 C 并撤回 §3 第四步。**
- **P2（A 不可局部化）**：若 A 成立并被写成口径，则在**下一个**触及 `(a)` 的片（`source/Intern.h.ct`，5 条 (a)）
> 必然出现第二次"定向 +1"（因 E2-b：5 条 (a) 合进单 record 将逼近 12 字段帽，最省的做法是再建一个文件作用域 record）。
> **若 Intern 片能在不涨 (b)、不改基线的前提下清零 (a)，本席"ratchet 形同虚设"的推断被实质削弱**（至少证明 A 可局部化）。
- **P3（type-cap 不构成 B 的否决点）**：按 `tools/type_cap_report.py:23`，本片承载 record 为 4 字段 ≤ 12、方法数 0 ≤ 12，
> 加 pin 行后 `bash tools/oo-gates.sh` 4/4 仍绿。
> **若 type-cap 因新增类型转红（需 `--amend` 或抬高既有 pin），本席承认 B 的代价高于估计，退守 C。**
- **P4（A 的成文自述与产物冲突可被第三方复现）**：任何人在 `wt-sh209-dg09g` 跑 E1-2 三条命令，
> 都会看到 131/VIOLATION/diff=4，而 `wt-sh209-dg09g:tools/pucfg_state_check.py:22-23` 写着"stays green"。
> **若有人能在该树上跑出 diff=0 且 b=130，本席 E1-2 作废，本节全部结论撤回。**

---

## E4 — 代价量化（三方案并列，含本席自己主张的代价）

单位=定义（D-117 §3.1）；工时以"第六片 `Diag` 实测"为基准片（1 文件、6 处使用、type-cap 恰好不越 pin）。

| 维度 | **A（无条件）** | **B（承载 record + `get()`，本席主张）** | **C（暂缓 + 改写重开条件）** |
| --- | --- | --- | --- |
| `(a)` 本片 | 11 → 7（仅 ParseUnit 的 4 条） | 11 → 7（同左） | 11（不动） |
| `(b)` 本片 | **130 → 131（+1）** | **130 → 130（+0）** | 130（不动） |
| `b_mutable_defs` 基线 | **须改为 131**（= 上调，须新 D） | **不动**（130） | 不动 |
| D-117 修订量 | 改 §裁定 :17 + §快照仲裁 :19-20 + §重开条件 :74 共 **3 处核心条文** | 只在 §重开条件加 1 条"record 允许新建"的**放宽**（不需改 ratchet） | 加 1 条"`(a)`↔seed 自举阻塞"重开条件 + 卡面阻塞项 |
| 门禁转红项 | `--class b` 与 `--register`（E1-2 实测 rc=1/rc=1） | 无（P1 可验） | 无 |
| seed 重签 | 需（`:87-88` 前向声明形态在旧 seed 不成立，E2-7） | 需（同左，`get()` 形态是本席新增的最大不确定性） | **不需要** |
| 新增类型 | 0（但把 `PuCfg` 从空 struct 变成有字段，`oo-type-spec` 仍需改） | 1（`struct PuCfg` 加字段 或 `struct CtCNameScan`） | 0 |
| type-cap | `PuCfg` 无 pin（E2-a），加 4 字段后虽 ≤12 但**首次占 pin** | 同左 + 若另起类型则**两个 pin** | 0 |
| 台账改动面 | `oo-type-spec` + DDR + census（≈ 第六片量级） | 同左 + `type-cap-baseline.tsv` 新行 | 0 |
| 工时估计 | **1 基准片**（但额外含 D-117 修订 + 评审，约 +0.5 片） | **1.5 基准片**（含 `get()` 形态验证与 seed 两轮自举） | **0.2 片**（写阻塞项 + 改卡面措辞） |
| 对后续片的先例效应 | **负**：为 `Intern`（5 条）/`Mem2Writes`（2 条）开"定向 +1"通道，最坏累计 130→137 | **正**：给出"新建承载 record 不涨 (b)"的可复制模板 | 中性：不树立先例，也不解除阻塞 |

**A 的隐性代价（本席认为这是决定性的一项）**：A 用 **1 个定义**的永久上涨，换取**1 个文件**的 (a) 清零，
且把这 1 个定义永远留在账本最顶层（任何一个后人打开 `dg09-scope-baseline.tsv` 都会看到 131 这个"最高水位"）。
而 B 用 **0** 的上涨做到同一件事——**差额是纯收益，唯一代价是半小时的 `get()` 形态验证**。
本席不认为有任何理由为省这半小时去作废一条已连续履行六片的 ratchet。

---

## E5 — 对 A 最强论点的 steelman 与回应

**A 的最强论点（本席代拟，尽量写到最硬）**：

1. **"实例化必然产生持有者"**——DG-09 的目标是把"零字段 `Ns` 直接读写文件级状态"改为"真实例对象持有字段"。
   一旦状态成为字段，就**必须有人持有那个对象**；若对象是文件作用域值，那就是 (b)；(b) 上涨是**改造的物理结果**，
   而不是"引入新债务"。把改造的必然产物记作债务，等于用债务表惩罚正确方向。
2. **"(a)/(b) 的目标本就冲突"**——(a) 目标 0，(b) 只降不增。若某片不可避免地要在 (a) 与 (b) 之间做取舍，
   D-117 就是在要求"两个不能同时满足的条件都满足"，属于条文自身不完备；此时应修条文，不应卡片。
3. **"1 个定义的量级不构成风险"**——130→131 是 0.77% 的涨幅，而 `ns_stateful_types` 仍为 26、`--register` 可同步；
   与其为 1 个数字停顿，不如承认并记账，把力气放在真正的大头（21 处的 `EmitWriters`、11 处的 `Module`）。
4. **"B 引入 `get()` 反而偏离 A′"**——D-116 已因 ctc `static` 接收者缺陷限定形态；再引入 `get()` 访问器，
   等于把第五片刻意避开的形态请回来，风险高于 1 个定义的账面涨幅。

**本席回应（逐条）**：

1. **"必然"已被实测证伪，不是哲学分歧**。E1-4 的夹具在同一工具下量出"record 在 `get()` 内 = `(b)` 0"。
   论点 1 的前提是"持有者必须在文件作用域"，而 E2-5 表明这一前提在 HEAD 上已有合规先例（`selfhost/ct-ast/ast/StrPool.type.ct:42`），
   且 D-117 原文**逐字**豁免该形态。**"必然"二字应改为"若不改持有方式则必然"——那就不再是 A 的论据，而是 B 的说明。**
2. **"(a)/(b) 目标冲突"是问题陈述，不是 A 的授权**。D-117 从未写"(a) 的推进优先于 (b) 的 ratchet"；
   条文不完备时的正确处置是**按 §7.10 出 D 或 open-question**（= C 的程序），不是由实施方自行挑选哪条判据让步。
   本席恰恰主张**条文需要修**——但修成"允许新建承载 record 且 `(b)` 不涨"（B），而不是"允许 `(b)` 涨"（A）。
3. **0.77% 的量级论证不成立，因为 ratchet 的敌人不是量级而是方向**。数值门槛只保护"上涨但幅度小"这一类，
   而这恰恰是"想涨"最常出现的形态（本片就是 1）。**若 1 个定义的上涨可豁免，豁免的门槛就在人手里，不在条文里**；
   真正的大头（`EmitWriters` 21 条、`Module` 11 条）**在 (b) 迁移片**、不在本片，本片省下的 1 个定义对它们毫无帮助——
   **A 甚至没有在帮"大头"**，它只是在帮本片走一条更省事的路。
4. **"B 引入 `get()` 偏离 A′"是唯一有实质分量的质疑，本席承认并据此把它降为 B 的**待验项**（P1）。
   但请注意两件事：(i) D-116 的缺陷是"`static` 方法经实例句柄调用"，**不是**"`get()` 本身"——
   第六片 `Diag` 与第一片 `StrPool` 都在用 `get()`/静态路径且已交付；(ii) 若 `get()` 形态确有风险，
   正确的处置仍是 **C（暂缓 + 把 `get()` 形态写成阻塞项/重开条件）**，而不是 A——
   **A 把风险换成了一条永久失效的 ratchet，C 只把风险换成一周的排期。**

> **本席认输条件（steelman 层面的正面让步）**：
> 若 A 主张者能证明 —— (i) 本片承载 record **无法**由 `get()` 内 static 持有（给出 HEAD 上可复现的编译或语义阻断，
> 而非 `.h.ct` 惯例），且 (ii) 该阻断同样**无法**用已有记录承载（如复用 `PuStream`/`PuTables` 之类既有 struct），
> 则"必然 +1"成立，本席转为支持 C（暂缓 + 修 D-117 重开条件），**仍不支持 A 的无条件形式**——
> 因为即使 +1 必然，也应先修条文再由 D 授权，而不是让实施方在片内自行豁免。

---

## 4 A 的逐条失效条件（本席要求的可判定清单）

A **仅当下列全部成立**时才可采；任一条被满足即为 A 的失效条件：

| # | 失效条件（满足任一即 A 不成立） | 判定方式 | 现状（本席实测） |
| --- | --- | --- | --- |
| **F-1** | 存在不涨 `(b)` 即可清零本片 `(a)` 的实现 | E1-4 夹具 + P1 | **已满足 → A 失效**（`get()` 内 record = (b) 0） |
| **F-2** | `(a)` 的读者/写者并非必须位于"声明之后、记录体之前" | E2-6 `grep` 实测 | **已满足**（4 条 (a) 的读者全在 `:108-209`，均可整体搬入既有 struct） |
| **F-3** | 本片可复用**既有** record 承载（不新建类型、不新建文件作用域存储） | 对照第四/五/六片的"收进已有记录" | **待 DEV 证明不可能**；本席认为 `PuCfg` 已存在（`:214`，空 struct），加字段即"复用已有类型" |
| **F-4** | A 的产物使任一 D-117 硬门禁由绿转红 | E1-2 / E1 退出码表 | **已满足 → A 失效**（`--class b` 0→1、`--register` 0→1） |
| **F-5** | A 的产物与其自身成文声明冲突 | E1-3 / E2-4 | **已满足 → A 不合格**（自述"stays green"，实测红） |
| **F-6** | A 需改 `dg09-scope-baseline.tsv` 或豁免重开条件 #1 | E2-1/E2-2 | **已满足 → A 须新 D**（不是片内可决事项，超出本 battle 可以裁定的范围） |
| **F-7** | A 依赖的形态在旧 seed 下不成立（自举不可移植） | E2-7 / `battle/sh209-dg09-ab/question.md` 自述 | **已满足**（A 的前向声明路径即此形态） |
| **F-8** | 前六片已证明"实例化收敛"不必 +1 | E1-5 / D-117 §片记录 | **已满足**（六片恒 130，diff=0） |
| **F-9**（对 B 的对称失效条件） | type-cap 因新类型转红、或 `get()` 形态出现 P1 预测的失败 | P1 / P3 | **待测**；若满足，**本席退守 C，仍否 A** |

> 请 EDITOR 注意：**F-1/F-4/F-6 三条是本席认为足以独立否定 A 无条件形式的依据，且都是可当场复跑的机检事实，
> 不依赖对"形同虚设"的价值判断。** §3 的哲学论证只在 F-1 被推翻后才成为主论据。

---

## 5 席位结论（供 EDITOR）

1. **否 A 的无条件形式**（`battle/sh209-dg09-ab/question.md:24-25`）：其唯一成文依据"必然 +1"被 F-1/F-8 实测证伪，其产物使两个硬门禁转红（F-4），
   且须上调基线或豁免重开条件 #1（F-6），二者均超出片内权限。
2. **主张 B，但收窄为"承载 record 不落文件作用域"**：`struct PuCfg` 加字段 + `get()` 内 static 持有；
   `(a)` 清零、`(b)` 恒 130、基线不动、`--register` diff=0。B 的**类型新增**应尽量避免——
   用既有 `PuCfg` 加字段即"复用已有记录"，与第四/五/六片同形，可同时避开 E2-a/E2-b 的 type-cap 新增 pin。
3. **退守 C**：若 P1 或 P3 失败（`get()` 形态受阻或 type-cap 转红），本片暂缓，把"`(a)`↔seed 自举"写成卡面阻塞项，
   并在 D-117 §重开条件新增一条**方向性**条款："`(a)` 片若只能以新建文件作用域存储清零，须先由新 D 授权承载 record 形态"。
   ——注意这条是**放宽形态**，不是**放宽数值**；ratchet 的数值面在任何分支下都不动。
4. **无论采 B 或 C，均不得采 A**：A 是三者中唯一以"废除唯一判据"为代价的方案（§3 正面论证）。

- 本席未修改任何源码 / 卡 / 主规范；`/tmp` 夹具已删除（`rm -rf /tmp/dg09ab_fixture`）。
- 证据复跑入口（EDITOR 可逐条验证）：E1(1)(2)(5) 为仓库内只读命令；E1(4) 的夹具请按 E1-4 的两段源码在 `/tmp` 重建，
  `--root` 指向夹具根即可；F-1 的独立验证即 P1。
