# DDR — CallTemps 行批 1

> S0.5-02 W1；selfhost/ct-ast/ast/CallTemps.h.ct，17 项。

## CallTemps

类型：CallTemps
文件：selfhost/ct-ast/ast/CallTemps.h.ct
分类：object
责任：CallTemps 位于 selfhost/ct-ast/ast/CallTemps.h.ct；保存 4 字段（struct ct_OutConv outconv[32]、int noutconv、struct ct_ArgTemp argtemp[512]、int nargtemp），提供 7 个实例方法：nargtemp / set_nargtemp / noutconv / set_noutconv / argtemp_at / outconv_at / reset。
不变量：noutconv<=32、nargtemp<=512；reset 只清计数，不释放表；行只由 owner 追加。
状态归属：Parser（`g_parse.scratch.calltemps`），不是第二个单例。
生命周期：随 Parser 单例存活；unit 起点 reset 清计数；表容量静态，不重建/不释放。
依赖及注入：Parser 按值持有；Expr 经 `ct_ExprWire.ct` 指针访问；LIR/emit/semantics 经 `Parser::get()->scratch.calltemps` 访问；不引入全局。
对外接口：`nargtemp()`、`set_nargtemp(int)`、`noutconv()`、`set_noutconv(int)`、`argtemp_at(int)`、`outconv_at(int)`、`reset()`。
变化点：S2-02 由 row 改 host；删除 ct_CallTempsNs 的 7 个 static 转发；g_calltemps 移入 Parser.scratch。
模式：object（parser-owned table）。
为什么是它：CallTemps 的职责单一，放在 Parser session 下可共享上下文。
为什么不是更简单写法：保留文件级 g_calltemps 会与单例/会话所有权冲突，且 7 个方法无处落脚。
为什么不是别的模式：不做第二个 singleton，get() 只留在 Parser 上；不把表拆成多个全局。
结构后果：4 字段不变；新增 7 个实例方法；ct_ParserScratch 增加 `struct CallTemps calltemps`（10→11 字段）。
测试策略：check-ast 0 failed；type_cap_report --check 仍 6 条；check-oo-view 六项 0；check-docs 绿。
C 名映射：CallTemps -> CallTemps。

## ct_ArgTemp

类型：ct_ArgTemp
文件：selfhost/ct-ast/ast/CallTemps.h.ct
分类：row
责任：ArgTemp 位于 selfhost/ct-ast/ast/CallTemps.h.ct；字段：int call, int actual, int temp 等 5 字段。
不变量：5 个字段由 CallTemps 方法写；外部只读。
状态归属：CallTemps。
生命周期：随 CallTemps；会话/行按入口或池管理。
依赖及注入：由 CallTemps 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 CallTemps；view 只读。
模式：row（单元数据）。
为什么是它：ArgTemp 的职责单一，放在 CallTemps 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 CallTemps。
结构后果：字段保持：int call; int actual; int temp; const char *type; const char *ret。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_ArgTemp -> ct_ArgTemp。

## ct_CallTempsNs

类型：ct_CallTempsNs
文件：selfhost/ct-ast/ast/CallTemps.h.ct
分类：namespace
责任：ct_CallTempsNs 是 selfhost/ct-ast/ast/CallTemps.h.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 CallTemps 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持 object；写者收回 CallTemps；view 只读。
模式：object（单元数据）。
为什么是它：CallTemps 的职责单一，放在 CallTemps 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 CallTemps。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_CallTempsNs -> ct_CallTempsNs。

## ct_OutConv

类型：ct_OutConv
文件：selfhost/ct-ast/ast/CallTemps.h.ct
分类：row
责任：OutConv 位于 selfhost/ct-ast/ast/CallTemps.h.ct；字段：int call, int actual, int temp 等 7 字段。
不变量：7 个字段由 CallTemps 方法写；外部只读。
状态归属：CallTemps。
生命周期：随 CallTemps；会话/行按入口或池管理。
依赖及注入：由 CallTemps 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 CallTemps；view 只读。
模式：row（单元数据）。
为什么是它：OutConv 的职责单一，放在 CallTemps 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 CallTemps。
结构后果：字段保持：int call; int actual; int temp; int fwd; int writeback; const char * formal; const char * ret。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_OutConv -> ct_OutConv。
