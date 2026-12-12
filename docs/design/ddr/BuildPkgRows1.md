# DDR — Build/Pkg/Diag/Lex 行批 1

> S0.5-02 W1，17 项。

## AmalgamWriter

类型：AmalgamWriter
文件：selfhost/ct-ast/build/AmalgamWriter.h.ct
分类：value
责任：AmalgamWriter 是 AmalgamWriter.h.ct 的value，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 AmalgamWriter 下有效 id；写者唯一。
状态归属：AmalgamWriter。
生命周期：随 AmalgamWriter；会话/行按入口或池管理。
依赖及注入：由 AmalgamWriter 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 AmalgamWriter 方法；无新 get/singleton。
变化点：保持 value；写者收回 AmalgamWriter；view 只读。
模式：value（子系统数据）。
为什么是它：AmalgamWriter 的职责单一，放在 AmalgamWriter 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 AmalgamWriter。
结构后果：字段保持：struct ct_amal_buf *head; struct ct_amal_buf *user; struct ct_amal_buf *prelude; struct ct_amal_buf *rt; struct ct_amal_list *defs; struct ct_amal_list *decls; struct ct_amal_list *pp; char **userrefs。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：AmalgamWriter -> AmalgamWriter。

## BuildContext

类型：BuildContext
文件：selfhost/ct-ast/tir/TBuilder.h.ct
分类：row
责任：BuildContext 是 TBuilder.h.ct 的row，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 TBuilder 下有效 id；写者唯一。
状态归属：TBuilder。
生命周期：随 TBuilder；会话/行按入口或池管理。
依赖及注入：由 TBuilder 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 TBuilder 方法；无新 get/singleton。
变化点：保持 row；写者收回 TBuilder；view 只读。
模式：row（子系统数据）。
为什么是它：BuildContext 的职责单一，放在 TBuilder 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TBuilder。
结构后果：字段保持：struct Arena *arena; struct Symbols *sym; struct TypeCheck *ty。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：BuildContext -> BuildContext。

## BuildRun

类型：BuildRun
文件：selfhost/ct-ast/build/Module.h.ct
分类：row
责任：BuildRun 是 Module.h.ct 的row，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 Module 下有效 id；写者唯一。
状态归属：Module。
生命周期：随 Module；会话/行按入口或池管理。
依赖及注入：由 Module 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 Module 方法；无新 get/singleton。
变化点：保持 row；写者收回 Module；view 只读。
模式：row（子系统数据）。
为什么是它：BuildRun 的职责单一，放在 Module 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Module。
结构后果：字段保持：const char **inputs; int ninput; int i; int u; int o; int cn; int *dirty; int *cstate; int *corder; const char *outdir; const char *oarg; const char *ccpath; char *cmd; int cmdcap; int code; int st; c。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：BuildRun -> BuildRun。

## Diag

类型：Diag
文件：selfhost/ct-ast/diag/Diag.h.ct
分类：object
责任：Diag 是 Diag.h.ct 的object，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 Diag 下有效 id；写者唯一。
状态归属：Diag。
生命周期：随 Diag；会话/行按入口或池管理。
依赖及注入：由 Diag 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 Diag 方法；无新 get/singleton。
变化点：保持 object；写者收回 Diag；view 只读。
模式：object（子系统数据）。
为什么是它：Diag 的职责单一，放在 Diag 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Diag。
结构后果：字段保持：struct Warn * warns; int nwarns; int wcap; int nsem; int strict; int sig_errs; int leaks_error; int types_level; int types_class_mask; int types_class_level; int codes。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：Diag -> Diag。

## Lexer

类型：Lexer
文件：selfhost/ct-ast/lex/Lexer.h.ct
分类：namespace
责任：Lexer 是 Lexer.h.ct 的namespace，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 Lexer 下有效 id；写者唯一。
状态归属：Lexer。
生命周期：随 Lexer；会话/行按入口或池管理。
依赖及注入：由 Lexer 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 Lexer 方法；无新 get/singleton。
变化点：保持 namespace；写者收回 Lexer；view 只读。
模式：namespace（子系统数据）。
为什么是它：Lexer 的职责单一，放在 Lexer 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Lexer。
结构后果：字段保持：struct ct_LexCursor cursor; struct ct_LexToken token; struct ct_LexView view; char *cbuf; int cbufcap。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：Lexer -> Lexer。

## Module

类型：Module
文件：selfhost/ct-ast/build/Module.h.ct
分类：object
责任：Module 是 Module.h.ct 的object，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 Module 下有效 id；写者唯一。
状态归属：Module。
生命周期：随 Module；会话/行按入口或池管理。
依赖及注入：由 Module 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 Module 方法；无新 get/singleton。
变化点：保持 object；写者收回 Module；view 只读。
模式：object（子系统数据）。
为什么是它：Module 的职责单一，放在 Module 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Module。
结构后果：字段保持：const char * path; struct Program program; struct RunOptions opts; struct Cache * cache; struct BuildCtx ctx; struct BuiltinLayer builtins。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：Module -> Module。

## Pkg

类型：Pkg
文件：selfhost/ct-ast/pkg/PkgText.h.ct
分类：row
责任：Pkg 是 PkgText.h.ct 的row，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 PkgStore (g_pkg; shared-state owner ct_PkgStoreNs) 下有效 id；写者唯一。
状态归属：PkgStore (g_pkg; shared-state owner ct_PkgStoreNs)。
生命周期：随 PkgStore (g_pkg; shared-state owner ct_PkgStoreNs)；会话/行按入口或池管理。
依赖及注入：由 PkgStore (g_pkg; shared-state owner ct_PkgStoreNs) 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 PkgStore (g_pkg; shared-state owner ct_PkgStoreNs) 方法；无新 get/singleton。
变化点：保持 row；写者收回 PkgStore (g_pkg; shared-state owner ct_PkgStoreNs)；view 只读。
模式：row（子系统数据）。
为什么是它：Pkg 的职责单一，放在 PkgStore (g_pkg; shared-state owner ct_PkgStoreNs) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgStore (g_pkg; shared-state owner ct_PkgStoreNs)。
结构后果：字段保持：Vec<char *> owned; const char *prog; const char *version。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：Pkg -> Pkg。

## PkgRec

类型：PkgRec
文件：selfhost/ct-ast/pkg/PkgText.h.ct
分类：row
责任：PkgRec 是 PkgText.h.ct 的row，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_RecBuffer (field of PkgInstall) 下有效 id；写者唯一。
状态归属：ct_RecBuffer (field of PkgInstall)。
生命周期：随 ct_RecBuffer (field of PkgInstall)；会话/行按入口或池管理。
依赖及注入：由 ct_RecBuffer (field of PkgInstall) 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 ct_RecBuffer (field of PkgInstall) 方法；无新 get/singleton。
变化点：保持 row；写者收回 ct_RecBuffer (field of PkgInstall)；view 只读。
模式：row（子系统数据）。
为什么是它：PkgRec 的职责单一，放在 ct_RecBuffer (field of PkgInstall) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_RecBuffer (field of PkgInstall)。
结构后果：字段保持：const char *name; const char *version; const char *publisher; const char *kind; char *url; const char *tag; const char *commit; char *store; const char *digest; const char *action。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：PkgRec -> PkgRec。
