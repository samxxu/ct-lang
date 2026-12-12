# DDR — BuildApi 行批 1

> S0.5-02 W1；selfhost/ct-ast/program/BuildApi.h.ct，17 项。

## BuildApi

类型：BuildApi
文件：selfhost/ct-ast/program/BuildApi.h.ct
分类：row
责任：BuildApi 是 selfhost/ct-ast/program/BuildApi.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 BuildApiNs 提供。
不变量：不持有状态；不复制 BuildApiNs 的字段；只做纯转发或名称锚点。
状态归属：BuildApiNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 BuildApiNs 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：BuildApi 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 BuildApiNs。
结构后果：保持 int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：BuildApi -> BuildApi。

## ct_BuildApiNs

类型：ct_BuildApiNs
文件：selfhost/ct-ast/program/BuildApi.h.ct
分类：namespace
责任：BuildApiNs 是 selfhost/ct-ast/program/BuildApi.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 BuildApiNs 提供。
不变量：不持有状态；不复制 BuildApiNs 的字段；只做纯转发或名称锚点。
状态归属：BuildApiNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 BuildApiNs 注入；不反向拥有上游宿主。
对外接口：prog_dup;prog_alloc;prog_pos;prog_intern;prog_intern_len;prog_intern_join;prog_stable_path。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：BuildApiNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 BuildApiNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_BuildApiNs -> ct_BuildApiNs。

## ct_BuildTextNs

类型：ct_BuildTextNs
文件：selfhost/ct-ast/program/BuildApi.h.ct
分类：namespace
责任：BuildTextNs 是 selfhost/ct-ast/program/BuildApi.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 BuildTextNs 提供。
不变量：不持有状态；不复制 BuildTextNs 的字段；只做纯转发或名称锚点。
状态归属：BuildTextNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 BuildTextNs 注入；不反向拥有上游宿主。
对外接口：prog_text_init;prog_text_reset;prog_text_dup;prog_text_cat;prog_text_quote;prog_text_free。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：BuildTextNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 BuildTextNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_BuildTextNs -> ct_BuildTextNs。
