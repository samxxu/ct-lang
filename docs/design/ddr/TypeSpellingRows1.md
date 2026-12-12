# DDR — TypeSpelling 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/TypeSpelling.h.ct，17 项。

## TypeSpelling

类型：TypeSpelling
文件：selfhost/ct-ast/grammar/TypeSpelling.h.ct
分类：row
责任：TypeSpelling 位于 selfhost/ct-ast/grammar/TypeSpelling.h.ct；字段：const char *fnptr_name, const char *fnptr_dims, int fnptr_state 等 14 字段；实例方法 0、static 0。
不变量：14 个字段在 ct_ExprTypeParse 生命周期内一致；计数/容量成对；写者唯一。
状态归属：ct_ExprTypeParse。
生命周期：随 ct_ExprTypeParse；会话/行按入口或池管理。
依赖及注入：由 ct_ExprTypeParse 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 ct_ExprTypeParse；view 只读。
模式：row（单元数据）。
为什么是它：TypeSpelling 的职责单一，放在 ct_ExprTypeParse 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_ExprTypeParse。
结构后果：字段保持：const char *fnptr_name; const char *fnptr_dims; int fnptr_state; int functor_depth; int saw_atomic; int saw_trait; const char *decl_prefix; const char *inst_canon; const char **qseg; int qsegcap; int type_depth; const char *in_generic_bound; const char *last_bare_tag; int type_no_ptr。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TypeSpelling -> TypeSpelling。
