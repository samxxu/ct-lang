# DDR — ExprTypeText 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/ExprTypeText.h.ct，17 项。

## ExprTypeText

类型：ExprTypeText
文件：selfhost/ct-ast/grammar/ExprTypeText.h.ct
分类：row
责任：ExprTypeText 是 selfhost/ct-ast/grammar/ExprTypeText.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 ExprTypeTextNs 提供。
不变量：不持有状态；不复制 ExprTypeTextNs 的字段；只做纯转发或名称锚点。
状态归属：ExprTypeTextNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 ExprTypeTextNs 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：ExprTypeText 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprTypeTextNs。
结构后果：保持 int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprTypeText -> ExprTypeText。

## ct_ExprTypeTextNs

类型：ct_ExprTypeTextNs
文件：selfhost/ct-ast/grammar/ExprTypeText.h.ct
分类：namespace
责任：ExprTypeTextNs 是 selfhost/ct-ast/grammar/ExprTypeText.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 ExprTypeTextNs 提供。
不变量：不持有状态；不复制 ExprTypeTextNs 的字段；只做纯转发或名称锚点。
状态归属：ExprTypeTextNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 ExprTypeTextNs 注入；不反向拥有上游宿主。
对外接口：id_char; qual_at; tnorm_text; tbase_text; tscalar; tnumeric; tclass; tstars; arg_class_text; arg_class; tnorm; tbase。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：ExprTypeTextNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprTypeTextNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_ExprTypeTextNs -> ct_ExprTypeTextNs。

## ct_ExprTypeTextSubstNs

类型：ct_ExprTypeTextSubstNs
文件：selfhost/ct-ast/grammar/ExprTypeText.h.ct
分类：namespace
责任：ExprTypeTextSubstNs 是 selfhost/ct-ast/grammar/ExprTypeText.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 ExprTypeTextSubstNs 提供。
不变量：不持有状态；不复制 ExprTypeTextSubstNs 的字段；只做纯转发或名称锚点。
状态归属：ExprTypeTextSubstNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 ExprTypeTextSubstNs 注入；不反向拥有上游宿主。
对外接口：plist_next; plist_next_text; subst_tparam; subst_tparam_text; ref_type_is_const_value; slice_array_len; inst_impl_score。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：ExprTypeTextSubstNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprTypeTextSubstNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_ExprTypeTextSubstNs -> ct_ExprTypeTextSubstNs。
