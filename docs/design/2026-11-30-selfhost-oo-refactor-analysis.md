# selfhost 大单元重构的设计分析（OO / 设计模式视角，含 /tmp 原型）

| 项 | 值 |
| --- | --- |
| 委托 | 所有者 2026-11-30：拆分必须遵循 OO 与设计模式，不能“只换个文件、里面还是老范式”；先在临时目录做原型验证；实施与排期放在 **v1.3** |
| 对象 | `selfhost/ct-ast` 的 22 个 >1000 行单元；原梳理见 [大文件评审](../reviews/2026-11-30-selfhost-large-files-review.md)、[评估](../reviews/2026-11-30-selfhost-large-files-review-eval.md) |
| 基线 | `44f525fb`（v1.2.0 收口中；本报告不改任何源码） |
| 原型 | `/tmp/oo_spike/` 下 5 个可编译小样（S1–S5），结论见 §3；**未改仓内代码** |
| 性质 | 设计分析 + 原型证据 + v1.3 施工蓝图；裁定权归 ARCH / 所有者 |
| 执行卡 | [SH-126](../../issues/selfhost/sh126-selfhost-large-unit-split-backlog.md)（窗口改为 v1.3） |

## 0 结论先行

1. **三个根因不是“文件大”**：上帝状态（`struct Lower` 约 40 字段 + 8 组并行数组 + `g_lower`）、
   上帝接口（`SymbolOps` 54 / `SupportOps` 55 / `ModuleOps` 39 / `PkgOps` 36）、全局单例
   （`g_symbols` / `g_module` / `g_expr` / `g_stmt` / `g_lower` / `g_lexer` / `g_support` / `g_mapbuild`，
   跨单元 `g_*` 约 130 处）。
2. **原型证明了三件事**：① “trait 当命名空间”不是免费的——给结构体加 vptr、静态 vtable 与间接调用；
   ② 并行数组 + 单例有**可观测的行为差异**（到上限静默拒绝、两个会话互相污染）；
   ③ 角色边界在 Ct 里只能用“私有 trait + 每角色窄 `pub` 入口”表达，按成员导入 trait 不可用。
3. **表驱动与策略表都已在 /tmp 验证可行**，但表数据必须用既有 C 透传形式（`struct X {…};` +
   `static const struct X t[] = {…};`），Ct 原生形式的多行 struct 初始化不可用（§3.4）。
4. **v1.3 施工顺序**：设计评审 → `/tmp` 等价原型 → 仓内只搬移 → 门禁。先 `Lower`（上下文 +
   并行数组对象化）与 `Pkg`（去命名空间 trait），再 `Symbols`/`Module`/`Driver`，最后 `Expr`/`EmitExpr` 大函数。

## 1 什么算“设计上更好的拆分”

| # | 判据 | 反例（本仓现状） |
| --- | --- | --- |
| D1 | **单一变化原因**（SRP）：一个单元只为一种“谁会改它”而改 | `Module` 同时管 import、unit 图、builtin 槽、cc 命令行、包元数据 |
| D2 | **接口按调用方角色切**（ISP） | `SymbolOps` 54 方法，所有客户依赖整张表 |
| D3 | **依赖倒置**：高层依赖窄接口，不依赖全局表 | `ct_parse_report()` / `ct_diag_nsem()` 被多单元直接读写 |
| D4 | **依赖单向**：`frontend` 不依赖 `backend` | 跨阶段共享可变槽（`maps **` / `nmaps *`） |
| D5 | **可测性**：不做 CLI 也能构造两个独立会话 | 单例 `g_*` 无法并行构造 |
| D6 | **可验证的搬移**：函数体多重集 + `--emit-c` diff | 只写“编译通过” |
| D7 | **不为单实现造抽象**（YAGNI） | `PkgOps` 36 方法、单实现、无接口值调用 |

> Ct 的 `trait` 有两种语义：**多态接口**（vtable、可能多实现）与**方法命名空间**（单实现，
> 只为写 `self->m()`）。后者会把 impl 钉死在一个 unit，还让拆分必须先拆接口——S1 给出了代价。

## 2 现状诊断（证据）

| 单元 | 行数 | 接口规模 | kind 分派 | 全局访问 | 设计诊断 |
| --- | ---: | --- | ---: | ---: | --- |
| `backend/lir/Lower.h.ct` | 6,666 | 无 trait，135 个 `static` | switch 9 / case 172 | 5 | **上帝状态 + 单例 + 并行数组** |
| `backend/tir/TBuilder.h.ct` | 2,827 | 无 trait | switch 8 / case 180 | 2 | **类型分派集中 + 隐式共享状态** |
| `backend/emit/EmitExpr.h.ct` | 6,303 | `EmitExpr` 11 方法、1 impl | if-kind 37 / strcmp 64 | 0 | **发射与所有权记账混在一起** |
| `backend/emit/Emitter.h.ct` | 1,610 | `EmitOps` 5 + 8 个角色 trait | 0 | 1 | 角色拆分已做对；本体是共享状态 + 工具 |
| `frontend/parse/Expr.h.ct` | 6,425 | 15 个角色 trait | if-kind 54 | 3 | 剩 17 个文法方法承担 6k 行 → **大函数** |
| `frontend/parse/Parser.h.ct` | 6,166 | `ParseOps` 26 + `ParseDeclOps` 8 | if-kind 8 | 11 | token 游标/错误恢复混在 Parser |
| `frontend/sym/Symbols.h.ct` | 3,954 | `SymbolOps` 54 + `TypeAliasOps` 9 | 0 | `g_symbols` | **上帝接口 + 注册表上帝对象** |
| `frontend/module/Module.h.ct` | 5,139 | `ModuleOps` 39 | if-kind 8 | **58** | **上帝对象 + 隐式依赖** |
| `tool/pkg/Pkg.h.ct` | 5,673 | `PkgOps` 36、1 impl | 0 | 1 | **命名空间式 trait + 过程式大块** |
| `frontend/type/TypeCheck.h.ct` | 1,729 | `TypeOps` 17 | if-kind 3 | 0 | 推断与初始化重写两个变化原因 |
| `tool/driver/Driver.h.ct` | 1,585 | `DriverOps` 4 | 0 | **29** | 缺组合根，靠全局访问器接线 |
| `tool/diag/Diag.h.ct` | 1,182 | `DiagStore` 19 | 0 | 0 | 码表（不变）与收集器（可变）混在一起 |
| `frontend/parse/ParseSupport.h.ct` | 1,223 | `SupportOps` 55 | 0 | 0 | 数据以代码形式存在 |

`Lower` 的具体形态（`backend/lir/Lower.h.ct:293`）：`m` / `l` / `unit` / `func` / `root` / `aborted` /
`hard` / `drop_seen` / `stmt_is_last` / `hoist_temps` / `bypass_te` / `expr_depth` … 加八组固定长度并行数组
（`h_map_te[256]`/`h_map_tmp[256]`、`h_into_*[64]`、`h_temp/h_init/h_kind/h_type/h_cat/h_blk[64]`、
`sb_name/sb_block/sb_kind/sb_prefix/sb_own/sb_notail[64]`、`p_name/p_prefix/p_kind[64]`、`cv_ci/cv_name[64]`），
外加 `static struct Lower g_lower;`（`:359`）。

## 3 原型实测（`/tmp/oo_spike`，全部可编译；不改仓）

### 3.1 S1 · “trait 当命名空间”的成本（`a_trait.ct` vs `b_plain.ct`）

同样两个方法（`add` / `get`），两种写法：

```ct
// A: 单实现 trait
trait LeafOps { int add(int x); int get(); }
struct Leaf { int n; } use LeafOps;
impl LeafOps for Leaf { int add(int x) { return self->n + x; } int get() { return self->n; } }

// B: 普通 struct + 自由函数
struct Leaf { int n; };
int leaf_add(struct Leaf *self, int x) { return self->n + x; }
int leaf_get(struct Leaf *self) { return self->n; }
```

`ct build --emit-c` 的差异（实测）：

| 指标 | A（trait） | B（plain） |
| --- | --- | --- |
| 发射 C 行数 | 51 | 33 |
| 结构体 | 多一个 `const struct LeafOps_vtbl *__leafops_vptr;`（LP64 +8 字节） | 只有 `int n` |
| 调用 | `l.__leafops_vptr->add(&l, 2)`（间接） | `leaf_add(&l, 2)`（直接） |
| 额外符号 | `LeafOps_vtbl` / `LeafOps_iface` / 静态 vtable | 无 |

**结论**：`Pkg` / `TypeCheck` / `Driver` 这类**单实现、无接口值调用**的 trait，本质是“命名空间”，
付费买到的只有 vtable 与单 unit 约束。去 trait 是拆分的**前置**，不是风格偏好。

### 3.2 S2 · 并行数组 + 单例 vs 值对象 + 显式会话（`s2_tracker.ct`）

同一组操作（6 条记录、查 `carol`），两种数据形态实测输出：

```console
old: refused erin at cap
old: refused frank at cap
old: n=4 find(carol)=2
new: n=6 find(carol)=2
old: run1 sees run2 -> 1
new: run1 sees run2 -> 0
```

- 旧形态：`char *names[4]` + `int blocks[4]` + `int kinds[4]` + `g_old` → 到上限静默拒绝；
  两个逻辑会话共用一个 `g_old`，`run1` 能看到 `run2` 的条目。
- 新形态：`struct OwnLocal { const char *name; int block; int kind; }` + `Vec<OwnLocal>` +
  `struct NewTracker { Vec<OwnLocal> items; }`，会话显式传 `struct NewTracker *` → 动态增长、互不污染。

**结论**：`Lower` 的 `h_*`/`sb_*`/`cv_*` 应换成 `Vec<HoistSlot>` / `Vec<OwnLocal>` / `Vec<ClosureBinding>`；
`g_lower` 换成显式 `struct LowerSession *`。这不是“换个文件”，是**数据模型与所有权边界的更换**。

### 3.3 S3 · 角色接口在 Ct 里的可执行形态（`/tmp/oo_spike/s3b`）

三种写法实测：

| 写法 | 结果 |
| --- | --- |
| `import store::TypeLookup;`（按成员导入 trait） | `ctc: cannot resolve import 'store/TypeLookup'` |
| `pub trait` + 消费者整单元 import，直接 `s->type_of()` | 能编译；但 vtable 类型被带到消费者，**所有角色都不设防** |
| **私有 trait + 每个角色一个窄 `pub` 入口**（`store_type_name` / `store_fn_name`） | 正例编译运行成功（`Str lower`）；越界调用在 `cc` 层报 `incomplete definition of type 'const struct TypeLookup_vtbl'` |

**结论**：ISP 在 Ct 里的落地形式是 **“私有角色 trait + 每角色窄入口”**（Facade per role），
不是“把大 trait 拆成多个 pub trait 让客户各取所需”（语言不支持按成员导入）。
这也解释了为什么 `SymbolOps` 拆完仍可能被整单元依赖：**入口没收窄**。

### 3.4 S4 · 表驱动数据的可用形态（`/tmp/oo_spike/s4`）

| 形式 | 实测 |
| --- | --- |
| Ct 原生、struct 行 **分行**写 | `unexpected token`（`t2`/`t3`；标量多行可以，如 `Pkg.g_sha_k`） |
| Ct 原生、单行 struct 表 >160B | `unexpected token`（`t4`；≤160B 的 3 行可以，`t1`） |
| **C 透传形式**：`struct StdRow {…};` + `static const struct StdRow g_std[] = { {…}, {…} };` | **可用**（`t5`）；类型检查在 `cc` 层，不在 `ctc`（`t6` 的错误是 cc 报的） |

**结论**：`ParseSupport` 的 std 表、`Diag` 码表可以做成数据表，但**必须用 selfhost 既有的 C 透传块**
（D-032 已允许），或由脚本生成；不要指望 Ct 原生嵌套初始化器做 50 行长表。

### 3.5 S5 · 策略用“函数指针表”而不是继承（`/tmp/oo_spike/s5/strat.ct`）

```ct
struct FsOps {
    const char *(*sep)(void);
    int (*join)(char *out, int cap, const char *a, const char *b);
}
static const struct FsOps g_unix = { .sep = unix_sep_s, .join = unix_join };
static const struct FsOps g_win  = { .sep = win_sep_s,  .join = win_join };
int cache_path(const struct FsOps *fs, char *out, int cap, const char *home);
```

实测输出：`C:\Users\me\.ct/store` 与 `/home/me/.ct/store`；消费者 `cache_path` **不含任何平台分支**。
注意调用语法是 `(*fs->join)(…)`（`fs->join(…)` 会被当成方法调用）。

**结论**：Windows 的路径/进程/编码差异用 `FsOps` / `VcsOps` 两张策略表落在 `Pkg`，不要继续在
5,673 行里加 `#ifdef`。

### 3.6 原型对前稿设计的三处修正

1. **角色接口**：从“拆 pub trait、客户各 import”改为“私有 trait + 窄 `pub` 入口”；
2. **Pkg**：先确认“去 `use PkgOps`”的成本（S1），再拆组件；否则拆不动；
3. **表驱动**：限定为 C 透传数据块（S4），否则设计不可实现。

## 4 模式选型（用/不用）

| 模式 | 落点 | 具体形态（已验证） | 不用在哪 |
| --- | --- | --- | --- |
| Role Interface（ISP） | `Symbols` / `Module` / `SupportOps` | 私有角色 trait + 每角色窄 `pub` 函数（S3） | 不要拆成多个 pub trait 让客户“各取所需” |
| Context Object | `Lower` / `Emitter` / `TypeCheck` | `LowerSession` / `EmitConfig` / `TypeSession`（S2） | Context 只放稳定依赖，别做成新上帝 |
| Replace Parallel Arrays | `Lower` 的 `h_*`/`sb_*`/`cv_*` | `HoistSlot` / `OwnLocal` / `ClosureBinding` + `Vec<…>`（S2） | 不要用 8 个新数组替换旧数组 |
| Facade + Composition | `Pkg` / `Module` | facade + `PkgGit`/`PkgLock`/`PkgStore`/`PkgInstall`/`PkgMeta`；`UnitGraph`/`BuiltinLayer`/`CcCommand` | facade 不做“全量转发”第二上帝 |
| Strategy（函数指针表） | `Pkg` 的 Windows 差异；`TypeCheck` 的转换规则 | `FsOps` / `VcsOps` 表（S5） | 2 个分支不值得造策略 |
| Table-Driven | `ParseSupport` std 表、`Diag` 码表 | C 透传数据块 + 查询函数（S4） | Ct 原生多行 struct 表（不可用） |
| Template Method（C 形态） | `Pkg install`、`Lower` 阶段序列 | 显式 step 函数数组 + 回调 | 3 步流程不要抽象成钩子 |
| Command | `Driver` | `CompileCmd`/`BuildCmd`/`CheckCmd`/`ShowCmd` + `Options` | 不要为每个 flag 造类 |
| Builder | `TBuilder` | `BuildContext` + 单一 `tbuild_node` 分派 | 不要链式 API |
| Visitor（表驱动双分派） | `TBuilder` / `EmitExpr` | 先集中 `switch`；节点种类频繁增加再换函数指针表 | 不要给 AST 节点分配对象/造 vtable |
| Repository | `Pkg` | `PkgStore` / `PkgIndex`（已有）/ `PkgLock` | 不要通用 ORM 抽象 |
| Null Object | `Diag` quiet/json | no-op store 或 `quiet` 值对象 | 不要掩盖错误 |

## 5 按单元的目标设计（具体签名）

### 5.1 `Lower`（第一优先）

**新单元与职责**：

| 单元 | 内容 |
| --- | --- |
| `LowerSession.h.ct` | `struct TModule *m; struct LModule *l; int unit, file, mode, forced; int hard;` + `struct LowerError *err` |
| `LowerTypes.h.ct` | `int lw_type(struct LowerSession *, int ttype)` |
| `LowerExpr.h.ct` | `int lw_expr(struct LowerSession *, struct LowerFlow *, int texpr)` |
| `LowerStmt.h.ct` | `int lw_stmt(struct LowerSession *, struct LowerFlow *, int tstmt)` |
| `CleanupPlanner.h.ct` | `struct Cleanup { int kind; const char *name; const char *prefix; }` + `int cleanup_exit(struct LowerSession *, int block, int out)` |
| `OwnershipTracker.h.ct` | `struct OwnLocal { const char *name; int block; int kind; const char *prefix; int own; int notail; }` + `Vec<OwnLocal>` |

**迁移步骤（必须按序）**：
1. 并行数组 → `Vec<HoistSlot>` / `Vec<OwnLocal>` / `Vec<ClosureBinding>`（不拆文件，先换数据模型）；
2. `g_lower` → `struct LowerSession *` 显式参数（先在同 unit 内改签名）；
3. 抽 `CleanupPlanner`（纯函数：给定 block 与 exit 点，输出清理序列）；
4. 按 Expr / Stmt / Types 搬函数，每步只搬一类，附 `/tmp` 等价对拍。

**验收**：`--emit-c` diff 只含搬移；`p85`/`p88` pin 回填；S2 的“两会话隔离”在测试里复现。

### 5.2 `Symbols` / `Module`

- `Symbols` 状态对象不拆（表太大），把入口收窄为四组 `pub` 函数（trait 留私有）：
  `sym_type_*`、`sym_fn_*`、`sym_scope_*`、`sym_adt_*`；`SymbolOps` 的 54 方法按角色分到内部私有 trait。
- `Module`：先抽三个值对象/算法——
  - `struct UnitGraph { int *units; int n; … }` + `unitgraph_*`（依赖、环检测、拓扑）；
  - `struct BuiltinLayer { int vec, option, result, str, string, u16str, u16string, box, charstr; }`
    用**命名字段**替换 `builtins[9]` 魔法下标；
  - `CcCommand`：`int cc_build_argv(struct CcOptions *, char ***argv, int *argc)`（纯函数，可单测）。
  `Module` 保留 run 状态与 facade。

### 5.3 `Pkg`（Windows 前置）

1. **去命名空间 trait**：确认无接口值调用后，`struct Pkg { … } use PkgOps;` → 普通 struct +
   `pkg_*` 自由函数；S1 显示可省 vptr/静态 vtable/间接调用；同批回填 p88 pin。
2. **组合**：`PkgGit`（`vcs_ops` 策略）、`PkgLock`（lock 文本/行）、`PkgStore`（目录/元数据）、
   `PkgInstall`（`resolve → fetch → verify → place` step 序列）、`PkgMeta`；`Pkg` 只留 argv 解析与 facade。
3. **策略**：`struct VcsOps { int (*fetch)(…); int (*rev)(…); }` + `g_git` / `g_none`；
   `struct FsOps { const char *(*sep)(void); int (*join)(…); … }`（S5 形态）。

### 5.4 `Emitter` / `EmitExpr`

- 9 个角色 trait 保留；`EmitExpr` 拆两个变化原因：
  `OwnershipPlanner`（新单元）：
  ```ct
  enum OwnDecision { OWN_NONE, OWN_RETAIN, OWN_RELEASE, OWN_MOVE }
  struct OwnDecision own_decide(struct OwnershipPlanner *, int node, int ctx);
  ```
  `EmitExpr` 只消费决策，不再内联 `sb_*` 规则；LANG-36 这类“守卫/移动”改动只碰 planner。
- kind 分派集中到 `emit_node` 一个入口；禁止在新单元复制 `if (k == N_…)`。

### 5.5 `Parser` / `Expr`

- `TokenStream` facade：`peek()` / `peek_at(int)` / `next()` / `expect(int)` / `mark()` / `reset(int)` /
  `error(const char *)`；`Parser` 与所有 `Expr*` 角色只依赖它（替换对 `lex` 下标与
  `ct_parse_report()` 的直接访问）。
- 二元运算改 **precedence climbing**（优先级表 + 循环），直接缩短 `parse_bitor…parse_primary`；
- `ExprOps` 剩 17 个文法方法按产生式组再切，沿用 SH-94 的角色接口范式。

### 5.6 `TBuilder`

- 保留 `switch`，但只留一个 `tbuild_node` 分派；每个 case 调具名构建函数；
- `struct BuildContext { struct Arena *a; struct Symbols *sym; struct TypeCheck *ty; … }` 显式注入。

### 5.7 `TypeCheck`

- 三个变化原因分开：`Infer`（类型→类型）、`InitRewrite`（字面量/容器初始化改写）、
  `CoercionRules`（数据表：from/to/kind + 查询函数）；`TypeOps` 收敛到 3–5 个入口；
- `maps **` / `nmaps *` 槽位指针改成 session 内显式引用。

### 5.8 `Driver`

- 组合根：唯一构造 `Arena`/`Symbols`/`Module`/`TypeCheck`/`Parser`/`Emitter`/`Lower` 的地方；
- Command：`CompileCmd` / `BuildCmd` / `CheckCmd` / `ShowCmd` + `struct Options`（值对象）。

### 5.9 低风险四个

- `TModule` / `LModule`（0 impl）：按“类型定义 / kind 枚举 / 内联辅助”切，先做模板；
- `Diag`：`DiagRegistry`（码表，C 透传数据块）+ `DiagStore`（记录/查询/JSON）；
- `ParseSupport`：std 名/头表改为 C 透传数据块 + `std_header_for(const char *)`；逻辑保留在私有 trait。

## 6 反模式（禁止）

1. 把 kind 分派搬进新文件（分派仍散落，改一个节点类型要改 5 处）；
2. 用 trait 当文件夹（单实现 + vtable 约束，S1 有代价）；
3. 新单元复制上限 `#define`（`limits_sync.py` 会红）；
4. 继续新增 `g_*`（现约 130 处），把文件内耦合升级成文件间耦合；
5. 拆文件同时改行为（无法用 `emit-c` diff 证明只搬移）；
6. 为 1000 行阈值制造 20 个 300 行碎片。

## 7 验收判据（设计层 + 工程层同权）

| # | 判据 |
| --- | --- |
| S1 | 每个新 `pub` 角色入口对应一个真实调用方；不新增“给客户直接调方法”的公有 trait（除非确有多态） |
| S2 | 单实现、无接口值调用的 trait 必须降级或私有化 |
| S3 | 新单元不新增 `g_*`；全局访问器调用数逐批下降 |
| S4 | 依赖单向、无 import 环；`frontend` 不 import `backend` |
| S5 | 并行数组在拆文件前已完成对象化；每段状态只有一个所有者 |
| S6 | 行为保持：`sh94_slice_audit`（函数体多重集）+ `--emit-c` diff 只含搬移 + seed 两轮 |
| S7 | 每个提交附一句“变化原因”（谁会因什么需求改它） |
| S8 | 前后指标：unit 行数、最大 trait 方法数、kind 分派点分布、`g_*` 使用数 |
| S9 | `/tmp` 等价原型先行：新设计在临时目录对拍通过（同一输入、同一输出/同一决策序列）后才动仓 |

## 8 v1.3 排期（SH-126 改为 v1.3）

**前置**：v1.2.0 tag 由所有者完成；`v1-PH-3` 当前只含 Q-7（发射器拼写表），本工作需与所有者确认
“扩项到 v1-PH-3 或同版本另立卡”。**顺序上 Q-7 先做**：它同改 `EmitterCore`/`EmitDecl`/`EmitExpr`
且要求生成 C 逐字节不变，与本工作的 B4 直接冲突。

| 批次 | 设计动作（先 /tmp 原型） | 仓内动作 | 版本 |
| --- | --- | --- | --- |
| **D0** | `Lower` 数据模型原型（S2 形态）+ `Pkg` 去 trait 成本原型（S1 形态） | 无（只产设计） | v1.3 开工前 |
| **B0** | 无 | `TModule` + `LModule` 纯声明搬移 | v1.3.0 |
| **B1** | `Pkg` 组件草图 + `VcsOps`/`FsOps` 策略原型 | `Pkg` 去 trait、拆 5 组件 + facade | v1.3.0 |
| **B2** | `UnitGraph`/`BuiltinLayer`/`CcCommand` 原型；`Symbols` 角色入口清单 | `Module` / `Symbols` 收窄入口 | v1.3.x |
| **B3** | `BuildContext` + `TokenStream` 原型；`TypeCheck` 规则表 | `TBuilder` / `Parser` / `Expr` 文法组 / `TypeCheck` | v1.3.x |
| **B4** | `LowerSession` + `OwnershipPlanner` 原型（等价对拍） | `Lower` 拆 5 单元；`EmitExpr` 抽 planner | v1.4（跨阶段） |

每批结束按 §7 的 S1–S9 验收；每批独立提交、独立回滚；不动 `CTC_VERSION`（除非当批即收口版本）。

## 9 一句话结论

**先设计、后拆文件**：把“上帝状态/上帝接口/全局单例”换成“上下文 + 值对象 + 角色入口 + 策略表”，
并用 `/tmp` 等价原型证明行为不变；在这些完成之前，任何“把 6000 行切成 3 个 2000 行”都只是搬家。
