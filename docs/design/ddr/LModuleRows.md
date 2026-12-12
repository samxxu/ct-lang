# DDR — LModule / Layers 行批

> S0.5-02 W1；一行一类型，17 项。

## ct_lfunc

类型：ct_lfunc
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：row
责任：LIR 函数定义；参数与 block 表由 LModule 拥有。
不变量：id/计数/容量一致；跨行引用必须是同模块有效 id；行只由 LModule 分配。
状态归属：LModule。
生命周期：随 LModule；不单独释放，模块 reset 统一清理。
依赖及注入：由 LModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问；无方法，访问器归 LModule。
变化点：保持 row；不新增方法/get/singleton；view 化时由 LModule 写。
模式：row（纯数据行）。
为什么是它：函数行是 LModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：id/name/cname/seam/temp_start/temp_end/ret/params/nparams/pcap/blocks/nblocks/...。
测试策略：LIR 夹具与 goldens；id 越界/悬空引用负例；check-ast 0 failed。
C 名映射：LFunc -> ct_lfunc。

## ct_ltype

类型：ct_ltype
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：row
责任：LIR 类型拼写；cspell 由 LModule 去重。
不变量：id/计数/容量一致；跨行引用必须是同模块有效 id；行只由 LModule 分配。
状态归属：LModule。
生命周期：随 LModule；不单独释放，模块 reset 统一清理。
依赖及注入：由 LModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问；无方法，访问器归 LModule。
变化点：保持 row；不新增方法/get/singleton；view 化时由 LModule 写。
模式：row（纯数据行）。
为什么是它：类型行是 LModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：id/kind/cspell。
测试策略：LIR 夹具与 goldens；id 越界/悬空引用负例；check-ast 0 failed。
C 名映射：LType -> ct_ltype。

## ct_lexpr

类型：ct_lexpr
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：row
责任：LIR 表达式；kids 为同模块节点 id。
不变量：id/计数/容量一致；跨行引用必须是同模块有效 id；行只由 LModule 分配。
状态归属：LModule。
生命周期：随 LModule；不单独释放，模块 reset 统一清理。
依赖及注入：由 LModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问；无方法，访问器归 LModule。
变化点：保持 row；不新增方法/get/singleton；view 化时由 LModule 写。
模式：row（纯数据行）。
为什么是它：表达式行是 LModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：id/kind/type/kids/nkids/kcap/text/member/extra/num/op/span。
测试策略：LIR 夹具与 goldens；id 越界/悬空引用负例；check-ast 0 failed。
C 名映射：LExpr -> ct_lexpr。

## ct_lstmt

类型：ct_lstmt
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：row
责任：LIR 语句；kids 为同模块节点 id。
不变量：id/计数/容量一致；跨行引用必须是同模块有效 id；行只由 LModule 分配。
状态归属：LModule。
生命周期：随 LModule；不单独释放，模块 reset 统一清理。
依赖及注入：由 LModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问；无方法，访问器归 LModule。
变化点：保持 row；不新增方法/get/singleton；view 化时由 LModule 写。
模式：row（纯数据行）。
为什么是它：语句行是 LModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：id/kind/kids/nkids/kcap/aux/type/name/dims/spelling/attr/member/span。
测试策略：LIR 夹具与 goldens；id 越界/悬空引用负例；check-ast 0 failed。
C 名映射：LStmt -> ct_lstmt。

## ct_lblock

类型：ct_lblock
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：row
责任：LIR 基本块；stmts 为同模块语句 id。
不变量：id/计数/容量一致；跨行引用必须是同模块有效 id；行只由 LModule 分配。
状态归属：LModule。
生命周期：随 LModule；不单独释放，模块 reset 统一清理。
依赖及注入：由 LModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问；无方法，访问器归 LModule。
变化点：保持 row；不新增方法/get/singleton；view 化时由 LModule 写。
模式：row（纯数据行）。
为什么是它：块行是 LModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：id/kind/scope/parent/stmts/nstmts/scap/term/term_target/term_scope/ret_*。
测试策略：LIR 夹具与 goldens；id 越界/悬空引用负例；check-ast 0 failed。
C 名映射：LBlock -> ct_lblock。

## ct_ltemp

类型：ct_ltemp
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：row
责任：LIR 临时值；编号在模块内唯一。
不变量：id/计数/容量一致；跨行引用必须是同模块有效 id；行只由 LModule 分配。
状态归属：LModule。
生命周期：随 LModule；不单独释放，模块 reset 统一清理。
依赖及注入：由 LModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问；无方法，访问器归 LModule。
变化点：保持 row；不新增方法/get/singleton；view 化时由 LModule 写。
模式：row（纯数据行）。
为什么是它：临时值行是 LModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：id/kind/num/type/decl_block/name/span。
测试策略：LIR 夹具与 goldens；id 越界/悬空引用负例；check-ast 0 failed。
C 名映射：LTemp -> ct_ltemp。

## ct_lrawc

类型：ct_lrawc
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：row
责任：LIR raw C 片段；trusted 标记来源。
不变量：id/计数/容量一致；跨行引用必须是同模块有效 id；行只由 LModule 分配。
状态归属：LModule。
生命周期：随 LModule；不单独释放，模块 reset 统一清理。
依赖及注入：由 LModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问；无方法，访问器归 LModule。
变化点：保持 row；不新增方法/get/singleton；view 化时由 LModule 写。
模式：row（纯数据行）。
为什么是它：raw C 行是 LModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：id/origin/trusted/text/span。
测试策略：LIR 夹具与 goldens；id 越界/悬空引用负例；check-ast 0 failed。
C 名映射：LRawC -> ct_lrawc。

## ct_lcleanup

类型：ct_lcleanup
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：row
责任：LIR cleanup；挂 scope 与语句。
不变量：id/计数/容量一致；跨行引用必须是同模块有效 id；行只由 LModule 分配。
状态归属：LModule。
生命周期：随 LModule；不单独释放，模块 reset 统一清理。
依赖及注入：由 LModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问；无方法，访问器归 LModule。
变化点：保持 row；不新增方法/get/singleton；view 化时由 LModule 写。
模式：row（纯数据行）。
为什么是它：清理行是 LModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：id/kind/body_stmt/on_error/scope/span。
测试策略：LIR 夹具与 goldens；id 越界/悬空引用负例；check-ast 0 failed。
C 名映射：LCleanup -> ct_lcleanup。

## ct_lscope

类型：ct_lscope
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：row
责任：LIR 作用域；cleanups 为同模块 id。
不变量：id/计数/容量一致；跨行引用必须是同模块有效 id；行只由 LModule 分配。
状态归属：LModule。
生命周期：随 LModule；不单独释放，模块 reset 统一清理。
依赖及注入：由 LModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问；无方法，访问器归 LModule。
变化点：保持 row；不新增方法/get/singleton；view 化时由 LModule 写。
模式：row（纯数据行）。
为什么是它：作用域行是 LModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：id/parent/kind/cleanups/ncleanups/ccap。
测试策略：LIR 夹具与 goldens；id 越界/悬空引用负例；check-ast 0 failed。
C 名映射：LScope -> ct_lscope。

## ct_lspan

类型：ct_lspan
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：row
责任：LIR 源码位置三元组。
不变量：id/计数/容量一致；跨行引用必须是同模块有效 id；行只由 LModule 分配。
状态归属：LModule。
生命周期：随 LModule；不单独释放，模块 reset 统一清理。
依赖及注入：由 LModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问；无方法，访问器归 LModule。
变化点：保持 row；不新增方法/get/singleton；view 化时由 LModule 写。
模式：row（纯数据行）。
为什么是它：位置行是 LModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：file/line/col。
测试策略：LIR 夹具与 goldens；id 越界/悬空引用负例；check-ast 0 failed。
C 名映射：LSpan -> ct_lspan。

## ct_lparam

类型：ct_lparam
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：row
责任：LIR 函数参数。
不变量：id/计数/容量一致；跨行引用必须是同模块有效 id；行只由 LModule 分配。
状态归属：LModule。
生命周期：随 LModule；不单独释放，模块 reset 统一清理。
依赖及注入：由 LModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问；无方法，访问器归 LModule。
变化点：保持 row；不新增方法/get/singleton；view 化时由 LModule 写。
模式：row（纯数据行）。
为什么是它：参数行是 LModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：name/type/is_ref。
测试策略：LIR 夹具与 goldens；id 越界/悬空引用负例；check-ast 0 failed。
C 名映射：LParam -> ct_lparam。

## ct_lneed

类型：ct_lneed
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：row
责任：layers 依赖图的 from/to 边。
不变量：id/计数/容量一致；跨行引用必须是同模块有效 id；行只由 Layers 分配。
状态归属：Layers。
生命周期：随 Layers；不单独释放，模块 reset 统一清理。
依赖及注入：由 Layers 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问；无方法，访问器归 Layers。
变化点：保持 row；不新增方法/get/singleton；view 化时由 Layers 写。
模式：row（纯数据行）。
为什么是它：依赖边是 Layers 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：from/to。
测试策略：LIR 夹具与 goldens；id 越界/悬空引用负例；check-ast 0 failed。
C 名映射：LNeed -> ct_lneed。
