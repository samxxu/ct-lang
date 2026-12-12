# DDR — DiagApi 行批 1

> S0.5-02 W1；selfhost/ct-ast/semantics/DiagApi.h.ct，17 项。

## DiagApi

类型：DiagApi
文件：selfhost/ct-ast/semantics/DiagApi.h.ct
分类：row
责任：DiagApi 是 selfhost/ct-ast/semantics/DiagApi.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 DiagApiNs 提供。
不变量：不持有状态；不复制 DiagApiNs 的字段；只做纯转发或名称锚点。
状态归属：DiagApiNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 DiagApiNs 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：DiagApi 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 DiagApiNs。
结构后果：保持 int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：DiagApi -> DiagApi。

## ct_DiagApiNs

类型：ct_DiagApiNs
文件：selfhost/ct-ast/semantics/DiagApi.h.ct
分类：namespace
责任：DiagApiNs 是 selfhost/ct-ast/semantics/DiagApi.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 DiagApiNs 提供。
不变量：不持有状态；不复制 DiagApiNs 的字段；只做纯转发或名称锚点。
状态归属：DiagApiNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 DiagApiNs 注入；不反向拥有上游宿主。
对外接口：diagapi_emit,diagapi_nsem,diagapi_nwarn,diagapi_leaks_failed,diagapi_set_codes,diagapi_set_leaks_error,diagapi_set_strict,diagapi_set_types_level。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：DiagApiNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 DiagApiNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_DiagApiNs -> ct_DiagApiNs。

## ct_DiagWarnNs

类型：ct_DiagWarnNs
文件：selfhost/ct-ast/semantics/DiagApi.h.ct
分类：namespace
责任：DiagWarnNs 是 selfhost/ct-ast/semantics/DiagApi.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 DiagWarnNs 提供。
不变量：不持有状态；不复制 DiagWarnNs 的字段；只做纯转发或名称锚点。
状态归属：DiagWarnNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 DiagWarnNs 注入；不反向拥有上游宿主。
对外接口：diagapi_sem_error,diagapi_sem_note,diagapi_type_warn,diagapi_cycle_warn,diagapi_cycle_limit_warn,diagapi_std_shadow_warn。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：DiagWarnNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 DiagWarnNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_DiagWarnNs -> ct_DiagWarnNs。
