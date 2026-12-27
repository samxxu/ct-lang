# SH-209 · 架构卫生 backlog（有状态伪命名空间 / 未声明依赖 / 内部 void* / 伪 ffi-entry）

| 项 | 值 |
| --- | --- |
| 模块 | selfhost/ct-ast（多文件）+ ctc（固有方法递归） |
| 严重度 | P2/P3（卫生 backlog，不阻塞在途） |
| 状态 | **open** |
| 窗口 | **01-19～23（D-64 提前实施窗；2026-12-25 注：D-37 折叠设计窗 01-27～02-06 晚于此，ARCH/REQ 需对齐后再定折叠实施窗，见 D-107）**（原 2026-12-16 顺延至 04-27～05-08；D-64 重锚覆盖；[定序](../../docs/planning/post-oo-queue-ordering.md) P2+P3 尾段——DG-14 随 LANG-73 迁移段） |
| 锚点 | `68c345c71`，2026-12-14 |
| 来源 | 2026-12-14 狗粮化评审 DG-09/DG-10/DG-11/DG-14（[评审报告](../../docs/reviews/2026-12-14-selfhost-dogfooding-review.md) §B/§D/§G） |

## 内容（四子项）

1. **DG-09 有状态伪命名空间**：55 个零字段 struct 直接读写文件级 `g_*`（最大 `ct_PkgCommandNs` 312 方法→`g_pkg`），对 `check-naming.py` 的 `ns_behavior=0` 隐形——迁移为真实例对象持有字段；**99.4% 单实现 trait**（唯一多实现 `FieldRowOps`）源于 12 方法帽与递归 vtable 变通——需 ctc 支持固有方法递归调用后塌缩；
2. **DG-10 未声明依赖**：`lir` import `grammar::Parser`（CallTemps）但 `lir/module.toml` 未声明——改经 `LowerConfig`/`LowerEntry` 传递；
3. **DG-11 内部 void\* 与跨边界 free 阶梯**：307 处内部 `void *`（63.2%）→ 类型化指针/`FILE *`；56 个零本地分配却反复 `free()` 的函数（`StmtMatch:1925` 22 连 free）→ `String` + `errdefer`；
4. **DG-14 伪 ffi/entry**：32 个无外部 C 调用方的内部包装（13 `ct_amalgam_*` + 19 `ct_module_*`）→ 方法化，随 LANG-73 M1 设计一并评估。

## 验收

- 每子项独立验收：`ns` 迁移后 `check-naming`/`g1` 全绿；`lir/module.toml` 与 import 一致；`void *` 内部计数下降；伪标签清零；
- 与 SH-195（D2/D3/D4）、SH-207（types.tsv）定序协调，避免同文件双线改。

## 进度（2026-12-27，提前开工）

- **DG-10 已落**（`f1f19f0ea` 红夹具 + `5fbc11137` 实现）：`lir` 不再 `import grammar::Parser`；
  `ct_parser_calltemps()` 的 `CallTemps` 由 `LwEntryNs2::ct_lower_entry_set_calltemps` 安装，
  经 `LowerConfig` 传入 `Lower`/`LirExpect`；新增 `tools/lir_deps_check.py`（selftest）与
  `test/ast/p209_lir_deps.sh`，并接入 `selfhost/check-ast.sh`。seed 由 `gen-seed.sh` 重签，
  `lang73-census.tsv` 同步；`g1`、`oo-gates`、`check-seed`、`test/ir` 定向通过。未跑完整
  `check-all`；`tools/module_check.py --check --recursive` 的 `.type.ct` 迁移基线红与本项无关。
- DG-14 已按排期随迁移段完成；本卡余 **DG-09 / DG-11**（DG-11 涉及面较大，仍需按窗口推进）。
- **DG-11 首切片（2026-12-27）**：`build/Module.h.ct` 的 9 个辅助宿主（ModulePaths/Scan/Layout/Units/Cc/Options/Build/Load/Finish）`void *m` → `struct Module *m`；9 处 bind 去掉 `(void *)self`（保留 `(struct Module *)self` 的类型化接收者 cast），58 处 `(struct Module *)self->m` 读取 cast 去除。新增 `test/ast/p209_module_backptr.sh` + `tools/module_backptr_check.py` 并接 `check-ast`；`libc-ratchet-baseline.tsv` 的 Module.h.ct void* pin 39→20；seed 重签（仅 Module.c/Module.h/MANIFEST 变化）；g1、oo-gates、libc-ratchet、check-seed、test/ir（95 corpus/128 LIR units）定向通过。DG-11 余量与 **DG-09** 继续。
- **DG-11 第二切片（2026-12-27）**：`emit/EmitWriters.h.ct` 的 19 个 emit 辅助宿主（EmitHoist/Cond/Init/Expr/ArgTemp/Inline/ExprKind/Call/CallTail/Try/StmtDecl/Func/Control/StmtMisc/Match/Recipe/ClosureHost/Node/Support）`void *e` → `struct Emitter *e`；19 处 bind 去掉 `(void *)self`（保留 `(struct Emitter *)self` 的类型化接收者 cast），161 处 `(struct Emitter *)self->e` 读取 cast 去除。新增 `test/ast/p209_emit_backptr.sh` + `tools/emit_backptr_check.py` 并接 `check-ast`；`libc-ratchet-baseline.tsv` 的 EmitWriters.h.ct void* pin 52→14（仅改本行）；seed 重签（仅 EmitWriters.c/EmitWriters.h/MANIFEST 变化）；g1、oo-gates、libc-ratchet、check-seed（两轮 fixpoint）、test/ir（95 corpus + selfhost 135 TIR/128 LIR units）定向通过。未跑完整 `check-all`；DG-11 余量与 **DG-09** 继续。
- **DG-10 CI 收口修正（`a30288c71` / `e814a6b24`）**：source-audit `H3` 与 type-cap 修正——`LowerConfig` 改为 `pub`，`LwHostNs1` 内嵌唯一的 `struct LowerConfig g_lir_config`（不再新增 H3 全局，字段 5→1）；`lang73-census` 行数与 p88 同步。代码 `41f8b0ec1` 的 CI **52080489068** 三平台 success（含 DG-10/DG-11 与 SH-192 CT_ROR；完整 check-all 19 hard gates）。
- **DG-11 第三切片（2026-12-27）**：`grammar/StmtMatch.type.ct` 的 `StmtMatch.parse_match` 中 22 处直接 `free(covered)` 改为单一 cleanup helper `StmtMatchNs::pm_cover_done(covered, rc)`；新增 `tools/free_ladder_check.py` + `test/ast/p209_free_ladder.sh` 并接 `check-ast`；red/green 形状与行为等价夹具通过；seed 重签（StmtMatch.c/h + MANIFEST），p88 `199964→199949`。未用字面 `String+errdefer`（selfhost `.type.ct` 当前无该构造）、未用 `goto`（避免新增 H5），采用卡面允许的局部 helper；未重刷 libc-ratchet 旧偏基线（`libc-ratchet` 仍绿，free=440）。定向 `check-ast` 1923 passed / `check-seed` / g1 / g7 / oo-gates / source-audit 绿；完整 check-all 未跑。
- **DG-11 第四切片（2026-12-27）**：`grammar/StmtMatch.type.ct` 的 `StmtMatchNs::ppa_struct_pattern` 中 12 处 `free(seen)` 改为单一 cleanup helper `StmtMatchNs::pm_seen_done(seen, rc)`；新增 `tools/free_ladder_seen_check.py` + `test/ast/p209_free_ladder_seen.sh` 并接 `check-ast`；seed 重签（StmtMatch.c/h + MANIFEST）；p88 `199949→199944`；libc-ratchet free 440→429（旧基线未重刷，门禁仍绿）。定向 `check-ast` 1924 passed / `check-seed` / g1 / g7 / oo-gates / source-audit 绿；行为对照 31 个 match 生成 C 逐字节一致、27 个错误夹具诊断一致。完整 check-all 未跑。
- **DG-11 第五切片（2026-12-27）**：`build/AmalgamWriter.h.ct` 的 `AmalgamWriterMergeOps::merge_source_to` 中 20 处 `free(text)` 改为局部 helper `AmalgamWriterScanNs::item_done(text, rc)`；保留既有 `goto done`/`continue` 与外层 `src.dispose()` 清理，不新增 goto。新增 `tools/free_ladder_text_check.py` + `test/ast/p209_free_ladder_text.sh` 并接 `check-ast`；seed 重签（AmalgamWriter.c/h + MANIFEST）；p88 `199944→199951`；census `AmalgamWriter.h.ct` 3065→3075；libc-ratchet free 429→410。定向 `check-ast` 1925 passed / `check-seed` / g1 / g7 / oo-gates / source-audit 绿；lang53_u2、sh135_default_trim 行为逐字节一致。完整 check-all 未跑。
- **DG-11 第六切片（2026-12-27）**：`pkg/PkgStore.type.ct` 的 `PkgStoreNsRec::pkgo_copy_tree_rec` 中 12 处 `free(s)/free(t)` 改为静态 helper `pkgo_copy_tree_done(s, t, rc)`；新增 `tools/free_ladder_pair_check.py` + `test/ast/p209_free_ladder_pair.sh` 并接 `check-ast`；seed 重签（PkgStore.c/h + MANIFEST）；p88 `199951→199948`；libc-ratchet free 410→400。定向 `check-ast` 1926 passed / `check-seed` / g1 / g7 / oo-gates / source-audit / `test/pkg/run.sh` 170/0 绿；pkg31 深路径 base/new 逐字节一致。完整 check-all 未跑。
- **DG-11 第七切片（2026-12-27）**：`grammar/Stmt.h.ct` 的 `Stmt::parse_type_class_decl` 中 9 处 `free(spell)` 改为复用 `source::TextNs::release(&spell, &scap)`；新增 `tools/free_ladder_release_check.py` + `test/ast/p209_free_ladder_release.sh` 并接 `check-ast`；seed 重签（Stmt.c + MANIFEST）；p88 仍 `199948`（等行替换）；libc-ratchet free 400→391。定向 `check-ast` 1927 passed / `check-seed` / g1 / g7 / oo-gates / source-audit / p160_charstr / p160_alias 绿，新旧编译器输出逐字节一致。完整 check-all 未跑。
- **DG-11 第八切片（2026-12-27）**：`grammar/ExprAdtCtor.h.ct` 的 `ExprAdtCtor::parse_new_expr` 中 6 处 `free(fixed)` 改为复用 `source::TextNs::release(&fixed, &fixedcap)`；新增 `tools/free_ladder_fixed_check.py` + `test/ast/p209_free_ladder_fixed.sh` 并接 `check-ast`；seed 重签（ExprAdtCtor.c + MANIFEST）；p88 仍 `199948`（等行替换）；libc-ratchet free 391→385。定向 `check-ast` 1928 passed / `check-seed` / g1 / g7 / oo-gates / source-audit / p81_box 绿，新旧编译器行为一致。完整 check-all 未跑。
- **DG-11 第五切片回退（2026-12-27）**：`AmalgamWriter.merge_source_to` 的 `item_done(char *text,...)` 使 `AmalgamWriter.h.ct` char* 286 > pin 285；check-all 13h charstr ratchet 失败。按“不改 charstr baseline”回退该切片的 test/fix（`37f38684b` / `638129eaa`），移除 `p209_free_ladder_text` 与 check-ast 接线，seed/p88/census 同步回退；当前 p88 `199941`、libc free=404，charstr/g1/g7/check-seed/p88 定向绿。其他 free-ladder 切片不受影响；后续切片以回退后主线为基线。
- **回退后 CI 收口（2026-12-27/28）**：代码 HEAD `ebb723eed`（AmalgamWriter free-ladder 回退）的 CI **`52134466766`** 三平台 success（`ubuntu-clang-smoke`、`ubuntu-gcc`、`macos-clang`），check-all 19 hard gates 通过；charstr 286 回归已关闭，未提高任何基线。当前代码 HEAD 仍为 `ebb723eed`（主线仅后续 docs）。
- **DG-11 第九切片（2026-12-28）**：`grammar/Parser.h.ct` 的 `ParseDecl::skip_import` 中 15 处直接 `free`（`rel/full/cnp/tgt`）改为复用 `source::TextNs::release`；保留既有 `goto done`/`seg.release()`，不新增 goto/char*/cleanup 方法；新增 `tools/free_ladder_import_check.py` + `test/ast/p209_free_ladder_import.sh` 并接 `check-ast`；seed 重签（Parser.c + MANIFEST）；p88 仍 `130930`；libc free 404→389；charstr 6833（未新增）。定向 `check-ast` 1929 passed / `check-seed` / g1 / g7 / charstr / libc / oo-gates / source-audit / p160_alias / c2o_limits 绿。完整 check-all 未跑。
- **DG-11 第十切片（2026-12-28）**：`pkg/PkgStore.type.ct` 的 `PkgShaNsRec::sha_collect_rec` 中 9 处直接 `free(full/r)` 改为复用 `source::TextNs::release`（`fullcap/rcap` 同步）；保留既有 `release:` 标签与循环；新增 `tools/free_ladder_sha_check.py` + `test/ast/p209_free_ladder_sha.sh` 并接 `check-ast`；seed 重签（PkgStore.c + MANIFEST）；p88 `130930→130932`；libc free 389→380；charstr 6833。定向 `check-ast` 1930 passed / `check-seed` / g1 / g7 / charstr / libc / oo-gates / source-audit / pkg31 / `test/pkg/run.sh` 170/0 绿。完整 check-all 未跑。
- **DG-11 第十一切片（2026-12-28）**：`pkg/Pkg.h.ct` 的 `PkgCommandNs::pkg_index_verify` 中 4 处 `free(errs)` 改为复用 `source::TextNs::release(&errs, &cerr)`；保留既有 `goto oom`/循环；新增 `tools/free_ladder_verify_check.py` + `test/ast/p209_free_ladder_verify.sh` 并接 `check-ast`；seed 重签（Pkg.c + MANIFEST）；p88 仍 `130932`；libc free `380→376`；charstr 6833。定向 `check-ast` 1931 passed / `check-seed` / g1 / g7 / charstr / libc / oo-gates / source-audit / pkg31 / `test/pkg/run.sh` 170/0 绿。完整 check-all 未跑。
- **DG-11 第十二切片（2026-12-28）**：`grammar/Expr.h.ct` 的 `ExprTemplateExpandOps::template_expand` 中 5 处 `free(flat)` 改为复用 `source::TextNs::release(&flat, &flatcap)`；保留既有 seg/name/path 释放与错误路径；新增 `tools/free_ladder_template_check.py` + `test/ast/p209_free_ladder_template.sh` 并接 `check-ast`；seed 重签（Expr.c + MANIFEST）；p88 `130932→130933`；libc free 376→371；charstr 6833。定向 `check-ast` 1932 passed / `check-seed` / g1 / g7 / charstr / libc / oo-gates / source-audit / lang37_format / lang69_fmt / sh224_format_parts 绿。完整 check-all 未跑。
- **DG-11 第十三切片（2026-12-28）**：`grammar/Parser.h.ct` 的 `ParseImpl::pfun_global_var` 中 3 处 `free(fixed)` 改为复用 `source::TextNs::release(&fixed, &fixedcap)`；保留既有错误/成功流程；新增 `tools/free_ladder_pfun_check.py` + `test/ast/p209_free_ladder_pfun.sh` 并接 `check-ast`；seed 重签（Parser.c + MANIFEST）；p88 仍 `130933`；libc free 371→368；charstr 6833。定向 `check-ast` 1933 passed / `check-seed` / g1 / g7 / charstr / libc / oo-gates / source-audit / lang45_agginit_call / p80_literal / 46_long_init 绿。完整 check-all 未跑。

