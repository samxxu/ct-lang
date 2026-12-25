# battle/sh219-trait-names 反对席（ARCH）——反对 A；支持 B（限时例外）；C 是终态而非本窗口处置

## 结论

- **反对 A**：A 的候选名 `InvariantChecker` / `BindingChecker` / `TraitInstanceParser` /
  `TrySuffixResolver` 经核验确实不撞当前 trait/type（J-3 成立，我不拿撞名反对它）。但
  A 的代价不是「4 个名字 / 12 行」：trait 名进入生成 C 的 vtable / iface / vptr / 方法
  符号，改名会波及 **18 个种子文件、107 行 trait 专属符号**（含同名类型引用则 35 文件 /
  160 行）与至少 18 条 `MANIFEST.sha256` 摘要；还要动 1 个测试文件 3 行。更关键的是，
  这 4 个 trait 按 D-37/D-39 最终要折叠删除，A 的重签在折叠时会再次发生。
- **支持 B（按本席修订后的理由）**：当前**没有** `.trait.ct` 与 `X.type.ct` 同基名的
  文件冲突（全仓只有 `FieldRow.trait.ct`）；`docs/language-spec.md:226` 本身就允许
  单一实现 trait 留在 `.type.ct`。B 用 0 行代码、0 种子代价，把 SH-219/SH-220 拟议的
  `trait 名 ∩ 类型名 = ∅` 门禁对这 4 个名字明确豁免，并给出可机械检查的失效条件。
  **但 B 必须改两处写法**：①删掉「方法帽拆出的小 trait」这一理由（HEAD 已不成立：
  `EmitOps` 只剩 5 个方法，`ExprOps` 已无声明）；②把例外写成**限时、可自动失效**，
  而不是永久合法化。
- **C 是终态，不是本窗口的可核对处置**：D-37 的折叠设计窗在 **01-27～02-06**
  （`docs/planning/task-dispatch-2026-12-13.md:84`），而 D-64 把实施窗提前到
  **01-19～23**（`docs/planning/master-schedule.md:96`）；D-41 又把 DiagnosticSink
  晋升改挂 01-22～28 并写「折叠（D-37）维持其后」。设计晚于实施，C 的 J-6 在 HEAD
  上对不上；等待期间门禁仍红，仍需要 B 式白名单。**先 B 过桥，折叠落地后删例外。**

## E1 — 命令与原始输出

```console
$ for n in EmitInvariant ExprBinding ExprTraitInst ExprTry; do grep -rn "impl $n for" selfhost/ct-ast --include='*.ct'; done
selfhost/ct-ast/emit/EmitInvariant.type.ct:149:impl EmitInvariant for Emitter {
selfhost/ct-ast/grammar/ExprCallCheck.type.ct:244:impl ExprBinding for ExprCallCheck {
selfhost/ct-ast/grammar/ExprOptional.type.ct:374:impl ExprTraitInst for ExprOptionalHost {
selfhost/ct-ast/grammar/ExprTypes.h.ct:897:impl ExprTry for ExprTypesHost {

$ git ls-files 'selfhost/ct-ast/**/*.trait.ct'
selfhost/ct-ast/symbols/FieldRow.trait.ct

$ python3 - <<'PY'
import re
def count(src, trait):
    t=open(src,encoding='utf-8').read()
    m=re.search(r'pub trait '+trait+r'\s*\{',t)
    if not m: return None
    i=m.end(); d=1
    while d:
        if t[i]=='{': d+=1
        elif t[i]=='}': d-=1
        i+=1
    return len(re.findall(r'^\s*(?:pub\s+)?(?:static\s+)?[^\n;{}]*\([^;{}]*\)\s*;', t[m.end():i-1], re.M))
print('EmitOps=%s' % count('selfhost/ct-ast/emit/EmitterCore.type.ct','EmitOps'))
print('ExprOps=%s' % count('selfhost/ct-ast/grammar/ExprCore.type.ct','ExprOps'))
for tr in ('EmitInvariant','ExprBinding','ExprTraitInst','ExprTry'):
    print('%s=%s' % (tr, count('selfhost/ct-ast/grammar/ExprCore.type.ct' if tr!='EmitInvariant' else 'selfhost/ct-ast/emit/EmitterCore.type.ct', tr)))
PY
EmitOps=5
ExprOps=None
EmitInvariant=4
ExprBinding=8
ExprTraitInst=1
ExprTry=5

$ for n in InvariantChecker BindingChecker TraitInstanceParser TrySuffixResolver; do printf "%s: " "$n"; git grep -c -w "$n" -- '*.ct' | awk -F: '{s+=$2} END{print s+0}'; done
InvariantChecker: 0
BindingChecker: 0
TraitInstanceParser: 0
TrySuffixResolver: 0

$ python3 tools/type_cap_report.py --type Emitter --type Expr
Emitter fields=12 methods=44 baseline=44 delta=+0
Expr fields=5 methods=71 baseline=71 delta=+0

$ python3 tools/type_cap_report.py --json | python3 -c "import json,sys; d=json.load(sys.stdin); print('EmitOps' in {t['type'] for t in d['types']}, 'ExprOps' in {t['type'] for t in d['types']})"
False False

$ grep -n "emit_EmitInvariant_vtbl\|ct_emit_Emitter_emit_EmitInvariant_invariant_edge" bootstrap/ct-ast/EmitInvariant.c | head -2
666:const struct emit_EmitInvariant_vtbl ct_emit_Emitter_emit_EmitInvariant_vtable;
669:static int ct_emit_Emitter_emit_EmitInvariant_invariant_edge(void *self, int head, int err_exit, int at) {

$ grep -n "__emit_emitinvariant_vptr" bootstrap/ct-ast/EmitterCore.h | head -1
717:    const struct emit_EmitInvariant_vtbl *__emit_emitinvariant_vptr;

$ git grep -l -E "EmitInvariant|ExprBinding|ExprTraitInst|ExprTry" -- bootstrap | wc -l
35
$ git grep -n -E "EmitInvariant|ExprBinding|ExprTraitInst|ExprTry" -- bootstrap | wc -l
160
$ P='(EmitInvariant|ExprBinding|ExprTraitInst|ExprTry)_vtbl|(EmitInvariant|ExprBinding|ExprTraitInst|ExprTry)_iface|_(EmitInvariant|ExprBinding|ExprTraitInst|ExprTry)_|(emitinvariant|exprbinding|exprtraitinst|exprtry)_vptr'
$ grep -rln -E "$P" bootstrap | wc -l
18
$ grep -rn -E "$P" bootstrap | wc -l
107
$ wc -l bootstrap/ct-ast/*.c bootstrap/ct-ast/*.h | tail -1
 274789 total

$ grep -n "self->invariant_edge(\|self->invariant_scan(" selfhost/ct-ast/emit/EmitInvariant.type.ct | head -2
211:                if (self->invariant_edge((*self->env.arena->node(n)).b, err_exit, n) != 0) return -1;
216:                    if (self->invariant_scan((*self->env.arena->node(n)).a, depth + 1) != 0) return -1;

$ sed -n '115,116p' selfhost/ct-ast/grammar/StmtCore.type.ct
    /* Constant-folding walk: trait-hosted so the prototype carries its own
       recursive calls (an inherent method cannot recurse in Ct). */

$ grep -o "折叠方案（trait→固有映射、命名清理、分域批次）入 \*\*01-27～02-06 ARCH 设计窗" docs/planning/task-dispatch-2026-12-13.md
折叠方案（trait→固有映射、命名清理、分域批次）入 **01-27～02-06 ARCH 设计窗
$ grep -o "DiagnosticSink 晋升（文本/JSON 双实现真 trait）\*\*改挂 LANG-69 起步窗 01-22～28" docs/planning/task-dispatch-2026-12-13.md
DiagnosticSink 晋升（文本/JSON 双实现真 trait）**改挂 LANG-69 起步窗 01-22～28
$ grep -o "折叠（D-37）维持其后" docs/planning/task-dispatch-2026-12-13.md
折叠（D-37）维持其后
$ grep -o "SH-209 提前至 01-19～23" docs/planning/master-schedule.md
SH-209 提前至 01-19～23
$ grep -o "跟随 D-37 的折叠批次（SH-209 窗 04-27～05-08）" issues/selfhost/sh219-trait-type-name-collision.md
跟随 D-37 的折叠批次（SH-209 窗 04-27～05-08）
```

**读数**

1. 4 个 trait **各恰 1 个 impl**；全仓独立 `.trait.ct` 只有 `FieldRow.trait.ct`。
   B 的「没有独立 `.trait.ct`、不会产生同基名文件」这一前提今天成立。
2. **「方法帽」已不是现行原因**：`EmitOps` 5 个方法，`ExprOps` 无声明；4 个 trait 现在
   是普通单实现 trait。至少 `EmitInvariant` 仍需 trait 承载自递归（固有方法不能递归，
   `selfhost/ct-ast/grammar/StmtCore.type.ct:116`）。J-1 要求用
   `type_cap_report.py --json` 核对 `EmitOps`/`ExprOps` 计数，但该工具只枚举 struct
   类型、不枚举 trait（JSON 里两者都不存在），**这条核对方式按原文不可执行**。
3. A 的四个候选名当前均为 0 命中；**J-3 的撞名检查通过**。我反对 A 的理由是代价与
   根因，不是名字本身。
4. trait 名确实进入生成 C：**18 个种子文件、107 行**（trait 专属符号），含同名类型
   引用则 35 文件 / 160 行；整个种子 258 文件 / 274789 行。
5. C 的端点自相矛盾：折叠设计窗 01-27～02-06 晚于 SH-209 实施窗 01-19～23；D-41 的
   晋升窗 01-22～28 还要求「折叠维持其后」；SH-219 卡仍写旧窗 04-27～05-08。
   按这些文本，C 在本窗口没有可核对的落地端点。

## E2 — 锚点

**支持 B 的事实面**

- `docs/language-spec.md:226`：单一实现 trait 可随宿主类型留在 `.type.ct`；多实现才
  必须独立 `.trait.ct`。这已经是 B 的现成规范依据。
- `docs/language-spec.md:2267`：「单实现接缝应使用固有 `impl S { }`」；`:2268`：
  「trait 随第二实现诞生……禁止为单实现立 trait」——这同时说明 B 只能是过渡，不能
  永久化。
- `issues/selfhost/sh219-trait-type-name-collision.md:110`：本卡自述「跟随 D-37 的
  折叠批次……一并解决」；`:113`：这 4 个名字按现状内联进 `.type.ct`，不触发同基名
  互斥。
- `issues/selfhost/sh220-trait-ops-naming.md:84` 与 `:93`：拟议门禁
  `trait 名 ∩ 类型名 = ∅`；`issues/selfhost/sh219-trait-type-name-collision.md:89`
  「交集非空即红」——B 豁免的正是这条尚未落地的门禁。
- `issues/selfhost/sh219-trait-type-name-collision.md:73`：放宽同基名互斥要改
  `ct_root_find` 签名；B 必须明确「只豁免命名门禁，不改 loader、不创建
  `.trait.ct`」，否则代价会外溢。

**不利于己方（对 B 的诚实点）**

- B 的原始理由「方法帽拆出的小 trait」在 HEAD 已过期：
  `selfhost/ct-ast/emit/EmitterCore.type.ct:101` 的 `EmitOps` 只有 5 个成员；
  `selfhost/ct-ast/grammar/ExprCore.type.ct:28` 说明旧 `ExprOps` 已拆成五个窄 trait。
  B 必须改写成「单一实现、内联 `.type.ct`、无 `.trait.ct`」。
- **B 覆盖不了 D-39 晋升**：若这 4 个 trait 之一出现第二实现，`docs/language-spec.md:2268`
  要求晋升为 trait 并独立 `.trait.ct`；而 `docs/language-spec.md:223` 的同基名互斥会
  被现有的 `Foo.type.ct` 撞上。B 的例外只能限定在「仍单实现、仍无 `.trait.ct`」，
  晋升那一刻必须改名或先折叠。
- 等待期间 `issues/selfhost/sh219-trait-type-name-collision.md:89` 的「非空即红」门禁
  仍红；要实现该门禁必须先有 B 的白名单。**C 不是零例外**。
- B 本身不解除 `docs/language-spec.md:2268` 的「禁止为单实现立 trait」；它只处理命名，
  不能声称解决了根因。

**不利于己方（对 C 的诚实点）**

- `docs/planning/task-dispatch-2026-12-13.md:84` 的折叠设计窗 01-27～02-06 晚于
  `docs/planning/master-schedule.md:96` 的 SH-209 实施窗 01-19～23；
  `docs/planning/task-dispatch-2026-12-13.md:80` 的 D-41 晋升窗 01-22～28 与
  「折叠维持其后」进一步把折叠推到窗尾之后。
- `issues/selfhost/sh219-trait-type-name-collision.md:110` 仍写旧窗 04-27～05-08，
  与 D-64 的 01-19～23 冲突；C 的 J-6 证据链目前不闭合。
- 折叠依赖 HEAD 不存在的 ctc 固有方法递归：`selfhost/ct-ast/grammar/StmtCore.type.ct:115`
  的限制与 `selfhost/ct-ast/emit/EmitInvariant.type.ct:211` 的自递归；
  `issues/selfhost/sh209-arch-hygiene-backlog.md:14` 也写「需 ctc 支持固有方法递归
  调用后塌缩」。

**支持 A 的诚实点 / 不利于己方**

- A 的四个候选名当前 0 命中，且不是 `Ops`/`Core`/`Aux`/`Mgr` 后缀（E1 读数 3）。
- A 只改 6 个源码文件 12 行（`selfhost/ct-ast/emit/EmitterCore.type.ct:135,321`、
  `selfhost/ct-ast/emit/EmitInvariant.type.ct:149`、
  `selfhost/ct-ast/grammar/ExprCore.type.ct:290,378,393,452,511,548`、
  `selfhost/ct-ast/grammar/ExprCallCheck.type.ct:244`、
  `selfhost/ct-ast/grammar/ExprOptional.type.ct:374`、
  `selfhost/ct-ast/grammar/ExprTypes.h.ct:897`），type 名、单元名、`import` 全不动；
  `test/ref1/check_expr_methods.py:35`、`:38`、`:40` 只是额外的 3 行测试面。
- A 能让 `trait∩type=∅` 门禁立刻变绿，并提前化解未来 D-39 晋升时的同基名冲突；B 不能。
- A 的 `bootstrap/ct-ast/EmitInvariant.c:666`、`bootstrap/ct-ast/EmitterCore.h:717`
  是 A 必须付的种子代价实证；不能把 A 说成「零成本」。

**A 的额外风险**

- `issues/selfhost/sh220-trait-ops-naming.md:79` 写明 160 个 trait 的最终名单由 ARCH
  出表；DEV 先给这 4 个定名，若 ARCH 的全局名单也用到同名，A 的 J-3 复查会失效。
  当前 0 命中只证明「不与现状冲突」，不证明「不与 SH-220 的归档名单冲突」。
- A 改完后 4 个单实现 trait 仍在：违反 `docs/language-spec.md:2267`、
  `selfhost/ct-ast/grammar/ExprCore.type.ct:28` 以下 D-39 的制度方向；折叠时名字仍会
  被删除，见 `issues/selfhost/sh219-trait-type-name-collision.md:110`。

## E3 — 可证伪预测

1. **B**：若按本席修订版 B 落地，`git diff --stat` 应只有 `docs/language-spec.md` 与
   `issues/selfhost/sh219-trait-type-name-collision.md`（0 个 `selfhost/**`、0 个
   `bootstrap/**`）；`trait∩type=∅` 门禁除这 4 对外应为空、对这 4 对必须
   命中白名单才绿。若 B 实现后需要改 loader 或产生 `.trait.ct`，则 B 的边界写错。
2. **A**：若实施 A，第一轮 `check-seed` 会红；重签后至少 18 个
   `bootstrap/ct-ast/**` 文件与 18 条 `bootstrap/MANIFEST.sha256` 改动，且
   `test/ref1/check_expr_methods.py` 的 3 行字符串锚点要同步。若实测种子不变，则我的
   E1 读数错误。
3. **C**：按 HEAD 现行文本 adopt C，不可能同时满足 J-6 的「D-37 设计窗 → SH-209 实施
   窗一致」；除非先改 D-37/D-41/D-64/SH-219 卡之一。若 SH-209 收口后这 4 个 trait
   仍在，C 在时间上失败；若它们消失且无白名单，则 C 在事实上成功、只修正了我的
   排期读数。
4. **折叠前置**：在 ctc 支持固有方法递归前，折叠 `EmitInvariant` 会触发
   「inherent method cannot recurse」；若实测可直接折叠，则
   `selfhost/ct-ast/grammar/StmtCore.type.ct:116` 的限制已经解除，C 的风险项应删除。
5. **B 的未来晋升**：若这 4 个 trait 中任一出现第二实现，B 的例外必须自动失效并改名
   或先折叠；若仍按旧例外保留且创建 `Foo.trait.ct`，会命中
   `docs/language-spec.md:223` 的同基名互斥。
6. **A 的命名协同**：若 `issues/selfhost/sh220-trait-ops-naming.md:79` 的 ARCH 名单
   出现 `InvariantChecker` 等 4 个候选名之一，A 的 J-3 需重新核验。

## E4 — 代价量化

| 方案 | 代码/规范改动 | 种子 | 验收/后续 | 风险 |
| --- | --- | --- | --- | --- |
| **A** | 6 文件 / 12 行（4 trait 声明 + 4 impl + 4 `use`）；测试 1 文件 / 3 行；候选名已核 0 命中 | **18 文件 / 107 行**（trait 专属符号）；MANIFEST ≥18 行；`check-seed` 两轮 | 使 `trait∩type=∅` 立刻可绿；化解未来 D-39 晋升冲突；折叠时名字被删 → **同一批 trait 再经历一次 seed 变更** | 本 battle 禁止 `selfhost/**`/`bootstrap/**`/`test/**`，J-4 窗内不可验证；不解决单实现 trait；与 SH-220 的 ARCH 全局名单可能冲突 |
| **B（推荐）** | 规范 §1 例外说明 + SH-219 卡处置段；0 代码 | **0** | 给拟议门禁 4 名白名单；例外限定「单实现 + 无 `.trait.ct`」，折叠/晋升时自动失效；不创建 `.trait.ct`、不改 loader | 例外可能被误读为长期许可；覆盖不了第二实现；若门禁先落地，必须同窗口写白名单；B 的旧「方法帽」理由须删除 |
| **C** | 本窗口 0；需同步 SH-219 旧窗与 D-37/D-41/D-64 的窗口矛盾 | 0 | 折叠成本归 SH-209（约 180 个单实现 trait）；4 个约占 2.2% | **J-6 在 HEAD 不闭合**：设计窗晚于实施窗、D-41 要求晋升后折叠、card 写旧窗；依赖 HEAD 不存在的 ctc 固有递归；等待期门禁仍红，仍要 B 式白名单 |
| **对照：现状（3 个选项之外）** | 不改名、不写例外 | 0 | 无动作 | 门禁一旦落地即红；本卡 P2 保持 open；D-39 晋升时仍会撞名 |

**量化结论**：A 的直接种子代价约为 B 的 18 个文件 / 107 行之多，且会在 D-37 折叠时
再付一次；B 的成本是两处规范文本与四个名字的白名单，且可在折叠或第二实现出现时
自动退场。C 的成本最低，但当前没有可核对的落地窗口。**以本窗口可执行性与风险计，
B 最优；C 作为 B 到期后的终态。**

## E5 — 对 A 最强论点的 steelman 回应

**A 最强论点**（合并 DEV 的 E1-2 / E3 / E5）：

1. 四个新名已实测 0 命中，是角色名词且无禁用后缀，J-3 干净；
2. 源码只动 6 文件 12 行，类型名/单元名/导入不动；
3. A 立刻关闭 SH-219/SH-220 共用的 `trait∩type=∅` 门禁，不留任何例外；
4. A 为未来 D-39「第二实现晋升」扫清同基名障碍——B 的例外在晋升那天无法覆盖自己；
5. 反观 C：折叠设计窗晚于实施窗，D-41 又把折叠排在 01-22～28 晋升之后，且折叠依赖
   尚未实现的 ctc 固有方法递归。C 的「等」可能等不到；B 的例外则是永久债。所以 A
   是唯一既不依赖未交付工程、又能让门禁立刻变绿的选择。

**回应**：

- **接受 1、2、3 的事实**。我不用「名字会撞」反对 A；J-3 通过是事实。A 也确实能让
  门禁立刻绿，这是 B/C 都做不到的。
- **但 4 是「预付款」而非当期收益**：D-39 的第二实现是假设事件；若它真的发生，A 现在
  多付的 18 个种子文件/107 行并未减少那一天的 `.trait.ct` 创建与接口实现工作量，只
  免了改名。B 把例外限定为「仍单实现、仍无 `.trait.ct`」，在晋升发生时自动失效并
  要求改名/先折叠——代价被推到真正需要的时刻。**为一个尚未出现的事件提前重签整个
  编译器种子，不符合本仓「一次只动一个变量」的纪律。**
- **5 的排期批评完全成立，但结论应是 B 而非 A**：C 的 J-6 在 HEAD 不闭合，我接受
  DEV 的窗口反证。正因 C 不能作为本窗口的处置，B 才是桥：0 代码、0 种子、给门禁
  4 名白名单；等 SH-209（或 D-37 设计落地后的实施窗）真折叠时，这 4 个名字与 B 的
  例外一起删除。A 只是在桥修好之前先自费铺一段路，且铺的路随后会被拆掉。
- **A 的「12 行」不是完整代价**：A 还要 `test/ref1/check_expr_methods.py:35`、
  `:38`、`:40` 三行，以及 18 个种子文件 / 107 行与 18 条 MANIFEST 摘要（`E1`、`E4`）。
  DEV 的 E4 自己把种子记为 35 文件 / 160 行；按更窄的 trait 专属符号口径也是 18 / 107。
  因此 A 至少是「12 源码行 + 3 测试行 + 18 种子文件」的一次完整批次，不是举手之劳。
- **B 的永久债风险已用「自动失效」条款消解**：例外只在这些名字「仍同时是单实现
  trait、仍在 `.type.ct` 内联、仍无 `.trait.ct`」时有效；`docs/language-spec.md:2267`
  与 `:2268` 的 D-37/D-39 一旦落实，例外自动退场。它不是「把双栖制度永久化」，而是
  「在折叠窗口未闭合前，不让一个尚未落地的命名门禁卡住 4 个已知特例」。
- **若所有者判定「门禁必须立即无例外」**：那 A 是合理的，但必须承认它是一次
  「先改名、再折叠」的双次 seed 批次，并另开实现窗（本 battle 禁触碰源码/种子）。
  在这种情况下我接受 A 作为 B 的替代，但 B 的资源代价仍更低；两案都不应在本窗口
  宣称 J-4 已满足。

## A 的失效条件（逐条）

1. **D-37 折叠覆盖这 4 个名字**（`issues/selfhost/sh219-trait-type-name-collision.md:110`
   明说跟随折叠解决）：A 的新名与重签在折叠时被删除，改名成为无效工作。
2. **种子两轮不能逐字节一致，或 `p88_metrics` 无法按新符号长度重 pin**：A 的 J-4
   失败（`docs/language-spec.md` 的种子/自举纪律）。
3. **A 的实施必须触碰本 battle 禁止的 `selfhost/**`、`bootstrap/**`、`test/**`**：
   本窗口无法重签、无法跑 `check-seed` 两轮，A 的 J-4 在当前 battle 内不可验证，
   只能另开实现窗。
4. **A 后仍保留 4 个单实现 trait**：违反 `docs/language-spec.md:2268` 的
   「禁止为单实现立 trait」；门禁即便对名字绿，D-39 的制度性债仍在。
5. **A 的候选名与 SH-220 的 ARCH 全局名单冲突**（`issues/selfhost/sh220-trait-ops-naming.md:79`）：
   当前 0 命中只说明现状，不保证最终名单；A 的 J-3 需在 SH-220 名单定稿后复验。
6. **A 做完而第二实现始终未出现、折叠又在其后执行**：未来 D-39 晋升收益没有兑现，
   只剩一次性种子成本与双次重签；A 的「提前化解未来冲突」在事实没有发生时不成立。
7. **A 与 D-37 折叠同批改同一批 trait**：折叠 diff 混入改名 diff，红/绿归因退化；
   这与本仓「一次只动一个变量」的验收纪律冲突。

- 席位：ARCH（反对席；本轮按 question.md 的 A/B/C 三选项给结论，推荐 B，C 为终态）
