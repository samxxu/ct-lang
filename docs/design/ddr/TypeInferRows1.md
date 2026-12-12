# DDR — TypeInfer 行批 1

> S0.5-02 W1；selfhost/ct-ast/semantics/TypeInfer.h.ct，17 项。

## TypeInfer

类型：TypeInfer
文件：selfhost/ct-ast/semantics/TypeInfer.h.ct
分类：row
责任：TypeInfer 是 selfhost/ct-ast/semantics/TypeInfer.h.ct 的 unit marker，仅 `int unused` 占位字段，无行为。
不变量：1 个字段由 ct_TypeInfer 方法写；外部只读。
状态归属：ct_TypeInfer。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 TypeInfer 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：TypeInfer 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeInfer。
结构后果：保持 `int unused` 占位。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TypeInfer -> TypeInfer。


状态归属：ct_TypeInfer。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 TypeInfer 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：TypeInfer 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeInfer。
结构后果：保持 `int unused` 占位。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TypeInfer -> TypeInfer。

## ct_TypeInfer

类型：ct_TypeInfer
文件：selfhost/ct-ast/semantics/TypeInfer.h.ct
分类：object
责任：TypeInfer 位于 selfhost/ct-ast/semantics/TypeInfer.h.ct；字段：struct TypeCheck *ty。
不变量：1 个字段由 TypeInfer 方法写；外部只读。
状态归属：TypeInfer。
生命周期：随 TypeInfer；会话/行按入口或池管理。
依赖及注入：由 TypeInfer 注入；不反向拥有上游宿主。
对外接口：tc_expr_type, tc_expr_ctype, tc_expr_type_text, tc_expr_index, tc_expr_addr, tc_expr_deref, tc_expr_member_or_arrow, ctype_member。
变化点：保持 object；写者收回 TypeInfer；view 只读。
模式：object（单元数据）。
为什么是它：TypeInfer 的职责单一，放在 TypeInfer 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeInfer。
结构后果：字段保持：struct TypeCheck *ty。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_TypeInfer -> ct_TypeInfer。

## ct_TypeInferBox

类型：ct_TypeInferBox
文件：selfhost/ct-ast/semantics/TypeInfer.h.ct
分类：namespace
责任：ct_TypeInferBox 是 selfhost/ct-ast/semantics/TypeInfer.h.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 TypeInferBox 注入；不反向拥有上游宿主。
对外接口：tc_maybe_box; tc_mb_addr_ok; tc_mb_iface_array_ok。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：TypeInferBox 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeInferBox。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_TypeInferBox -> ct_TypeInferBox。

## ct_TypeInferIface

类型：ct_TypeInferIface
文件：selfhost/ct-ast/semantics/TypeInfer.h.ct
分类：namespace
责任：ct_TypeInferIface 是 selfhost/ct-ast/semantics/TypeInfer.h.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 TypeInferIface 注入；不反向拥有上游宿主。
对外接口：tc_is_iface_type_text; tc_is_iface_type; tc_iface_ref_type_text; tc_iface_ref_type; tc_concrete_struct_text; tc_inst_method_ret_text。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：TypeInferIface 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeInferIface。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_TypeInferIface -> ct_TypeInferIface。

## ct_TypeInferNode

类型：ct_TypeInferNode
文件：selfhost/ct-ast/semantics/TypeInfer.h.ct
分类：namespace
责任：ct_TypeInferNode 是 selfhost/ct-ast/semantics/TypeInfer.h.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 TypeInferNode 注入；不反向拥有上游宿主。
对外接口：tc_expr_adtctor; tc_expr_box; tc_expr_call; tc_expr_cast; tc_expr_fnum; tc_expr_mcall; tc_expr_newobj; tc_expr_num; tc_expr_sizeof; tc_expr_str; tc_expr_var; tc_template_carrier。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：TypeInferNode 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeInferNode。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_TypeInferNode -> ct_TypeInferNode。

## ct_TypeInferNodeExtra

类型：ct_TypeInferNodeExtra
文件：selfhost/ct-ast/semantics/TypeInfer.h.ct
分类：namespace
责任：ct_TypeInferNodeExtra 是 selfhost/ct-ast/semantics/TypeInfer.h.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 TypeInferNodeExtra 注入；不反向拥有上游宿主。
对外接口：tc_expr_into; tc_expr_match; tc_format_value; tc_expr_ctype_text。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：TypeInferNodeExtra 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeInferNodeExtra。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_TypeInferNodeExtra -> ct_TypeInferNodeExtra。
