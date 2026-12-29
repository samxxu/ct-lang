# DDR — Build/Pkg/Diag/Lex 行批 6

> S0.5-02 W1，17 项。

## PkgShaNsRec

类型：PkgShaNsRec
文件：selfhost/ct-ast/pkg/PkgStore.type.ct
分类：namespace
责任：PkgShaNsRec 是 selfhost/ct-ast/pkg/PkgStore.type.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：进程期唯一实例由既有 `PkgShaNsRec::get()` 内 function-local `static struct PkgShaNsRec pkg_sha_ns_rec_session` 持有（SH-209 DG-09 阶段 II），无文件作用域持有槽；类型仍 0 字段。
依赖及注入：由 PkgShaNsRec 注入；不反向拥有 Symbols/Arena。
对外接口：get。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：PkgShaNsRec 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgShaNsRec。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：PkgShaNsRec -> PkgShaNsRec。

## PkgStoreNs

类型：PkgStoreNs
文件：selfhost/ct-ast/pkg/PkgStore.type.ct
分类：namespace
责任：PkgStoreNs 是 selfhost/ct-ast/pkg/PkgStore.type.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 PkgStoreNs 注入；不反向拥有 Symbols/Arena。
对外接口：sha_sort; pkgo_copy_file; pkgo_copy_tree; pkgo_dir_digest; pkgo_ensure_dir; pkg_store_root; pkg_store_dir; pkg_store_pkgdir; pkg_mkdirs; pkg_identity_check; pkg_store_commit。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：PkgStoreNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgStoreNs。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：PkgStoreNs -> PkgStoreNs。

## PkgStoreNsRec

类型：PkgStoreNsRec
文件：selfhost/ct-ast/pkg/PkgStore.type.ct
分类：namespace
责任：PkgStoreNsRec 是 selfhost/ct-ast/pkg/PkgStore.type.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：进程期唯一实例由既有 `PkgStoreNsRec::get()` 内 function-local `static struct PkgStoreNsRec pkg_store_ns_rec_session` 持有（SH-209 DG-09 阶段 II），无文件作用域持有槽；类型仍 0 字段。
依赖及注入：由 PkgStoreNsRec 注入；不反向拥有 Symbols/Arena。
对外接口：get; pkgo_copy_tree_done。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：PkgStoreNsRec 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgStoreNsRec。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：PkgStoreNsRec -> PkgStoreNsRec。

## PkgTextBufNs

类型：PkgTextBufNs
文件：selfhost/ct-ast/pkg/PkgText.h.ct
分类：namespace
责任：PkgTextBufNs 是 selfhost/ct-ast/pkg/PkgText.h.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 PkgTextBufNs 注入；不反向拥有 Symbols/Arena。
对外接口：pkgo_text_begin; pkgo_text_cat; pkgo_text_quote; pkgo_text_dupn; pkgo_text_dup; pkgo_row; pkgo_text_fgets。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：PkgTextBufNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgTextBufNs。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：PkgTextBufNs -> PkgTextBufNs。

## PkgTextNs

类型：PkgTextNs
文件：selfhost/ct-ast/pkg/PkgText.h.ct
分类：namespace
责任：PkgTextNs 是 selfhost/ct-ast/pkg/PkgText.h.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 PkgTextNs 注入；不反向拥有 Symbols/Arena。
对外接口：pkgo_owned_alloc; pkgo_owned_grow; pkgo_owned_free; pkgo_text_grow; pkgo_append_words。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：PkgTextNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgTextNs。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：PkgTextNs -> PkgTextNs。

## RecBuffer

类型：RecBuffer
文件：selfhost/ct-ast/pkg/PkgText.h.ct
分类：row
责任：RecBuffer 位于 selfhost/ct-ast/pkg/PkgText.h.ct；字段：struct PkgRec *buf, int cap, int n。
不变量：3 个字段由 PkgStore 方法写；外部只读，计数与容量成对。
状态归属：PkgStore。
生命周期：随 PkgStore；会话/行按入口或池管理。
依赖及注入：由 PkgStore 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问。
变化点：保持 row；写者收回 PkgStore；view 只读。
模式：row（子系统数据）。
为什么是它：RecBuffer 的职责单一，放在 PkgStore 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgStore。
结构后果：字段保持：struct PkgRec *buf; int cap; int n。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：RecBuffer -> RecBuffer。

## StmtBuilder

类型：StmtBuilder
文件：selfhost/ct-ast/tir/TBuilder.type.ct
分类：value
责任：StmtBuilder 位于 selfhost/ct-ast/tir/TBuilder.type.ct；字段：struct TbState * st, struct TypeBuilder * types, struct ExprBuilder * exprs 等 4 字段。
不变量：4 个字段由 StmtBuilder 方法写；外部只读。
状态归属：StmtBuilder。
生命周期：随 StmtBuilder；会话/行按入口或池管理。
依赖及注入：由 StmtBuilder 注入；不反向拥有 Symbols/Arena。
对外接口：declare, attr_delete, stmt_decl, stmt_decls, stmt_defer, arm_bindings, stmt, stmt_if, stmt_for, stmt_loop, stmt_match_arm。
变化点：保持 value；写者收回 StmtBuilder；view 只读。
模式：value（子系统数据）。
为什么是它：StmtBuilder 的职责单一，放在 StmtBuilder 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StmtBuilder。
结构后果：字段保持：struct TbState * st; struct TypeBuilder * types; struct ExprBuilder * exprs; struct BlockBuilder * blocks。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：StmtBuilder -> StmtBuilder。

## TbState

类型：TbState
文件：selfhost/ct-ast/tir/TBuilder.type.ct
分类：session
责任：TbState 位于 selfhost/ct-ast/tir/TBuilder.type.ct；字段：struct BuildContext *ctx, struct TModule *m, int unit 等 14 字段。
不变量：14 个字段由 TbState 方法写；外部只读，计数与容量成对。
状态归属：TbState。
生命周期：随 TbState；会话/行按入口或池管理。
依赖及注入：由 TbState 注入；不反向拥有 Symbols/Arena。
对外接口：reserve, line, col, find_decl, find_unit, find_inst, push_scope, pop_scope, find_var。
变化点：保持 session；写者收回 TbState；view 只读。
模式：session（子系统数据）。
为什么是它：TbState 的职责单一，放在 TbState 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TbState。
结构后果：字段保持：struct BuildContext *ctx; struct TModule *m; int unit; int file; int scope; int func_decl; int self_type; int in_template; int ret_type; int mod_unit; int *stack; int nstack; int stackcap; int failed。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：TbState -> TbState。


## SH-209 DG-09 阶段 II 第二十七片（`PkgShaNsRec` 的持有槽）

- 迁移前：`static struct PkgShaNsRec g_ct_PkgShaNsRec;`（`PkgStore.type.ct` 原 L449，D-117 (b)
  文件作用域值定义）是唯一实例，`PkgShaNsRec::get()` 返回其地址；文件内仅两处引用。
- 迁移后：该文件作用域定义删除；同一进程期实例由既有 `PkgShaNsRec::get()` 内
  function-local `static struct PkgShaNsRec pkg_sha_ns_rec_session;` 持有并返回。函数作用域
  按 D-117 口径不计入 (a)/(b)，不新增文件作用域持有槽。`get()` 名/签名/可见性
  （`pub static struct PkgShaNsRec *`）与同单元 `PkgShaNs::sha_collect` 的调用面不变。
- 不变：`PkgShaNsRec` 的 7 个类型布局、0 字段、`use ct_PkgShaNsRecOps;`、
  `impl PkgShaNsRec` 的既有 static inline `ror32` 与 `get()`、`impl ct_PkgShaNsRecOps for
  PkgShaNsRec` 的唯一实例方法 `sha_collect_rec` 与 trait 原型。未新增 get()/类型/字段/方法/
  `char *`/goto，无 D-116 形态，未改 `--emit-c` 产物集/ABI。
- 范围外保留：同文件另一条 (b) `g_ct_PkgStoreNsRec`（原 L611，下一片）、两条 const 表
  `g_hexd`/`g_sha_k` 与 `g_pkg`/`g_pat` 未动。
- `PkgShaNsRec` 带一个 trait impl：`ct_PkgShaNsRecOps` 的 vptr 初始化器进入 `get()` 内
  function-local static，走既有 `emit_vptr_stmts` 路径（同 `EmitBoundary.c` 的 `entry`、
  `StmtMatch.c` 的 `match_host`、第十二至二十五片）。
- 验证：`tools/pkgsha_state_check.py`（27 例自测）+ `test/ast/p209_pkgsha_state.sh`；
  `--class a` 0、`--class b` **105 → 104**、`--register` rows=104 scan=104 diff=0、
  `ns_stateful_types` 15 不变；seed 两段自举重签并 `check-seed` 两轮逐字节；行为夹具
  `pkg31_sha_collect_store`、`pkg31_deep_path`、`pkg32_long_dep`、`pkg33_long_store`、
  `p192_ct_ror`、`p209_free_ladder_sha`、`test/pkg/run.sh`。

## SH-209 DG-09 阶段 II 第二十八片（`PkgStoreNsRec` 的持有槽）

- 迁移前：`static struct PkgStoreNsRec g_ct_PkgStoreNsRec;`（`PkgStore.type.ct` 原 L610，D-117 (b)
  文件作用域值定义）是唯一实例，`PkgStoreNsRec::get()` 返回其地址；文件内仅两处引用。
- 迁移后：该文件作用域定义删除；同一进程期实例由既有 `PkgStoreNsRec::get()` 内
  function-local `static struct PkgStoreNsRec pkg_store_ns_rec_session;` 持有并返回。函数作用域
  按 D-117 口径不计入 (a)/(b)，不新增文件作用域持有槽。`get()` 名/签名/可见性
  （`pub static struct PkgStoreNsRec *`）与同单元 `PkgStoreNs::pkgo_copy_tree` 的调用面不变。
- 不变：`PkgStoreNsRec` 的 7 个类型布局、0 字段、`use ct_PkgStoreNsRecOps;`、
  `impl PkgStoreNsRec` 的既有 static helper `pkgo_copy_tree_done` 与 `get()`、
  `impl ct_PkgStoreNsRecOps for PkgStoreNsRec` 的唯一实例方法 `pkgo_copy_tree_rec` 与 trait
  原型。未新增 get()/类型/字段/方法/`char *`/goto，无 D-116 形态，未改 `--emit-c` 产物集/ABI。
- 范围外保留：上一片 `PkgShaNsRec` 的 function-local 持有槽、两条 const 表
  `g_hexd`/`g_sha_k` 与 `g_pkg`/`g_pat` 未动。本单元迁移后没有可变文件作用域数据定义。
- `PkgStoreNsRec` 带一个 trait impl：`ct_PkgStoreNsRecOps` 的 vptr 初始化器进入 `get()` 内
  function-local static，走既有 `emit_vptr_stmts` 路径（同 `EmitBoundary.c` 的 `entry`、
  `StmtMatch.c` 的 `match_host`、第十二至二十七片）。
- 验证：`tools/pkgstorenrec_state_check.py`（28 例自测）+ `test/ast/p209_pkgstorenrec_state.sh`；
  `--class a` 0、`--class b` **103 → 102**、`--register` rows=102 scan=102 diff=0、
  `ns_stateful_types` 15 不变；seed 两段自举重签并 `check-seed` 两轮逐字节；行为夹具
  `pkg31_sha_collect_store`、`pkg31_deep_path`、`pkg32_long_dep`、`pkg33_long_store`、
  `pkg17_thirdparty`、`pkg18_index_refresh`、`test/pkg/run.sh`。
