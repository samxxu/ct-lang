# DDR — SymbolsTypeText 行批 1

> S0.5-02 W1；selfhost/ct-ast/symbols/SymbolsTypeText.h.ct，17 项。

## SymbolsTypeText

类型：SymbolsTypeText
文件：selfhost/ct-ast/symbols/SymbolsTypeText.h.ct
分类：row
责任：SymbolsTypeText 是 selfhost/ct-ast/symbols/SymbolsTypeText.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 TypeTextNs 提供。
不变量：不持有状态；不复制 TypeTextNs 的字段；只做纯转发或名称锚点。
状态归属：TypeTextNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 TypeTextNs 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：SymbolsTypeText 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeTextNs。
结构后果：保持 int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：SymbolsTypeText -> SymbolsTypeText。

## ct_TypeInstNs

类型：ct_TypeInstNs
文件：selfhost/ct-ast/symbols/SymbolsTypeText.h.ct
分类：namespace
责任：TypeInstNs 是 selfhost/ct-ast/symbols/SymbolsTypeText.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 TypeInstNs 提供。
不变量：不持有状态；不复制 TypeInstNs 的字段；只做纯转发或名称锚点。
状态归属：TypeInstNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 TypeInstNs 注入；不反向拥有上游宿主。
对外接口：rows_reserve; text_rows_reserve; inst_arg_count; enc_one_text; inst_encode_text; inst_encode; row_set; inst_split; impl_pat_split; enc_one; type_key_low。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：TypeInstNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeInstNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_TypeInstNs -> ct_TypeInstNs。

## ct_TypeTextNs

类型：ct_TypeTextNs
文件：selfhost/ct-ast/symbols/SymbolsTypeText.h.ct
分类：namespace
责任：TypeTextNs 是 selfhost/ct-ast/symbols/SymbolsTypeText.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 TypeTextNs 提供。
不变量：不持有状态；不复制 TypeTextNs 的字段；只做纯转发或名称锚点。
状态归属：TypeTextNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 TypeTextNs 注入；不反向拥有上游宿主。
对外接口：word_char; tag_prefix; adt_strip; adt_strip_text; generic_subst; generic_subst_text; type_canon; type_canon_text; is_container; is_string_value; impl_arg_canon; meth_host_key。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：TypeTextNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeTextNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_TypeTextNs -> ct_TypeTextNs。
