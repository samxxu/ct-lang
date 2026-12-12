# DDR — SourceScan 行批 1

> S0.5-02 W1；selfhost/ct-ast/cli/SourceScan.h.ct，17 项。

## SourceScan

类型：SourceScan
文件：selfhost/ct-ast/cli/SourceScan.h.ct
分类：row
责任：SourceScan 是 selfhost/ct-ast/cli/SourceScan.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 SourceScanNs 提供。
不变量：不持有状态；不复制 SourceScanNs 的字段；只做纯转发或名称锚点。
状态归属：SourceScanNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 SourceScanNs 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：SourceScan 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 SourceScanNs。
结构后果：保持 int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：SourceScan -> SourceScan。

## ct_SourceScanNs

类型：ct_SourceScanNs
文件：selfhost/ct-ast/cli/SourceScan.h.ct
分类：namespace
责任：SourceScanNs 是 selfhost/ct-ast/cli/SourceScan.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 SourceScanNs 提供。
不变量：不持有状态；不复制 SourceScanNs 的字段；只做纯转发或名称锚点。
状态归属：SourceScanNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 SourceScanNs 注入；不反向拥有上游宿主。
对外接口：file_has_import;src_has_word;src_has_prefix;src_id0;src_idc;src_recv_after;src_has_str_recv;src_has_new_expr;src_skip_ws_com;src_has_Box_type;src_declares_Box;layer_wanted。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：SourceScanNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 SourceScanNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_SourceScanNs -> ct_SourceScanNs。
