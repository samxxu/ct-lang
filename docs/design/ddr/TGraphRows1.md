# DDR — TGraph 行批 1

> S0.5-02 W1；selfhost/ct-ast/tir/TGraph.h.ct，17 项。

## ct_layers

类型：ct_layers
文件：selfhost/ct-ast/tir/TGraph.h.ct
分类：object
责任：Layers 是 TGraph 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 Layers 下有效 id；写者唯一。
状态归属：Layers。
生命周期：随 Layers；会话/行按入口或池管理。
依赖及注入：由 Layers 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 Layers 方法；无新 get/singleton。
变化点：保持 object；写者收回 Layers；view 只读。
模式：object（单元数据）。
为什么是它：Layers 的职责单一，放在 Layers 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Layers。
结构后果：字段保持：int n; int unit[16]; const char *base[16]; int s_vec; int s_option; int s_result; int s_box; int s_str; int s_string; int s_u16str; int s_u16string。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Layers -> ct_layers。

## ct_tedge

类型：ct_tedge
文件：selfhost/ct-ast/tir/TGraph.h.ct
分类：row
责任：Tedge 是 TGraph 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 Layers 下有效 id；写者唯一。
状态归属：Layers。
生命周期：随 Layers；会话/行按入口或池管理。
依赖及注入：由 Layers 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 Layers 方法；无新 get/singleton。
变化点：保持 row；写者收回 Layers；view 只读。
模式：row（单元数据）。
为什么是它：Tedge 的职责单一，放在 Layers 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Layers。
结构后果：字段保持：int from; int to; int kind; const char * key; int approximate。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Tedge -> ct_tedge。

## ct_tnode

类型：ct_tnode
文件：selfhost/ct-ast/tir/TGraph.h.ct
分类：row
责任：Tnode 是 TGraph 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 Layers 下有效 id；写者唯一。
状态归属：Layers。
生命周期：随 Layers；会话/行按入口或池管理。
依赖及注入：由 Layers 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 Layers 方法；无新 get/singleton。
变化点：保持 row；写者收回 Layers；view 只读。
模式：row（单元数据）。
为什么是它：Tnode 的职责单一，放在 Layers 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Layers。
结构后果：字段保持：int kind; int id。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Tnode -> ct_tnode。
