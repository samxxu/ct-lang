# DDR — Emitter 行批 1

> S0.5-02 W1；selfhost/ct-ast/emit/Emitter.h.ct，17 项。

## ct_EmitBind

类型：ct_EmitBind
文件：selfhost/ct-ast/emit/Emitter.h.ct
分类：object
责任：EmitBind 是 Emitter 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 Emitter,ct_EmitRun 下有效 id；写者唯一。
状态归属：Emitter,ct_EmitRun。
生命周期：随 Emitter,ct_EmitRun；会话/行按入口或池管理。
依赖及注入：由 Emitter,ct_EmitRun 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 Emitter,ct_EmitRun 方法；无新 get/singleton。
变化点：保持 object；写者收回 Emitter,ct_EmitRun；view 只读。
模式：object（单元数据）。
为什么是它：EmitBind 的职责单一，放在 Emitter,ct_EmitRun 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter,ct_EmitRun。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：EmitBind -> ct_EmitBind。

## ct_EmitCfg

类型：ct_EmitCfg
文件：selfhost/ct-ast/emit/Emitter.h.ct
分类：object
责任：EmitCfg 是 Emitter 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_EmitCfg,Emitter,ct_EmitRun 下有效 id；写者唯一。
状态归属：ct_EmitCfg,Emitter,ct_EmitRun。
生命周期：随 ct_EmitCfg,Emitter,ct_EmitRun；会话/行按入口或池管理。
依赖及注入：由 ct_EmitCfg,Emitter,ct_EmitRun 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ct_EmitCfg,Emitter,ct_EmitRun 方法；无新 get/singleton。
变化点：保持 object；写者收回 ct_EmitCfg,Emitter,ct_EmitRun；view 只读。
模式：object（单元数据）。
为什么是它：EmitCfg 的职责单一，放在 ct_EmitCfg,Emitter,ct_EmitRun 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_EmitCfg,Emitter,ct_EmitRun。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：EmitCfg -> ct_EmitCfg。

## ct_EmitRun

类型：ct_EmitRun
文件：selfhost/ct-ast/emit/Emitter.h.ct
分类：object
责任：Emitter 是 Emitter 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 Emitter (g_emit storage; shared-state.tsv names ct_EmitRun as owner, but g_emit is declared struct Emitter) 下有效 id；写者唯一。
状态归属：Emitter (g_emit storage; shared-state.tsv names ct_EmitRun as owner, but g_emit is declared struct Emitter)。
生命周期：随 Emitter (g_emit storage; shared-state.tsv names ct_EmitRun as owner, but g_emit is declared struct Emitter)；会话/行按入口或池管理。
依赖及注入：由 Emitter (g_emit storage; shared-state.tsv names ct_EmitRun as owner, but g_emit is declared struct Emitter) 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 Emitter (g_emit storage; shared-state.tsv names ct_EmitRun as owner, but g_emit is declared struct Emitter) 方法；无新 get/singleton。
变化点：保持 object；写者收回 Emitter (g_emit storage; shared-state.tsv names ct_EmitRun as owner, but g_emit is declared struct Emitter)；view 只读。
模式：object（单元数据）。
为什么是它：Emitter 的职责单一，放在 Emitter (g_emit storage; shared-state.tsv names ct_EmitRun as owner, but g_emit is declared struct Emitter) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter (g_emit storage; shared-state.tsv names ct_EmitRun as owner, but g_emit is declared struct Emitter)。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Emitter -> ct_EmitRun。
