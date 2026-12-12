# DDR — Build/Pkg/Diag/Lex 行批 6

> S0.5-02 W1，17 项。

## ct_PkgShaNsRec

类型：ct_PkgShaNsRec
文件：selfhost/ct-ast/pkg/PkgStore.h.ct
分类：object
责任：PkgShaNsRec 是 PkgStore.h.ct 的object，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 PkgShaNsRec 下有效 id；写者唯一。
状态归属：PkgShaNsRec。
生命周期：随 PkgShaNsRec；会话/行按入口或池管理。
依赖及注入：由 PkgShaNsRec 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 PkgShaNsRec 方法；无新 get/singleton。
变化点：保持 object；写者收回 PkgShaNsRec；view 只读。
模式：object（子系统数据）。
为什么是它：PkgShaNsRec 的职责单一，放在 PkgShaNsRec 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgShaNsRec。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：PkgShaNsRec -> ct_PkgShaNsRec。

## ct_PkgStoreNs

类型：ct_PkgStoreNs
文件：selfhost/ct-ast/pkg/PkgStore.h.ct
分类：object
责任：PkgStoreNs 是 PkgStore.h.ct 的object，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_PkgStoreNs (shared-state.tsv:26 owner of g_pkg; storage is the `Pkg g_pkg` instance, not a PkgStore field) 下有效 id；写者唯一。
状态归属：ct_PkgStoreNs (shared-state.tsv:26 owner of g_pkg; storage is the `Pkg g_pkg` instance, not a PkgStore field)。
生命周期：随 ct_PkgStoreNs (shared-state.tsv:26 owner of g_pkg; storage is the `Pkg g_pkg` instance, not a PkgStore field)；会话/行按入口或池管理。
依赖及注入：由 ct_PkgStoreNs (shared-state.tsv:26 owner of g_pkg; storage is the `Pkg g_pkg` instance, not a PkgStore field) 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 ct_PkgStoreNs (shared-state.tsv:26 owner of g_pkg; storage is the `Pkg g_pkg` instance, not a PkgStore field) 方法；无新 get/singleton。
变化点：保持 object；写者收回 ct_PkgStoreNs (shared-state.tsv:26 owner of g_pkg; storage is the `Pkg g_pkg` instance, not a PkgStore field)；view 只读。
模式：object（子系统数据）。
为什么是它：PkgStoreNs 的职责单一，放在 ct_PkgStoreNs (shared-state.tsv:26 owner of g_pkg; storage is the `Pkg g_pkg` instance, not a PkgStore field) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PkgStoreNs (shared-state.tsv:26 owner of g_pkg; storage is the `Pkg g_pkg` instance, not a PkgStore field)。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：PkgStoreNs -> ct_PkgStoreNs。

## ct_PkgStoreNsRec

类型：ct_PkgStoreNsRec
文件：selfhost/ct-ast/pkg/PkgStore.h.ct
分类：object
责任：PkgStoreNsRec 是 PkgStore.h.ct 的object，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 PkgStoreNsRec 下有效 id；写者唯一。
状态归属：PkgStoreNsRec。
生命周期：随 PkgStoreNsRec；会话/行按入口或池管理。
依赖及注入：由 PkgStoreNsRec 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 PkgStoreNsRec 方法；无新 get/singleton。
变化点：保持 object；写者收回 PkgStoreNsRec；view 只读。
模式：object（子系统数据）。
为什么是它：PkgStoreNsRec 的职责单一，放在 PkgStoreNsRec 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgStoreNsRec。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：PkgStoreNsRec -> ct_PkgStoreNsRec。

## ct_PkgTextBufNs

类型：ct_PkgTextBufNs
文件：selfhost/ct-ast/pkg/PkgText.h.ct
分类：object
责任：PkgTextBufNs 是 PkgText.h.ct 的object，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 PkgTextBufNs 下有效 id；写者唯一。
状态归属：PkgTextBufNs。
生命周期：随 PkgTextBufNs；会话/行按入口或池管理。
依赖及注入：由 PkgTextBufNs 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 PkgTextBufNs 方法；无新 get/singleton。
变化点：保持 object；写者收回 PkgTextBufNs；view 只读。
模式：object（子系统数据）。
为什么是它：PkgTextBufNs 的职责单一，放在 PkgTextBufNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgTextBufNs。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：PkgTextBufNs -> ct_PkgTextBufNs。

## ct_PkgTextNs

类型：ct_PkgTextNs
文件：selfhost/ct-ast/pkg/PkgText.h.ct
分类：object
责任：PkgTextNs 是 PkgText.h.ct 的object，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 PkgTextNs 下有效 id；写者唯一。
状态归属：PkgTextNs。
生命周期：随 PkgTextNs；会话/行按入口或池管理。
依赖及注入：由 PkgTextNs 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 PkgTextNs 方法；无新 get/singleton。
变化点：保持 object；写者收回 PkgTextNs；view 只读。
模式：object（子系统数据）。
为什么是它：PkgTextNs 的职责单一，放在 PkgTextNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgTextNs。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：PkgTextNs -> ct_PkgTextNs。

## ct_RecBuffer

类型：ct_RecBuffer
文件：selfhost/ct-ast/pkg/PkgText.h.ct
分类：row
责任：RecBuffer 是 PkgText.h.ct 的row，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 PkgStore 下有效 id；写者唯一。
状态归属：PkgStore。
生命周期：随 PkgStore；会话/行按入口或池管理。
依赖及注入：由 PkgStore 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 PkgStore 方法；无新 get/singleton。
变化点：保持 row；写者收回 PkgStore；view 只读。
模式：row（子系统数据）。
为什么是它：RecBuffer 的职责单一，放在 PkgStore 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgStore。
结构后果：字段保持：struct PkgRec *buf; int cap; int n。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：RecBuffer -> ct_RecBuffer。

## ct_StmtBuilder

类型：ct_StmtBuilder
文件：selfhost/ct-ast/tir/TBuilder.h.ct
分类：value
责任：StmtBuilder 是 TBuilder.h.ct 的value，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 StmtBuilder 下有效 id；写者唯一。
状态归属：StmtBuilder。
生命周期：随 StmtBuilder；会话/行按入口或池管理。
依赖及注入：由 StmtBuilder 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 StmtBuilder 方法；无新 get/singleton。
变化点：保持 value；写者收回 StmtBuilder；view 只读。
模式：value（子系统数据）。
为什么是它：StmtBuilder 的职责单一，放在 StmtBuilder 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StmtBuilder。
结构后果：字段保持：struct ct_TbState * st; struct ct_TypeBuilder * types; struct ct_ExprBuilder * exprs; struct ct_BlockBuilder * blocks。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：StmtBuilder -> ct_StmtBuilder。

## ct_TbState

类型：ct_TbState
文件：selfhost/ct-ast/tir/TBuilder.h.ct
分类：session
责任：TbState 是 TBuilder.h.ct 的session，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 TbState 下有效 id；写者唯一。
状态归属：TbState。
生命周期：随 TbState；会话/行按入口或池管理。
依赖及注入：由 TbState 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 TbState 方法；无新 get/singleton。
变化点：保持 session；写者收回 TbState；view 只读。
模式：session（子系统数据）。
为什么是它：TbState 的职责单一，放在 TbState 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TbState。
结构后果：字段保持：struct BuildContext *ctx; struct TModule *m; int unit; int file; int scope; int func_decl; int self_type; int in_template; int ret_type; int mod_unit; int *stack; int nstack; int stackcap; int failed。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：TbState -> ct_TbState。
