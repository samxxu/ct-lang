# DDR — TModule TIR 行批

> S0.5-02 W1；TModule 池行，17 项。

## ct_tunit

类型：ct_tunit
文件：selfhost/ct-ast/tir/TModuleTypes.h.ct
分类：row
责任：Tunit 位于 selfhost/ct-ast/tir/TModuleTypes.h.ct；字段：const char *name, const char *ns, int *imports 等 11 字段；实例方法 0、static 0。
不变量：11 个字段在 TModule 生命周期内一致；计数/容量成对；写者唯一。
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
C 名映射：ct_tunit -> ct_tunit。

## ct_tdecl

类型：ct_tdecl
文件：selfhost/ct-ast/tir/TModuleTypes.h.ct
分类：row
责任：Tdecl 位于 selfhost/ct-ast/tir/TModuleTypes.h.ct；字段：int id, int kind, const char * name 等 21 字段；实例方法 0、static 0。
不变量：21 个字段在 TModule 生命周期内一致；计数/容量成对；写者唯一。
状态归属：TModule。
生命周期：随 TModule；不单独释放，TModule reset/迁移统一清理。
依赖及注入：由 TModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；写穿归零。
模式：row（纯数据行）。
为什么是它：TIR 声明行；params/type 为同 TModule id是 TModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int id; int kind; const char * name; const char * cname; struct ct_tspan span; int type; int * params; int nparams; int pcap; int scope; int * traits; int ntraits; int tcap; int abi; int unit; int body; int is_static; int is_inline; int is_vararg; int is_template; int is_method。
测试策略：TIR 夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：ct_tdecl -> ct_tdecl。

## ct_ttype

类型：ct_ttype
文件：selfhost/ct-ast/tir/TModuleTypes.h.ct
分类：row
责任：Ttype 位于 selfhost/ct-ast/tir/TModuleTypes.h.ct；字段：int id, int kind, const char *key 等 10 字段；实例方法 0、static 0。
不变量：10 个字段在 TModule 生命周期内一致；计数/容量成对；写者唯一。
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
C 名映射：ct_ttype -> ct_ttype。

## ct_texpr

类型：ct_texpr
文件：selfhost/ct-ast/tir/TModuleTypes.h.ct
分类：row
责任：Texpr 位于 selfhost/ct-ast/tir/TModuleTypes.h.ct；字段：int id, int kind, int type 等 18 字段；实例方法 0、static 0。
不变量：18 个字段在 TModule 生命周期内一致；计数/容量成对；写者唯一。
状态归属：TModule。
生命周期：随 TModule；不单独释放，TModule reset/迁移统一清理。
依赖及注入：由 TModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；写穿归零。
模式：row（纯数据行）。
为什么是它：TIR 表达式行；kids 为同 TModule id是 TModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int id; int kind; int type; int vclass; int own; struct ct_tspan span; int * kids; int nkids; int kcap; int target_kind; int target_a; int target_b; int aux; const char * target_key; const char * member; const char * text; long num; int op。
测试策略：TIR 夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：ct_texpr -> ct_texpr。

## ct_tstmt

类型：ct_tstmt
文件：selfhost/ct-ast/tir/TModuleTypes.h.ct
分类：row
责任：Tstmt 位于 selfhost/ct-ast/tir/TModuleTypes.h.ct；字段：int id, int kind, long num 等 15 字段；实例方法 0、static 0。
不变量：15 个字段在 TModule 生命周期内一致；计数/容量成对；写者唯一。
状态归属：TModule。
生命周期：随 TModule；不单独释放，TModule reset/迁移统一清理。
依赖及注入：由 TModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；写穿归零。
模式：row（纯数据行）。
为什么是它：TIR 语句行；kids/scope 为同 TModule id是 TModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int id; int kind; long num; struct ct_tspan span; int scope; int *kids; int nkids; int kcap; int aux; int err_edge; int is_borrow; int flags; const char *text; const char *text2; int guard。
测试策略：TIR 夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：ct_tstmt -> ct_tstmt。

## ct_tscope

类型：ct_tscope
文件：selfhost/ct-ast/tir/TModuleTypes.h.ct
分类：row
责任：Tscope 位于 selfhost/ct-ast/tir/TModuleTypes.h.ct；字段：int id, int parent, int kind 等 9 字段；实例方法 0、static 0。
不变量：9 个字段在 TModule 生命周期内一致；计数/容量成对；写者唯一。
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
C 名映射：ct_tscope -> ct_tscope。

## ct_tvar

类型：ct_tvar
文件：selfhost/ct-ast/tir/TModuleTypes.h.ct
分类：row
责任：Tvar 位于 selfhost/ct-ast/tir/TModuleTypes.h.ct；字段：int id, const char *name, int type 等 16 字段；实例方法 0、static 0。
不变量：16 个字段在 TModule 生命周期内一致；只读视图/宿主写；写者唯一。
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
C 名映射：ct_tvar -> ct_tvar。

## ct_tcleanup

类型：ct_tcleanup
文件：selfhost/ct-ast/tir/TModuleTypes.h.ct
分类：row
责任：Tcleanup 位于 selfhost/ct-ast/tir/TModuleTypes.h.ct；字段：int id, int kind, int body 等 6 字段；实例方法 0、static 0。
不变量：6 个字段在 TModule 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：TModule。
生命周期：随 TModule；不单独释放，TModule reset/迁移统一清理。
依赖及注入：由 TModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；写穿归零。
模式：row（纯数据行）。
为什么是它：TIR cleanup 行；挂 scope/body是 TModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int id; int kind; int body; int on_error; struct ct_tspan span; int scope。
测试策略：TIR 夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：ct_tcleanup -> ct_tcleanup。

## ct_tinst

类型：ct_tinst
文件：selfhost/ct-ast/tir/TModuleTypes.h.ct
分类：row
责任：Tinst 位于 selfhost/ct-ast/tir/TModuleTypes.h.ct；字段：int id, int tmpl, int * args 等 9 字段；实例方法 0、static 0。
不变量：9 个字段在 TModule 生命周期内一致；计数/容量成对；写者唯一。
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
C 名映射：ct_tinst -> ct_tinst。

## ct_tmember

类型：ct_tmember
文件：selfhost/ct-ast/tir/TModuleTypes.h.ct
分类：row
责任：Tmember 位于 selfhost/ct-ast/tir/TModuleTypes.h.ct；字段：int owner, const char * name, int type 等 5 字段；实例方法 0、static 0。
不变量：5 个字段在 TModule 生命周期内一致；只读视图/宿主写；写者唯一。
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
C 名映射：ct_tmember -> ct_tmember。

## ct_tspan

类型：ct_tspan
文件：selfhost/ct-ast/tir/TModuleTypes.h.ct
分类：row
责任：Tspan 位于 selfhost/ct-ast/tir/TModuleTypes.h.ct；字段：int file, int line, int col；实例方法 0、static 0。
不变量：3 个字段在 TModule 生命周期内一致；只读视图/宿主写；写者唯一。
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
C 名映射：ct_tspan -> ct_tspan。

## ct_tstruct

类型：ct_tstruct
文件：selfhost/ct-ast/tir/TModuleTypes.h.ct
分类：row
责任：Tstruct 位于 selfhost/ct-ast/tir/TModuleTypes.h.ct；字段：int id, const char *name, const char **uses 等 13 字段；实例方法 0、static 0。
不变量：13 个字段在 TModule 生命周期内一致；计数/容量成对；写者唯一。
状态归属：TModule。
生命周期：随 TModule；不单独释放，TModule reset/迁移统一清理。
依赖及注入：由 TModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；写穿归零。
模式：row（纯数据行）。
为什么是它：TIR struct 行；fields 为同 TModule id是 TModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int id; const char *name; const char **uses; int nuses; int ucap; struct ct_tfieldinfo *fields; int nfields; int fcap; int is_inst; int uses_drop; int uses_handback; int has_drop_impl; int drop_visible。
测试策略：TIR 夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：ct_tstruct -> ct_tstruct。

## ct_tadt

类型：ct_tadt
文件：selfhost/ct-ast/tir/TModuleTypes.h.ct
分类：row
责任：Tadt 位于 selfhost/ct-ast/tir/TModuleTypes.h.ct；字段：int id, const char * name, const char * full 等 6 字段；实例方法 0、static 0。
不变量：6 个字段在 TModule 生命周期内一致；计数/容量成对；写者唯一。
状态归属：TModule。
生命周期：随 TModule；不单独释放，TModule reset/迁移统一清理。
依赖及注入：由 TModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；写穿归零。
模式：row（纯数据行）。
为什么是它：TIR ADT 行；variants 为同 TModule id是 TModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：int id; const char * name; const char * full; struct ct_tadvariant * variants; int nvariants; int vcap。
测试策略：TIR 夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：ct_tadt -> ct_tadt。

## ct_tadvariant

类型：ct_tadvariant
文件：selfhost/ct-ast/tir/TModuleTypes.h.ct
分类：row
责任：Tadvariant 位于 selfhost/ct-ast/tir/TModuleTypes.h.ct；字段：const char * name, const char * cname, struct ct_tadtfield * fields 等 5 字段；实例方法 0、static 0。
不变量：5 个字段在 TModule 生命周期内一致；计数/容量成对；写者唯一。
状态归属：TModule。
生命周期：随 TModule；不单独释放，TModule reset/迁移统一清理。
依赖及注入：由 TModule 注入；不持有 Arena/Symbols，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增方法/get/singleton；写穿归零。
模式：row（纯数据行）。
为什么是它：ADT variant 行；fields 为同 TModule id是 TModule 池中的元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做 host，因为行没有独立生命周期。
结构后果：字段保持：const char * name; const char * cname; struct ct_tadtfield * fields; int nfields; int fcap。
测试策略：TIR 夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：ct_tadvariant -> ct_tadvariant。

## ct_tadtfield

类型：ct_tadtfield
文件：selfhost/ct-ast/tir/TModuleTypes.h.ct
分类：row
责任：Tadtfield 位于 selfhost/ct-ast/tir/TModuleTypes.h.ct；字段：const char * name, const char * type；实例方法 0、static 0。
不变量：2 个字段在 TModule 生命周期内一致；只读视图/宿主写；写者唯一。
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
C 名映射：ct_tadtfield -> ct_tadtfield。

## ct_tfieldinfo

类型：ct_tfieldinfo
文件：selfhost/ct-ast/tir/TModuleTypes.h.ct
分类：row
责任：Tfieldinfo 位于 selfhost/ct-ast/tir/TModuleTypes.h.ct；字段：const char * name, const char * type, const char * dims；实例方法 0、static 0。
不变量：3 个字段在 TModule 生命周期内一致；只读视图/宿主写；写者唯一。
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
C 名映射：ct_tfieldinfo -> ct_tfieldinfo。

## ct_tmark

类型：ct_tmark
文件：selfhost/ct-ast/tir/TModuleTypes.h.ct
分类：row
责任：Tmark 位于 selfhost/ct-ast/tir/TModuleTypes.h.ct；字段：int ndecls, int nexprs, int nstmts 等 11 字段；实例方法 0、static 0。
不变量：11 个字段在 TModule 生命周期内一致；只读视图/宿主写；写者唯一。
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
C 名映射：ct_tmark -> ct_tmark。

## ct_troot

类型：ct_troot
文件：selfhost/ct-ast/tir/TModuleTypes.h.ct
分类：row
责任：Troot 位于 selfhost/ct-ast/tir/TModuleTypes.h.ct；字段：int kind, int unit, const char * name；实例方法 0、static 0。
不变量：3 个字段在 TModule 生命周期内一致；只读视图/宿主写；写者唯一。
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
C 名映射：ct_troot -> ct_troot。
