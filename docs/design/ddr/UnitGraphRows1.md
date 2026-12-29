# DDR — UnitGraph 行批 1

> S0.5-02 W1；selfhost/ct-ast/build/UnitGraph.type.ct，17 项。

## UnitGraph

类型：UnitGraph
文件：selfhost/ct-ast/build/UnitGraph.type.ct
分类：row
责任：UnitGraph 位于 selfhost/ct-ast/build/UnitGraph.type.ct；字段：struct Unit *units, int n。
不变量：2 个字段由 UnitGraphNs 方法写；外部只读。
状态归属：UnitGraphNs。
生命周期：随 UnitGraphNs；会话/行按入口或池管理。
依赖及注入：由 UnitGraphNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 UnitGraphNs；view 只读。
模式：row（单元数据）。
为什么是它：UnitGraph 的职责单一，放在 UnitGraphNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 UnitGraphNs。
结构后果：字段保持：struct Unit *units; int n。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：UnitGraph -> UnitGraph。

## ct_UnitGraphNs

类型：ct_UnitGraphNs
文件：selfhost/ct-ast/build/UnitGraph.type.ct
分类：namespace
责任：ct_UnitGraphNs 是 selfhost/ct-ast/build/UnitGraph.type.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 UnitGraphNs 注入；不反向拥有上游宿主。
对外接口：unitgraph_reaches; unitgraph_cache_order。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：UnitGraphNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 UnitGraphNs。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_UnitGraphNs -> ct_UnitGraphNs。

## UnitGraphNsRec

类型：UnitGraphNsRec
文件：selfhost/ct-ast/build/UnitGraph.type.ct
分类：namespace
责任：UnitGraphNsRec 是 selfhost/ct-ast/build/UnitGraph.type.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 UnitGraphNsRec 注入；不反向拥有上游宿主。
对外接口：get。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：UnitGraphNsRec 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 UnitGraphNsRec。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：UnitGraphNsRec -> UnitGraphNsRec。

## SH-209 DG-09 阶段 II 第二十三片（`UnitGraphNsRec` 的持有槽）

- 迁移前：`static struct UnitGraphNsRec g_ct_UnitGraphNsRec;`（`UnitGraph.type.ct` L88，
  D-117 (b) 文件作用域值定义）是唯一实例，`UnitGraphNsRec::get()` 返回其地址。
- 迁移后：该文件作用域定义删除；同一进程期实例由既有 `UnitGraphNsRec::get()` 内
  function-local `static struct UnitGraphNsRec unit_graph_ns_rec_session;` 持有并返回。
  函数作用域按 D-117 口径不计入 (a)/(b)，不新增文件作用域持有槽。
- 不变：`UnitGraphNsRec::get()` 名/签名/可见性、`impl UnitGraphNsRec` 只有 `get()`、
  `impl UnitGraph` 的两个 static 查询与 2 个字段、`ct_UnitGraphNsRecOps` 的唯一实例
  方法 `unitgraph_cache_order_rec`、0 字段布局、`UnitGraphNsRec` 的 trait impl 与 vptr
  初始化路径（`emit_vptr_stmts`）。未新增 `get()`/类型/字段/方法/`char *`/goto，
  无 D-116 形态，未改 `--emit-c` 产物集/ABI。
- 验证：`tools/unitgraph_state_check.py` + `test/ast/p209_unitgraph_state.sh`；
  `--class b` 109 → 108、`--register` rows=108 scan=108 diff=0、`ns_stateful_types` 15
  不变；seed 两段自举重签并 `check-seed`；行为夹具 `p69_unitgraph` / `lang53_cache` /
  `sh183_cache_key_a0` / `cap_text` / `cap_path_real`。
