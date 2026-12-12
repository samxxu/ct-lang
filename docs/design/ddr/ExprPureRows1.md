# DDR — ExprPure 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/ExprPure.h.ct，17 项。

## ExprPure

类型：ExprPure
文件：selfhost/ct-ast/grammar/ExprPure.h.ct
分类：row
责任：ExprPure 是 selfhost/ct-ast/grammar/ExprPure.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 ExprPureNs 提供。
不变量：不持有状态；不复制 ExprPureNs 的字段；只做纯转发或名称锚点。
状态归属：ExprPureNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 ExprPureNs 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：ExprPure 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprPureNs。
结构后果：保持 int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprPure -> ExprPure。

## ct_ExprPureNs

类型：ct_ExprPureNs
文件：selfhost/ct-ast/grammar/ExprPure.h.ct
分类：namespace
责任：ExprPureNs 是 selfhost/ct-ast/grammar/ExprPure.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 ExprPureNs 提供。
不变量：不持有状态；不复制 ExprPureNs 的字段；只做纯转发或名称锚点。
状态归属：ExprPureNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 ExprPureNs 注入；不反向拥有上游宿主。
对外接口：arg_count; slice_range_ahead; is_range_index; closure_capture_index; bind_conv_key_text; bind_conv_key; bind_conv_on; expr_is_builtin_Box_type; bplus_space; bplus_id; bplus_lit_type_text。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：ExprPureNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprPureNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_ExprPureNs -> ct_ExprPureNs。
