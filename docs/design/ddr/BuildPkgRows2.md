# DDR — Build/Pkg/Diag/Lex 行批 2

> S0.5-02 W1，17 项。

## PkgStore

类型：PkgStore
文件：selfhost/ct-ast/pkg/PkgStore.h.ct
分类：row
责任：PkgStore 是 selfhost/ct-ast/pkg/PkgStore.h.ct 的 unit marker，仅 `int unused` 占位字段，无行为。
不变量：1 个字段由 PkgStore 方法写；外部只读。
状态归属：无自有状态（占位）；上下文由 PkgStore 提供。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 PkgStore 注入；不反向拥有 Symbols/Arena。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：PkgStore 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgStore。
结构后果：保持 `int unused` 占位。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：PkgStore -> PkgStore。

## PkgText

类型：PkgText
文件：selfhost/ct-ast/pkg/PkgText.h.ct
分类：row
责任：PkgText 是 selfhost/ct-ast/pkg/PkgText.h.ct 的 unit marker，仅 `int unused` 占位字段，无行为。
不变量：1 个字段由 PkgStore 方法写；外部只读。
状态归属：无自有状态（占位）；上下文由 PkgStore 提供。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 PkgStore 注入；不反向拥有 Symbols/Arena。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：PkgText 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgStore。
结构后果：保持 `int unused` 占位。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：PkgText -> PkgText。

## Sha256

类型：Sha256
文件：selfhost/ct-ast/pkg/PkgStore.h.ct
分类：row
责任：Sha256 位于 selfhost/ct-ast/pkg/PkgStore.h.ct；字段：unsigned int h[8], unsigned int nbuf, unsigned long total 等 4 字段。
不变量：4 个字段由 caller 方法写；外部只读。
状态归属：caller。
生命周期：随 Sha256；会话/行按入口或池管理。
依赖及注入：由 Sha256 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Sha256；view 只读。
模式：row（子系统数据）。
为什么是它：Sha256 的职责单一，放在 Sha256 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Sha256。
结构后果：字段保持：unsigned int h[8]; unsigned int nbuf; unsigned long total; unsigned char buf[64]。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：Sha256 -> Sha256。


状态归属：caller。
生命周期：随 Sha256；会话/行按入口或池管理。
依赖及注入：由 Sha256 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Sha256；view 只读。
模式：row（子系统数据）。
为什么是它：Sha256 的职责单一，放在 Sha256 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Sha256。
结构后果：字段保持：unsigned int h[8]; unsigned int nbuf; unsigned long total; unsigned char buf[64]。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：Sha256 -> Sha256。

## ShaPaths

类型：ShaPaths
文件：selfhost/ct-ast/pkg/PkgStore.h.ct
分类：row
责任：ShaPaths 位于 selfhost/ct-ast/pkg/PkgStore.h.ct；字段：char **row, int n, int cap。
不变量：3 个字段由 caller 方法写；外部只读，计数与容量成对。
状态归属：caller。
生命周期：随 ShaPaths；会话/行按入口或池管理。
依赖及注入：由 ShaPaths 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问。
变化点：保持 row；写者收回 ShaPaths；view 只读。
模式：row（子系统数据）。
为什么是它：ShaPaths 的职责单一，放在 ShaPaths 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ShaPaths。
结构后果：字段保持：char **row; int n; int cap。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ShaPaths -> ShaPaths。


状态归属：caller。
生命周期：随 ShaPaths；会话/行按入口或池管理。
依赖及注入：由 ShaPaths 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问。
变化点：保持 row；写者收回 ShaPaths；view 只读。
模式：row（子系统数据）。
为什么是它：ShaPaths 的职责单一，放在 ShaPaths 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ShaPaths。
结构后果：字段保持：char **row; int n; int cap。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ShaPaths -> ShaPaths。

## TokView

类型：TokView
文件：selfhost/ct-ast/lex/Lexer.h.ct
分类：row
责任：TokView 位于 selfhost/ct-ast/lex/Lexer.h.ct；字段：const char *ptr, int len。
不变量：2 个字段由 caller 方法写；外部只读。
状态归属：caller。
生命周期：随 TokView；会话/行按入口或池管理。
依赖及注入：由 TokView 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问。
变化点：保持 row；写者收回 TokView；view 只读。
模式：row（子系统数据）。
为什么是它：TokView 的职责单一，放在 TokView 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TokView。
结构后果：字段保持：const char *ptr; int len。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：TokView -> TokView。


状态归属：caller。
生命周期：随 TokView；会话/行按入口或池管理。
依赖及注入：由 TokView 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问。
变化点：保持 row；写者收回 TokView；view 只读。
模式：row（子系统数据）。
为什么是它：TokView 的职责单一，放在 TokView 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TokView。
结构后果：字段保持：const char *ptr; int len。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：TokView -> TokView。

## Warn

类型：Warn
文件：selfhost/ct-ast/diag/Diag.h.ct
分类：row
责任：Warn 位于 selfhost/ct-ast/diag/Diag.h.ct；字段：int kind, int line, int col 等 9 字段。
不变量：9 个字段由 Diag 方法写；外部只读。
状态归属：Diag。
生命周期：随 Diag；会话/行按入口或池管理。
依赖及注入：由 Diag 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问。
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
责任：AmalgamTrim 位于 selfhost/ct-ast/build/AmalgamWriter.h.ct；字段：const char *src, int n, struct ct_tr_item *items 等 16 字段。
不变量：16 个字段由 AmalgamTrim 方法写；外部只读。
状态归属：AmalgamTrim。
生命周期：随 AmalgamTrim；会话/行按入口或池管理。
依赖及注入：由 AmalgamTrim 注入；不反向拥有 Symbols/Arena。
对外接口：init,dispose,items_free,parse,run,static_fn_form,static_fn_proto,items_have_def,vtable_bounds,vtable_entry,vtable_values,vtable_pruned,vtable_rewrite,trim_file,trim_units,trim_vtables,trim_single,trim_compile,trim_user,strip_tags。
变化点：保持 session；写者收回 AmalgamTrim；view 只读。
模式：session（子系统数据）。
为什么是它：AmalgamTrim 的职责单一，放在 AmalgamTrim 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 AmalgamTrim。
结构后果：字段保持：const char *src; int n; struct ct_tr_item *items; int cnt; struct ct_tr_names *roots; struct ct_tr_names *calls; struct ct_tr_names *values; int *keep; int *lib; int *drop; int vt_only; int mode; int keep_inline; int vt_changed; struct ct_amal_buf *out; int inited。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ct_AmalgamTrim -> ct_AmalgamTrim。

## ct_AmalgamWriterScanNs

类型：ct_AmalgamWriterScanNs
文件：selfhost/ct-ast/build/AmalgamWriter.h.ct
分类：namespace
责任：ct_AmalgamWriterScanNs 是 selfhost/ct-ast/build/AmalgamWriter.h.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 AmalgamWriterScanNs 注入；不反向拥有 Symbols/Arena。
对外接口：seek_nl,next_item,item_copy,tr_is_ident_start,tr_is_ident。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：AmalgamWriterScanNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 AmalgamWriterScanNs。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ct_AmalgamWriterScanNs -> ct_AmalgamWriterScanNs。
