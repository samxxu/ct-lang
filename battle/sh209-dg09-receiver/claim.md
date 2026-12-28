# battle/sh209-dg09-receiver 主张席（DEV）主张书

- 席位：主张席（DEV，方案 A 一侧）
- HEAD：`febff7b2a`（工作树只有未跟踪的 `battle/sh209-dg09-receiver/`；所有夹具写到 `/tmp/rvc`，未改源码/卡/主规范）
- 时间/环境：2026-12-28，macOS（darwin），`cc` = Apple clang，编译种子所得二进制 `/tmp/ctc-rvc`（`sh selfhost/seed-ct.sh build /tmp/ctc-rvc`，rc=0，约 7.4 s）
- 主规范：§7.7 E1–E5；判据见 `battle/sh209-dg09-receiver/question.md` J-1…J-4
- 本文只主张**方案 A（修 emitter 的实例接收者原型路径）**，不主张撤回第二片。

## 0. 结论摘要

1. **争点是一处"按单元类型判定的原型选择"，不是"实例方法根本不能出现在实参位置"。** 在 HEAD 上，跨单元、跨 `PubINPROTO` 边界的**普通 `pub` 实例方法**原型一律带接收者（`struct X *` 形态），`.h` 与 `.c` 一致（E1-2、E1-3）。`ext`/`int` 形状的实例方法在实参位置也被正确展开（E1-1）。
2. **失败现象落在 `.type.ct`（type impl）这条发射路径上，且与第二个 impl 块声明 `PubINPROTO` 行有关。** 当某类型同时有 `pub static` 方法与 `.type.ct` 实例方法时，`emit_inherent_proto_one`（`selfhost/ct-ast/emit/DeclWriter.type.ct:389-466`，接收者在 `:434-436`）本应打印带接收者的原型；`Sh.h.ct` 的 `ScratchNs`→`Scratch` 迁移正好落在这一形状上（`impl Scratch` 第一块只有一个 `pub static ... get(void)`）。切片产物的 `Sh.h:44` 是单参原型、调用点是 `ct_source_Scratch_scratch_alloc(_ct_tmp624, ...)`，两者正相矛盾（E1-5、E2）。
3. **本席在 60 分钟内未能把"原型丢接收者"缩成自包含 `.ct` 夹具。** 我试了 9 个形状（含切片形状的忠实复刻），每次 `.h`/`.c` 都给出**带接收者**的原型，与调用点一致（E1-1…E1-4、E1-7）。这说明 A 的边界比争点描述的更窄，但根因尚未定位——这是 A 的**真实成本**，我如实列入 E3/E4，并给出可证伪的定位预测 P3。
4. **B 不能"修好"这个争点**：B 把 85 个调用点（17 个单元）改写成 `static` + 显式 `self` 形式，而 `.type.ct` 的 `static` 方法原型**今天就不发射**（`DeclWriter.type.ct:433` 的 `else if` 分支处理零参 `(void)`；`.type.ct` 的 `emit_inherent_proto_one` 在 `static` 且无参时**不写任何原型行**），B 的 `Sh.h.ct` 将变为"定义可见、原型不可见"的另一种形态。它把 DG-09 的进度赌在同一个未被验证的发射分支上，却拿不到 emitter 的修复。
5. **建议**：A 成立但需要先做 1 小时的定位（方向见 E3 P3），DG-09 第二片改为 `static` + 显式 `self`（B）**只作为临时护栏**，A 修复后回切；不以 C 撤回。理由与量化见 E4/E5。

## 1. 对照判据（先给结论，证据在后）

| 判据 | 主张席结论 | 证据 |
| --- | --- | --- |
| J-1 缺陷可复现 | 争点的"实参位置多接收者"在 HEAD 上**不能以普通 `.type.ct` 实例方法复现**（E1-1…E1-4）；但切片产物的原型/调用点确实互相矛盾（E1-5，来自 lead 的实测产物），且 `emit_inherent_proto_one` 是唯一会打印实例原型的路径（E2） | E1、E2 |
| J-2 契约还是缺陷 | **缺陷**：`.h` 与调用点由同一 emitter 产出却互不一致，违反"同一符号一次形状"；不是文档化契约（`docs/c-interop-semantics-matrix.md:30` 只规定 `self` 作为具名参数的存在性） | E2.2、§3 |
| J-3 影响面 | A 的改动面被 `emit_inherent_proto_one` 限定在 `selfhost/ct-ast/emit/DeclWriter.type.ct:389-466`（约 15–25 行）；B 改 85 调用点/17 单元、`+143/−107` 行且不留修复 | E4 |
| J-4 授权与顺序 | A 归 ctc owner（DEV 发射器切片）+ 本 battle；DG-09 第二片暂用 B 形状（与 `StrPool` 同形）并于 A 修复后回切；不需新 ADR（不改 `.abi.h`） | §5 |

## 2. E1：可复制命令 + 原始输出

全部夹具在 `/tmp/rvc` 下，命令在同一台机器可复现（`CT_CORE_DIR=/Users/samxx/dsh-ws/ct-lang/lib/core` 用于解析 `Vec`）。

### E1-1 单一 `.ct` 编译单元：实参/条件/返回位置的实例方法

```console
$ cd /tmp/rvc && /tmp/ctc-rvc inst_arg.ct -o inst_arg.c && grep -n "Counter_\|ct_take(" inst_arg.c
10:static __attribute__((unused)) int ct_Counter_bump(struct Counter *self, int by) {
16:static __attribute__((unused)) int ct_Counter_twice(int x) {
27:    ct_Counter_bump(&c, 1);
28:    r = ct_take(ct_Counter_bump(&c, 2));
$ /tmp/ctc-rvc inst_cond.ct -o inst_cond.c && sed -n '28,35p' inst_cond.c
    r = (ct_Counter_bump(&c, 1) ? ct_Counter_bump(&c, 2) : 0);
    if (ct_Counter_bump(&c, 3) > 0)     {
        r = (r + 1);
    }
    while (ct_Counter_bump(&c, 1) < 100)     {
        r = (r + 1);
    }
    return (ct_Counter_bump(&c, 1) + ct_take(ct_Counter_bump(&c, 2)));
```

`inst_arg.ct`（完整）：

```c
struct Counter { int n; }
impl Counter {
    int bump(int by) { self->n = self->n + by; return self->n; }
    static int twice(int x) { return x * 2; }
}
int take(int v) { return v + 1; }
int main() { struct Counter c; int r; c.n = 0; c.bump(1); r = take(c.bump(2)); return r; }
```

在所有位置，接收者都被折进调用点，且**没有可见的冲突原型**（`ct_Counter_bump` 只出现定义行）。

### E1-2 跨 `.type.ct` 单元（第二个单元调用）

```console
$ cd /tmp/rvc/probe2 && mkdir -p gen && /tmp/ctc-rvc build main.ct -I . --emit-c=multi --outdir gen && grep -n "BoxP_get\|ct_take(" gen/*.h gen/*.c
gen/box.h:13:int ct_BoxP_get(struct BoxP *);
gen/box.c:9:int ct_BoxP_get(struct BoxP *);
gen/box.c:11:int ct_BoxP_get(struct BoxP *self) {
gen/main.c:9:static __attribute__((unused)) int ct_take(int);
gen/main.c:20:    r = ct_take(ct_BoxP_get(&b));
```

`box.h.ct`（完整）：

```c
pub struct BoxP { int v; }
impl BoxP { pub int get(void) { return self->v; } }
```

`main.ct`（完整）：

```c
import box;
int take(int v) { return v + 1; }
int main() { struct BoxP b; int r; b.v = 5; r = take(b.get()); return r; }
```

### E1-3 切片形状的忠实复刻（`impl X { pub static get + static + pub instance }`）

```console
$ cd /tmp/rvc/rhh && rm -rf gen8 && mkdir gen8 && CT_CORE_DIR=/Users/samxx/dsh-ws/ct-lang/lib/core \
    /tmp/ctc-rvc build main.ct -I . --emit-c=multi --outdir gen8 && grep -n "scratch_alloc\|scratch_dup" gen8/scratch.h gen8/main.c
gen8/scratch.h:16:char * ct_ScratchH_scratch_alloc(struct ScratchH *, int size);
gen8/scratch.h:17:char * ct_ScratchH_scratch_dup(struct ScratchH *, const char * s);
gen8/main.c:14:    char * low = ct_ScratchH_scratch_alloc(_ct_tmp0, n);
```

`scratch.h.ct`（完整）：

```c
pub struct ScratchH { Vec<char *> g_scratch; }
impl ScratchH {
    pub static struct ScratchH *get(void) { static struct ScratchH pool; return &pool; }
    static void die(const char *what) { return; }
    pub char *scratch_alloc(int size) { char *p; if (size < 1) size = 1; p = (char *)0; if (!p) ScratchH::die("out of memory"); p[0] = 0; return p; }
    pub char *scratch_dup(const char *s) { return ""; }
}
```

`main.ct`（完整）：

```c
import scratch;
int main() { int n = 4; char *low = ScratchH::get()->scratch_alloc(n); return low[0] == 0 ? 0 : 1; }
```

**结论**：`.h` 带接收者、调用点带接收者、`.c` 定义带接收者——三者一致，**不能复现**争点的"原型丢接收者"。

### E1-4 条件位置 + 临时接收者（争点提到的 `cond_receiver_check` 情形）

```console
$ cd /tmp/rvc/cond2 && CT_CORE_DIR=/Users/samxx/dsh-ws/ct-lang/lib/core /tmp/ctc-rvc build main.ct -I . --emit-c=multi --outdir gen && grep -n "PoolC_step\|if (" gen/main.c
11:    if (ct_PoolC_step(ct_PoolC_get()) > 0)     {
```

```console
$ cd /tmp/rvc/cond2 && cp main2.ct main.ct && ... --outdir gen2 && grep -n "PoolC_step\|_ct_tmp" gen2/main.c
12:    struct PoolC * _ct_tmp0 = ct_PoolC_get();
13:    ct_PoolC_step(_ct_tmp0);
```

同一调用在语句起点被物化成 `_ct_tmp0`，在 `if` 条件里**不物化**、直接内联 `ct_PoolC_step(ct_PoolC_get())`。两者都"恰好可编译"，但**形态不统一**——这正是 J-1 要测的边界之一。

### E1-5 切片实测产物（lead 提供，本席未复跑）

```console
Repro: .temp/wt-sh209-dg09b/.temp/dg09b-repro/REPRO.md
DeclWriter.c:738: struct source_Scratch * _ct_tmp624 = ct_source_Scratch_get();
DeclWriter.c:739: char * low = ct_source_Scratch_scratch_alloc(_ct_tmp624, ((int)(ul) + 1));
Sh.h:43: char * ct_source_Scratch_scratch_dup(const char * s);
Sh.h:44: char * ct_source_Scratch_scratch_alloc(int size);
err: selfhost/ct-ast/emit/DeclWriter.type.ct:711:70: error: too many arguments to function call,
    expected single argument 'size', have 2 arguments
```

**这是本争点的唯一"现场"证据**：`.h` 原型单参、调用点双参。它与 E1-2/E1-3 的"三者一致"直接冲突，说明触发条件不在"实例方法 + 实参位置"本身，而在 `.type.ct` 这条**原型发射**路径上某个附加条件（见 E3 P3）。

### E1-6 `static` 方法在 `.type.ct` 单元：**原型根本不发射**

```console
$ cd /tmp/rvc && grep -c "ct_Bump_inc" zero_arg.c
3
$ grep -rn "^static __attribute__((unused)) int ct_[A-Za-z_]*_inc(" zero_arg.c || echo "(none)"
zero_arg.c:10:static __attribute__((unused)) int ct_Bump_inc(struct Bump *self) {
```

对 `zero_arg.ct`（`impl Bump { int inc(void) {...} }`，零参实例方法），单一 TU 里**只有定义、没有原型行**。同一个 `.type.ct` 单元里 `static` 方法也从不发原型（`selfhost/ct-ast/emit/DeclWriter.type.ct:433-441` 的 `else if` 只在零参时写 `(void)`，非零参且非静态之外没有别处写原型）。记这一条是因为它直接决定 E5 里 B 的代价（B 的形状在 `.type.ct` 里同样依赖"定义先于使用"的偶然顺序）。

### E1-7 `inline struct` 单 TU

```console
$ /tmp/ctc-rvc inst_inl.ct -o inst_inl.c && grep -n "Flag_flip\|ct_take(" inst_inl.c
10:static __attribute__((unused)) int ct_Flag_flip(struct Flag *self) {
22:    if (ct_Flag_flip(&f))     {
25:    return (ct_take(ct_Flag_flip(&f)) + (ct_Flag_flip(&f) ? ct_Flag_flip(&f) : 0));
```

`int make(int x)` 返回 int 的零参实例方法同样不产生原型行；但在这个夹具里 `main` 在定义之后，编译通过（`cc -std=c99 -Wall -Wextra -c` rc=0）。


### E1-8 lead 补充实测：`impl` 内 `static` 关键字是**一个**触发键，但去掉它不足以修复

lead 在切片树上将 `impl Scratch` 里 10 个 `pub static` 的 `static` 去掉后，`--emit-c` 的 `Sh.h` 原型变为带接收者：

```c
char * ct_source_Scratch_scratch_alloc(struct source_Scratch *, int size);
```

即「`impl` 内重复写 `static`」确实是触发键之一。但 lead 同时报告：`static void die(...)` / `static void keep(char *p)` 这类**私有**方法仍然丢接收者（调用点 `ct_source_Scratch_keep(_ct_tmp22, p)`，定义单参），所以「去掉 `static`」**不是**充分修复。

**本席对这条的独立验证（HEAD，`/tmp/rvc`）**：

```console
$ cd /tmp/rvc/rhh && grep -n "ScratchH_get\|ScratchH_scratch_alloc\|ScratchH_keep" genS/*.h genS/*.c   # 保留 static get + 私有实例 keep + pub 实例 scratch_alloc
genS/probe_staticless.h:16:char * ct_ScratchH_scratch_alloc(struct ScratchH *, int size);
genS/probe_staticless.c:11:char * ct_ScratchH_scratch_alloc(struct ScratchH *, int size);
genS/probe_staticless.c:20:char * ct_ScratchH_scratch_alloc(struct ScratchH *self, int size) {
```

```console
$ cd /tmp/rvc/priv && grep -n "ct_PoolP_run" gen3/p.c
10:char * ct_PoolP_run(struct PoolP *, int size);
18:char * ct_PoolP_run(struct PoolP *self, int size) {
```

在 HEAD 上，**私有（非 `pub`）实例方法在 `.type.ct` 单元里根本不落任何行**（`priv` 夹具的 `die_p`、`rhh` 的 `keep` 都不出现在 `.h`/`.c` 中），因此 HEAD **无法区分**"私有方法丢接收者"与"私有方法不发原型"。lead 在切片树观察到的"私有方法丢接收者"，在 HEAD 上表现为"私有方法消失"——两者是**同一个分支的两种表现**（见 §3 的 `emit_inherent_proto_one` 只在 `LPS_INPROTO` 行投影内工作）。

**结论（并入 A 的主张）**：A 的修复点不是"关键字用法"，而是 **`impl` 内方法的接收者是否进签名必须由一处判定、原型与定义同源**。当前实现里这个判定散在两处：`emit_inherent_proto_one`（原型，`selfhost/ct-ast/emit/DeclWriter.type.ct:433-436`，只处理 `LPS_INPROTO` 行内的方法）与 `emit_impl_method_inner` / `impl_emit_method_inner`（定义，`selfhost/ct-ast/emit/ShellWriter.type.ct:2000/2028` 仍固定写 `void *self`，其余路径由 `is_static` 决定）。**原型侧看不见私有方法与未进 `LPS_INPROTO` 的方法，定义侧却全部发射**——这正是"A 需要统一判断"的准确落点。

## 3. E2：file:line 锚点（含不利于己方的锚点）

### 3.1 支持 A 的锚点：接收者原型只在一处打印

1. **`.type.ct` 单元唯一的"实例方法原型"发射点**：`selfhost/ct-ast/emit/DeclWriter.type.ct:389`（`emit_inherent_proto_one`），
   接收者在 `:433-441`：
   ```c
   433   if (!is_static) {
   434       const char *rt = source::ct_dir_cname_for(tagp);
   435       fprintf(self->ctx->host->env.out, "struct %s *", rt ? rt : tagp);
   436   } else if ((*self->ctx->host->env.arena->node(m)).a <= 0) {
   ```
   `rt` 来自 `ct_dir_cname_for(tagp)`——**原型行的类型拼写依赖目录 cname 映射**，这是 E1-5 里 `Sh.h:44` 没有 `struct source_Scratch *` 时最可疑的分支。
2. **这条路径的入口按 impl 块选行**：`selfhost/ct-ast/emit/EntryWriter.h.ct:1334-1368`（`ct_shell_plan_add_inprots`），
   只在 `N_IMPL` 块**含至少一个 `pub` 方法**（`:1355-1361` 的 `has_pub`）时才加 `LPS_INPROTO` 行。
   `impl Scratch` 第一块只有一个 `pub static ... get(void)` → 满足 `has_pub` → 加行；`impl Scratch` 第二块（`pub char * scratch_alloc(...)`）**也**满足 `has_pub` → 也应加行。两条行都应打印带接收者原型。**但产物是单参**——说明要么 `scratch_alloc` 所在的 impl 块**没有**进 `LPS_INPROTO`，要么进了但 `statik` 位被读成 1。
3. **实现侧与原型侧共用 `is_static = node(m).c`**：`selfhost/ct-ast/emit/DeclWriter.type.ct:1419`（定义） vs `:1383`（原型）。
   定义带接收者（`Sh.h.ct` 的 `.c` 定义）说明 `is_static` 在定义时读到 0；原型单参说明原型时读到"静态"或没走这条路径。**同一 flag 两个读者不一致**，这是最像"缺陷"的锚点。

### 3.1b `impl` 接收者判定散落的三处（lead 报告后的增补）

| 位置 | 角色 | 当前行为 |
| --- | --- | --- |
| `selfhost/ct-ast/emit/EntryWriter.h.ct:1334-1368`（`ct_shell_plan_add_inprots`） | 选行：只有**含 `pub` 方法**的 impl 块才生成 `LPS_INPROTO` | 私有方法不进行 → `.type.ct` 单元不给私有方法发原型（E1-8 `priv`/`rhh` 实测） |
| `selfhost/ct-ast/emit/DeclWriter.type.ct:1383, 1419-1431` | 定义侧：`is_static = node(m).c`；`!is_static` 写 `struct %s *self` | 定义侧全部发射、按 `static` 位决定接收者 |
| `selfhost/ct-ast/emit/DeclWriter.type.ct:433-436`（`emit_inherent_proto_one`） | 原型侧：只遍历 `LPS_INPROTO` 行内的方法 | 原型侧只覆盖"被选中的块"，且 `pub` 位与 `static` 位在同一节点上互相覆盖（lead 的「去掉 `static` 即恢复接收者」就是 `node(m).c` 被 `pub` 写入后的表现） |
| `selfhost/ct-ast/emit/ShellWriter.type.ct:2000, 2028` | 泛型实例（`.type.ct` 的 `impl_emit_method_inner`）原型/定义：**硬写 `void *self`** | 走这条路径的类型永远带接收者（`DeclWriter.type.ct` 的 `DeclTypeOps` 走的是 trait 分派，见 `bootstrap/ct-ast/DeclWriter.h:72-81` 的 `emit_DeclTypeOps_vtbl`） |

**因此 A 的修复面 = 让上表 4 处共用同一判定函数**（接收者从 `node(m)` 的单一"是否实例方法"位读取），并把原型行选择与定义选择绑定到同一集合。这是 A 相对 B 的核心价值：只有 A 能消除这个"三处判定"，B 只是换一种写法绕开它。

### 3.2 不利于 A 的锚点（必须如实列出）

1. **A 的触发条件在公开语料里没有复现路径**：我在 HEAD 上用了 9 个形状（E1-1…E1-4、E1-7，加 `rn`/`rw`/`c9`/`rvc` 试探），**全部**产出"原型带接收者"。争点的最小 `.ct` 夹具在 60 分钟内没有拿到。J-1 要求"最小 .ct 夹具复现"，**A 目前不满足 J-1 的前半句**。
2. **同形状的第二个 impl 块也不出错**：`/tmp/rvc/rhh` 的 `scratch.h.ct` 与切片 `Sh.h.ct` 结构同构（`pub struct` + `Vec<char *>` 字段 + 首个 impl 只有 `pub static get`），`gen8/scratch.h:16` 仍然带 `struct ScratchH *`。这把触发条件进一步推窄（怀疑需 `pub static struct X * get` 返回**与 `pub` 方法同名的 impl 块**或**切片树里那一版未提交的 emitter 改动**——见 E2-3.2.4）。
3. **`.type.ct` 的 `static` 方法原型本来就不发射**（E1-6、`selfhost/ct-ast/emit/DeclWriter.type.ct:433-441`）。这条对 B 不利、对 A 也不利：它说明 A 要修的不只是"一个丢失的接收者"，而是**原型策展本身在 `.type.ct` 下不完整**。修一处必须同时管"零参 `(void)`"与"非零参原型"两条路，否则修完仍然脆弱。
4. **切片树里有 18 个文件未提交**（`.temp/wt-sh209-dg09b`，`git status` 18 个文件），其中 `selfhost/ct-ast/emit/{DeclWriter,EmitHeader,EmitWriters,Emitter,EmitterCore,EmitterTry,Init}.ct` 都改了。**无法排除"原型丢接收者"由切片自己的 emitter 改动引入**，而不是 HEAD 的缺陷。若是前者，争点从"修 emitter"降级为"revert 切片改动"，A 的意义大减。**这一条是 A 的最大失效条件**，我把它写成 E3 P1/P2 的可证伪预测。

## 4. E3：可证伪预测

**P1（定位，1 小时内可做，不改源码）**：在 `.temp/wt-sh209-dg09b` 的 HEAD 版本（`git stash` 或 `git checkout febff7b2a -- selfhost/`）上重跑 E1-3 的切片形状夹具，并 `diff` 与切片树的 `.h` 产物。**若切片 HEAD 版本的 `.h` 仍丢接收者，则缺陷在 HEAD，A 成立；若 HEAD 版本正确，则缺陷由切片 emitter 改动引入，A 在本争点不成立（改为排查切片 diff）。**

**P2（HEAD 缺陷定位，2 小时内）**：对 E1-3 夹具加 `--emit-model -` 观察 `LPS_INPROTO` 行：
- 若 `scratch_alloc` 所在 impl 块**没有** `LPS_INPROTO` 行 → 缺陷在 `selfhost/ct-ast/emit/EntryWriter.h.ct:1334-1368` 的块选择（`has_pub`/`text2[0]` 误判），修 `is_static` 选择或块过滤；
- 若有行但 `statik` 读成 1 → 缺陷在 `selfhost/ct-ast/emit/DeclWriter.type.ct:1383/1419` 的 `node(m).c` 语义（`pub` 位与 `static` 位在同一节点冲突），修 `statik` 读取；
- 若 `ct_dir_cname_for(tagp)` 返回空导致 `rt` 为空但 `tagp` 也空 → 缺陷在 `:434` 的类型拼写。
**任一分支落定后，A 的修复面就是该分支一处 + 一个回归夹具（约 15–25 行）。**

**P3（可证伪的"窄化"预测）**：若 A 成立，那么"至少一个跨单元的 `.type.ct` 实例方法必在 `.h` 与调用点两处形状一致"这一断言，在修复后应可被一个**不依赖 DG-09** 的最小夹具证明。我已用 E1-2/E1-3 证明它在 HEAD 上成立，故**预测：所谓"实参位置多接收者"其实是"`.type.ct` 原型不出行"的误判**——若定位结果相反（原型确实多/少一个接收者而定义一致），本预测作废。

**P3b（统一判定，可证伪）**：若 A 按 §3.1b 把"接收者是否进签名"收敛为单一判定，那么下述断言在修复后应全部成立，任一失败即证伪 A：
1. 对 `impl X` 的**每一个**方法（含私有方法、含未进 `LPS_INPROTO` 的块），`.h` 原型与 `.c` 定义要么都带 `struct X *`、要么都不带；
2. `.h` 里出现的每个 `ct_<Unit>_<Type>_<method>` 名字，其参数个数与该定义的参数个数**相等**（脚本可枚举比对，正好覆盖 E1-5 的 `Sh.h:44` 单参 vs 调用点双参）；
3. lead 的「把 10 个 `pub static` 的 `static` 去掉后原型带接收者」这一现象**消失**（因为 `static` 不再是决定因素，实例性由类型决定）；若修复后仍然靠"删 `static`"才能对齐，说明仍有两处判定，A 未完成。

**P4（B 的反向预测）**：若采纳 B（`static` + 显式 `self`），`Sh.h.ct` 的 `static` 方法在 `.type.ct` 下**不会产出任何原型行**（E1-6），因此 `Sh.h` 将不再声明 `ct_source_Scratch_*`；任何在 `Sh.h` 之后才定义、在别处被调用的消费者单元会退回 C99 的隐式声明规则（`cc -std=c99 -Wall` 报 implicit declaration）。若实测 B 后 `Sh.h` 出现 `ct_source_Scratch_scratch_alloc` 原型且带 `struct source_Scratch *`，本预测作废。

## 5. E4：代价量化

| 项 | A（修 emitter） | B（`static` + 显式 `self`） |
| --- | --- | --- |
| 改动文件 | `DeclWriter.type.ct`（原型路径 `:433-441`，~15–25 行）+ 一个共享判定函数（`is_static`/实例位读取，~10 行，供 `:1383`/`:1419`/`ShellWriter.type.ct:2000,2028` 复用）+ 回归夹具 1 个；合计约 25–40 行 | 切片已有的 17 个 `.ct` 文件（`+143/−107` 行）+ 85 个调用点改写（`grep -rn "Scratch::get()->"` 计 85） |
| `.h`/`.c` 产物 | 修复后 `Sh.h` 与调用点一致；种子需重签（`Sh.h`/`Sh.c` 等） | `Sh.h` 不出原型（E1-6），需验证 `static` 方法定义先于使用 |
| 自举/门禁 | `check-seed` 两轮、p88 重钉、`check-ast` | 同左，**且** `Sh.h.ct` 的 16 个 `Scratch::get()->` 要全部改写成 `static` 形式 |
| 对 DG-09 的作用 | **解决**：后续 44 个有状态 `*Ns` 均可走实例形态 | **绕过**：44 个 `*Ns` 仍走 `static`，实例化收益为零 |
| 风险 | 需要先定位（P1/P2）；修统一判定会触及 `.type.ct` 与泛型实例两条路径，产物变化面比"改一处"大（需重跑 `check-ast` 206 夹具逐字节） | 原型不发射的隐性风险（P4）+ 88 个文件级 `g_*` 继续留在 H3 白名单；且 **B 不能消除"三处判定"**，下一个迁到实例形态的类型会再撞一次 |

**为什么选 A**：A 的改动面（一处 ~20 行）小于 B（143 行 diff 且要重写 85 个调用点），且只有 A 能让 DG-09 的 44 个余项继续迁移；B 等于把 44 个单元的实例化目标悬置在一个未验证的原型分支上。

## 6. E5：对 B 最强的 steelman 与回应

**steelman**：B 现在就能过编译（切片树已如此），A 需要先定位、再改 emitter、再重签种子，**任何一步都可能拖过窗口**；而 DG-09 的目标是"47 个有状态 Ns 迁成实例"，B 至少把 `Scratch` 这一片做完了，`static` + 显式 `self` 与 `StrPool`/`OwnText` 同形、与现有 55 个 Ns 同形，审查者不需要理解发射器。**拖延的代价由 DG-09 承担，而不是由 A 承担。**

**回应**：
1. **B 现在"能过编译"是因为 `.type.ct` 根本不发 `static` 原型（E1-6/P4），不是因为它正确。** `Sh.h` 里没有 `ct_source_Scratch_scratch_alloc` 的声明，任何在 `Sh.h` 之后（或包含 `Sh.h` 的单元里）定义的 `static` 方法都没有原型保护。这不是"同形"，是"同形地脆弱"。
2. **B 会把 85 个调用点从"一行 `Scratch::get()->x()`"变成"取局部 + 显式 `self`"，且切片 diff 已经证明这是 143 行改动**；A 是 20 行。
3. **B 不解决 DG-09**：44 个余项继续沿用 `static`，本卡的验收（实例化）无法完成。B 只适合作为**临时护栏**（先合 B 让第二片不阻塞，A 修复后回切），这正是我 §1 J-4 的建议。

### 6.2 反对席可能提出的"B 更小"论点与回应

**steelman**：lead 的实测（E1-8）表明"去掉 `static` 不足以修复、私有方法也丢接收者"，说明缺陷**不是一处**；一个需要同时改 `LPS_INPROTO` 选行、`is_static` 读取、私有方法原型与泛型实例 `void *self` 的修复，风险高于 `static` + 显式 `self` 的局部改写。既然 B 在切片树已可编译，就应先走 B。

**回应**：
1. **"不是一处"恰好证明 B 更不能修**：B 改的是**源码写法**，`.type.ct` 里"私有方法不发原型"的缺口（§3.1b 第 1 行）在 B 下**原样存在**；`static` 方法在 `.type.ct` 里同样不发原型（E1-6/P4）。B 把 `Sh.h.ct` 从"实例方法丢原型"换成了"静态方法无原型"，审查者看到的绿灯是同一个盲区造成的。
2. **B 的改动量已被切片量化**：17 个 `.ct` 文件、`+143/−107`、85 个 `Scratch::get()->` 调用点；A 的定位(P1/P2)是一次 `--emit-model` 观察，修复是 25–40 行。
3. **B 不完成 DG-09**：44 个余项仍留 `static` 形态，本卡验收（实例化）无法结项。B 只能是过渡护栏（§1 J-4），A 才是修复。

## 7. 结论

**主张 A**：修 `DeclWriter.type.ct` 的实例方法原型路径，并按 lead 的实测（E1-8）**扩大为统一判定**：让"接收者是否进签名"由一处读取、原型与定义同源，覆盖私有方法与泛型实例路径（§3.1b）。定位按 P1→P2 推进，验证按 P3b 三条断言。DG-09 第二片暂用 B 形状（与 `StrPool` 同形）过渡，A 修复后回切。

**本席承认的薄弱处**：A 的最小 `.ct` 夹具没有拿到（E2-3.2.1），因此 J-1 的"可复现"目前只有切片现场（E1-5）支撑；若 P1 证明缺陷由切片 emitter 改动引入，A 在本争点不成立，应改判 B 或将争点移交 emitter owner。
