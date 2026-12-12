# DDR — TModule（S0.5-02 W1）

## TModule

类型：TModule
文件：selfhost/ct-ast/tir/TModule.h.ct, selfhost/ct-ast/tir/TModuleTypes.h.ct
分类：object
责任：TModule 位于 selfhost/ct-ast/tir/TModule.h.ct,selfhost/ct-ast/tir/TModuleTypes.h.ct；字段：struct TirPools pools, struct TirBody body, struct TirAdt adt 等 6 字段；实例方法 44、static 5。
不变量：6 个字段在 TModule 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：TModule。
生命周期：get() 返回 &g_tir；进程内初始化一次，跨编译单元复用；dispose 归 S1 迁移完成后按调用方决定，不新增 singleton。
依赖及注入：Arena、Symbols、Diagnostics 由调用方持有并注入；TModule 不反向拥有这些宿主；graph 使用 TGraph，不复制其节点/边。
对外接口：tir_type_intern, tmod_add_root, adt_view, adt_view_add_field, adt_view_add_variant, body_view, tmod_cspell, tmod_decl_add_param, tmod_decl_add_trait, tmod_expr_add_kid, tmod_file, files_view …。
变化点：六区段字段布局、view 的 const 性、graph_has_cycle 收回、724 个 ct_Tmod* 引用迁移。
模式：Host/Object + companion views；宿主持有数据，view 是只读投影，写者收回宿主。
为什么是它：TIR 需要单一所有者来保证 id 稳定和跨阶段一致；分散 facade 会造成写穿与生命周期漂移。
为什么不是更简单写法：散落的 ct_Tmod* 自由函数无法表达“同一宿主”的所有权，也无法在类型系统外阻止写穿。
为什么不是别的模式：singleton 只允许 get() 的存储，不给每个 facade 复制状态；DTO 化会丢失 id 稳定与共享图。
结构后果：字段保持：struct TirPools pools; struct TirBody body; struct TirAdt adt; struct TirFiles files; struct TGraph graph; struct TirStats stats。
测试策略：check-ast 0 failed；check-oo-view 六个 const view、view_writes=0；graph_has_cycle 用例；S1 结束时 724 引用全迁、goldens/seed 不变。
C 名映射：TModule -> TModule。

## TGraph

类型：TGraph
文件：selfhost/ct-ast/tir/TGraph.h.ct
分类：row
责任：TGraph 位于 selfhost/ct-ast/tir/TGraph.h.ct；字段：struct ct_tnode *nodes, int nnodes, int ncap 等 6 字段；实例方法 5、static 1。
不变量：6 个字段在 TModule 生命周期内一致；计数/容量成对；写者唯一。
状态归属：TModule。
生命周期：随 TModule 初始化；dispose 由 TModule 迁移后的生命周期统一调用。
依赖及注入：由 TModule 注入；不持有 Arena/Symbols，不反向拥有宿主。
对外接口：reset, dispose, node, edge, has_cycle。
变化点：view 化后只读；has_cycle 收回 TModule；builtin_live 保留 static。
模式：row + host-owned graph；行容器只管节点/边，不做图算法以外的对象化。
为什么是它：图是 TModule 的一个区段，行容器 + has_cycle 足够，不需要独立 host。
为什么不是更简单写法：把节点/边放进 TModule 平铺会让 TModule 字段爆炸，也无法单独 dispose。
为什么不是别的模式：不做 singleton，因为 builtin_live 是栈局部；不做 DAO，因为 has_cycle 需要实例字段。
结构后果：字段保持：struct ct_tnode *nodes; int nnodes; int ncap; struct ct_tedge *edges; int nedges; int ecap。
测试策略：has_cycle 图用例；check-ast 0 failed；view 只读；builtin_live 负例。
C 名映射：TGraph -> TGraph。

## TirPools

类型：TirPools
文件：selfhost/ct-ast/tir/TModuleTypes.h.ct
分类：row
责任：TirPools 位于 selfhost/ct-ast/tir/TModuleTypes.h.ct；字段：struct ct_tunit *units, int nunits, int ucap 等 15 字段；实例方法 0、static 0。
不变量：15 个字段在 TModule 生命周期内一致；计数/容量成对；写者唯一。
状态归属：TModule。
生命周期：随 TModule 创建/释放；不单独 free。
依赖及注入：由 TModule 持有；分配经 Arena/TModule 方法，不直接调用分配器。
对外接口：直接字段访问。
变化点：141 写穿归零后，池字段只由 TModule 写。
模式：row（纯数据区段），不是独立对象。
为什么是它：五个池共享同一生命周期与 id 空间，集中为一个 record 便于 view。
为什么不是更简单写法：把五个池拆成五个 host 会制造五份所有权和五套释放逻辑。
为什么不是别的模式：不做 singleton；不复制池到 companion。
结构后果：字段保持：struct ct_tunit *units; int nunits; int ucap; struct ct_tdecl *decls; int ndecls; int dcap; struct ct_ttype *types; int ntypes; int tcap; struct ct_texpr *exprs; int nexprs; int ecap; struct ct_tstmt *stmts; int nstmts; int scap。
测试策略：TModule pools_view const；池增长/边界用例；check-ast。
C 名映射：TirPools -> TirPools。

## TirBody

类型：TirBody
文件：selfhost/ct-ast/tir/TModuleTypes.h.ct
分类：row
责任：TirBody 位于 selfhost/ct-ast/tir/TModuleTypes.h.ct；字段：struct ct_tscope *scopes, int nscopes, int sccap 等 15 字段；实例方法 0、static 0。
不变量：15 个字段在 TModule 生命周期内一致；计数/容量成对；写者唯一。
状态归属：TModule。
生命周期：随 TModule；不单独释放。
依赖及注入：由 TModule 注入；写者为 TModule 的 body_view 之外的 tmod_* 方法。
对外接口：直接字段访问。
变化点：写穿归零；view const。
模式：row。
为什么是它：五个体池共享 TIR 生命周期，集中为 record。
为什么不是更简单写法：拆成五个对象会重复 owner 与释放。
为什么不是别的模式：不做 singleton、不做 DAO。
结构后果：字段保持：struct ct_tscope *scopes; int nscopes; int sccap; struct ct_tvar *vars; int nvars; int vcap; struct ct_tcleanup *cleanups; int ncleanups; int ccap; struct ct_tinst *insts; int ninsts; int icap; struct ct_tmember *members; int nmembers; int mcap。
测试策略：body_view const；scope/cleanup 用例；check-ast。
C 名映射：TirBody -> TirBody。

## TirAdt

类型：TirAdt
文件：selfhost/ct-ast/tir/TModuleTypes.h.ct
分类：row
责任：TirAdt 位于 selfhost/ct-ast/tir/TModuleTypes.h.ct；字段：struct ct_tstruct *structs, int nstructs, int stcap 等 9 字段；实例方法 0、static 0。
不变量：9 个字段在 TModule 生命周期内一致；计数/容量成对；写者唯一。
状态归属：TModule。
生命周期：随 TModule。
依赖及注入：由 TModule 注入；写者为 TModule 的 tmod_new_adt/tmod_new_struct。
对外接口：直接字段访问。
变化点：adt_view const；view 写穿 0。
模式：row。
为什么是它：三个 ADT 池共享 TModule 生命周期。
为什么不是更简单写法：拆 host 会复制所有权；把字段平铺进 TModule 会膨胀。
为什么不是别的模式：不做 singleton。
结构后果：字段保持：struct ct_tstruct *structs; int nstructs; int stcap; struct ct_tadt *adts; int nadts; int adcap; struct ct_troot *roots; int nroots; int rcap。
测试策略：adt_view const；struct/adt 用例；check-ast。
C 名映射：TirAdt -> TirAdt。

## TirFiles

类型：TirFiles
文件：selfhost/ct-ast/tir/TModuleTypes.h.ct
分类：row
责任：TirFiles 位于 selfhost/ct-ast/tir/TModuleTypes.h.ct；字段：const char **files, int nfiles, int fcap；实例方法 0、static 0。
不变量：3 个字段在 TModule 生命周期内一致；计数/容量成对；写者唯一。
状态归属：TModule。
生命周期：随 TModule。
依赖及注入：由 TModule 注入；路径字符串由 TModule 拥有。
对外接口：直接字段访问。
变化点：files_view const。
模式：row。
为什么是它：路径表是 TModule 的简单区段。
为什么不是更简单写法：不需要独立 host 或 map。
为什么不是别的模式：不做 singleton；不复制字符串表。
结构后果：字段保持：const char **files; int nfiles; int fcap。
测试策略：files_view const；重复路径/越界用例；check-ast。
C 名映射：TirFiles -> TirFiles。

## TirStats

类型：TirStats
文件：selfhost/ct-ast/tir/TModuleTypes.h.ct
分类：row
责任：TirStats 位于 selfhost/ct-ast/tir/TModuleTypes.h.ct；字段：int stat_fallback_type, int stat_unknown_target, int stat_void_expr 等 10 字段；实例方法 0、static 0。
不变量：10 个字段在 TModule 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：TModule。
生命周期：随 TModule；不单独重置。
依赖及注入：由 TModule 注入；TBuilder 写，读经 stats_view。
对外接口：直接字段访问。
变化点：stats_view const；计数器语义固定。
模式：row。
为什么是它：统计是 TModule 的只读视图区段，不需要对象化。
为什么不是更简单写法：单独 host 会让 TBuilder 多一条注入链。
为什么不是别的模式：不做 singleton；不复制计数器。
结构后果：字段保持：int stat_fallback_type; int stat_unknown_target; int stat_void_expr; int stat_raw_expr; long stat_units_seen; long stat_exprs_seen; long stat_stmts_seen; long stat_scopes_seen; long stat_cleanups_seen; double stat_ms。
测试策略：stats_view const；计数递增用例；check-ast。
C 名映射：TirStats -> TirStats。
