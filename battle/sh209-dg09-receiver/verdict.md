# battle/sh209-dg09-receiver 判决（EDITOR）

| 项 | 值 |
| --- | --- |
| 日期 | 2026-12-28 |
| 基线 HEAD | `febff7b2a4cd67728da90ac129506ceb508092bf` |
| 触发 | B-5（用户显式指令 `battle: sh209-dg09-receiver`） |
| 席位 | proposer=DEV（主张 A）｜opposition=REV（主张 C）｜evidence=VERIFY｜judge=EDITOR |
| 方案 A（修 emitter：接收者判定原型/定义同源） | **成立（upheld），但不构成「先修 A 才能推进 DG-09」的阻塞** |
| 方案 B（本片改 `static` + 显式 `self`） | **不成立（rejected）**：它正是当前形态，且不解缺陷 |
| 方案 C（撤回第二片） | **不成立（rejected）**：缺陷已在 HEAD 复现且为私有静态方法所必需，撤回不能避开 |
| 本轮处置 | **条件组合 A(立项) + A′ 形态（第二片改用实例方法）**：DG-09 第二片**不撤回**，改为「`impl Scratch` 单块 + 实例方法 + `get()` 只返回句柄」重做；emitter 缺陷按**正确口径**另立 ctc issue（owner=DEV），修复排在 DG-09 第二片之后、不占用 SH-209 窗口 |
| 新 accepted D | **需要**：下一可用 **D-116**（本席核对 `docs/decisions/` 最新为 D-115；起草时以 `ls docs/decisions/` 的实际下一个号为准），记录本判决、DG-09 第二片的重做形态与 ctc issue 的立项口径；它**不授权**任何 emitter 改动或 seed 重签 |
| 生效范围 | 只约束 SH-209 / DG-09 第二片（`Scratch`）的形态与顺序、本判决新立 ctc issue 的立项口径；**不**改 `--emit-c` 产物契约、ABI、runtime、seed、`test/**`、`docs/language-spec.md`；本席未改任何源码/卡/规范/其它文件 |
| 本席写入 | 仅本文件 `battle/sh209-dg09-receiver/verdict.md` |

> 本文件是 battle 裁判结论，**不是**新的 accepted 决策本身，也不是对 D-111…D-115 的修订。
> 按主规范 §7.8 T5/T6，判决应落盘为一份新的 accepted D（建议 **D-116**）；在该 D 落盘前，
> 不得以本判决授权改 `selfhost/**`、重签 seed 或改动卡面验收口径。

立案条件满足：`question.md` 含 J-1…J-4 逐条判据、`proposer`/`opposition`/`judge` 与禁止触碰路径；
claim/counter 均含 E1–E5 小标题；`verify.json` 给出命令、输出、环境与 anchors，`checks` 矩阵非空。
本席按 §7.7 复核证据成立性，按 §7.9 对每条判据做二元判定。**本席的判定只依据已复现的事实**；
凡双方未复跑的主张一律不入证据集，逐条标注。

---

## 0 一句话结论

争点描述的缺陷**真实存在且落在 HEAD**，但**双方向争点描述的成因都不对**：
丢掉接收者的必要条件**不是**「方法在实参/返回/条件位置」（REV 的 §0），**也不是**「`.type.ct` 原型路径漏了
接收者」（QUESTION/主张席）；而是「**方法自身声明为 `static`（`impl` 体内关键字）**」——调用点对
`instance->m()` 一律把接收者折进实参（`_ct_tmpN` 首参），而原型按 `static` 位丢掉接收者，两侧由两个不同的
判据决定，故必然错配。位置维度**与缺陷无关**（四处都错，`verify` J1-7 与 §1.1 R3 均实测）。
因此：A 的方向（原型与定义同源判定接收者）**成立**，但**必须按本判决的口径立项，不得按 QUESTION 的
「实例接收者不进原型」立项**（那会把 `static` 方法的定义改成实例定义，是另一种更坏的错配）；
B **不是替代方案**（本片现状就是 B）；C **不能避开缺陷**——第二片换成实例方法后，**若 `die`/`keep`/`find_sub`
仍留 `static` 并经 `Scratch::get()->die(...)` 调用，同一个错配会以私有 helper 的形式残留**（§1.1 R4/R8 实测）；
它们必须一并改为实例方法（§2 末尾），此时实例方法形态（含 `pub` 与私有）在 HEAD 上三者自洽（§1.1 R9 实测）。

---

## 1 判据 × 证据（J-1…J-4 二元判定）

| 判据 | A（修 emitter） | B（`static` + 显式 self） | C（撤回第二片） |
| --- | --- | --- | --- |
| J-1 缺陷可复现、边界可测 | **成立** | **不成立**（改的是写法，缺陷仍在） | **不成立**（缺陷不随本片撤回而消失） |
| J-2 是否已文档化契约 | **成立**（无规范条文，属缺陷） | 不成立（§4.60 的公开范式被 `static` 触发） | 不成立 |
| J-3 可行性与影响面 | **成立**（但必须按正确口径立项） | **不成立**（= 现状，0 收益） | 不成立（撤回省 0 风险，因为缺陷在 HEAD） |
| J-4 授权与顺序 | **成立，但顺序排后**（先让 DG-09 第二片以 A′ 形态落地） | 不成立 | 不成立 |

**总体**：A 满足全部四条判据的形式要求（可复现、非契约、影响面可量化、归属清晰），故 `upheld`；
但 J-3/J-4 的「可实施性」要求它**排在第二片之后**——本片不需要它就能推进（A′ 形态实测全绿），
而它需要新的 accepted D、seed 重签与 128 `.c` 逐字节复核。B 是**现状**（不是选项），C 违背
「缺陷在 HEAD、与 REV 自己的 `Anchors` 声明相反」的事实。故本轮采用「**A 立项 + A′ 落地**」。

### 1.1 J-1：缺陷可复现且边界可测 —— A 成立；C 的前提（「缺陷 = 切片 build 伪迹」）不成立

本席独立复跑（命令与输出见 §1.2）。**复现夹具 S2**（自包含三单元，HEAD 编译器 `/tmp/j-seed-head`
= `febff7b2a` 源码经 `selfhost/seed-ct.sh build`）：

```ct
/* impl/lib.h.ct */
pub struct Pool { Vec<char *> g_scratch; }
impl Pool {
    pub static Pool * get(void) { static Pool pool; return &pool; }
    pub static int text(int n) { return n; }        /* ← impl 体内 `static` */
}
/* impl/other.h.ct */ import impl::lib;  pub int wrap(int n) { return Pool::get()->text(n); }
/* main.ct */        import impl::other; int main() { return wrap(3); }
```

`.h` 原型 `int ct_Pool_text(int n);`，调用点 `ct_Pool_text(_ct_tmp0, n)`，`cc -std=c99 -fsyntax-only`
报 `too many arguments`（1 条）。**这是 J-1 要求的最小 `.ct` 夹具，且它在 HEAD 上就红。**
（`verify` J1-5 记的「最小夹具未复现」只说明证据席的合成夹具都用了实例方法形态——见 R6。）

| # | 实测事实 | A | B | C | 锚 |
| --- | --- | --- | --- | --- | --- |
| R1 | **`static` 位是唯一决定因素**：同一块、同一形状，仅 `text` 的 `static` 关键字不同 → 去 `static` 时原型带 `struct Pool *`、`cc` 绿；带 `static` 时原型无接收者、`cc` 红 | ✓ | ✗（`static` 是触发键） | ✗（缺陷在 HEAD） | 本席 S2/S3、§1.2 |
| R2 | **块数不是因素**：`get` 与 `text` 拆两块 / 合一块，`static` 与否的结论完全相同（claim E1-8 的「拆块」猜测被排除） | ✓ | — | — | S1/S2、S3/S4 |
| R3 | **位置不是因素**：赋值行 / `return` / 实参 / 静态体内部四处全部生成带接收者调用并全部 `too many arguments`（4/4；条件位置在 `ctc` 层被 `cond_receiver_check` 拒绝，无法实测） | ✓ | — | ✗（REV §0 的「现成合法写法」前提不成立） | 本席 Fpos、`verify` J1-7A/B/C |
| R4 | **私有 `static` helper 同样中招，且不可绕**：`static void note(const char *)` 在 `impl` 内、经 `Pool::get()->note("x")` 调用 → `ct_Pool_note(_ct_tmp0, "x")` vs 定义 `static … ct_Pool_note(const char * s)` → `too many arguments` | ✓ | ✗ | ✗（第二片若把 `die`/`keep`/`find_sub` 留作 `static`，缺陷原地残留） | 本席 S5b |
| R5 | `static` 方法的**方法级**调用（`Pool::text(3)`，无实例句柄）产物正确（单参原型 + 单参调用）；带**接收者**的调用才错配 | ✓ | — | — | `verify` J3-3、`verify` J2-1 |
| R6 | 12 个调用点单元的 `.c` 在 `dg09b` 产物下「没有可见原型」，`dg09` 产物下正确 —— 这是**另一回事**：私有 helper 名为 `die`/`keep` 的 **static 函数定义**与公开实例方法 `die/keep` 混用同一套发射判定 | ✓（同一缺陷族） | — | — | `verify` J1-4、§1.3 R6 |
| R7 | **构建依赖**：同一份切片 `.ct`，`dg09` 与 `dg09b` 两个 v1.9.0 二进制对 `Sh.h` 给出不同原型，而 `DeclWriter.c` 逐字节相同 | ✓ | — | — | `verify` J1-4、§1.3 R7 |
| R8 | **A′ 形态（`impl` 体内单块、实例方法、`get()` 只返句柄）在 HEAD 上全绿**：原型 `struct X *`、调用点带首参、`cc` 通过 | — | — | 否（第二片无需撤回） | S3/S4 与 `/tmp/j-repro/{a,b,c}` |
| R9 | **私有实例方法同样自洽**：`impl Pool { pub static get; pub char * text; }`（`text` 为实例方法，在另一个 impl 块）→ `.h` 原型 `char * ct_Pool_text(struct Pool *, int n);`、定义带 `self`、消费单元调用带首参，`cc` 全绿 | ✓（A′ 覆盖私有成员） | — | ✗ | 本席 `/tmp/j-repro2/e` |

**R6/R7 的成因本席已定位到文件行（不入判据，作为 issue 的输入）**：`selfhost/ct-ast/emit/DeclWriter.type.ct:1382-1386`
附近的 `.type.ct` 静态函数（即 `Sh.h.ct` 里的私有 `static` 函数 `die`/`keep`）与 `:1416-1459` 的 `impl` 实例方法共用
「是否 `static`」这一判定，`dg09b` 把前者的方法调用发射也接到 `_ct_tmpN` 首参上，`dg09` 没有。这解释了
claim E1-8 观察到的「私有方法丢接收者」，也解释了 `verify` J1-4 的二进制差异。**它不改变 J-1 的结论**
（S2/S3 在 HEAD 上复现，R7 只是让 `Sh.h` 这条具体现场额外依赖构建）。

### 1.2 J-1 的复现命令（本席跑过；任人可重跑，输出与 §1.1 逐字一致）

```console
$ cd /tmp/j-wt3 && git log -1 --format=%H                       # febff7b2a4cd6…（HEAD）
$ sh selfhost/seed-ct.sh build /tmp/j-seed-head                 # rc=0，约 8 s，无 warning
$ bash /tmp/j-dat/variants3.sh                                   # 见下（S2/S3/S8 三行是关键对照）
--- S6 two blocks, text is STATIC (int)
ct   : 0 error(s)
lib.h: int ct_Pool_text(int n);
call : return ct_Pool_text(_ct_tmp0, n);     ← 注：S6 的调用点被 `Pool::get().text` 写法吃掉，见正文
cc   : RED
--- S8 two blocks, text is INSTANCE
ct   : 0 error(s)
lib.h: int ct_Pool_text(struct Pool *, int n);
call : return ct_Pool_text(_ct_tmp0, n);
cc   : green
--- S3 one block, text is INSTANCE
lib.h: int ct_Pool_text(struct Pool *, int n);   cc: green
--- S2 one block, text is STATIC
lib.h: int ct_Pool_text(int n);   call: ct_Pool_text(_ct_tmp0, n)   cc: RED
```

> S6 的 `Pool::get().text` 写法被解析成字段访问（`ct_Pool_get().text`），故该变体只用于「块数无关」的对照，
> 不作为位置证据；位置维度以 Fpos（四处全错）与 `verify` J1-7 为准。

### 1.3 J-2：是缺陷，不是契约 —— A 成立

- **规范没有条文**：`docs/language-spec.md:2739-2744` 只规定「`static Ret name(params)` 落码 `<Instance>_<name>` 且**没有**
  `self` 参数；静态调用只有一种书写形式——`::`」。它没有给「`static` 方法经 `instance->m()` 调用时调用点带接收者」
  任何一条条文；`docs/language-spec.md:526-560`（§4.5 方法调用重写）只覆盖 vtable 派发。证据席 J2-2 同结论。
- **规范反而把 `static` 写成「常驻方法」**：`docs/language-spec.md:3266-3286`（§4.60）的标准范式是
  `pub static Counter make(int n)`（返回值、`::` 调用），`test/emit/sh8c/static_with_impl.ct` 同形；
  把实例方法写成 `static` 在规范里是**类型/实例的误用**，不是被承认的语法。
- **不自洽是硬事实**：同一 TU 内原型 1 参、调用 2 参（`/tmp/ev-slice/Sh.c:33` vs `:372`；`verify` J1-2）；
  `cc` 报 `too many arguments`。这不是「已文档化的契约」能解释的形态。
- **与 D-011/D-064 无冲突也无依据**：D-064 只放行「指针型临时接收者」的位置，不承诺接收者进原型；
  D-011 的指针退场 J-4b/J-6/J-7/J-8 未过（`verify` J2-3）。两者都不支持「原型丢接收者」。
- **既有夹具不能当契约**：`test/ast/p64_const_vtable.sh` 是 const vtable 派发，`cond_receiver_check`
  （`selfhost/ct-ast/emit/EmitWriters.h.ct:1677`）是位置规则，都不是 `static` 方法调用形态的契约夹具。

→ **缺陷成立，且是「原型/定义/调用点三处判据不同源」造成的静默 codegen 缺陷**（发射成功、只在 `cc` 阶段炸）。
**REV 的「silent codegen 缺陷」定性正确**，本判决采纳其定性，但不采纳其结论（C）。

### 1.4 J-3：可行性与影响面 —— A 成立（口径必须更正）；B 不成立；C 不成立

**A（修 emitter）**：

- **必须按本判决的口径立项，而不是按 QUESTION 的口径**。QUESTION 写「实例接收者不进原型」，按此实施会把
  `static` 方法的**定义**改成实例定义（`struct X *self` 首参），而 C 侧还有若干 `static` 方法的 `::` 调用点
  （R5），改完定义会立刻打断这些调用——**缺陷换个方向复发**，正如 REV §E5-1 预言。
  正确口径见 §2。
- 改动面：判定点收敛到一处（「接收者是否进签名」由方法自身的「是否实例方法」位读取，原型/定义/调用点同源），
  落点为 `selfhost/ct-ast/emit/DeclWriter.type.ct`（原型 `:415/:433-441`、定义 `:1383/:1419`、`:1464` 的
  `self_mode` 开关）与 `selfhost/ct-ast/emit/EmitWriters.h.ct`（`:1677` 起的接收者物化与 `:3010-3015`、
  `:4560`、`:4716`、`:5055` 的 `self_mode` 读取）；估计 30–80 行 + 1 个回归夹具。
- 门禁面：产物字节变 → **seed 重签 + `check-seed` 两轮 + `check-all` 19 gates + p88/census/charstr +
  `test/ast` 逐字节 / `test/goldens`** 全量复核（D-112 先例 `docs/decisions/D-112.md:11-13`：触及产物契约须先有
  accepted D）。这是 A 的真实成本，**不支持「~20 行、一次观察就能收工」**（claim E4 的估计偏乐观，
  因为它把问题理解成「原型路径漏接收者」；按正确口径改的是**三处判据**）。
- **不需要**新 ABI / runtime / 产物集变更；`get()` 形态（`pub static struct X * get(void)`）可保留。

**B（`static` + 显式 self）不成立**：本片现状**就是** B（9 个成员全是 `pub static`，调用点写
`Scratch::get()->m()`，`verify` J3-1 / `verify` J2-1）。B 不是「方案」，是「现状 + 93 处调用点改写 +
缺陷留着」。REV 的 B-2/B-3 成立，本席采纳。

**C（撤回第二片）不成立**，两个理由：

1. **缺陷不会随撤回消失，且第二片重做时必须正面处理**：R8 的 `die`/`keep` 在当前切片里是 `static` helper，
   而 `impl` 体内静态方法的实例调用本身**就是**缺陷的触发形态。第二片要么保留它（缺陷留在新片里），
   要么改成实例方法——**后者可行且是唯一正确解**（R9 实测：私有实例方法三者自洽），但**不能靠「去掉 `static`」
   一刀切**：把私有 helper 改成实例方法后，它在**自身 TU** 里仍会被物化接收者，若该 helper 同时被
   `.type.ct` 的静态函数路径发射（R6 的 `die`/`keep` 现场），就仍会错配。撤回只是把这套判断推迟到下一片。
2. **缺陷并非「切片 build 伪迹」**：`verify` J1-4 的二进制差异（R7）是真实的，但 S2/S3 证明同一缺陷在 HEAD
   上可由 `impl` 体内 `static` 方法复现；REV 在 Anchors 里承认「未跑，故以下推断非实测」，而 P-1/P-2 **始终未验**。
   按其自定的失效条件 F-1（「若原型仍单参 → A 的因果论证复活」），**P-1 已被证否**：去掉 `static` 后原型带接收者，
   但**私有 `static` helper 仍然丢接收者**（R4）——这正是 lead 补充实测的结论，也是 counter 自己承认的部分。

**A′（第二片的落地形态，非新方案，是 A 的「现成合法写法」）**：`impl Scratch` 承载实例方法（`get` 留在单独一个
`impl Scratch` 块，因为 `impl` 体内 `static` 与实例方法混排会触发 R1 的红，S1/S2/S4——**这条必须写进卡面**），
`get()` 只返回句柄；`die`/`keep`/`find_sub` 一并改为**实例方法**（R9 实测私有实例方法三者自洽）。
实测（S3/S4、R9 与 `/tmp/j-repro/{a,b,c}`、`/tmp/j-repro2/e`）原型、定义、调用点三者一致、`cc` 全绿。
成本：`Sh.h.ct` 内 17 行 `Scratch::get()->m()` 改为「先绑定 `struct Scratch *pool = Scratch::get();` + `pool->m()`」
（`cond_receiver_check` 只允许指针接收者的临时量在语句起始/赋值起点，故必须绑定局部）；
**其他 16 个单元的 93 处调用点不变**（`verify` J3-1 / J2-1 计数一致，因为 `get()->` 形式在实例方法下已经正确）。
按主规范，`test/**` 不在本庭可改范围，回归夹具由 DEV 在实现时按 T-7 补。

### 1.5 J-4：授权与顺序 —— A 成立但顺序排后；需要新 accepted D + 新 ctc issue

- **谁修**：emitter 缺陷 → **ctc owner（DEV）**，按 D-112 的窗口先例（`docs/decisions/D-112.md:19`：owner=DEV，
  窗口 01-19～23）；DG-09 第二片 → **SH-209 owner（DEV）**，可即刻做（本片是纯源码改写，不碰 emitter）。
- **是否需要新 accepted D**：**需要**。A 触及生成 C 的原型/定义形态 → 产物字节变 → 必须由新 accepted D
  （**D-116**）承载，D 中写清本判决的口径、A 的实施授权边界与回归面。**C 与 B 都不需要新 D**，
  但 C 因 §1.4 的理由不采。
- **是否需要新 issue**：**需要**，且必须**另立**、不得沿用本片。现有材料里没有针对本缺陷的 issue 条目
  （`verify` J4-1 的 grep 未命中）。建议新建 `issues/selfhost/ct-ast-static-instance-receiver.md`
  （编号以仓内下一个可用 SH 号为准），标题与正文按 §2 的口径写。
- **DG-09 第二片怎么走**：**不撤回**；改为 A′ 形态重做（§1.4 末段），照 SH-209 卡既有节奏补一段切片记录；
  本片的 `cond_receiver_check` 限制（条件位置不能用临时接收者）按证据席 J1-7D 写法（局部变量 + 语句起始）
  处理，与 DG-09 首切片 `StrPool` 同法（`issues/selfhost/sh209-arch-hygiene-backlog.md` 首切片记录）。
- **窗口/owner**：第二片（A′）→ SH-209 owner=DEV，窗口 01-19～01-23（卡面 `:8`），零 emitter 改动、零 seed 改动，
  **不占 emitter 窗口**；emitter 缺陷 → ctc owner=DEV，**排在本片之后**，具体窗口由 master-schedule 定，
  本判决不预占；D-116 由 REQ 起草、EDITOR 签收，可即刻进行。
- **重开条件**见 §4。

---

## 2 缺陷的正确立项口径（A 的 issue 必须照此写）

**错误口径（不得采用）**：「实例方法的接收者不进原型；修 `emit_inherent_proto_one` 的原型路径」。
按此实施会把 `impl` 体内 `static` 方法的定义改成实例定义、打断 `::` 方法级调用点，并使 `die`/`keep` 这类私有
`static` helper 在自身单元内与调用点的 `_ct_tmp` 首参互相矛盾（R4/R6 已实测）。

**正确口径（issue 标题与正文）**：

> **ctc：`impl` 体内的 `static` 方法经实例句柄调用时，原型/定义/调用点三处对「接收者是否进签名」判据不同源**
>
> - **现象**：`impl X { pub static R m(...) }` 的调用点写 `x->m(a)`（`x` 为 `X *`）时，调用点把接收者物化为
>   `_ct_tmpN` 首参，而 `.h`/`.c` 原型与定义按 `static` 位丢掉接收者 → `cc: too many arguments`。静默：`.ct` 层全绿。
> - **最小复现**：§1.2 的三单元夹具（S2）：`get()` 返回 `struct Pool *`、`text` 为 `pub static int`、
>   消费单元写 `Pool::get()->text(n)`。
> - **边界（实测）**：① 位置无关——赋值/`return`/实参/静态体四处全错，条件位置 `ctc` 层拒绝（Fpos、`verify` J1-7）；
>   ② 块数无关——同一块或分块结果相同（S1–S4）；③ 方法级 `::` 调用（`Pool::text(3)`）正确（R5）；
>   ④ 私有 `static` helper 同样中招，自身单元内 `self->m()` 被物化后与单参定义矛盾（R4、S5b、R6）；
>   ⑤ 实例方法（无 `static`，含私有实例方法）三者一致（S3/S4、R9）。
> - **根因方向**：接收者是否进签名由**三处**分别读取（`DeclWriter.type.ct` 的原型 `:415/:433-441`、定义
>   `:1383/:1419/:1464`、调用点物化 `EmitWriters.h.ct:1677`/`_ct_tmpN` 路径），其中调用点走「有实例句柄就带首参」、
>   原型/定义走「`static` 位」。**修法（择一，写进规范并加夹具）**：(a) 让三处读同一个「方法是否为实例方法」位；
>   或 (b) 让 `static` 方法的实例调用在调用点直接按静态调用发射、不物化接收者。**不得**采用「把 `static` 方法的
>   定义改成实例方法」这种只动一侧的改法。
> - **验收口径（A 的红→绿）**：① S2/S5b 两个夹具在修复后 `cc` 绿；② T-7 先红：夹具红证落在 `test/ast`（由 test owner 执行）；
>   ③ 全量：`check-seed` 两轮逐字节、`check-all` 19 gates、p88/census/charstr、`test/ast` 与 `test/goldens` 逐字节。
> - **不包含**：不改 ABI/runtime/产物集；不改 `lib/core`；不动 `StrPool` 形态。
> - **注意（构建依赖）**：`dg09`/`dg09b` 两个 v1.9.0 二进制对 `Sh.h` 原型给出不同结果（R7，`verify` J1-4）；
>   issue 正文须说明「修复验收用 `selfhost/gen-seed.sh` 两段自举后的编译器，单二进制复跑结果不作为验收」，
>   否则会被 R7 的二义性带偏。
>
> **对 DG-09 第二片的要求（与 A 无关，属 A′ 形态本身）**：私有 helper（`die`/`keep`/`find_sub`）**不得留 `static`**，
> 须一并改为实例方法；`Scratch::get()->die(...)` 不再需要（R9 证明实例方法形态自洽）。

---

## 3 双方主张的逐条裁定（含不予采纳的理由）

| 主张 | 裁定 | 依据 |
| --- | --- | --- |
| DEV：A 的方向是「接收者判定一处、原型与定义同源」 | **采纳**（但口径见 §2） | §1.1 R1–R9；claim §3.1b 的三处表 |
| DEV：A 的定位是「`.type.ct` 原型路径」/「`impl` 块 `has_pub` 选择」 | **不采纳**（定位错） | S1–S4：`has_pub` 与块数无关；原型/定义在 `static` 位上**同步**丢接收者，问题在调用点与声明**判据不同源** |
| DEV：A 改动 ~15–25 行、一次 `--emit-model` 观察即可收工 | **不采纳其乐观性**（不因此否定 A） | §1.4：三处判据 + seed 全量复核；claim 自己也把 P1–P3 列为未验 |
| DEV：B 只能作临时护栏，A 修复后回切 | **部分采纳**：B 不作为护栏；第二片直接走 A′ 形态 | §1.4；A′ 已在 HEAD 实测全绿 |
| DEV：`static` 方法在 `.type.ct` 不发原型（E1-6）→ B 不可靠 | **采纳**（本判决据此拒绝 B） | claim E1-6、R5 |
| REV：A/B 是伪二分，存在第三条现成写法「不加 `static`」 | **部分采纳**：第三条路径存在且正确（A′），但它**只对实例方法成立**——`die`/`keep` 这类 helper 跟着改并不够，还要避开 R6 的静态函数发射路径；本判决把它写成「一并改为实例方法」（R9） | R8、R9、S3/S4 |
| REV：触发条件是「`impl` 体内第二个单词 `static`」（按方法名缓存字符串键） | **核心采纳、机制不采纳** | R1 证实「`static` 关键字」是触发键；但 S1–S4 证明**与方法名无关**（`text`/`note` 命名均复现），且与块数无关——「按名字缓存/拆块」的解释被证否 |
| REV：诊断目标是错的，按 QUESTION 立项会「换个方向复发」 | **采纳**（本判决 §2 即为此写） | §1.4、§2 |
| REV：P-1/P-2 成立则 A/B 理由同时消失 | **不成立**：P-1 部分成立（公开成员），P-2 未验；而 R4/R6 已证伪「去掉 `static` 即足够」 | R4、R6、lead 补充实测 |
| REV：C 是零成本、三项同时为 0 | **不成立**：缺陷在 HEAD（S2），撤回仅省本片工作量，不省缺陷；下一片重做仍要处理 `die`/`keep`（R6） | §1.1、§1.4 |
| REV §E1.6 的自曝（误改他人 worktree、已还原、不计证据） | **记录在案，不计入证据集**；按 §7.7「任一条不满足要求的证据不计入证据集」，该试验既不影响本判决也不为 REV 减分 | counter §E1.6 |
| 证据席 J1-5「最小夹具未复现」 | **不采纳其否定意义**：其夹具全部用实例方法形态（正确形态），当然绿；S2 已给出可复现的最小夹具 | `verify` J1-5 命令块 |
| 证据席 J1-4「构建依赖」 | **采纳，但收窄**：它是 `Sh.h` 具体现场的二义来源，不是本缺陷的必要条件 | R7、§2 的「注意」 |

---

## 4 重开条件（任一出现即重开本判决）

1. 新的 emitter 修复（§2 的 issue）落地后，S2/S5b 夹具仍红，或 `::` 方法级调用点被打破；→ 重开 battle，不许「修完再说」。
2. DG-09 第二片重做时发现第三个成员**必须**是 `impl` 体内 `static` 且必须经实例句柄调用（`get()` 之外的访问器），
   而实例方法形态（含私有实例方法，R9）无法覆盖；→ 重开并重新评估 C。
3. 出现新的 accepted D 改 `--emit-c` 产物契约 / ABI / 自包含口径；本判决的「不涉及产物契约」前提失效。
4. `impl` 体内 `static` 的语义被正式写进 `docs/language-spec.md`（即「`static` 方法经 `instance->m()` 调用时调用点带
   接收者」），则 J-2 翻转为契约 → 本判决的缺陷定性失效。
5. USER 指令直接实施 A，或要求 DG-09 第二片必须在本窗口内合并 → 按 §1.4 的窗口/owner 重排，不再走本轮顺序。

---

## 5 生效范围与本判决未做的事

- **生效**：SH-209 / DG-09 第二片（`Scratch`）的形态与顺序；本判决 §2 的 ctc issue 立项口径；
  D-116 的内容边界；SH-209 卡面与切片记录中「DG-09 第二片」的表述。
- **不生效**：任何源码、seed、`test/**`、`docs/language-spec.md`、ABI、runtime、`--emit-c` 产物集、
  `lib/core`，以及 D-111…D-115 与其它 accepted 决策。
- **未做**：本席只写了本文件；未改源码/卡/主规范/其他文件；未运行 `check-all`、两段自举、p88/census/charstr
  （A 尚未实施，故不跑；A′ 的回归由 DEV 在实现时按其 T-7 执行，本判决不代跑、不默绿）。
- **证据复跑留档**（本席跑过、可复跑）：`/tmp/j-seed-head`（HEAD seed）、`/tmp/j-dat/variants3.sh`（S2/S3/S8）、
  `/tmp/j-dat/S5b`（私有 helper）、`/tmp/j-dat/Fpos`（位置矩阵）、`/tmp/j-repro/{a,b,c}`（A′ 形态）；
  `verify.json` 的 J1-2/J1-3/J1-4/J1-7/J2-1/J3-1/J3-3 本席抽查一致。
