# DDR — TypeInitRewrite 行批 1

> S0.5-02 W1；selfhost/ct-ast/semantics/TypeInitRewrite.type.ct，17 项。

## TypeInitRewrite

类型：TypeInitRewrite
文件：selfhost/ct-ast/semantics/TypeInitRewrite.type.ct
分类：row
责任：TypeInitRewrite 是 selfhost/ct-ast/semantics/TypeInitRewrite.type.ct 的 unit marker，仅 `int unused` 占位字段，无行为。
不变量：1 个字段由 TypeInitRewriteNs 方法写；外部只读。
状态归属：无自有状态（占位）；上下文由 TypeInitRewriteNs 提供。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 TypeInitRewriteNs 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：TypeInitRewrite 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeInitRewriteNs。
结构后果：保持 `int unused` 占位。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TypeInitRewrite -> TypeInitRewrite。

## TypeInitRewriteNs

类型：TypeInitRewriteNs
文件：selfhost/ct-ast/semantics/TypeInitRewrite.type.ct
分类：namespace
责任：TypeInitRewriteNs 是 selfhost/ct-ast/semantics/TypeInitRewrite.type.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有字段；不复制上游宿主字段；只做纯转发或名称锚点；进程期单例由既有 `get()` 内 function-local `static` 持有（SH-209 DG-09 阶段 II），文件作用域无持有槽。
状态归属：无自有字段状态；单例的持有槽在 `TypeInitRewriteNs::get()` 函数作用域（不计入 D-117 (a)/(b)）。
生命周期：进程期；function-local `static` 在首次 `get()` 调用时初始化（vptr 初始化器走 emitter 既有 `emit_vptr_stmts` 路径）。
依赖及注入：由 TypeInitRewrite 注入；不反向拥有上游宿主。
对外接口：get。
变化点：保持 0 字段；不新增字段/get/类型/方法；`get()` 只返回其 function-local static。
模式：0 字段静态命名空间/占位行（D-117 阶段 II 持有槽形态）。
为什么是它：TypeInitRewrite 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeInitRewriteNs。
结构后果：0 字段（空结构体/占位）；6 个 `impl TypeInitRewriteNs` 块保留 7 个 static 成员（`get`、`tc_needs_init`、`tc_type_has_array_init`、`tc_init_item_text`、`tc_rewrite_init_names`、`init_text_reserve`、`tc_rewrite_init_text`），`impl ct_TypeInitRewriteOps for TypeInitRewriteNs` 的 `tc_needs_init_rec` 仍是实例方法。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33；`tools/typeinitrewrite_state_check.py` + `test/ast/p209_typeinitrewrite_state.sh`。
C 名映射：TypeInitRewriteNs -> TypeInitRewriteNs。

## SH-209 DG-09 阶段 II 迁移记录（2026-12-29）

- `static struct TypeInitRewriteNs g_ct_TypeInitRewriteNs;`（原文件级 L47）删除；`TypeInitRewriteNs::get()` 内改为 function-local `static struct TypeInitRewriteNs type_init_rewrite_session;` 并返回其地址。`get()` 名/签名/可见性不变，未新增 get()/类型/字段/方法/`char *`/goto。
- 数字：`--class a` 0；`--class b` 111 → 110（baseline 130，ratchet ok）；`ns_stateful_types` 16 → 15（该单元迁移后无文件作用域数据）；`--register` rows=110 scan=110 diff=0。
- 台账：`docs/design/oo-global-owners.tsv` 删 `g_ct_TypeInitRewriteNs` 行；`docs/design/oo-type-spec.tsv` 两行改记持有槽；`tools/gates/source-audit-baseline.tsv` 删除该文件 H3 1 行（only-down）。
