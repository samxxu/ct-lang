# DDR — S1 宿主批（TBuilder/Parser/LowerSession/LModule）

## TBuilder

类型：TBuilder
文件：selfhost/ct-ast/tir/TBuilder.h.ct
分类：object
责任：TIR 构建宿主；持有 BuildContext、TbState、TypeBuilder、ExprBuilder、StmtBuilder、BlockBuilder，驱动 14 个 build/decl 方法。
不变量：g_tb 是唯一实例；六个子构建器不复制 TModule/Arena/Symbols；id 申请只经 TModule。
状态归属：TBuilder 自身；g_tb 是合法宿主存储，不是旁路全局。
生命周期：进程内 get() 初始化一次；随 TIR 构建结束复用，不单独 release。
依赖及注入：TModule、Arena、Symbols、TypeCheck 由 ctx 注入；不反向拥有。
对外接口：build、top_decl、instances、fault、record_structs、record_adts、func_decl、struct_decl、enum_decl、typedef_decl、global_decl、impl_decl、overload_suffix、add_inst。
变化点：14 个实例方法已 self；S4 只把静态 plan 类调用收回实例；无新 singleton。
模式：Host/Object；子构建器是区段对象，由宿主持有。
为什么是它：构建过程需要跨 decl/struct/impl 的共享状态，集中宿主能保证 g_tb 唯一。
为什么不是更简单写法：把 14 个方法散成自由函数会重复 ctx 参数并失去宿主边界。
为什么不是别的模式：不做 row，因为存在真实实例方法与状态；不做多个 singleton。
结构后果：6 字段保持；14 方法集中；子构建器不新增 g_*。
测试策略：check-ast 0 failed；build 全部 corpus；S4 后静态调用点清零；goldens 不变。
C 名映射：TBuilder -> TBuilder。

## Parser

类型：Parser
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：object
责任：语法分析宿主；持有 ParserWire/ParserScratch/ParseTables/ParseState/ParseDecl/ParseSlices，提供 13 个 parse_* 方法。
不变量：g_parse 是唯一实例；wire/scratch/tables/state 不复制；源缓冲在 parse 期间稳定。
状态归属：Parser 自身；ct_ParserApiNs/ct_ParserCallNs 是非 owner view，不得复制状态。
生命周期：get() 返回 &g_parse；进程内复用，parse 入口重置 scratch。
依赖及注入：Arena/Lexer/TokenStream/Symbols 经 wire 注入；不反向拥有。
对外接口：get、parse_program、parse_func、parse_pat_arg、parse_params、parse_record_body、record_line_allows_cycle、parse_record_def、parse_enum_def、parse_typedef、parse_trait、parse_impl、parse_impl_inherent、parse_impl_inst。
变化点：13 实例方法已 self；S4 只处理 plan 类静态；不新建单例。
模式：Host/Object；wire 是输入，scratch/tables 是可变区段。
为什么是它：解析需要跨入口的 token/符号/表状态，单一宿主避免多份 scratch。
为什么不是更简单写法：自由函数会传递 5 个以上上下文并失去状态边界。
为什么不是别的模式：不做 row，因为存在真实实例方法与 g_parse；不做多实例。
结构后果：6 字段保持；13 方法集中；view 不复制。
测试策略：check-ast 1890+；parser 夹具/诊断逐字；S4 后静态调用点清零。
C 名映射：Parser -> Parser。

## LowerSession

类型：LowerSession
文件：selfhost/ct-ast/lir/LowerSession.h.ct
分类：session
责任：LIR 降级会话；持有 cursor/loops/flags/walk/tables/hooks 与 Symbols，提供 154 个 lw_* 方法与 6 个表工厂。
不变量：g_lw_own_types 归本 session；cursor 只指向当前函数；表工厂只分配不共享。
状态归属：LowerSession；ct_Lw*Ns 是非 owner view。
生命周期：每次 lower 入口创建/复用；lw_session_free 释放表。
依赖及注入：Symbols 注入；TModule/LModule 经 cursor 引用；不反向拥有。
对外接口：6 个 static 表工厂 + 154 个实例方法（lw_lower_func/lw_lower_slice/lw_own_*/lw_hoist_*/lw_param_*/lw_closure_* 等）。
变化点：S2 前定 parser/session owner；S4 只搬 plan 静态；表工厂保留 static。
模式：Session；一次降级一个会话，持有可变表与游标。
为什么是它：降级过程需要大量临时表与游标，session 边界能保证 free 成对。
为什么不是更简单写法：全局表会导致并发/重入污染；自由函数会传递 7 个字段。
为什么不是别的模式：不做 host singleton，因为每次 lower 可有独立会话。
结构后果：7 字段保持；154 方法集中；6 静态工厂保留。
测试策略：check-ast；lw_* 夹具；ASan/leaks；S2 owner 决定后回归。
C 名映射：LowerSession -> LowerSession。

## LModule

类型：LModule
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：object
责任：LIR 模块宿主；持有 funcs/types/exprs/stmts/blocks/temps/rawcs/cleanups/scopes/decls/headers 与 plan。
不变量：g_lir 是唯一实例；各池 count/cap 一致；plan 只由 LModule 写。
状态归属：LModule；ct_LmodPlanRows 经 owner 访问 g_lir.plan，不复制。
生命周期：get() 返回 &g_lir；进程内复用，reset 清理。
依赖及注入：由 lower 写入；不拥有 Symbols/TModule。
对外接口：get、reset、lmod_new_*/lmod_add_*/lmod_*_add_*、lmod_cspell、plan。
变化点：plan() 从 static 收回实例（S4）；其余 20+ 实例方法保持。
模式：Host/Object；池区段 + plan。
为什么是它：LIR 需要单一 id 空间与统一 reset，宿主是自然边界。
为什么不是更简单写法：自由函数会让每个池各自管理 cap，重复代码。
为什么不是别的模式：不做 session，因为跨函数共享同一 LIR 输出。
结构后果：字段保持；plan 收回；view 不复制。
测试策略：check-ast；LIR goldens；test/ir/run.sh；S4 后 plan 调用点回归。
C 名映射：LModule -> LModule。

## ct_LmodPlanRows

类型：ct_LmodPlanRows
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：object
责任：LIR plan 的行/写入 helper 宿主；写 g_lir.plan，合并到 LModule。
不变量：plan 数据只由本 helper 或 LModule 写；不复制 plan 到第二个全局。
状态归属：LModule 的 g_lir.plan；本类型是过渡 helper。
生命周期：随 LModule；合并后删除本类型。
依赖及注入：LModule 注入；不反向拥有。
对外接口：plan 行的 add/reset helper；合并后改 LModule 方法。
变化点：S4 把写 plan 的方法收回 LModule::plan。
模式：过渡 host helper。
为什么是它：保留 S4 前的批量写入实现。
为什么不是更简单写法：直接改 LModule 会扩大单批 diff。
为什么不是别的模式：不做 persisted row 表。
结构后果：合并后类型删除，plan 归 LModule。
测试策略：LIR plan 用例；S4 后 grep 本类型为 0。
C 名映射：ct_LmodPlanRows -> ct_LmodPlanRows。

## ct_ParserApiNs

类型：ct_ParserApiNs
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：object
责任：Parser 的公开 API 过渡 facade；合并到 Parser。
不变量：不复制 g_parse；只转调 Parser。
状态归属：Parser。
生命周期：随 Parser；合并后删除。
依赖及注入：Parser 注入。
对外接口：Parser API facade；合并后改 host->method。
变化点：S1 删除 facade，调用点迁 724 引用。
模式：过渡 facade。
为什么是它：保留 S1 前 API 形状。
为什么不是更简单写法：批量改调用点需单独提交。
为什么不是别的模式：不做第二 singleton。
结构后果：删除后无 facade。
测试策略：check-ast；724 引用迁移；S1 后 grep 为 0。
C 名映射：ct_ParserApiNs -> ct_ParserApiNs。

## ct_ParserCallNs

类型：ct_ParserCallNs
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：object
责任：Parser 的调用/记录过渡 facade；合并到 Parser。
不变量：不复制 g_parse；只转调 Parser。
状态归属：Parser。
生命周期：随 Parser；合并后删除。
依赖及注入：Parser 注入。
对外接口：call/record 相关 facade；合并后改 host->method。
变化点：S1 删除 facade。
模式：过渡 facade。
为什么是它：保留 S1 前调用形状。
为什么不是更简单写法：调用点需逐批迁移。
为什么不是别的模式：不做第二 singleton。
结构后果：删除后无 facade。
测试策略：check-ast；调用点迁移；S1 后 grep 为 0。
C 名映射：ct_ParserCallNs -> ct_ParserCallNs。
