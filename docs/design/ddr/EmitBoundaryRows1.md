# DDR — EmitBoundary 行批 1

> S0.5-02 W1；selfhost/ct-ast/build/EmitBoundary.type.ct，17 项。
> DG-09 阶段 II 首片（D-117 (b)，2026-12-29）后：文件作用域
> `static struct EntryWriter g_entry;` 已删除；唯一 bound writer 由既有
> `EmitBoundaryRun` 的 private static `entry_writer()` 内 function-local
> `static` 持有（函数作用域，不计入 (a)/(b)）；`(b)` 130 → 129，
> 文件作用域数据定义 = 0。未新增类型、未改 `EntryWriter` 方法面。

## EmitBoundary

类型：EmitBoundary
文件：selfhost/ct-ast/build/EmitBoundary.type.ct
分类：row
责任：EmitBoundary 是 selfhost/ct-ast/build/EmitBoundary.type.ct 的 unit marker，仅 `int unused` 占位字段，无行为。
不变量：1 个字段由 EmitBoundaryRun 方法写；外部只读。
状态归属：无自有状态（占位）；上下文由 EmitBoundaryRun 提供。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 EmitBoundaryRun 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：EmitBoundary 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EmitBoundaryRun。
结构后果：保持 `int unused` 占位。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：EmitBoundary -> EmitBoundary。

## EmitBoundaryCfg

类型：EmitBoundaryCfg
文件：selfhost/ct-ast/build/EmitBoundary.type.ct
分类：namespace
责任：EmitBoundaryCfg 是 selfhost/ct-ast/build/EmitBoundary.type.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 EmitBoundaryRun 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：EmitBoundaryCfg 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EmitBoundaryRun。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：EmitBoundaryCfg -> EmitBoundaryCfg。

## EmitBoundaryPlan

类型：EmitBoundaryPlan
文件：selfhost/ct-ast/build/EmitBoundary.type.ct
分类：namespace
责任：EmitBoundaryPlan 是 selfhost/ct-ast/build/EmitBoundary.type.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 EmitBoundaryRun 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：EmitBoundaryPlan 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EmitBoundaryRun。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：EmitBoundaryPlan -> EmitBoundaryPlan。

## EmitBoundaryRun

类型：EmitBoundaryRun
文件：selfhost/ct-ast/build/EmitBoundary.type.ct
分类：namespace
责任：EmitBoundaryRun 是 boundary 的运行面 companion：9 个发布静态方法（program/header/map/model/unit/unit_header/last_error/error_line/error_col）转发到唯一的 bound EntryWriter；另有 private static `entry_writer()` 以 function-local `static struct EntryWriter` 持有该实例（D-117 (b) 首片）。
不变量：文件作用域无数据定义；bound writer 唯一且为进程期单例；9 个发布方法名/签名不变；不复制任何 EntryWriter 字段到 boundary。
状态归属：EmitBoundaryRun 经 `entry_writer()` 的函数作用域静态持有 EntryWriter 实例。
生命周期：进程期单例（`entry_writer()` 内 function-local static）。
依赖及注入：上游 `EmitBoundaryCfg`/`EmitBoundaryPlan`/`EmitBoundaryRun` 的静态面经 `entry_writer()` 取得同一实例；不反向拥有上游宿主。
对外接口：program;header;map;model;unit;unit_header;last_error;error_line;error_col（`entry_writer` 为 private static）。
变化点：不新增文件作用域持有槽/类型；不把 static 方法改为经实例句柄调用（D-116）；不新增 `EntryWriter::get()`（type-cap 69 方法只降不增）。
模式：singleton-instance（function-local static）。
为什么是它：EmitBoundaryRun 是既有 companion，`entry_writer()` 的函数作用域静态满足 D-117 形态优先且不涨 (b)/type-cap。
为什么不是更简单写法：文件作用域值/句柄会新增 (b) 行；给 EntryWriter 加 get() 会把 pinned 方法数抬到 70。
为什么不是别的模式：不新增类型；不把 9 个发布方法改成实例方法（超出本片范围）。
结构后果：0 字段；新增一个 private static 方法，方法总数 9 → 10（无 type-cap pin，≤ 12 帽）。
测试策略：`tools/emitboundary_state_check.py`；`test/ast/p209_emitboundary_instance.sh`；check-ast / check-seed 全绿。
C 名映射：EmitBoundaryRun -> EmitBoundaryRun。
