# DDR — Sh 行批 1

> S0.5-02 W1；selfhost/ct-ast/source/Sh.h.ct，17 项。

## Sh

类型：Sh
文件：selfhost/ct-ast/source/Sh.h.ct
分类：row
责任：Sh 是 Sh 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 Scratch (ct_ScratchNs g_scratch; singleton-instance target) 下有效 id；写者唯一。
状态归属：Scratch (ct_ScratchNs g_scratch; singleton-instance target)。
生命周期：随 Scratch (ct_ScratchNs g_scratch; singleton-instance target)；会话/行按入口或池管理。
依赖及注入：由 Scratch (ct_ScratchNs g_scratch; singleton-instance target) 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 Scratch (ct_ScratchNs g_scratch; singleton-instance target) 方法；无新 get/singleton。
变化点：保持 row；写者收回 Scratch (ct_ScratchNs g_scratch; singleton-instance target)；view 只读。
模式：row（单元数据）。
为什么是它：Sh 的职责单一，放在 Scratch (ct_ScratchNs g_scratch; singleton-instance target) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Scratch (ct_ScratchNs g_scratch; singleton-instance target)。
结构后果：字段保持：int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Sh -> Sh。

## ct_ScratchNs

类型：ct_ScratchNs
文件：selfhost/ct-ast/source/Sh.h.ct
分类：namespace
责任：Scratch 是 Sh 的namespace，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 Scratch 下有效 id；写者唯一。
状态归属：Scratch。
生命周期：随 Scratch；会话/行按入口或池管理。
依赖及注入：由 Scratch 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 Scratch 方法；无新 get/singleton。
变化点：保持 namespace；写者收回 Scratch；view 只读。
模式：namespace（单元数据）。
为什么是它：Scratch 的职责单一，放在 Scratch 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Scratch。
结构后果：字段保持：Vec<char *> g_scratch。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Scratch -> ct_ScratchNs。

## ct_TextNs

类型：ct_TextNs
文件：selfhost/ct-ast/source/Sh.h.ct
分类：object
责任：TextNs 是 Sh 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 TextNs 下有效 id；写者唯一。
状态归属：TextNs。
生命周期：随 TextNs；会话/行按入口或池管理。
依赖及注入：由 TextNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 TextNs 方法；无新 get/singleton。
变化点：保持 object；写者收回 TextNs；view 只读。
模式：object（单元数据）。
为什么是它：TextNs 的职责单一，放在 TextNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TextNs。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TextNs -> ct_TextNs。
