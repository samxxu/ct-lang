# DDR — TModule（S0.5-02 W1）

## TModule

类型：TModule
文件：selfhost/ct-ast/tir/TModule.h.ct, selfhost/ct-ast/tir/TModuleTypes.h.ct
分类：object
责任：TIR 的唯一宿主；拥有 pools/body/adt/files/graph/stats 六个区段，提供 48 个方法（43 instance + 4 static pure + get），并收回 6 个 ct_Tmod* facade 的读写。
不变量：g_tir 是唯一实例存储；六区段互不重叠；所有写路径经 TModule 方法，view 只读；类型/节点/边 id 在同一 TIR 生命周期内有效。
状态归属：全部 TIR 状态归 TModule；ct_TmodTypes/Links/Store/Body/Insts/Adt 不保留独立状态，删除后由 TModule 的六个 *_view 暴露。
生命周期：get() 返回 &g_tir；进程内初始化一次，跨编译单元复用；dispose 归 S1 迁移完成后按调用方决定，不新增 singleton。
依赖及注入：Arena、Symbols、Diagnostics 由调用方持有并注入；TModule 不反向拥有这些宿主；graph 使用 TGraph，不复制其节点/边。
对外接口：get、43 个 instance 方法（含 stats_view/files_view/pools_view/body_view/adt_view/graph_view 六个 const view、graph_has_cycle）、4 个 static pure（tir_free_param、tir_reserve、tir_type_kind、tmod_spelling_free）。
变化点：六区段字段布局、view 的 const 性、graph_has_cycle 收回、724 个 ct_Tmod* 引用迁移。
模式：Host/Object + companion views；宿主持有数据，view 是只读投影，写者收回宿主。
为什么是它：TIR 需要单一所有者来保证 id 稳定和跨阶段一致；分散 facade 会造成写穿与生命周期漂移。
为什么不是更简单写法：散落的 ct_Tmod* 自由函数无法表达“同一宿主”的所有权，也无法在类型系统外阻止写穿。
为什么不是别的模式：singleton 只允许 get() 的存储，不给每个 facade 复制状态；DTO 化会丢失 id 稳定与共享图。
结构后果：删除 6 个 facade；48 方法集中在 TModule；141 处写穿 view 归零；724 个调用点改为 host->method。
测试策略：check-ast 0 failed；check-oo-view 六个 const view、view_writes=0；graph_has_cycle 用例；S1 结束时 724 引用全迁、goldens/seed 不变。
C 名映射：TModule -> TModule（C 名已存在，ABI 不变）。

## TGraph

类型：TGraph
文件：selfhost/ct-ast/tir/TGraph.h.ct
分类：row
责任：TIR 节点/边图的行容器，提供 reset/dispose/node/edge/has_cycle 五个实例方法和 builtin_live。
不变量：nodes/edges 的容量与计数一致；has_cycle 只读图，不新增边；图嵌入 TModule，不是独立全局。
状态归属：TModule.graph（TModuleTypes.h.ct:428）；builtin_live 用栈局部，不复制全局状态。
生命周期：随 TModule 初始化；dispose 由 TModule 迁移后的生命周期统一调用。
依赖及注入：由 TModule 注入；不持有 Arena/Symbols，不反向拥有宿主。
对外接口：reset、dispose、node、edge、has_cycle，以及 static builtin_live；has_cycle 经 TModule::graph_has_cycle 暴露。
变化点：view 化后只读；has_cycle 收回 TModule；builtin_live 保留 static。
模式：row + host-owned graph；行容器只管节点/边，不做图算法以外的对象化。
为什么是它：图是 TModule 的一个区段，行容器 + has_cycle 足够，不需要独立 host。
为什么不是更简单写法：把节点/边放进 TModule 平铺会让 TModule 字段爆炸，也无法单独 dispose。
为什么不是别的模式：不做 singleton，因为 builtin_live 是栈局部；不做 DAO，因为 has_cycle 需要实例字段。
结构后果：TGraph 保持 row；TModule 通过 graph_view 只读暴露，写者收回。
测试策略：has_cycle 图用例；check-ast 0 failed；view 只读；builtin_live 负例。
C 名映射：TGraph -> TGraph。

## TirPools

类型：TirPools
文件：selfhost/ct-ast/tir/TModuleTypes.h.ct
分类：row
责任：TIR 五个池（units/decls/types/exprs/stmts）的指针/计数/容量三元组。
不变量：每个池的 cap >= count；池内 id 稳定；跨池引用只经 TModule 方法。
状态归属：TModule.pools（TModuleTypes.h.ct:424）。
生命周期：随 TModule 创建/释放；不单独 free。
依赖及注入：由 TModule 持有；分配经 Arena/TModule 方法，不直接调用分配器。
对外接口：经 pools_view 只读；写者为 TModule 的 tmod_new_* 与 tmod_*_add_*。
变化点：141 写穿归零后，池字段只由 TModule 写。
模式：row（纯数据区段），不是独立对象。
为什么是它：五个池共享同一生命周期与 id 空间，集中为一个 record 便于 view。
为什么不是更简单写法：把五个池拆成五个 host 会制造五份所有权和五套释放逻辑。
为什么不是别的模式：不做 singleton；不复制池到 companion。
结构后果：TirPools 保持 15 字段；只增 view，不增方法。
测试策略：TModule pools_view const；池增长/边界用例；check-ast。
C 名映射：TirPools -> TirPools。

## TirBody

类型：TirBody
文件：selfhost/ct-ast/tir/TModuleTypes.h.ct
分类：row
责任：TIR 函数体相关的五个池（scopes/vars/cleanups/insts/members）。
不变量：池内 count/cap 一致；cleanup 只挂在 scope 上；member 只挂在 inst 上。
状态归属：TModule.body（TModuleTypes.h.ct:425）。
生命周期：随 TModule；不单独释放。
依赖及注入：由 TModule 注入；写者为 TModule 的 body_view 之外的 tmod_* 方法。
对外接口：body_view 只读；写者收回 TModule。
变化点：写穿归零；view const。
模式：row。
为什么是它：五个体池共享 TIR 生命周期，集中为 record。
为什么不是更简单写法：拆成五个对象会重复 owner 与释放。
为什么不是别的模式：不做 singleton、不做 DAO。
结构后果：15 字段保持；无方法新增。
测试策略：body_view const；scope/cleanup 用例；check-ast。
C 名映射：TirBody -> TirBody。

## TirAdt

类型：TirAdt
文件：selfhost/ct-ast/tir/TModuleTypes.h.ct
分类：row
责任：TIR struct/ADT/root 三个池。
不变量：struct 与 adt 的 id 不交叉；root 指向合法 unit/decl。
状态归属：TModule.adt（TModuleTypes.h.ct:426）。
生命周期：随 TModule。
依赖及注入：由 TModule 注入；写者为 TModule 的 tmod_new_adt/tmod_new_struct。
对外接口：adt_view 只读；写者收回 TModule。
变化点：adt_view const；view 写穿 0。
模式：row。
为什么是它：三个 ADT 池共享 TModule 生命周期。
为什么不是更简单写法：拆 host 会复制所有权；把字段平铺进 TModule 会膨胀。
为什么不是别的模式：不做 singleton。
结构后果：9 字段保持；无方法新增。
测试策略：adt_view const；struct/adt 用例；check-ast。
C 名映射：TirAdt -> TirAdt。

## TirFiles

类型：TirFiles
文件：selfhost/ct-ast/tir/TModuleTypes.h.ct
分类：row
责任：TIR 文件路径表。
不变量：路径只增不改；index 稳定；只由 tmod_file 写入。
状态归属：TModule.files（TModuleTypes.h.ct:427）。
生命周期：随 TModule。
依赖及注入：由 TModule 注入；路径字符串由 TModule 拥有。
对外接口：files_view 只读；tmod_file 写。
变化点：files_view const。
模式：row。
为什么是它：路径表是 TModule 的简单区段。
为什么不是更简单写法：不需要独立 host 或 map。
为什么不是别的模式：不做 singleton；不复制字符串表。
结构后果：3 字段保持。
测试策略：files_view const；重复路径/越界用例；check-ast。
C 名映射：TirFiles -> TirFiles。

## TirStats

类型：TirStats
文件：selfhost/ct-ast/tir/TModuleTypes.h.ct
分类：row
责任：TIR 计数器块（fallback/unknown/void/raw、units/exprs/stmts/scopes/cleanups、ms）。
不变量：计数只增；ms 为非负耗时；由 TBuilder 直接写。
状态归属：TModule.stats（TModuleTypes.h.ct:429）。
生命周期：随 TModule；不单独重置。
依赖及注入：由 TModule 注入；TBuilder 写，读经 stats_view。
对外接口：stats_view 只读。
变化点：stats_view const；计数器语义固定。
模式：row。
为什么是它：统计是 TModule 的只读视图区段，不需要对象化。
为什么不是更简单写法：单独 host 会让 TBuilder 多一条注入链。
为什么不是别的模式：不做 singleton；不复制计数器。
结构后果：10 字段保持；无方法新增。
测试策略：stats_view const；计数递增用例；check-ast。
C 名映射：TirStats -> TirStats。
