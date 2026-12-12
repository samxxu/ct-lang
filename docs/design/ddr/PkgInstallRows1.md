# DDR — PkgInstall 行批 1

> S0.5-02 W1；selfhost/ct-ast/pkg/PkgInstall.h.ct，17 项。

## PkgInstall

类型：PkgInstall
文件：selfhost/ct-ast/pkg/PkgInstall.h.ct
分类：session
责任：PkgInstall 是 PkgInstall 的session，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 PkgStore (arena passed as struct Pkg *) 下有效 id；写者唯一。
状态归属：PkgStore (arena passed as struct Pkg *)。
生命周期：随 PkgStore (arena passed as struct Pkg *)；会话/行按入口或池管理。
依赖及注入：由 PkgStore (arena passed as struct Pkg *) 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 PkgStore (arena passed as struct Pkg *) 方法；无新 get/singleton。
变化点：保持 session；写者收回 PkgStore (arena passed as struct Pkg *)；view 只读。
模式：session（单元数据）。
为什么是它：PkgInstall 的职责单一，放在 PkgStore (arena passed as struct Pkg *) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgStore (arena passed as struct Pkg *)。
结构后果：字段保持：struct Pkg *arena; struct ct_LockBuffer lock; struct ct_RecBuffer report; struct ct_InstallPlanner plan; struct ct_GitFetcher git; int force; int check_requires; int quiet; int jso。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：PkgInstall -> PkgInstall。

## ct_Cache

类型：ct_Cache
文件：selfhost/ct-ast/pkg/PkgInstall.h.ct
分类：row
责任：Cache 是 PkgInstall 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_GitFetcher 下有效 id；写者唯一。
状态归属：ct_GitFetcher。
生命周期：随 ct_GitFetcher；会话/行按入口或池管理。
依赖及注入：由 ct_GitFetcher 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ct_GitFetcher 方法；无新 get/singleton。
变化点：保持 row；写者收回 ct_GitFetcher；view 只读。
模式：row（单元数据）。
为什么是它：Cache 的职责单一，放在 ct_GitFetcher 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_GitFetcher。
结构后果：字段保持：char *root; int root_cap; char *cache; int cache_cap; char *gitdir; int gitdir_cap; char *out; int out_cap; char *surl; int surl_cap; char *sdiag; int sdiag_cap; int fresh。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Cache -> ct_Cache。

## ct_Fetched

类型：ct_Fetched
文件：selfhost/ct-ast/pkg/PkgInstall.h.ct
分类：row
责任：Fetched 是 PkgInstall 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 PkgStore 下有效 id；写者唯一。
状态归属：PkgStore。
生命周期：随 PkgStore；会话/行按入口或池管理。
依赖及注入：由 PkgStore 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 PkgStore 方法；无新 get/singleton。
变化点：保持 row；写者收回 PkgStore；view 只读。
模式：row（单元数据）。
为什么是它：Fetched 的职责单一，放在 PkgStore 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgStore。
结构后果：字段保持：char *cache; char *commit; const char *tag; const char *name; const char *version; const char *publisher; char *nsroot; struct DepList deps。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Fetched -> ct_Fetched。

## ct_GitFetcher

类型：ct_GitFetcher
文件：selfhost/ct-ast/pkg/PkgInstall.h.ct
分类：session
责任：GitFetcher 是 PkgInstall 的session，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 GitFetcher 下有效 id；写者唯一。
状态归属：GitFetcher。
生命周期：随 GitFetcher；会话/行按入口或池管理。
依赖及注入：由 GitFetcher 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 GitFetcher 方法；无新 get/singleton。
变化点：保持 session；写者收回 GitFetcher；view 只读。
模式：session（单元数据）。
为什么是它：GitFetcher 的职责单一，放在 GitFetcher 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 GitFetcher。
结构后果：字段保持：struct Pkg *arena; char *err_path; int err_cap; int refresh; int available。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：GitFetcher -> ct_GitFetcher。

## ct_InstallPlanner

类型：ct_InstallPlanner
文件：selfhost/ct-ast/pkg/PkgInstall.h.ct
分类：session
责任：InstallPlanner 是 PkgInstall 的session，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 InstallPlanner 下有效 id；写者唯一。
状态归属：InstallPlanner。
生命周期：随 InstallPlanner；会话/行按入口或池管理。
依赖及注入：由 InstallPlanner 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 InstallPlanner 方法；无新 get/singleton。
变化点：保持 session；写者收回 InstallPlanner；view 只读。
模式：session（单元数据）。
为什么是它：InstallPlanner 的职责单一，放在 InstallPlanner 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 InstallPlanner。
结构后果：字段保持：struct Pkg * arena; Vec<char *> seen; char * index; int have_index; int depth_max。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：InstallPlanner -> ct_InstallPlanner。
