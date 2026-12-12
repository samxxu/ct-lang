# DDR — RunOptions 行批 1

> S0.5-02 W1；selfhost/ct-ast/program/RunOptions.h.ct，17 项。

## RunOptions

类型：RunOptions
文件：selfhost/ct-ast/program/RunOptions.h.ct
分类：row
责任：RunOptions 位于 selfhost/ct-ast/program/RunOptions.h.ct；字段：int line_mode, int line_force, const char *prog 等 33 字段；实例方法 0、static 0。
不变量：33 个字段在 Module 生命周期内一致；计数/容量成对；写者唯一。
状态归属：Module。
生命周期：随 Module；会话/行按入口或池管理。
依赖及注入：由 Module 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Module；view 只读。
模式：row（单元数据）。
为什么是它：RunOptions 的职责单一，放在 Module 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Module。
结构后果：字段保持：int line_mode; int line_force; const char *prog; int diag_json; int diag_codes; int diag_emitted; int check_mode; int types_level; const char *std_flag; int std_explicit; const char *version; int emit_c; int emit_layout; int lib_mode; int lib_root; int model_unit; int abi_mode; int abi_src_written; int abi_exports[256]; int abi_n; int runtime_checks; int freestanding; int c_boundary; int show_c_boundary; int show_io_headers; char alloc_map[256]; const char *exe; const char *outdir_opt; const char *cc; char *cflags; int cflagscap; char *ldflags; int ldflagscap。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：RunOptions -> RunOptions。
