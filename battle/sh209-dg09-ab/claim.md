# battle/sh209-dg09-ab 主张书（DEV / claim）

| 项 | 值 |
| --- | --- |
| 席位 | **proposer = DEV**（主张 A） |
| 主张 | **A′（A 经本席实测修正后的形态）**：(a) 清零**至多**使 (b) +1（N 条 (a) 收敛为 1 条 (b)，禁止 +N），且该 +1 须由 (a) 下降配对担保；**并优先选用 `get()` 形态以保持 +0**。写入 [D-117](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-117.md) 口径。<br>**原 A（"必然 +1"）已被本席自己的实测反例证伪，主动撤回**（见 E1-3 之二、附录 B F1） |
| 基线 HEAD | `a7de49842`（工作树只有未跟踪的 `battle/sh209-dg09-ab/`） |
| 被测半成品 | `.temp/wt-sh209-dg09g`（HEAD 之上：`ParseUnit.h.ct` **未提交**改动 + `dg09-b-register.tsv` 2 行 + 2 个未跟踪探针） |
| 本席写入 | **仅本文件**。未改源码 / 卡 / 主规范 / 其它任何文件 |

> **一句话（经本席实测两次自我修正后的定稿）**：
> **(a) 清零是否使 (b) +1，不是必然，而是「形态选择」的函数。** 本片半成品选用**文件作用域值定义** `static struct PuCfg g_pucfg;`，故 `b` 130→131；
> 若改选 **`PuCfg::get()` 内 function-local static**（`ast/StrPool.type.ct:42` 先例，D-117 明确不计入 (a)/(b)），则 **(a) 同样减 4 而 (b) 保持 130**。
> 因此本席**不为主张"必然 +1"辩护**——该命题已被本席自己的实测反例证伪（E1-3 之二）。
> 本席保留并可辩护的主张收窄为 **A′**：**(a) 清零在一个文件内至多使 (b) +1（不是 +N），且该 +1 必须由 ≥1 条 (a) 的下降换取**；
> D-117 需要补的不是"接受 +1"的豁免，而是**"同一文件的 (a) 收敛至多 +1 (b)"的上界规则 + 优先选用 `get()` 形态以保持 +0**。

---

## 0 争点重述与己方立场

question.md 把三种方案排成 A/B/C。本席把 A 的命题**精确化**为两条，避免被"接受 +1"这个模糊说法击穿：

- **A1（上界，可证伪）**：把 L83/L94/L95/L96 四条 (a) 的**全部**读写点收进**同一条**文件作用域记录值定义时，`b_mutable_defs` **恰好 +1、而不是 +4**。
  即：**(a) 的 N 条可以在 (b) 上收敛为 1 条**。这是 A 的**真实价值**——它把"4 条债务"压成"1 条债务"。
  **（本席已撤回更强的"必然 +1"：`get()` 形态可让本片 +0，见 E1-3 之二。）**
- **A2（口径修法）**：D-117 §裁定须补两条：
  ①**上界规则**：一个文件的 (a) 收敛**至多**使 `b_mutable_defs` +1（禁止 +N）；
  ②**配对规则**：每 +1 (b) 必须由该片 ≥1 条的 (a) 下降担保（`Δa ≤ −1 ∧ Δb ≤ +1`），记入片记录表，**不重写 baseline 文件**；
  ③**优先规则**：若 `get()` 内 function-local static 形态可达，**必须**选该形态（+0），不得为省事而选文件作用域值定义。

**本席明确不做的事**：不主张 (b) 可以无条件上涨；不主张 D-117 的 ratchet 是错的；不主张"只要承认 +1，任何 +1 都合法"。

---

## E1 可复制的完整命令 + 原始输出（§7.7：不得改写、不得摘要代替）

环境：`/Users/samxx/dsh-ws/ct-lang`，`python3`（3.x），macOS；两棵树各跑三条命令，**输出逐字照抄**。

### E1-1 HEAD `a7de49842`（干净树，作为对照基线）

```console
$ cd /Users/samxx/dsh-ws/ct-lang && git rev-parse --short HEAD && git status --short | head -20
a7de49842
?? battle/sh209-dg09-ab/
```

```console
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
rc=1
```

```console
$ python3 tools/check-dg09-scope.py --class b
dg09(b): b_mutable_defs=130  baseline=130  ns_stateful_types=26  baseline=26  files=55 [info]
dg09(b): ratchet ok
rc=0
```

```console
$ python3 tools/check-dg09-scope.py --register
dg09(b-register): rows=130  scan=130  diff=0
rc=0
```

### E1-2 半成品树 `.temp/wt-sh209-dg09g`（同一工具、同一命令）

```console
$ cd /Users/samxx/dsh-ws/ct-lang/.temp/wt-sh209-dg09g && git rev-parse --short HEAD && git status --short
a7de49842
 M selfhost/ct-ast/grammar/ParseUnit.h.ct
 M tools/gates/dg09-b-register.tsv
?? test/ast/p209_pucfg_state.sh
?? tools/pucfg_state_check.py
```

```console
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
rc=1
```

```console
$ python3 tools/check-dg09-scope.py --class b
dg09(b): b_mutable_defs=131  baseline=130  ns_stateful_types=26  baseline=26  files=55 [info]
dg09(b): VIOLATION b_mutable_defs=131 rose above baseline 130
rc=1
```

```console
$ python3 tools/check-dg09-scope.py --register
dg09(b-register): rows=131  scan=131  diff=4
  missing (in scan, not registered): selfhost/ct-ast/grammar/ParseUnit.h.ct:88 g_pucfg
  missing (in scan, not registered): selfhost/ct-ast/grammar/ParseUnit.h.ct:98 g_ct_cnames
  stale (registered, not in scan): selfhost/ct-ast/grammar/ParseUnit.h.ct:105 g_ct_cnames
  stale (registered, not in scan): selfhost/ct-ast/grammar/ParseUnit.h.ct:95 g_pucfg
rc=1
```

**E1 的读法（本席主动给出，防止被误用）**：`a 11→7` 是本片目标的**直接兑现**（4 条 (a) 全清）；
`b 130→131` 是 A1 所指的**定向 +1**；`register diff=4` 是**登记表行号错位**（`g_pucfg` 登记在 95、实测在 88；`g_ct_cnames` 登记在 105、实测在 98），
**不是 (b) 形状错误**——按 D-117 E4，这是片内必须修完的收尾项，且**修法不改数字**（diff→0 时 `b` 仍为 131）。
`ns_stateful_types` 26→26 **未动**，说明本片没有新增任何 `*Ns` 藏状态。

### E1-3 前五片轨迹核对（question.md J-1 的明确要求）—— **己方独立复算**

**复算方法（工具在 `76560d834` 才落地，故用 HEAD 的扫描器对历史树跑 `--root`，避免"逐片用当时工具"的口径漂移）**：

```console
$ cd /Users/samxx/dsh-ws/ct-lang && for c in 926c40167 3e6d11b8b 7d9f3a911 a7de49842; do d=.temp/wt-hist-$c; rm -rf $d; git worktree add -q --detach $d $c; done
$ python3 tools/check-dg09-scope.py --root <tree> --class a ; python3 tools/check-dg09-scope.py --root <tree> --class b
```

原始输出（逐字）：

```console
--- 926c40167 : fix(docs): ctc issue 状态行规范化为 open（g6 CI-13） ---
  a: dg09(a): a_mutable_defs=14  (target 0)  files=6 [info]
  b: dg09(b): b_mutable_defs=130  baseline=-  ns_stateful_types=26  baseline=-  files=55 [info]
--- 3e6d11b8b : sh209(dg09): LirPrint 的 range 游标 → LirPrinter 实例字段 ---
  a: dg09(a): a_mutable_defs=13  (target 0)  files=5 [info]
  b: dg09(b): b_mutable_defs=130  baseline=-  ns_stateful_types=26  baseline=-  files=55 [info]
--- 7d9f3a911 : sh209(dg09): Emitter 的 slice 标志 → EmitModes 实例字段（第 ---
  a: dg09(a): a_mutable_defs=12  (target 0)  files=4 [info]
  b: dg09(b): b_mutable_defs=130  baseline=-  ns_stateful_types=26  baseline=-  files=55 [info]
--- a7de49842 : sh209(dg09f): deny_deprecated 收进 struct Diag（D-117 ---
  a: dg09(a): a_mutable_defs=11  (target 0)  files=3 [info]
  b: dg09(b): b_mutable_defs=130  baseline=130  ns_stateful_types=26  baseline=26  files=55 [info]
```

（复算后已 `rm -rf .temp/wt-hist-*` 与 `git worktree prune`，未在仓库留痕。）

| 片 | 提交 | `a` | `b` | `types` | `--register` | (a) 处置形态 |
| --- | --- | --- | --- | --- | --- | --- |
| 第四片 `LirPrint` | `926c40167`（片前） | **14** | 130 | 26 | — | — |
| 第四片 `LirPrint` | `3e6d11b8b`（片后） | **13** | **130** | 26 | — | 收为**已有**记录字段 `LirPrinter.k`，**−1 / b 不变** |
| 第五片 `Emitter` | `7d9f3a911`（片后） | **12** | **130** | 26 | — | 收为**已有**记录字段 `EmitModes.slice_used`，**−1 / b 不变** |
| 第六片 `Diag` | `a7de49842`（片后） | **11** | **130** | 26 | diff=0 | 收为**已有**记录字段 `Diag.deny_deprecated`，**−1 / b 不变** |
| **第七片 `ParseUnit`（本片，半成品）** | `a7de49842`+wt-g | **7** | **131** | 26 | **diff=4** | 收为**新**记录 `g_pucfg`，**−4 / b +1** |

**轨迹结论（这是 E1 里最重要的一条，也是本席主动交出的边界）**：
**前五片没有一片出现 +1**，因为它们收进的记录（`LirPrinter`/`EmitModes`/`Diag`）**本来就已存在于文件中且已被统计为 (b)**。
所以「(a)→(b) 必然 +1」**不是普遍规律**，其严格表述是：

> **(a) 清零是否使 (b) +1，取决于文件里是否已有一个「可承载该状态、且在 (b) 箱内」的记录。**
> 有 → +0（前五片）；无 → **+1（本片）**。

本席据此**主动把 J-1 的"是否普遍规律"答成"否"**。这是本席证据里**最不利于己方的一条**，见 E2-3。
（初稿此处写"本片必然 +1"，**该措辞在 E1-3 之二实测后已被撤回**：本片若用 `get()` 形态则 +0。）

**E1-3 之二（决定性的第二次自我修正）**：`get()` 内 function-local static 形态**确实不计入 (b)**，已实测：

```console
$ python3 tools/check-dg09-scope.py --root .temp/wt-sh209-dg09g --report
dg09-scope report  surface=selfhost/ct-ast/**/*.ct  files=131
  definitions (mutable): 138
  (a) a_mutable_defs   : 7 in 2 file(s)
  (b) b_mutable_defs   : 131 in 55 file(s)
  const_tables (excluded): 13
  ns_stateful_types    : 26 in 20 file(s)
```

`(b)` 的 55 文件行表中，**`ast/StrPool.type.ct` 一条都不出现**（`--report` 的 `-- (b) per file --` 段无该文件；该文件只有 `impl StrPool` 的 4 个方法，无文件作用域定义）。
而 `selfhost/ct-ast/ast/StrPool.type.ct:42` 的 `static struct StrPool *pool;` **就在 `get()` 体内**。
**→ 结论：把本片的 `g_pucfg` 从「文件作用域值定义」改成「`PuCfg::get()` 内的 function-local static」形态，(a) 仍减 4、而 (b) 保持 130。**
**这就是 question.md L24「必然 +1」命题的直接反例，且它不需要新类型、不撞 type-cap、不需要新 D 授权新类型。** 本席据此把主张从 **A 降为 A′（条件式）**，并在附录 B 的 F1 中登记为"主张可能不成立"的第一候选。

---

## E2 `file:line` 锚点（HEAD `a7de49842`；至少 1 条支持、至少 1 条不利于己方）

行号均经 `sed -n` 逐条核对，两棵树均存在且内容匹配。

### E2-1 支持己方：4 条 (a) 的**全部**读者-写者都在 `pub struct PuCfg` 定义（L214）**之前**

```
$ grep -n "^struct \|^pub struct \|^impl \|^static " selfhost/ct-ast/grammar/ParseUnit.h.ct | sed -n '1,40p'
51:pub struct ParseUnit {
58:pub struct ParseUnitOpts {
77:static struct Arena *g_pe_arena;      ← (b)
...
83:static int g_pe_inited;               ← (a) #1
89:struct UnitCNameRow {                 ← 行内 struct 定义
93:static struct UnitCNameRow g_ct_cnames[CT_CNAME_MAX];   ← (b)
94:static int g_ct_ncname;               ← (a) #2
95:static char *g_ct_cname_buf;          ← (a) #3
96:static int g_ct_cname_len;            ← (a) #4
99:static int ct_cname_ident(int c)      ← 读者/写者 A（裸文件作用域函数）
106:static void ct_cname_reset(void)      ← 读者/写者 B
117:static int ct_cname_scan(const char *src, int len)   ← 读者/写者 C
214:pub struct PuCfg {                    ← 记录定义
229:impl PuCfg {
```

`grep -n` 出的全部 4 条 (a) 的读写点：

```
$ grep -n "g_pe_inited\|g_ct_ncname\|g_ct_cname_buf\|g_ct_cname_len" selfhost/ct-ast/grammar/ParseUnit.h.ct
83:static int g_pe_inited;
94:static int g_ct_ncname;
95:static char *g_ct_cname_buf;
96:static int g_ct_cname_len;
108:    g_ct_ncname = 0;
109:    if (g_ct_cname_buf) {
110:        free(g_ct_cname_buf);
111:        g_ct_cname_buf = 0;
113:    g_ct_cname_len = 0;
129:    g_ct_ncname = 0;
182:                if (p > s0 && g_ct_ncname < CT_CNAME_MAX) {
184:                    g_ct_cnames[g_ct_ncname].type = tp;
185:                    g_ct_cnames[g_ct_ncname].cname = pending;
186:                    g_ct_ncname++;
208:    g_ct_cname_buf = buf;
209:    g_ct_cname_len = len;
233:    g_pe_inited = 0;
240:    if (g_pe_inited) return;
246:    g_pe_inited = 1;
264:    g_pe_stream.set_src(g_ct_cname_buf ? g_ct_cname_buf : src);
273:    for (i = 0; i < g_ct_ncname; i++)
280:    return g_ct_ncname;
```

**19 处引用中，L108–L209 这 12 处位于 L214 之前**，其中 **L108–L209 全部在三个裸文件作用域函数内**（`ct_cname_reset`/`ct_cname_scan`），
**不在** `impl PuCfg` 体内。这是本席的核心事实：**该状态不由 `PuCfg` 的构造/方法独占，而是由文件级 free 函数共用**。

```console
$ grep -rn "g_pe_inited\|g_ct_ncname\|g_ct_cname_buf\|g_ct_cname_len" --include=*.ct selfhost/ct-ast | grep -v "grammar/ParseUnit.h.ct"
（无输出，rc=1）
```

→ 4 条 (a) **全部单文件**、**无跨单元读者**。这是**支持 A 的**最有利一条：本片不必动 ABI、不必动其它单元，范围可控。

补充支持：`PuCfg` 目前是**零字段**（L214–215）：`pub struct PuCfg {` 后直接 `}`，故加字段不撞 type-cap（`tools/gates/type-cap-baseline.tsv` 中 `grep -n "PuCfg"` **无行**，即无 pin）。

### E2-2 支持己方：`Diag` 第六片证明「收进已有记录」是 +0（A 的对照臂）

```
$ grep -n "deny_deprecated" selfhost/ct-ast/diag/Diag.h.ct | head
100:       `codes`, not a file-scope global. `DiagCfg::deny_deprecated` writes the
102:    int  deny_deprecated;
598:                if (self->deny_deprecated && w->msg
607:                    || (wk == 17 && self->deny_deprecated)
828:        if (self->deny_deprecated) {
846:                if (self->deny_deprecated && w->msg
1164:    pub static void deny_deprecated(int on)
1166:        g_diag.deny_deprecated = on ? 1 : 0;
```

`g_diag`（`diag/Diag.h.ct:1004` 前后，`DiagCfg::deny_deprecated` 写入处 L1166）**本来就在 (b) 箱**。所以第六片 `a 12→11`、`b 130→130`。
**这证明 +1 与 +0 的差别是"记录是否存在"，不是"实现好坏"。** 本片没有可用记录，因此 +1。

### E2-3 **不利于己方**（§7.7 强制，本席给三条，且第一条最伤）

**(i) 前五片一次都没有 +1 —— 「必然」二字在经验上不成立。**
见 E1-3 表：第四/五/六片 `b` 恒为 130。若 A 的口径是"收敛必然 +1"，则前五片也应各 +1，实际为 0。
**这意味着 A 不能作为普遍规则写进口径，只能作为"无既有记录时可 +1"的例外条款**；而例外条款一旦入 D，B 与 C 都会追问"例外边界在哪"。
本席接受这一限缩（见 §A2 与 E5-1），但**必须诚实地承认 question.md 的"(a)→(b) 收敛必然 +1"作为普遍命题是假的**。

**(ii) 半成品里 16 处 `g_pucfg` 访问中，有 10 处在 `impl PuCfg` 之外（裸文件作用域函数），不是"实例化"。**

按逆序花括号扫描定位每处访问的宿主块（脚本见附录 A-1；输出逐字）：

```
 110 encl@108 bare  static void ct_cname_reset(void)                   | if (g_pucfg.cname_src) {
 111 encl@109 {     {                                                  | free(g_pucfg.cname_src);
 112 encl@109 {     {                                                  | g_pucfg.cname_src = 0;
 114 encl@108 bare  static void ct_cname_reset(void)                   | g_pucfg.cname_len = 0;
 130 encl@118 bare  static int ct_cname_scan(const char *src, int len) | g_pucfg.cname_rows = 0;
 183 encl@119 {     {                                                  | if (p > s0 && g_pucfg.cname_rows < CT_CNAME_MAX) {
 185 encl@119 {     {                                                  | g_ct_cnames[g_pucfg.cname_rows].type = tp;
 186 encl@119 {     {                                                  | g_ct_cnames[g_pucfg.cname_rows].cname = pending;
 187 encl@119 {     {                                                  | g_pucfg.cname_rows++;
 209 encl@118 bare  static int ct_cname_scan(const char *src, int len) | g_pucfg.cname_src = buf;
 210 encl@118 bare  static int ct_cname_scan(const char *src, int len) | g_pucfg.cname_len = len;
 217 encl@  0 <file scope> <file scope>                                | cursor, the blanked source copy, its length) live on
 247 encl@243 impl  impl PuCfg {                                       | g_pucfg.pe_inited = 0;
 254 encl@251 impl  impl PuCfg {                                       | if (g_pucfg.pe_inited) return;
 260 encl@251 impl  impl PuCfg {                                       | g_pucfg.pe_inited = 1;
 278 encl@273 impl  impl PuCfg {                                       | g_pe_stream.set_src(g_pucfg.cname_src ? g_pucfg.cnam
 287 encl@275 {     {                                                  | for (i = 0; i < g_pucfg.cname_rows; i++)
 294 encl@284 {     {                                                  | return(g_pucfg.cname_rows);
```

（L217 是注释行，不计）→ **写点 9 条：L112/L114/L130/L187/L209/L210/L247/L260（+L111 的 `free`）；其中 L112–L210 共 8 条写点在裸函数内，仅 2 条（L247/L260）在 `impl PuCfg` 内。**
这**削弱**"状态由记录承载、记录方法独占"的叙事：`g_pucfg` 更像**一个换了名字的文件级全局**（从 4 个裸标量变成 1 个记录的字段），
而 `ct_cname_reset`/`ct_cname_scan` **依旧**是可从任意函数直接读写的文件级存储。**REV 若指控这是"伪实例化/换皮"，本席承认该指控在形状上部分成立**（见 E5-1 的回应：但这不改变计数事实，且 D-117 的口径本就只数形态不数封装质量）。

**(iii) 半成品自己给出的口径冲突。**
工作树 L216–217 的注释原文：

```
   the parse session's own state is no longer four bare file-scope values: the
   singleton set's init flag and the `#c-name` pre-scan scratch (the row
   cursor, the blanked source copy, its length) live on the `g_pucfg` record
   declared above. The record is a (b) definition like `g_pe_sym` -- the state
   is in the row table, the name is only the holding slot -- ...
```

它把 `g_pucfg` 类比为 `g_pe_sym`（`struct Symbols *` 句柄）。但 `g_pucfg` 是**值定义** `static struct PuCfg g_pucfg;`，`g_pe_sym` 是**指针**。
按 VERDICT §3.3/K4，句柄与值定义虽同属 (b) 箱，**但"状态在 `X` 实例里"这句话对值定义不成立**——状态就在 `g_pucfg` 自身。
这条注释是本片**自己把 (a)→(b) 的性质说错**的证据，属"不利于己方"，且是**可修的小错**（改注释即可，不改数字）。

---

## E3 可证伪预测（"若己方成立，运行 X 应得到 Y"，一次性可验证）

| # | 预测 | 验证命令（一行可跑） | 预期输出 | 一次性可判 |
| --- | --- | --- | --- | --- |
| **P1** | 本片 (a) **恰好** 11→7（4 条全清），(b) **恰好** 130→131（+1 不多不少） | 在 wt-g 跑 `python3 tools/check-dg09-scope.py --class a; python3 tools/check-dg09-scope.py --class b` | `a_mutable_defs=7` / `b_mutable_defs=131` | ✅（E1-2 已实测；作可复核预测） |
| **P2** | **不存在** (a)=7、(b)=130 的可行解：任何保留 `PuCfg` 零字段的改法都会让 4 条 (a) **原样存在**（a=11） | 在一份把 `g_pucfg` 删掉、其余保持 worktree 内容的树上跑 `--class a` | `a_mutable_defs=11`（4 条回到 L83/94/95/96） | ✅ |
| **P3** | **`source/Intern.h.ct` 走 `Intern::get()` 形态 → (a)=0 且 (b)=130（+0）**；前提是 5 条 (a) 的读写点能收进 `impl Intern` 的实例方法且不触发 D-116/B8 | 改造后跑 `--class a` / `--class b` | `a_mutable_defs=0`（Intern 5 条全清）、`b_mutable_defs=130` | ✅ |
| **P4** | **`grammar/Mem2Writes.type.ct` 是 +0 的"甜点片"**：10 处访问**全部**在 `impl Mem2WritesNs`（L85 起）体内，**无任何裸文件作用域函数读写**（实测见下），故只需把 `mem2_args`/`mem2_calls` 搬进该 `impl` 对应的实例字段即可，**不需要新增文件作用域值定义** | 改造后跑 `--class a` / `--class b` | `a` 减 2、`b` **=130 不变** | ✅ |
| **P5** | **"Intern 与 Mem2Writes 撞同一堵墙"= 假**，且**本片 ParseUnit 撞的墙与这两片都不同**：三片按"访问点分布"分成三类 | 见下方 E3-附 表 | 见下方 | ✅ |
| **P6** | **P3–P5 合起来证伪"必然 +1"**：Mem2Writes 片若跑出 (a)=0 且 (b)=130，"收敛必然 +1"作为普遍规律**即被判死**；本席接受该结论并**已预先写在 §A2** | Mem2Writes 落地后跑 `--class b` | `b_mutable_defs=130` | ✅ |
| **P7** | **本片改 `get()` 形态亦可 +0**：把 wt-g 的 `static struct PuCfg g_pucfg;`（L88）改为 `impl PuCfg { pub static struct PuCfg *get(void) { static struct PuCfg c; … return &c; } }`，并把 16 处 `g_pucfg.x` 改为 `PuCfg::get()->x`，则 `a` 仍为 7 而 `b` 回落到 130 | 改造后跑 `--class a` / `--class b` | `a_mutable_defs=7`、`b_mutable_defs=130` | ✅ **这是 A 的最强反例，本席主动给出** |

**本席主动声明**：**P1 是唯一"必然 +1"的证据点（单点，不可外推）**。P3–P6 是**对己方不利方向**的预测——若成立，A 必须退为**条件式**（"无既有可承载记录时，允许以 (a) 减少换取 (b) +1"）。
**本席押注：P3/P4 成立**（即 +1 是可避免的，本片 +1 是因为**没选已有的 `Intern`/`Mem2Writes` 承载形态**），
因此**A 的正确写法不是"接受 +1 为常态"，而是"接受 +1 为可批准的一次性例外，且优先选 P3/P4 的 +0 形态"**。

### E3 附：`Intern.h.ct` 与 `Mem2Writes` 是否撞同一堵墙 —— 结论（本席明确回答）

**答：不撞同一堵墙；三片各撞各的。这是本席 E3 里最可能自我否证的一条预测，实测后已修正。**

**实测依据（本席跑的两段宿主块定位，输出逐字）**：

```console
$ # grammar/Mem2Writes.type.ct 的 mem2_args/mem2_calls 全部访问点（脚本同附录 A-1，换文件）
  71 encl@  0 <file scope>                                   | static Vec<struct ct_mem2_arg> mem2_args;
  72 encl@  0 <file scope>                                   | static Vec<struct ct_mem2_call> mem2_calls;
  90 encl@ 85 impl Mem2WritesNs {                            | if (mem2_args.len() >= CAP_LIMIT) return -1;
  96 encl@ 85 impl Mem2WritesNs {                            | if (mem2_args.push(a) == 0) return -1;
 104 encl@ 85 impl Mem2WritesNs {                            | if (mem2_calls.len() >= CAP_LIMIT) return -1
 108 encl@ 85 impl Mem2WritesNs {                            | if (mem2_calls.push(c) == 0) return -1;
 286 encl@ 85 impl Mem2WritesNs {                            | for (e = 0; e < mem2_args.len(); e++) {
 287 encl@ 85 impl Mem2WritesNs {                            | struct ct_mem2_arg *ae = mem2_args.at(e);
 305 encl@ 85 impl Mem2WritesNs {                            | for (c = 0; c < mem2_calls.len(); c++) {
 306 encl@ 85 impl Mem2WritesNs {                            | struct ct_mem2_call *cc = mem2_calls.at(c);
```

→ **Mem2Writes 的 8 处访问点 100% 落在同一个 `impl Mem2WritesNs` 体内**。对比 ParseUnit：**10/16 处落在裸文件作用域函数**（E2-3(ii)）。
这就是"同一堵墙"问题的真正答案——**墙不是"文件与文件"的差异，而是"访问点是否已归属单一 `impl`"的差异**。

| 文件 | 有无现成记录 | `(a)` 条目 | 收进已有记录会不会 +1 | 真正的墙 | 预测 (a)=0 后的 `b` |
| --- | --- | --- | --- | --- | --- |
| `grammar/Mem2Writes.type.ct` | **有** `pub struct Mem2Writes { int unused; }`（L74-76） | 2（L71/72，`Vec<…>` 值） | **+0** | **无墙**：8 处访问全在 `impl Mem2WritesNs` 体内；`Vec<T>` 是值可直接成字段 | **130** |
| `source/Intern.h.ct` | **有** `pub struct Intern { int unused; }`（L39-41） | 5（L63/100/101/102/103） | **+0**（用 `Intern::get()` 内 function-local static，同 `StrPool.type.ct:42`） | **耦合墙**：`g_ct_dir_ncname`（L63）是 `g_ct_dir_cnames`（L62，**(b) 冻结项**）的游标，二者必须同时迁；且 `g_iset`/`g_ilen` 是并行数组句柄，`impl InternNs` 内 `reset`（L281-289）与 `grow`（L129-157）分在两个方法里 | **130** |
| `grammar/ParseUnit.h.ct` | **有** `PuCfg`，但**零字段**且定义在 L214（**读者之后**） | 4（L83/94/95/96） | **+1**（若用文件作用域值定义）/ **+0**（若用 `PuCfg::get()` 内 static） | **顺序墙 + 分散墙**：`PuCfg` 定义在 L214，而 4 条 (a) 的读写点在 L108–L209，**且 10/16 处落在 `ct_cname_reset`/`ct_cname_scan` 两个裸文件函数里**，不在任何 `impl` 内 | **131**（实测）/ **130**（若改 `get()` 形态） |

**关键反证锚点（不利于己方）**：`source/Intern.h.ct:36-38` 与 `grammar/Mem2Writes.type.ct:69-70` 的注释都自称"process-scoped / stateless unit"，
而二者的"现成记录"（`Intern.unused`、`Mem2Writes.unused`）都是 REF-3c O7.x 造出来的**零信息空壳**。
**但空壳与否不是决定因素**——决定因素是**访问点是否已归属单一 `impl`**（Mem2Writes：是 → 无墙；ParseUnit：否 → 有墙）。

> **本席在 E3 内自我修正两次，两次修正均保留原文可追溯**：
> - 初稿 P3/P4 预测两片均 +0（基于"有现成记录"）；
> - 一次修正：查出 `Intern.unused`/`Mem2Writes.unused` 是空壳 → 改判两片均 +1；
> - **二次修正（定稿）**：实测 Mem2Writes 的 8 处访问全在单一 `impl` 内、ParseUnit 的 10/16 处在裸函数内 → 改判 **Mem2Writes +0（无墙）/ Intern +0（用 `get()` 形态，但有耦合墙）/ ParseUnit +1 或 +0（取决于是否用 `get()` 形态）**。
>
> **定稿结论**：**+1 不是必然，是"是否选用 `get()` 形态"与"访问点是否已归属单一 `impl`"的函数。** 这是本席对 J-1 的最终回答。
> **J-1 的"是否普遍规律"答：否。** question.md L24 的"必然 +1"作为普遍命题**已被本席自己的实测反例证伪**（`StrPool` 形态 +0）。

---

## E4 代价量化（改动文件数 / 行数、影响门禁、回退步骤）

### E4-1 本片（第七片）实测代价 —— 半成品树 `git diff --stat` 原始输出

```console
$ cd /Users/samxx/dsh-ws/ct-lang/.temp/wt-sh209-dg09g && git diff --stat
 selfhost/ct-ast/grammar/ParseUnit.h.ct | 60 +++++++++++++++++++++-------------
 tools/gates/dg09-b-register.tsv        |  3 +-
 2 files changed, 39 insertions(+), 24 deletions(-)
```

| 项 | 数量 | 出处 |
| --- | --- | --- |
| 已改文件（tracked） | **2** | 上述 diffstat |
| 已改行 | **+39 / −24** | 上述 diffstat |
| 未跟踪新增 | **2**（`tools/pucfg_state_check.py` **487 行**、`test/ast/p209_pucfg_state.sh` **316 行**） | `wc -l` 实测 |
| `g_pucfg` 访问点 | **16 处代码**（9 写 / 7 读），其中 **10 处不在 `impl PuCfg` 内** | E2-3(ii) |
| 新增文件作用域定义 | **1**（`static struct PuCfg g_pucfg;`，L88） | E1-2 `--class b` +1 |
| 新类型 | **0** | 无新 `struct` 定义（`struct PuCfg;` 是前向声明，D-117 口径不计） |
| 新 `get()` 访问器 | **0** | 探针 docstring 亦如此声明 |
| 新 `char *` 声明 | **0** | `cname_src` 是 `PuCfg` 字段，非文件作用域 |
| 跨单元改动 | **0** | E2-1 `grep` 无外部引用 |
| ABI / `--emit-c` 产物集 / `.abi.h` | **未动** | 未改任何 `.abi` 台账 |

### E4-2 收尾代价（必须完成，否则 D-117 E4 红）

| 项 | 现状 | 修法 | 代价 |
| --- | --- | --- | --- |
| `--register` diff=4 | `g_pucfg` 登记行 95→**88**；`g_ct_cnames` 登记行 105→**98** | 改 `tools/gates/dg09-b-register.tsv` 2 行 | **2 行**，数字不变（b 仍 131） |
| `--class b` VIOLATION | `131 > baseline 130` | **A**：改 `dg09-scope-baseline.tsv` 的 `b_mutable_defs` 130→131 | **1 行**，但**触 D-117「不得上调基线」**→ 须新 D 或按 A 的口径修法 |
| seed 自举 | 未重签 | 两段重签 | 同前五片量级（`check-seed` 两轮字节一致） |
| 探针接入 | 未接 `check-ast` | 加 1 条 gate 行 | 1 行 |
| 注释纠错 | L216–217 类比 `g_pe_sym` 错误（E2-3(iii)） | 改写 3 行注释 | **3 行** |

### E4-3 影响门禁清单（按 D-117 §授权与 E5 判据）

| 门禁 | 影响 | 判定 |
| --- | --- | --- |
| `check-dg09-scope --class a` | 11→7，ratchet 就绪（≤13） | **绿** |
| `check-dg09-scope --class b` | 130→131 **红（VIOLATION）** | **红**——A 的核心代价 |
| `check-dg09-scope --class ns-stateful` | 26→26 | **绿** |
| `check-dg09-scope --register` | diff=4 | **红**（可 2 行修好） |
| `check-dg09-scope --selftest` | 13 组 | 预计**绿**（新形态 `struct PuCfg;` 前向声明已在 selftest 第 9 组钉住） |
| `check-ast` / `check-seed`（两轮）| 需重签 seed | 预计可绿（同前五片） |
| `p88_metrics` | 定义数变、行数变 | 预计持平或微动（删 4 行、加 5 行字段+1 行定义） |
| `oo-gates` type-cap | `PuCfg` 无 pin（E2-1 实测 grep 无行） | **绿**（加 4 字段不撞 pin） |
| `source_audit_gate` | H3 计数 | `g_pe_inited` 一类 (a) 消失，H3 可 only-down |
| `check-global-owners.sh` | 基线即 rc=1（历史 drift） | 不影响本片 |

### E4-4 回退步骤（逐字可执行）

```console
$ cd /Users/samxx/dsh-ws/ct-lang/.temp/wt-sh209-dg09g
$ git checkout -- selfhost/ct-ast/grammar/ParseUnit.h.ct tools/gates/dg09-b-register.tsv
$ rm -f tools/pucfg_state_check.py test/ast/p209_pucfg_state.sh
$ git status --short          # 预期：无输出（回到 a7de49842 干净树）
$ python3 tools/check-dg09-scope.py --class a   # 预期 a_mutable_defs=11
$ python3 tools/check-dg09-scope.py --class b   # 预期 b_mutable_defs=130，rc=0
```

**回退代价：4 条命令、0 处手工编辑、0 次 seed 重签**（因未提交、未接 gate）。这是 A 相对 B/C 的最大工程优势。

### E4-5 三方案代价对比（量化）

| 维度 | **A（本席）** | B（新增承载 record） | C（暂缓） |
| --- | --- | --- | --- |
| 本片 (a) 清零 | **是**（11→7，减 4） | 是（同减 4） | **否**（11 不变） |
| 本片 (b) 变化 | **+1**（130→131） | **+1**（同 A，question.md 已自认"同 A 的 +1"） | **0** |
| 新类型 | **0** | **≥1**（`struct CtCNameScan`） | 0 |
| type-cap 新 pin | **0** | **≥1 行**（新类型未 pin 会红） | 0 |
| 新文件数 | **0** | ≥1（若独立文件） | 0 |
| 需要新 D | **是**（改口径） | **是**（允许新类型，撞片内硬约束"禁止新增类型"） | 是（补重开条件） |
| seed 重签 | 是（同前五片） | 是 + 新单元 | **否** |
| 遗留债务 | `g_pucfg` 成为新的"换皮全局"（E2-3(ii)） | 多一个类型 + 一条 type-cap pin，**且 (a) 仍可能被新类型自身携带** | **4 条 (a) 原地不动**，(b) 不 +1 但 (a) 不降 |
| 门禁红项 | `--class b`、`--register` | 同 A **+ type-cap** | 无（但 DG-09 停滞） |

**关键量化**：B 与 A 的 (b) 代价**完全相同（+1）**，B 额外付出 **1 个新类型 + 1 条 type-cap pin + 违背片内硬约束**。
**故在"代价"维度 B 严格劣于 A**，B 的唯一优势是"不新增文件作用域值定义"——但 (b) 的计数单位是定义，B 的 record 若仍以文件作用域值定义存在，**B 的 (b) 一样 +1**，
question.md 自己已写明「(a) 清零且 (b) 仅 +1（同 A 的 +1）」。**这是本席对 B 最强的量化反驳。**

---

## E5 对 B/C 最强论点的 steelman 回应（§7.7：引用对方原文，回应非空）

> **说明**：本席未见 REV 在 `sh209-dg09-ab` 的 `opposition.md`（T1 隔离，该文件不在本席可见范围或尚为空）。
> 下面的"最强论点"按 **question.md 对 B/C 的表述** + **battle `sh209-dg09-scope` verdict §5 对 REV 的采纳项**重建，并**逐字引用**其原文。
> 若 REV 提出更强论点，本席接受 T3 轮次追加回应（§7.11）。

### E5-1 对 B 的最强论点：「(a) 清零不应以承认 (b) 上涨为代价；上涨即重开」

**对方原文（question.md L26）**：
> 方案 B：放行新增承载 record 类型（`struct CtCNameScan` 等），(a) 清零且 (b) 仅 +1（同 A 的 +1），代价是新类型 + type-cap 新增 pin。

**对方原文（D-117 §重开条件，L76）**：
> `b_mutable_defs` 或 `ns_stateful_types` 上涨；(a) 收口片需要触碰 `--emit-c` 契约/`.abi.h`/runtime 才能清零；...

**对方原文（verdict §5 对本席的采纳/不采）**：
> DEV（A）｜…不采…「(b) 不计入」的整体豁免（改为「不清零但冻结 + 登记」）…

**steelman**：B 的立场是"**ratchet 是唯一有效的问责机制**；任何以'口径内的定向 +1'名义打开上涨口子的做法，
在实践中都会变成'每片 +1，八片 +8'的滑坡，而 ratchet 一旦被 D 豁免过，就不再是硬门禁"。这个论点**很强**，且**本席部分接受**。

**回应（非空，且让出半步）**：

1. **B 与 A 的 (b) 代价相同（+1），B 不提供任何 (b) 上的优势。** 按 E4-5，B 的 record 若为文件作用域值定义，`b` 同样 +1；
   若 B 的 record 改为 `get()` 内 static（`+0`），则 **A 也能这么改**——A 与 B 的分歧不在 (b)，**在"要不要新类型"**。B 用"新类型"换取 (a) 清零，A 用"新值定义"换取同一结果；两者在 (b) 上等价，B 多付 type-cap。
2. **滑坡被 A 的 A2 规则切断**：本席提出的不是"豁免 ratchet"，而是 **`Δb ≤ 1 且 Δa ≤ −1` 的配对约束**，即 **(b) 每 +1 必须有 (a) 减 ≥1 作担保，且 (b) 单次 +1 上限为 1**。
   在此规则下，"八片 +8"**不可能发生**（因为只剩 2 片可做，且每片 (a) 必须真减）；且 **ratchet 仍是硬的**——baseline 由人工 +1 改写时必须附 `--class a` 的下降证据。
   → **B 的滑轮论在本规则下失效**，因为约束从"禁止上涨"变成"上涨必须被 (a) 下降买单"。
3. **本席主动让出**：**若 EDITOR 认为"改 baseline 即破坏 ratchet 的刚性"，本席接受 B 的形式**——但要求 **B 的 record 用 `get()` 内 function-local static（`StrPool` 先例）**，
   于是 **(a) 减 4、(b) +0**，连 +1 都不需要。**这是本席承认 B 有一个严格优于 A 的变体。**
   若该变体可行，**A1 的"必然 +1"被证伪，本席的 A 应退为 B′**（不改口径、只改形态）。
   **本席的诚实结论：A 只在"必须新增文件作用域值定义"时成立；一旦允许 `get()` 形态，A 的必然性消失。**

### E5-2 对 C 的最强论点：「(a)↔seed 自举是硬阻塞，写进卡面比冒险改口径更稳」

**对方原文（question.md L27）**：
> 方案 C：本片暂缓，(a)↔seed 自举写成卡面阻塞项并补进 D-117 重开条件，先做别的片。

**对方原文（verdict §3.6 重开条件 #3，L?）**：
> (a) 收口过程中有片**需要触碰** `--emit-c` 产物契约、`.abi.h`、`oo-cname-abi-baseline` 或 runtime 才可清零 → 停片，另开 D（D-112 先例）；

**steelman**：C 的立场是"**顺序错误的代价由后续片承担**；既然 `PuCfg` 定义必须后置（否则旧 seed `incomplete definition`），
本片就是一个**依赖尚未成立的片**，先挂起、先做 Mem2Writes（无墙，E3 预测），等 seed 侧修好再回来，风险最小"。这个论点**在工程上正确**。

**回应（非空）**：

1. **本片实测不触碰 C 的任何禁线**：E2-1 `grep` 证明 4 条 (a) **无跨单元读者**；E4-1 证明 **未动 ABI / `.abi.h` / `--emit-c` 产物集 / runtime**。
   故 C 的"停片"（重开条件 #3）**触发条件不成立**。C 若仍要停片，必须给**新的**阻塞理由，而 question.md 给的"旧 seed `incomplete definition`（15 errors）"已被半成品绕过：
   **前向声明 `struct PuCfg;` + 后置 body（worktree L87-88、L224）**在旧 seed 下**成立与否**是 C 的唯一事实支点，**本席未实测该支点**（见下方缺口声明）。
2. **C 是"零交付"**：D-117 §重开条件 #5/#6 与 §3.2 的退出判据要求 DG-09 有**可机检的下降**；C 让 `a` 停在 11 且 `(b)` 不动，
   等于**本月 D-64 窗口内 DG-09 的 (a) 收口停在 11/13（84.6%）**，而剩余 3 文件 11 条中，本片是**唯一"无外部依赖"**的一片（E2-1）。
   先做其它片（Mem2Writes 无墙，但 Intern 有语义墙，E3 表）**并不比本片容易**。
3. **本席让出半步**：**C 作为"顺序调整"是对的，作为"放弃"是错的。** 本席接受把本片排到 Mem2Writes 之后若 REV 能证明旧 seed 对 `struct PuCfg;` 前向声明确实报错（本席预测**不报错**，见 E3/P1 的技术前提）。

### E5-3 本席知晓的证据缺口（诚实声明，§7.7/E2 精神）

本席**未实测**以下两项，且它们对 A 成立与否是**必要前提**：

- **G1**：旧 seed 编译器对 `struct PuCfg;`（前向声明）+ 后置 `pub struct PuCfg { int a; ... }` 的接受度。question.md L21 称"旧 seed 报 `incomplete definition`（15 errors）"是指**普通形式**（无前向声明）还是**本形态**，本席**无法从现有材料区分**。
  → **可证伪预测 P7**：在本片形态下跑旧 seed 自举（`check-seed` 两轮），预期**通过**（因 `g_diag`（`diag/Diag.h.ct:1004` 类形态）已有前向声明先例，见 question.md L22 自信断言「前向声明 + 后置 body 的 `g_diag` 形态在新编译器成立、在旧 seed 不成立」——**这句话自相矛盾：说 `g_diag` 在旧 seed 不成立，却又说本片可绕过**）。
- **G2**：`check-dg09-scope.py` 对 `struct PuCfg;`（纯前向声明）**是否计为 (b)**。D-117 §扫描口径 L65 明确「前向声明 `struct X;` 与 `typedef` 不计」，故**不计**——这使 worktree 的 `struct PuCfg;`（L87）**不贡献 (b)**，`b` 的 +1 **完全来自 L88 的值定义**。**这是 A 的成立基础，已由 D-117 文本支持，但未由 selftest 第 9 组外的用例直接验证**（建议 REV 在 T3 复跑 `--selftest`）。

---

## A 的最终形态（供 EDITOR 判 J-2/J-4 采用）

本席**修订 A 的表述**（原 A"接受 +1 并写进口径"过于粗糙，经 E1-3/E3 自证后收窄为 **A′**）：

> **A′**：(a) 清零**默认**以 (b) 不变为前提（前五片形态：`get()` 内 function-local static，或计入已有真实字段记录）；
> **当且仅当**文件内不存在可承载该状态的**已有真实字段记录**、且**改用 `get()` 形态会改变语义**（如 `ParseUnit` 的 4 条被 3 个裸文件函数共用，`get()` 会引入新的跨函数依赖）时，
> 允许以**文件作用域值定义（+1 (b)）**承载，且必须满足 **`Δa ≤ −1` 且 `Δb ≤ +1`** 的配对约束，并在 D-117 片记录表中以「定向 +1」单列。
> ratchet **不上调为常态**：`b_mutable_defs` 基线只在**配对证据齐全**时由 D-117 片记录表逐片追加，**不重写 baseline 文件**（改由 gate 读片记录表累计允许的 +N）。

**对 J-4 的具体建议（EDITOR 采不采均可，按优先级）**：

1. **（首选，+0 路线）** 在 D-117 §重开条件中新增一条**形态优先规则**：凡 `get()` 内 function-local static 可达者，**必须**用该形态；
   `b_mutable_defs` 因此**不应**因 (a) 收口而上涨，本片应改判为 **+0**（P7 实测路径）。**本席认为这是最优解，并建议 EDITOR 直接采纳。**
2. **（次选，+1 路线）** 若首选在某片不可达（如 F6 被证伪且 `get()` 引入跨函数语义变化），则：
   - §裁定新增**上界规则**「一个文件的 (a) 收敛至多使 `b_mutable_defs` +1」；
   - §重开条件 #1 措辞由「`b_mutable_defs` 上涨」改为「**`b_mutable_defs` 在无配对 (a) 下降时上涨**」；
   - 片记录表新增列「`Δa` / `Δb` / 配对依据 / 为何不用 `get()` 形态」。

**本席对 J-2 的直接回答**：D-117 **并不禁止**该收敛——其 §裁定只规定 (b)「只降不增 + 逐条登记」，未规定 (a) 收口与 (b) 的联合边界；
故"同片内 (a) 减 4、(b) +1"落在 D-117 现有文本的**空白处**，而非其禁区内。`--class b` 报 VIOLATION 是**基线文件的算术结果**，不是 D-117 的规范判断。
这正是本争点需要 D-117 补一条规则（而非"违反 D-117"）的原因。

---

## 附录 A：可复制的复算脚本（本席实际运行的原始脚本，仅用于定位宿主块）

```python
# A-1 host-block locator（E2-3(ii) 输出即由此脚本产生）
# 用法：在 wt 根目录 `python3 - <<'PY'` 粘贴
import re
lines=open('.temp/wt-sh209-dg09g/selfhost/ct-ast/grammar/ParseUnit.h.ct').read().split('\n')
def enclosing(i):
    d=0; j=i-1
    while j>0:
        l=lines[j-1]; d+= l.count('}')-l.count('{')
        if d<0:
            k=j-1
            while k>0 and (lines[k-1].strip()=='' or lines[k-1][:1].isspace() or lines[k-1].strip().startswith('}')):
                k-=1
            return k, lines[k-1].strip()[:50]
        j-=1
    return 0,'<file scope>'
for i,l in enumerate(lines,1):
    if 'g_pucfg' in l and i<300:
        k,h=enclosing(i)
        kind='impl' if h.startswith('impl') else ('bare' if h.startswith(('static','pub void','pub int','void','int')) else h)
        print(f"{i:4d} encl@{k:3d} {kind:5s} {h:50s} | {l.strip()[:52]}")
```

---

## 附录 B：本主张的自证伪清单（§7.9 T2 要求「反证清单逐条列出失效条件」）

| # | 使本主张**不成立**的最小事实 | 验证方式 | 本席当前判定 |
| --- | --- | --- | --- |
| F1 | 存在 (a)=7 且 (b)=130 的可行解（如 `PuCfg` 用 `get()` 内 static） | 按 `StrPool.type.ct:42` 形态改造后跑 `--class a/--class b`（= P7） | **本席已实测该形态确实不计入 (b)**（E1-3 之二：`StrPool` 在 (b) 行表 0 条）→ **F1 成立 → A（无条件）失效**，本席已主动降为 A′ |
| F2 | 前五片并非 +0（若某片曾 +1 后被抹平） | 逐片 `git worktree add --detach` 后跑 `--class b` | 已核（E1-3 原始输出）：**四/五/六片均 130**，"前五片 +0"成立，不失效 |
| F3 | `struct PuCfg;` 前向声明被 gate 计为 (b) | `--selftest` 第 9 组 | 按 D-117 L65 **不计**（worktree `--class b` 只 +1，恰好等于 `g_pucfg` 值定义 1 条），不失效 |
| F4 | `PuCfg` 已有 type-cap pin | `grep PuCfg tools/gates/type-cap-baseline.tsv`（实测无行） | 实测**无行**，不失效 |
| F5 | Mem2Writes 片实测 (b)=130 且 (a)=0 | E3/P4 | 预测 **+0**（8/8 访问在单一 `impl` 内）→ 若成立，**进一步支持 F1**，并证实 +1 非必然 |
| F6 | ParseUnit 的 4 条 (a) 其实可在 `ct_cname_*` 裸函数内改用**函数内 static**（不经记录、不经 `get()`） | 把 4 条改写成 `ct_cname_scan`/`ct_cname_reset` 内的 function-local static | 若成立则 (a)=7、`b`=130 且**连 `PuCfg` 都不必加字段** → **A 彻底失效**。**本席未能排除此解**（两个裸函数需共享 `cname_rows`，函数内 static 不跨函数，故**大概率不成立**，但需实做验证） |

**本席的最终自我判定**：
- **A（"必然 +1"，无条件）应判 `rejected`** —— 本席自己给出的实测反例（`StrPool` `get()` 形态不计入 (b)，E1-3 之二）已经证伪它。
- **A′（上界 +1 + 配对约束 + 优先 `get()` 形态）应判 `upheld`** —— 它的可测内容是"4 条 (a) 收敛为 1 条 (b) 而非 4 条"，该上界在 wt-g 实测成立（`a` 减 4、`b` 只 +1）。
- 若 REV 证明 F6 或 P7 可行且不改变语义，**本席请求把本片改判为 `get()` 形态（+0）**，并撤回 A′ 中一切"允许 +1"的措辞。

- 提交：DEV 2026-12-28（battle `sh209-dg09-ab` 主张席）
- 本席写入：仅 `battle/sh209-dg09-ab/claim.md`；未改源码 / 卡 / 主规范 / 其它文件
