# battle/sh209-dg09-ab 判决（EDITOR）

| 项 | 值 |
| --- | --- |
| 日期 | 2026-12-28 |
| 基线 HEAD | `a7de49842`（`git rev-parse --short HEAD`；工作树只有未跟踪的 `battle/sh209-dg09-ab/`） |
| 触发 | B-5 |
| 席位 | proposer=DEV（A，自行收窄为 A′）｜opposition=REV（否 A，主张 B 收窄形态，退守 C）｜evidence=VERIFY｜judge=EDITOR |
| 裁决 | **B（收窄形态）**：**(a) 清零 + `(b)` 不变（+0）**，用**既有** `PuCfg` 加字段、由 **`get()` 内 function-local static** 持有，**不新增文件作用域值定义、不新增类型、基线不动**。`A`（接受 +1）**rejected**；`C`（暂缓）**不采**（其唯一事实支点被本席实测推翻） |
| 第七片形态 | **改半成品，取「前向声明 `struct PuCfg;` + `impl PuCfg { get() }` 前置 + 记录体仍在 L214」**（本席实测旧 seed exit 0、`cc -pedantic-errors` 净、`a=7 / b=130`）。**不采**「文件作用域 `static struct PuCfg g_pucfg;`」 |
| D-117 修订 | **需要**，但**不改 ratchet 数值面、不上调基线**：只在 §扫描口径/§裁定补一条**形态优先 + per-record 上界**条款，并改写重开条件 #1 的读法。逐字方向见 §4 |
| `b_mutable_defs` 基线 | **不变（130）**。本片按 +0 交付，无任何豁免、无"定向 +1" |
| `test/**` 边界 | 半成品把探针写到 `test/ast/` **不越界**——`forbidden` 是**战斗期三席的写入禁区**，不是交付物禁令；但该探针须**改版**（现状断言 `(b)` 不涨，与本片 +0 形态相符，**可保留**；见 §6） |
| 本席写入 | 仅本文件 `battle/sh209-dg09-ab/verdict.md`；未改源码 / 卡 / 主规范 / 其它任何文件 |

> 本文件是 battle 裁判结论，**不是**新的 accepted 决策本身。按 §7.8 T5/T6，判决须落为 D-117 的**修订**（不是新 D：见 §4.4 的判据）；
> 在 D-117 修订落盘前，**不得**据本判决合并第七片、重签 seed、或宣布 DG-09 该片清零。
> 三席 E1–E5 齐备；本席对全部关键事实**独立复跑了扫描器与旧 seed 编译器**，未采信任何一方的转述（§1.4 逐条给出命令与原始输出）。

---

## 0 一句话结论

**question.md 的问题前提整体不成立，A 与 C 都建立在已被证伪的事实上；本片的正确解不是"接受 +1"，也不是"暂缓"，而是 +0。**

三条被三席共同呈交、并被本席独立复验推翻的前提：

1. **「(a) 清零必然使 (b) +1」是假的。** `(a)` 四条收进 `get()` 内 function-local static 持有的 `PuCfg`，本席实测 **`a=11→7`、`b=130→130`（ratchet ok、rc=0）**。DEV 的 A′ 与 REV 的 B 在自己的文本里都承认了这一点，但**两席都没把它做实**——DEV 把 +0 降成"优先项"，REV 把它挂在"待验的 P1"上。本席把它做成**判决**。
2. **「旧 seed 报 `incomplete definition`（15 errors）」未复现，且归因错误。** 该错误实由 **`cc`** 报（缺前向声明时的 `tentative definition … incomplete non-array type`，C6.9.2），**seed 自身 exit 0**。而"前向声明 + 前置 `impl get()` + 记录体在后"在旧 seed 上**完全成立**（本席实测 exit 0、128 个 C 文件、`cc` 链接成功）。
3. **「(a) 清零与 (b) ratchet 互斥」是形态选择的结果，不是语言事实。** +1 是 **per-record**（4 条 (a) 合进 1 个新记录 = +1，非 +4）；前五片 `(b)` 恒 130，因为它们全部收进**既有**记录。**"是否 +1"完全由"是否新增一个文件作用域持有槽"决定，而这一点在本片可以被选择。**

因此：**`A` 成立的唯一前提"没有 +0 的可行解"被反例直接击穿**——而 A 的代价（改基线 / 豁免重开条件 #1 / 把 ratchet 从"硬门禁"降为"记账"）**全部不必支付**。
`C` 的唯一事实支点（旧 seed 不可移植）同样被击穿。**只剩 B。**

**但本席的 B 比 REV 的 B 更窄**：REV 的 B 允许"承载 record = 新类型 + `get()`"（`struct CtCNameScan`），本席**否**这一支——**不新增类型**，用**既有** `PuCfg` 加字段即可（与第四/五/六片"收进既有记录"同形），避免 type-cap 新 pin 与三处类型台账。

---

## 1 判据 × 证据（J-1…J-4 二元判定）

| 判据 | DEV（A′） | REV（否 A；B 收窄／退守 C） | 本席判定 |
| --- | --- | --- | --- |
| **J-1** 「(a) 清零必然使 (b) +1」是否可复现、是否普遍规律 | **不成立**（DEV 自己按 E1-3/P7 撤回"必然"；但把 +0 写成"优先项"而非"判决"） | **不成立**（REV 的 F-1/F-8 成立；但把 +0 挂在"待验 P1"，未做实） | **`false`（作为普遍规律与作为本片事实都不成立）**。两席结论方向对，**证明强度不足**：本席独立做出 +0 解并编译通过（§1.4-E3/E4）。+1 为 **per-record**，非 per-slice、非 per-definition |
| **J-2** D-117 是否本就允许该收敛；"只降不增"的立法目的与重开条件 #1 的正确读法 | **成立**：D-117 §裁定只规定 (b) 只降不增 + 登记，**未规定 (a) 收口与 (b) 的联合边界**；文字空白在"收敛形态"，不在"是否允许上涨" | **部分成立**：REV 指"按字面读 131 即命中重开条件 #1"**正确**；其推论"因此必须在 B 与 C 之间选"**错误**——正因字面命中，才**不能走 +1**，而 +0 不命中 | **成立（以本席读法为准）**：**D-117 不存在"定向 +1"的授权，也不存在它需要的空白**。"(a)→(b) 合法收敛"在 D-117 里**没有被写成"允许上涨"**；§48「`get()` 内的 `static` … 不计入 (a)/(b)」**已经是**本片 +0 的成文依据。**故本片不需要 D 授权，只需要 D-117 把"形态优先"沉淀为机检条款**（§4） |
| **J-3** A/B/C 的可行性与代价；Intern/Mem2Writes 是否同阻 | **部分成立**：Intern/Mem2Writes 不同构**正确**（本席复核访问点分布）；但"Intern 需 +2"、"Mem2Writes 需 +1"**与本片无关且尚未定形**，不应写进本片判决的代价栏 | **成立**：type-cap 新增 pin 的代价判断正确（`--type Mem2Writes` → `delta=new`）；"B 与 A 的 (b) 代价相同（+1）"**错误**——那是 REV 假设 B 的 record 落在文件作用域时的算法；B 的正确形态 +0 | **B 可行且代价最低（本席实测）**：不改基线、不改 ratchet、不新增类型、1 文件 + 登记表 2 行。A/C 均**不必要**。Intern/Mem2Writes **不在本片裁定范围内**，本席**不预判**其后各片的 `Δb`（§7 明确列为 open-question 而非判决） |
| **J-4** 选哪条、如何修订 D-117、owner/窗口、重开条件 | DEV 的 A′ 规则（上界 +1 / 配对 / 优先 `get()`）**方向对、阈值错**：无需"上界 +1"，因为 +0 可得 | REV 的 C 退回"放宽形态不放宽数值"**方向对**；但其"B 允许新类型"**过宽** | **B（收窄）**。D-117 修订 = **形态优先为强制** + **per-record 上界** + **不加任何数值豁免**（§4）。owner/窗口见 §5 |

### 1.1 J-1：本席独立复跑（`a7de49842`，扫描器与基线均为 HEAD 原样）

**(1) 干净树**

```console
$ cd /Users/samxx/dsh-ws/ct-lang && git rev-parse --short HEAD && git status --short
a7de49842
?? battle/sh209-dg09-ab/
$ python3 tools/check-dg09-scope.py --class a        # rc=1（a=11>0，报告模式）
dg09(a): a_mutable_defs=11  (target 0)  files=3 [info]
$ python3 tools/check-dg09-scope.py --class b        # rc=0
dg09(b): b_mutable_defs=130  baseline=130  ns_stateful_types=26  baseline=26  files=55 [info]
dg09(b): ratchet ok
$ python3 tools/check-dg09-scope.py --register       # rc=0
dg09(b-register): rows=130  scan=130  diff=0
```

**(2) 半成品 `.temp/wt-sh209-dg09g`（A 的形态）——两席一致，本席复现**

```console
$ cd .temp/wt-sh209-dg09g && git status --short
 M selfhost/ct-ast/grammar/ParseUnit.h.ct
 M tools/gates/dg09-b-register.tsv
?? test/ast/p209_pucfg_state.sh
?? tools/pucfg_state_check.py
$ python3 tools/check-dg09-scope.py --class a        # a 11→7
dg09(a): a_mutable_defs=7  (target 0)  files=2 [info]
$ python3 tools/check-dg09-scope.py --class b        # rc=1，VIOLATION
dg09(b): b_mutable_defs=131  baseline=130  ns_stateful_types=26  baseline=26  files=55 [info]
dg09(b): VIOLATION b_mutable_defs=131 rose above baseline 130
```

**(3) 前段片次轨迹（本席 `git archive` + `--root` 复算，未建 worktree、未留痕）**

```console
$ for c in 3e6d11b8b 7d9f3a911 a7de49842; do ... python3 tools/check-dg09-scope.py --root /tmp/h-$c --report; done
3e6d11b8b   (a) 13 in 5 file(s)   (b) 130 in 55 file(s)
7d9f3a911   (a) 12 in 4 file(s)   (b) 130 in 55 file(s)
a7de49842   (a) 11 in 3 file(s)   (b) 130 in 55 file(s)
```

→ **每片 (a) −1，(b) 恒 130**，与 D-117 §片记录回填逐格一致。**「必然 +1」在经验上不成立。**

**(4) 隔离实验：+1 是 per-record（本席自建夹具，`/tmp`，已删）**

```console
$ # t1：4 条 (a) 折进 1 个新记录
$ cat t1/selfhost/ct-ast/grammar/R.ct
struct Rec { int a; int b; char *c; int d; };
static struct Rec g_r;
$ python3 tools/check-dg09-scope.py --root /tmp/abj2/t1 --class a
dg09(a): a_mutable_defs=0  (target 0)  files=0 [info]
$ python3 tools/check-dg09-scope.py --root /tmp/abj2/t1 --class b
dg09(b): b_mutable_defs=1  ...            ← 4 条 (a) → (b) 只 +1
$ # t2：同 4 条裸标量（对照）
$ python3 tools/check-dg09-scope.py --root /tmp/abj2/t2 --class a
dg09(a): a_mutable_defs=4  (target 0)  files=1 [info]
$ python3 tools/check-dg09-scope.py --root /tmp/abj2/t2 --class b
dg09(b): b_mutable_defs=0  ...            ← 裸标量不计 (b)
```

→ **(a)→(b) 的 +1 按「新增一个文件作用域持有槽」计，与 (a) 的条数无关。** 此为"per-record"的机检定义，也是 §4 上界规则的依据。

### 1.2 J-2：D-117 原文与"立法目的"

对三处原文逐字核对（`docs/decisions/D-117.md`）：

- **L17**「**(b) 单例存储**（`struct X y` 值定义 ∪ `struct X *y` 句柄）：**只降不增（ratchet）**+ 逐条登记」——**（b）只有"不涨"一条判据，无第二维度。**
- **L19-20**「此后任何片**不得上调基线**，上调即口径变更，须新 D」——**上调基线 = 需要新 D，片内无权限。**
- **L48**「前五片已交付形态一律合规：**`get()` 内的 `static` 属函数作用域，不计入 (a)/(b)**」——**这一条不是"豁免"，是分类口径**：函数作用域 `static` 既不是 (a) 也不是 (b)。
- **L76（重开条件 #1）**「`b_mutable_defs` 或 `ns_stateful_types` 上涨」——**逐字无例外。**

**本席的读法（J-2 结论）**：
D-117 **没有**为"(a) 收口导致的上涨"留下空白。DEV 称"落在 D-117 的空白处"，**该说法不成立**——D-117 的唯一相关文本（L17/L19-20/L76）三处**同时**指向"不许涨"。
**但 D-117 也确实不需要为"不许涨"发明例外**：因为 L48 已把 `get()` 内的 `static` 移出两个箱，**(a) 收口走该形态根本不会产生 (b)**。
所以 J-2 的正确结论不是"A 落在空白"，而是：**A 没有必要；D-117 需要补的只是"必须优先选用该形态"这一条形态规则（原文确为空白），以及把 L48 从"前五片已交付形态一律合规"这条历史性表述，升级为面向后续所有片的强制性口径。**

> **REV §3 的"若且唯若"论证**（A 成立 ⇔ ratchet 形同虚设）**在方向上正确**，本席部分采纳：接受 A 就是把 (b) 的唯一判据换成可申请的口子。
> **但其第四步（"前六片每片少记一个 +1，应为 136"）推理有误**：前六片没有 +1 是因为它们**没有新增持有槽**，不是因为"少记"。这一点本席在 §3 一并纠正。

### 1.3 J-3：Intern / Mem2Writes 与 ParseUnit 的结构差异（复核，仅作背景）

| 文件 | 现成记录 | (a) 条数 | 读者相对 record 体 | 本片结论 |
| --- | --- | --- | --- | --- |
| `grammar/ParseUnit.h.ct` | **有** `PuCfg`（零字段，L214） | 4 | **跨两侧**：`g_pe_inited` 3 读者全在 L214 **之后**、0 在之前；`g_ct_cname_len` 2 读者全在**之前**；`g_ct_ncname` 6 前 / 2 后；`g_ct_cname_buf` 4 前 / 1 后 | 需前向声明或前置 impl（本席已实测可行） |
| `grammar/Mem2Writes.type.ct` | **有** `Mem2Writes`（L74） | 2 | 8 处访问**全在** `impl Mem2WritesNs`(L85) 内，**无裸函数** | 不同构 |
| `source/Intern.h.ct` | **有** `Intern`（L39） | 5 | 读者为文件级 free 函数，位于所有 record **之后** | 不同构 |

> **对 VERIFY 更正项（"`g_pe_inited` 3 处读者全在 body 之后"）的采信**：本席独立复算**成立**（L233/240/246 均 >214），且 `g_ct_cname_len` 亦全在 body 之前。
> 故 question.md L18「4 个 (a) 的读者/写者**全部**位于 `pub struct PuCfg` 定义之前」**过度概括**——只有 2 条真正跨两侧。
> **这一更正不改变判决，但它改变了实现路径的代价**：跨两侧的那 2 条迫使 `get()` 的 impl 出现在记录体之前，而**旧 seed 允许 `impl X {…}` 先于 `struct X {…}` 体**（本席实测，§1.4-E4）。

### 1.4 决定性实测：B（+0）可行且可编译（本席亲自跑，全部原始输出）

**(E1) 构造 `get()` 形态的 ParseUnit（`/tmp/abj`，HEAD 全树 `git archive`）**：删 4 条 (a)、给 `PuCfg` 加 4 字段、加 `struct PuCfg;` 前向声明 + 前置 `impl PuCfg { pub static struct PuCfg *get(void) { static struct PuCfg c; return &c; } }`、16 处访问改 `PuCfg::get()->f`。

```console
$ python3 tools/check-dg09-scope.py --root /tmp/abj --class a     # rc=1（仅剩 7 条他文件）
dg09(a): a_mutable_defs=7  (target 0)  files=2 [info]
  ... Mem2Writes ×2, Intern ×5
$ python3 tools/check-dg09-scope.py --root /tmp/abj --class b     # ★ rc=0，ratchet ok
dg09(b): b_mutable_defs=130  baseline=130  ns_stateful_types=26  baseline=26  files=55 [info]
dg09(b): ratchet ok
```

**(E2) 同一树，旧 seed 编译（`/tmp/ab-seed-ct` = `seed-ct.sh build` 产出，`ct-ast v1.9.0`）**

```console
$ CT_CORE_DIR=$PWD/lib/core /tmp/ab-seed-ct build /tmp/abj/selfhost/ct-ast/main.ct \
    --emit-c -I /tmp/abj/selfhost/ct-ast --outdir /tmp/abj-out2
'cc' -std=c99 -I '/tmp/abj-out2' '/tmp/abj-out2/main.c' ... '-o' 'a.out'
$ ls /tmp/abj-out2/*.c | wc -l
128                                                        ← ★ seed exit 0、cc 链接成功
$ grep -n "grammar_PuCfg_get\|static struct grammar_PuCfg c" /tmp/abj-out2/ParseUnit.c | head -3
72:struct grammar_PuCfg * ct_grammar_PuCfg_get(void);
125:struct grammar_PuCfg * ct_grammar_PuCfg_get(void) {
126:    static struct grammar_PuCfg c;                         ← ★ static 落在函数体内
$ cc -std=c99 -pedantic-errors -Wall -Wextra -I /tmp/abj-out2 -c /tmp/abj-out2/ParseUnit.c -o /tmp/pu.o
STRICT_EXIT=0                                              ← ★ 严格模式无警告无错误
```

**(E3) 最小夹具：`impl get()` 先于 `struct` 体，旧 seed 语义正确**

```console
$ cat /tmp/orderT/selfhost/ct-ast/x/main.h.ct
struct Rec;
impl Rec { pub static struct Rec *get(void) { static struct Rec c; return &c; } }
static int use_it(void) { return Rec::get()->f; }
pub struct Rec { int f; }
int main(void) { return use_it(); }
$ /tmp/ab-seed-ct build ... --outdir /tmp/orderT-out2     # seed exit 0
$ cc -std=c99 -pedantic-errors -Wall -Wextra -I /tmp/orderT-out2 -c main.c   # STRICT_CC_EXIT=0
$ /tmp/orderT.bin                                         # RUN_EXIT=0
```

生成的 C：`struct Rec;` 前向声明 + `static struct Rec c;` **在 `ct_Rec_get` 函数体内** + 头文件里 `struct Rec { int f; };` **完整体出现在使用之前**。
→ **旧 seed 会自动把记录体重排到头文件、把 `get()` 的 static 留在函数内**，**不存在"body 必须在 store 之前"的墙**——因为**根本不存在文件作用域 store**。

**(E4) 对照：A 的形态在严格 `cc` 下真实的坑（REV/P2 的发现，本席确认归因）**

```console
$ # 删掉前向声明、保留文件级 store + 后置 body
$ cc -std=c99 -pedantic-errors -c /tmp/ab-b5/ParseUnit.c
ParseUnit.h.ct:101:21: error: tentative definition of variable with internal linkage
    has incomplete non-array type 'struct PuCfg' [-Werror,-Wtentative-definition-incomplete-type]
```

→ **`incomplete definition` 出自 `cc`（C6.9.2），出自 A 的形态本身，不出自 seed，也不是 15 条。**
**这是 A 形态的一个真实缺陷**（只在 `-pedantic-errors`/`-Werror` 下暴露，seed 的 `-std=c99 -Wall -Wextra` 不拦），**B 形态没有这个缺陷**（E1/E2：`static` 在函数内，文件作用域无 tentative definition）。

---

## 2 对 question.md 三条前提的正面裁定（lead 点名必须正面处理）

| # | 已复现事实 | 本席裁定 |
| --- | --- | --- |
| **1** | 「(a) 清零必然使 (b) +1」被证伪；前五片每片 (a)−1、(b) 恒 130；隔离实验显示 +1 是 **per-record**（4 条合进 1 个新记录 = +1） | **采纳为事实，且据此否 A。** 本席补充一条比三席都强的版本：**本片连 +1 都不必付**（§1.4-E1/E2）。因此 A 不是"代价可接受的方案"，而是**在存在免费解时主动购买债务**。+1 的 per-record 性质写入 D-117 作为上界规则（§4.2），但**本片不触发它** |
| **2** | `get()` 内 function-local static 形态计 (b)=0（`ast/StrPool.type.ct:42` 先例已核） | **采纳，并升级为强制规则。** 本席已在**本片真实源码**上验证（不是只验夹具/先例）：`a=7 / b=130 / seed exit 0 / cc -pedantic-errors 净`。D-117 L48 已有该口径，缺的只是"**必须**选它"（§4.1） |
| **3** | 半成品问题前提不成立：`incomplete definition` 未复现（旧 seed 三种写法全 exit 0；实由 `cc` 报且只因缺前向声明）；`g_pe_inited`/`g_ct_cname_len` 读者在 `PuCfg` 之后，只有 `g_ct_ncname`/`g_ct_cname_buf` 跨两侧 | **全部采纳。** 本席独立复核：`g_pe_inited` 读者 L233/240/246 全 >214；`g_ct_cname_len` L113/209 全 <214；跨两侧的仅 `g_ct_ncname`(6前/2后)、`g_ct_cname_buf`(4前/1后)。**question.md L21-22 的阻塞叙事作废**，C 的"自举阻塞"理由随之消失 |
| **4** | Intern/Mem2Writes 不同构、不会同阻；实测 Intern 用「前向声明+EOF body」可 a 7→3、cc 通过、(b)+2 | **采纳为背景事实，但不作本片判据。** 三片结构确实不同（§1.3）。`(b)+2` 只说明**用两个文件作用域记录**的代价，**不说明 Intern 没有 +0 解**（`Intern::get()` 形态未验）。**本席拒绝把它写成"后续片必须 +N"的先例**（§7 open-question） |
| **5** | D-117 文本空白：§1.5/K5 写了「(a)→(b) 合法收敛」但未沉淀为机检条款；L17+重开条件 #1 逐字是「只降不增/上涨即重开」 | **采纳，并给出裁定的精确边界**：空白存在，但**空白的正确填充不是"允许 +1"**，而是**"必须走到 +0 形态，使 L17/重开条件 #1 无须任何例外"**。§1.5/K5 的"必然收敛为 (b) 形态"是**对第一片 `get()` 形态的误读**——那种形态计数上是 **+0**（L48），不是 (b)。**这是 scope verdict §1.5 第 1 条的措辞缺陷，本席在此更正，不追认为 (b)。** |

> **对 battle `sh209-dg09-scope` §1.5 第 1 条的更正**：其原文「**(a) 实例化之后必然收敛为"进程期唯一 + 句柄"= (b) 的形态**」把 `get()` 内 `static` 的**生命周期语义**（进程期唯一）与 **(b) 的计数身份**混为一谈。
> 按 D-117 L48 与 L17 的定义，**(b) 的判据是"文件作用域 `struct X y` 或 `struct X *y`"，`get()` 内的 `static` 两个都不是 → 计 `(b)=0`。**
> 本席裁定：**"实例 + `get()` 句柄"是 (a)→(b) 的合法终点，但它在 (b) 上计 0，不构成 (b) 条目，也不触发 ratchet。**
> 该句的"= (b) 的形态"须在 D-117 修订时改为"**实例化终点：计数上不产生 (b)**"。

---

## 3 对 A / B / C 的裁定与理由

### 3.1 A（接受 +1）：**rejected**

| 理由 | 依据 |
| --- | --- |
| **前提被击穿** | A 的全部正当性来自"没有 +0 解"（"必然 +1"或"无既有可承载记录"）。本席实测本片**有 +0 解**且**旧 seed 可编译**（§1.4-E1/E2）。**前提消失，A 无适用空间** |
| **代价不可逆** | A 要求改 `b_mutable_defs` 130→131（L19-20：须新 D）或长期红（§0-1）。两者都在片外 |
| **开先例** | 一旦"口径内定向 +1"入 D，`b_mutable_defs` 从"硬门禁"退化为"当前值抄写"（REV §3 第二/三步，本席采纳其方向）。**而本片根本不需要它，开这个口子换不来任何东西** |
| **形态自身有缺陷** | A 的文件级 `static struct PuCfg g_pucfg;` + 后置 body，在 `-pedantic-errors/-Werror` 下是 C6.9.2 违例（§1.4-E4）。B 无此缺陷 |

**DEV 的 A′ 与 A 的关系**：A′ 把 A 收窄为"仅当无既有记录且 `get()` 改动语义时允许 +1"。**本席否其第二个前提**——DEV 称 `ParseUnit` 的 4 条被 3 个裸函数共用、"`get()` 会引入新的跨函数依赖"。**该论据被本席实测反驳**：`PuCfg::get()` 是**无参静态访问器**，3 个裸函数调用它与调用文件级名字在语义、链接、生命周期上**完全等同**（都是进程期唯一、都无重入、都无所有权转移）。**"跨函数依赖"不成立**，故 A′ 的适用条件在本片**不满足**。

### 3.2 B（+0，`get()` 形态）：**upheld，且收窄为"不新增类型"**

**B 的形态（本席裁定，逐条可机检）**：

1. **承载者**：**既有** `pub struct PuCfg`（L214）加 4 字段——`pe_inited`、`cname_rows`、`cname_src`、`cname_len`。**不新增类型**（`PuCfg` 早已存在且无 type-cap pin）。
2. **持有方式**：`impl PuCfg { pub static struct PuCfg *get(void) { static struct PuCfg c; return &c; } }`，**`static` 在函数体内**（`StrPool.type.ct:42` 同形）。
3. **排序**：因 2 条 (a) 有前置读者，`get()` 的 impl 必须**先于**首个读者 → 在首个读者前放 `struct PuCfg;` 前向声明 + 该 `impl`，**记录体保留在 L214**（本席实测旧 seed exit 0、`cc -pedantic-errors` 净）。
4. **访问改写**：16 处 `g_pucfg.x`/`g_ct_*.` → `PuCfg::get()->field`。
5. **不新增任何文件作用域定义** → `b_mutable_defs` 恒 130；`--register` 行集不变（`dx`/行位移须同步，diff 必须回到 0）。

**为什么否 REV 的"新类型"支**：REV 允许 `struct CtCNameScan` 等新类型。**本席否**，理由三条：
(i) 片内**无任何既有 D 授权新增类型**（D-117 §授权 L52-56 只授权三个机检件；§不授权 L58-60 的清单不含新类型，**但也不含"允许新类型"**——VERIFY E-29/E-32 已确认全树定位不到"禁止新增类型"的出处，**故"禁止"不成立，"允许"同样不成立**）；
(ii) `PuCfg` 已存在，**用它是零成本**，新增类型要多付 type-cap pin（`tools/type_cap_report.py:23`：新 `(module,type)` 受 12 字段帽且需 baseline 行）+ `oo-type-spec.tsv`/DDR/census 三处台账（第六片 `Diag` 加字段即须改台账，新类型面更大）；
(iii) 本片不需要——**4 字段 ≪ 12**。

> **对 REV E2-d（`.h.ct` 家族不宜引入 `get()`）的回应**：本席实测该顾虑**在本片不成立**——旧 seed 对 `.h.ct` 内的 `impl X { pub static X *get(void) }` 既接受签名也正确生成（§1.4-E2/E3，`ct_grammar_PuCfg_get` 立即可用）。REV 自己也把这一点降为"待验 P1"；**本席已验完，P1 成立**，故 E2-d 不再构成对 B 的反对。

### 3.3 C（暂缓）：**不采**

C 的**唯一**事实支点是"(a)↔seed 自举是硬阻塞"。该支点已被两次独立实测击穿（§1.4-E2/E3 + 本席 §2 第 3 条）。
剩余理由"C 只是顺序调整"仍成立，但**顺序调整的对象不该存在**：本片是三个 (a) 文件中**唯一"单文件、无跨单元读者、无 type-cap pin、无 ABI 面"**的一片，**是当前最该做、也最容易做的一片**。把它挂起去做有耦合墙的 Intern（`g_ct_dir_ncname` 与 `g_ct_dir_cnames` 必须同迁），是把简单的事推后、把难的事提前。
**C 只在 B 失败时才有意义；B 已通过。**

> **对 DEV 让出半步（"接受把本片排到 Mem2Writes 之后，若 REV 能证明旧 seed 报错"）的回应**：条件未成就（旧 seed 不报错），**该让步不生效，本片按原序执行。**

---

## 4 D-117 需修订的确切条款措辞方向（原文本相空白）

> 本席**不下达可直接粘贴的最终条文**（那是 D-117 修订席的职责），但给出**逐条方向 + 可机检判据**，确保修订不产生歧义。
> **修订方式判定：改 D-117 本体（accepted，追加修正段），不新开 D。** 理由：本次修订**不改变任何 ratchet 数值、不上调基线、不授予任何上涨豁免**，只把既有分类口径（L48）从历史性表述升级为强制性规则并补上界。按 D-117 自己的判据（L20「上调即口径变更，须新 D"），**未上调 → 不是口径变更 → 无需新 D**。修订须标注"2026-12-28 battle `sh209-dg09-ab` 修正"并保留原文可追溯。

### 4.1 新增条款 A（**形态优先，强制**）——补在 §扫描口径 之后、§授权 之前

**方向**：把 L48 的"前五片已交付形态一律合规"扩为全片适用的**强制选择规则**：

> **(a) 收口的价值→记录迁移，若目标记录的持有槽可由 `X::get()` 内的 function-local `static` 提供，则必须采用该形态，不得改用文件作用域 `struct X y` 值定义或 `struct X *y` 句柄。**
> 判据：迁移完成后 `--class b` 的 (b) 行集**不新增任何条目**（`--register` 与迁移前逐条相等）。
> 只有当"`get()` 形态不可达"（给出可复现的编译/语义阻断，而非风格偏好）时，才进入 4.2 的条件分支，且须在片记录中列明阻断证据。

**机检点**：(b) 行集增量 = 0 → 合规；增量 = 1 → 走 4.2 分支；增量 > 1 → **直接违规，无分支**（per-record 上界被破坏）。

### 4.2 新增条款 B（**per-record 上界 + 配对**，仅在被证不可达时适用）

> 若 4.1 的形态经证不可达，**(a) 收敛**在**一个文件**内**至多**使 `b_mutable_defs` **+1**（禁止 +N）；且该 +1 必须由**同一片** `a_mutable_defs` 的下降**配对担保**（`Δa ≤ −1 ∧ Δb ≤ +1`），在 §片记录回填 中单列"`Δa`/`Δb`/为何不用 `get()`"三列。
> 配对成功时，baseline **不在片内上调**；+1 记入片记录表作为**唯一**合法例外，**不累加**为新的 baseline。

**关键**：本条款**本片不触发**（本片 +0）。它的存在是为了让未来某片真的撞墙时有**确定的、上界为 1 的、需证据的**通道，而不是让 ratchet 变成可申请的口子。
**且本条款明文不授权任何片"因为省事"而走此路**——4.1 的"必须"优先。

### 4.3 重开条件 #1 的改写（**只改读法，不改数值面**）

**原文（L76）**：「`b_mutable_defs` 或 `ns_stateful_types` 上涨」。

**方向**：

> #1 **`b_mutable_defs` 或 `ns_stateful_types` 上涨**，且**不满足 §4.2 的配对条件**（即无同片 `Δa ≤ −1` 担保、或涨幅 >1、或未在片记录中列明 4.1 不可达证据）→ 立即重开。
> **明确**：`get()` 内 function-local `static` **不计入 (b)**，故由 4.1 形态达成的 (a) 清零**从不**触发本条——**本条只针对"真新增文件作用域持有槽"**。

**为什么不把"上涨"整体改软**：REV §3 的担忧成立——若 #1 改写成"无配对时上涨则重开"，等于给 ratchet 开了一个"只要同片有 (a) 下降就可以涨"的口子，而本片恰证明**这个口子可以用来买一条本可免费的路**。**本席的改法**：保留"上涨即重开"的数值刚性，把**例外收窄到"经证不可达 + 上界 1 + 配对"**这一种，并要求**先证不可达**。

### 4.4 明确**不**修订的部分（防止修订跑偏）

- **`b_mutable_defs` / `ns_stateful_types` 的 baseline 数值不动**（130 / 26）。
- **不上调任何基线**（L19-20 原文保留）。
- **`ns_stateful_types` 不动**：本片 26→26。
- **`test/**` 禁写面**：D-117 §不授权 L58 原文把 `test/**` 列在"不授权"清单中——**该条指"D-117 本身不授权改 test/"，不是"任何交付物不得含测试"**（§6 详述）。**本次修订建议顺手歧义化该句**：改为"本 D 不授权**借 (a)/(b) 名义**修改既有 `test/**` 断言；新增片级探针须单独评审"。

---

## 5 第七片半成品如何处理（**裁定**）

**结论：半成品保留骨架，改持有形态；不推倒重来。**

| # | 项 | 半成品现状 | 裁定 | 依据 |
| --- | --- | --- | --- | --- |
| 1 | `PuCfg` 4 字段（`pe_inited`/`cname_rows`/`cname_src`/`cname_len`） | 已加 | **保留** | 与第四/五/六片"收进既有记录"同形；4 字段 ≪ 12 字段帽 |
| 2 | `static struct PuCfg g_pucfg;`（文件作用域值定义） | 有（L88） | **删除**，改为 `impl PuCfg { pub static struct PuCfg *get(void) { static struct PuCfg c; return &c; } }` | §3.2；本席实测 +0 |
| 3 | `struct PuCfg;` 前向声明 | 有（L87） | **保留并前置 get() 的 impl**（impl 须先于 `ct_cname_reset` L106 等前置读者） | §1.4-E2/E3：旧 seed 接受 forward decl + `impl` 先于 body |
| 4 | 16 处 `g_pucfg.x` 访问 | 全部 `g_pucfg.x` | **改为 `PuCfg::get()->x`** | §3.2 第 4 条 |
| 5 | `tools/gates/dg09-b-register.tsv` 2 行 | 记 95/105（实际 88/98），diff=4 | **必须修到 diff=0**；改形态后 `g_pucfg` 行须整体**删除**（不再是 (b) 条目），仅留行号位移 | `--register` 为硬门禁（D-117 E4） |
| 6 | 源注释 L216-217（把 `g_pucfg` 类比 `g_pe_sym`，称"状态在记录里，名字只是持有槽"） | 错误类比（值定义 ≠ 句柄） | **必须改写**：改 `get()` 形态后该类比**才**成立，但须写"实例由 `PuCfg::get()` 内的 function-local `static` 持有（函数作用域，不计入 (a)/(b)，D-117 L48）" | DEV E2-3(iii) 自认；本席采信 |
| 7 | `tools/pucfg_state_check.py`（487 行）、`test/ast/p209_pucfg_state.sh`（316 行） | 探针断言 `(b)` 不涨 | **保留，但须随形态更新**（脚本里若硬编码 `g_pucfg` 名字/`(b)` 行为 1，须改为按 `get()` 形态断言） | §6 |
| 8 | 基线 `dg09-scope-baseline.tsv` | 未动 | **不动**（130/26） | §4.4 |

**验收（本片合并前必须全部满足，本席按此判 D-117 E4/E5）**：

```console
$ python3 tools/check-dg09-scope.py --class a      # a_mutable_defs=7，本文件 0 行
$ python3 tools/check-dg09-scope.py --class b      # b_mutable_defs=130 baseline=130，ratchet ok，rc=0   ★
$ python3 tools/check-dg09-scope.py --register     # rows=130 scan=130 diff=0，rc=0                      ★
$ bash selfhost/check-seed.sh                       # 两轮字节一致（形态改了须重签）
$ bash selfhost/check-ast.sh                        # 19 门全绿
```

**注意**：`--class a` 的 rc 仍为 1（全树 a=7>0），**这是报告模式，不是本片失败**；本片的判据是"**本文件**的 (a) 行为 0"。`--class b` 与 `--register` **必须** rc=0——**这正是 A 做不到、B 做得到的分水岭**。

---

## 6 `test/ast/` 是否越界（**裁定**）

**结论：不越界。`forbidden: selfhost/**, test/**, docs/**` 是战斗期的"三席不得改"约束，不是交付物的禁写面。**

| 争点 | 裁定 | 理由 |
| --- | --- | --- |
| `forbidden` 的语义 | **约束 battle 期间三席的写入动作**，防止任何一席靠改源码"证明"自己的方案、或靠改测试"改判据"——这是 §7 的**证据隔离**机制（battle/README.md L9 明写它是 question.md 的一个字段，与"proposer/opposition/judge"并列的**席位规则**，不是产品规范） | 若把它读成交付物禁令，则**任何** (a) 片都不得自带回归探针，与"每片须可机检验收"（D-117 E4/E5）直接冲突 |
| 半成品把探针写进 `test/ast/` | **合规**。半成品是**实现席的工作树**（`.temp/wt-sh209-dg09g`），不是 battle 席的产物；"交付物含测试"是本仓库既有惯例（`test/ast/` 现有 731 项，`pNNN_*.sh` 为片级探针命名范式） | `p209_pucfg_state.sh` 命名符合既有范式 |
| **但**有一条真实风险 | **探针的断言内容不得越权成判据来源**。半成品注释把 `(b)` 不涨写进探针（`test/ast/p209_pucfg_state.sh:23`），REV 已指出其与实测 131 冲突——**在 A 形态下该断言是错的**；**在 B 形态下该断言是正确的** | 故探针**不是要删，而是必须与最终形态一致**：B 落地后 `(b)` 确实不涨，(b) 断言成立 |
| 一条硬限制 | **探针不得把 `g_pucfg` 这个名字钉死为 (b) 条目**——B 形态下它不存在。断言须改为：(a) 行 0、`(b)` 总数 = 130、`PuCfg::get()` 返回非空且 4 字段归零 | §5 第 7 项 |

> **对 D-117 L58「不授权：… `test/**` …」的澄清（建议修订时一并改）**：该条在"不授权清单"里，其本意是"**不得以 DG-09 名义改既有测试判据**"。它与"新增片级探针"是两件事。本席裁定：**新增探针另需实现席评审，不得复用旧断言、不得降低既有覆盖**。

---

## 7 owner / 窗口、重开条件修订、基线

### 7.1 owner 与窗口

| 事项 | owner | 窗口 | 退出判据 |
| --- | --- | --- | --- |
| **第七片按 B 形态重做**（§5 八项） | **DEV** | SH-209 现行 D-64 窗口内，**紧接本判决落盘后**；排在有耦合墙的 Intern 片**之前** | §5 验收四条命令全绿（`--class b` rc=0、`--register` diff=0、seed 两轮、check-ast 19 门） |
| **D-117 修订**（§4.1/4.2/4.3/4.4） | **EDITOR** | 第七片合并**之前**落盘（否则第 3 项无据可依） | 修订段可逐条回溯到本判决 §4 |
| **(b) 登记表行集校正** | DEV | 与第七片同提交 | `--register` diff=0 |
| **第七片探针改版**（§6） | DEV | 与第七片同提交 | 探针断言与 (b)=130 一致，且 `test/ast/` 既有断言零改动 |
| **后续片（Intern / Mem2Writes）的形态选择** | DEV | D-64 窗口内，第七片之后 | **本席不预判**（§7.3） |

### 7.2 重开条件修订（本 battle 对 D-117 §重开条件的贡献）

除 §4.3 对 #1 的读法修订外，**新增一条**（方向）：

> **#7（新）**：(a) 收口片**可付出 +0**（存在 4.1 形态的可行解）却选择文件作用域值定义并引用 4.2 例外 → **视为绕开形态优先规则**，直接打回，不重开 D。
> **#8（新）**：(a) 收口片以"省事/工时"为由申请 4.2 例外而无**可复现的编译或语义阻断证据** → 打回。

**不加**的条款（本席明确拒绝）：
- 不加"`Δb=+1` 一律合规"（会给 ratchet 开口子，正是 A 的病因）；
- 不加"前五片形态追溯为 (b)"（§2 第 5 条已裁定该说法误读 L48）。

### 7.3 `b_mutable_defs` 基线

| 项 | 裁定 |
| --- | --- |
| 本片 `Δb` | **0**（130 → 130） |
| `tools/gates/dg09-scope-baseline.tsv` | **不改**（`b_mutable_defs 130`、`ns_stateful_types 26` 均原样） |
| 是否需新 D 来"批准 +1" | **不需要**——本片不产生 +1 |
| 是否会因本判决产生"定向 +1"先例 | **不会**。§4.2 的上界规则是**上界**，不是**配额**；本片 0 是基线，不是例外 |

**关于本席判决与 DEV/REV 全部"基线"讨论的关系**：两席都在争"130 该不该变 131"。**本席裁定：这个争点在本片不存在**——正确的实现根本不会让它到 131。两席的争论因此**整体 moot**，其证据价值仅在于证明了"131 不可被文义接受"。

---

## 8 三方席位小结与签发

| 席 | 采纳 | 不采 | 理由锚 |
| --- | --- | --- | --- |
| **DEV（A′）** | ①"必然 +1"被自证伪并主动撤回（**本席列为本次 battle 最有价值的一次自我更正**）；②(g) 收进既有记录的 per-record 收敛（A1 上界）；③"优先选 `get()` 保持 +0"的直觉；④`--register` diff=4 是行号笔误而非形状错误的判断 | ①A′ 的适用条件（"`get()` 引入跨函数依赖"**不成立**）；②"D-117 空白处允许 +1"的读法（§1.2）；③把 +0 降格为"优先项"而非结论；④Intern/Mem2Writes 的 `Δb` 预判（+2/+1）**未成定形，不得作先例** | §1.4、§1.2、§3.1 |
| **REV（B 收窄）** | ①F-1（存在不涨 (b) 的解）→ 本席**做实并采用**；②F-4/F-6（A 的产物使硬门禁转红、需上调基线）**正确**；③B 的形态优先权；④"放宽形态不放宽数值"的原则；⑤type-cap 新增 pin 的代价判断 | ①"B 与 A 的 (b) 代价相同（+1）"**错误**——B 在 `get()` 形态下是 +0；②B 允许**新类型**（本席收窄为既有 `PuCfg`）；③§3 第四步"前六片各少记 +1、应为 136"的推理（**前六片没有新增持有槽，不是漏记**）；④C 的自举阻塞理由（**被实测推翻**） | §3.2、§1.1(3)、§3.3 |
| **VERIFY** | ①`incomplete definition` 未复现、归因于 `cc` 且因缺前向声明（**本席独立复现，采纳**）；②`g_pe_inited`/`g_ct_cname_len` 读者全在后（**采纳**）；③旧 seed 排序约束是"store 在 body 之后"而非"body 必须在前"（**采纳**）；④Intern/Mem2Writes 不同构（采纳为背景）；⑤对"15 errors""禁止新增类型"显式记 skip **不默绿**（**本席嘉许并采纳该纪律**） | ①"+1 的成立条件含 'impl 不可触碰'"——本席认为该条**不必要**（`get()` 形态不需要触碰 impl 语义）；②Intern `(b)+2` 的读数**不构成**"Intern 无 +0 解" | §1.3、§1.4 |
| **本席补充（三席均未给出的决定性证据）** | 在**真实 ParseUnit** 上做出 `a=7 / b=130`，并让**旧 seed 编译通过 + `cc -pedantic-errors` 净 + 最小夹具运行 exit 0** | — | §1.4-E1/E2/E3 |

**判决**：
- **`A`（接受 +1，含 A′ 的全部适用条件）→ `rejected`**。
- **`B`（承载既有 `PuCfg` + `get()` 内 function-local static，`(a)` 清零且 `(b)` 恒 130，不新增类型、不上调基线）→ `upheld`（本席裁决）**。
- **`C`（暂缓）→ 不采**（唯一事实支点被推翻）。
- **第七片半成品**：**保留骨架、改持有形态**（§5）；**不得**以现状（`static struct PuCfg g_pucfg;`、b=131）合并。
- **`b_mutable_defs` 基线**：**不变（130）**。
- **D-117**：需**修订本体**（非新 D），方向见 §4；**不改任何 ratchet 数值**。

**下一步**：
1. EDITOR 按 §4 修订 D-117（**先于**第七片合并）；
2. DEV 按 §5 改第七片形态 + 修登记表 + 改探针 + 改注释，跑 §5 四条验收；
3. 合并后回填 D-117 §片记录回填第七片行（`a 11→7`、**`b 130→130`**、`types 26`）；
4. 后续 Intern/Mem2Writes 片按 §4.1 的形态优先规则重新评估其 `Δb`（**不得引用本 battle 中任何一席的 `Δb` 预判作依据**）。

---

## 9 本席知晓的证据边界（诚实声明）

1. **本席验证的 `get()` 形态是"文本级改写 + 计数 + 旧 seed 编译 + 严格 cc 编译"**，**未**跑 `check-ast` 19 门全量、**未**跑 `check-seed` 两轮字节一致、**未**跑 `check-all`。§5 的验收四条因此是**交付要求**，不是**已达成的结论**。§7.7 E3 预测：seed 两轮应可通过（形态与第一片 `StrPool` 同构，属既有合规形态），但**本席不据此宣布绿**。
2. **本席未验证** 第七片改形态后 4 字段在运行时的**语义等价**（`cname_src` 的 `free`/赋值路径、`cname_rows` 的边界 `CT_CNAME_MAX`）——这属实现席的等价性证明义务，本席只裁形态与计数。
3. **`incomplete definition` 的"15 errors"原始留痕全树不存在**（VERIFY E-31 已记 skip）。本席复现到的是 **1 条 `cc` 错误**（无前向声明时）；**"15"这一数字本席无法证实，故不采信**，且该差异**不影响判决**（归类：cc 报、因缺前向声明、A 形态独有）。
4. **Intern / Mem2Writes 的 `Δb` 本席未裁定**。§1.3 只比较"读者是否跨 record 体"，**不推论**"因此可 +0/+N"。任何把本判决读成"后续片必须/可以 +N"的引申**均属越界引用**。
5. **`/tmp` 夹具与 `git archive` 解出的历史树已清理**；本席**未改**仓库内任何源码 / 卡 / 主规范 / 其它文件，**仅在** `battle/sh209-dg09-ab/verdict.md` 写入。

---

- 签发：EDITOR 2026-12-28（battle `sh209-dg09-ab` 裁判席）｜非作者席位追签：REVIEW（待）
- 本判决落盘前，不授权任何源码 / seed / 卡面 / 测试改动；落盘后按 §7.1 顺序执行。
- 本席写入：**仅**本文件 `battle/sh209-dg09-ab/verdict.md`。
