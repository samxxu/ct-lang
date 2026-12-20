# ARCH 评估：D34-8 剩余面清单与 STRVIEW 窗口矩阵

| 项 | 值 |
| --- | --- |
| 日期 | 2026-11-30 |
| 席位 | ARCH |
| 对象 | D34-8（`docs/phases/v0-PH-34/card.md:146`「`own` payload 的自动释放推迟」）剩余面 × REQ-STRVIEW 分配方向前置 |
| 基线 | HEAD `0695f659`；`battle/string-cast-1/verdict.md:29-33` 留口条件；实测探针 `/private/tmp/d348_probe/t1.ct`（安装版 `ct v1.2.0`） |
| 前置事实修正 | DOC-85 分档表（`issues/docs/doc-85-idiom-priority-card.md:38`）锚点 v0.88.0，其中「Vec/Map 字段无胶着」与「SH-106 无 lint」两条**已过时**：LANG-27（verified）与 SH-106（v0.88.2，verified）已落地，详见 §1(c)(g) |

## 1 D34-8 剩余面清单（逐项判定）

| 面 | 结论 | 证据 |
| --- | --- | --- |
| (a) 局部/参数 String | **已做** | spec `docs/language-spec.md:3297-3301`（D-013 自动半部，SH-102 起）；LIR 每出口逆序释放 `selfhost/ct-ast/backend/lir/Lower.h.ct:2339-2343`；AST 路径 `backend/emit/EmitExpr.h.ct:5468`（`sb_decl`）、`:6012`（`sb_push_params`）；夹具 `test/ast/p80_retain.sh` |
| (b) `use Drop` 宿主字段胶着 | **已做** | 胶水体生成 `backend/emit/EmitDecl.h.ct:941-1064`（显式 `impl Drop` 整体关闭：`:966/:974`）；spec:3306-3308；DOC-85:78-79 |
| (c) Vec/Map 字段 | **已做（LANG-27，DOC-85 口径过时）** | 容器字段级联 `EmitDecl.h.ct:1017-1042`（`if (h != 0) release`，元素走 `__ct_elem_release`）；spec:3307；夹具 `test/ast/295_container_cascade/` + `test/ast/p_lang27_cascade.sh`（挂 `selfhost/check-ast.sh:1754`）；`issues/lang/lang-27-container-cascade.md:10` verified。**残余**：**局部**容器句柄仍不自动释放——`Lower.h.ct:2393-2396`「Container/Box value … `release()` 是源里的显式调用」 |
| (d) 全局 | **未做（设计上保持显式）** | 无作用域出口，spec:3309「全局位置需显式 `release()`」；DOC-85:81。不建议纳入自动释放档 |
| (e) ADT payload（match 绑定自动释放） | **用户 ADT 已做（LANG-29 S2/B3）；Option/Result 值载荷未做（D34-8 原始面）** | 夹具 `test/ast/300_adt_payload_glue/prog.ct`（工厂/match 绑定/按值参数/rebind/Vec 级联/Box 载荷，终态 `live=0`）+ `test/ast/l29b3_glue.sh`（挂 `check-ast.sh:906`）；`Lower.h.ct:2361-2380`（`lw_adt_owns`）、`EmitExpr.h.ct:6037-6040`（按值 ADT 形参同 String 记账）。残余：`lib/core/Option.h.ct:17`、`Result.h.ct:13`「release 是 no-op（D34-8）」；spec:2668「自动释放与 pattern matching 属后续阶段」 |
| (f) 表达式临时量（实参位 owner） | **未做** | `verdict.md:11` J-2（1000 调 live=1000）；本次实测复现：`take(s.concat("!".as_str()))` ×3 后 `live=4→3`，生成 C 直接把 refs=1 的 concat 结果按值传参，callee `retain/release` 只管自己副本，调用方临时量无人释放；全仓无该形态夹具（`test/ast/lang38_concat.sh:30-49` 全部绑命名局部并手工 release） |
| (g) 视图逃逸 | **部分：直接形态已 lint（SH-106），跨过程与释放位次未做** | spec:3279-3285（warning，`ct check` 升 error，`/* ct: allow-escape */` 豁免）；夹具 `test/ast/p106_str_escape.sh` 28/28（挂 `check-ast.sh:1735`）。残余两点：① 跨过程转手不报（`issues/selfhost/sh106-str-view-escape-no-lint.md:182-183`，归契约+ASan，REQ-MEM-2 已排 v1-PH-2 S7）；② 当前 emitter 把「返回借用视图」函数的局部 owner `release` 放在 `return` 之后不可达（同文件 :178-181）——现状表现为**泄漏而非 UAF**，一旦调整释放位次，逃逸即变悬垂，故 (f) 落地必须与 (g)② 位次修正同批评审 |

**小结**：D34-8 真正未做的剩余面 = (c)局部容器句柄、(e)Option/Result 值载荷、(f)实参位临时 owner、(g)②释放位次与跨过程。STRVIEW 分配方向（`Str→String`、`String→char*`）被 (f) 挡死：隐式转换若在每个实参位造临时 owner 而不回收，等于把 `verdict.md:11` 的泄漏实验变成默认行为。

## 2 临时 owner 释放的技术路线

清理边生成现有代码（三处，按层）：

1. **解析期 AutoDrop**：`selfhost/ct-ast/frontend/parse/StmtDefer.h.ct:51`（`autodrop_append`：块尾逆序追加 `delete v;`，遮蔽走 `__ct_own_N` 私有别名）；
2. **LIR 清理物化**：`selfhost/ct-ast/backend/lir/Lower.h.ct:2319`（`lw_tail_cleanups`，exit(scope)=defer 逆序+drop/release/handback，契约见文件头 :20-26）与 `:3211`（`lw_sb_release_stmt`）；
3. **AST 实参位临时物化先例**：`selfhost/ct-ast/backend/emit/EmitExpr.h.ct:1103-1135`——`out` 实参已有「`({ temp 声明; 调用; 写回; })` 语句表达式」完整机制（LANG-26）；`backend/emit/EmitterTry.type.ct:102-107`（`try_release_payload`：`?` 丢弃载荷的调用后 release）是同形状的第二先例。

**路线**：发射调用时，对「形参按值 owning（String/U16String/ADT）且实参是表达式临时量」的槽位，复用 outconv 的语句表达式形状——把临时量物化进 `__ct_tmpN`（hoist 机制现成：`backend/emit/EmitHoist.h.ct:264-273`），调用后追加 `release`。判定「是否临时量」在前端实参走查处做，可复用 `frontend/parse/Expr.h.ct:5609-5619` 的 `lit_coerce` 同一遍历。

**改动面**：EmitExpr（调用发射）+ Lower（LIR 同构边，两路字节一致是硬约束）+ Verifier V5 临时量纪律（`backend/verify/Verifier.h.ct:561`）+ 夹具。参照 `verdict.md:15` J-6 对 A 全案的 220-360 行估计，其中「调用点临时清理」一片约 100-180 行，**规模 M**。语义依据：按值形参 callee 入口已 `retain`（spec:3297-3298），caller 释放自己的临时量副本天然安全，不需要新借用分析。

## 3 分档建议（每档可独立交付）

| 档 | 内容 | 判据草样 | 风险（错放=UAF / 漏放=泄漏） | 规模 |
| --- | --- | --- | --- | --- |
| 档1 | 实参位临时 owner 调用后释放（(f)） | 夹具循环 `take(s.concat("!".as_str()))` ×N，`ct_str_live_count()` 循环后回基线（本次探针即判据原型）；ASan 绿 | 错放风险**低**：只处理「纯表达式临时量」，命名变量/字段/全局实参一律不动即零误伤；漏放=现状泄漏。口径 spec:682-683「漏放优于错放」 | M |
| 档2 | 「返回借用视图」函数的释放位次修正（(g)②） | 把 SH-106 探针扩一条：owner release 在 return 临时量物化**之前**、`__ct_retN` 写入之后；ASan 验证无 UAF | 错放=直接 UAF（视图指向已释放 owner），必须与档1 同批或后于 SH-106 lint 覆盖面复核；触碰每出口，golden 全量重钉 | L |
| 档3 | Option/Result 值载荷自动释放（(e) 残余，D34-8 原始面） | `Option<String> o = {1, s.to_string()};` 作用域出口 `live=0`；`clear()` 后载荷释放一次；显式 `impl Drop` 宿主不叠加 | 与 `release()`/`clear()` 双释放冲突（`Option.h.ct:33-34` 已有零载荷守卫）；依赖泛型 Drop 轴（P36，D34-8 推迟理由） | M-L |
| 档4 | 局部 Vec/Map/Box 句柄作用域自动释放（(c) 残余） | `Vec<String> v; v.push(...);` 块尾 `live=0`；句柄转手（赋字段/按值传出）后块尾不重复 release | 中：容器二次 `release` 是 `abort`（spec:2676-2677），错放表现为崩溃而非静默 UAF；转手逃逸判定复杂，先按「保守不释放」漏放兜底 | M |
| 档5 | 全局自动释放（(d)） | 不建议做：无作用域出口，析构次序不可定义，维持显式 `release()` 契约 | — | — |

排序理由：档1 是 STRVIEW 分配方向与 `f(s.concat(t))` 易用性的共同钥匙，且语义最安全（callee 已 retain）；档2 是档1 的「泄漏→悬垂」连锁项；档3 是 D34-8 字面对象但依赖泛型 Drop；档4 独立价值中等（显式 `release()` 已是文档化惯用法）。

## 4 窗口矩阵（v1.2 现状：tag 前只剩 LANG-39 + dist 重出）

| 项 | 窗口 | 一句话理由 |
| --- | --- | --- |
| STRVIEW 零拷贝方向（String→Str、字面量→Str 实参位强制） | **v1.3 首批**（不进 v1.2） | 前端 2-3 文件复用 `lit_coerce`、单向放宽不破坏 Z6，但 v1.2 已冻结到「LANG-39+dist」，任何编译器语义追加都不该挤进 tag 前 |
| 档1 实参位临时 owner | **v1.3** | STRVIEW 分配方向的钥匙；v1-PH-2 已交付 LIR/清理 CFG（S1b），改动有承载物；与 STRVIEW 同窗可让分配方向在 v1.3 末解锁 |
| 档2 释放位次修正 | **v1.3 后段～v2** | 必须与档1 同评审批（否则泄漏变悬垂），golden 全量重钉成本决定它靠后 |
| 档3 Option/Result 载荷 | **v2** | D34-8 原始推迟理由（泛型 Drop 轴 P36）未解除，规模 M-L，不挤 STRVIEW 关键路径 |
| 档4 局部容器句柄 | **v2** | 独立价值中等、错放表现为 abort，等档1/档2 把临时量-逃逸基础设施磨稳后再做 |
| 档5 全局 | **不做** | 设计口径即显式（spec:3309） |
| (g)① 跨过程逃逸 lint | **v1.3 搭车** | REQ-MEM-2 已排 v1-PH-2 S7 检查器线，复用清理 CFG 摘要，warning 级不破坏兼容 |

**结论**：STRVIEW 完整方案 = v1.3 做零拷贝方向 + 档1（分配方向的门），档2 随后；v2 收 Option/Result 载荷与局部容器；全局保持显式。`verdict.md:33` 的两个前置条件中「视图逃逸」已半解（SH-106），「临时 owner 释放」即档1，是 v1.3 内存线的第一优先。
