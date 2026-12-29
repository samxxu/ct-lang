# DDR — TypeInfer 行批 1

> S0.5-02 W1；selfhost/ct-ast/semantics/TypeInfer.type.ct，17 项。

## TypeInfer

类型：TypeInfer
文件：selfhost/ct-ast/semantics/TypeInfer.type.ct
分类：row
责任：TypeInfer 是 selfhost/ct-ast/semantics/TypeInfer.type.ct 的 unit marker，仅 `int unused` 占位字段，无行为。
不变量：1 个字段由 TypeInferHost 方法写；外部只读。
状态归属：TypeInferHost。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 TypeInfer 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：TypeInfer 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeInfer。
结构后果：保持 `int unused` 占位。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TypeInfer -> TypeInfer。


状态归属：TypeInferHost。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 TypeInfer 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：TypeInfer 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeInfer。
结构后果：保持 `int unused` 占位。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TypeInfer -> TypeInfer。

## TypeInferHost

类型：TypeInferHost
文件：selfhost/ct-ast/semantics/TypeInfer.type.ct
分类：object
责任：TypeInfer 位于 selfhost/ct-ast/semantics/TypeInfer.type.ct；字段：struct TypeCheck *ty。
不变量：1 个字段由 TypeInfer 方法写；外部只读。
状态归属：TypeInferHost。
生命周期：随 TypeInfer；唯一实例由既有 TypeInferHost::of(struct TypeCheck *tc) 内 function-local static struct TypeInferHost type_infer_session 持有，of() 每次把 .ty 更新为新的 tc 并返回其地址（SH-209 DG-09 阶段 II；无文件作用域持有槽）。
依赖及注入：由 TypeInfer 注入；不反向拥有上游宿主。
对外接口：tc_expr_type, tc_expr_ctype, tc_expr_type_text, tc_expr_index, tc_expr_addr, tc_expr_deref, tc_expr_member_or_arrow, ctype_member。
变化点：保持 object；写者收回 TypeInfer；view 只读。
模式：object（单元数据）。
为什么是它：TypeInfer 的职责单一，放在 TypeInfer 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeInfer。
结构后果：字段保持：struct TypeCheck *ty。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TypeInferHost -> TypeInferHost。

## TypeInferBox

类型：TypeInferBox
文件：selfhost/ct-ast/semantics/TypeInfer.type.ct
分类：namespace
责任：TypeInferBox 是 selfhost/ct-ast/semantics/TypeInfer.type.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 TypeInferBox 注入；不反向拥有上游宿主。
对外接口：tc_maybe_box; tc_mb_addr_ok; tc_mb_iface_array_ok。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：TypeInferBox 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeInferBox。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TypeInferBox -> TypeInferBox。

## TypeInferIface

类型：TypeInferIface
文件：selfhost/ct-ast/semantics/TypeInfer.type.ct
分类：namespace
责任：TypeInferIface 是 selfhost/ct-ast/semantics/TypeInfer.type.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 TypeInferIface 注入；不反向拥有上游宿主。
对外接口：tc_is_iface_type_text; tc_is_iface_type; tc_iface_ref_type_text; tc_iface_ref_type; tc_concrete_struct_text; tc_inst_method_ret_text。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：TypeInferIface 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeInferIface。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TypeInferIface -> TypeInferIface。

## TypeInferNode

类型：TypeInferNode
文件：selfhost/ct-ast/semantics/TypeInfer.type.ct
分类：namespace
责任：TypeInferNode 是 selfhost/ct-ast/semantics/TypeInfer.type.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 TypeInferNode 注入；不反向拥有上游宿主。
对外接口：tc_expr_adtctor; tc_expr_box; tc_expr_call; tc_expr_cast; tc_expr_fnum; tc_expr_mcall; tc_expr_newobj; tc_expr_num; tc_expr_sizeof; tc_expr_str; tc_expr_var; tc_template_carrier。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：TypeInferNode 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeInferNode。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TypeInferNode -> TypeInferNode。

## TypeInferNodeExtra

类型：TypeInferNodeExtra
文件：selfhost/ct-ast/semantics/TypeInfer.type.ct
分类：namespace
责任：TypeInferNodeExtra 是 selfhost/ct-ast/semantics/TypeInfer.type.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 TypeInferNodeExtra 注入；不反向拥有上游宿主。
对外接口：tc_expr_into; tc_expr_match; tc_format_value; tc_expr_ctype_text。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：TypeInferNodeExtra 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeInferNodeExtra。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TypeInferNodeExtra -> TypeInferNodeExtra。


## SH-209 DG-09 阶段 II 第三十片（`TypeInferHost` 的 `g_ti` 收进既有 `of()` 的 function-local `static`）

`semantics/TypeInfer.type.ct` 的 (b) 文件作用域值定义 `static struct TypeInferHost g_ti;`
（原 L107，文件内仅两处引用：文件级定义 + 既有 `TypeInferHost::of(struct TypeCheck *tc)`
的 `g_ti.ty = tc;` 与 `return &g_ti;`）已删除，唯一实例改由既有
`TypeInferHost::of()` 内 function-local `static struct TypeInferHost type_infer_session;`
持有；`of()` 仍然在每次调用时执行 `type_infer_session.ty = tc;` 并返回其地址，保持原先
`g_ti` 的“同一对象随每次 tc 更新 .ty”语义（不是只在首次初始化）。`of()` 名/签名/可见性
（`pub static struct TypeInferHost * of(struct TypeCheck *tc)`）与 8 个 `TypeInferQuery`
入口的 `TypeInferHost::of(h)` 调用面不变。未新增 get()/类型/字段/方法/`char *`/goto，
无 D-116 形态，未改 `--emit-c` 产物集/ABI；`TypeInferHost` 的 1 字段 `ty`、`use
TypeInferRec;` 与 `impl TypeInferRec for TypeInferHost` 的 8 个实例方法全部保持；
`g_pkg`/`g_pat` 未动。`TypeInferHost` 带**一个** trait impl：生成 C 的文件级 static 上的
`__semantics_typeinferrec_vptr` 初始化器改由 `of()` 内 function-local static 承担（同
`emit_vptr_stmts` 路径，与 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host` 及
第十二至二十九片一致）；`bootstrap/ct-ast/TypeInfer.c` 只删 1 行文件级全局、在 `of()` 内
加 1 行 local static（行数不变）。seed 两段自举重签（仍 144,500 行，仅 `TypeInfer.c` 与
manifest 变化）并 `check-seed` 两轮逐字节。新增 `tools/typeinfer_state_check.py`（31 例
自测）+ `test/ast/p209_typeinfer_state.sh` 接 `check-ast`。**红**（改前源码 + 新 checker）：
checker 3 条违规（文件级 `g_ti`、旧名仍在、`of()` 无 function-local static）、`--class b` 101、
register rows=101 scan=101 diff=0；**绿**：`--class a` 0、`--class b` **101 → 100**
（baseline 130 ratchet ok）、`ns_stateful_types` 15（不变）、`--register` rows=100 scan=100
diff=0、seed 两段自举重签、`check-seed` 两轮、`check-ast` 全绿、g1/g6/g7、libc/charstr、
oo-gates 4/4、source-audit 0 over baseline（`TypeInfer.type.ct` H3 1→0，H2 1/H4 2 保留）、
p88_metrics 9/9（发射 C 131272 不变）、类型推断行为夹具（`p68_exprtypes`、`p78_types`、
`p122_types_default`、`p79_basic`、`p68_typebuf`、`p77_lang7_static_type`）全绿。
台账：`oo-global-owners.tsv` 删 `g_ti` 行、`oo-type-spec.tsv` 的 `TypeInferHost` 行改记
持有槽、source-audit baseline（H3 1→0）、p88/backlog/D-117 第三十片、阶段 II 卡记录；
前二十九片探针的绝对 `b/rows/scan` pin 同步为 100、`ns_stateful_types` pin 保持 15
（形状断言不变）。与并行第三十一片（`tir/TBuilder.type.ct` 的 `g_tirentry`）合并后由
lead 统一为 99；本分支自洽（b=100、rows=100）。
