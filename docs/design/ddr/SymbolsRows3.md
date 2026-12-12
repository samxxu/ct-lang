# DDR — Symbols 行批 3

> S0.5-02 W1；Symbols.h.ct 行/会话，17 项。

## FnParam

类型：FnParam
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：符号表元素：FnParam。
不变量：id/计数/容量一致；跨行引用必须是同一 Symbols 下有效 id；行只由 Symbols 分配。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问；无方法或仅 Symbols 的方法。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols。
模式：row（符号表数据/会话）。
为什么是它：FnParam 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：const char *type; const char *dim; char ann。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：FnParam -> FnParam。

## FnParamSet

类型：FnParamSet
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：符号表元素：FnParamSet。
不变量：id/计数/容量一致；跨行引用必须是同一 Symbols 下有效 id；行只由 Symbols 分配。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问；无方法或仅 Symbols 的方法。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols。
模式：row（符号表数据/会话）。
为什么是它：FnParamSet 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：struct FnParam *rows; int nrows; int cap。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：FnParamSet -> FnParamSet。

## FnRegistry

类型：FnRegistry
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：函数注册行；持有 FnTable。
不变量：id/计数/容量一致；跨行引用必须是同一 Symbols 下有效 id；行只由 Symbols 分配。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问；无方法或仅 Symbols 的方法。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols。
模式：row（符号表数据/会话）。
为什么是它：FnRegistry 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：struct Symbols *owner; struct FnTable *ftab; int nfunc; int atomic_used; int nfunc_base; struct GenericInst *ginsts; int nginsts; int ginstcap。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：FnRegistry -> FnRegistry。

## FnTable

类型：FnTable
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：符号表元素：FnTable。
不变量：id/计数/容量一致；跨行引用必须是同一 Symbols 下有效 id；行只由 Symbols 分配。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问；无方法或仅 Symbols 的方法。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols。
模式：row（符号表数据/会话）。
为什么是它：FnTable 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：struct Fn *rows; int nrows; int cap。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：FnTable -> FnTable。

## GenericInst

类型：GenericInst
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：符号表元素：GenericInst。
不变量：id/计数/容量一致；跨行引用必须是同一 Symbols 下有效 id；行只由 Symbols 分配。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问；无方法或仅 Symbols 的方法。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols。
模式：row（符号表数据/会话）。
为什么是它：GenericInst 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：int func; int row; const char *targ; const char *cname; int owner; int line; int col; int checked。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：GenericInst -> GenericInst。

## ImplReg

类型：ImplReg
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：other
责任：符号表元素：ImplReg。
不变量：id/计数/容量一致；跨行引用必须是同一 Symbols 下有效 id；行只由 Symbols 分配。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问；无方法或仅 Symbols 的方法。
变化点：保持 other；不新增 get/singleton；写者收回 Symbols。
模式：other（符号表数据/会话）。
为什么是它：ImplReg 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：struct Symbols *owner; struct StructImpl *rows; int nrows; int cap。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：ImplReg -> ImplReg。

## ImportAliasTable

类型：ImportAliasTable
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：other
责任：符号表元素：ImportAliasTable。
不变量：id/计数/容量一致；跨行引用必须是同一 Symbols 下有效 id；行只由 Symbols 分配。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问；无方法或仅 Symbols 的方法。
变化点：保持 other；不新增 get/singleton；写者收回 Symbols。
模式：other（符号表数据/会话）。
为什么是它：ImportAliasTable 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：struct Symbols *owner; struct AliasRow *aliases; int nalias; int aliascap。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：ImportAliasTable -> ImportAliasTable。

## InstReg

类型：InstReg
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：other
责任：符号表元素：InstReg。
不变量：id/计数/容量一致；跨行引用必须是同一 Symbols 下有效 id；行只由 Symbols 分配。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问；无方法或仅 Symbols 的方法。
变化点：保持 other；不新增 get/singleton；写者收回 Symbols。
模式：other（符号表数据/会话）。
为什么是它：InstReg 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：struct Symbols *owner; struct StructInst *rows; int nrows; int cap。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：InstReg -> InstReg。
