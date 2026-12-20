# selfhost 类型级 OO 审计（2026-12-09）

| 项 | 值 |
| --- | --- |
| 基线 | `0aff40a2d`（`ct v1.4.1`，2026-12-09） |
| 性质 | 只读审计 + 重构计划；不改源码、不 bump、不打 tag |
| 范围 | `selfhost/ct-ast/**/*.ct` 的**全部声明类型**，以及同模块内以该类型为 receiver/返回值的自由函数 |
| 输入 | `selfhost/types.tsv` 的 379 个类型 + `tools/p85_inventory.py` 的函数/impl 归属 |
| 关联 | [REF-3 OO 计划](../planning/ref3-oo-unitization.md)、[OO 评审](2026-12-07-oo-unit-decomposition-review.md)、[SH-137](../../issues/selfhost/sh137-oo-unitization.md) |
| 数据 | [类型表](2026-12-09-type-oo-audit.tsv) · [自由函数明细](2026-12-09-type-oo-free-functions.tsv) |

> **行号注记（v1-PH-5 S3，2026-12-09）**：本文的 Arena 行号是 `0aff40a2d`（v1.4.1）基线；
> S3 删除 `ArenaOps`、把 5 个入口改成 `impl Arena` 方法后，`Arena.h.ct` 行号已漂移，
> 相关引用改为纯文本，不再做行锚点。

## 0. 结论

**问题不只在 `Arena.h.ct`，而是类型级 API 的系统性残留。**

- `selfhost` 共 **379 个声明类型**：294 个纯数据 `row`、85 个行为类型（35 host、26 session、24 value）；
- 85 个行为类型中：
  - 55 个已对象化（有方法、无同模块自由实例/工厂）；
  - **17 个混合对象**（有方法，但仍有自由实例方法）；
  - **5 个过程式类型**（0 方法，全部行为挂在自由函数上）；
  - 8 个空行为类型（0 方法/0 同模块自由函数，需人工确认是否只是 hook/data）；
- 22 个行为类型存在**类型级自由函数或全局工厂**，合计 **406 个同模块自由实例函数**、**14 个全局工厂/单例入口**；
- 这不是 test 失败，而是“类型存在、行为不在类型上”的结构债；`REF-3` 的 unit 级 `free_fn_check`（1818 条 legacy）没有把它清零。

`Arena` 只是最小样本：`Arena` 有 `alloc` 一个方法，但 `arena_get` 是全局工厂，`arena_node`/`arena_nnode`/`arena_truncate`/`arena_alloc` 是自由实例函数，`arena_grow_nodes` 是 static helper。

## 1. 方法

- 类型清单取 `selfhost/types.tsv`（`module` / `type` / `kind`），覆盖 379 行；
- 方法数取 `p85_inventory` 的 `impl` 归属；
- 自由实例：同一模块内、第一个参数为 `struct <Type> *` 的顶层函数；
- 工厂/单例：同一模块内、返回 `<Type>`/`struct <Type> *` 且名字为 `*_new`/`*_get`/`*_create`/`*_from` 等模式的函数；
- 这是**静态启发式**：同模块限制避免把“对 Arena 节点做算法的外部函数”误算成 Arena 方法；纯 helper 仍可能被高估，具体逐条见 [自由函数明细](2026-12-09-type-oo-free-functions.tsv)。

## 2. 全类型分类

| 分类 | 数量 | 含义 |
| --- | ---: | --- |
| data-row | 294 | 纯数据/记录，按 `types.tsv` 不要求方法 |
| object | 55 | 有方法，且无同模块自由实例/工厂 |
| mixed-object | 17 | 有方法，但仍有自由实例/工厂 |
| procedural | 5 | 0 方法，行为全部在自由函数 |
| empty | 8 | 行为类型但 0 方法/0 自由函数，需人工确认 |

行为类型合计：**85**。  
本审计的重点是 22 个 `mixed-object` + `procedural`。

## 3. 类型级违规清单（22 个）

| 类型 | kind | 方法 | 自由实例 | 工厂 | 自由函数示例 | 工厂 |
| --- | --- | ---: | ---: | ---: | --- | --- |
| `grammar/ParseSupport` | host | 1 | 82 | 1 | `ps_builtin_map_used`, `ps_has_agginit`, `ps_has_stmt_expr`, `ps_lex` | `parse_support_get` |
| `grammar/Expr` | host | 12 | 66 | 1 | `expr_iter_push`, `expr_iter_pop`, `expr_borrow_root`, `bind_conv_struct_like` | `expr_get` |
| `lex/TokenStream` | session | 0 | 52 | 1 | `ts_next`, `ts_peek`, `ts_mark`, `ts_reset` | `token_stream` |
| `symbols/Symbols` | host | 0 | 39 | 1 | `sym_scope`, `sym_ctx`, `sym_types`, `sym_bares` | `symbols_new` |
| `diag/Diag` | host | 0 | 34 | 1 | `diag_grow_warns`, `diag_sem_error`, `diag_type_fail`, `diag_record_sig_warn` | `diag_session_new` |
| `emit/Emitter` | host | 11 | 33 | 0 | `adoption_default_only`, `emit_proto`, `emit_vtable_fwd`, `emit_struct_fwd` | - |
| `semantics/Memory` | host | 12 | 30 | 1 | `mem_own_reserve`, `mem_mark_owned`, `mem_expr_alloc`, `mem_ret_same_struct` | `memory_get` |
| `grammar/Stmt` | host | 12 | 18 | 1 | `autodrop_append`, `jump_push`, `jump_pop`, `range_bound` | `stmt_get` |
| `lex/Lexer` | host | 6 | 12 | 1 | `lex_view_ok`, `lex_tok_view`, `lex_suffix`, `lex_scan_digit` | `lexer_get` |
| `build/Module` | host | 10 | 11 | 1 | `module_slices_init`, `module_c_boundary_for`, `module_cycle_check`, `module_find_builtin` | `module_get` |
| `cli/Driver` | session | 4 | 8 | 0 | `cmd_precheck`, `cmd_build`, `cmd_check`, `cmd_parse_head` | - |
| `grammar/MapBuild` | session | 4 | 7 | 1 | `mapb_ensure_maps`, `mapb_ensure_binds`, `mapb_ensure_params`, `check_static_call` | `mapbuild_get` |
| `ast/Arena` | session | 1 | 6 | 1 | `arena_grow_nodes`, `arena_node`, `arena_nnode`, `arena_truncate` | `arena_get` |
| `symbols/AdtReg` | session | 10 | 3 | 0 | `adt_reg_ensure`, `adt_reg_ensure_variants`, `adt_reg_ensure_fields` | - |
| `build/Cache` | value | 6 | 0 | 1 | - | `cache_get` |
| `symbols/ImplReg` | session | 5 | 1 | 0 | `impl_reg_grow` | - |
| `emit/Init` | session | 9 | 0 | 1 | - | `init_get` |
| `symbols/InstReg` | session | 4 | 1 | 0 | `inst_reg_grow` | - |
| `grammar/Parser` | host | 13 | 0 | 1 | - | `parse_get` |
| `symbols/TmplReg` | session | 3 | 1 | 0 | `tmpl_reg_grow` | - |
| `semantics/ct_CheckOpts` | value | 0 | 1 | 0 | `ct_check_entry_reset` | - |
| `grammar/ct_PsSem` | host | 0 | 1 | 0 | `ps_bind_sem` | - |

> 406 是“同一模块内以类型为 receiver 的自由函数”计数；不表示每个都必须机械改成方法。  
> 完整逐函数清单见 [自由函数明细](2026-12-09-type-oo-free-functions.tsv)。

## 4. 全局工厂/单例

14 个行为类型仍由自由函数提供入口：

| 类型 | 入口 | 位置 |
| --- | --- | --- |
| `ast/Arena` | `arena_get` | `Arena.h.ct:294`（v1.4.1 基线行号） |
| `build/Cache` | `cache_get` | [Cache.h.ct:273](../../selfhost/ct-ast/build/Cache.type.ct#L273) |
| `diag/Diag` | `diag_session_new` | [Diag.h.ct:1225](../../selfhost/ct-ast/diag/Diag.h.ct#L1187) |
| `grammar/Expr` | `expr_get` | [Expr.h.ct:7613](../../selfhost/ct-ast/grammar/Expr.h.ct#L7613) |
| `emit/Init` | `init_get` | [Init.h.ct:430](../../selfhost/ct-ast/emit/Init.type.ct#L430) |
| `lex/Lexer` | `lexer_get` | [Lexer.h.ct:570](../../selfhost/ct-ast/lex/Lexer.type.ct#L570) |
| `grammar/MapBuild` | `mapbuild_get` | [MapBuild.h.ct:1195](../../selfhost/ct-ast/grammar/MapBuild.h.ct#L1195) |
| `semantics/Memory` | `memory_get` | [Memory.h.ct:592](../../selfhost/ct-ast/semantics/Memory.type.ct#L592) |
| `build/Module` | `module_get` | [Module.h.ct:1218](../../selfhost/ct-ast/build/Module.h.ct#L1218) |
| `grammar/ParseSupport` | `parse_support_get` | [ParseSupport.h.ct:947](../../selfhost/ct-ast/grammar/ParseSupport.h.ct#L947) |
| `grammar/Parser` | `parse_get` | [Parser.h.ct:6937](../../selfhost/ct-ast/grammar/Parser.h.ct#L6937) |
| `grammar/Stmt` | `stmt_get` → `Stmt::get`（REF-3b T2） | [Stmt.h.ct:4154](../../selfhost/ct-ast/grammar/Stmt.h.ct#L4154) |
| `symbols/Symbols` | `symbols_new` | [Symbols.h.ct:3916](../../selfhost/ct-ast/symbols/Symbols.type.ct#L3916) |
| `lex/TokenStream` | `token_stream` | [TokenStream.h.ct:86](../../selfhost/ct-ast/lex/TokenStream.type.ct#L86) |

这些不是普通 helper：

- `arena_get`、`cache_get`、`init_get`、`parse_get` 等是单例入口；
- `symbols_new`、`diag_session_new` 是会话/宿主构造；
- `token_stream` 按值返回，不是指针，也属于工厂；
- 其中一部分可以变成 `Type.get()` / `Type.new()` 静态方法，另一部分应由上层对象注入；不应继续暴露为全局自由函数。

## 5. 重点类型

### 5.1 Arena

- [Arena.h.ct:160](../../selfhost/ct-ast/ast/Arena.type.ct#L160) 的 `ArenaOps` 只有 `alloc`；
- `arena_get:294`（v1.4.1 基线行号） 是全局工厂；
- [arena_node:265](../../selfhost/ct-ast/ast/Arena.type.ct#L265)、`arena_nnode:284`、`arena_truncate:285`、`arena_alloc:286` 是自由实例函数；
- `arena_grow_nodes:194` 是 static helper。

目标是：

```ct
pub struct Arena { ... }
impl Arena {
    static Arena *get();
    Node *node(int i);
    int nnode();
    void truncate(int nnode);
    int alloc(int kind, int line);
}
```

- `node`/`nnode`/`truncate`/`alloc` 是实例方法；
- `get` 是 static 工厂；
- `grow` 保持 private static helper；
- `NodeRef.new` 属于 `NodeRef`，不要挂到 `Arena`。

### 5.2 TokenStream（0 方法 / 52 自由）

[TokenStream.h.ct:74](../../selfhost/ct-ast/lex/TokenStream.type.ct#L74) 的 `TokenStream` 拥有明确状态：

```ct
pub struct TokenStream {
    struct Lexer *lex;
    int marked;
    struct ct_TsSnap snap;
    char *cbuf;
    int cbufcap;
}
```

但 0 个方法，全部行为都是 `ts_*` 自由函数：

- 游标：`ts_next:110`、`ts_peek:115`、`ts_mark:121`、`ts_reset:147`、`ts_expect:188`、`ts_span:205`；
- 位置/文本：`ts_line`、`ts_col`、`ts_trunc`、`ts_toknum`、`ts_tokfloat`、`ts_tokovf`、`ts_tokstart`、`ts_lstart`、`ts_bol`、`ts_cur_line`、`ts_src`、`ts_srclen`、`ts_pos`、`ts_text_ptr/len`、`ts_suffix_ptr/len`；
- 修改：`ts_clear_trunc`、`ts_set_tok`、`ts_set_pos`、`ts_set_line`、`ts_set_bol`；
- 拷贝/转换：`ts_tokstr`、`ts_tok_prefix`、`ts_tok_copy`、`ts_tok_cstr`、`ts_tok_first`。

工厂是自由函数：

```ct
pub struct TokenStream token_stream(struct Lexer *l)   // :85
```

这是比 Arena 更典型的过程式类型。文件头还写着“Free functions, one value type”作为理由，但这个理由不成立：**值类型也可以有 inherent 方法；方法不需要 vtable，也不需要让类型变成引用对象。**

更具体的问题是 `ts_tok_cstr`：

- 在 [:402](../../selfhost/ct-ast/lex/TokenStream.type.ct#L402) 用 `realloc` 维护 `ts->cbuf`；
- `TokenStream` 按值复制（`token_stream` 返回值、赋值给 `wire.stream`）；
- 没有 `release`/析构入口，也没有复制时转移/清空 `cbuf` 的规则；
- 结果是：`cbuf` 的生命周期和所有权不在类型契约里，复制后可能指向同一块内存，丢弃时没有释放。

目标应是：

```ct
pub struct TokenStream { ... }

impl TokenStream {
    static TokenStream new(struct Lexer *l);   // 或保留值工厂但放进静态方法
    void next();
    int peek();
    void mark();
    int reset();
    int expect(int kind, const char *text);
    Span span();
    int line();
    int col();
    int toknum();
    /* ... 其余 ts_* */
    const char *tok_cstr();   // 明确 cbuf 所有权/释放
    void release();           // 释放 cbuf
}
```

- `ts_next`/`ts_peek`/`mark`/`reset`/`expect` 是实例方法；
- `ts_tok_cstr` 返回内部缓冲区，必须同时定义 `release` 或改成返回调用方拥有的 `String`/`Str`；
- `token_stream` 改为 `TokenStream.new`，不再全局工厂；
- 该类型是内部 session，不涉及 C ABI；改方法不影响 ABI。

### 5.3 Symbols（0 / 39）

[Symbols.h.ct](../../selfhost/ct-ast/symbols/Symbols.type.ct) 的多个表对象已经存在，但 `sym_scope`/`sym_ctx`/`sym_types`/`sym_bares`/`sym_aliases`/`sym_adt`/`sym_fns` 等 39 个自由函数仍是宿主 API；`symbols_new` 是全局工厂。  
这不是“表对象不存在”，而是**facade 行为没回到 `Symbols` 对象**。

### 5.4 Diag（0 / 34）

[Diag.h.ct:1225](../../selfhost/ct-ast/diag/Diag.h.ct#L1187) 的 `diag_session_new` 是工厂；`diag_sem_error`/`diag_type_fail`/`diag_record_*`/`diag_put_json` 是自由函数。应把诊断会话作为对象，工厂静态化/注入。

### 5.5 ParseSupport（1 / 82）

[ParseSupport.h.ct:947](../../selfhost/ct-ast/grammar/ParseSupport.h.ct#L947) 的 `parse_support_get` 是工厂；`ps_*` 82 个自由函数覆盖 accessor、hook、node 创建、表查询。  
这里要区分“支持对象的方法”和“纯函数”：
- `ps_set_*`/`ps_*` 状态读写 → 方法；
- `ps_new_node` 等对 parser 上下文的操作 → 方法或注入的协作者；
- 纯表查询可保留自由函数，但要标 `ct-free: pure`。

### 5.6 Expr（12 / 66）

[Expr.h.ct:7613](../../selfhost/ct-ast/grammar/Expr.h.ct#L7613) `expr_get` 是工厂；`expr_iter_*`、`bind_conv_*`、`closure_*` 等自由函数中：
- `expr_iter_push/pop`、`expr_borrow_root` 是 Expr 状态操作 → 方法；
- `bind_conv_*` 是类型转换/绑定工具，可能属于 `ExprTypes`/`Binding` 子对象；
- 纯类型文本函数可保留，但要明确不属于实例 API。

### 5.7 Emitter（11 / 33）

[Emitter.h.ct](../../selfhost/ct-ast/emit/Emitter.h.ct) 的 `emit_proto`/`write_abi_*`/`write_header`/`writers_init`/`own_host_init` 等：
- `write_abi_*` 是 C ABI/导出面，允许 `ffi` 例外；
- `emit_*` 应回到 writer 子对象/`WriterContext`；
- `own_host_init` 是单例初始化，应该由 host 工厂/初始化方法承担；
- 不能把 C ABI 薄壳当成所有自由函数的理由。

### 5.8 其余重点

- `Memory` 12/30：`mem_*` 的 getter/setter 大多是 Memory 状态，`memory_get` 是工厂；
- `Stmt` 12/18：`autodrop_*`、`jump_*`、`pm_*` 应归 `Stmt`/`StmtMatch` 子对象；
- `Lexer` 6/12：`lex_*` 是实例行为，`lexer_get` 是工厂；
- `Module` 10/11：`module_*` 是 loader/输出对象行为，`module_get` 是工厂；
- `Driver` 4/8：`cmd_*` 是命令对象/处理器，不是全局命令表；
- `MapBuild` 4/7：`mapb_*` 是 MapBuild 状态方法；
- `AdtReg`/`ImplReg`/`InstReg`/`TmplReg`：`*_grow` 应是容器对象方法；
- `Cache`/`Init`/`Parser`：方法已存在，但入口仍是 `cache_get`/`init_get`/`parse_get` 全局工厂；
- `AliasExport` 通过 `sym_aliases` 暴露，实际是 Symbols 的 accessor，不是独立工厂。

### 5.9 空行为类型

`grammar/ct_StmtAgg`, `grammar/ct_ParseTrait`, `grammar/ct_PsLeakHooks`, `grammar/ct_PsMemProbe`, `grammar/ct_PsOwnHooks`, `grammar/ct_PsTyExtra`, `grammar/ct_PsTyHooks`, `semantics/ct_CheckPoint`

这些类型在 `types.tsv` 中是 host/value，但 0 方法、0 同模块自由函数。它们可能是 hook/句柄/数据记录，应人工确认：要么改为 `row`，要么补对象方法，不能继续留在“行为类型”分类里。

## 6. 重构计划（REF-3b / T0–T4）

> 性质和 REF-3 相同：结构重构，不改用户语法/C ABI/诊断；不按行数切文件。

### T0 类型级基线（1–2 天）

- 冻结本报告的 379 行类型表 + 22 个候选；
- 扩展 `free_fn_check`：按 `(module,type)` 统计自由函数，新增 `type-level` 模式；
- 新增负例：给 `Arena` 增加一个 `arena_foo` 自由实例函数 → 红；
- 不修改源码。

### T1 低风险对象（5–7 天）

顺序：

1. `Arena`（6 自由 + `arena_get`）；
2. `TokenStream`（52 + 工厂）；
3. `Diag`（34 + 工厂）；
4. `Cache`/`Init`（工厂 + 现有方法）；
5. `AdtReg`/`ImplReg`/`InstReg`/`TmplReg`（`*_grow`）；
6. `ct_CheckOpts`/`ct_PsSem`（单函数 accessor）。

验收：

- 目标类型 0 个同模块自由实例/工厂，除注释明确的 `ct-free: ffi/entry`；
- `Arena` 的 `arena_*` 全部变方法/static method；
- 生成 C 不变或只差声明位置；seed 两轮、check-ast 绿。

### T2 核心对象（10–15 天）

顺序：

1. `Memory`（30）；
2. `Lexer`（12）；
3. `Stmt`（18）；
4. `MapBuild`（7）；
5. `Module`（11）；
6. `Driver`（8）。

验收：

- 每个对象有明确状态/不变量；
- 工厂变 `Type.new/get` 或由上层注入；
- `cmd_*` 归命令对象；
- C ABI/entry 例外有 `ct-free` 标签。

### T3 解析/发射大对象（15–20 天）

顺序：

1. `ParseSupport`（82）先拆 `SupportState` + `SupportTables` + `SupportHooks`；
2. `Expr`（66）拆 atom/postfix/call/binding；
3. `Parser` 只差 `parse_get` 工厂；
4. `Emitter`（33）按 writer 分类，C ABI 保留薄壳。

这是高风险批次：

- 先做子对象接口，不按方法逐条搬；
- 递归簇用 `ParseEnv`/`WriterContext`；
- 每片独立回滚。

### T4 收口门禁（3–5 天）

- `free_fn_check --type-level` 基线只缩不涨；
- `types.tsv` 每个行为类型有方法/明确 row 理由；
- `Arena`/`TokenStream`/`Diag`/`Symbols`/`ParseSupport` 五项样板通过；
- 全量 `check-all`/seed/goldens/诊断逐字；
- 不开新 phase、不 bump、不打 tag。

## 7. 不做什么

- 不把纯函数/纯表强行变成方法；pure helper 可保留，但要标 `ct-free: pure`；
- 不把 C ABI/entry/ffi 薄壳误判为对象方法；
- 不按 406 条自由函数逐条机械改，按对象边界和状态所有权；
- 不为了“0 自由函数”把数据 row 类型变成假对象；
- 不把 `Type.get()` 全部做成新的全局单例；能注入的协作者优先注入。

## 8. 一句话

**类型已经存在，但 22 个行为类型仍把工厂/实例行为挂在自由函数上；`Arena` 只是其中最清楚的一个。下一步应先做类型级基线，再按 Arena/TokenStream/Diag → Memory/Lexer/Stmt → ParseSupport/Expr/Emitter 三段对象化，最后用类型级 free-function ratchet 锁住回归。**

## 9. T4 复测（2026-12-09，REF-3b 收口）

基线 `d26996fa8`（v1.5.0，T2 后）→ T4 HEAD。门禁与计数：

| 项 | T2 后 | T4 后 |
| --- | ---: | ---: |
| `type_level_check` 行为类型 | 85 | **79**（6 个纯数据 hook/输出记录转 `row`） |
| 被 pin 的行为类型 | 16 | **0**（baseline 只剩头） |
| 类型级例外 | 0 | **10**（9 个 Symbols 表访问器 + `symbols_new`，D-045 facade） |
| 同模块自由实例 | 406（审计基线） | **0** |
| 全局工厂/单例入口 | 14 | **0**（行为类型上） |
| `free_fn_check` legacy（untagged） | 1818（基线） | **1425** |

22 个候选的最终形态：

| 阶段 | 类型 |
| --- | --- |
| T1 | `Arena`、`TokenStream`、`Diag`、`Cache`、`Init`、`AdtReg`、`ImplReg`、`InstReg`、`TmplReg` |
| T2 | `Memory`、`Lexer`、`Stmt`（除 `map_fold_num`）、`MapBuild`、`Module`、`Driver` |
| T3 | `ParseSupport`、`Expr`、`Parser`、`Emitter` |
| T4 | `Symbols`、`Stmt/map_fold_num`、`ct_CheckOpts`、`ct_PsSem` |

T4 的递归处置（Ct 无方法前向声明，固有方法不能自递归）：

| 函数 | 处置 |
| --- | --- |
| `opaque_value_type`、`ps_str_escape_class(_at)`、`ps_iface_src_local` | 进 `SupportOps` trait，借 trait 原型递归 |
| `closure_walk(_shadow/_mutate)` | 显式 `Vec<int>` 栈，保持 a→b→c→d→next 的 DFS 顺序 |
| `impl_match` | 进 `ImplReg` 的 `ImplOps` trait |
| `map_fold_num` | 进子对象 `ct_StmtSwitch` 的 `StmtSwitch` trait（`Stmt` 自身仍是 12 个 trait 方法） |

`Symbols` 的 26 个 unit-local 转发入口在 T4 审计中确认无消费者后删除
（24 个 `sym_*` 窄入口 + `sym_host_free` / `sym_free_registries`）；3 个共享
行读取 helper 移到它们读的表（`FnRegistry` / `ParseCtx` / `AdtTable`），
`impl_match` 移到 `ImplReg`。`symbols_new` 与 9 个表访问器保留为 D-045 的
十个 facade（见 `tools/gates/type-level-exceptions.tsv` 的理由）。

**复测结论：85 个行为类型全部有对象 API（79 个行为类型 0 自由实例/工厂 +
6 个纯数据 `row`）；22 个候选清零；类型级基线清空。**
