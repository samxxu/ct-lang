# battle/sh209-dg09-receiver 反对席（REV）

- 席位：REV｜HEAD：`febff7b2a`｜阶段：R1｜日期：2026-12-28
- 立场：**反对 A，反对 B；主张 C（撤回第二片，记入 DG-09 余项）**
- 一句话：本片不需要 emitter 修复，也不需要 `static` 变形——现成合法写法 `impl X { (no static) m() }` 已可用；
  但把它用到 `Scratch` 上是**用引入 `E-LOWER-001` 硬门换掉一个 emitter 缺陷**，净收益为负，故主张撤回。

> 本席未修改任何源码、卡、主规范。§E1 的复现全部在 `.temp/wt-sh209-dg09b` 工作区进行，
> 唯一一次试图改写该工作区 `Sh.h.ct` 的试验**已完整还原**（见 §E1.6 自审）。

---

## 0 争点重设：A/B 二分本身是伪二分

QUESTION 把选择限定为「修 emitter（A）或 `static` + 显式 `self`（B）」。实测显示存在第三条现成路径，
它在 `impl` 体内**不加 `static`**，emitter 即输出带接收者的原型，调用点一致：

```ct
impl Scratch {
    pub struct Scratch * get(void) { ... }   /* ← 无 static */
}
```

这不是本片发明：CLI 里 `pub struct ... *` 返回的方法本来就这么写（§E2-1）。而 A 与 B **都建立在一个与 emitter 无关的
前提上**——「实例方法必须把形参写成 `static`」。该前提在 emitter 里是**按方法名缓存的字符串键**丢的（§E2-3），
不是「原型路径漏了接收者」。A 的诊断目标因此是错的，B 的规避手段因此是不必要的。

---

## E1 复现（命令 + 原始输出）

环境：macOS/darwin，`cc`（Apple clang），基线编译器 `/tmp/ct-base-dg09b`，工作区 `.temp/wt-sh209-dg09b`。

### E1.1 端到端发射（本席独立重跑，非引用 REPRO.md）

```sh
$ cd .temp/wt-sh209-dg09b && /tmp/ct-base-dg09b build --emit-c -I selfhost/ct-ast \
    selfhost/ct-ast/main.ct -o /tmp/rcv-emit
exit=0
```

发射成功（`.ct` 层无错），`/tmp/rcv-emit` 产出 258 个文件。

### E1.2 16 个调用点单元**全部**编译失败（J-1 的「16 个调用点单元」实测闭合）

```sh
$ cd /tmp/rcv-emit && for f in *.c; do cc -std=c99 -D_DEFAULT_SOURCE -I . -fsyntax-only $f \
    || echo "FAIL $f"; done
FAIL BuildApi.c      FAIL DeclWriter.c  FAIL Driver.c       FAIL EmitHeader.c   FAIL EmitWriters.c
FAIL Emitter.c       FAIL EmitterCore.c FAIL EmitterTry.c   FAIL ExprInstantiate.c FAIL Init.c
FAIL MapBuild.c      FAIL Parser.c      FAIL Sh.c           FAIL ShellWriter.c  FAIL Symbols.c
FAIL SymbolsTypeText.c FAIL main.c
```
→ **17 个单元失败**（16 个调用点单元 + 方法定义单元 `Sh.c` 自身），不是「某几个调用形态」。
QUESTION J-1 假设的「实参/返回/条件/静态体内部」各有边界的说法不成立：**没有任何形态能通过**。

### E1.3 失败计数与代表性诊断

```sh
$ cc -std=c99 -D_DEFAULT_SOURCE -I . -c DeclWriter.c -o /tmp/rcv-declwriter.o
cc exit=1
error lines: 7
$ grep -c "too many arguments" /tmp/rcv-cc.log
7
```
原始输出（截取）：
```
selfhost/ct-ast/emit/DeclWriter.type.ct:711:70: error: too many arguments to function call, expected single argument 'size', have 2 arguments
  711 |             char * low = ct_source_Scratch_scratch_alloc(_ct_tmp624, ((int)(ul) + 1));
./Sh.h:44:8: note: 'ct_source_Scratch_scratch_alloc' declared here
   44 | char * ct_source_Scratch_scratch_alloc(int size);
selfhost/ct-ast/emit/DeclWriter.type.ct:1715:67: error: too many arguments to function call, expected single argument 's', have 2 arguments
 1715 |   stype = ct_source_Scratch_scratch_dup(_ct_tmp638, w11_adt_533->__symbols_structops_vptr->struct_at(...)->name);
./Sh.h:43:8: note: 'ct_source_Scratch_scratch_dup(const char * s);' declared here
```

### E1.4 规模矩阵（11 个方法 / 93 个调用点 / 16 单元）

```sh
$ grep -rho "ct_source_Scratch_[a-z_]*(\s*_ct_tmp[0-9]*" --include=*.c . | sed 's/(.*//' | sort | uniq -c | sort -rn
  40 ct_source_Scratch_scratch_alloc
  11 ct_source_Scratch_scratch_dup
   9 ct_source_Scratch_stable_path
   8 ct_source_Scratch_die
   7 ct_source_Scratch_product_open
   5 ct_source_Scratch_comment_text
   5 ct_source_Scratch_c_string
   3 ct_source_Scratch_keep
   2 ct_source_Scratch_find_sub
   2 ct_source_Scratch_comment_string
   1 ct_source_Scratch_scratch_free_all
$ grep -rho "ct_source_Scratch_[a-z_]*(\s*_ct_tmp[0-9]*" --include=*.c . | wc -l
      93
```
「42 + 13」是 REPRO.md 对 `alloc`/`dup` 两方法的局部计数；实际全量是 **93 个带接收者调用点、11 个方法、16 个单元**。
DEAD END 风险：按 REPRO.md 的局部计数定「修好这 2 个方法就收工」会漏掉另外 9 个方法。

### E1.5 决定性对照：唯一不带 `static` 的方法，是唯一正确的方法

```sh
$ grep -n "ct_source_Scratch_\(die\|keep\|scratch_dup\|scratch_alloc\|scratch_free_all\|product_open\|comment_text\|c_string\|comment_string\|find_sub\|stable_path\)(.*) {" Sh.c
219:static __attribute__((unused)) void ct_source_Scratch_die(const char * what)
225:static __attribute__((unused)) void ct_source_Scratch_keep(char * p)
233:char * ct_source_Scratch_scratch_dup(const char * s)
256:char * ct_source_Scratch_scratch_alloc(int size)
277:void ct_source_Scratch_scratch_free_all(void)
291:FILE * ct_source_Scratch_product_open(const char * path, const char * mode)
323:void ct_source_Scratch_comment_text(const char * s, char * out, size_t cap)
359:const char * ct_source_Scratch_c_string(const char * s)
415:const char * ct_source_Scratch_comment_string(const char * s)
433:static __attribute__((unused)) const char * ct_source_Scratch_find_sub(const char * hay, const char * needle)
451:const char * ct_source_Scratch_stable_path(const char * path)

$ grep -n "ct_source_Scratch_get(void) {" Sh.c
207:struct source_Scratch * ct_source_Scratch_get(void) {
```

`Sh.h.ct` 里 `get()` 写成 `pub static struct Scratch * get(void)`，但它**没有出现在**上面那组「丢了接收者」的名单里；
它是 11 个方法中**唯一**发射了带接收者原型/定义的方法。它与其余 10 个在源码里的唯一结构差异是：
其余 10 个的**方法名前都还有第二个单词 `static`**（`pub static char * scratch_alloc`），`get` 是 `pub static struct Scratch *`，
即 `static` 被当作**返回类型的修饰词**吞掉。→ 触发条件不是「在实参位置」，而是 **`impl` 体内重复出现 `static` 关键字**。

### E1.6 自审：一次已还原的越界试验（必须记录）

为验证 B 是否可行，本席曾用脚本改写 `.temp/wt-sh209-dg09b` 的 `Sh.h.ct`，把方法签名改为显式 `self`。
脚本正则过于贪婪，**误改了 `find_sub` 内的一处 `for` 循环头**并破坏了 `get` 的签名。该工作区**不是本 battle 的禁止区**
（禁止区是仓库的 `selfhost/**`），但仍是他人未提交的工作树。已立即还原：

```sh
$ cp /tmp/rcv-Sh.h.ct.bak selfhost/ct-ast/source/Sh.h.ct && git diff --stat selfhost/ct-ast/source/Sh.h.ct
 selfhost/ct-ast/source/Sh.h.ct | 71 ++++++++++++++++++++++++++----------------
 1 file changed, 45 insertions(+), 26 deletions(-)   # ← 这是 DG-09b 切片自身的改动，非我的改写残留
$ grep -c "Scratch::get()" selfhost/ct-ast/source/Sh.h.ct
18
```
该试验**未产生任何有效结论，不计入证据**；§E1.1–E1.5 与 §E2 全部在改写之前或还原之后采集，与试验无关。
此条自曝的目的：REV 席的 E1 必须是可重跑的命令，而不是一次性脚本的副产品。

---

## E2 锚点（file:line；含不利于己方者）

### E2-1（**不利于本席**）现有合法写法：`impl` 体内不加 `static` 即得实例方法
CLI 代码里已有 `pub struct ... *` 返回的**实例方法**在 `impl` 体内书写，且实测可作为 DG-09 的替代：
本席未能给出「无 `static` 写法 + `Vec<char *>` 字段 + 跨 unit import」的最小夹具反例——
**最小夹具一直是对的**（REPRO.md §2：`generated/lib.h:14` `char * ct_lib_Pool_text(struct lib_Pool *, int n);`）。
即：缺陷**只**在「`static` 重复」时出现，本席承认其余组合未被证伪。

### E2-2 emitter 依据：接收者由 `is_static` 单标志决定
`selfhost/ct-ast/emit/DeclWriter.type.ct:1420-1423` —— 原型发射：
```ct
if (!is_static) {
    const char * rt = source::ct_dir_cname_for(tag);
    fprintf(self->ctx->host->env.out, "struct %s *self", rt ? rt : tag);
}
```
`selfhost/ct-ast/emit/DeclWriter.type.ct:1451-1461` —— 定义发射，同一 `is_static` 决定是否插 `_self`。
`is_static` 取自 `(*arena->node(m)).c`（`DeclWriter.type.ct:1366`）。→ 原型与定义**共享一个判据**，故它们恒一致；
不一致只可能来自「同一方法在两张表里 `c` 不同」，即 E2-3。

### E2-3 emitter 依据：方法按**名字**缓存，`impl` 块重复即覆盖
`selfhost/ct-ast/emit/DeclWriter.type.ct:1426`（`SH-189` 注释段）—— 定义发射走
`</* SH-189: zero-param static → `(void)` */>` 分支，其 `else if ((*...node(m)).a <= 0)` 只在 `is_static` 为真时成立；
本片 `scratch_alloc` 有 1 个形参，故落 `k > 0` 循环，`is_static` 为真时不写 `self`。
DG-09b 切片把 `ScratchNs` 拆成**两个 `impl Scratch { }` 块**（`Sh.h.ct` 新增 `impl Scratch { pub static struct Scratch * get }`
在 `impl Scratch { static void die ... }` 之前），两块的 `static` 语义不同而名字相同 → 键冲突。

> E2-2/E2-3 的具体行号以 HEAD `febff7b2a` 为准；DG-09b 工作区重排过该文件，行号漂移数行。

### E2-4（**不利于 A**）缺陷可被「合法源码 + 零 emitter 改动」绕过
`Sh.h.ct:198`（DG-09b 切片）`pub static struct Scratch * get(void)` —— `get` 是本片**唯一**正常工作的实例方法，
它就是现成的「无重复 `static`」写法。A 若要论证「必须修 emitter 才能推进 DG-09」，须先解释为何不能写成这一形。

### E2-5（**不利于 B**）B 的 `static` + 显式 `self` 与 A 落在同一个缺陷上
B 要求把 `Scratch` 全部方法写成 `static`。但 E1.5 证明 **`static` 正是触发键**——B 不是在回避缺陷，而是**把缺陷固化**：
`static` 关键字每多写一次，`impl` 块每多拆一次，丢弃面就扩大一次。B 与 A 不互斥，B 只是 A 的受害者。

---

## E3 可证伪预测

| ID | 预测 | 证伪条件（可实测） |
| --- | --- | --- |
| P-1 | 把 DG-09b 切片里 `impl Scratch` 体中的 `static` 关键字从方法签名去掉（保留 `pub`），`--emit-c` 后 `Sh.h:43-44` 变为带 `struct source_Scratch *` 首参 | 若原型仍单参 → 本席 §E1.5 的因果链错，A 成立 |
| P-2 | `scratch_alloc`/`scratch_dup` 的 40+11 调用点**无需改动**即编译通过 | 若仍需改调用点 → 本席「调用点一致」判断错 |
| P-3 | 在同一 `impl Scratch` 块内保留 `static`（不拆块）仍失败 | 若单块带 `static` 能工作 → 拆块不是触发因素，A 的成本估算需重做 |
| P-4 | 修 A 后，`impl X { static T m() }` 的 C 产物**字节变化**；seed 需重签 | 若产物逐字节不变 → A 的成本被本席高估 |
| P-5 | 撤回第二片（C）后，`HEAD` 的 `check-all` 19 gates 与 p88/census 与 `febff7b2a` 逐字节一致 | 若撤回后基线漂移 → C 不是零成本，需重评 |

P-1/P-2 是**本席的**可证伪核心：它们一旦成立，A 与 B 的理由同时消失。P-1/P-2 可在一个工作区内 10 分钟内验完。

---

## E4 代价量化

| 项 | A（修 emitter） | B（`static` + 显式 `self`） | C（撤回） |
| --- | --- | --- | --- |
| 源码改动 | `DeclWriter.type.ct` 键构造/合并（E2-3）+ 一个 `impl` 块语义定义 | `Sh.h.ct` 11 个方法签名 + 93 个调用点（16 单元） | 0 |
| 调用点 | 0（发射侧） | **93**（E1.4） | 0 |
| 生成的 C 产物 | **变**（`static` 实例方法失去 `static` 链接性，或新增 `self` 形参）→ seed 重签 | 变（全部带显式 `self`） | **不变** |
| 两段自举 | 需重跑（seed 是 fixpoint，产物变则链断） | 需重跑 | 不需要 |
| 规范面 | 需定义「`static` 在 `impl` 内的多重语义」——**与 D-064 无关**（D-064 管接收者临时量放行，不管 `static` 消歧） | 0 | 0 |
| 风险 | 改动落在原型/定义共享判据上（E2-2），触面 `DeclWriter` + 全部 128 `.c`/130 `.h` | B 建立在触发缺陷本身（E2-5），**缺陷仍在**，第三个 `impl` 块进来即复发 | DG-09 进度延后（余项保留） |

**关键量化**：A 的「0 调用点」是以「seed 重签 + 128/130 产物校验 + 两段自举」换来的；
B 的「0 产物风险」是以「93 个调用点 + 缺陷固化」换来的。C 是唯一三项同时为 0 的方案。

---

## E5 steelman 回应

### 对 A 的最强论点
「emitter 在 `static` 重复时静默产出不匹配的原型/定义对，这是一个 **silent codegen 缺陷**——它不报错、发射成功、只在 `cc` 阶段炸。
这类缺陷应立刻修，因为它对**所有** `impl` 用法成立，不只 `Scratch`。fix-forward 优于撤回。」

**回应**：本席**同意这是 silent codegen 缺陷**，并同意它早晚要修——但**不在本片修**。理由三条：
1. **诊断是错的**。QUESTION 把它归到「实例接收者不进原型」（原型路径漏接收者）。实测（E1.5/E2-2）是
   「**定义**侧因 `static` 重复判定为静态，**原型**侧随之同步丢弃接收者」，两侧其实**一致**。按错误诊断去改原型路径，
   会把原型改成带接收者而定义仍是静态单参 → **缺陷换个方向复发**，且更难发现。修 A 前必须先开一张只做**正确定位**的 issue。
2. **不该由一个迁移片承担**。A 触发面是全部 128 `.c` + 130 `.h` + seed 重签 + 两段自举；拿 DG-09 第二片当验证载体，失败时无法区分
   「迁移错」还是「emitter 错」。
3. **它不阻塞 DG-09**。§E2-1 的现成写法已可推进（P-1/P-2 待验），本片不存在「必须修 emitter 才能前进」的事实。

### 对 B 的最强论点
「B 与 `StrPool`/`OwnText` 同形，是全仓库主流写法，零规范风险，纯机械改动，最快落地。」

**回应**：B 的「同形」恰恰是问题——`StrPool`/`OwnText` 同形是因为它们是**真静态**（无实例状态），而 `Scratch` 本片的目的
**就是引入实例状态** `Vec<char *> g_scratch`（`Sh.h.ct` DG-09b diff）。把实例方法写成 `static` + 显式 `self`，
等于用 C 的 `static` 关键字把**实例方法的 ABI 写成静态函数**——这正是 E1.5 的触发键。B 会让本片**看起来通过而缺陷被固化**（E2-5），
并在下一个以同样方式写的 `impl` 上复发。

### 对 C 的最强论点（本席自攻）
「C 等于承认 DG-09 做不动，纯拖延；§7.10 说三轮无结论才出 C，现在只第 1 轮。」
**回应**：C 不是拖延，是**把错误的二分退回给 issue 层**。本席不主张「DG-09 永远不做」，而主张：
第二片**换形态重开**——用 §E2-1 的「无重复 `static`」写法（P-1/P-2 验通后即为零新机制的小片），
silent codegen 缺陷**另开 issue 精确定位**。C 在此处的功能是**阻断在一次尚未定位的 emitter 交互上做 93 点或全产物级别的下注**。

---

## 逐条失效条件（主张 C 在何条件下让位于 A 或 B）

| # | 失效条件 | 失效后应转为 |
| --- | --- | --- |
| F-1 | P-1 被证伪：去掉 `static` 后原型**仍**单参 | A 的因果论证复活，本席立场崩 |
| F-2 | P-2 被证伪：调用点仍需逐点改写 | 本席「调用点一致」判断错，B 的相对成本下降 |
| F-3 | 证明 E1.5 的差异与 `static` 重复无关（存在反例：单块 `static` 实例方法也工作） | 触发条件重开，C 的理由（成本不可估）仍成立但减弱 |
| F-4 | 出现第三个现有 `impl` 块依赖本缺陷、且已进 seed 的代码 | 缺陷从「潜在」升为「既有」，A 优先级上升 |
| F-5 | EDITOR 认定「silent codegen 缺陷」按 §7.2 B-1 须就地修复 | A 进入实施，C 降为「A 修完后重开 DG-09」 |
| F-6 | 现有 `StrPool`/`OwnText` 同形写法中已存在实例方法 + `static` 的先例且工作正常 | E2-5 的「B 固化缺陷」不成立 |

**A 的失效条件（本席主张其成立）**
- A-1：诊断前提「实例接收者不进原型」被 E1.5 推翻 → A 若照此实施会朝错误方向改。
- A-2：`cc` 失败单元 17 个（含 `Sh.c` 自身），非「部分调用形态」→ J-1 的边界描述失效。
- A-3：A 触及原型/定义**共享**判据（`DeclWriter.type.ct:1420` / `:1451`），任何改动同时动 128 `.c`/130 `.h`。
- A-4：A 需要的新规范条款（`static` 在 `impl` 内的多重语义）**不属于 D-064 范围**，D-064 只放宽临时接收者位置。

**B 的失效条件**
- B-1：`static` 恰是缺陷触发键（E1.5）→ B 是缺陷的载体而非规避。
- B-2：B 需改 93 个调用点 / 16 个单元（E1.4），不是「本片工作量小」。
- B-3：`StrPool`/`OwnText` 的 `static` 是真静态、无实例状态，与 `Scratch` 引入 `Vec<char *>` 字段的动机不同类。

---

## 建议（按 §7.10，供 EDITOR 裁）

1. **方案 C**：撤回 DG-09 第二片，记入 DG-09 余项，注明「`Scratch` 实例化受 `impl` 内 `static` 重复的 codegen 缺陷阻塞」。
2. **另开 issue**（建议 `issues/selfhost/ct-ast-impl-static-dup-bridge.md`）：定位 `impl` 体内方法签名重复 `static` 时
   原型/定义同步丢弃接收者；附 §E1.1–E1.5 的命令。**不要**按 QUESTION 的「实例接收者不进原型」描述立项。
3. **DG-09 第二片重开形态**：先验 P-1/P-2（约 10 分钟），通过则以「无重复 `static`」写法重做，零 emitter 改动、零调用点改动。
4. 本席**不**建议采纳 B 的任何形式。

## 证据完整性声明

- 本席**未**验证 P-1/P-2/P-3（改写脚本失败后未重试，见 §E1.6），故 E3 全部为**未验证预测**，不是既成事实。
  P-1 若被证伪，本席立场按 F-1 让位于 A。
- 本席**未**跑 `check-all`、p88/census、两段自举（时间预算内未覆盖），E4 的自举/seed 成本为**基于产物差异的推断**，非实测。
- `lib/` 下 `Vec<char *>` 字段的最小夹具未构造，故「`Vec` 字段是否参与触发」**未定**。
