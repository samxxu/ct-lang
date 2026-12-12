# DDR — TokenStream 行批 1

> S0.5-02 W1；selfhost/ct-ast/lex/TokenStream.h.ct，17 项。

## TokenStream

类型：TokenStream
文件：selfhost/ct-ast/lex/TokenStream.h.ct
分类：object
责任：TokenStream 是 TokenStream 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 caller-owned value (embedded as `<host>.stream` in TypeCheck/Driver/Parser/MapBuild/ParseSupport/StmtCore/ExprCore; ParseUnit holds `static struct TokenStream g_pe_stream`) 下有效 id；写者唯一。
状态归属：caller-owned value (embedded as `<host>.stream` in TypeCheck/Driver/Parser/MapBuild/ParseSupport/StmtCore/ExprCore; ParseUnit holds `static struct TokenStream g_pe_stream`)。
生命周期：随 caller-owned value (embedded as `<host>.stream` in TypeCheck/Driver/Parser/MapBuild/ParseSupport/StmtCore/ExprCore; ParseUnit holds `static struct TokenStream g_pe_stream`)；会话/行按入口或池管理。
依赖及注入：由 caller-owned value (embedded as `<host>.stream` in TypeCheck/Driver/Parser/MapBuild/ParseSupport/StmtCore/ExprCore; ParseUnit holds `static struct TokenStream g_pe_stream`) 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 caller-owned value (embedded as `<host>.stream` in TypeCheck/Driver/Parser/MapBuild/ParseSupport/StmtCore/ExprCore; ParseUnit holds `static struct TokenStream g_pe_stream`) 方法；无新 get/singleton。
变化点：保持 object；写者收回 caller-owned value (embedded as `<host>.stream` in TypeCheck/Driver/Parser/MapBuild/ParseSupport/StmtCore/ExprCore; ParseUnit holds `static struct TokenStream g_pe_stream`)；view 只读。
模式：object（单元数据）。
为什么是它：TokenStream 的职责单一，放在 caller-owned value (embedded as `<host>.stream` in TypeCheck/Driver/Parser/MapBuild/ParseSupport/StmtCore/ExprCore; ParseUnit holds `static struct TokenStream g_pe_stream`) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 caller-owned value (embedded as `<host>.stream` in TypeCheck/Driver/Parser/MapBuild/ParseSupport/StmtCore/ExprCore; ParseUnit holds `static struct TokenStream g_pe_stream`)。
结构后果：字段保持：struct Lexer *lex; int marked; struct ct_TsSnap snap; char *cbuf; int cbufcap。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TokenStream -> TokenStream。

## ct_TsSnap

类型：ct_TsSnap
文件：selfhost/ct-ast/lex/TokenStream.h.ct
分类：row
责任：TsSnap 是 TokenStream 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 TokenStream 下有效 id；写者唯一。
状态归属：TokenStream。
生命周期：随 TokenStream；会话/行按入口或池管理。
依赖及注入：由 TokenStream 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 TokenStream 方法；无新 get/singleton。
变化点：保持 row；写者收回 TokenStream；view 只读。
模式：row（单元数据）。
为什么是它：TsSnap 的职责单一，放在 TokenStream 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TokenStream。
结构后果：字段保持：int pos; int line; int bol; int tokstart; int lstart; int tokline; int tok; long toknum; int tokfloat; int toktrunc; int tokovf; const char *text_ptr; int text_len; const char *suf。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TsSnap -> ct_TsSnap。
