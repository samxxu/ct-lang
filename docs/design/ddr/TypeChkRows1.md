# DDR — TypeChk 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/TypeChk.h.ct，17 项。

## TypeChk

类型：TypeChk
文件：selfhost/ct-ast/grammar/TypeChk.h.ct
分类：row
责任：TypeChk 是 selfhost/ct-ast/grammar/TypeChk.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 ct_TypeChkNs 提供。
不变量：不持有状态；不复制 ct_TypeChkNs 的字段；只做纯转发或名称锚点。
状态归属：ct_TypeChkNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 ct_TypeChkNs (`static struct ct_ChkHost *g_chk;`); row 481 merge target TypeChk 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：TypeChk 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_TypeChkNs (`static struct ct_ChkHost *g_chk;`); row 481 merge target TypeChk。
结构后果：保持 int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TypeChk -> TypeChk。

## ct_ChkHost

类型：ct_ChkHost
文件：selfhost/ct-ast/grammar/TypeChk.h.ct
分类：row
责任：ChkHost 位于 selfhost/ct-ast/grammar/TypeChk.h.ct；字段：void *ctx, int (*type)(void *ctx, int n, char *out, int cap, int *is_zero), const char *(*type_text)(void *ctx, int n, int *is_zero) 等 7 字段；实例方法 0、static 0。
不变量：7 个字段在 ct_ExprTypesNs 生命周期内一致；计数/容量成对；写者唯一。
状态归属：ct_ExprTypesNs。
生命周期：随 ct_ExprTypesNs；会话/行按入口或池管理。
依赖及注入：由 ct_ExprTypesNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 ct_ExprTypesNs；view 只读。
模式：row（单元数据）。
为什么是它：ChkHost 的职责单一，放在 ct_ExprTypesNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_ExprTypesNs。
结构后果：字段保持：void *ctx; int (*type)(void *ctx, int n, char *out, int cap, int *is_zero); const char *(*type_text)(void *ctx, int n, int *is_zero); int (*assignable)(void *ctx, const char *formal, const char *actual, int is_zero, int diag); int (*mcall_args)(void *ctx, const char *ibase, const char *fname, int args); int (*callptr_args)(void *ctx, const char *ftype, const char *callee, int args, struct Pos srcpos); int (*brace_init)(void *ctx, const char *type, const char *raw, struct Pos srcpos)。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_ChkHost -> ct_ChkHost。

## ct_ChkPos

类型：ct_ChkPos
文件：selfhost/ct-ast/grammar/TypeChk.h.ct
分类：object
责任：ChkPos 位于 selfhost/ct-ast/grammar/TypeChk.h.ct；字段：int line, int col, int arg；实例方法 12、static 0。
不变量：3 个字段在 ChkPos 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ChkPos。
生命周期：随 ChkPos；会话/行按入口或池管理。
依赖及注入：由 ChkPos 注入；不反向拥有上游宿主。
对外接口：chk_assignable, chk_bind, chk_brace_init, chk_callptr_args, chk_mcall_args, chk_pos_arg, chk_pos_col, chk_pos_line, chk_pos_set, chk_set_arg, chk_type, chk_type_text。
变化点：保持 object；写者收回 ChkPos；view 只读。
模式：object（单元数据）。
为什么是它：ChkPos 的职责单一，放在 ChkPos 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ChkPos。
结构后果：字段保持：int line; int col; int arg。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_ChkPos -> ct_ChkPos。
