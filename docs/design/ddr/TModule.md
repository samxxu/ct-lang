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
