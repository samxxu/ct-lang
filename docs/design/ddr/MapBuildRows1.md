# DDR — MapBuild 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/MapBuild.h.ct，17 项。

## MapBuild

类型：MapBuild
文件：selfhost/ct-ast/grammar/MapBuild.h.ct
分类：session
责任：MapBuild 是 MapBuild 的session，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 MapBuild 下有效 id；写者唯一。
状态归属：MapBuild。
生命周期：随 MapBuild；会话/行按入口或池管理。
依赖及注入：由 MapBuild 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 MapBuild 方法；无新 get/singleton。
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
责任：MapBuildNs 是 MapBuild 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 MapBuildNs 下有效 id；写者唯一。
状态归属：MapBuildNs。
生命周期：随 MapBuildNs；会话/行按入口或池管理。
依赖及注入：由 MapBuildNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 MapBuildNs 方法；无新 get/singleton。
变化点：保持 object；写者收回 MapBuildNs；view 只读。
模式：object（单元数据）。
为什么是它：MapBuildNs 的职责单一，放在 MapBuildNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 MapBuildNs。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：MapBuildNs -> ct_MapBuildNs。
