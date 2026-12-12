# DDR — CallTemps 行批 1

> S0.5-02 W1；selfhost/ct-ast/ast/CallTemps.h.ct，17 项。

## CallTemps

类型：CallTemps
文件：selfhost/ct-ast/ast/CallTemps.h.ct
分类：row
责任：CallTemps 位于 selfhost/ct-ast/ast/CallTemps.h.ct；字段：struct ct_OutConv outconv[32], int noutconv, struct ct_ArgTemp argtemp[512] 等 4 字段；实例方法 0、static 0。
不变量：4 个字段在 CallTemps 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：CallTemps。
生命周期：随 CallTemps；会话/行按入口或池管理。
依赖及注入：由 CallTemps 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 CallTemps；view 只读。
模式：row（单元数据）。
为什么是它：CallTemps 的职责单一，放在 CallTemps 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 CallTemps。
结构后果：字段保持：struct ct_OutConv outconv[32]; int noutconv; struct ct_ArgTemp argtemp[512]; int nargtemp。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：CallTemps -> CallTemps。

## ct_ArgTemp

类型：ct_ArgTemp
文件：selfhost/ct-ast/ast/CallTemps.h.ct
分类：row
责任：ArgTemp 位于 selfhost/ct-ast/ast/CallTemps.h.ct；字段：int call, int actual, int temp 等 5 字段；实例方法 0、static 0。
不变量：5 个字段在 CallTemps 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：CallTemps。
生命周期：随 CallTemps；会话/行按入口或池管理。
依赖及注入：由 CallTemps 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 CallTemps；view 只读。
模式：row（单元数据）。
为什么是它：ArgTemp 的职责单一，放在 CallTemps 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 CallTemps。
结构后果：字段保持：int call; int actual; int temp; const char *type; const char *ret。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_ArgTemp -> ct_ArgTemp。

## ct_CallTempsNs

类型：ct_CallTempsNs
文件：selfhost/ct-ast/ast/CallTemps.h.ct
分类：object
责任：CallTemps 位于 selfhost/ct-ast/ast/CallTemps.h.ct；字段：struct ct_OutConv outconv[32], int noutconv, struct ct_ArgTemp argtemp[512] 等 4 字段；实例方法 7、static 0。
不变量：4 个字段在 CallTemps 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：CallTemps。
生命周期：随 CallTemps；会话/行按入口或池管理。
依赖及注入：由 CallTemps 注入；不反向拥有上游宿主。
对外接口：calltemps_nargtemp, calltemps_set_nargtemp, calltemps_noutconv, calltemps_set_noutconv, calltemps_argtemp_at, calltemps_outconv_at, calltemps_reset。
变化点：保持 object；写者收回 CallTemps；view 只读。
模式：object（单元数据）。
为什么是它：CallTemps 的职责单一，放在 CallTemps 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 CallTemps。
结构后果：字段保持：struct ct_OutConv outconv[32]; int noutconv; struct ct_ArgTemp argtemp[512]; int nargtemp。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_CallTempsNs -> ct_CallTempsNs。

## ct_OutConv

类型：ct_OutConv
文件：selfhost/ct-ast/ast/CallTemps.h.ct
分类：row
责任：OutConv 位于 selfhost/ct-ast/ast/CallTemps.h.ct；字段：int call, int actual, int temp 等 7 字段；实例方法 0、static 0。
不变量：7 个字段在 CallTemps 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：CallTemps。
生命周期：随 CallTemps；会话/行按入口或池管理。
依赖及注入：由 CallTemps 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 CallTemps；view 只读。
模式：row（单元数据）。
为什么是它：OutConv 的职责单一，放在 CallTemps 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 CallTemps。
结构后果：字段保持：int call; int actual; int temp; int fwd; int writeback; const char * formal; const char * ret。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_OutConv -> ct_OutConv。
