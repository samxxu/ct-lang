# DDR — Driver 行批 1

> S0.5-02 W1；selfhost/ct-ast/cli/Driver.h.ct，17 项。

## Command

类型：Command
文件：selfhost/ct-ast/cli/Driver.h.ct
分类：row
责任：Command 位于 selfhost/ct-ast/cli/Driver.h.ct；字段：const char * in, char * out, int prog 等 4 字段；实例方法 0、static 0。
不变量：4 个字段在 Driver 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Driver。
生命周期：随 Driver；会话/行按入口或池管理。
依赖及注入：由 Driver 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Driver；view 只读。
模式：row（单元数据）。
为什么是它：Command 的职责单一，放在 Driver 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Driver。
结构后果：字段保持：const char * in; char * out; int prog; int io_from。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Command -> Command。

## Driver

类型：Driver
文件：selfhost/ct-ast/cli/Driver.h.ct
分类：session
责任：Driver 位于 selfhost/ct-ast/cli/Driver.h.ct；字段：FILE *out, struct Arena *arena, struct Lexer *lex 等 9 字段；实例方法 12、static 0。
不变量：9 个字段在 Driver 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Driver。
生命周期：随 Driver；会话/行按入口或池管理。
依赖及注入：由 Driver 注入；不反向拥有上游宿主。
对外接口：fail, default_output, load_builtin, run, precheck, build, check, parse_head, parse_tail_arg, resolve_input, compile_unit, emit。
变化点：保持 session；写者收回 Driver；view 只读。
模式：session（单元数据）。
为什么是它：Driver 的职责单一，放在 Driver 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Driver。
结构后果：字段保持：FILE *out; struct Arena *arena; struct Lexer *lex; struct TokenStream stream; struct Symbols *sym; struct Module *m; struct Memory *mem; struct Parser *p; const char *version。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Driver -> Driver。
