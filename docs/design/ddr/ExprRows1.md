# DDR — Expr 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/Expr.h.ct，17 项。

## ct_ExprNs

类型：ct_ExprNs
文件：selfhost/ct-ast/grammar/Expr.h.ct
分类：namespace
责任：ExprNs 是 selfhost/ct-ast/grammar/Expr.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 ExprNs 提供。
不变量：不持有状态；不复制 ExprNs 的字段；只做纯转发或名称锚点。
状态归属：ExprNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 ExprNs 注入；不反向拥有上游宿主。
对外接口：tmpl_path_dot; tmpl_type_key; strview_type_is; cast_qualifier_word; cast_word_is; cast_scalar_word; cast_trim_lead; cast_trim_tail; cast_scalar_spelling; cast_std_opaque。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：ExprNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_ExprNs -> ct_ExprNs。
