# battle/sh220-ops-naming 反对席（ARCH）——反对 B 按原文；B 只有补齐四项条件才成立

## 结论

- **B 的经济前提成立，我不主张 A 现在全改 160 个**：160 个 `*Ops` trait 里 159 个单实现，
  D-37 折叠批次（180 个单实现）会把它们删掉；现在全改是双重工作（E2 已列为不利于己方）。
- **但 B 按原文不成立**，三条可直接证伪：
  1. **等待对象无期限且依赖 HEAD 不具备的能力**：D-37 实施在 04-27～05-08
     （`docs/planning/task-dispatch-2026-12-13.md:83`），折叠还依赖 HEAD 没有的 ctc
     固有方法递归（`docs/decisions/D-105.md:52`、`selfhost/ct-ast/grammar/StmtCore.type.ct:116`）。
     B 把 SH-220 验收换成「等 D-37 折叠落地」，SH-220 自己不再拥有可判定的退出条件。
  2. **等待期不是静止的，B 的触发集合会漂移**：D-41 晋升先行
     （`docs/planning/task-dispatch-2026-12-13.md:80`）、D-39「第二实现即晋升」
     （`docs/planning/task-dispatch-2026-12-13.md:82`）。折叠实施时存活多实现 trait
     不会只有 `FieldRowOps`（至少还有晋升后的 `DiagnosticSink`/`PkgFetcher`）；反过来，
     159 个单实现 Ops 里若任一在折叠前出现第二实现，它就**逃出折叠**；B 不加 Ops
     后缀检查，这种逃逸不会被任何门禁发现。
  3. **「零额外工作」在唯一存活者上不成立**：D-37 ② 明确把「命名清理」放进
     01-27～02-06 ARCH 设计窗（`docs/planning/task-dispatch-2026-12-13.md:84`）。
     B 把命名排到「折叠落地后」，与设计→实施顺序相反，并把 `FieldRowOps` 拆成折叠后的
     第二次 seed 重签，而不是并入折叠那一次。
- **13j 不是 SH-220 的保护**：HEAD 含 160 个 Ops trait 时它仍输出 `trait-name: OK`，
  且门禁代码不含 Ops 后缀检查。它没有误报（D-105 只冻结交集规则），但 B「只保留已落
  门禁」等于把 SH-220 的唯一验收依据换成一个测不到被禁止性质的绿灯。
- **窗口冲突没有被 B 解决，只是被推远**：B 只改 SH-220 卡，`master-schedule` 的
  12-23～01-16 审计窗仍把 SH-220 列入 trait 三连；卡上的「段 0（02-09～13）」也已被
  D-55 提前到 12-17～24 并交付，属于过期文本。
- 立场：**反对 B 原文**。可接受的 B 必须同时满足：(a) 范围限定为「存活且带 `Ops`
  后缀」；(b) `FieldRowOps` 定名进 01-27～02-06 设计窗、随折叠同批改；(c) 13j 增加
  Ops 后缀棘轮/冻结检查；(d) 同步 master-schedule 与卡面窗口。以上不是替代方案
  （§7.10 另出），是 B 要成立必须补的条件；缺 (a)–(d) 的 B，J-3/J-4/J-5 不闭合。

## E1 — 命令与原始输出

```console
$ grep -rEn "^\s*pub\s+trait\s+" selfhost/ct-ast --include=*.ct | wc -l
180
$ grep -rEn "^\s*(pub\s+)?trait\s+[A-Za-z_][A-Za-z0-9_]*Ops\s*\{" selfhost/ct-ast --include=*.ct | wc -l
160
$ grep -rEn "^\s*(pub\s+)?trait\s+[A-Za-z_][A-Za-z0-9_]*Ops\s*\{" selfhost/ct-ast --include=*.ct | grep -v "pub trait"
selfhost/ct-ast/cli/Driver.h.ct:64:trait DriverOps {
$ grep -rn "impl FieldRowOps for" selfhost/ct-ast --include=*.ct
selfhost/ct-ast/symbols/Symbols.type.ct:573:impl FieldRowOps for StructDef {
selfhost/ct-ast/symbols/Symbols.type.ct:979:impl FieldRowOps for StructTmpl {

$ python3 - <<'PY'
import os,re
root='selfhost/ct-ast'; names=set()
for dp,_,fs in os.walk(root):
  for f in fs:
    if f.endswith('.ct'):
      t=open(os.path.join(dp,f),encoding='utf-8').read()
      names|={m.group(1) for m in re.finditer(r'(?m)^\s*(?:pub\s+)?trait\s+([A-Za-z_]\w*Ops)\s*\{',t)}
impl={n:0 for n in names}
for dp,_,fs in os.walk(root):
  for f in fs:
    if f.endswith('.ct'):
      for line in open(os.path.join(dp,f),encoding='utf-8'):
        m=re.match(r'\s*impl\s+([A-Za-z_]\w*)\s+for\s+',line)
        if m and m.group(1) in impl: impl[m.group(1)]+=1
print('ops_trait_names',len(names))
print('multi_impl',[(k,v) for k,v in impl.items() if v!=1])
print('single_impl_ops',sum(1 for v in impl.values() if v==1))
PY
ops_trait_names 160
multi_impl [('FieldRowOps', 2)]
single_impl_ops 159

$ python3 tools/gates/trait_name_check.py . --report | tail -1
trait-name: OK (trait/type intersection = EmitInvariant, ExprBinding, ExprTraitInst, ExprTry; 4 whitelisted D-105 pair(s))
$ grep -n "Ops" tools/gates/trait_name_check.py | wc -l
0

$ python3 - <<'PY'
import os,re
names=set()
for dp,_,fs in os.walk('selfhost/ct-ast'):
  for f in fs:
    if f.endswith('.ct'):
      names|={m.group(1) for m in re.finditer(r'(?m)^\s*(?:pub\s+)?trait\s+([A-Za-z_]\w*Ops)\s*\{',open(os.path.join(dp,f),encoding='utf-8').read())}
files=[os.path.join(dp,f) for dp,_,fs in os.walk('bootstrap') for f in fs if f.endswith(('.c','.h'))]
tot=0; touched=set(); present=set()
for p in files:
  t=open(p,encoding='utf-8').read()
  for n in names:
    c=t.count(n)
    if c: tot+=c; touched.add(p); present.add(n)
print('bootstrap_total_occurrences',tot)
print('bootstrap_trait_names_present',len(present))
print('bootstrap_files_touched',len(touched),'of',len(files))
PY
bootstrap_total_occurrences 4703
bootstrap_trait_names_present 160
bootstrap_files_touched 68 of 258

$ sed -n '51,53p' docs/decisions/D-105.md
- C（等 D-37 折叠）为正确终态，但 J-6 不闭合：SH-209 窗（D-64 01-19～23）、D-37 设计窗
  （01-27～02-06）、D-41「先晋升后折叠」与本卡旧文 04-27～05-08 互相冲突；折叠还依赖
  HEAD 不具备的 ctc 固有方法递归。故 C 不能作为本审计窗的处置。
$ sed -n '115,116p' selfhost/ct-ast/grammar/StmtCore.type.ct
    /* Constant-folding walk: trait-hosted so the prototype carries its own
       recursive calls (an inherent method cannot recurse in Ct). */

$ grep -o "折叠方案（trait→固有映射、命名清理、分域批次）入 \*\*01-27～02-06 ARCH 设计窗" docs/planning/task-dispatch-2026-12-13.md
折叠方案（trait→固有映射、命名清理、分域批次）入 **01-27～02-06 ARCH 设计窗
$ grep -o "DiagnosticSink 晋升（文本/JSON 双实现真 trait）\*\*改挂 LANG-69 起步窗 01-22～28" docs/planning/task-dispatch-2026-12-13.md
DiagnosticSink 晋升（文本/JSON 双实现真 trait）**改挂 LANG-69 起步窗 01-22～28
$ grep -o "折叠（D-37）维持其后" docs/planning/task-dispatch-2026-12-13.md
折叠（D-37）维持其后
$ grep -o "SH-218/219/220（trait 三连）" docs/planning/master-schedule.md
SH-218/219/220（trait 三连）
$ grep -o "迁移段 0（loader 双扩展名 + 1a 白名单收紧 + FieldRow.trait.ct 示范）已在 12-17～24 空窗提前交付" docs/planning/task-dispatch-2026-12-13.md
迁移段 0（loader 双扩展名 + 1a 白名单收紧 + FieldRow.trait.ct 示范）已在 12-17～24 空窗提前交付
$ sed -n '18p' issues/selfhost/sh220-trait-ops-naming.md
| 窗口 | **LANG-73 收口（03-06）之后独立开批**；或仅在段 0（02-09～13） |
```

**读数**：当前 181 个 trait 声明（180 个 `pub` + 1 个非 pub `DriverOps`），160 个 Ops
（159 个单实现 + `FieldRowOps` 2 实现）；非 Ops 21 个全为单实现，故单实现共 180，与
D-38「180 个单实现」对上。13j 只做 `trait 名 ∩ 类型名`，对 Ops 后缀完全盲；D-37 的
折叠既排在 04-27～05-08，又被 HEAD 缺失的 ctc 固有方法递归卡住；D-37 ② 的命名清理在
折叠实施之前的设计窗；SH-220 卡的窗口与审计窗、D-55 交付事实三者互相冲突。

## E2 — 不利于己方的证据（自认）

```console
$ sed -n '69,76p' battle/trait-naming-oo/verdict.md
### 裁定二：不改在 LANG-73 迁移批内
...
- 排序：**LANG-73 收口（03-06）之后独立开批**；
- **唯一例外**：若 ARCH 认为必须内建，只能在**段 0**（02-09～13）做——
  段 0 本来就动 loader、种子变动可一并接受。
```

- **不利于己方**：A（现在全改）不仅浪费，而且不受既有裁定支持——裁词明确要求
  「不改在 LANG-73 迁移批内、收口之后独立开批、或仅段 0」
  （`battle/trait-naming-oo/verdict.md:69`、`battle/trait-naming-oo/verdict.md:75`），
  而段 0 已提前到 12-17～24 并交付（`docs/planning/task-dispatch-2026-12-13.md:66`）。
  以 12-25 的审计窗看，A 与 B 都不在已批准窗口内；A 不属于「时间更对」的方案。
- **不利于己方**：规范 §1 的现行过渡条文本来就允许迁移期保留 `Ops` 名、由 D-37 批次
  统一清后缀（`docs/language-spec.md:230`），§5 的命名原则直接挂在 USER 2026-12-17 /
  D-37（`docs/language-spec.md:2276`）。所以 B「现在不改」本身不违反现行成文规则；
  我的「B 抛弃命名原则」说法要收窄为「B 把终态清理由 D-37 批次改成 D-37 折叠后另批」。
- **不利于己方**：B 的 159/160 数字前提是对的（159 个单实现、`FieldRowOps` 双实现），
  且 A 的产物代价确实大（见 E4）；对手这部分的成本论证成立。
- **J-6 口径校正**：题面所称「D-59 命名原则」在 HEAD 落盘的 `D-059`
  是 import alias（`docs/decisions/D-059.md:1`），不是 trait 命名；trait 命名原则的
  实际条文是 D-37 ⑤ / spec §5（`docs/language-spec.md:2276`）与 §1
  （`docs/language-spec.md:230`）。这削弱「B 违反 D-59」的表述，但不改变 B 与
  D-37 ② 的时序冲突。

## E3 — 可证伪预测

1. **P1（本审计窗结束前）**：若 B 通过，13j 仍输出 `trait-name: OK`，Ops 计数保持 160；
   在 `lib/core` 或 `selfhost/ct-ast` 新增一个不撞类型名的 `FooOps` trait 不会被 13j 拒绝。
   **证伪条件**：任一已落门禁（含新增棘轮）在 B 落地后拒绝新增 Ops 后缀；或 13j 输出变红。
2. **P2（折叠时点）**：D-37 折叠不会在 03-06 前落地（`docs/decisions/D-105.md:52` 的
   ctc 递归依赖 + 04-27～05-08 实施窗），因此 01-16 审计窗收口时 SH-220 仍 open、
   160 个 Ops 仍在，`master-schedule` 的「trait 三连」行会成为空排。
   **证伪条件**：ctc 固有方法递归在本窗内落地且折叠在 03-06 前完成。
3. **P3（折叠执行时）**：存活多实现 trait 集合不再等于 `{FieldRowOps}`——D-41 把
   `DiagnosticSink` 晋升挂 01-22～28、`PkgFetcher` 维持 SH-209 窗，二者都在折叠之前；
   所以 B 的「当前仅 FieldRowOps」在执行点必然失效。**证伪条件**：两项晋升均未发生，
   或都不产生多实现真 trait。
4. **P4（B 的逃逸洞）**：若 159 个单实现 Ops 中任一在折叠前拿到第二个 impl（D-39 晋升），
   它就不再是折叠对象；B 没有 Ops 后缀检查与折叠前触发器，该 Ops 名会存活且不被
   SH-220 记录。**证伪条件**：到折叠时没有任何单实现 Ops trait 新增实现，且新增的
   多实现 trait 都有 Ops 后缀门禁兜底。
5. **P5（窗口）**：B 只改 SH-220 卡而不改 `docs/planning/master-schedule.md:134` 时，
   SH-220 仍被排进 12-23～01-16 批；其卡窗却写着折叠后（≥04-27，见
   `docs/planning/task-dispatch-2026-12-13.md:83`），排期与卡面继续不一致。
   **证伪条件**：B 的实现同时改掉 master-schedule 行与 D-55/D-38 的口径。

## E4 — 代价量化

| 项 | 现在做 A | B 原文（等待） |
| --- | --- | --- |
| 改 trait 声明 | 160 个（含 1 个非 pub `DriverOps`） | 0 |
| 源引用 | 同一名单在 `selfhost/ct-ast` 多处出现 | 0 |
| 种子 | **4,703 处 / 68 个种子文件**（共 258 个 `.c/.h`，128 `.c` + 130 `.h`） | 0 |
| 折叠后改名对象 | 无（159 个被删） | `FieldRowOps`：种子 **3 文件 / 18 行**（`bootstrap/ct-ast/Symbols.h:807`、`bootstrap/ct-ast/Symbols.c:581` 等）+ 源 3 文件 / 7 行 |
| seed 重签轮次 | 1 次（全部） | 折叠本身 1 次 + **若按 B 的「折叠后」再改 FieldRowOps，则再加 1 次完整 check-seed/MANIFEST** |
| 覆盖缺口 | 159 个即将被删的临时清名 | 1 个存活 Ops（`FieldRowOps`）+ 晋升期新增 Ops 无门禁 |

A 的代价由 E1 实测支撑：160 个名字全部出现在种子中，共 4,703 处、68/258 个种子文件；
这正是 `trait-naming-oo` 判词据以反对「搭车零成本」的量级。B 的代价不是 0，而是把
`FieldRowOps` 的改名从折叠那一次 seed 重签里拆出来，制造第二次；若并入折叠批，其
边际种子成本只有 18 行 / 3 文件。B 的「等待」因此省下了 4,703 处的改名，却为一个
18 行的改名多付一次全量重签——省与费不对称，正确的组合不是 A，也不是 B 原文，而是
「折叠删 159 + FieldRowOps 并入折叠批 + Ops 棘轮」。

## E5 — B 最强论点的 steelman 与回应

**Steelman（我认为 B 最强的版本）**：159/160 个 Ops trait 会被 D-37 删除，现在改名
是给将死之物做的大规模种子重签（4,703 处/68 文件）；而 LANG-73 迁移与 1 月窗都需要
check-all + seed 绿，任何改名都会混淆回归信号。唯一值得命名的是 `FieldRowOps`，而
「折叠后存活集合才确定」，所以最省的做法是保留已落的 trait/type 交集门禁、等折叠落地
再对存活者按 D-39「第二实现才立 trait」正式命名——零源码、零种子、零新增风险。

**回应**：
1. **「折叠后才确定存活集合」不成立**：D-41 的晋升排在折叠之前
   （`docs/planning/task-dispatch-2026-12-13.md:80`），D-37 ② 把命名清理放进
   01-27～02-06 设计窗（`docs/planning/task-dispatch-2026-12-13.md:84`）。设计窗之后
   才进入实施，而唯一带 Ops 的存活者 `FieldRowOps`（`selfhost/ct-ast/symbols/FieldRow.trait.ct:12`）
   今天已知。所以需要「最终集合」的时刻是设计窗，不是折叠后；B 把命名推迟到实施后，
   与 D-37 自己规定的设计→实施顺序相反。
2. **「零额外种子」在 FieldRowOps 上不成立**：折叠的 seed 重签必然发生；把
   `FieldRowOps` 改名一起做是 18 行/3 文件的边际成本，拆到折叠后再做则是第二次
   check-seed 两轮 + MANIFEST 重签（见 E4）。B 恰恰制造了它声称要避免的额外重签。
3. **「等待是零风险」不成立**：等待期有 D-39 的晋升机制在运行。任一单实现 Ops trait
   在折叠前获得第二实现，就离开折叠范围、永久留下 Ops 名；B 保留的 13j 对它完全盲
   （E1：160 个 Ops 仍 OK）。B 的「快照」不是被动等待，而是把 159 个待删名字暴露在
   一个没有后缀门禁的三到四个月窗口里。
4. **B 的触发范围本身写错**：它写「存活的多实现 trait（当前仅 FieldRowOps）」，但
   执行点的存活多实现 trait 包含已晋升的 `DiagnosticSink`/`PkgFetcher`（都已是角色名）。
   按字面执行会给这两个真 trait 再改名（超出 SH-220 的 Ops 范围）；按意图执行则必须
   限定为「存活且带 Ops 后缀」。这是可证伪的规格缺陷，不是措辞问题。
5. **B 解决了成本，却没解决规则保护**：它用「只保留 13j」替代 SH-220 的验收，等于用
   `trait∩type` 的绿灯去证明 `Ops` 禁令已被执行。SH-220 的验收原文是
   `grep Ops = 0`（`issues/selfhost/sh220-trait-ops-naming.md:18` 同卡验收段），B 应该
   把它改成「冻结 Ops 计数 + 新增禁止」，而不是「等另一张卡」。

## B 的逐条失效条件

| 编号 | B 的主张 | 失效条件（命中即 B 不成立） | 当前是否已命中 |
| --- | --- | --- | --- |
| B-1 | 159/160 会被 D-37 删除，改名是浪费 | 折叠范围不覆盖这 159；或折叠在 SH-220 窗内不落地 | **部分命中**：范围成立，但 ctc 递归能力缺失、实施窗 04-27～05-08（`docs/decisions/D-105.md:52`、`docs/planning/task-dispatch-2026-12-13.md:83`） |
| B-2 | 只保留 13j 就守住了命名规则 | 13j 在 160 Ops 的树上仍 OK，或新增 Ops trait 不被拒 | **已命中**（E1：OK + 门禁无 Ops 检查） |
| B-3 | 等折叠落地再对存活多实现 trait 出角色名 | D-41 先晋升、D-39 第二实现即晋升导致集合漂移；或命名清理按 D-37 ② 应在设计窗 | **已命中**（`docs/planning/task-dispatch-2026-12-13.md:80`、`:82`、`:84`） |
| B-4 | 「当前仅 FieldRowOps」多实现 | 折叠执行时存在晋升后的多实现真 trait | **将命中**：`DiagnosticSink`（01-22～28）/`PkgFetcher` 在折叠前晋升（`docs/planning/task-dispatch-2026-12-13.md:80`） |
| B-5 | 等折叠后改名，零额外种子 | `FieldRowOps` 改名单独触发第二次 check-seed/MANIFEST | **命中**（E4：18 行/3 种子文件；若并入折叠批则 ≈0） |
| B-6 | 改写 SH-220 窗口即可解决 J-5 | 只改卡不改 master-schedule/D-55/D-38 口径，排期与卡面仍冲突 | **已命中**（`docs/planning/master-schedule.md:134`；`docs/planning/task-dispatch-2026-12-13.md:66`；`issues/selfhost/sh220-trait-ops-naming.md:18`） |
| B-7 | 对「存活多实现 trait」出角色名并改名 | 存活集合含已具角色名的 `DiagnosticSink`/`PkgFetcher`，按字面会重复改名 | **将命中**（同上） |
| B-8 | D-105 白名单与 SH-220 共存即可 | D-105 生效条件 4 要求「SH-220 名单未占用这 4 名」，而 B 下无名单可查 | 弱命中：门禁靠内嵌白名单通过，但条件 4 不可判定（`docs/decisions/D-105.md:52` 附近） |

**最小修正（不是替代方案，B 成立的必要条件）**：把 B 的触发集合改为「存活且带 Ops
后缀的 trait」；`FieldRowOps` 在 01-27～02-06 设计窗定名、随 D-37 折叠同批改；在 13j
增加 Ops 后缀棘轮（冻结 160，新增即红）；同步 `master-schedule` 的 12-23～01-16
行与卡面窗口。做到这四点，B 的经济性才成立，本文反对即撤回；做不到，B 的 J-3/J-4/J-5
均为未闭合。
