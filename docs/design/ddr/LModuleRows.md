# DDR — LModule / Layers 行批

> S0.5-02 W1；一行一类型，17 项。

## ct_lfunc

类型：ct_lfunc
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：row
责任：LFunc 位于 selfhost/ct-ast/lir/LModuleTypes.h.ct；字段：int id, const char *name, const char *cname 等 18 字段；实例方法 0、static 0。
不变量：18 个字段在 LModule 生命周期内一致；计数/容量成对；写者唯一。
状态归属：LModule。
生命周期：随 LModule；不单独释放，模块 reset 统一清理。
依赖及注入：由 LModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；view 化时由 LModule 写。
模式：row（纯数据行）。
为什么是它：函数行是 LModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int id; const char *name; const char *cname; const char *seam; int temp_start; int temp_end; int ret; struct ct_lparam *params; int nparams; int pcap; int *blocks; int nblocks; int bcap; int root; int decl; int ok; int is_static; struct ct_lspan span。
测试策略：LIR 夹具与 goldens；id 越界/悬空引用负例；check-ast 0 failed。
C 名映射：ct_lfunc -> ct_lfunc。

## ct_ltype

类型：ct_ltype
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：row
责任：LType 位于 selfhost/ct-ast/lir/LModuleTypes.h.ct；字段：int id, int kind, const char *cspell；实例方法 0、static 0。
不变量：3 个字段在 LModule 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：LModule。
生命周期：随 LModule；不单独释放，模块 reset 统一清理。
依赖及注入：由 LModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；view 化时由 LModule 写。
模式：row（纯数据行）。
为什么是它：类型行是 LModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int id; int kind; const char *cspell。
测试策略：LIR 夹具与 goldens；id 越界/悬空引用负例；check-ast 0 failed。
C 名映射：ct_ltype -> ct_ltype。

## ct_lexpr

类型：ct_lexpr
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：row
责任：LExpr 位于 selfhost/ct-ast/lir/LModuleTypes.h.ct；字段：int id, int kind, int type 等 12 字段；实例方法 0、static 0。
不变量：12 个字段在 LModule 生命周期内一致；计数/容量成对；写者唯一。
状态归属：LModule。
生命周期：随 LModule；不单独释放，模块 reset 统一清理。
依赖及注入：由 LModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；view 化时由 LModule 写。
模式：row（纯数据行）。
为什么是它：表达式行是 LModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int id; int kind; int type; int *kids; int nkids; int kcap; const char *text; const char *member; const char *extra; long num; int op; struct ct_lspan span。
测试策略：LIR 夹具与 goldens；id 越界/悬空引用负例；check-ast 0 failed。
C 名映射：ct_lexpr -> ct_lexpr。

## ct_lstmt

类型：ct_lstmt
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：row
责任：LStmt 位于 selfhost/ct-ast/lir/LModuleTypes.h.ct；字段：int id, int kind, int *kids 等 42 字段；实例方法 0、static 0。
不变量：42 个字段在 LModule 生命周期内一致；计数/容量成对；写者唯一。
状态归属：LModule。
生命周期：随 LModule；不单独释放，模块 reset 统一清理。
依赖及注入：由 LModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；view 化时由 LModule 写。
模式：row（纯数据行）。
为什么是它：语句行是 LModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int id; int kind; int *kids; int nkids; int kcap; int aux; int type; const char *name; const char *dims; const char *spelling; const char *attr; const char *member; const char *text; const char *count; const char *vptr; int vptr_loop; int zero_init; int retain_rhs; const char *retain_pfx; int sold_temp; const char *value_type; int brace; int expr; int rhs; int cond; int then_blk; int else_blk; int body_blk; int init_stmt; int step; int target; int loop_k; const char *item_type; const char *fname; int *cleanups; int ncleanups; int ccap; int scope; int origin; int assignable; int err_edge; struct ct_lspan span。
测试策略：LIR 夹具与 goldens；id 越界/悬空引用负例；check-ast 0 failed。
C 名映射：ct_lstmt -> ct_lstmt。

## ct_lblock

类型：ct_lblock
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：row
责任：LBlock 位于 selfhost/ct-ast/lir/LModuleTypes.h.ct；字段：int id, int kind, int scope 等 23 字段；实例方法 0、static 0。
不变量：23 个字段在 LModule 生命周期内一致；计数/容量成对；写者唯一。
状态归属：LModule。
生命周期：随 LModule；不单独释放，模块 reset 统一清理。
依赖及注入：由 LModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；view 化时由 LModule 写。
模式：row（纯数据行）。
为什么是它：块行是 LModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int id; int kind; int scope; int parent; int *stmts; int nstmts; int scap; int term; int term_target; int term_scope; int ret_expr; int ret_temp; int ret_retain; const char *ret_pfx; int term_err; int *term_cleanups; int ntermc; int tccap; int *tail_cleanups; int ntail; int tcap; int tir_stmt; struct ct_lspan span。
测试策略：LIR 夹具与 goldens；id 越界/悬空引用负例；check-ast 0 failed。
C 名映射：ct_lblock -> ct_lblock。

## ct_ltemp

类型：ct_ltemp
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：row
责任：LTemp 位于 selfhost/ct-ast/lir/LModuleTypes.h.ct；字段：int id, int kind, int num 等 7 字段；实例方法 0、static 0。
不变量：7 个字段在 LModule 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：LModule。
生命周期：随 LModule；不单独释放，模块 reset 统一清理。
依赖及注入：由 LModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；view 化时由 LModule 写。
模式：row（纯数据行）。
为什么是它：临时值行是 LModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int id; int kind; int num; int type; int decl_block; const char *name; struct ct_lspan span。
测试策略：LIR 夹具与 goldens；id 越界/悬空引用负例；check-ast 0 failed。
C 名映射：ct_ltemp -> ct_ltemp。

## ct_lrawc

类型：ct_lrawc
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：row
责任：LRawC 位于 selfhost/ct-ast/lir/LModuleTypes.h.ct；字段：int id, int origin, int trusted 等 5 字段；实例方法 0、static 0。
不变量：5 个字段在 LModule 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：LModule。
生命周期：随 LModule；不单独释放，模块 reset 统一清理。
依赖及注入：由 LModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；view 化时由 LModule 写。
模式：row（纯数据行）。
为什么是它：raw C 行是 LModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int id; int origin; int trusted; const char *text; struct ct_lspan span。
测试策略：LIR 夹具与 goldens；id 越界/悬空引用负例；check-ast 0 failed。
C 名映射：ct_lrawc -> ct_lrawc。

## ct_lcleanup

类型：ct_lcleanup
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：row
责任：LCleanup 位于 selfhost/ct-ast/lir/LModuleTypes.h.ct；字段：int id, int kind, int body_stmt 等 6 字段；实例方法 0、static 0。
不变量：6 个字段在 LModule 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：LModule。
生命周期：随 LModule；不单独释放，模块 reset 统一清理。
依赖及注入：由 LModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；view 化时由 LModule 写。
模式：row（纯数据行）。
为什么是它：清理行是 LModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int id; int kind; int body_stmt; int on_error; int scope; struct ct_lspan span。
测试策略：LIR 夹具与 goldens；id 越界/悬空引用负例；check-ast 0 failed。
C 名映射：ct_lcleanup -> ct_lcleanup。

## ct_lscope

类型：ct_lscope
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：row
责任：LScope 位于 selfhost/ct-ast/lir/LModuleTypes.h.ct；字段：int id, int parent, int kind 等 6 字段；实例方法 0、static 0。
不变量：6 个字段在 LModule 生命周期内一致；计数/容量成对；写者唯一。
状态归属：LModule。
生命周期：随 LModule；不单独释放，模块 reset 统一清理。
依赖及注入：由 LModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；view 化时由 LModule 写。
模式：row（纯数据行）。
为什么是它：作用域行是 LModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int id; int parent; int kind; int *cleanups; int ncleanups; int ccap。
测试策略：LIR 夹具与 goldens；id 越界/悬空引用负例；check-ast 0 failed。
C 名映射：ct_lscope -> ct_lscope。

## ct_lspan

类型：ct_lspan
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：row
责任：LSpan 位于 selfhost/ct-ast/lir/LModuleTypes.h.ct；字段：int file, int line, int col；实例方法 0、static 0。
不变量：3 个字段在 LModule 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：LModule。
生命周期：随 LModule；不单独释放，模块 reset 统一清理。
依赖及注入：由 LModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；view 化时由 LModule 写。
模式：row（纯数据行）。
为什么是它：位置行是 LModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int file; int line; int col。
测试策略：LIR 夹具与 goldens；id 越界/悬空引用负例；check-ast 0 failed。
C 名映射：ct_lspan -> ct_lspan。

## ct_lparam

类型：ct_lparam
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：row
责任：LParam 位于 selfhost/ct-ast/lir/LModuleTypes.h.ct；字段：const char *name, int type, int is_ref；实例方法 0、static 0。
不变量：3 个字段在 LModule 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：LModule。
生命周期：随 LModule；不单独释放，模块 reset 统一清理。
依赖及注入：由 LModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；view 化时由 LModule 写。
模式：row（纯数据行）。
为什么是它：参数行是 LModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：const char *name; int type; int is_ref。
测试策略：LIR 夹具与 goldens；id 越界/悬空引用负例；check-ast 0 failed。
C 名映射：ct_lparam -> ct_lparam。

## ct_lneed

类型：ct_lneed
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：row
责任：LNeed 位于 selfhost/ct-ast/tir/TGraph.h.ct；字段：int from, int to；实例方法 0、static 0。
不变量：2 个字段在 Layers 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Layers。
生命周期：随 Layers；不单独释放，模块 reset 统一清理。
依赖及注入：由 Layers 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；view 化时由 Layers 写。
模式：row（纯数据行）。
为什么是它：依赖边是 Layers 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int from; int to。
测试策略：LIR 夹具与 goldens；id 越界/悬空引用负例；check-ast 0 failed。
C 名映射：ct_lneed -> ct_lneed。
