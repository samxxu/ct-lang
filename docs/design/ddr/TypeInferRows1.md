# DDR — TypeInfer 行批 1

> S0.5-02 W1；selfhost/ct-ast/semantics/TypeInfer.h.ct，17 项。

## TypeInfer

类型：TypeInfer
文件：selfhost/ct-ast/semantics/TypeInfer.h.ct
分类：row
责任：TypeInfer 是 TypeInfer 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 - (unit anchor; the inference host is ct_TypeInfer, row 482) 下有效 id；写者唯一。
状态归属：- (unit anchor; the inference host is ct_TypeInfer, row 482)。
生命周期：随 - (unit anchor; the inference host is ct_TypeInfer, row 482)；会话/行按入口或池管理。
依赖及注入：由 - (unit anchor; the inference host is ct_TypeInfer, row 482) 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 - (unit anchor; the inference host is ct_TypeInfer, row 482) 方法；无新 get/singleton。
变化点：保持 row；写者收回 - (unit anchor; the inference host is ct_TypeInfer, row 482)；view 只读。
模式：row（单元数据）。
为什么是它：TypeInfer 的职责单一，放在 - (unit anchor; the inference host is ct_TypeInfer, row 482) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 - (unit anchor; the inference host is ct_TypeInfer, row 482)。
结构后果：字段保持：int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TypeInfer -> TypeInfer。

## ct_TypeInfer

类型：ct_TypeInfer
文件：selfhost/ct-ast/semantics/TypeInfer.h.ct
分类：object
责任：TypeInfer 是 TypeInfer 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 TypeInfer 下有效 id；写者唯一。
状态归属：TypeInfer。
生命周期：随 TypeInfer；会话/行按入口或池管理。
依赖及注入：由 TypeInfer 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 TypeInfer 方法；无新 get/singleton。
变化点：保持 object；写者收回 TypeInfer；view 只读。
模式：object（单元数据）。
为什么是它：TypeInfer 的职责单一，放在 TypeInfer 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeInfer。
结构后果：字段保持：struct TypeCheck *ty。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TypeInfer -> ct_TypeInfer。

## ct_TypeInferBox

类型：ct_TypeInferBox
文件：selfhost/ct-ast/semantics/TypeInfer.h.ct
分类：object
责任：TypeInferBox 是 TypeInfer 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 TypeInferBox 下有效 id；写者唯一。
状态归属：TypeInferBox。
生命周期：随 TypeInferBox；会话/行按入口或池管理。
依赖及注入：由 TypeInferBox 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 TypeInferBox 方法；无新 get/singleton。
变化点：保持 object；写者收回 TypeInferBox；view 只读。
模式：object（单元数据）。
为什么是它：TypeInferBox 的职责单一，放在 TypeInferBox 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeInferBox。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TypeInferBox -> ct_TypeInferBox。

## ct_TypeInferIface

类型：ct_TypeInferIface
文件：selfhost/ct-ast/semantics/TypeInfer.h.ct
分类：object
责任：TypeInferIface 是 TypeInfer 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 TypeInferIface 下有效 id；写者唯一。
状态归属：TypeInferIface。
生命周期：随 TypeInferIface；会话/行按入口或池管理。
依赖及注入：由 TypeInferIface 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 TypeInferIface 方法；无新 get/singleton。
变化点：保持 object；写者收回 TypeInferIface；view 只读。
模式：object（单元数据）。
为什么是它：TypeInferIface 的职责单一，放在 TypeInferIface 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeInferIface。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TypeInferIface -> ct_TypeInferIface。

## ct_TypeInferNode

类型：ct_TypeInferNode
文件：selfhost/ct-ast/semantics/TypeInfer.h.ct
分类：object
责任：TypeInferNode 是 TypeInfer 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 TypeInferNode 下有效 id；写者唯一。
状态归属：TypeInferNode。
生命周期：随 TypeInferNode；会话/行按入口或池管理。
依赖及注入：由 TypeInferNode 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 TypeInferNode 方法；无新 get/singleton。
变化点：保持 object；写者收回 TypeInferNode；view 只读。
模式：object（单元数据）。
为什么是它：TypeInferNode 的职责单一，放在 TypeInferNode 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeInferNode。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TypeInferNode -> ct_TypeInferNode。

## ct_TypeInferNodeExtra

类型：ct_TypeInferNodeExtra
文件：selfhost/ct-ast/semantics/TypeInfer.h.ct
分类：object
责任：TypeInferNodeExtra 是 TypeInfer 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 TypeInferNodeExtra 下有效 id；写者唯一。
状态归属：TypeInferNodeExtra。
生命周期：随 TypeInferNodeExtra；会话/行按入口或池管理。
依赖及注入：由 TypeInferNodeExtra 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 TypeInferNodeExtra 方法；无新 get/singleton。
变化点：保持 object；写者收回 TypeInferNodeExtra；view 只读。
模式：object（单元数据）。
为什么是它：TypeInferNodeExtra 的职责单一，放在 TypeInferNodeExtra 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeInferNodeExtra。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TypeInferNodeExtra -> ct_TypeInferNodeExtra。
