# DDR — PkgGit 行批 1

> S0.5-02 W1；selfhost/ct-ast/pkg/PkgGit.h.ct，17 项。

## PkgGit

类型：PkgGit
文件：selfhost/ct-ast/pkg/PkgGit.h.ct
分类：row
责任：PkgGit 是 selfhost/ct-ast/pkg/PkgGit.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 PkgStore 提供。
不变量：不持有状态；不复制 PkgStore 的字段；只做纯转发或名称锚点。
状态归属：PkgStore。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 PkgStore (g_pkg non-owner; methods take struct Pkg *) 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：PkgGit 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgStore (g_pkg non-owner; methods take struct Pkg *)。
结构后果：保持 int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：PkgGit -> PkgGit。

## ct_PkgGitNs

类型：ct_PkgGitNs
文件：selfhost/ct-ast/pkg/PkgGit.h.ct
分类：namespace
责任：PkgGitNs 是 selfhost/ct-ast/pkg/PkgGit.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 PkgGitNs 提供。
不变量：不持有状态；不复制 PkgGitNs 的字段；只做纯转发或名称锚点。
状态归属：PkgGitNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 PkgGitNs 注入；不反向拥有上游宿主。
对外接口：pkgo_scrub; pkgo_git_diag; pkgo_git_avail; pkgo_sh_quote; pkgo_sh_quote_flags; pkgo_git_run; pkgo_read_line_of; pkgo_git_pick_tag。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：PkgGitNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgGitNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_PkgGitNs -> ct_PkgGitNs。
