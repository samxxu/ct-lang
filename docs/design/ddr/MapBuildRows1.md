# DDR — MapBuild 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/MapBuild.h.ct，17 项。

## MapBuild

类型：MapBuild
文件：selfhost/ct-ast/grammar/MapBuild.h.ct
分类：session
责任：MapBuild 位于 selfhost/ct-ast/grammar/MapBuild.h.ct；字段：struct Lexer *lex, struct TokenStream stream, struct ParseSupport *sup 等 9 字段；实例方法 1、static 1。
不变量：9 个字段在 MapBuild 生命周期内一致；计数/容量成对；写者唯一。
状态归属：MapBuild。
生命周期：随 MapBuild；会话/行按入口或池管理。
依赖及注入：由 MapBuild 注入；不反向拥有上游宿主。
对外接口：check_call,rewrite_globals,parse_binding,parse,ensure_maps,ensure_binds,ensure_params,check_static_call,capture,host,cover。
变化点：保持 session；写者收回 MapBuild；view 只读。
模式：session（单元数据）。
为什么是它：MapBuild 的职责单一，放在 MapBuild 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 MapBuild。
结构后果：字段保持：struct Lexer *lex; struct TokenStream stream; struct ParseSupport *sup; struct Symbols *sym; struct Expr *ex; struct MapTable **maps; int *nmaps; int *mapcap; int *unit_is_map。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：MapBuild -> MapBuild。

## ct_MapBuildNs

类型：ct_MapBuildNs
文件：selfhost/ct-ast/grammar/MapBuild.h.ct
分类：object
责任：MapBuildNs 是 selfhost/ct-ast/grammar/MapBuild.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 MapBuildNs 提供。
不变量：不持有状态；不复制 MapBuildNs 的字段；只做纯转发或名称锚点。
状态归属：MapBuildNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 MapBuildNs 注入；不反向拥有上游宿主。
对外接口：mapb_ident; mapb_type_word; mapb_all_caps; mapb_param_index。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：MapBuildNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 MapBuildNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_MapBuildNs -> ct_MapBuildNs。
