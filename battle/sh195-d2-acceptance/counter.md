# battle/sh195-d2-acceptance 反对席（ARCH）· counter

- 仓库 `/Users/samxx/dsh-ws/ct-lang`，HEAD `eb9239f56`；`git status --short` 仅见本 battle 目录。
- 席位：ARCH（反对席）。唯一产物本文件；未改源码、卡、规范，未 commit/push。
- 标的：`question.md` 的方案 B（接受 D2 在 56 处收口、改验收口径）。battle 目录尚无
  `claim.md`（`ls` 只有 `question.md`、`seats/`），本席以 question 的 B 定义 + 卡面
  `## D2 收口记录` 为标的。

## 结论（先给）

- **反对 B（现文本）。** B 的立论基础逐项失效：口径改写无授权；「三处阻挡均不可绕」被
  收口记录**自己的落地切片⑩/⑫**与 type-cap 余量证否；两场既有 battle 不覆盖三阻挡；三条
  债无卡；SH-194 pin 是 **57** 不是 56；「已落地 12 切片」表内只有 **10** 行；四个受阻簇的
  22 处**全是可增长的行表/文本表**，不是收口记录所说的「非容器化对象」。
- **立场：A（严格）。** D2 验收保持「`realloc` 直调归零」；56 不算达标，SH-195 当前窗
  （12-23～01-16，尚有约 3 周）不关闭。执行顺序见末节：先修 pin/记账，再用「companion
  方法 helper」路径继续切片；只有实测确认某单元仍不可行，才立 LANG/治理债并排窗。
- 不选 C 作为主选：C 列举的待补事实（12/10、pin、4 簇可容器化、三处可绕性、两场 battle
  覆盖、三债卡、口径授权）本 counter 与 checker 报告已给出可检验结论；再把口径悬置，只会
  让 56 在排期内变成 B 的既成事实。但 **口径改写必须 REQ/REV 裁定 + 新 battle**，这一点
  与 C 一致。

---

## E1 证据（命令 + 原始输出）

### E1-1 56 处、4 簇 22 处（J-1）

```console
$ grep -rE "realloc\(" selfhost/ct-ast --include=*.ct | wc -l
56
$ for f in grammar/StmtMatch.type.ct grammar/Expr.h.ct grammar/MapBuild.h.ct pkg/PkgLock.type.ct; do printf '%s ' "$f"; grep -c "realloc(" selfhost/ct-ast/$f; done
grammar/StmtMatch.type.ct 6
grammar/Expr.h.ct 6
grammar/MapBuild.h.ct 5
pkg/PkgLock.type.ct 5
```

读数：56（30 文件，与 checker、收口记录一致）；4 簇 6+6+5+5=22，余 34，与收口记录
`:1109`「`StmtMatch` 6、`Expr` 6、`MapBuild` 5、`PkgLock` 5（受阻挡…）」一致。

### E1-2 SH-194 pin 合计 57，实测 56（J-1）

```console
$ bash tools/check.sh libc-ratchet 2>&1 | tail -1
libc-ratchet: OK (131 units, Mode 3; strcmp=1443 strlen=390 memcpy=86 memcmp=28 snprintf=0 malloc=66 realloc=56 free=491 void *=487)
$ awk -F'\t' 'NR>2{s+=$8} END{print s}' tools/gates/libc-ratchet-baseline.tsv
57
$ grep 'StmtSwitch.type.ct' tools/gates/libc-ratchet-baseline.tsv
selfhost/ct-ast/grammar/StmtSwitch.type.ct	1	0	0	0	0	0	2	0	0
$ grep -c 'realloc(' selfhost/ct-ast/grammar/StmtSwitch.type.ct
1
```

第 8 列为 `realloc`（与该工具输出的 `realloc=56` 对得上）。唯一 slack 是 `StmtSwitch`
pin 2 对实测 1：**`StmtSwitch` 再涨 1 处 `realloc`，`libc-ratchet` 仍会绿**。因此 B
所谓「SH-194 棘轮继续钉住剩余 56」不成立——它钉的是 57，留了 1 个单位余量。

### E1-3 收口记录「已落地 12 个切片」，实际 10 个（J-1）

```console
$ git log --oneline --all --grep="D2 切片" | grep -v "test(sh195)"
281cbd403 refactor(sh195): D2 切片⑫——AmalgamWriter 三个 grow 收敛（build 10→7，char * 不涨）
27335d28b refactor(sh195): D2 切片⑩——StmtSwitch label/goto 行收敛（grammar 23→22）
8af47125f refactor(sh195): D2 切片⑧——symbols 域收敛到单点 grower（realloc 17→3）
0693688b0 refactor(sh195): D2 切片⑦——emit EmitWriters 收尾，emit 域 realloc 归零
e3d240ade refactor(sh195): D2 切片⑥——emit EntryWriter 的 plan_hdr_state/seen/reach 上 core Vec
a2008b543 refactor(sh195): D2 切片⑤——lir LowerLoops 两张栈表上 core Vec<int>
d0ea6b75b refactor(sh195): D2 切片④——grammar Mem2Writes 两张边表上 core Vec<T>
adb9d4b5f refactor(sh195): D2 切片③——emit 三张 layout 状态表上 core Vec<int>
5c1ba9c16 refactor(sh195): D2 切片②——source/lex 文本缓冲上 core Vec<T>
a33737a27 refactor(sh195): D2 切片①——tir TGraph nodes/edges 上 core Vec<Tnode>/Vec<Tedge>
```

收口记录 `:1084` 写「已落地 12 个切片」，表内只有上述 **10** 个提交（编号 ①②③④⑤⑥⑦⑧⑩⑫）；
⑨/⑪/⑬ 在 `:1102-1107` 被描述为受阻，**未落地、无提交、非表行**。即使把「12」宽松读成
「编号到⑫」，`已落地` 二字仍然与表/历史冲突。这是收口记录自身的事实错误。

### E1-4 四个受阻簇都是可增长的行表/文本表，不是「非容器化对象」（J-1/J-2）

```console
$ grep -n "realloc(" selfhost/ct-ast/grammar/StmtMatch.type.ct
196:  grown = (char *)realloc(*buf, (size_t)ncap);                 # pat_buf_put 文本缓冲
322:  grown = (struct PatGroup *)realloc(*acc, ...);             # PatGroup 行表
374:  grown = (struct PatBind *)realloc(g->binds, ...);           # PatBind 行表
1075/1079/1083: (const char **)realloc((void *)g_pat.bname/btype/bpath, ...)  # 指针行表
$ grep -n "realloc(" selfhost/ct-ast/grammar/Expr.h.ct
2093/2097: (int *)realloc(...arg_line / ...arg_col, ...)         # 行数组
3601/3605: (const char **)/(int *)realloc(...ucalls / ...ucall_lines, ...)
7354/7381: (const char **)realloc(...qseg, ...)                  # 行数组（本地 + 字段）
$ grep -n "realloc(" selfhost/ct-ast/grammar/MapBuild.h.ct
795/812: (struct MapTable/MapBind *)realloc(...)                 # 行表
830/833/836: (const char **)/(int *)realloc(...params/uses/sizes, ...)  # 行数组
$ grep -n "realloc(" selfhost/ct-ast/pkg/PkgLock.type.ct
78: (char *)realloc(lock->buf, ...)                              # 文本缓冲
96/115: (struct LockRow/LockParsedRow *)realloc(...)              # 行表
134: (char **)realloc(*rows, ...)                                 # 指针行表
153: (struct PkgRec *)realloc(recs->buf, ...)                     # 行表
```

22 处全部是「倍增 + `realloc` + `memset`/文本追加」的可增长结构，正是 D2「大表容器化」
的对象；其中 `StmtMatch` 196、`PkgLock` 78 还是可在 slice ② 同法 `Vec<char>` 化的文本缓冲。
收口记录 `:1111`「其中相当部分是**非容器化对象**（单次 `realloc` 的文本块、`calloc`
初始化后的首次扩容、`Sh.h.ct` 的三个变参格式化器）」即使为真，也只适用于**余下 34 处**
的一部分；它不能给这 22 处做「不在射程」的背书。**B 即使按自己改写的「大表容器化」口径，
这 22 处也不达标。**

### E1-5 三处阻挡：规则真实，但「均不可绕」不成立（J-2）

**（1）`.type.ct` 禁文件级函数——规则真实。** `selfhost/ct-ast/grammar/Parser.h.ct:5057`
报 `a .type.ct unit cannot define a function`（零豁免，LANG-73）。它只禁**自由函数**；
同文件的 `static` 类内方法、以及 `impl` 里不带 `pub` 的私有方法都可以。规范原文：

```console
$ sed -n '1067,1068p' docs/language-spec.md
- 单元内私有 helper 既可以写成 `impl` 里不带 `pub` 的方法，也可以沿用 `.ct` 文件里的 `static`
  自由函数。
```

§4.60（`docs/language-spec.md:3261`、`:3284`）再确认私有方法不进 `.h`、同单元可调用。
收口记录自己的切片⑩就用了这条路：

```console
$ sed -n '120,123p' selfhost/ct-ast/grammar/StmtSwitch.type.ct
impl Stmt {
    /* S8b D2 (SH-195): the label and goto rows are one record type and the
       same grow, so both entries route through this single site. */
    static int ensure_label_rows(struct LabelRow **rows, int *cap, int need)
```

所以「① `.type.ct` 不能定义文件级函数」并没有挡住 helper 落点；挡住切片⑩设计的是 **12
方法帽**（`Stmt` 当时吃的是 pin 余量）。收口记录把①与②混写成两个独立阻挡，不准确。

**（2）companion 12 方法帽——对新增/增长面真实（D-067 B1，`type_cap_report --check`），
但同单元 companion 有余量。**

```console
$ python3 tools/type_cap_report.py --json | python3 -c "..."
AmalgamWriterTextNs host 12 None
ExprNs host 10 None
MapBuildNs host 4 None
MatchArmNs host 7 None
MatchGroupNs host 12 None
StmtMatchNs host 4 None
PkgLockNs host 12 None
```

`MatchGroupNs`/`PkgLockNs` 确实正好 12；但 `StmtMatch` 的 helper 可落 `StmtMatchNs`
（4→5）或 `MatchArmNs`（7→8）；`Expr` 可落 `ExprNs`（10→11）；`MapBuild` 可落
`MapBuildNs`（4→5）。都在 12 以内。**「无合法落点」只在坚持往已经满额的
`MatchGroupNs`/`PkgLockNs` 里加第 13 个方法时成立。**

`PkgLock` 更直接：5 个 `realloc` 都在 `PkgLockNs` 现有 12 个方法体内
（`pkgo_lock_reserve`、`pkg_lockrows_ensure`、`pkg_lockparsed_ensure`、
`pkg_ptrrows_ensure`、`pkgo_recs_ensure`，`PkgLock.type.ct:66-155`）。把其中一个方法体
改造成通用 grower（`void *` 基址，符合 `battle/d2-charstr-ratchet` 的让路规则），其余四个
方法改写为调用它——**方法数仍是 12，不新增方法、不需要自由函数、不触发 H7**。这是结构性
可行路径（尚未编译验证，证据局限见 E1-9）。

**（3）H7——真实门禁，但只针对新增自由函数的 `ct-free: pure|factory` 标签。**

```console
$ grep -n "ct-free:\\s\*(pure|factory)" tools/gates/source_audit.py
        m = re.search(r"ct-free:\s*(pure|factory)\b", a)
```

`free_fn_check` 的类别是 `pure | factory | ffi | entry | test | callback`
（`tools/gates/free_fn_check.py:40`），H7 只拦其中 `pure`/`factory`。用**方法**做 helper
根本不需要 `ct-free` 标签，`free_fn_check` 与 H7 都不触发。切片⑫的
`AmalgamWriterTextNs::amal_rows_grow`（`AmalgamWriter.h.ct:80`，调用点 `:609/:755/:1927/:2177`）
就是 `.h.ct` 里用方法 helper 绕过自由函数的既有先例。并且 `Expr.h.ct` 的 H7 baseline 为 1
（`tools/gates/source-audit-baseline.tsv:51`），`MapBuild.h.ct`/`Parser.h.ct` 为 0——
**在已有 baseline 内可另作讨论，但方法路径已先绕开该争议**。

**小结：** `.type.ct` 自由函数禁、12 方法帽、H7 三项都是真实的语言/门禁/政策约束；但收口
记录「三次实测，均不可绕」的结论只证明了**三个特定设计**（往满额 companion 加方法 /
新自由函数）会撞墙，没有证明**不存在落点**。它自己的落地切片⑩（`.type.ct` 内 `static`
方法）和⑫（`.h.ct` 内方法 helper）就是反例。`battle/symrows-private-helper` 的 J-1 还明确
记录「`e.ct`/`f.ct` 证明『私有静态 helper + 私有行记录』**可行**」，J-5 才把语言缺口限定为
「文件作用域 helper 拿不到 `self`」——不是「方法帽不可绕」。

### E1-6 两场既有 battle 不覆盖三处阻挡（J-3）

- `battle/symrows-private-helper/verdict.md` 判的是：J-1 四种 helper 写法部分成立、J-2
  Symbols 单点 grower 降幅、J-3 例外追踪格式、J-4 `Symbols.h` 不变、J-5 语言缺口立卡。
  它只裁定 `Symbols` 采单点 grower，并把「companion 方法可单元私有 / helper 可收 `self`」
  登记为 LANG 债；**全文没有裁定** `.type.ct` 文件级函数规则、12 方法帽、H7，也没有裁定
  `MatchGroupNs`/`PkgLockNs`。其 J-1 反而说私有静态 helper 可行。
- `battle/d2-charstr-ratchet/verdict.md` 只裁定 D2 收敛 grower 用 `void *` 基址、`char *`
  基线不为 D2 涨价；同样没有上述三条阻挡的任何条文。

因此收口记录 `:1120`「三条已在 `battle/symrows-private-helper`、`battle/d2-charstr-ratchet`
的裁决里留有依据」不成立；真实依据分别是 LANG-73/八期卡（1）、D-067 B1（2）、D-075/H7（3），
而这三者都没有授权把 D2 验收改成 56 收口。

### E1-7 三条 LANG/治理债没有卡；口径改写没有授权（J-3）

```console
$ grep -rln "companion 方法可.*私有\|单元私有 helper\|H7 允许" issues/
issues/selfhost/sh195-dogfooding-d2d3d4-remainder.md
$ ls issues/lang | grep -iE "private|helper|h7|ct-free|companion"
lang-11-same-base-unit-output-collision.md      # 匹配 "unit"，与本题无关
lang-38-builtin-string-helper-naming.md          # 匹配 "helper"，是命名，不是本题
```

`issues/lang/` 现有 79 张卡中，没有「companion 可单元私有/不受 12 帽」「`.type.ct` 允许
`ct-free` 单元私有 helper」「H7 允许有理由新增标签」中的任何一张。`battle/symrows-private-helper`
的后续明确写「语言债由 DEV 另立 LANG 卡」，但卡不存在。**B 的「三条债另立卡」目前是待办，
不是既成事实。**

授权方面，卡顶与排期两处原文仍是零：

- `issues/selfhost/sh195-dogfooding-d2d3d4-remainder.md:25`：
  `- D2：大表全部走 core 容器，\`realloc\` 直调归零（SH-194 口径）；`
- `docs/planning/master-schedule.md:133`：
  `| **12-23～01-16** | **SH-195** ... | selfhost 源码 | DEV | D2 realloc 直调归零；D3 snprintf 归零；D4 判定核心 match 化；seed 两轮逐字节 |`

只有收口记录 `:1121-1122` 单方面把口径改成「大表（行块/边表/状态表）容器化，散点 grow
收敛到单点」。`grep` 未找到 REQ/REV 裁定或 battle 裁决授权改写；checker 报告亦独立判定
「无 REQ/REV 或 battle 裁定」。**B 的验收口径在程序上未经授权。**

### E1-8 D2 夹具现状与进展（J-5）

```console
$ sh test/gates/d2_grammar3_realloc.sh
d2_grammar3_realloc: OK (grammar realloc=22)
$ sh test/gates/d2_build_realloc.sh
d2_build_realloc: OK (build realloc=7)
$ sh test/gates/d2_symbols_realloc.sh
d2_symbols_realloc: OK (symbols realloc=3, no Vec leak into Symbols.h)
```

D2 的 95→56 进展、上述夹具绿、`libc-ratchet` 绿都是真实且值得记录的；反对 B 针对的是
**验收口径与收口动作**，不是否认已落地的 41 处削减。D3/D4 的 31 个夹具因 SH-230 表序漂移
而红（checker 报告，HEAD `0b585f9ff` 已加 `--print-main` 修复接口；本席未复跑），这不改变
D2 未达标的结论；若在 D3/D4 证据仍红时关 SH-195，只会叠加验收证据缺陷。

### E1-9 证据局限（显式记录，不默绿）

- 未修改源码，故 E1-5 的「方法 helper 落点」「`PkgLock` 方法体内通用化」是**结构可行性
  判断**（余量 + 规范 + 既有切片先例），**不是编译/门禁实测绿证**。
- 未复跑完整 `check-all`/两轮 seed（预算）；本席复跑的是 `libc-ratchet`、type-cap 读数和
  3 个 D2 夹具。
- 未运行 `battle.sh check`（`claim.md` 缺失）；本 counter 只针对 question 的 B 定义。
- REQ/REV 授权检索基于仓内 `grep` 与 checker 报告交叉；不排除未落盘的讨论。

---

## E2 不利于己方（即支持 B）的事实

按席位要求，至少列一条硬事实：

1. **卡面「范围」本身写的是「D2 大表容器化剩余」**（`issues/selfhost/sh195-...md:14`），
   余下 34 处里确有非大表对象：`source/Sh.h.ct` 3 处变参格式化器、多个单元各 1 处的
   单次文本扩容。严格按「大表容器化」读，A 的零 `realloc` 会把这些也纳入射程，存在**范围
   蔓延**的正当批评。B 的「边界」直觉有一半文本依据；A 若坚持零，必须承认这部分代价。
2. **12 方法帽与 H7 确实是硬门禁，且我提出的绕法是未验证的结构方案。** `PkgLockNs` 在 12
   且无同单元其他 companion 余量（`PkgLock`/`LockRow`/`LockParsedRow` 都是 row 类型，不能
   带方法）；`MatchGroupNs` 也满额。我的「改现有方法体」需要改变 `pub static` 方法签名并
   引入 `void *` 计数，是否通过全部类型/行为检查尚未实测。若最终仍要做 D-067 的帽豁免或
   H7 改动，那就是决策级工作，B 的这一半论证成立。
3. **D2 的实质进展是真实的。** 95→56（−41）、D2 夹具绿、棘轮绿、每批 seed 重签与
   check-all 绿；A 的「56 不算达标」是验收字面问题，不是工作质量否定。把 A 说成「D2 白做」
   会失真，这也是反对席不应采取的立场。

---

## E3 可证伪预测

1. **若「三处阻挡不可绕」为真**，则给未满额的 companion 加 helper 必定变红或编译失败。
   预测：在 `StmtMatch.type.ct` 的 `StmtMatchNs`（现 4 方法）加 1 个 `static` helper
   （4→5），`type_cap_report --check` 仍绿、且同单元可调用；`ExprNs`（10→11）、
   `MapBuildNs`（4→5）同理。若任一被 type-cap/编译器拒绝，本预测被证伪，B 得一分。
2. **若 B 的「棘轮钉住 56」为真**，则 `StmtSwitch` 的 `realloc` 从 1 回到 2 必须让
   `libc-ratchet` 变红。预测：**仍绿**（pin 2、实测 1，见 E1-2）。这可用一个只改
   `StmtSwitch.type.ct` 的临时分支直接检验。
3. **若 B 的「三条债另立卡」在执行**，则关闭后 30 天内 `issues/lang/` 应出现与
   12 方法帽/`.type.ct` helper/H7 对应的新卡。预测：**不会出现**；届时 22 处仍是行表、
   SH-195 却已关闭。若 DEV 在关闭前补上三张卡并获 REQ/REV 口径裁定，本预测被证伪。

---

## E4 代价量化

| 方案 | 一次性代价 | 长期/风险代价 | 结论 |
| --- | --- | --- | --- |
| **A（严格，零）** | 56 处 / 30 文件。4 簇 22 处：`StmtMatch` 6、`Expr` 6、`MapBuild` 5、`PkgLock` 5，各约 1 切片（helper 落 4/7/10/4 方法余量，PkgLock 改现有方法体）；余 34 处（`Module.h.ct` 4、`Sh.h.ct` 3、`SymbolsTypeText` 2、`Pkg.h.ct` 2、`Parser.h.ct` 2、21 个单点文件）约 5–9 切片。每切片含 seed 重签（128 `.c`+130 `.h`、约 27 万行）、`check-seed` 两轮、`p88`、pin、17 硬门与 CI；粗估 9–13 切片、2–4 周。 | 若 34 处中非大表对象按卡面范围不属 D2，A 需先经 REQ/REV 收窄范围（不是 B 的单方改写）；若帽/H7 最终成为真阻挡，需 3 张债卡 + D-067/H7 决策 + 新 battle + 排窗（01-13 后依次 LANG-73、fmt、OO S4 等，D2 将顺延）。 | 当前窗约剩 3 周，22 处有望在窗内清；34 处可能溢出，需按 A 的第二分支排窗/立债。 |
| **B（现文本）** | 0 源码；改卡顶/排期/收口记录 3 处文本。 | 口径无授权；pin 57 留 1 个回归余量；22 处可增长表被「边界」豁免但无枚举清单；3 条债无卡；未来任何审查都无法从「边界」区分未完成。 | 省事但不可执行、不可验证；且 SH-195 仍不能关（D3/D4 证据另红）。 |
| **C（悬置）** | 补 12/10、pin、绕法实测、立债卡；至少 1 轮 battle/REQ 复核。 | 56 在「待裁」期间不降；排期到期时最可能滑向 B 的既成事实；且 C 的多数待补项本 counter 已给出结论。 | 作为过渡可以，作为终局会让验收继续悬空。 |

量化要点：22/56 是 **39%** 的剩余、且是 D2 目标定义里的「大表」；34/56 里至少
`Sh.h.ct` 3 处属非表。（`StmtMatch`/`Expr`/`MapBuild`/`PkgLock` 4 文件的 22 处是
1 个 helper + 4 个调用点级别的改动，不是 22 处独立工程。）A 的成本主要不是 22 处的
改写，而是**34 处的范围判定**与**每切片 seed/门禁的重签**。

---

## E5 对 B 最强论点的 steelman 与回应

**Steelman（把 B 说到最强）：**「D2 的验收字面虽是 `realloc` 归零，但卡面范围从头写的是
『大表容器化剩余』；归零只是代理指标。95→56 后余下 56 里相当部分是非表对象（单次文本块、
`calloc` 后首次扩容、`Sh.h.ct` 三个变参格式化器），把它们也 Vec 化是纯工程量、有语义风险。
剩 22 处在现有语言/治理下连续撞 `.type.ct` 函数禁、12 方法帽、H7，三处是真实规则/门禁；
继续追零要把 SH-195 拖进 LANG/决策流程，超出本窗范围。既有先例（`symrows-private-helper`
对 Symbols 采单点 grower + 立 LANG 债；`d2-charstr-ratchet` 用 `void *` 换 `char *`）都
说明『部分收口 + 棘轮冻结 + 债卡』是被接受的模式。SH-194 棘轮冻结余量，先关窗再排 D3/D4
的更大 AI 语料收益，是经济的选择。」

**回应：**

1. **代理指标说先撞上授权的墙。** 卡顶 `:25` 与 `master-schedule:133` 都写「`realloc` 直调
   归零」，范围行的「大表容器化」是任务域描述，不是验收条。要用代理指标替换验收，必须
   REQ/REV 裁定并同步两处文本（如 C 所述）；没有任何此类裁定（E1-7）。B 不能靠收口记录
   自己完成越权。
2. **即使接受代理指标，22 处仍不达标。** 收口记录称「相当部分是非容器化」的是余 34 中的
   部分对象；四个受阻簇的 22 处（E1-4）恰恰全是行表/文本表，没有一处能归入
   「单次 realloc 的文本块、calloc 初始化后的首次扩容、`Sh.h.ct` 变参格式化器」这三类
   例子。所以 B 的「按大表定义本就不在射程」对 22 处无一成立。Steelman 的 34/56 论点只
   能支持「收窄到只清大表」，不能支持「56 收口」。
3. **三处阻挡不是不可绕，而是该设计不可落。** 收口记录自己的切片⑩在 `.type.ct` 里用
   `static` 方法落 helper，切片⑫在 `.h.ct` 里用 companion 方法落 helper（E1-5）；`symrows`
   的 J-1 还明确「私有静态 helper + 私有行记录可行」。`MatchGroupNs` 满额不等于同单元
   `StmtMatchNs`/`MatchArmNs` 满额（4/7），`ExprNs`/`MapBuildNs` 也有余量（10/4）；
   `PkgLock` 的 5 处都在现有 12 个方法体内。真正的治理债（12 帽豁免、H7 放宽）只有在
   **方法路径实测失败后**才需要；现在就把治理决策当既成事实，是把实施问题倒推成语言缺口。
4. **「棘轮冻结」与「债卡」两项在 HEAD 都不存在。** pin 是 57 不是 56，`StmtSwitch` 2 对 1
   （E1-2），冻结并不完全；三债卡一张也没有（E1-7），`symrows` 裁决要求「DEV 另立 LANG 卡」
   的后续也未见落盘。拿「既有先例」背书，要先补上先例要求的物。
5. **经济性可以支持 A 的第二分支（立债/排窗），不能支持 B 的验收改写。** 若 34 处确实在
   卡面范围外，正确动作是 REQ/REV 明确收窄 + 22 处继续 + 债卡/新 battle；如果继续追零
   会挤压 D3/D4，可以按 A 的「另立债并排窗」处理，而不是在收口记录里把 56 写成达标。
   在 D3/D4 的 31 个夹具仍红时关 SH-195，经济性论证也说不通。

---

## B 的失效条件（逐条；任一命中，B 的「56 收口」结论即失效）

1. **pin ≠ 实测。** 收口记录称「SH-194 棘轮钉住剩余 56」，但 pin 合计 57、`StmtSwitch`
   pin 2 实测 1 → 「钉住」为假，且允许 +1 回归（已命中，E1-2）。
2. **12 ≠ 10。** 收口记录称「已落地 12 个切片」，表/历史只有 10 个，⑨/⑪/⑬ 未落地
   （已命中，E1-3）。
3. **22 处仍是可增长表。** 四个受阻簇 6/6/5/5 全是行表/文本表；若任一不是，B 的「非容器
   对象」说法才对它成立。实际全部是（已命中，E1-4）。
4. **companion 有余量 / 私有方法已存在。** 若同单元存在未满额 companion 或语言已支持
   unit-private 方法，则「无合法落点」不成立（已命中：`StmtMatchNs` 4、`MatchArmNs` 7、
   `ExprNs` 10、`MapBuildNs` 4；规范 §4.11.1/§4.60，E1-5）。
5. **收口记录自身切片是反例。** 切片⑩（`.type.ct` 内 static 方法）、切片⑫（`.h.ct` 内
   方法 helper）已落地；若它们存在，则「 `.type.ct` 不能落 helper / `.h.ct` 只能靠自由
   函数」不成立（已命中）。
6. **H7 只拦 free 函数的 pure/factory 标签。** 若方法路径可避开 `ct-free`，则 H7 不是
   helper 的必需门槛（已命中，E1-5）。
7. **两场 battle 未裁三阻挡。** 通读两份 verdict，无 `.type.ct` 函数禁/12 方法帽/H7 条文
   → 收口记录的「依据」不成立（已命中，E1-6）。
8. **三条债无卡。** `issues/lang/` 无对应卡、无 REQ/REV 裁定 → 「另立卡」是待办而非已办
   （已命中，E1-7）。
9. **口径改写无授权。** 卡顶/schedule 仍写零、无 REQ/REV/battle 授权 → B 越权（已命中，
   E1-7）。
10. **边界无枚举。** 「大表容器化 + 边界」没有列出哪些剩余属于边界；若如此则不可判定、
    不可复核。若 B 被引用为验收，必被下一轮 REQ/REV 打回（已命中）。
11. **未给 owner/触发/复核路径。** B 的文本未指定三债的 owner、新 battle 触发条件、
    schedule 更新提交范围；若如此，J-6 不闭合（已命中）。

> 失效条件 1、2、3、9 是**已成立**的事实；其余为可从 HEAD 直接检验、目前亦已成立。
> 换言之 B 不是「条件未满足」，而是「按现文本已被证伪」。

---

## 逐条判据（J-1…J-6）本席判定

| ID | 判定 | 依据 |
| --- | --- | --- |
| J-1 | ⚠️ 事实部分通过，收口记录不通过 | 56/30、22、34、pin 57/56 属实；但「已落地 12」实为 10（E1-1/2/3）。 |
| J-2 | ❌ B 的「三阻挡不可绕」不成立 | 规范允许私有方法；同单元 companion 有方法余量；收口自己的切片⑩/⑫ 用方法 helper；H7 只拦 free 函数的 pure/factory（E1-5）。 |
| J-3 | ❌ 未授权 | 两场 battle 不覆盖三阻挡；三债无卡；卡顶/schedule 仍旧文本；收口记录单方改写（E1-6/7）。 |
| J-4 | ⚠️ A 代价已量化但有范围问题 | 22 处可走方法路径；34 处含非表对象，可能需 REQ/REV 收窄或排窗；B 的下限风险（22 处行表被豁免、pin 留 1 余量）不可接受（E2/E4）。 |
| J-5 | ⚠️ D3/D4 证据另红；不影响 D2 的否 | D2 夹具 3/3 绿、`libc-ratchet` 绿；D3/D4 夹具因 SH-230 表序红（checker）。关 SH-195 前应一并处理。 |
| J-6 | ❌ B 不可执行；A 可执行 | B 缺 REQ/REV 授权、缺债卡、边界未枚举；A 的 pin 修正、记录纠正、方法 helper 切片与排窗均有明确 owner/动作。 |

---

## A 的执行路径与代价（若选 A）

1. **先修账**（1 个文本提交）：`tools/gates/libc-ratchet-baseline.tsv` 的
   `StmtSwitch` `realloc` 2→1（pin 合计 57→56）；收口记录「12 已落地」改为「10 已落地」，
   并把⑨/⑪/⑬ 标为「未落地设计」；`SH-195` 卡顶/`master-schedule:133` 保持零，不放入
   任何「已收口」措辞。
2. **再清 22 处**（当前窗内）：按 E1-5，
   - `StmtMatch` 6：helper 落 `StmtMatchNs`（4→5）或 `MatchArmNs`（7→8）；
   - `Expr` 6：helper 落 `ExprNs`（10→11）或 `ExprCoreNs`（2→3）；
   - `MapBuild` 5：helper 落 `MapBuildNs`（4→5）；
   - `PkgLock` 5：通用化现有 `pkg_*_ensure` 方法体（方法数保持 12），`void *` 基址按
     `battle/d2-charstr-ratchet` 规则登记，`char *` 不涨。
   每簇 1 切片，配红/绿夹具（`d2_grammar*`、`d2_*_realloc` 扩展），seed 重签 + `check-seed`
   两轮 + `p88` + `libc-ratchet` + 17 硬门 + CI。
3. **再清余 34 处**：按单元分组切片；对 `Sh.h.ct` 3 处变参格式化器与纯文本块，先由
   REQ/REV 明确是否属「大表」范围。若属，继续用 `Vec<char>`/现有容器路径；若不属，走
   **范围收窄的授权修改**（明确列出、不是 B 的沉默边界），22 处仍须清。
4. **只在实测失败后立债/排窗**：若某单元在方法路径下仍因 12 帽/H7/`.type.ct` 规则无法
   落点，才立 A/B/C 三张 LANG/治理债卡，指定 owner、触发与复核路径，新开 battle
   （现有两场不覆盖），并排入下一空窗。此时 SH-195 保持 open，D2 记「未完成」。
5. **代价**：见 E4，约 9–13 切片、2–4 周；pin/记录/夹具文本改动很小。相较 B 的「零成本
   改写」，A 的成本是**可预算的工程与重签**；相较 B 的风险（口径失守、22 处行表被豁免、
   pin 留余量、无债卡/无授权），这是更小的代价。

---

## 本席立场

1. **A：支持（严格）。** 保持 D2「`realloc` 直调归零」，56 不算达标；当前窗不关闭，先修
   pin 与 12/10 记账，再用方法 helper 路径清 22 处（必要时清 34 处或由 REQ/REV 授权收窄
   范围），实测不可行才立债排窗。
2. **B（现文本）：反对，且已被证伪。** 见失效条件 1–11 与 E1。
3. **C：可作过渡，不作终局。** 其待补事实多已闭合；若 REQ/REV 需要，可在 A 下先做
   「口径裁定 + 新 battle」两道程序，但不得以悬置替代对 56 是否达标的判定。
4. **任何口径改写**（包括把「大表容器化 + 边界」作为验收）必须由 REQ/REV 裁定并同步卡顶
   与 `master-schedule:133`，且「边界」须逐条枚举；在此之前，B 不能作为 SH-195 关闭的
   依据。

> 本席只负责证伪，不提出替代方案；以上「A 的执行路径」是 A 要成立所需的最小动作与代价
> 估计，不构成新的方案文本。
