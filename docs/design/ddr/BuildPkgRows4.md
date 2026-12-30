# DDR — Build/Pkg/Diag/Lex 行批 4

> S0.5-02 W1，17 项。

## LexToken

类型：LexToken
文件：selfhost/ct-ast/lex/Lexer.type.ct
分类：row
责任：LexToken 位于 selfhost/ct-ast/lex/Lexer.type.ct；字段：int tok, TokView tokstr, long toknum 等 8 字段。
不变量：8 个字段由 LexerNs 方法写；外部只读。
状态归属：LexerNs。
生命周期：随 LexerNs；会话/行按入口或池管理。
依赖及注入：由 LexerNs 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问。
变化点：保持 row；写者收回 LexerNs；view 只读。
模式：row（子系统数据）。
为什么是它：LexToken 的职责单一，放在 LexerNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LexerNs。
结构后果：字段保持：int tok; TokView tokstr; long toknum; TokView toksuffix; int toktrunc; int tokovf; int tokline; int tokfloat。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：LexToken -> LexToken。

## LexView

类型：LexView
文件：selfhost/ct-ast/lex/Lexer.type.ct
分类：row
责任：LexView 位于 selfhost/ct-ast/lex/Lexer.type.ct；字段：const char * src, int srclen, int pos 等 17 字段。
不变量：17 个字段由 LexerNs 方法写；外部只读。
状态归属：LexerNs。
生命周期：随 LexerNs；会话/行按入口或池管理。
依赖及注入：由 LexerNs 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问。
变化点：保持 row；写者收回 LexerNs；view 只读。
模式：row（子系统数据）。
为什么是它：LexView 的职责单一，放在 LexerNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LexerNs。
结构后果：字段保持：const char * src; int srclen; int pos; int bol; int line; int tokstart; int lstart; int tok; long toknum; int tokline; int tokfloat; int toktrunc; int tokovf; const char * text_ptr; int text_len; const char * suffix_ptr; int suffix_len。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：LexView -> LexView。

## LexerNs

类型：LexerNs
文件：selfhost/ct-ast/lex/Lexer.type.ct
分类：namespace
责任：LexerNs 是 selfhost/ct-ast/lex/Lexer.type.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 LexerNs 注入；不反向拥有 Symbols/Arena。
对外接口：num_accumulate。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：LexerNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LexerNs。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：LexerNs -> LexerNs。

## LockBuffer

类型：LockBuffer
文件：selfhost/ct-ast/pkg/PkgText.h.ct
分类：row
责任：LockBuffer 位于 selfhost/ct-ast/pkg/PkgText.h.ct；字段：char *buf, int cap, int len 等 4 字段。
不变量：4 个字段由 PkgStore 方法写；外部只读，计数与容量成对。
状态归属：PkgStore。
生命周期：随 PkgStore；会话/行按入口或池管理。
依赖及注入：由 PkgStore 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问。
变化点：保持 row；写者收回 PkgStore；view 只读。
模式：row（子系统数据）。
为什么是它：LockBuffer 的职责单一，放在 PkgStore 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgStore。
结构后果：字段保持：char *buf; int cap; int len; int rows。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：LockBuffer -> LockBuffer。

## ModuleBuild

类型：ModuleBuild
文件：selfhost/ct-ast/build/Module.h.ct
分类：value
责任：ModuleBuild 位于 selfhost/ct-ast/build/Module.h.ct；字段：void *m。
不变量：1 个字段由 Module 方法写；外部只读。
状态归属：Module。
生命周期：随 Module；会话/行按入口或池管理。
依赖及注入：由 Module 注入；不反向拥有 Symbols/Arena。
对外接口：br_lib, br_amalgam。
变化点：保持 value；写者收回 Module；view 只读。
模式：value（子系统数据）。
为什么是它：ModuleBuild 的职责单一，放在 Module 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Module。
结构后果：字段保持：void *m。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ModuleBuild -> ModuleBuild。

## ModuleCc

类型：ModuleCc
文件：selfhost/ct-ast/build/Module.h.ct
分类：object
责任：ModuleCc 位于 selfhost/ct-ast/build/Module.h.ct；字段：void * m。
不变量：1 个字段由 Module 方法写；外部只读。
状态归属：Module。
生命周期：随 Module；会话/行按入口或池管理。
依赖及注入：由 Module 注入；不反向拥有 Symbols/Arena。
对外接口：cc_options, cc_options_free, br_cstd。
变化点：保持 object；写者收回 Module；view 只读。
模式：object（子系统数据）。
为什么是它：ModuleCc 的职责单一，放在 Module 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Module。
结构后果：字段保持：void * m。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ModuleCc -> ModuleCc。

## ModuleFinish

类型：ModuleFinish
文件：selfhost/ct-ast/build/Module.h.ct
分类：object
责任：ModuleFinish 位于 selfhost/ct-ast/build/Module.h.ct；字段：void * m。
不变量：1 个字段由 Module 方法写；外部只读。
状态归属：Module。
生命周期：随 Module；会话/行按入口或池管理。
依赖及注入：由 Module 注入；不反向拥有 Symbols/Arena。
对外接口：br_trim_builtin, br_copy_shim, br_ar_objects, br_finish。
变化点：保持 object；写者收回 Module；view 只读。
模式：object（子系统数据）。
为什么是它：ModuleFinish 的职责单一，放在 Module 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Module。
结构后果：字段保持：void * m。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ModuleFinish -> ModuleFinish。

## ModuleLayout

类型：ModuleLayout
文件：selfhost/ct-ast/build/Module.h.ct
分类：object
责任：ModuleLayout 位于 selfhost/ct-ast/build/Module.h.ct；字段：void * m。
不变量：1 个字段由 Module 方法写；外部只读。
状态归属：Module。
生命周期：随 Module；会话/行按入口或池管理。
依赖及注入：由 Module 注入；不反向拥有 Symbols/Arena。
对外接口：assign_layout_owners, inst_layout_owner, struct_header_form, inst_header_form, check_drop_visibility, check_ns_dir, keep_digest, cache_key_of。
变化点：保持 object；写者收回 Module；view 只读。
模式：object（子系统数据）。
为什么是它：ModuleLayout 的职责单一，放在 Module 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Module。
结构后果：字段保持：void * m。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ModuleLayout -> ModuleLayout。

## SH-209 DG-09 阶段 II 捆绑片（D-119）：`ModuleLayout` 的 `g_layout` / `ModuleCc` 的 `g_cc` → `slices_init()` 内 function-local `static`

`build/Module.h.ct` 的 2 条 (b) 文件作用域值定义 `static struct ModuleLayout g_layout;`（原 L344）、
`static struct ModuleCc g_cc;`（L346）已删除，改为既有 `Module::slices_init()` 内 `static struct
ModuleLayout layout_session;` / `static struct ModuleCc cc_session;`，`g_mslices.layout = &layout_session;`
与 `g_mslices.cc = &cc_session;` 两条指针接线及两条 `.m = (struct Module *)self` back-pointer 接线保持。
两宿主字段（`m`、`m`）与 `ModuleLayoutOps`(8) / `ModuleCcOps`(3) 实例方法集 unchanged，无 get()/类型/字段/
方法新增。`--class b` 74 → 69（本片 5 条捆绑），`--register` diff=0，`ns_stateful_types` 15；seed 两段自举
重签（144,500 行不变）；`tools/moduleslices_state_check.py` + `test/ast/p209_moduleslices_state.sh` 覆 2 迁移点。

## SH-209 DG-09 阶段 II 捆绑片（D-119）：`ModuleBuild` 的 `g_build` / `ModuleFinish` 的 `g_finish` → `slices_init()` 内 function-local `static`

`build/Module.h.ct` 的 `static struct ModuleBuild g_build;` 与 `static struct ModuleFinish g_finish;` 已删除，
改为既有 `Module::slices_init()` 内 `static struct ModuleBuild build_session;` / `static struct ModuleFinish
finish_session;`，`g_mslices.build = &build_session;` 与 `g_mslices.finish = &finish_session;` 及两条 `.m =
(struct Module *)self` back-pointer 接线保持。`ModuleBuildOps`(6) / `ModuleFinishOps`(4) 实例方法集与 `struct
Module *m` 字段 unchanged，无 get()/类型/字段/方法新增。`--class b` 69 → 65（本片 4 条捆绑），`--register`
diff=0，`ns_stateful_types` 15；seed 两段自举重签（144,500 行不变）；`tools/moduleslices2_state_check.py` +
`test/ast/p209_moduleslices2_state.sh` 覆 2 迁移点。
