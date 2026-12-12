# DDR — EmitterText 行批 1

> S0.5-02 W1；selfhost/ct-ast/emit/EmitterText.h.ct，17 项。

## EmitterText

类型：EmitterText
文件：selfhost/ct-ast/emit/EmitterText.h.ct
分类：row
责任：EmitterText 是 selfhost/ct-ast/emit/EmitterText.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 EmitTextNs 提供。
不变量：不持有状态；不复制 EmitTextNs 的字段；只做纯转发或名称锚点。
状态归属：EmitTextNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 EmitTextNs 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：EmitterText 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EmitTextNs。
结构后果：保持 int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：EmitterText -> EmitterText。

## ct_EmitTextNs

类型：ct_EmitTextNs
文件：selfhost/ct-ast/emit/EmitterText.h.ct
分类：namespace
责任：EmitTextNs 是 selfhost/ct-ast/emit/EmitterText.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 EmitTextNs 提供。
不变量：不持有状态；不复制 EmitTextNs 的字段；只做纯转发或名称锚点。
状态归属：EmitTextNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 EmitTextNs 注入；不反向拥有上游宿主。
对外接口：dims,hoist,prefix,has_word,is_place,view_ret,has_adt,has_elem_groups,ret_ctype。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：EmitTextNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EmitTextNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_EmitTextNs -> ct_EmitTextNs。
