# DDR — TypeChk 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/TypeChk.h.ct，17 项。

## TypeChk

类型：TypeChk
文件：selfhost/ct-ast/grammar/TypeChk.h.ct
分类：row
责任：TypeChk 是 TypeChk 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_TypeChkNs (`static struct ct_ChkHost *g_chk;`); row 481 merge target TypeChk 下有效 id；写者唯一。
状态归属：ct_TypeChkNs (`static struct ct_ChkHost *g_chk;`); row 481 merge target TypeChk。
生命周期：随 ct_TypeChkNs (`static struct ct_ChkHost *g_chk;`); row 481 merge target TypeChk；会话/行按入口或池管理。
依赖及注入：由 ct_TypeChkNs (`static struct ct_ChkHost *g_chk;`); row 481 merge target TypeChk 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ct_TypeChkNs (`static struct ct_ChkHost *g_chk;`); row 481 merge target TypeChk 方法；无新 get/singleton。
变化点：保持 row；写者收回 ct_TypeChkNs (`static struct ct_ChkHost *g_chk;`); row 481 merge target TypeChk；view 只读。
模式：row（单元数据）。
为什么是它：TypeChk 的职责单一，放在 ct_TypeChkNs (`static struct ct_ChkHost *g_chk;`); row 481 merge target TypeChk 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_TypeChkNs (`static struct ct_ChkHost *g_chk;`); row 481 merge target TypeChk。
结构后果：字段保持：int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TypeChk -> TypeChk。

## ct_ChkHost

类型：ct_ChkHost
文件：selfhost/ct-ast/grammar/TypeChk.h.ct
分类：row
责任：ChkHost 是 TypeChk 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_ExprTypesNs 下有效 id；写者唯一。
状态归属：ct_ExprTypesNs。
生命周期：随 ct_ExprTypesNs；会话/行按入口或池管理。
依赖及注入：由 ct_ExprTypesNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ct_ExprTypesNs 方法；无新 get/singleton。
变化点：保持 row；写者收回 ct_ExprTypesNs；view 只读。
模式：row（单元数据）。
为什么是它：ChkHost 的职责单一，放在 ct_ExprTypesNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_ExprTypesNs。
结构后果：字段保持：void *ctx; int (*type)(void *ctx, int n, char *out, int cap, int *is_zero); const char *(*type_text)(void *ctx, int n, int *is_zero); int (*assignable)(void *ctx, const char *forma。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ChkHost -> ct_ChkHost。

## ct_ChkPos

类型：ct_ChkPos
文件：selfhost/ct-ast/grammar/TypeChk.h.ct
分类：object
责任：ChkPos 是 TypeChk 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ChkPos 下有效 id；写者唯一。
状态归属：ChkPos。
生命周期：随 ChkPos；会话/行按入口或池管理。
依赖及注入：由 ChkPos 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ChkPos 方法；无新 get/singleton。
变化点：保持 object；写者收回 ChkPos；view 只读。
模式：object（单元数据）。
为什么是它：ChkPos 的职责单一，放在 ChkPos 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ChkPos。
结构后果：字段保持：int line; int col; int arg。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ChkPos -> ct_ChkPos。
