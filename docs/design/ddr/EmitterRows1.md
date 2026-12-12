# DDR — Emitter 行批 1

> S0.5-02 W1；selfhost/ct-ast/emit/Emitter.h.ct，17 项。

## ct_EmitBind

类型：ct_EmitBind
文件：selfhost/ct-ast/emit/Emitter.h.ct
分类：object
责任：EmitBind 是 selfhost/ct-ast/emit/Emitter.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 Emitter,ct_EmitRun 提供。
不变量：不持有状态；不复制 Emitter,ct_EmitRun 的字段；只做纯转发或名称锚点。
状态归属：Emitter,ct_EmitRun。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 Emitter,ct_EmitRun 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：EmitBind 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter,ct_EmitRun。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_EmitBind -> ct_EmitBind。

## ct_EmitCfg

类型：ct_EmitCfg
文件：selfhost/ct-ast/emit/Emitter.h.ct
分类：object
责任：EmitCfg 是 selfhost/ct-ast/emit/Emitter.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 ct_EmitCfg,Emitter,ct_EmitRun 提供。
不变量：不持有状态；不复制 ct_EmitCfg,Emitter,ct_EmitRun 的字段；只做纯转发或名称锚点。
状态归属：ct_EmitCfg,Emitter,ct_EmitRun。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 ct_EmitCfg,Emitter,ct_EmitRun 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：EmitCfg 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_EmitCfg,Emitter,ct_EmitRun。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_EmitCfg -> ct_EmitCfg。

## ct_EmitRun

类型：ct_EmitRun
文件：selfhost/ct-ast/emit/Emitter.h.ct
分类：object
责任：Emitter 是 selfhost/ct-ast/emit/Emitter.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 Emitter 提供。
不变量：不持有状态；不复制 Emitter 的字段；只做纯转发或名称锚点。
状态归属：Emitter。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 Emitter (g_emit storage; shared-state.tsv names ct_EmitRun as owner, but g_emit is declared struct Emitter) 注入；不反向拥有上游宿主。
对外接口：abi_source,program,unit,unit_header,header,map,model,last_error,error_line,error_col。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：Emitter 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter (g_emit storage; shared-state.tsv names ct_EmitRun as owner, but g_emit is declared struct Emitter)。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Emitter -> ct_EmitRun。
