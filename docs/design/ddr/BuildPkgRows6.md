# DDR — Build/Pkg/Diag/Lex 行批 6

> S0.5-02 W1，17 项。

## ct_PkgShaNsRec

类型：ct_PkgShaNsRec
文件：selfhost/ct-ast/pkg/PkgStore.h.ct
分类：object
责任：PkgShaNsRec 是 selfhost/ct-ast/pkg/PkgStore.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 PkgShaNsRec 提供。
不变量：不持有状态；不复制 PkgShaNsRec 的字段；只做纯转发或名称锚点。
状态归属：PkgShaNsRec。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 PkgShaNsRec 注入；不反向拥有 Symbols/Arena。
对外接口：get。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：PkgShaNsRec 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgShaNsRec。
结构后果：保持 none。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ct_PkgShaNsRec -> ct_PkgShaNsRec。

## ct_PkgStoreNs

类型：ct_PkgStoreNs
文件：selfhost/ct-ast/pkg/PkgStore.h.ct
分类：object
责任：PkgStoreNs 是 selfhost/ct-ast/pkg/PkgStore.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 ct_PkgStoreNs 提供。
不变量：不持有状态；不复制 ct_PkgStoreNs 的字段；只做纯转发或名称锚点。
状态归属：ct_PkgStoreNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 ct_PkgStoreNs (shared-state.tsv:26 owner of g_pkg; storage is the `Pkg g_pkg` instance, not a PkgStore field) 注入；不反向拥有 Symbols/Arena。
对外接口：sha_sort; pkgo_copy_file; pkgo_copy_tree; pkgo_dir_digest; pkgo_ensure_dir; pkg_store_root; pkg_store_dir; pkg_store_pkgdir; pkg_mkdirs; pkg_identity_check; pkg_store_commit。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：PkgStoreNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PkgStoreNs (shared-state.tsv:26 owner of g_pkg; storage is the `Pkg g_pkg` instance, not a PkgStore field)。
结构后果：保持 none。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ct_PkgStoreNs -> ct_PkgStoreNs。

## ct_PkgStoreNsRec

类型：ct_PkgStoreNsRec
文件：selfhost/ct-ast/pkg/PkgStore.h.ct
分类：object
责任：PkgStoreNsRec 是 selfhost/ct-ast/pkg/PkgStore.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 PkgStoreNsRec 提供。
不变量：不持有状态；不复制 PkgStoreNsRec 的字段；只做纯转发或名称锚点。
状态归属：PkgStoreNsRec。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 PkgStoreNsRec 注入；不反向拥有 Symbols/Arena。
对外接口：get。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：PkgStoreNsRec 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgStoreNsRec。
结构后果：保持 none。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ct_PkgStoreNsRec -> ct_PkgStoreNsRec。

## ct_PkgTextBufNs

类型：ct_PkgTextBufNs
文件：selfhost/ct-ast/pkg/PkgText.h.ct
分类：object
责任：PkgTextBufNs 是 selfhost/ct-ast/pkg/PkgText.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 PkgTextBufNs 提供。
不变量：不持有状态；不复制 PkgTextBufNs 的字段；只做纯转发或名称锚点。
状态归属：PkgTextBufNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 PkgTextBufNs 注入；不反向拥有 Symbols/Arena。
对外接口：pkgo_text_begin; pkgo_text_cat; pkgo_text_quote; pkgo_text_dupn; pkgo_text_dup; pkgo_row; pkgo_text_fgets。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：PkgTextBufNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgTextBufNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ct_PkgTextBufNs -> ct_PkgTextBufNs。

## ct_PkgTextNs

类型：ct_PkgTextNs
文件：selfhost/ct-ast/pkg/PkgText.h.ct
分类：object
责任：PkgTextNs 是 selfhost/ct-ast/pkg/PkgText.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 PkgTextNs 提供。
不变量：不持有状态；不复制 PkgTextNs 的字段；只做纯转发或名称锚点。
状态归属：PkgTextNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 PkgTextNs 注入；不反向拥有 Symbols/Arena。
对外接口：pkgo_owned_alloc; pkgo_owned_grow; pkgo_owned_free; pkgo_text_grow; pkgo_append_words。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：PkgTextNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgTextNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ct_PkgTextNs -> ct_PkgTextNs。

## ct_RecBuffer

类型：ct_RecBuffer
文件：selfhost/ct-ast/pkg/PkgText.h.ct
分类：row
责任：RecBuffer 位于 selfhost/ct-ast/pkg/PkgText.h.ct；字段：struct PkgRec *buf, int cap, int n；实例方法 0、static 0。
不变量：3 个字段在 PkgStore 生命周期内一致；计数/容量成对；写者唯一。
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
C 名映射：ct_RecBuffer -> ct_RecBuffer。

## ct_StmtBuilder

类型：ct_StmtBuilder
文件：selfhost/ct-ast/tir/TBuilder.h.ct
分类：value
责任：StmtBuilder 位于 selfhost/ct-ast/tir/TBuilder.h.ct；字段：struct ct_TbState * st, struct ct_TypeBuilder * types, struct ct_ExprBuilder * exprs 等 4 字段；实例方法 11、static 0。
不变量：4 个字段在 StmtBuilder 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：StmtBuilder。
生命周期：随 StmtBuilder；会话/行按入口或池管理。
依赖及注入：由 StmtBuilder 注入；不反向拥有 Symbols/Arena。
对外接口：declare, attr_delete, stmt_decl, stmt_decls, stmt_defer, arm_bindings, stmt, stmt_if, stmt_for, stmt_loop, stmt_match_arm。
变化点：保持 value；写者收回 StmtBuilder；view 只读。
模式：value（子系统数据）。
为什么是它：StmtBuilder 的职责单一，放在 StmtBuilder 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StmtBuilder。
结构后果：字段保持：struct ct_TbState * st; struct ct_TypeBuilder * types; struct ct_ExprBuilder * exprs; struct ct_BlockBuilder * blocks。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ct_StmtBuilder -> ct_StmtBuilder。

## ct_TbState

类型：ct_TbState
文件：selfhost/ct-ast/tir/TBuilder.h.ct
分类：session
责任：TbState 位于 selfhost/ct-ast/tir/TBuilder.h.ct；字段：struct BuildContext *ctx, struct TModule *m, int unit 等 14 字段；实例方法 9、static 0。
不变量：14 个字段在 TbState 生命周期内一致；计数/容量成对；写者唯一。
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
C 名映射：ct_TbState -> ct_TbState。
