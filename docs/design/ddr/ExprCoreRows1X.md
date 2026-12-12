# DDR — ExprCore 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.h.ct，17 项。

## ct_ExprAtom

类型：ct_ExprAtom
文件：selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.h.ct
分类：object
责任：ExprAtom 是 ExprCore 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ExprAtom 下有效 id；写者唯一。
状态归属：ExprAtom。
生命周期：随 ExprAtom；会话/行按入口或池管理。
依赖及注入：由 ExprAtom 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ExprAtom 方法；无新 get/singleton。
变化点：保持 object；写者收回 ExprAtom；view 只读。
模式：object（单元数据）。
为什么是它：ExprAtom 的职责单一，放在 ExprAtom 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprAtom。
结构后果：字段保持：struct Expr * e; struct ct_ExprTemplate * tmpl; struct ct_ExprConvert * conv; struct ct_ExprScan * scan; struct ct_ExprPostfix * postfix; struct ct_ExprChain * chain。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprAtom -> ct_ExprAtom。

## ct_ExprChain

类型：ct_ExprChain
文件：selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.h.ct
分类：session
责任：ExprChain 是 ExprCore 的session，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ExprChain 下有效 id；写者唯一。
状态归属：ExprChain。
生命周期：随 ExprChain；会话/行按入口或池管理。
依赖及注入：由 ExprChain 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ExprChain 方法；无新 get/singleton。
变化点：保持 session；写者收回 ExprChain；view 只读。
模式：session（单元数据）。
为什么是它：ExprChain 的职责单一，放在 ExprChain 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprChain。
结构后果：字段保持：struct Expr * e; struct ct_ExprTemplate * tmpl; struct ct_ExprConvert * conv; struct ct_ExprScan * scan; struct ct_ExprAtom * atom; struct ct_ExprPostfix * postfix。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprChain -> ct_ExprChain。

## ct_ExprConvert

类型：ct_ExprConvert
文件：selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.h.ct
分类：object
责任：ExprConvert 是 ExprCore 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ExprConvert 下有效 id；写者唯一。
状态归属：ExprConvert。
生命周期：随 ExprConvert；会话/行按入口或池管理。
依赖及注入：由 ExprConvert 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ExprConvert 方法；无新 get/singleton。
变化点：保持 object；写者收回 ExprConvert；view 只读。
模式：object（单元数据）。
为什么是它：ExprConvert 的职责单一，放在 ExprConvert 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprConvert。
结构后果：字段保持：struct Expr * e; struct ct_ExprTemplate * tmpl; struct ct_ExprScan * scan; struct ct_ExprAtom * atom; struct ct_ExprPostfix * postfix; struct ct_ExprChain * chain。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprConvert -> ct_ExprConvert。

## ct_ExprPostfix

类型：ct_ExprPostfix
文件：selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.h.ct
分类：object
责任：ExprPostfix 是 ExprCore 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ExprPostfix 下有效 id；写者唯一。
状态归属：ExprPostfix。
生命周期：随 ExprPostfix；会话/行按入口或池管理。
依赖及注入：由 ExprPostfix 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ExprPostfix 方法；无新 get/singleton。
变化点：保持 object；写者收回 ExprPostfix；view 只读。
模式：object（单元数据）。
为什么是它：ExprPostfix 的职责单一，放在 ExprPostfix 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprPostfix。
结构后果：字段保持：struct Expr *e; struct ct_ExprTemplate *tmpl; struct ct_ExprConvert *conv; struct ct_ExprScan *scan; struct ct_ExprAtom *atom; struct ct_ExprChain *chain。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprPostfix -> ct_ExprPostfix。

## ct_ExprScan

类型：ct_ExprScan
文件：selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.h.ct
分类：object
责任：ExprScan 是 ExprCore 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ExprScan 下有效 id；写者唯一。
状态归属：ExprScan。
生命周期：随 ExprScan；会话/行按入口或池管理。
依赖及注入：由 ExprScan 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ExprScan 方法；无新 get/singleton。
变化点：保持 object；写者收回 ExprScan；view 只读。
模式：object（单元数据）。
为什么是它：ExprScan 的职责单一，放在 ExprScan 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprScan。
结构后果：字段保持：struct Expr *e; const char *vararg_warned[64]; int nvararg_warned; struct ct_ExprTemplate *tmpl; struct ct_ExprConvert *conv; struct ct_ExprAtom *atom; struct ct_ExprPostfix *postf。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprScan -> ct_ExprScan。

## ct_ExprTemplate

类型：ct_ExprTemplate
文件：selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.h.ct
分类：object
责任：ExprTemplate 是 ExprCore 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ExprTemplate 下有效 id；写者唯一。
状态归属：ExprTemplate。
生命周期：随 ExprTemplate；会话/行按入口或池管理。
依赖及注入：由 ExprTemplate 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ExprTemplate 方法；无新 get/singleton。
变化点：保持 object；写者收回 ExprTemplate；view 只读。
模式：object（单元数据）。
为什么是它：ExprTemplate 的职责单一，放在 ExprTemplate 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprTemplate。
结构后果：字段保持：struct Expr *e; struct ct_ExprConvert *conv; struct ct_ExprScan *scan; struct ct_ExprAtom *atom; struct ct_ExprPostfix *postfix; struct ct_ExprChain *chain。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprTemplate -> ct_ExprTemplate。
