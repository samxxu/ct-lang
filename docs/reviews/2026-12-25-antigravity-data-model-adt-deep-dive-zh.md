# Antigravity 深挖分析：`selfhost/ct-ast` 核心数据模型向载荷 ADT 重构

> **来源**：antigravity（外部深挖分析，英文原稿存档见
> [2026-12-25-antigravity-data-model-adt-deep-dive-en.md](2026-12-25-antigravity-data-model-adt-deep-dive-en.md)）
> **快照**：`HEAD` `d844ae0b0`（2026-12-25，D-78/D-79 与 SH-230 落地之后）
> **范围**：只读架构 + 实证分析——AST `Arena`/`Node`、TIR（`Texpr`/`Tstmt`/`Tdecl`）、
> LIR（`Lexpr`/`Lstmt`/`Lblock`) 及支撑行类型，回答遗留扁平 `int kind` 数据模型能否迁向载荷 ADT。
> **输入材料**：[LANG-79 卡](../../issues/lang/lang-79-adt-match-ergonomics-wave0.md)、
> [SH-230 卡](../../issues/selfhost/sh230-dogfood-metrics-adt-signals.md)、
> [Claude 版 proposal 存档](2026-12-25-claude-adt-adoption-proposal-en.md)、
> [battle/d045-symbols-vec/verdict.md](../../battle/d045-symbols-vec/verdict.md)。
>
> **2026-12-25 仓内核对注**（译稿落库时抽验 6 处，全部属实）：
> ① 快照 `d844ae0b0` 在库（SH-230 卡面实施记录提交）；
> ② [EmitWriters.h.ct:2219-2222](../../selfhost/ct-ast/emit/EmitWriters.h.ct#L2219-L2222)
> 原地改写 `Node.kind = N_VAR` 属实；
> ③ [EmitWriters.h.ct:7749-7763](../../selfhost/ct-ast/emit/EmitWriters.h.ct#L7749-L7763)
> match 臂绑定 decl 链表拼接后 `save/restore` 属实；
> ④ `Symbols.type.ct` `CAP_LIMIT 65536` 几何增长属实；
> ⑤ [DeclWriter.type.ct:816](../../selfhost/ct-ast/emit/DeclWriter.type.ct#L816)
> `adt_owns` 检查属实（非 owning 载荷零 extern 结论成立）；
> ⑥ [StmtMatch.type.ct:1957](../../selfhost/ct-ast/grammar/StmtMatch.type.ct#L1957)
> 指针主语 `is_ptr` 处理属实（零拷贝指针 match 已被现编译器支持）。

## 1. 结论

**能——部分地、增量地，且 IR 层之间存在一条清晰的结构分界线：**

1. **TIR 与 LIR 核心行（`Texpr`、`Tstmt`、`Tdecl`、`Lexpr`、`Lstmt`、`Lblock`）可以且应当原地重构为
   「公共头 + 内嵌载荷 ADT」模型。** 实测证明 TIR/LIR 是 **100% 单生产者、跨趟只读 IR**
   （TIR 在 `lir/` 零下游写、LIR 在 `emit/` 零下游写），构造面小（TIR 41 / LIR 84 个分配点），
   通用 `kids[]` 遍历与变体载荷字段分离，且按指针零拷贝 match（`match (&s->body)`）。
   以 `struct Lstmt`（现 **248 B**、42 扁平字段）为旗舰：此重构**每语句内存 −45~61%**，
   同时获得编译期变体安全。
2. **AST `Arena`（`struct Node`，96 B，84 变体）今天不应改成 84 变体载荷 ADT——也不应套上
   单体 84 变体按值 `Arena.view(n)`（`NodeView`）。** 实测：`Node` 的爆炸半径是此前估计的
   **3.4 倍**（`4,969` 处直接 `->node(...).FIELD` 访问、`3,752` 处槽位访问、`995` 处写），
   且被 **4 个模块原地变异**——包括 **legacy AST 发射器内 61 处原地写**
   （`EmitWriters.h.ct`/`EmitInvariant.type.ct`），其中 **7 处原地覆写 `Node.kind`**！
   同时，单体按值 `NodeView` 每次读都带隐藏的 **~64 B 值拷贝 + 双重 84 路分派**，
   而 995 处写依旧无类型。
3. **不启动 v2.0 前端重写前提下的现实采纳上限**：TIR/LIR/Diag/Ownership 达
   **~85–95% 载荷 ADT 覆盖**（14–18 个载荷 ADT enum、~160–200 个载荷变体、
   ~250–350 个载荷绑定 match 臂、**synthetic_match_cast 63 → 0**、
   **tag_define_copies 2,156 → 0**）；AST `Node` 保持扁平 + **强类型 `NodeKind` tag**
   （外加窄子集视图/构造器辅助），直到 legacy AST 发射器退到 LIR 之后。

## 2. 承重实测（`d844ae0b0`）

### 2.1 每个核心行结构的 LP64 精确 `sizeof`（gcc 实测 `bootstrap/ct-ast/*.h`）

| 层 | 结构（`bootstrap/ct-ast`） | 源（`selfhost/ct-ast`） | 字段 | 现 `sizeof` | 内嵌 ADT 估 `sizeof` | 内存差 |
| --- | --- | --- | ---: | ---: | ---: | --- |
| **LIR** | `struct lir_Lstmt` | [LModuleTypes.type.ct:54](../../selfhost/ct-ast/lir/LModuleTypes.type.ct#L54) | **42** | **248 B** | **136 B**（冷数据 `DeclMeta` 侧池化则 **96 B**） | **−45%～−61%** |
| **LIR** | `struct lir_Lblock` | [LModuleTypes.type.ct:99](../../selfhost/ct-ast/lir/LModuleTypes.type.ct#L99) | 23 | 120 B | ~96 B（终结 ADT `LBlockTerm`） | −20% |
| **TIR** | `struct tir_Tdecl` | [TModuleTypes.type.ct:48](../../selfhost/ct-ast/tir/TModuleTypes.type.ct#L48) | 21 | 112 B | ~88 B | −21% |
| **TIR** | `struct tir_Texpr` | [TModuleTypes.type.ct:85](../../selfhost/ct-ast/tir/TModuleTypes.type.ct#L85) | 18 | 104 B | ~80–88 B（`CallTarget` + `TExprBody`） | −15%～−23% |
| **AST** | `struct ast_Node` | [Arena.type.ct:121](../../selfhost/ct-ast/ast/Arena.type.ct#L121) | 16 | **96 B** | ~88 B（内嵌）/ 96 B（仅类型化 tag） | 0%～−8% |
| **TIR** | `struct tir_Tstmt` | [TModuleTypes.type.ct:155](../../selfhost/ct-ast/tir/TModuleTypes.type.ct#L155) | 15 | 88 B | ~72 B | −18% |
| **LIR** | `struct lir_Lexpr` | [LModuleTypes.type.ct:39](../../selfhost/ct-ast/lir/LModuleTypes.type.ct#L39) | 12 | 80 B | ~72 B | −10% |
| 小行 | `Lrawc`/`Lcleanup`/`Tcleanup`/`Tedge` | `LModuleTypes`/`TModuleTypes`/`TGraph` | 5–6 | 32–40 B | 24–32 B | −20% |

### 2.2 架构不对称：读/写与跨趟变异矩阵（全库最承重的一次测量）

它解释了为什么 AST `Node` 与 TIR/LIR 是两个完全不同的问题：

| 核心模型 | 直接访问 | 构造器 | 生产模块写 | 下游模块写 | 下游模块读 | 通用子节点模型 |
| --- | ---: | ---: | --- | --- | --- | --- |
| **AST `Node`** | **4,969**（3,752 槽位 + 1,217 公共） | **182**（`ps_new_node`） | `grammar`：920 | **`emit`：61、`semantics`：11、`cli`：3（跨趟写共 75！）** | `emit` 1,748、`semantics` 401、`grammar` 1,419 | **14 个统一 `a/b/c/d` 遍历器** + `next` 内联链表（392 引用） |
| **TIR `Texpr`** | 671 | **7**（`tmod_new_expr`） | `tir`：15 | **0**（`lir` 零！） | `lir`：**610** | 分离 `kids[]`/`nkids`（341 引用） |
| **TIR `Tstmt`** | 639 | **26**（`tmod_new_stmt`） | `tir`：17 | **0**（`lir` 零！） | `lir`：**598** | 分离 `kids[]`/`nkids` |
| **TIR `Tdecl`** | 101 | **8**（`tmod_new_decl`） | `tir`：15 | **0**（`lir` 零！） | `lir`：**70** | 分离 `params[]`/`traits[]` |
| **LIR `Lexpr`** | 534 | **45**（`lmod_new_expr`） | `lir`：114 | **0**（`emit` 零！） | `emit`：**307** | 分离 `kids[]`/`nkids` |
| **LIR `Lstmt`** | 475 | **31**（`lmod_new_stmt`） | `lir`：123 | **0**（`emit` 零！） | `emit`：**246** | 分离 `kids[]`/`nkids` + `cleanups[]` |
| **LIR `Lblock`** | 223 | **8**（`lmod_new_block`） | `lir`：23 | **0**（`emit` 零！） | `emit`：**50** | 分离 `stmts[]`/`cleanups[]` |

#### AST `Node` 跨趟变异的关键证据（为什么 Node 不是不可变树）
1. **C 发射期间原地改写 `Node.kind`（legacy `EmitWriters.h.ct` 内 7 处）**：
   - [EmitWriters.h.ct:2219-2222](../../selfhost/ct-ast/emit/EmitWriters.h.ct#L2219-L2222)
     （`em_hoist_matches`）、`:2596-2599`、`:6231-6298`、`:6519-6522` 把任意 AST 节点**原地改写成
     `N_VAR`**（`.kind = N_VAR; .text2 = mval; .text3 = ""; .aux = 0;`），后续发射读提升后的临时名！
2. **发射期间对 `N_BLOCK` 的临时链表拼接**：
   - [EmitWriters.h.ct:7749-7763](../../selfhost/ct-ast/emit/EmitWriters.h.ct#L7749-L7763)
     （`emit_match_arm`）把绑定 `decl` 节点前插到 `(*node(b)).a`/`.next`，调 `emit_node(b)`，
     然后**恢复 `(*node(b)).a = save`**！
   - [EmitInvariant.type.ct:312-337](../../selfhost/ct-ast/emit/EmitInvariant.type.ct#L312-L337)
     原地改写 `N_DEFER`/`N_BLOCK` 的 `.b`/`.next`。
3. **语义与 CLI 的 AST 变异**：
   - [TypeInfer.type.ct:559,1147-1313](../../selfhost/ct-ast/semantics/TypeInfer.type.ct#L1147-L1313)
     对 `N_BOX`/绑定转换节点改 `sflags`、`aux`、`a`、`text`、`text2`；
     [Driver.h.ct:469,473,1352](../../selfhost/ct-ast/cli/Driver.h.ct#L469-L473) 经 `prog.a` 与
     `last.next` 串联单元 AST。
4. **关键观察**：**`emit/` 的全部 61 处变异都在 legacy AST 发射器（`EmitWriters` + `EmitInvariant`）
   里；`LirPrint.type.ct` 零 `Node` 写！** 也就是说 AST 最重的变异障碍直接绑定在
   `--ir=off`（`EmitWriters`）作为 oracle 存活这件事上
   （[Driver.h.ct:1413](../../selfhost/ct-ast/cli/Driver.h.ct#L1413)）。

## 3. 真实障碍：技术极限与政策锁分离

### 3.1 真实技术障碍（编译器源码验证）

| # | 技术障碍 | 证据（file:line） | 挡 TIR/LIR？ | 挡 AST `Node`？ | 绕法/修法 |
| --- | --- | --- | --- | --- | --- |
| **T1** | 无可变模式绑定（`ref mut`），`.u` union 不可直接访问 | [adt-patterns.md §3](https://github.com/samxxu/ct-governance/blob/main/docs/design/adt-patterns.md#L56)（绑定为按值拷贝）、[ExprSubscript.type.ct:606](../../selfhost/ct-ast/grammar/ExprSubscript.type.ct#L606)（`.tag`/`.u` 隐藏） | **否**（TIR/LIR 单模块写一次！） | **是——硬**（75 处跨趟写 + 920 处增量解析器写） | TIR/LIR 变体一次构造（或命名载荷 struct）；AST 等待或加 `&mut` 变体访问 |
| **T2** | ADT 构造器仅位置参数（无命名字段、无默认值） | [ExprAdtCtor.h.ct:439,508](../../selfhost/ct-ast/grammar/ExprAdtCtor.h.ct#L439) | **可控**——大变体（`LS_DECL` 12 字段）包成 1 字段命名 `struct LDeclData`！ | **是**（182 处增量 `ps_new_node`，50–150 行内设 1–10 字段） | 套路：`LStmtBody.Decl(struct LDeclData d)`——调用方用命名字段组 `d`（`d.name = ...; d.spelling = ...`）再传 1 参！ |
| **T3** | 按值 `Arena.view(n)` 双重分派 + ~64 B struct 拷贝 | `Node` 最宽变体（`N_FUNC`/`N_MCALL`）~56 B → `sizeof(NodeView) ≈ 64 B` 每调用拷一次 + `view()` 内 84 路分派 + 调用方再 84 路分派 | **不适用**（TIR/LIR 按指针 `match (&row->body)` = 0 字节拷贝！） | **影响 `NodeView`（W3）**——拖累 939 处热路径单 kind `== N_*` guard | 用指针 ADT `match (&row->body)`（已支持：[EmitWriters.h.ct:7609](../../selfhost/ct-ast/emit/EmitWriters.h.ct#L7609)、[StmtMatch.type.ct:1957](../../selfhost/ct-ast/grammar/StmtMatch.type.ct#L1957)！） |
| **T4** | 通用子节点遍历耦合 | AST：14 个通用 `a/b/c/d` 遍历器（[EmitWriters.h.ct:2227](../../selfhost/ct-ast/emit/EmitWriters.h.ct#L2227)、[Memory.type.ct:452](../../selfhost/ct-ast/semantics/Memory.type.ct#L452)、[TBuilder.type.ct:1503](../../selfhost/ct-ast/tir/TBuilder.type.ct#L1503)） | **否**（TIR/LIR 已把 `int *kids; int nkids;` 放变体字段之外！） | **是**（`a/b/c/d` 进 union 会打断全部 14 个通用遍历器） | TIR/LIR：`kids`/`nkids` 留公共头！AST：需 `Arena::children(n, out[4])` 辅助 |
| **T5** | 引导分阶滞后 | 新语法（LANG-79 E1/E3/A1）晋升进 `bootstrap/ct-ast/` 前不能用于 `selfhost/` | 一次性排序步骤 | 同 | 先落 LANG-79 + seed 刷新，再迁 selfhost |

### 3.2 非障碍（确认安全——常被误认为阻塞！）

| 被认为的阻塞 | 验证后的事实（file:line） |
| --- | --- |
| **D-045 / `module_check --externals` 头膨胀** | **对非 owning 载荷 ADT 不构成阻塞！** [DeclWriter.type.ct:816](../../selfhost/ct-ast/emit/DeclWriter.type.ct#L816) 先查 `adt_owns(...)` 再发 `_retain`/`_release`。载荷为 `int`/`long`/`const char *`/`int *`/普通 struct 的 ADT 发 **0 个额外 extern 函数**、0 次 retain/release（`bootstrap/ct-ast/{Arena,TModuleTypes}.h` 上验证）。只有 ADT 内嵌 owning `Vec<T>`/`String` 才触发 D-045 externals！ |
| **编译器容量上限（`MAX_ADT_VARIANTS`/`MAX_ADT_FIELDS`）** | **不阻塞！** [Symbols.type.ct:1092-1100,4280-4313](../../selfhost/ct-ast/symbols/Symbols.type.ct#L1092-L1100)：`MAX_ADTS (64)`、`MAX_ADT_VARIANTS (96)`、`MAX_ADT_FIELDS (8)` 是初始容量，动态增长到 `CAP_LIMIT = 65536`。 |
| **指针 ADT match 开销** | **零拷贝已可用！** [StmtMatch.type.ct:1957](../../selfhost/ct-ast/grammar/StmtMatch.type.ct#L1957) 对 `struct MyAdt *` 置 `is_ptr = 1`，[EmitWriters.h.ct:7609](../../selfhost/ct-ast/emit/EmitWriters.h.ct#L7609) 发 `struct MyAdt *_ct_match0 = (&s->body);`（8 字节指针，0 struct 拷贝！） |

### 3.3 纯政策/历史障碍（可由 USER 重裁）

1. **"D32"（[v0-PH-9 卡:61](../../docs/phases/v0-PH-9/card.md#L61)）**：源自 Phase 9，只为绕过 L2 的
   过时 `MAX_STRUCT` 上限（`typedef struct` 不计入 `MAX_STRUCT`）。它从来不是正式 `D-xxx` 决策，
   也从未覆盖绿地 TIR/LIR（而 [language-spec §4.75](../../docs/language-spec.md#475-发射器的判别式切片与自举不动点轮数v0-ph-88实现内部)
   本来承诺过 Typed IR 用 ADT！）。把 D32 正式改写为
   *"AST `Arena` 扁平布局在 `EmitWriters` 存活期间冻结；TIR/LIR 与非 arena 行明确放行内嵌载荷 ADT"*
   即可干净解除政策锁。
2. **程序化的 `p88`/`check-seed` 重 pin**：D-017 第 2 层已允许编译器内部 C 变化，只要用户语料
   golden（33/33）逐字节不变且 `check-seed` 两轮通过。只需保持一行一切片纪律。

## 4. 五条架构路径与中间形态评估

| 路径 | 描述 | `Lstmt`/`Node` `sizeof` | 拷贝与分派成本 | 写侧安全 | 读侧安全 | 爆炸半径 | 增量？ | 判定 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **Path 0** | 仅 Wave 0（LANG-79）+ Wave 1 小试点（`Warn`/`Lrawc`/`Lcleanup`/`Tcleanup`/`Tedge`/`CallTarget`/`LowerConfig`） | 248 B / 96 B（不变） | 不变 | 仅小行 | 仅小行 | 低（~6 切片） | 是 | 良好的**第一阶段**，但核心 IR 和类型 ~95% 仍扁平 |
| **Path 1** | 单体 `Arena.view(n) -> NodeView`（Claude W3 备选） | 96 B 存储 + **每调用 ~64 B 栈拷贝** | **高**：双重 84 路分派 + 每调用 64 B 拷贝 | **无**（995 处写仍裸 `.a/.b`） | 良（仅限 opt-in 调用方） | 中–高（4 域 7–8 个 M 切片） | 是 | **作为 84 变体单体 ROI 弱**——应由 Path 2 + 窄子集视图替代 |
| **Path 2（推荐）** | 混合：写一次的 TIR/LIR 用「公共头 + 内嵌载荷 ADT」+ AST `Node` 用类型化 tag enum | **`Lstmt`：248 B → 136 B（−45%）** 或 **96 B（−61%）**；`Node`：96 B | 零拷贝 `match (&s->body)` + 单次 `switch`（E2） | TIR/LIR + 小行**全保护** | TIR/LIR 全保护；AST 类型化 tag | **中**（每 TIR/LIR 行隔离在 2 个模块：构造器 7–45/行！） | **100% 增量**（每切片 1 行类型！） | **最优甜点** |
| **Path 3** | AST 拆类型化子 arena（`ExprPool`/`StmtPool`/`DeclPool`/`PatPool`）（rustc/zig 设计） | 每子池 ~40–56 B | 零拷贝 `match (&exprs[id])` | 全编译器**全保护** | 全编译器**全保护** | **极高**（4,969 处 Node 访问、182 构造器、`EmitWriters` 重写） | `EmitWriters` 存活期间难 | **正确的 v2.0 目标**，仅在 `EmitWriters` AST 体发射器退到 LIR 之后 |
| **Path 4** | 扁平 `struct Node` 直接改成 84 变体载荷 ADT（Claude 选项 B） | ~88 B | 零拷贝 `match (&node->body)` | 全，**但被 T1/T2/T4 挡死** | 全 | **极端**（4,969 处 + 75 跨趟写 + 14 遍历器 + 182 构造器） | 否（一刀切日） | **拒绝**——最大痛苦且不解决 84 kind 单体 |

## 5. 推荐中间形态（Path 2）的深设计

### 5.1 模式 A：「公共头 + 内嵌载荷 ADT + 大变体命名 struct」（TIR 与 LIR）

以 `struct Lstmt`（[LModuleTypes.type.ct:54-97](../../selfhost/ct-ast/lir/LModuleTypes.type.ct#L54-L97)，
现 248 B / 42 字段）为旗舰设计：

```ct
/* 大变体（>4 字段）带命名普通 struct——避开位置参数地狱（T2），
   并保持 0 extern / 0 retain-release（载荷只有非 owning 指针/int）！ */
pub struct LDeclData {
    int type;
    int init_expr;
    const char *name;
    const char *dims;
    const char *spelling;
    const char *attr;
    const char *count;
    const char *vptr;
    int vptr_loop;
    int zero_init;
    int retain_rhs;
    const char *retain_pfx;
}

pub struct LAssignData {
    int expr;
    int rhs;
    int aux;
    int retain_rhs;
    const char *retain_pfx;
    int sold_temp;
    const char *value_type;
    int brace;
}

pub enum LStmtBody {
    Decl(struct LDeclData d),
    Assign(struct LAssignData a),
    Expr(int expr),
    Drop(int expr, int type, int aux, int assignable),
    If(int cond, int then_blk, int else_blk),
    While(int cond, int body_blk),
    For(int init_stmt, int cond, int step, int body_blk),
    Jump(int aux, int target, int err_edge),
    Goto(const char *label),
    Label(const char *label),
    Block(int body_blk),
    Foreach(int expr, int body_blk, int target, int loop_k, const char *item_type, const char *fname),
    Empty(),
    /* ... 其余 LIR 语句变体 ... */
}

pub struct Lstmt {
    /* 公共头（~48 B）：变体不动它，统一 kids/cleanups 遍历保持完整！ */
    int id;
    int scope;
    int origin;
    struct Lspan span;
    int *kids;
    int nkids;
    int kcap;
    int *cleanups;
    int ncleanups;
    int ccap;
    /* 变体载荷（~88 B，非 owning -> 0 extern、0 retain/release）： */
    enum LStmtBody body;
}
```

**为什么此模式胜过所有替代**：
- **零拷贝匹配**：`LirPrint` 按指针 match——`match (&s->body) { .If(cond, tb, eb) => { ... }
  .Decl(d) => { ... d.spelling ... } }`——发 `struct lir_LStmtBody *_ct_match0 = (&s->body);`
  （8 字节指针，**0 字节拷贝**！）加单个 C `switch`（LANG-79 E2 落地后）！
- **零位置构造器之痛（解 T2）**：`LowerStmt` 写
  `struct LDeclData d = { 0 }; d.name = ...; d.spelling = ...; s->body = LStmtBody.Decl(d);`
  ——可读、命名字段、零初始化默认！
- **零变异之痛（避 T1）**：`Lstmt` 只在 `lir/` 写（31 处 `lmod_new_stmt`），`emit/` 只读
  （246 读、0 写），`LowerStmt` 填好 `d` 一次性提交 `s->body`；`LirPrint` 从不变异 `s`。
- **零 D-045/`module_check --externals` 影响**：载荷字段全是 `int`/`const char *`/普通 struct
  → `adt_owns == 0` → **0 个导出 retain/release 函数**！
- **大幅内存收益**：`sizeof(struct lir_Lstmt)` 立即 **248 B → 136 B（−45%）**；若 `LDeclData`
  放入索引侧池 `LModule.decl_metas[]`（`Decl(int decl_meta_id)`——最宽 union 臂 80 B → 40 B）
  则 **96 B（−61%）**！

### 5.2 增量迁移阶梯（按爆炸半径 × 价值排序）

每步至多触及 2 个相邻模块、可独立回退、用户 golden 100% 逐字节不变：

| 步 | 目标行 | 生产者 → 消费者 | 构造器 | 读引用 | 预期收益 |
| --- | --- | --- | ---: | ---: | --- |
| **M1**（Wave 1） | `CallTarget`（Texpr 内）、`Lrawc`、`Lcleanup`、`Tcleanup`、`Tedge`、`Warn`、`LowerConfig` | 各 1–2 模块 | ~15–25 | ~80 | selfhost 真载荷 ADT 起步（`payload_adt_enums: 0 → 7`）；删 `RT_*` ×3 副本 |
| **M2** | `Lblock.term`（`enum LBlockTerm`） | `lir` → `emit` | 8（`lmod_new_block`） | 29 处 `LT_*` | 首个核心 IR 字段 ADT；`Lblock` 120 B → ~96 B |
| **M3** | `Lstmt.body`（`enum LStmtBody`） | `lir` → `emit` | 31（`lmod_new_stmt`） | 246 | **头条收益**：`Lstmt` **248 B → 136 B（−45%）**；灭 `LS_*` ×4 文件 + 12 处合成 cast |
| **M4** | `Lexpr.body`（`enum LExprBody`） | `lir` → `emit` | 45（`lmod_new_expr`） | 321 | 灭 `LE_*` ×4 文件 + `LirPrint` 内 15 处合成 cast |
| **M5** | `Tstmt.body` + `Texpr.body` + `Tdecl.body` | `tir` → `lir` | 26+7+8 = 41 | 1,278 | 兑现 language-spec §4.75 Typed-IR ADT 承诺；删 `TK_*`/`TS_*`/`TD_*` 镜像 |
| **M6** | **AST `Node.kind` 类型化 enum**（E6a / LANG-15） | `ast` → 全部 | 182（机械化） | 939 处 `N_*` | **零布局改动（96 B）**删 **1,357 份 `#define N_*` 副本** + **29 处合成 `(NodeKind){ .tag = k }` cast**！ |
| **M7**（v2.0 闸门） | **退役 legacy `EmitWriters` AST 体发射器** → AST 拆类型化子 arena（`ExprPool`/`StmtPool`/`DeclPool`） | `grammar` → `semantics` → `tir` | 待 `EmitWriters` 退役后 | 从 4,969 降到 ~2,700 | 移除 emit/ 全部 61 处 AST 变异与 1,748 处 AST 读，解锁真 ADT AST |

### 5.3 那 `NodeView`（D-79 备选 W3）怎么办？

我们的测量建议**在投入 7–8 个 M 切片前重评 D-79 的备选 `NodeView`/W3**：
- **84 变体单体按值 `NodeView`**：每次读付 ~64 B 拷贝 + 双 84 路分派，写侧 **0 保护**
  （995 处写仍无类型），还给 939 处简单 `== N_*` guard 强加样板。
- **M7 之前对 AST `Node` 更好的中间态**：
  1. **类型化 `NodeKind` tag（M6）**——零运行时成本灭 29 处合成 cast + 1,357 份 `#define N_*` 副本；
  2. **类型化 `Arena` 构造器辅助**（`arena->make_bin(op, lhs, rhs)`、`arena->make_var(name)`、
     `arena->make_mcall(...)`）——把**写侧**集中保护（NodeView 保护不到的部分！）；
  3. **定向窄视图（仅 16–24 B、4–12 变体）**——如 `semantics/OwnershipPlanner` 的 `OwnExprView`、
     `semantics/Memory` 的 `LvalView`——只在消费者真正对小子集分派处使用，不做 84 变体单体。

## 6. 采纳现实上限

| 里程碑 | `payload_adt_enums` | 载荷变体 | `payload_match_arms` | `synthetic_match_cast` | `tag_define_copies` | `Lstmt` 尺寸 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| **今天（`d844ae0b0`）** | 0 | 0 | 0 | 63 | 2,156 | 248 B |
| **LANG-79 + M1（Wave 1 试点）后** | 7 | ~25 | ~55 | ~60 | ~2,100 | 248 B |
| **Path 2（M2–M6：TIR/LIR ADT + AST 类型化 tag）后** | **14–18** | **~170–200** | **~260–350** | **0** | **0** | **96–136 B** |
| **v2.0 M7（AST 发射器退役 → 子 arena）后** | 20+ | ~280+ | ~600+ | 0 | 0 | 96–136 B |

## 7. 给 USER 的明确建议集

1. **采纳 Path 2 作为正式架构决策（取代非正式的"D32"一揽子非目标）**：
   - 正式化 `D-xxx`：**(a)** AST `Node` 在 legacy `EmitWriters` 存活期间保持扁平存储
     （61 处原地写 + 1,748 处读）；**(b)** **明确授权 TIR/LIR 内嵌非 owning 载荷 ADT**
     （`CommonHeader + enum Body`，按指针零拷贝 `match (&row->body)`）；
     **(c)** 大变体（>4 字段）用 1 字段命名载荷 struct（`LStmtBody.Decl(struct LDeclData d)`）
     避开位置构造器摩擦。
2. **把 M2–M5（TIR/LIR 内嵌载荷 ADT，此前按"W4/Wave 2"缓行）提前到单体 `NodeView`（W3）之前**：
   - **理由**：TIR/LIR 100% 写一次（0 下游写）、零拷贝（`match (&s->body)`）、构造面小
     （TIR 41 / LIR 84 构造器）、`Lstmt` 立即 **−45%～−61% 内存（248 B → 96–136 B）**、
     读与写双侧类型安全——而 84 变体单体 `NodeView` 每调用 ~64 B 拷贝 + 双分派，只有残缺的读侧安全。
3. **用三项更便宜更安全的 AST 措施替换单体 84 变体 `NodeView`（W3）**：
   - **(i)** 类型化 `NodeKind` tag（E6a / LANG-15 → 零运行时成本删 1,357 份 `#define N_*` + 29 处合成 cast）；
   - **(ii)** top ~15 AST kind 的类型化 `Arena` builder 方法（保护写侧）；
   - **(iii)** 小域局部视图（4–12 变体、16–24 B），仅用于真正对紧凑子集分派的地方。
4. **把 AST 全量载荷 ADT 化（Path 3：`ExprPool`/`StmtPool`/`DeclPool`）严格闸在退役 legacy AST 体发射器
   （`EmitWriters.h.ct`）上**：
   - 退役 `EmitWriters` 的 AST 体路径移除 emit/ 全部 61 处 AST 变异与全部 AST 访问的 35%
     （1,748/4,969），把不可收拾的 4 趟可变图重写变成干净的 2 阶（`grammar` → `tir`）前端升级。
5. **保持 LANG-79 Wave 0 为前置——并给 E2（switch 发射）加一条小检查**：
   - 确保 `match_is_switchable` 明确处理**指针 ADT 主语**（`match (&s->body)` →
     `switch (_ct_match0->tag)`），让每个 Path-2 TIR/LIR 消费者自动同时获得
     零拷贝指针匹配与 C `switch` 跳转表发射！
