# REF-1 W6d 报告：D-048/D-049 签收、14 模块物理迁移、函数 ≤250 首片

> **本报告不写「重构完成」，也不写「G1 交付」。** 本轮完成：D-048/D-049
> 记录式签收；19 个声明/4 个旧阶段目录物理迁移为 14 个模块目录；`pkg_index_refresh`
> 450→≤250。E5-7 仍未达成：R6-2c 未开工、函数 >250 余 20 个、13 条类型超限未拆。
> 版本保持 **1.3.1**，REF-1 归 `v1-PH-3`；未 push、未 tag、未改 `CTC_VERSION`、
> 未手改 `bootstrap/`（seed 由 `gen-seed.sh` 重新生成）。

| 项 | 值 |
| --- | --- |
| 工作树 | `/Users/samxx/dsh-ws/ct-lang/.temp/wt-ref1w6d`，分支 `issue/ref1w6d` |
| 基线 | `cc48bdff5`（W6c HEAD） |
| 本轮 HEAD | `96b343110`（文档提交随后） |
| 版本 | **1.3.1 不动** |
| 时点 | 2026-12-06 |
| 席位 | DEV（实现与红证）；REQ/EDITOR 记录式签收 |

## 0 一片一状态

| 片 | 交付 | 状态 | 证据 |
| --- | --- | --- | --- |
| D-048/D-049 | 记录式签收；D-048 选 B | **交付（记录式）** | §1；`docs/decisions/D-048.md`、`D-049.md` |
| R6-tree | 19 module.toml → 14；旧目录消失；seed 同步 | **交付** | §2；`test/ref1/run.sh R6-tree` |
| R6-fn（首片） | `pkg_index_refresh` 450→≤250 | **交付** | §3；`R6-fn` |
| R6-2c | build deps 11→program/semantics/emit/lir | **未开工** | §4 |
| 函数 ≤250 | 21→20，余 20 | **部分** | §4.1 |
| 类型 ≤12/12 | 13 条真实超限 | **未开工** | §4.2 |

## 1 D-048 / D-049 签收（任务 1）

[D-048](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-048.md) 由 REQ 记录式裁定选 **B**：①`.ct` 单元数
108–109（D-040 D1 的单元容量口径）；②`types.tsv` 按真实拆分 **284** 行如实钉，
按「只降不升」棘轮；108 不再当作声明行数。EDITOR 确认 `kind=row` 的字段与方法
一并豁免、`rows` 仍受 `--types` 校验。E5-7 的 `--types --expect 108` 在卡面改法
落地前仍如实红；`--expect 284` 如实绿。

[D-049](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-049.md) 由 EDITOR/REQ 记录式确认：`Verifier` 的 TIR
checkpoint 归 `tir`、`LirExpect` 的 LIR checkpoint 归 `lir`，按 checkpoint 拆
文件而不改变 14 模块集合。两处均保留自然人/用户补签待。

## 2 14 模块物理迁移（任务 2）

### 2.1 迁移

一个一次性脚本（`tools/ref1_migrate_14.py`，幂等断言的机械重写）完成：

- 108 个 `.h.ct` 单元 + `main.ct` 从 `frontend/`、`backend/`、`runtime/`、
  `tool/` 移入 14 个模块目录（`source/lex/ast/grammar/symbols/semantics/tir/
  lir/emit/program/build/diag/pkg/cli`）；`git mv` 保留历史。
- 重写 **93** 条 `namespace` 与 **1,148** 条旧前缀 import/限定引用
  （全部 1,277 条 import 已按新模块解析）。
- 19 份 `module.toml` 合并为 **14** 份；根 `main.ct` 由 `cli/module.toml` 的
  `root = ["main.ct"]` 声明（`module_check` 新增该键，根不再有第 15 份声明）。
- `types.tsv` 移出编译器根到 `selfhost/types.tsv`（`--tree` 只允许根有
  `main.ct`）；`tools/module_check.py` 路径同步。
- 工具/测试路径表、生成符号（`frontend_lex_Lexer`→`lex_Lexer`、
  `runtime_arena_Arena`→`ast_Arena` 等）、文档链接目标、dogfood 域基线同步；
  `layering_check.py` 改为 14 模块禁止边表（旧 frontend/backend 口径已失效）。
- `bootstrap/` 用 `gen-seed.sh` 重新生成（106 `.c` + 108 `.h`），未手改。

### 2.2 证据

```console
$ python3 tools/module_check.py --tree
# rc=0
$ python3 tools/module_check.py --check --recursive
module_check: 109 unit(s), 14 module declaration(s), 64 observed dep edge(s), 0 cycle(s)   # rc=0
$ python3 tools/module_check.py --types --expect 284
module_check: types.tsv: 284 row(s)   # rc=0
$ sh test/ref1/run.sh R6-tree
  ok    module_check --tree (14 dirs, legacy gone)
  ok    14 module.toml (one per module directory)
  ok    module.toml count is 14
  ok    legacy frontend/ gone ... tool/ gone
  ok    root carries only main.ct
  ok    14 declarations, acyclic module graph
$ bash selfhost/check-seed.sh
check-seed: OK (106 .c + 108 .h, two rebuild rounds byte-identical, hand-edit negative red)
```

单元数是 **109**（108 `.h.ct` + `main.ct`），不是 108；108 是 `.h.ct` 单元数，
与 D-048 的 B 口径一致。

### 2.3 红证

`test(ref1): R6-tree 14 目录迁移红`（`90c25916a`）先落夹具：`--tree` 报
`top-level modules missing: ast, cli, ...`、`module.toml count is 14: 19`、
`14 declarations: 19 module declaration(s)`；`sh test/ref1/run.sh R6-tree`
为 **1 passed, 8 failed**（rc=1）。实现提交 `f82909167` 转绿（9/9）。

## 3 R6-fn 首片：`pkg_index_refresh` 450→≤250（任务 4 的第一项）

按职责拆成参数解析 `pir_parse_args`、列表装载 `pir_load_rows`、排序
`pir_sort_rows`、格式化 `pir_format_rows`、`--check` 比对 `pir_check_index`、
原子写 `pir_write_index`；主函数只做编排，行为不变。

```console
$ python3 test/ref1/check_fn_cap.py --cap 250 pkg_index_refresh pir_
# rc=0
$ bash test/pkg/run.sh
== summary: 165 passed, 0 failed ==
```

红证：`test(ref1): R6-fn 函数 ≤250 红`（`70318d2de`）先加 `--cap N` 与
`R6-fn` 段，当时 `pkg_index_refresh is 450 lines (cap 250)`（0 passed / 1 failed）。
实现提交 `96b343110` 转绿。

## 4 未完成（按片停，不得写成已结清）

### 4.1 函数 ≤250：21→20

`pkg_index_refresh` 已出列；`fn_size --all --max 250` 仍报 **20** 个，最大：
`pp_qual` 286、`parse_enum_def` 399、`parse_impl` 397、`parse_impl_inst` 375、
`parse_match_expr` 375、`tc_maybe_box` 371、`parse`（MapBuild）361 等。
`parse_enum_def`/`parse_impl` 的下一片未开工；不把「拆了一个」写成「函数已达标」。

### 4.2 类型 ≤12/12：13 条未拆

修后 `--limits --fields 12 --methods 12` 仍 **13** 条 / 8 类型：`Emitter`
(methods 14)、`Lexer` (fields 17)、`TokenStream` (fields 17)、`Expr`
(16/18)、`ParseSupport` (22/66)、`Parser` (20/23)、`Stmt` (15/25)、
`Memory` (15/16)。本片未拆类型；13 不写成 0。

### 4.3 R6-2c 未开工

`build/module.toml` 仍是 11 个 deps（ast/diag/emit/grammar/lex/lir/
program/semantics/source/symbols/tir），不是 program/semantics/emit/lir。
`Module` 仍直接持有 `Lexer`/`Parser` 指针并驱动 `TBuilder`/`Verifier`；
`ModuleBoundary`、`CcCommand`、`RuntimeAmalgam` 仍 import 低层模块。整片
依赖倒置改造未开工，不做半成品。

### 4.4 其它

- `grammar -> semantics`（55 条）、`lir -> grammar`、`tir -> grammar` 的反向
  import 仍在，只是不在环上；本片未处理。
- `types.tsv` 284 与 E5-7 的「108 类型」仍是卡面待改口径（D-048 已裁定 B）。

## 5 门禁复跑

| 门禁 | 命令 | 结果 |
| --- | --- | --- |
| check-all 10 道 | `bash selfhost/check-all.sh` | **OK（10 hard gates green）** |
| check-ast | `bash selfhost/check-ast.sh` | **1845 passed, 0 failed, 6 skipped**（最终 check-all 内） |
| seed 两轮 | `bash selfhost/check-seed.sh` | **OK（106 .c + 108 .h，两轮逐字节，手改负例红）** |
| goldens | `check-goldens-ast.sh` / `check-emit-goldens.sh` | **25/25 · 4/4**（`CT_C_BOUNDARY=allow`） |
| pkg | `bash test/pkg/run.sh` | **165 passed, 0 failed** |
| security | `bash test/security/run.sh` | **10 PASS, 0 EXPECTED-FAIL** |
| sanitizer | `bash selfhost/check-sanitizers.sh` | **OK（711 checks）** |
| REF-1 | `sh test/ref1/run.sh` | **118 passed, 0 failed** |
| J-7 | `sh test/ref1/j7_baseline.sh <bin>` | **3/3** |
| docs | `python3 test/docs/check-docs.py` | **OK** |

> 与 W6c 一致：`check-goldens-ast.sh` 需 `CT_C_BOUNDARY=allow`；仓库内
> `TMPDIR` 会让 C 边界探针误报，本轮用 `/tmp` 独立临时目录。

## 6 版本与边界

- 版本 **1.3.1** 不动；未 push、未 tag、未改 `CTC_VERSION`；未写
  「1.5.0」「v1-PH-5」「重构完成」「G1 交付」。
- `bootstrap/` 只由 `gen-seed.sh` 重新生成；没有手改 seed 字节。

## 7 回滚

| 片 | 回滚 | 影响面 |
| --- | --- | --- |
| 迁移 | `git revert f82909167 b1b731bbf 86fa61d71 8e9c84385` | 目录、module.toml、import/namespace、types.tsv、工具路径、seed 回到 19 声明/4 旧目录 |
| R6-fn | `git revert 96b343110` | `Pkg.h.ct` 与 seed；`pkg_index_refresh` 回 450 行 |
| 文档签收 | `git revert 54ec7c43a` | D-048/D-049 回 `proposed` |
| 整体 | `git reset --hard cc48bdff5`（未 push，本地） | 丢弃本轮全部提交 |

迁移与 R6-fn 互不依赖；单独回退任一，另一片与其余门禁仍绿。详见
[回滚演练](ref1-w6d-rollback.md)。
