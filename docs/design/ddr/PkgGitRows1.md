# DDR — PkgGit 行批 1

> S0.5-02 W1；selfhost/ct-ast/pkg/PkgGit.h.ct，17 项。

## PkgGit

类型：PkgGit
文件：selfhost/ct-ast/pkg/PkgGit.h.ct
分类：row
责任：PkgGit 是 PkgGit 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 PkgStore (g_pkg non-owner; methods take struct Pkg *) 下有效 id；写者唯一。
状态归属：PkgStore (g_pkg non-owner; methods take struct Pkg *)。
生命周期：随 PkgStore (g_pkg non-owner; methods take struct Pkg *)；会话/行按入口或池管理。
依赖及注入：由 PkgStore (g_pkg non-owner; methods take struct Pkg *) 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 PkgStore (g_pkg non-owner; methods take struct Pkg *) 方法；无新 get/singleton。
变化点：保持 row；写者收回 PkgStore (g_pkg non-owner; methods take struct Pkg *)；view 只读。
模式：row（单元数据）。
为什么是它：PkgGit 的职责单一，放在 PkgStore (g_pkg non-owner; methods take struct Pkg *) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgStore (g_pkg non-owner; methods take struct Pkg *)。
结构后果：字段保持：int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：PkgGit -> PkgGit。

## ct_PkgGitNs

类型：ct_PkgGitNs
文件：selfhost/ct-ast/pkg/PkgGit.h.ct
分类：object
责任：PkgGitNs 是 PkgGit 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 PkgGitNs 下有效 id；写者唯一。
状态归属：PkgGitNs。
生命周期：随 PkgGitNs；会话/行按入口或池管理。
依赖及注入：由 PkgGitNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 PkgGitNs 方法；无新 get/singleton。
变化点：保持 object；写者收回 PkgGitNs；view 只读。
模式：object（单元数据）。
为什么是它：PkgGitNs 的职责单一，放在 PkgGitNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgGitNs。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：PkgGitNs -> ct_PkgGitNs。
