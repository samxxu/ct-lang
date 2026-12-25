# battle/sh195-d2-acceptance 主张席（DEV）

- 主张：**B 的方向成立，但 B 现形不成立，必须按 B′ 修正后才可收口**。D2 当前窗的价值是把 95 处降到
  56（30 文件），扣除已证实的规则/门禁阻挡后，剩余收益已不抵语言与治理改造的代价；因此应把卡顶
  `:25` 与 `docs/planning/master-schedule.md:133` 的「`realloc` 直调归零」改写为「大表（行块/边表/状态表）容器化 +
  具名边界」，并以 SH-194 棘轮钉住 56。
- 但 checker 报告的三类事实必须如实入账：**12/10 切片账不实、pin 57 对 56、四处受阻簇 22 处仍是可增长
  表、三处阻挡「不可绕」未证、两场既有 battle 未裁三处阻挡、三条债卡尚未建卡**。这些事实使
  B 的**现形**（以「不可绕」+ 两场 battle 为授权依据、单方面改写口径）不成立；它们不使 B 的**方向**
  不成立，前提是补齐授权与账目（B′，见 §B′）。
- 若 EDITOR 坚持「授权与证据未齐前不得下调验收」：本席**改选 C**（补证补欠），明确反对 A 的现形
  （即在本窗以 56 记「未完成」并原地等三处阻挡解决）。理由与代价见 E4/E5。
- 本席未修改源码/卡/排期/规范/其他文件，只写本文件；未 commit/push。

## J-1…J-6 对照

| 判据 | 本席立场 |
| --- | --- |
| J-1 事实准确 | 56/30 文件、pin 57、12 对 10、4 簇 22 处均复核属实；收口记录的 12、pin、以及 4 簇「非射程」表述须更正 |
| J-2 三处阻挡是否不可绕 | `.type.ct` 禁自由函数、12 方法帽是真实规则/门禁；H7 是政策门禁；但「不可绕」未证（companion 有余量、私有静态方法已存在、H7 是决策级），不把「不可绕」作为 B 的依据 |
| J-3 口径改写的授权 | 无 REQ/REV/battle 授权：两场既有 battle 未裁三处阻挡；卡顶:25 与排期:133 仍写归零。**B′ 要求 REQ/REV 追签** |
| J-4 A 的代价 vs B 风险 | A 需 3 项跨切面语言/治理改造并另排窗；B 的风险是 22 处可增长表与 1 单位 pin 余量。B′ 以具名债 + 收紧 pin 控制风险 |
| J-5 D3/D4 现状 | D2 的裁定不依赖 D3/D4；但 SH-195 整卡仍不能 close（D3 命名逐字节、D4 match 口径未清） |
| J-6 可执行性 | B′ 的 owner/触发/文本改动见 §B′；D2 子项可在 REQ/REV 签字后关，整卡保持 open |

## E1 — 关键实物证据（命令 + 原始输出）

```console
$ git log --oneline -1
eb9239f56 docs(sh195): checker-sh195 未通过记录 + SH-230 表序回归修复说明

$ bash tools/check.sh libc-ratchet
libc-ratchet: OK (131 units, Mode 3; strcmp=1443 strlen=390 memcpy=86 memcmp=28 snprintf=0 malloc=66 realloc=56 free=491 void *=487)

$ grep -rl "realloc(" selfhost/ct-ast --include=*.ct | wc -l      # 文件数
30
$ grep -r "realloc(" selfhost/ct-ast --include=*.ct | wc -l        # 处数
56

$ grep -nE "Expr.h.ct|MapBuild.h.ct|StmtMatch.type.ct|StmtSwitch.type.ct|PkgLock.type.ct" tools/gates/libc-ratchet-baseline.tsv
39:selfhost/ct-ast/grammar/Expr.h.ct	146	22	1	0	0	3	6	10	22
57:selfhost/ct-ast/grammar/MapBuild.h.ct	18	4	3	0	0	0	5	0	9
70:selfhost/ct-ast/grammar/StmtMatch.type.ct	25	5	4	0	0	3	6	53	7
74:selfhost/ct-ast/grammar/StmtSwitch.type.ct	1	0	0	0	0	0	2	0	0
96:selfhost/ct-ast/pkg/PkgLock.type.ct	12	4	1	1	0	1	5	5	0
# 列序：path, strcmp, strlen, memcpy, memcmp, snprintf, malloc, realloc, free, void *

$ grep -v '^#' tools/gates/libc-ratchet-baseline.tsv | awk -F'\t' '{s+=$8} END{print "realloc pin sum="s}'
realloc pin sum=57

$ python3 - <<'EOF'   # 逐单元比较 pin 与实况
rows=[]
for ln in open('tools/gates/libc-ratchet-baseline.tsv'):
    if ln.startswith('#') or not ln.strip(): continue
    p=ln.rstrip('\n').split('\t')
    rows.append((p[0],int(p[7])))
diff=[(p,pin,sum('realloc(' in l for l in open(p))) for p,pin in rows if pin!=sum('realloc(' in l for l in open(p))]
print("mismatches:", len(diff)); [print(*d) for d in diff]
EOF
mismatches: 1
selfhost/ct-ast/grammar/StmtSwitch.type.ct 2 1

$ grep -c "realloc(" selfhost/ct-ast/grammar/StmtSwitch.type.ct
1

$ grep -cE '^\| [①-⑬]' issues/selfhost/sh195-dogfooding-d2d3d4-remainder.md
10
$ grep -n "已落地 12 个切片" issues/selfhost/sh195-dogfooding-d2d3d4-remainder.md
1084:**结果**：全树干净 `realloc(` 由 D2 开工时的 **95** 降到 **56**（30 文件）；已落地 12 个切片：

$ for f in grammar/StmtMatch.type.ct grammar/Expr.h.ct grammar/MapBuild.h.ct pkg/PkgLock.type.ct; do echo -n "$f "; grep -c "realloc(" selfhost/ct-ast/$f; done
grammar/StmtMatch.type.ct 6
grammar/Expr.h.ct 6
grammar/MapBuild.h.ct 5
pkg/PkgLock.type.ct 5

$ python3 tools/type_cap_report.py --type MatchGroupNs --type PkgLockNs --type StmtMatchNs --type MatchArmNs --type MapBuildNs --type ExprNs --type PkgLock
MatchGroupNs fields=0 methods=12 baseline=- delta=new
PkgLockNs fields=0 methods=12 baseline=- delta=new
StmtMatchNs fields=0 methods=4 baseline=- delta=new
MatchArmNs fields=0 methods=7 baseline=- delta=new
MapBuildNs fields=0 methods=4 baseline=- delta=new
ExprNs fields=0 methods=10 baseline=- delta=new
PkgLock fields=1 methods=0 baseline=- delta=new

$ grep -nE "Expr.h.ct|MapBuild.h.ct|Parser.h.ct" tools/gates/source-audit-baseline.tsv | grep H7
51:selfhost/ct-ast/grammar/Expr.h.ct	H7	1
# Parser.h.ct / MapBuild.h.ct 无 H7 行（当前基线 0）

$ grep -rln "LANG 债\|治理债\|companion 方法可单元私有" issues/lang
grep_exit=1   # 无匹配：三条债卡未建
```

补充锚点（均为本席复核过的事实）：
- 收口记录自承「三处结构性阻挡……均不可绕」（卡 `:1099`）与「其中相当部分是非容器化对象」（卡 `:1111`），
  但同页 `:1109` 又把 4 个受阻簇列入剩余 56；两句话对 22 处**互相矛盾**。
- 两场 battle `battle/symrows-private-helper/verdict.md`、`battle/d2-charstr-ratchet/verdict.md`
  只裁 `Symbols` 单点 grower / 私有 helper 语言债登记 / `void *` 形参；全文无 `.type.ct` 自由函数规则、
  12 方法帽、H7 的裁决。
- checker 报告 `.temp/checker-sh195-report.md` 确认：切片⑨/⑪/⑬受阻未落；pin 合计 57、实测 56；
  4 簇 22 处仍是可增长的行/文本表；H7 是政策而非语言不可能；D2「未通过」；建议保持 `open`、
  新开 battle 再裁「不可绕」。

## E2 — 不利于己方（如实列出，不隐瞒）

以下每一条都是**不利于己方（主张 B）**的事实，均带 file:line 或命令证据，逐条入账。

1. **切片账 12/10 不实**：`issues/selfhost/sh195-dogfooding-d2d3d4-remainder.md:1084` 写「已落地 12 个
   切片」，同表只有 10 行已落地提交（`grep -c` = 10）；⑨/⑪/⑬ 是受阻未落。B 现形以此记账不可用，
   B′ 必须改为 10，并把 ⑨/⑪/⑬ 的阻挡状态单列。
2. **pin 57 对 56，有 1 单位余量**：`tools/gates/libc-ratchet-baseline.tsv:74` 的 `StmtSwitch` 行
   `realloc=2`，实况 1；其余单元逐条相等（唯一 mismatch）。所以「SH-194 棘轮继续钉住 56」在现 pin
   下不成立——`StmtSwitch` 回涨 1→2 仍绿。B′ 必须把该行改成 1，使 pin 合计=56、逐单元无余量。
3. **4 个受阻簇 22 处仍是可增长表**：`StmtMatch` 6（`:196` 文本缓冲、`:322` `PatGroup` 行、`:374`
   `PatBind` 行、`:1075/:1079/:1083` 三张 `const char **` 指针行）、`Expr.h.ct` 6、`MapBuild.h.ct` 5、
   `PkgLock.type.ct` 5（共 6+6+5+5=22）。这与收口记录新口径「大表容器化 + 边界」里「相当部分是非
   容器化对象、本就不在射程」（`:1111`）冲突：这 22 处既不是「已容器化」，也不是「非容器化对象」，
   而是**明确可增长的大表**。B′ 不能把它们算作「边界外自然剩余」，只能登记为「已接受债务」。
4. **「三处阻挡均不可绕」未证、且与反证并存**：`.type.ct` 禁自由函数与 12 方法帽是真实规则/门禁，
   但同一单元其它 companion 仍有余量（`StmtMatchNs=4`、`MatchArmNs=7`、`MapBuildNs=4`、`ExprNs=10`、
   `PkgLock=0`；私有静态方法已存在，`LineIndexNs::push`），H7 也只是 `source_audit` 的政策基线
   （`Expr.h.ct` 现基线 H7=1）。因此三处阻挡中只能确认两处是硬规则、一处是政策；「不可绕」不能作为
   下调验收的依据。B′ 只用「成本—收益 + 显式授权」作为依据，若保留「不可绕」措辞则须新开
   battle `sh195-d2-residual` 取得裁决。
   **更不利的反证**：本席自己的切片⑩在 `.type.ct` 内用 `static int ensure_label_rows(...)`
   （`selfhost/ct-ast/grammar/StmtSwitch.type.ct:120-123`），切片⑫用
   `AmalgamWriterTextNs::amal_rows_grow`（`selfhost/ct-ast/build/AmalgamWriter.h.ct:80`）绕开
   自由函数与 H7；ARCH 另给出 `PkgLockNs` 在现有 12 个方法内改出通用 grower（不改方法数）、
   `StmtMatchNs`/`ExprNs`/`MapBuildNs` 用余量的绕法（尚未编译验证）。所以「不可绕」只在「往满额
   companion 加方法 / 新自由函数」的特定设计下成立；它证否了特定设计，没有证否存在落点。
5. **两场 battle 未授权口径改写**：`battle/symrows-private-helper/verdict.md` 与
   `battle/d2-charstr-ratchet/verdict.md` 均未裁三处阻挡；收口记录 `:1120` 称「三条已在……裁决里
   留有依据」不实。卡顶 `:25` 与 `docs/planning/master-schedule.md:133` 仍写「realloc 直调归零」，
   单方面改写无 REQ/REV/battle 裁定。B 现形在程序上不成立。
6. **三条债卡不存在**：`issues/lang` 下无「LANG 债/治理债/companion 方法可单元私有」匹配
   （`grep` 退出 1）。B 要求「三条债另立卡」，现在未做；B′ 把建卡列为关闭 D2 的前置。
7. **SH-195 整卡不能 close**：D3 命名输出逐字节无专测，D4「判定核心 match 化」与 63/75 合成 cast
   (`synthetic_match_cast=63`) 的口径未澄清（checker 报告）；B 说「D2 当前窗关闭」只能是
   **D2 子项关闭**，整卡仍 open。这不影响 D2 本身，但防止把「D2 收口」误读为「SH-195 关闭」。

## E3 — 可证伪预测

1. **pin 收紧预测**：把 `StmtSwitch` pin 2→1 后，`bash tools/check.sh libc-ratchet` 仍 OK 且
   `realloc=56`，逐单元 mismatch 归零；此后任何单元 `realloc` +1（含 StmtSwitch 1→2）必红。
   失效条件：pin 合计 56 但仍有某单元 live>pin、另一单元 live<pin（松弛被转移）。
2. **边界可绕性预测**：若有人利用 `StmtMatchNs` 现有余量（4→5）加一个私有静态 helper 并落地
   一个 StmtMatch 切片，在不改 LANG/H7 的前提下使 4 簇数下降且 `check-all`/`type_cap`/`source_audit`
   全绿，则「收益边界」和「不可绕」同时被证伪——此时 B 只能作为成本裁量、22 处必须重开为可做。
   反之若每次试探都在 `.type.ct` 自由函数规则、12 cap 或 H7 上红，B′ 的成本依据得到强化。
3. **A 的窗口预测**：若 A 要求在 12-23～01-16 本窗把 56 清零，则在本窗内必须同时落地
   `.type.ct` 单元私有 helper、companion 单元私有/破 12 cap、H7 政策改动，并重签 seed、跑全量
   `check-all`；现仓库无对应 LANG 卡、无豁免、两场 battle 未裁，故 A 预测卡在本窗结束时仍 open
   或滑窗。失效条件：01-16 前有 LANG/治理卡落地并取得三处裁决。
4. **新 battle 判据**：若新开 `sh195-d2-residual` 裁定三处阻挡**可绕**且给出绿色落地路径，则 B′
   的验收下限必须重开（除非 REQ/REV 明确以时间/成本另有裁量）；若裁定不可绕，则 22 处只能作为债务
   而不是「可在本窗完成」的欠账。

## E4 — 代价量化

**A（清零）的代价**
- 面：56 处 / 30 文件，其中 22 处 / 4 文件被三处阻挡卡住（22/56 = 39.3%），34 处分散在其余 26 文件
  （60.7%）。清零不是「再做 56 个小切片」，而是要先解 3 个跨切面改造：
  1) `.type.ct` 允许单元私有 helper（Parser 规则 + 规范 + 变异测试）；
  2) companion 方法上限 12 的放宽或「单元私有方法」语言特性（`type_cap_report` + 规范 §4.60/D-067）；
  3) H7 允许有理由的新增 `ct-free: pure|factory`（`free_fn_check` + `source_audit` 基线 + REV 决定）。
- 每项都落在 SH-195 禁止面（`selfhost/**`）或主规范决策面，需新 LANG/治理卡、至少一场 battle、seed 两轮
  逐字节、全量 `check-all`；且 3 项自身存在相互依赖。按本窗已排 D4/D3、且 D3/D4 尚待签收，
  在本窗内完成近乎不可能，必然滑窗或挤占已批准窗（01-19 SH-209、01-27 LANG-62）。
- 收益侧：这 56 处是 P2 语料债，SH-194 棘轮已冻结增量；三处阻挡解锁后能清的只是 22 处中的一部分
  （34 处零散中不少是单次 `realloc`/变参格式化文本块）。投入（3 项语言/治理改造 + 排窗）与产出
  （22 处表容器化）不成比例。
- **上述代价估计有一个已出现的下修口径**：切片⑩（`.type.ct` 静态方法 helper）与切片⑫
  （`.h.ct` 方法 helper）证明 `.type.ct` 自由函数规则与 H7 都可用**方法 helper**绕开；
  `PkgLockNs` 可在其现有 12 方法内把 5 个 grow 收敛到 1 个（不新增方法）；`ExprNs=10`、
  `MapBuildNs=4`、`StmtMatchNs=4` 尚有余量。若这些路径编译/门禁实测绿，A 的代价从「3 项语言/
  治理改造」降到「若干切片 + 1 次 battle 规则确认」，B 的「收益边界」只剩 P2 优先级与排期，
  不再有技术依据。这是本席对 B 最不利、也必须在裁前实测的事实。

**B′（接受边界）的代价**
- 文书面：3 条债卡、卡顶:25 与排期:133 两处文本、收口记录 12→10、pin 57→56、56 处具名清单。
  约 1–2 人日；不触碰源码。
- 风险面：① 22 处可增长表进入债务，后续增长由 pin 冻结（收紧后**每单元**只降不升）；② 1 单位 pin
  松弛须消除，否则棘轮仍可被 1 处回涨穿过；③ 验收下限被认为松动，需要 REQ/REV 明文签字与债卡
  owner/触发来对冲；④ 若新 battle 判「可绕」，B′ 的边界需部分回收。
- 与 C 的比较：C 只是把 B′ 的前置（12/10、57/56、4 簇、可绕性、债卡、授权）逐项补齐，代价是一次
  证据/新 battle 的排期（数日），换来不用先改验收文本、也不冒 A 的滑窗。**在 B′ 前置未补齐前，C 是
  更小代价、更可逆的选择。**

## E5 — 对 A/C 最强论点的 steelman 与回应

**A 的最强论点（steelman）**：「验收文本是合约，不是愿望清单。」SH-195 卡顶 `:25` 与
`docs/planning/master-schedule.md:133` 是 USER 批准的验收；`realloc` 直调归零是 D2 的**目标本身**，不是可谈判的
指标。56≠0；三处阻挡是真实规则/门禁；两场 battle 只覆盖 grower 形参/Symbols 单点化，不覆盖三处。
而且问题不在于「56 个都难」，在于**当下正被放弃的 22 处恰是 D2 最想清的 4 张大表**
（StmtMatch 模式表、Expr 参数/类型表、MapBuild 绑定表、PkgLock 锁行表），清掉其余 34 处（不少是
单次文本块）恰恰是低收益尾部。A 并未要求「本周清零」：A 的原文允许「另立 LANG/治理债并排窗」，
即把 56 记成**未完成 + 有排期**，而不是写成「达标」。若允许 DEV 在任何切片受阻时单方面把验收改成
「容器化 + 边界」，先例是验收可被实施方下调，后续 D3/D4 的「归零/逐字节」同样会被重写。
**且反证已出现**：切片⑩/⑫证明方法 helper 可行，`PkgLockNs` 可在现有 12 方法内改造 grower，
`StmtMatchNs`/`ExprNs`/`MapBuildNs` 有余量；ARCH 已把这 22 处逐行落到可绕路径（虽未编译实测）。
若实测绿，A 的代价从「改语言/治理」降为「继续切片 + 确认 battle 规则」，B 的「收益边界」的技术
前提就消失了。

**回应**：接受三点中的两点半。① 「验收文本是合约」正确，因此 B′ **不自行改写**，把改写交给
REQ/REV 追签，并把卡顶:25/排期:133 的改动列为条件——这正是 B 与 B′ 的区别。② 「22 处恰是核心」
成立，所以 B′ 把这 22 处**具名为债务**（owner/触发/行号），而不是按 `:1111` 的模糊说法归为
「非容器化对象」；它们继续由收紧后的 pin 冻结，并在下一 LANG/治理卡处理。③ A 的「可另立债并排窗」
其实与 B′ 只差状态词：若 A 的真实诉求是「不得写成就地达标」，B′ 可与 A 达成一致：D2 记为
「边界达成 + 56 处具名债（22 处受阻）+ 3 卡排期」，不记为「realloc 归零」。必须反对的是 A 的
**现形**：把三处未证「不可绕」的阻挡当作本轮清零的既成前提，会逼出先改语言/治理再验收的顺序，
而这三项改造无卡、无穷级、无 battle 授权，反而把 P2 语料债升级为排期风险。
**撤回条款**：本席接受 ARCH 的反证优先级高于本席的「收益边界」直觉。若新 battle 或切片实测
证明 4 簇 22 处可在不改语言/H7 的前提下清零（尤其 `PkgLockNs` 在 12 方法内改 grower 绿），
本席撤回 B′ 对这 22 处的验收下调，回到 A 继续切片；B′ 只保留「授权 + 记账 + 34 处零散边界」
部分。B 的正当性范围因此被限定为：**34 处零散是否属于大表对象 + 22 处实测不可绕时才成立**。

**C 的最强论点（steelman）**：J-1/J-2/J-3 是本案的**证据门槛**，不是附加项。现在 12/10 不实、
57/56 不紧、4 簇仍可增长、三处阻挡可绕性未证、两场 battle 未裁、债卡不存在、口径改写无授权——
逐条都指向「现在裁 B 就是把未知当已知」。checker 的明确建议是保持 `open`、先由 REQ/REV 裁口径、
若以「不可绕」放宽需新开 battle。C 不预设结论，只要求把这些事实补齐后由 REQ/REV/EDITOR 裁；
它比 B 现形更符合 §7.7 的 E1–E5 与 §7.11 的加证纪律。

**回应**：**本席接受 C 的证据清单**，并认为 C 不是 B 的反面，而是 B′ 的**前置程序**：C 的出口
条件就是 B′ 的五项（授权、事实更正、具名清单、债卡、可绕性 battle）。所以若本席必须在本案现在
三选一：**选 C，不选 A**——因为 B 现形的授权/事实前提不成立，而 A 的代价与窗口现实不可行；
C 补齐后立即按 B′ 收口。若 EDITOR 认为可直接进入接受边界的裁量，那也应写成 B′（不是现形的 B）：
由 REQ/REV 追签、10 切片、pin 56、22 处登记债务、3 卡建卡、`SH-195` 整卡保持 open 直到 D3/D4 签收。

## B′ — B 的最小修正（可执行清单）

1. **授权**：REQ/REV 书面裁定 D2 验收口径；同步改卡顶 `:25` 与 `docs/planning/master-schedule.md:133` 为
   「大表容器化 + 具名边界（56 处，见清单）」，并要求 SH-194 继续只降不升。若保留「不可绕」措辞，
   新开 `battle/sh195-d2-residual` 由 EDITOR 裁；两场既有 battle 只作为 grower 形参/单点化依据，
   不得再称授权。
2. **事实更正**：卡面 `:1084` 的「12 个切片」→「10 个已落地；⑨/⑪/⑬ 受阻未落」；pin
   `tools/gates/libc-ratchet-baseline.tsv:74` `StmtSwitch` 2→1，使 pin=56 且逐单元无余量；核销说明
   切片⑩漏收紧。
3. **具名边界**：56 处逐条列出并分类：(a) 22 处四簇=「已接受债务」（行号见 E2-3，owner/触发入债卡）；
   (b) 其余 34 处逐条写「非容器化对象/单次/变参格式化」及不计入的理由，删除 `:1111`「相当部分」的
   模糊表述。此清单同时作为 B′ 的验收定义，避免口径不可验。
   **前置**：先由 `battle/sh195-d2-residual` 实测 22 处可绕性；若可绕，22 处不进边界（按 A 继续
   切片），边界只对 34 处零散生效。
4. **债卡**（`issues/lang`）：
   - LANG-债 A：companion 方法可单元私有（不受 12 上限）；owner：LANG/DEV，REQ/AN 定能力；触发：
     LANG-62 窗（01-27～02-06）出设计，02-09 起实施窗。
   - LANG-债 B：`.type.ct` 允许单元私有 helper；owner：LANG/DEV；触发同上。
   - 治理债 C：`source_audit` H7 允许有理由的新增 `ct-free: pure|factory`（对齐 H4/H5 baseline 机制）；
     owner：REV + ARCH；触发：SH-209 架构卫生窗（01-19～01-23）或最近 REV 决策窗。
   卡面须写：4 簇 22 处、触发、验收、与 D2 的依赖；否则属于「静默开放」。
5. **状态**：仅 D2 子项在 1–4 完成后关闭；SH-195 保持 `open`（D3 命名逐字节、D4 match 口径待
   REQ/REV 裁）。收口记录尾部保留 checker 复核段，不删除。

**结论**：B 的实质（把剩余 56 处作为 P2 边界、冻结、排债）只能在「22 处实测不可绕 + 34 处确属
非大表对象」两个前提下成立；**B 的现形（无授权、账不实、以未证「不可绕」为依据）不成立**。
本席推荐 B′，但以 C 的补证/授权为前置：先实测 22 处绕法、修 12/10 与 pin 57→56、建 3 张债卡、
REQ/REV 追签；若 22 处可绕，本席撤回 22 处的边界、按 A 继续清这 22 处（B′ 仅保留授权与记账
部分），只对 34 处零散判边界。若不能按 B′，选 C；不以 A 的现形把 P2 债升级为排期风险。
