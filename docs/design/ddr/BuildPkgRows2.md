# DDR — Build/Pkg/Diag/Lex 行批 2

> S0.5-02 W1，17 项。

## PkgStore

类型：PkgStore
文件：selfhost/ct-ast/pkg/PkgStore.h.ct
分类：row
责任：PkgStore 是 PkgStore.h.ct 的row，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 PkgStore (g_pkg owner per shared-state.tsv; 9 direct &g_pkg uses) 下有效 id；写者唯一。
状态归属：PkgStore (g_pkg owner per shared-state.tsv; 9 direct &g_pkg uses)。
生命周期：随 PkgStore (g_pkg owner per shared-state.tsv; 9 direct &g_pkg uses)；会话/行按入口或池管理。
依赖及注入：由 PkgStore (g_pkg owner per shared-state.tsv; 9 direct &g_pkg uses) 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 PkgStore (g_pkg owner per shared-state.tsv; 9 direct &g_pkg uses) 方法；无新 get/singleton。
变化点：保持 row；写者收回 PkgStore (g_pkg owner per shared-state.tsv; 9 direct &g_pkg uses)；view 只读。
模式：row（子系统数据）。
为什么是它：PkgStore 的职责单一，放在 PkgStore (g_pkg owner per shared-state.tsv; 9 direct &g_pkg uses) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgStore (g_pkg owner per shared-state.tsv; 9 direct &g_pkg uses)。
结构后果：字段保持：int unused。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：PkgStore -> PkgStore。

## PkgText

类型：PkgText
文件：selfhost/ct-ast/pkg/PkgText.h.ct
分类：row
责任：PkgText 是 PkgText.h.ct 的row，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 PkgStore (unit declares g_pkg; shared-state owner ct_PkgStoreNs) 下有效 id；写者唯一。
状态归属：PkgStore (unit declares g_pkg; shared-state owner ct_PkgStoreNs)。
生命周期：随 PkgStore (unit declares g_pkg; shared-state owner ct_PkgStoreNs)；会话/行按入口或池管理。
依赖及注入：由 PkgStore (unit declares g_pkg; shared-state owner ct_PkgStoreNs) 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 PkgStore (unit declares g_pkg; shared-state owner ct_PkgStoreNs) 方法；无新 get/singleton。
变化点：保持 row；写者收回 PkgStore (unit declares g_pkg; shared-state owner ct_PkgStoreNs)；view 只读。
模式：row（子系统数据）。
为什么是它：PkgText 的职责单一，放在 PkgStore (unit declares g_pkg; shared-state owner ct_PkgStoreNs) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgStore (unit declares g_pkg; shared-state owner ct_PkgStoreNs)。
结构后果：字段保持：int unused。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：PkgText -> PkgText。

## Sha256

类型：Sha256
文件：selfhost/ct-ast/pkg/PkgStore.h.ct
分类：row
责任：Sha256 是 PkgStore.h.ct 的row，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 - (caller-owned digest block) 下有效 id；写者唯一。
状态归属：- (caller-owned digest block)。
生命周期：随 - (caller-owned digest block)；会话/行按入口或池管理。
依赖及注入：由 - (caller-owned digest block) 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 - (caller-owned digest block) 方法；无新 get/singleton。
变化点：保持 row；写者收回 - (caller-owned digest block)；view 只读。
模式：row（子系统数据）。
为什么是它：Sha256 的职责单一，放在 - (caller-owned digest block) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 - (caller-owned digest block)。
结构后果：字段保持：unsigned int h[8]; unsigned int nbuf; unsigned long total; unsigned char buf[64]。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：Sha256 -> Sha256。

## ShaPaths

类型：ShaPaths
文件：selfhost/ct-ast/pkg/PkgStore.h.ct
分类：row
责任：ShaPaths 是 PkgStore.h.ct 的row，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 - (caller-owned path list) 下有效 id；写者唯一。
状态归属：- (caller-owned path list)。
生命周期：随 - (caller-owned path list)；会话/行按入口或池管理。
依赖及注入：由 - (caller-owned path list) 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 - (caller-owned path list) 方法；无新 get/singleton。
变化点：保持 row；写者收回 - (caller-owned path list)；view 只读。
模式：row（子系统数据）。
为什么是它：ShaPaths 的职责单一，放在 - (caller-owned path list) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 - (caller-owned path list)。
结构后果：字段保持：char **row; int n; int cap。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ShaPaths -> ShaPaths。

## TokView

类型：TokView
文件：selfhost/ct-ast/lex/Lexer.h.ct
分类：row
责任：TokView 是 Lexer.h.ct 的row，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 - (borrowed view returned by value) 下有效 id；写者唯一。
状态归属：- (borrowed view returned by value)。
生命周期：随 - (borrowed view returned by value)；会话/行按入口或池管理。
依赖及注入：由 - (borrowed view returned by value) 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 - (borrowed view returned by value) 方法；无新 get/singleton。
变化点：保持 row；写者收回 - (borrowed view returned by value)；view 只读。
模式：row（子系统数据）。
为什么是它：TokView 的职责单一，放在 - (borrowed view returned by value) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 - (borrowed view returned by value)。
结构后果：字段保持：const char *ptr; int len。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：TokView -> TokView。

## Warn

类型：Warn
文件：selfhost/ct-ast/diag/Diag.h.ct
分类：row
责任：Warn 是 Diag.h.ct 的row，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 Diag 下有效 id；写者唯一。
状态归属：Diag。
生命周期：随 Diag；会话/行按入口或池管理。
依赖及注入：由 Diag 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 Diag 方法；无新 get/singleton。
变化点：保持 row；写者收回 Diag；view 只读。
模式：row（子系统数据）。
为什么是它：Warn 的职责单一，放在 Diag 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Diag。
结构后果：字段保持：int kind; int line; int col; int path_line; char *file; const char *var; const char *tname; const char *stype; const char *msg。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：Warn -> Warn。

## ct_AmalgamTrim

类型：ct_AmalgamTrim
文件：selfhost/ct-ast/build/AmalgamWriter.h.ct
分类：session
责任：AmalgamTrim 是 AmalgamWriter.h.ct 的session，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 AmalgamTrim 下有效 id；写者唯一。
状态归属：AmalgamTrim。
生命周期：随 AmalgamTrim；会话/行按入口或池管理。
依赖及注入：由 AmalgamTrim 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 AmalgamTrim 方法；无新 get/singleton。
变化点：保持 session；写者收回 AmalgamTrim；view 只读。
模式：session（子系统数据）。
为什么是它：AmalgamTrim 的职责单一，放在 AmalgamTrim 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 AmalgamTrim。
结构后果：字段保持：const char *src; int n; struct ct_tr_item *items; int cnt; struct ct_tr_names *roots; struct ct_tr_names *calls; struct ct_tr_names *values; int *keep; int *lib; int *drop; int vt_only; int mode; int 。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：AmalgamTrim -> ct_AmalgamTrim。

## ct_AmalgamWriterScanNs

类型：ct_AmalgamWriterScanNs
文件：selfhost/ct-ast/build/AmalgamWriter.h.ct
分类：object
责任：AmalgamWriterScanNs 是 AmalgamWriter.h.ct 的object，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 AmalgamWriterScanNs 下有效 id；写者唯一。
状态归属：AmalgamWriterScanNs。
生命周期：随 AmalgamWriterScanNs；会话/行按入口或池管理。
依赖及注入：由 AmalgamWriterScanNs 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 AmalgamWriterScanNs 方法；无新 get/singleton。
变化点：保持 object；写者收回 AmalgamWriterScanNs；view 只读。
模式：object（子系统数据）。
为什么是它：AmalgamWriterScanNs 的职责单一，放在 AmalgamWriterScanNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 AmalgamWriterScanNs。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：AmalgamWriterScanNs -> ct_AmalgamWriterScanNs。
