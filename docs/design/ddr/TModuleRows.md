# DDR — TModule TIR 行批

> S0.5-02 W1；TModule 池行，17 项。

## Tunit

类型：Tunit
文件：selfhost/ct-ast/tir/TModuleTypes.type.ct
分类：row
责任：Tunit 位于 selfhost/ct-ast/tir/TModuleTypes.type.ct；字段：const char *name, const char *ns, int *imports 等 11 字段。
不变量：11 个字段由 TModule 方法写；外部只读，计数与容量成对。
状态归属：TModule。
生命周期：随 TModule；不单独释放，TModule reset/迁移统一清理。
依赖及注入：由 TModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；写穿归零。
模式：row（纯数据行）。
为什么是它：TIR unit 行；imports/decls 为同 TModule id是 TModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：const char *name; const char *ns; int *imports; int nimports; int icap; int *decls; int ndecls; int dcap; int abi_export; int kind; int prog。
测试策略：TIR 夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Tunit -> Tunit。

## Tdecl

类型：Tdecl
文件：selfhost/ct-ast/tir/TModuleTypes.type.ct
分类：row
责任：Tdecl 位于 selfhost/ct-ast/tir/TModuleTypes.type.ct；字段：int id, int kind, const char * name 等 21 字段。
不变量：21 个字段由 TModule 方法写；外部只读，计数与容量成对。
状态归属：TModule。
生命周期：随 TModule；不单独释放，TModule reset/迁移统一清理。
依赖及注入：由 TModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；写穿归零。
模式：row（纯数据行）。
为什么是它：TIR 声明行；params/type 为同 TModule id是 TModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int id; int kind; const char * name; const char * cname; struct Tspan span; int type; int * params; int nparams; int pcap; int scope; int * traits; int ntraits; int tcap; int abi; int unit; int body; int is_static; int is_inline; int is_vararg; int is_template; int is_method。
测试策略：TIR 夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Tdecl -> Tdecl。

## Ttype

类型：Ttype
文件：selfhost/ct-ast/tir/TModuleTypes.type.ct
分类：row
责任：Ttype 位于 selfhost/ct-ast/tir/TModuleTypes.type.ct；字段：int id, int kind, const char *key 等 10 字段。
不变量：10 个字段由 TModule 方法写；外部只读，计数与容量成对。
状态归属：TModule。
生命周期：随 TModule；不单独释放，TModule reset/迁移统一清理。
依赖及注入：由 TModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；写穿归零。
模式：row（纯数据行）。
为什么是它：TIR 类型行；tparams 与 inst 关联是 TModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int id; int kind; const char *key; const char *cspell; int *tparams; int ntparams; int pcap; int inst; int free_param; int used_concrete。
测试策略：TIR 夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Ttype -> Ttype。

## Texpr

类型：Texpr
文件：selfhost/ct-ast/tir/TModuleTypes.type.ct
分类：row
责任：Texpr 位于 selfhost/ct-ast/tir/TModuleTypes.type.ct；字段：int id, int kind, int type 等 18 字段。
不变量：18 个字段由 TModule 方法写；外部只读，计数与容量成对。
状态归属：TModule。
生命周期：随 TModule；不单独释放，TModule reset/迁移统一清理。
依赖及注入：由 TModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；写穿归零。
模式：row（纯数据行）。
为什么是它：TIR 表达式行；kids 为同 TModule id是 TModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int id; int kind; int type; int vclass; int own; struct Tspan span; int * kids; int nkids; int kcap; int target_kind; int target_a; int target_b; int aux; const char * target_key; const char * member; const char * text; long num; int op。
测试策略：TIR 夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Texpr -> Texpr。

## Tstmt

类型：Tstmt
文件：selfhost/ct-ast/tir/TModuleTypes.type.ct
分类：row
责任：Tstmt 位于 selfhost/ct-ast/tir/TModuleTypes.type.ct；字段：int id, int kind, long num 等 15 字段。
不变量：15 个字段由 TModule 方法写；外部只读，计数与容量成对。
状态归属：TModule。
生命周期：随 TModule；不单独释放，TModule reset/迁移统一清理。
依赖及注入：由 TModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；写穿归零。
模式：row（纯数据行）。
为什么是它：TIR 语句行；kids/scope 为同 TModule id是 TModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int id; int kind; long num; struct Tspan span; int scope; int *kids; int nkids; int kcap; int aux; int err_edge; int is_borrow; int flags; const char *text; const char *text2; int guard。
测试策略：TIR 夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Tstmt -> Tstmt。

## Tscope

类型：Tscope
文件：selfhost/ct-ast/tir/TModuleTypes.type.ct
分类：row
责任：Tscope 位于 selfhost/ct-ast/tir/TModuleTypes.type.ct；字段：int id, int parent, int kind 等 9 字段。
不变量：9 个字段由 TModule 方法写；外部只读，计数与容量成对。
状态归属：TModule。
生命周期：随 TModule；不单独释放，TModule reset/迁移统一清理。
依赖及注入：由 TModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；写穿归零。
模式：row（纯数据行）。
为什么是它：TIR 作用域行；vars/cleanups 为同 TModule id是 TModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int id; int parent; int kind; int * vars; int nvars; int vcap; int * cleanups; int ncleanups; int ccap。
测试策略：TIR 夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Tscope -> Tscope。

## Tvar

类型：Tvar
文件：selfhost/ct-ast/tir/TModuleTypes.type.ct
分类：row
责任：Tvar 位于 selfhost/ct-ast/tir/TModuleTypes.type.ct；字段：int id, const char *name, int type 等 16 字段。
不变量：16 个字段由 TModule 方法写；外部只读。
状态归属：TModule。
生命周期：随 TModule；不单独释放，TModule reset/迁移统一清理。
依赖及注入：由 TModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；写穿归零。
模式：row（纯数据行）。
为什么是它：TIR 局部变量行是 TModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int id; const char *name; int type; int scope; int own_kind; int decl; int decl_stmt; int is_param; int is_ref; const char *dims; const char *spelling; int is_static; int is_unused; int is_borrow; int has_attr; const char *attr。
测试策略：TIR 夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Tvar -> Tvar。

## Tcleanup

类型：Tcleanup
文件：selfhost/ct-ast/tir/TModuleTypes.type.ct
分类：row
责任：Tcleanup 位于 selfhost/ct-ast/tir/TModuleTypes.type.ct；字段：int id, int kind, int body 等 6 字段。
不变量：6 个字段由 TModule 方法写；外部只读。
状态归属：TModule。
生命周期：随 TModule；不单独释放，TModule reset/迁移统一清理。
依赖及注入：由 TModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；写穿归零。
模式：row（纯数据行）。
为什么是它：TIR cleanup 行；挂 scope/body是 TModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int id; int kind; int body; int on_error; struct Tspan span; int scope。
测试策略：TIR 夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Tcleanup -> Tcleanup。

## Tinst

类型：Tinst
文件：selfhost/ct-ast/tir/TModuleTypes.type.ct
分类：row
责任：Tinst 位于 selfhost/ct-ast/tir/TModuleTypes.type.ct；字段：int id, int tmpl, int * args 等 9 字段。
不变量：9 个字段由 TModule 方法写；外部只读，计数与容量成对。
状态归属：TModule。
生命周期：随 TModule；不单独释放，TModule reset/迁移统一清理。
依赖及注入：由 TModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；写穿归零。
模式：row（纯数据行）。
为什么是它：TIR 实例化行；args/members 为同 TModule id是 TModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int id; int tmpl; int * args; int nargs; int acap; int * members; int nmembers; int mcap; int unit。
测试策略：TIR 夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Tinst -> Tinst。

## Tmember

类型：Tmember
文件：selfhost/ct-ast/tir/TModuleTypes.type.ct
分类：row
责任：Tmember 位于 selfhost/ct-ast/tir/TModuleTypes.type.ct；字段：int owner, const char * name, int type 等 5 字段。
不变量：5 个字段由 TModule 方法写；外部只读。
状态归属：TModule。
生命周期：随 TModule；不单独释放，TModule reset/迁移统一清理。
依赖及注入：由 TModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；写穿归零。
模式：row（纯数据行）。
为什么是它：TIR 成员行是 TModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int owner; const char * name; int type; int value; int line。
测试策略：TIR 夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Tmember -> Tmember。

## Tspan

类型：Tspan
文件：selfhost/ct-ast/tir/TModuleTypes.type.ct
分类：row
责任：Tspan 位于 selfhost/ct-ast/tir/TModuleTypes.type.ct；字段：int file, int line, int col。
不变量：3 个字段由 TModule 方法写；外部只读。
状态归属：TModule。
生命周期：随 TModule；不单独释放，TModule reset/迁移统一清理。
依赖及注入：由 TModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；写穿归零。
模式：row（纯数据行）。
为什么是它：TIR 源码位置行是 TModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int file; int line; int col。
测试策略：TIR 夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Tspan -> Tspan。

## Tstruct

类型：Tstruct
文件：selfhost/ct-ast/tir/TModuleTypes.type.ct
分类：row
责任：Tstruct 位于 selfhost/ct-ast/tir/TModuleTypes.type.ct；字段：int id, const char *name, const char **uses 等 13 字段。
不变量：13 个字段由 TModule 方法写；外部只读，计数与容量成对。
状态归属：TModule。
生命周期：随 TModule；不单独释放，TModule reset/迁移统一清理。
依赖及注入：由 TModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；写穿归零。
模式：row（纯数据行）。
为什么是它：TIR struct 行；fields 为同 TModule id是 TModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int id; const char *name; const char **uses; int nuses; int ucap; struct Tfieldinfo *fields; int nfields; int fcap; int is_inst; int uses_drop; int uses_handback; int has_drop_impl; int drop_visible。
测试策略：TIR 夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Tstruct -> Tstruct。

## Tadt

类型：Tadt
文件：selfhost/ct-ast/tir/TModuleTypes.type.ct
分类：row
责任：Tadt 位于 selfhost/ct-ast/tir/TModuleTypes.type.ct；字段：int id, const char * name, const char * full 等 6 字段。
不变量：6 个字段由 TModule 方法写；外部只读，计数与容量成对。
状态归属：TModule。
生命周期：随 TModule；不单独释放，TModule reset/迁移统一清理。
依赖及注入：由 TModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；写穿归零。
模式：row（纯数据行）。
为什么是它：TIR ADT 行；variants 为同 TModule id是 TModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int id; const char * name; const char * full; struct Tadvariant * variants; int nvariants; int vcap。
测试策略：TIR 夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Tadt -> Tadt。

## Tadvariant

类型：Tadvariant
文件：selfhost/ct-ast/tir/TModuleTypes.type.ct
分类：row
责任：Tadvariant 位于 selfhost/ct-ast/tir/TModuleTypes.type.ct；字段：const char * name, const char * cname, struct Tadtfield * fields 等 5 字段。
不变量：5 个字段由 TModule 方法写；外部只读，计数与容量成对。
状态归属：TModule。
生命周期：随 TModule；不单独释放，TModule reset/迁移统一清理。
依赖及注入：由 TModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；写穿归零。
模式：row（纯数据行）。
为什么是它：ADT variant 行；fields 为同 TModule id是 TModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：const char * name; const char * cname; struct Tadtfield * fields; int nfields; int fcap。
测试策略：TIR 夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Tadvariant -> Tadvariant。

## Tadtfield

类型：Tadtfield
文件：selfhost/ct-ast/tir/TModuleTypes.type.ct
分类：row
责任：Tadtfield 位于 selfhost/ct-ast/tir/TModuleTypes.type.ct；字段：const char * name, const char * type。
不变量：2 个字段由 TModule 方法写；外部只读。
状态归属：TModule。
生命周期：随 TModule；不单独释放，TModule reset/迁移统一清理。
依赖及注入：由 TModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；写穿归零。
模式：row（纯数据行）。
为什么是它：ADT 字段行是 TModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：const char * name; const char * type。
测试策略：TIR 夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Tadtfield -> Tadtfield。

## Tfieldinfo

类型：Tfieldinfo
文件：selfhost/ct-ast/tir/TModuleTypes.type.ct
分类：row
责任：Tfieldinfo 位于 selfhost/ct-ast/tir/TModuleTypes.type.ct；字段：const char * name, const char * type, const char * dims。
不变量：3 个字段由 TModule 方法写；外部只读。
状态归属：TModule。
生命周期：随 TModule；不单独释放，TModule reset/迁移统一清理。
依赖及注入：由 TModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；写穿归零。
模式：row（纯数据行）。
为什么是它：struct 字段信息行是 TModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：const char * name; const char * type; const char * dims。
测试策略：TIR 夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Tfieldinfo -> Tfieldinfo。

## Tmark

类型：Tmark
文件：selfhost/ct-ast/tir/TModuleTypes.type.ct
分类：row
责任：Tmark 位于 selfhost/ct-ast/tir/TModuleTypes.type.ct；字段：int ndecls, int nexprs, int nstmts 等 11 字段。
不变量：11 个字段由 TModule 方法写；外部只读。
状态归属：TModule。
生命周期：随 TModule；不单独释放，TModule reset/迁移统一清理。
依赖及注入：由 TModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；写穿归零。
模式：row（纯数据行）。
为什么是它：TIR 池计数快照是 TModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int ndecls; int nexprs; int nstmts; int nscopes; int nvars; int ncleanups; int ntypes; int ninsts; int nmembers; int nroots; int ngraph。
测试策略：TIR 夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Tmark -> Tmark。

## Troot

类型：Troot
文件：selfhost/ct-ast/tir/TModuleTypes.type.ct
分类：row
责任：Troot 位于 selfhost/ct-ast/tir/TModuleTypes.type.ct；字段：int kind, int unit, const char * name。
不变量：3 个字段由 TModule 方法写；外部只读。
状态归属：TModule。
生命周期：随 TModule；不单独释放，TModule reset/迁移统一清理。
依赖及注入：由 TModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；写穿归零。
模式：row（纯数据行）。
为什么是它：TIR root 行（unit/decl 入口）是 TModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int kind; int unit; const char * name。
测试策略：TIR 夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Troot -> Troot。
