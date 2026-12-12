# DDR — CcCommand 行批 1

> S0.5-02 W1；selfhost/ct-ast/build/CcCommand.h.ct，17 项。

## CcCommand

类型：CcCommand
文件：selfhost/ct-ast/build/CcCommand.h.ct
分类：row
责任：CcCommand 是 selfhost/ct-ast/build/CcCommand.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 CcCommandNs 提供。
不变量：不持有状态；不复制 CcCommandNs 的字段；只做纯转发或名称锚点。
状态归属：CcCommandNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 CcCommandNs 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：CcCommand 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 CcCommandNs。
结构后果：保持 int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：CcCommand -> CcCommand。

## CcOptions

类型：CcOptions
文件：selfhost/ct-ast/build/CcCommand.h.ct
分类：row
责任：CcOptions 位于 selfhost/ct-ast/build/CcCommand.h.ct；字段：const char * cc, const char * std_flag, const char ** incdirs 等 12 字段；实例方法 0、static 0。
不变量：12 个字段在 CcCommandNs 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：CcCommandNs。
生命周期：随 CcCommandNs；会话/行按入口或池管理。
依赖及注入：由 CcCommandNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 CcCommandNs；view 只读。
模式：row（单元数据）。
为什么是它：CcOptions 的职责单一，放在 CcCommandNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 CcCommandNs。
结构后果：字段保持：const char * cc; const char * std_flag; const char ** incdirs; int nincdirs; const char * outdir; const char ** srcs; int nsrcs; const char ** shims; int nshims; const char * cflags; const char * ldflags; const char * out。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：CcOptions -> CcOptions。

## ct_CcCommandNs

类型：ct_CcCommandNs
文件：selfhost/ct-ast/build/CcCommand.h.ct
分类：object
责任：CcCommandNs 是 selfhost/ct-ast/build/CcCommand.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 CcCommandNs 提供。
不变量：不持有状态；不复制 CcCommandNs 的字段；只做纯转发或名称锚点。
状态归属：CcCommandNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 CcCommandNs 注入；不反向拥有上游宿主。
对外接口：cc_compose。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：CcCommandNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 CcCommandNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_CcCommandNs -> ct_CcCommandNs。
