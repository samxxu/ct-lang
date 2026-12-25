# battle/sh220-ops-naming 主张席（DEV）—— 方案 B：本窗口只守已落的 13j，D-37 折叠后再给存活多实现 trait 出角色名

## 立场摘要

我主张 **B**：

1. **本窗口（12-23～01-16 审计窗）只保留已落地的 `trait 名 ∩ 类型名 = ∅` 门禁**
   （D-105 四对限时白名单 + `tools/check.sh trait-names` / check-all **13j**）。
   **不改 160 个 `Ops` trait 的任何名字**，不新增 `Ops` 后缀门禁，不改源码 / seed / 卡 / 规范。
2. **等 D-37 单实现接缝 trait 折叠落地后**，只对**存活的多实现 trait**（HEAD 上仅
   `FieldRowOps`，2 impl）由 ARCH 出角色名、DEV 改名；折叠后再决定是否把“不得以 `Ops`
   结尾”纳入 13j（零例外）。
3. **改写 SH-220 的验收 / 窗口 / 触发**，把“160 个现在改名”改成“本窗守门禁 +
   D-37 后按存活集处置”，触发与 owner 写死，避免卡与 master-schedule / D-37 / D-41
   的窗口继续互相矛盾。

理由一句话：**159/160 个 `Ops` trait 正是 D-37 折叠要删除的对象**（D-39 说单实现 trait
应为固有 impl），现在改名等于先给一批将被删除的 trait 付 160 个名字的改名费与 seed 重签费；
而唯一真正会留下、真正值得角色名的 `FieldRowOps`，应当等折叠把 159 个噪声清掉之后单独处置，
这样一次就能得到 `Ops`=0 的终态。B 与 battle `sh219-trait-names` 判 B 的形态一致：
当前窗落“可机械核对的桥”，终态交给 D-37；D-105 也是这么写的。

## B 的具体处置（卡面改写草案，本轮只写 claim，不实施）

**窗口**（替换 `issues/selfhost/sh220-trait-ops-naming.md:18`）：

- 本审计窗（12-23～01-16）：只保留 13j + D-105 白名单，**不占独立窗、不改源码/seed**；
- 命名窗改为**触发式**：D-37 折叠落地后，对存活多实现 trait 出角色名并改名；不再使用
  “LANG-73 收口（03-06）之后独立开批”或“仅段 0”，也不与 SH-209 01-19～23、D-37 设计
  01-27～02-06 抢窗；D-37 未落地则本卡不耗窗、不阻塞其他批次。

**验收**（替换 `issues/selfhost/sh220-trait-ops-naming.md:87-91`）：

1. **当前窗（已落）**：`bash tools/check.sh trait-names` 输出
   `trait-name: OK (... 4 whitelisted D-105 pair(s))`；13j 在 `selfhost/check-all.sh` 为硬门；
   4 对白名单同时满足单实现 / 内联 `.type.ct` / 无 `.trait.ct`（陈旧白名单判红）。
2. **触发后（D-37 落地）**：对存活多实现 trait（HEAD 上仅 `FieldRowOps`，届时以实跑 census
   为准，含 D-41 晋升出来的真 trait）由 ARCH 出角色名，DEV 改名；完成后
   `Ops` 后缀 trait 数为 0、`trait 名 ∩ 类型名 = ∅`、13j 绿（D-105 四对已随折叠删除、
   白名单清空）、seed 重签两轮逐字节；
3. **不新增** `Ops` 后缀门禁进入本窗：现在落它要么得给 160 个名字开白名单（折叠后整批陈旧），
   要么等于 A；故推迟到折叠后以零例外形式落。

**触发**：

- **主触发**：D-37 单实现接缝 trait 折叠落地（可观测等价：`selfhost/ct-ast` 的 `pub trait`
  数从 181 降到存活多实现集；或 `Ops` 后缀 trait 数 ≤ 1）；
- **次触发**：任一 trait 出现第二实现（D-39 晋升），若它仍以 `Ops` 结尾，立即开本卡命名；
- **复核**：D-41 的 `DiagnosticSink` / `PkgFetcher` 晋升（01-22～28）会改变多实现集，
  但它们是角色名 trait，不属于 SH-220 改名对象；触发时以实跑 census 为准。

## E1 — 命令与原始输出

**事实基线（HEAD `4f165b931`，`selfhost/ct-ast`）**

```console
$ git rev-parse HEAD
4f165b93145ab35375402c87927b77446c20b6e0

$ python3 - <<'PY'
import glob,re,collections,sys
sys.path.insert(0,'tools')
from dogfood_metrics import strip_comments_and_literals
traits={}; impls=collections.Counter(); traitfile={}
for f in glob.glob('selfhost/ct-ast/**/*.ct',recursive=True):
    s=strip_comments_and_literals(open(f,encoding='utf-8').read())
    for m in re.finditer(r'(?m)^[ \t]*(?:pub[ \t]+)?trait[ \t]+([A-Za-z_]\w*)',s):
        traits[m.group(1)]=f; traitfile[m.group(1)]=f
    for m in re.finditer(r'(?m)^[ \t]*impl[ \t]+([A-Za-z_]\w*)[ \t]+for[ \t]+',s):
        impls[m.group(1)]+=1
ops=[n for n in traits if n.endswith('Ops')]
print('trait total:',len(traits))
print('Ops suffix:',len(ops))
print('single-impl Ops:',sum(1 for n in ops if impls[n]==1))
print('multi-impl Ops:',[(n,impls[n]) for n in ops if impls[n]>1])
print('all multi-impl:',[(n,impls[n],traitfile[n]) for n in traits if impls[n]!=1])
PY
trait total: 181
Ops suffix: 160
single-impl Ops: 159
multi-impl Ops: [('FieldRowOps', 2)]
all multi-impl: [('FieldRowOps', 2, 'selfhost/ct-ast/symbols/FieldRow.trait.ct')]
```

（必须先去注释再数：原始文本里注释含 `impl ParseOps for Parser` 等字样，不去注释会误报
`ParseOps` / `ParseDeclOps` / `StmtOps` 各 2 impl；`rev-parse` 与去注释统计均已实跑。）

**13j 门禁已落且当前为绿**

```console
$ bash tools/check.sh trait-names
trait-name: OK (trait/type intersection = EmitInvariant, ExprBinding, ExprTraitInst, ExprTry; 4 whitelisted D-105 pair(s))
$ echo $?
0

$ grep -n 'banner "13j' selfhost/check-all.sh
207:banner "13j) trait naming gate (SH-219/SH-220, D-105)"
```

**窗口冲突的原始行**

```console
$ sed -n '18p' issues/selfhost/sh220-trait-ops-naming.md
| 窗口 | **LANG-73 收口（03-06）之后独立开批**；或仅在段 0（02-09～13） |

$ grep -n "12-23～01-16 批间\|01-19～01-23\|01-27 ～ 02-06" docs/planning/master-schedule.md
134:| 12-23～01-16 批间 | **审计面小卡随批穿插**：…SH-218/219/220（trait 三连）…
135:| **01-19～01-23** | **SH-209** 架构卫生 backlog（**D-64 提前，原 04-27～05-08 腾空**…）
181:| 01-27 ～ 02-06 | **变盘点登记表 + ADT/match 采用基线**（[D-39]…ARCH）：四个真 trait 候选评审（DiagnosticSink / PkgFetcher 晋升 → SH-209 窗…
```

## E2 — 锚点（含不利于己方）

**【事实：B 的前提成立】**

- `issues/selfhost/sh220-trait-ops-naming.md:82`：门禁已落、`trait-name: OK`；“159 个 `Ops`
  trait 的改名与 ARCH 最终名单仍待做”。
- `docs/reviews/2026-12-17-trait-usage-survey.md:59-61`：多实现 trait 全仓仅 `FieldRowOps`；
  “其余 180 个 trait 全部具备折叠为固有 impl 的条件（D-37 SH-209 窗实施）”。
- `docs/planning/task-dispatch-2026-12-13.md:84`：D-37“单实现接缝 trait 折叠为固有 impl”，
  “实施归 SH-209 窗”“与 LANG-73 迁移解耦”。
- `docs/planning/task-dispatch-2026-12-13.md:82`：D-39 “trait 随第二实现诞生；单实现=固有 impl”。
- `docs/planning/task-dispatch-2026-12-13.md:83`：D-38 “SH-209 窗按 D-37 折叠 180 个单实现 trait”。
- `docs/planning/task-dispatch-2026-12-13.md:80`：D-41 “DiagnosticSink 晋升改挂 01-22～28；
  PkgFetcher 晋升维持 SH-209 窗；折叠（D-37）维持其后”。
- `docs/planning/master-schedule.md:96`：D-64 把 SH-209 提前到 01-19～23，并把
  SH-218/219/220 放进 12-23～01-16 审计小卡窗（`:134`），与卡面 `:18` 的 03-06 之后冲突。
- `docs/decisions/D-106.md:72`：“`FieldRowOps` 的 D-37 改名归 SH-220”，是 B 保留本卡而非
  C 关闭本卡的直接文本依据。
- `selfhost/check-all.sh:207-208`：13j 已接线；`tools/gates/trait_name_check.py:51`
  `WHITELIST` 冻结为 4 对。

**【不利于己方】**

- **折叠可能很久才发生，B 的 160 个 `Ops` 名字就长期留着**：
  `docs/decisions/D-105.md:51-52` 明说 C “为正确终态，但 J-6 不闭合……折叠还依赖 HEAD 不具备的
  ctc 固有方法递归”。B 把命名完全挂在这个未落地的折叠上，若 D-37 延期，B 等于把
  USER 2026-12-17 “禁用 `Ops`” 的裁定无限期后推；这是 B 真实的时间风险。
- **owner / 窗口文本互相矛盾**：`selfhost/ct-ast/symbols/FieldRow.trait.ct:5` 的注释写
  “trait 名由 D-37 改名批次处理”，而 `docs/decisions/D-106.md:72` 写 `FieldRowOps` 改名归
  SH-220。B 的触发交付物恰是这唯一存活 trait 的名字，当前源码注释却把它记在折叠批头上；
  B 必须请 ARCH 在 D-37 实施窗对齐，否则触发后 owner 不清。
- **本窗 B 没有产生新的源码动作**：`docs/planning/master-schedule.md:134` 把 SH-220 列入
  12-23～01-16 审计窗，而 B 的“本窗交付”只是已由 HEAD `7cac64fe8` 落地的 13j 与卡面文本
  改写。若裁判要求“本审计窗必须有新交付”，B 会被认为接近 C 的“等”。
- **D-105 四对白名单会在折叠时变陈旧**：`docs/decisions/D-105.md:38` 规定折叠删除 4 对中任一
  trait 即失效，而 `tools/gates/trait_name_check.py` 对陈旧白名单判红；D-37 折叠与 D-105
  白名单删除必须同批，否则 13j 变红——这是 B 保留门禁带来的额外协同成本。

## E3 — 可证伪预测

1. **折叠后的存活集**：D-37 折叠落地且未执行 SH-220 命名时，`selfhost/ct-ast` 的
   `pub trait` 中 `Ops` 后缀恰为 **1** 个（`FieldRowOps`）；若非 0 或出现另一个 `Ops`
   多实现 trait（且不是触发后新增的第二实现），说明 B 的“存活集 = 多实现集”判断错。
2. **陈旧白名单会让 13j 变红**：若 D-37 删掉 4 对单实现 trait 而不改
   `tools/gates/trait_name_check.py`，`bash tools/check.sh trait-names` 必以非 0 退出并报
   陈旧白名单；因此“折叠 + 白名单清理”必须同批。这是可机械复跑的预测。
3. **A 的改动会被折叠删除**：若本窗实施 A，折叠完成后 `git diff` 里至少 159 个改过名的
   trait 名不再存在（对应 `docs/reviews/2026-12-17-trait-usage-survey.md:59-60` 的 180）；
   若实测这 159 个名字在折叠后仍存活，则 B 的“159/160 会被删除”前提被推翻。
4. **B 的失败条件**：若 D-37 折叠已落地、SH-220 触发也已到期，而 `Ops` 后缀 trait 仍 >0
   且没有 ARCH 角色名记录，则 B 失败（应转为 A 或新开命名窗）；若 D-37 长期不落地且
   `Ops` 后缀仍为 160，则 B 的“等待”成本兑现，应允许在下一窗口复议 A。

## E4 — 代价量化

**A（现在改 160 个名字）**：

| 项 | 实测 |
| --- | --- |
| 改名对象 | 160 个 `Ops` trait；其中 **159 个单实现**、在 D-37 折叠范围内（D-38 记 180 个单实现） |
| `selfhost/ct-ast` | 160 个名字共 **536** 处 token / **40** 个 `.ct` 文件 / 482 行 |
| `test/` | **144** 处 / 15 个文件 / 123 行 |
| `bootstrap/ct-ast` 种子 | **4196** 处子串 / **68** 个文件 / **1618** 个不同 C 标识符；seed = 128 `.c` + 130 `.h` |
| seed 重签 | `check-seed` 两轮逐字节 + `p88_metrics` 重 pin；D-37 折叠后同一批名字还会再经历一次 seed 变更 |
| 与 D-37/D-39 冲突 | 159/160 改名对象按 D-37 折叠删除、按 D-39 不应作为 trait 存在；A 把名字给了即将删除的声明 |
| 命名权威未定 | `issues/selfhost/sh220-trait-ops-naming.md:85` 仍写“最终名单由 ARCH 出表” |

计数的命令与输出（去注释后按 160 个名字子串统计，含生成 C 符号）：

```console
$ python3 - <<'PY'
import os,re,glob,sys
sys.path.insert(0,'tools')
from dogfood_metrics import strip_comments_and_literals
names=set()
for f in glob.glob('selfhost/ct-ast/**/*.ct',recursive=True):
    s=strip_comments_and_literals(open(f,encoding='utf-8').read())
    for m in re.finditer(r'(?m)^[ \t]*(?:pub[ \t]+)?trait[ \t]+([A-Za-z_]\w*)',s):
        if m.group(1).endswith('Ops'): names.add(m.group(1))
pat=re.compile('|'.join(map(re.escape,sorted(names,key=len,reverse=True))))
for root,label in [('bootstrap/ct-ast','bootstrap'),('selfhost/ct-ast','selfhost'),('test','test')]:
    occ=0; files=set(); ids=set()
    for dp,_,fs in os.walk(root):
        for fn in fs:
            f=os.path.join(dp,fn)
            try: t=open(f,encoding='utf-8',errors='replace').read()
            except: continue
            if pat.search(t):
                occ+=len(pat.findall(t)); files.add(f)
                for m in re.finditer(r'[A-Za-z0-9_]*('+pat.pattern+r')[A-Za-z0-9_]*',t): ids.add(m.group(0))
    print('%s: occurrences=%d files=%d distinct_c_ids=%d'%(label,occ,len(files),len(ids)))
PY
bootstrap: occurrences=4196 files=68 distinct_c_ids=1618
selfhost: occurrences=536 files=40 distinct_c_ids=160
test: occurrences=144 files=15 distinct_c_ids=98
```

**B（本窗只守 13j）**：

- 本窗源码 / seed 改动 = **0**；已落 13j 与 4 对白名单不重做。
- 卡面改写 = SH-220 的窗口 / 验收 / 触发三段（本 claim 给出草案）。
- 触发后改名 = **1 个 trait**（HEAD 上 `FieldRowOps`）：`selfhost/ct-ast` 7 处 / 3 文件，
  `test` 0 处，`bootstrap/ct-ast` 24 处 / 3 文件（`FieldRow.h` 等）；相对 A 的 536 处 / 40 文件
  约 1.3%。
- 依赖成本：D-37 折叠落地（含 13j 白名单 4 对清理、D-105 关闭）；owner 对齐
  （`selfhost/ct-ast/symbols/FieldRow.trait.ct:5` 与 `D-106:72`）。

**C（关闭并另开新卡）**：

- 本窗 0 源码；但 `docs/decisions/D-106.md:72` 已把 `FieldRowOps` 改名权明确留给 SH-220，
  关闭本卡会把这个唯一存活义务变成“未来新卡”，需 REQ/ARCH 重新立项；且
  `docs/decisions/D-105.md:51` 已指出 C 在当前窗 J-6 不闭合。

## E5 — 对 A、C 最强论点的 steelman 回应

**对 A 的最强论点**（steelman）：
“USER 2026-12-17 已裁定 `Ops` 禁用，SH-220 也被 D-64 放进当前审计窗；源码改名是机械活
（ARCH 出名单 + seed 重签），现在做能让 `Ops` 立刻归零、不把债拖进后续版本；而且
`docs/decisions/D-105.md:51-52` 说折叠依赖 HEAD 不具备的 ctc 固有方法递归——D-37 可能
拖很久，B/C 的等待没有确定期限。D-105 自己就是‘本窗先落命名机制’的先例。”

**回应**：A 的“立刻归零”是真实的，且 D-37 延期风险我也承认（见 E2）。但**代价与收益的
时间点错位**：A 的 160 个目标里 159 个是 D-37 折叠的删除对象（survey `:59-61`，D-38 记
180 个单实现）；按 D-39，这些单实现 trait 本就不该作为语言层 trait 存在。现在给它们改名，
不会留下任何一个可用的角色名机制：名字随声明一起被折叠删掉。反而要付一次 536 处源 +
4196 处 seed 符号的改动和两轮 seed 重签（E4），并在当前审计窗与 SH-195 的源码线
（master-schedule `:133` 12-23～01-16）争用；SH-220 卡 `:67-68` 自己写着“同时改会导致
收口红时无法区分迁移问题与改名问题”。D-105 的先例只覆盖 **4 对、16 行量级**的命名动作，
不等于 160 个 trait 全量改名（D-105 `:48-49` 也把 4 对的 A 列为“本窗不可核对”）。
因此 A 是“名单与窗口齐备时的备用路线”，不是本窗处置；这个定位与 `sh219-trait-names`
判决对 A 的定位一致。

**对 C 的最强论点**（steelman）：
“SH-220 的诉求（`Ops` 禁用）已被 D-37 折叠 + D-105 门禁在终态上完整解决：折叠删 159 个，
唯一存活的 `FieldRowOps` 已有 `docs/decisions/D-106.md:47` 的未来触发与
`selfhost/ct-ast/symbols/FieldRow.trait.ct:5` 的改名批次记录。留着 SH-220 只会产生一张
永远不可能按字面验收（160 个对象届时已不存在）的 open P3 卡；关掉它、留触发器，账更干净，
也避免 B ‘本窗什么都不做却占卡’的尴尬。”

**回应**：C 的终态判断对（`docs/decisions/D-105.md:51` 原话就说 C 是正确终态），但 C 在当前窗同样要解
J-6 的窗口矛盾：SH-220 卡 `:18` 写 03-06 之后，而 master-schedule `:134` 把它放进
12-23～01-16、`:135` 把 SH-209 提前到 01-19～23、`:181` 的 D-37 设计窗是 01-27～02-06；
“关闭”也需要改写卡面与触发，并不是零成本。更关键的是**关闭会孤立唯一存活义务**：
D-106 `:72` 明文把 `FieldRowOps` 的 D-37 改名归给 SH-220；而 D-37 折叠的是**单实现**接缝
trait，`FieldRowOps` 有 2 个真实 impl，不在折叠删除集里。C 等于在还有 1 个多实现 trait
以 `Ops` 结尾时宣布 USER “禁用 `Ops`” 已满足；新卡只是“将来也许有人开”，触发器若不写进
卡就没有主。B 不新增任何源码债，只把“存活多实现 trait 的角色名”这一件事留在有 owner、
有触发、有验收的 SH-220 上；这正是 `sh219-trait-names` 在 C 与 B 之间选 B 的同一理由
（当时 C 同样“终态正确但当前窗 J-6 不闭合”）。

## 判据对照（J-1…J-6）

| 判据 | B 的回应 |
| --- | --- |
| J-1 | 181 traits / 160 Ops / 159 single-impl；唯一多实现 `FieldRowOps`（2 impl）；D-37 折叠 180 个单实现（E1、E2） |
| J-2 | A 的改名点与 seed 量已量化：536 源 occ + 4196 seed occ；159/160 会被 D-37 再删（E4） |
| J-3 | 保留已落 13j + D-105 白名单；不新增 `Ops` 门禁（现在落要么 160 白名单、要么等于 A）；剩余缺口 = 存活多实现 trait 的角色名（触发后补） |
| J-4 | D-37 后由 ARCH 出角色名、DEV 改名；owner 见 D-106:72 与 SH-220；触发/验收写入卡面；无需本窗新增夹具，13j 白名单随折叠清理 |
| J-5 | SH-220 卡窗与 master-schedule/D-64/D-41 冲突；B 改写为触发式窗口，不再依赖 03-06/段 0，也不与 SH-209/D-37 窗抢资源 |
| J-6 | 与 USER 2026-12-17 一致：终态 `Ops`=0、角色名、`trait∩type=∅`；B 是到终态的桥，终态仍由 D-37 折叠 + 存活集命名完成 |
