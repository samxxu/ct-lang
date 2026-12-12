# DDR — PkgIndex 行批 1

> S0.5-02 W1；selfhost/ct-ast/pkg/PkgIndex.h.ct，17 项。

## PkgIndex

类型：PkgIndex
文件：selfhost/ct-ast/pkg/PkgIndex.h.ct
分类：row
责任：PkgIndex 是 selfhost/ct-ast/pkg/PkgIndex.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 IndexModelNs 提供。
不变量：不持有状态；不复制 IndexModelNs 的字段；只做纯转发或名称锚点。
状态归属：IndexModelNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 IndexModelNs 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：PkgIndex 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 IndexModelNs。
结构后果：保持 int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：PkgIndex -> PkgIndex。

## ct_IndexModelNs

类型：ct_IndexModelNs
文件：selfhost/ct-ast/pkg/PkgIndex.h.ct
分类：namespace
责任：IndexModelNs 是 selfhost/ct-ast/pkg/PkgIndex.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 IndexModelNs 提供。
不变量：不持有状态；不复制 IndexModelNs 的字段；只做纯转发或名称锚点。
状态归属：IndexModelNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 IndexModelNs 注入；不反向拥有上游宿主。
对外接口：index_err_add;index_json_err_list;index_json_str;index_io_fail;index_name_ok;index_version_ok。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：IndexModelNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 IndexModelNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_IndexModelNs -> ct_IndexModelNs。
