# S7-04 · singleton/view 静态存储核对清单（2026-12-14 建档）

> 依据：`deviation: oo-static-on-host-through-s6`（AGENTS §0.3）——
> 「singleton/view 自身的静态存储须在 S7-04 清单登记；S7 前静态调用点清零」。
> 本表为 S7-04 收口核对基线；S7 收口时逐条复核「转 instance 后存储是否仍为
> 合法 singleton（get() 唯一入口）」或已退役。

## get() 支撑的单例存储（25 项，按单元）

| # | 单元 | 存储 | 宿主/形态 | 备注 |
| --- | --- | --- | --- | --- |
| 1 | ast/Arena.type.ct | `g_arena` | Arena | 节点池，条款点名类 |
| 2 | build/Cache.type.ct | `g_cache` | Cache | 增量缓存 |
| 3 | build/Module.h.ct | `g_module` | Module | S4 转实例批的宿主 |
| 4 | emit/Init.type.ct | `g_init` | Init | |
| 5 | grammar/Expr.h.ct | `g_expr` | Expr | |
| 6 | grammar/ExprAdtCtor.h.ct | `g_expr_adt_ctor` | ExprAdtCtor | get 已打 `ct-free: factory` |
| 7 | grammar/ExprCallCheck.type.ct | `g_expr_call_check` | ExprCallCheck | |
| 8 | grammar/ExprClosure.type.ct | `g_expr_closure` | ExprClosure | |
| 9 | grammar/ExprInstantiate.type.ct | `g_expr_instantiate` | ExprInstantiate | |
| 10 | grammar/ExprOptional.type.ct | `g_expr_optional` | ExprOptional | |
| 11 | grammar/ExprTypes.h.ct | `g_expr_types` | ExprTypesHost | S7 子批1 转实例 |
| 12 | grammar/MapBuild.h.ct | `g_mapbuild` | MapBuild | |
| 13 | grammar/ParseSupport.h.ct | `g_support` | ParseSupport | |
| 14 | grammar/Parser.h.ct | `g_parse` | Parser | S7 子批2 转实例；38 方法容量见 SH-178 |
| 15 | grammar/Stmt.h.ct | `g_stmt` | Stmt | |
| 16 | lex/Lexer.type.ct | `g_lexer` | Lexer | |
| 17 | lir/LModule.type.ct | `g_lir` | LModule | |
| 18 | lir/LirExpect.type.ct | `g_lver1_state` | LverNs1 | 条款点名项 |
| 19 | lir/LirExpect.type.ct | `g_lver2_view` | LverNs2 | 条款点名项 |
| 20 | lir/Lower.h.ct | `g_lwhost1_state` | LwHostNs1 | 条款点名项 |
| 21 | lir/Lower.h.ct | `g_lwhost2_view` | LwHostNs2 | 条款点名项 |
| 22 | semantics/Memory.type.ct | `g_memory` | Memory | |
| 23 | semantics/OwnershipPlanner.type.ct | `g_own` | OwnHost | S6-03② 合并宿主 |
| 24 | tir/TBuilder.type.ct | `g_tirentry` | TirEntry | |
| 25 | tir/TModule.type.ct | `g_tir` | TModule | S1 收口宿主 |

## 口径

- 扫描规则：`static … get(...) { … return &g_X; }`（含嵌套块一次），2026-12-14 实测；
- `g_check_opts`（s3 条款点名）未命中该模式——S7-04 复核时确认其现状（可能已随
  S4-02 CheckEntry 转换退役）；
- 本清单之外新增 `Owner::get()` 形态静态存储 = 违反收敛条款，check-all 接 CI（S7-01）
  时应加棘轮。
