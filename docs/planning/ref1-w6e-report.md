# REF-1 W6e 报告：R6-fn 第一批 11 个函数 ≤250；R6-2c 未开工

> **本报告不写「重构完成」，也不写「G1 交付」。** 本轮完成 R6-fn 第一批：
> 11 个 >250 函数逐函数红→绿降到 ≤250；`check-all` 与 sanitizer 抓到并修正
> 5 处拆分自伤（`ncov` 指针递增、`pme_arm_asg` 实参错位、未用局部/参数、
> s10 固定拼写、重复 `free`）。E5-7 仍未达成：R6-2c 未开工、函数 >250 余
> **9** 个、13 条类型超限未拆、反向 import 未处理。版本保持 **1.3.1**，
> REF-1 归 `v1-PH-3`；未 push、未 tag、未改 `CTC_VERSION`。

| 项 | 值 |
| --- | --- |
| 工作树 | `/Users/samxx/dsh-ws/ct-lang/.temp/wt-ref1w6e`，分支 `issue/ref1w6e` |
| 基线 | `00a62ebc0`（W6d HEAD） |
| 本轮 HEAD | `5f8936946`（文档提交随后） |
| 版本 | **1.3.1 不动** |
| 时点 | 2026-12-06 |
| 席位 | DEV（实现与红证）；REQ/EDITOR 记录式签收待补 |

## 0 一片一状态

| 片 | 交付 | 状态 | 证据 |
| --- | --- | --- | --- |
| R6-fn（第一批） | 11 个函数 ≤250（20→9） | **交付** | §1；`test/ref1/run.sh R6-fn` |
| R6-2c | build deps → program/semantics/emit/lir | **未开工** | §2 |
| 类型 ≤12/12 | 13 条 / 8 类型 | **未开工** | §3 |
| 反向 import | grammar→semantics、lir→grammar、tir→grammar | **未开工** | §3 |

## 1 R6-fn 第一批（11 个）

| 函数 | 前 | 后 | 拆出的 helper |
| --- | --- | --- | --- |
| `pp_qual` | 286 | ≤250 | `pp_qual_trait_ns` / `pp_qual_elided` / `pp_qual_recv` |
| `pp_call` | 252 | ≤250 | `pp_call_template_guard` |
| `template_expand` | 263 | ≤250 | `tmpl_expand_fmt_finish` |
| `parse_foreach` | 268 | ≤250 | `pf_foreach_container_elem` |
| `top_decl` | 294 | ≤250 | `top_decl_map_guard` / `top_decl_own_guard` |
| `tb_stmt` | 292 | ≤250 | `tb_stmt_if` / `tb_stmt_for` / `tb_stmt_loop` |
| `lw_stmt_decl` | 296 | ≤250 | `lw_decl_ptr_vptr` / `lw_decl_array_vptr` |
| `parse_decl_node` | 273 | ≤250 | `pd_slice_head` / `pd_register_var` |
| `parse_match` | 301 | ≤250 | `pm_subject` / `pm_alloc_cover` / `pm_arm_cover` |
| `parse_match_expr` | 375 | ≤250 | `pme_subject` / `pme_arm_value` / `pme_arm_asg`（复用 `pm_alloc_cover`） |
| `tc_maybe_box` | 371 | ≤250 | `tc_mb_addr_ok` / `tc_mb_iface_array_ok` |

```console
$ sh test/ref1/run.sh R6-fn
    ok    pkg_index_refresh <=250 (pir_* helpers)
    ok    pp_qual <=250 (pp_qual_* helpers)
    ...
    ok    tc_maybe_box <=250 (tc_mb_* helpers)
test/ref1: 12 passed, 0 failed
$ python3 tools/fn_size.py --all --max 250 | wc -l
9   # 余 9 个 >250
```

### 1.1 红证

每个函数先有 `test(ref1): R6-fn <fn> 红` 提交：`check_fn_cap.py --cap 250`
在基线 `00a62ebc0` 上报 `<fn> is N lines (cap 250)`；实现提交随后转绿。
红证命令、原始输出与退出码写在各 `test` 提交正文（`baseline: 00a62ebc0`）。

### 1.2 自伤与修正（check-all / sanitizer 抓）

| 现象 | 根因 | 修正 |
| --- | --- | --- |
| `p84/match`：多余 `_` lint 不发 | `pm_arm_cover` 的 `ncov++` 递增指针参数 | `(*ncov)++` |
| `l29b5_yield_type`：位置 1:12（应 12:9） | `pme_arm_asg` 实参顺序与形参错位 | 按形参顺序调用 |
| `build: warnings` | 残留 `enc`/`subjbuf`/`ykey`、`pp_qual_recv` 未用参数 | 删除/去参 |
| `check-semantics` s10 | `_ct_i` 拼写缩进变了 | 恢复固定拼写 |
| `p88/helpers` | `tc_maybe_box` 的 3 处穷举 match 随拆分移动 | inventory 增 `tc_mb_*`，仍 3 |
| `check-sanitizers` abort | `pm_arm_cover` 与调用点重复 `free(covered)` | helper 不 free，调用点唯一释放 |
| `test/ref1` W2 断言 | helper 带回 `(int line, int col)` | 改用 `struct Pos` |

## 2 R6-2c 未开工（附可行性证据）

`build/module.toml` 仍是 11 个 deps：ast/diag/emit/grammar/lex/lir/
program/semantics/source/symbols/tir；目标 `program/semantics/emit/lir`
不是改 `deps` 一行能到的：

- `build/Module.h.ct` 6,581 行，按 `module::` 限定使用统计：
  `symbols` 300、`ast` 199、`source` 173、`lex` 106、`lir` 80、`grammar` 51、
  `diag` 49、`emit` 41、`semantics` 24、`tir` 5。`Module` 直接持有
  `Lexer`/`Parser`/`Symbols`/`Arena`/`TypeCheck`/`Memory` 指针并驱动 unit
  装载、解析、shell 计划与发射；这些不是死 import。
- `tir::TBuilder`/`tir::Verifier`/`lir::Lower`/`grammar::ParseSupport` 等
  已是死 import，删它们不改变 deps（其余 10 个模块仍有活引用）。
- 结论：R6-2c 是把 6.5k 行 `Module` 的解析/验证/shell 计划移入
  grammar/tir/lir 的依赖倒置，本轮未做半成品：`deps` 未动，无新增反向
  依赖。

## 3 未完成

- 函数 >250 余 **9** 个：`parse_type` 382、`parse`（MapBuild）361、
  `parse_enum_def` 399、`parse_func` 329、`parse_impl` 397、
  `parse_impl_inst` 375、`parse_trait` 383、`parse_expr_stmt_node` 390、
  `pat_parse_atom` 326。
- 类型超限 **13 条 / 8 类型**（`Emitter` 14 methods、`Lexer` 17 fields、
  `TokenStream` 17 fields、`Expr` 16/18、`ParseSupport` 22/66、`Parser`
  20/23、`Stmt` 15/25、`Memory` 15/16）未拆。
- 反向 import（grammar→semantics 55、lir→grammar、tir→grammar）未动。

## 4 门禁复跑（2026-12-06，HEAD `5f8936946`）

| 门禁 | 命令 | 结果 |
| --- | --- | --- |
| check-all 10 道 | `bash selfhost/check-all.sh` | **OK（10 hard gates green）** |
| check-ast | （check-all 内 gate 8） | **1845 passed, 0 failed, 6 skipped** |
| seed 两轮 | `bash selfhost/check-seed.sh` | **OK（106 .c + 108 .h，两轮逐字节，手改负例红）** |
| goldens | `check-goldens-ast.sh` / `check-emit-goldens.sh` | **25/25 · 4/4**（`CT_C_BOUNDARY=allow`） |
| pkg | `bash test/pkg/run.sh` | **165 passed, 0 failed** |
| security | `bash test/security/run.sh` | **10 PASS, 0 EXPECTED-FAIL** |
| sanitizer | `bash selfhost/check-sanitizers.sh` | **OK（711 checks，无 sanitizer 报告）** |
| REF-1 | `sh test/ref1/run.sh` | **129 passed, 0 failed** |
| J-7 | `sh test/ref1/j7_baseline.sh <bin>` | **3/3** |
| docs | `python3 test/docs/check-docs.py` | **OK（v1.3.1，10 hard gates）** |

> 与 W6d 一致：`check-goldens-ast.sh` 需 `CT_C_BOUNDARY=allow`；为避免
> 仓库内 `TMPDIR` 让 C 边界探针误报，本轮用 `/tmp` 独立临时目录。

## 5 回滚

| 片 | 回滚 | 影响面 |
| --- | --- | --- |
| 单函数 | `git revert <impl> <test>` | 该函数回原行数；其余函数不动 |
| 回归修正 | `git revert fc17775af 2a7ca718a ac6624544 fbd5ac33b 5f8936946` | 回到 11 个函数已拆但未修正的状态（不推荐） |
| 本批全部 | `git reset --hard 00a62ebc0`（未 push，本地） | 源码与 seed 回 W6d 状态 |

函数拆分互不依赖；单独回退任一函数，其余函数与门禁不受影响。

## 6 版本与边界

- 版本 **1.3.1** 不动；未 push、未 tag、未改 `CTC_VERSION`；未写
  「1.5.0」「v1-PH-5」「重构完成」「G1 交付」。
- `bootstrap/` 全部由 `gen-seed.sh` 重新生成，未手改。
