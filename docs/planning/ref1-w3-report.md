# REF-1 W3（P2）收口报告：语义边界与巨型类型拆分

> 中文 · 性质：**DEV 起草的 W3 收口证据；REVIEW 2026-12-05 已独立复核（E5-4 通过）；
> 整改轮 B1/B2/B3 闭合后为「W3「P2 交付」（记录式，2026-12-05），D-046 与用户补签待**。
> 红证由 VERIFY 认定、范围由 EDITOR 签、独立复核由 REVIEW 做；本文件不代替任何签字。
> REF-1 归 `v1-PH-3` 第三阶段维护工作流；版本保持 **`1.3.1`**；本波
> **不 bump、不 tag、不 push**。
> 基线：W3 第三轮（R3-2）`a56dd6ba2`；R3-4 第二片开工前 HEAD `065cb4aaa`。
> 卡：[REF-1 工作流](ref1-workstream.md)；路线：[§3 W3](selfhost-refactor-roadmap.md)；
> 方案：[P2](selfhost-refactor-plan.md)；脚本规格：[J-1](ref1-j1-spec.md)；
> 边界：[D-038](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-038.md)（生成 C 逐字节只作 P0/P1 安全网，
> 诊断逐字是硬判据）。

## 0 结论（W3「P2 交付」记录式；D-046/用户补签待）

W3（P2）的五个实现任务 R3-1…R3-5 在代码层面全部完成。REVIEW 2026-12-05 当轮判
E5-4 通过、P2 交付不签（B1/B2/B3，见 §11）；整改轮已闭合三项（§12），按 J-12 §3.1.3
记录式签收「W3「P2 交付」（记录式，2026-12-05）」；**不写「W3 收口」「重构完成」**：

- **R3-1 完成**：`Expr` 70 字段 / 103 方法 → **16 字段 / 18 方法**；
  9 个 `ct_Expr*` 表达式族宿主，单宿主字段最多 15、方法最多 22。
- **R3-2 完成**：`Parser` 43 字段 / 33 方法 → **20 字段 / 23 方法**；
  8 个 W3 >400 函数全部拆到 **≤400**（本分支 299–392 行），helper 全部 ≤121 行。
- **R3-3 完成**：`Stmt` 48 行 / 59 声明符 / 74 方法 → **15 字段 / 25 方法**；
  6 个 `ct_Stmt*` 语句族宿主。
- **R3-4 第一片完成**（前两轮）：`Memory` 迁入 `semantics/`，`->mem->path`
  直读 502 → **0**；`semantics` 不 import `backend::emit|lir`。
- **R3-4 第二片完成**（本轮）：`Memory` 其余 12 字段 111 处直读 → **0**
  （24 个 `semantics::mem_*` 入口）；`chk_*` 10 名 / 71 处直调直读 → **0**
  （`semantics::TypeChk` 的 `ct_ChkHost` + `ct_ChkPos`）；`OwnershipPlanner`
  迁入 `semantics/`，`struct Emitter` 依赖改为注入的 `ct_OwnHost`（26 字段 =
  12 个 live 指针 + 14 个回调，`module.toml rows=["ct_OwnHost"]`），
  `semantics` 对 `backend::emit|lir` 的 import 仍为 **0**；8 个 `backend/emit`
  文件的机械 call-site 由 [D-046](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-046.md) 界定。
- **R3-5 保持**：J-7 三件套 3/3（**342** 诊断逐字、`--types` 58、emit goldens 4/4）。
- **R3-6**：REVIEW 当轮判 E5-4 通过、P2 交付不签（§11）；整改轮闭合 B1/B2/B3，
  W3「P2 交付」（记录式，2026-12-05）；D-046 的 ARCH/EDITOR 记录签收与用户补签待（§12）。

## 1 任务状态（路线 §3 W3）

| ID | 交付 | 状态 | 证据 |
| --- | --- | --- | --- |
| R3-1 | `Expr` 拆 8–10 类型，每类型 ≤20/≤25 | **完成**（9 宿主） | `sh test/ref1/run.sh R3-1`、`R3-1m` |
| R3-2 | `Parser` 按阶段拆；8 个 >400 函数 | **完成** | §3、§4.1；`R3-2` |
| R3-3 | `Stmt` 按语句类拆，≤20 字段、≤25 方法 | **完成**（6 宿主） | `R3-3`、`R3-3m` |
| R3-4 | `semantics` 切片 + `Memory`/`chk_*`/`OwnershipPlanner` 入口化 | **完成**（两片） | §3、§4.2；`R3-4` |
| R3-5 | J-7 三件套：342 诊断逐字、`--types`、生成 C | **保持基线**（3/3 绿） | §5；`sh test/ref1/j7_baseline.sh` |
| R3-6 | P2 证据与签收 | **W3「P2 交付」（记录式）；D-046/用户补签待** | 本文件 §11/§12；[REV 报告](../reviews/2026-12-05-ref1-w3-rev.md) |

## 2 提交链（W3）

前两轮端点（均为本分支祖先）：R3-1 Expr 字段/方法 `9e754147e`、`c23f96106`；
R3-3 Stmt 字段/方法 `d9e26a79c`、`6b2b8185a`；R3-4 第一片 `34d51f667`
（红 `31f9319b6`）。第三轮（R3-2）基线 `a56dd6ba2`，其红/绿对见 §3。

R3-4 第二片（本轮，基线 `065cb4aaa`）：

| 片 | 红提交 | 绿提交 |
| --- | --- | --- |
| Memory 其余字段 | `40b640063` | `eda34ef3b` |
| `chk_*` 判断面 | `9f6a50e8e` | `80f46946c` |
| `OwnershipPlanner` 迁移 | `691f4edb9` | `88683e814` |
| 文档死链 / p88 重钉 | —（docs/p88 红） | `7365e3d8f` |
| 门禁夹具重钉 | —（gate 8 红） | `198eeb194`（lower_layout/dogfood）、`8062e28c8`（p88helpers）、`b83dc680c`（b4_layout） |

> **REVIEW 更正（2026-12-05）**：本表原引 `d31fe02c4`/`d80714f0c`、
> `848c7f3b4`/`15aca00d8`、`320aaa01d`/`9dd9d1061` 属并行分支、不是 HEAD 祖先；
> 本分支实际红/绿对如上。红证按实际对复跑仍 fail，见 [REV 报告](../reviews/2026-12-05-ref1-w3-rev.md) §5.2。

> 本分支 R3-2 的实际红/绿对（上一版报告引用的 `74493940e` 等属并行分支，
> 已按本分支重列）：Parser 字段 `b80afb50c`/`f0c40ffd7`、Parser 方法
> `a04c92d33`/`7a30e8a5e`、`parse_expr_stmt_node` `68143b5a3`/`69b3017bf`、
> `parse_enum_def` `78f2e8cad`/`1d957621d`、`parse_impl` `f7bbbce5d`/`1c73effe7`、
> `parse_trait` `0dcb0e295`/`11b1b91cc`、`parse_func` `ceea4b407`/`c8927112d`、
> `parse_impl_inst` `d631a0239`/`766eb9384`、`pat_parse_atom`
> `df8150def`/`b12417312`、`parse_type` `850553301`/`7ca351638`；
> R2-2 返修 `9cdca1021`。

## 3 红证（T-7）

复跑口径（本轮三片）：把红提交里的 `test/ref1/check_semantics_slice.py`
覆盖进 `git archive <baseline>` 的归档，再在归档里跑该 fixture
（fixture 是静态树检查，不需要构建编译器）；不使用工作树当前产物。

| 片 | baseline | 命令 | 原始输出（节选） | 退出码 |
| --- | --- | --- | --- | --- |
| Memory 其余字段 | `f70f87667` | `python3 test/ref1/check_semantics_slice.py` | `25` 条断言失败，末行 `111 direct mem-><field> reads remain`；24 个 `mem_*` 入口未声明 | 1 |
| `chk_*` 判断面 | `eda34ef3b` | 同上 | `17` 条失败：`71 direct ->chk_* calls remain`、`33 direct ->chk_line/col/arg field reads remain`、`0 semantics::chk_* entry calls` | 1 |
| `OwnershipPlanner` | `80f46946c` | 同上 | `8` 条失败：`backend/emit/OwnershipPlanner.h.ct still exists`、`0 semantics::sb_* calls from the emitter`、`ct_OwnHost`/`sb_assign`/`own_decide` 未声明 | 1 |

复跑命令（示例，红 C）：

```console
$ mkdir -p /tmp/redC && git archive 80f46946c | tar -x -C /tmp/redC
$ git show 691f4edb9:test/ref1/check_semantics_slice.py \
    > /tmp/redC/test/ref1/check_semantics_slice.py
$ (cd /tmp/redC && python3 test/ref1/check_semantics_slice.py); echo $?
check_semantics_slice: FAIL: backend/emit/OwnershipPlanner.h.ct still exists
check_semantics_slice: FAIL: only 0 semantics::sb_* calls from the emitter (expected >= 40)
1
```

> **T-7 baseline（整改轮闭合）**：本分支 rebase 后，31 个 `test(...) 红` 提交中
> 28 个正文 `baseline:` 指向并行分支的旧 sha（非 `HEAD` 祖先）、2 个是祖先但不是父提交
> （`b80afb50c`、`40b640063`）、1 个是父提交（`6e4404ac1`）。红/绿父子 **31/31** 成立；
> 按“message 历史不可改”不重写提交信息，逐条「旧 baseline → 实际父提交」映射见
> [整改报告 §3](ref1-w3-remedy.md)（机器表 `ref1-w3-t7-baseline-map.tsv`），
> J-12 接受该映射。

## 4 实现细节

### 4.1 R3-2（Parser 类型与函数）

- `Parser` 留 20 字段：游标/协作者核心 17 + `ct_ParseTables`（9）+ 
  `ct_ParseState`（17）+ `decl`；三个记录 ≤20 字段。
- 方法：声明阶段 8 方法迁 `ct_ParseDecl`，`Parser` 实测 23 方法。
- 8 个 >400 函数：`parse_type` 611→382、`parse_impl_inst` 498→350、
  `parse_func` 493→332、`pat_parse_atom` 478→299、`parse_enum_def` 427→389、
  `parse_trait` 426→370、`parse_impl` 425→389、`parse_expr_stmt_node` 401→392；
  新 helper 全部 ≤121 行。
- `types.tsv` 244 行、`module.toml` 同步；`--expect` 随本轮增加。

### 4.2 R3-4 第二片（本轮）

**(a) `Memory` 其余字段入口化。** 12 个外部可见字段（`arena`、`sym`、
`in_builtin_layer`、`own_decl`、`nowner`、`own_kind`、`own_var`、`own_base`、
`leak_active`、`leak_frame`、`leak_impl`、`ret_owned`）新增 24 个
`semantics::mem_*` 读写入口；111 处 `mem-><field>` 直读清零。
`arena`/`sym` 的 getter 以 `void *` 交回不透明句柄（unit-name 规则：
一个单元一个主类型），setter 保持类型化；入口体只读写 `Memory` 自己的字段。

**(b) `chk_*` 判断面入口化。** 新 `semantics/TypeChk.h.ct`：

- `ct_ChkHost`：6 个判断函数指针 + `ctx` 的调度表，由 grammar 的
  `expr_types_host()` 调 `chk_bind` 绑定一次；
- `ct_ChkPos`：把 `ct_ExprStaticType` 的 `chk_line/chk_col/chk_arg` 三字段
  收成一个值对象，读写走 `chk_pos_set`（取 `struct Pos`，满足 R2-2 的
  裸 `(int line,int col)` 禁令）/`chk_set_arg`/`chk_pos_*` 入口；
- 入口：`chk_type`/`chk_type_text`/`chk_assignable`/`chk_mcall_args`/
  `chk_callptr_args`/`chk_brace_init`；
- 71 处 `->chk_*`（38 判断调用 + 33 位置字段）清零；实现内部互调改回
  本地 `ck_*`，不回调自己的公开入口（避免入口计数虚高与无谓的一跳）。

**(c) `OwnershipPlanner` 迁入语义切片。** 

- `backend/emit/OwnershipPlanner.h.ct` → `semantics/OwnershipPlanner.type.ct`
  （`namespace semantics`），决策状态与打印半部原样保留；
- 新 `ct_OwnHost` 值对象：**26 字段** = 12 个 live 指针
  （`out`/`ntmp`/`cur_ret`/`ginst`/`cbody`/`gtparam`/`gtarg`/`gtntparam` 等）
  + **14 个**打印/查询回调（`emit_expr`/`emit_indent`/`emit_hoists`/
  `emit_type_name_dims`/`hoist_rvalue`/`fail_from`/`node_mentions`/
  `export_name`/`prefix`/`text_place_p`/`view_ret`/`text_has_word`/
  `life_needs_handle_guard`/`is_builtin_box`）；`semantics/module.toml`
  以 `rows = ["ct_OwnHost"]` 声明该纯数据记录，`module_check --limits` 按 row 免字段上限；
- 新 `backend/emit/OwnBind.h.ct`：`own_host_init(&g_emit)` 装表 +
  `own_host()`；`ct_emit_bind` 先装表再 `sb_clear`；
- emit 侧 108 处调用改走 `semantics::sb_*/adt_*/own_decide/own_move_index`；
- 语义单元内 0 处 `struct Emitter`、0 处 `backend::emit|lir` import。

**(d) 门禁夹具随迁。** `layering_check` 增加 `semantics::TypeChk` 缝
（parse 侧 2 单元 + 负例）；`lower_layout_check` 的 planner 路径/import/
selftest 拼写重钉；`dogfood_baseline.json` 按 §S11 做「纯域转移」重钉
（`backend/emit` ↔ `semantics` 合计不变）。

## 5 J-7 三件套（R3-5）

入口：`sh test/ref1/j7_baseline.sh <ct-ast>`。

| # | 结果 |
| --- | --- |
| 1 | `23 passed, 0 failed`；manifest **342** 行，exit + stderr sha256 逐条一致 |
| 2 | `c2p: 58 passed, 0 failed` |
| 3 | `check-emit-goldens: 4/4` |

汇总：`j7_baseline: 3 passed, 0 failed`。342 vs 计划文字「345」的差异早于
本波，按 D-038 不静默重钉，留 REQ/REV 裁定。

## 6 指标（before → after）

| 指标 | 065cb4aaa | 本轮 HEAD | 口径 |
| --- | ---: | ---: | --- |
| `Expr` 字段/方法 | 16 / 18 | **16 / 18** | `module_check --limits` |
| `Parser` 字段/方法 | 20 / 23 | **20 / 23** | 同上 |
| `Stmt` 字段/方法 | 15 / 25 | **15 / 25** | 同上 |
| `ct_OwnHost` 字段/回调 | 26 / 14 | **26 / 14** | `module_check --limits … --type ct_OwnHost`（row 免字段上限；14 个函数指针不是方法） |
| W3 >400 函数 | 0 | **0** | `fn_size --all --max 400`（8 个余项全属 W5/W6） |
| `types.tsv` 行数 | 244 | **249** | `module_check --types --expect 249` |
| 编译器单元数 | 105 | **107** | `module_check --check --recursive --baseline` |
| `mem-><field>` 直读 | 111 | **0** | `check_semantics_slice.py` |
| `->chk_*` 直调/直读 | 71 | **0** | 同上 |
| `semantics` 的 `backend::emit|lir` import | 0 | **0** | 同上（fixture） |
| 直读总量 | 2895 | **2895** | `direct_read_check.py --check --max 7000` |
| 发射 C 行数 | 131632 | **133016** | `p88_metrics.sh`（+1384） |
| `Emitter.h.ct` 行数 | 1655 | **1657** | 同上（+2：`OwnBind` import / `own_host_init`） |
| REF-1 断言 | 81 | **81** | `sh test/ref1/run.sh` |
| 版本 | 1.3.1 | **1.3.1** | `CTC_VERSION` |

仍超 400 的 8 个函数全部属于后续波：`lw_expr_body` 891、`run` 866、
`em_expr_mcall` 660、`lw_pw_expr` 647、`lw_pw_stmt` 541、`emit_impls` 532、
`pkg_index_refresh` 450、`load_unit` 448（W5/W6 债，不属 W3）。

## 7 门禁（本轮复跑）

| 门禁 | 结果 |
| --- | --- |
| check-all（10 道硬门禁） | **OK（10 hard gates green）**；L0 `4 passed, 0 failed`、pkg 套件 0 failed、security `10 PASS` |
| check-ast | `1845 passed, 0 failed, 6 skipped`（check-all gate 8；含 p88helpers / b4_layout / lower_layout / dogfood 的 selftest） |
| seed | `check-seed: OK (104 .c + 106 .h, two rebuild rounds byte-identical, hand-edit negative red)` |
| goldens | `check-goldens-ast: 25/25`；J-7 emit goldens `4/4` |
| pkg | check-all gate 7 绿（package manager 套件 0 failed） |
| security | `security probes: 10 PASS, 0 EXPECTED-FAIL`（gate 14） |
| sanitizer | `check-sanitizers: OK (711 checks, no sanitizer report)`（独立复跑） |
| REF-1 | `81 passed, 0 failed` |
| J-7 | `j7_baseline: 3 passed, 0 failed`（342 行 manifest 条条 exit+stderr sha256 一致） |
| 文档 / 治理 | `check-docs: OK`；`p88_metrics: 9/9`；`g0` / `g8` 绿 |
| 附加 | `unit-name-lint: 106 units, 0 violations, 28 baselined`；`layering: OK`（parse→Memory 26/26、parse→TypeChk 2/2、backend→frontend 132/178）；`module_check --check --recursive --baseline` 绿、`--types --expect 249`；`direct_read 2895/7000`；`fn_size --all --max 400` 仅余 8 个 W5/W6 函数 |

> **TMPDIR 注意**：`sh130` 与 `p88_metrics` 的路径/行数钉子要求 TMPDIR 在仓库外
> （本轮用 `/tmp/dev-ref1w3d`）。把 TMPDIR 设到仓库内会让发射 C 带相对路径、
> `p88` 行数与 doc 钉差 30，这不是代码回归。

## 8 边界与风险

- **不做的事**：不改用户语法 / C 诊断码 / ABI；不 bump 版本、不 tag、不 push；
  不手改 `bootstrap/`（每片用 `gen-seed.sh` 重生成）；不把「逐字」重钉成
  「看起来一样」。
- **发射 C +1384 行**：全部来自编译器自身源码的入口/值对象/调度表
  （24 个 `mem_*`、11 个 `chk_*`、`ct_OwnHost`+`OwnBind`、限定调用）；
  用户语料与 goldens 逐字节不变（J-7 3/3、seed 两轮）。
- **领域棘轮重钉**：`backend/emit` 的 L2 计数下降、`semantics` 上升，
  `dogfood_metrics --check` 按「纯域转移」重钉；合计不变（§S11）。
- **`ct_OwnHost` 是注入记录**（**26 字段** = 12 个 live 指针 + **14 个**回调；
  `module.toml rows=["ct_OwnHost"]`），不是 W3 的状态宿主；W3 的 ≤20/≤25 仍按
  `Expr`/`Parser`/`Stmt` 等状态宿主计。旧报告 §4.2(c)/§8 的「24 字段 / 13 回调」
  已按实测更正（§12.2）。
- **342 vs 345**：诊断 manifest 条数差异早于本波，按 D-038 不静默重钉。
- **R3-2 红证 baseline 字段**：见 §3 的「已知证据缺口」，需 VERIFY/REV 裁定。

## 9 收尾与未完成

### 9.1 本轮收尾

- 文档死链：`OwnershipPlanner` 迁移后 8 份文档的 14 个旧路径链接改为
  `semantics/OwnershipPlanner.type.ct`；`check-docs` 0 问题。
- p88 发射行数重钉；`p88_metrics: 9/9`。
- 门禁夹具：`lower_layout_check` / `dogfood_baseline` 随迁重钉。

### 9.2 未完成 / 不签项

1. **R3-6 签收**：整改轮已闭合 B1/B2/B3（§12），W3「P2 交付」（记录式，2026-12-05）；
   D-046 的 ARCH/EDITOR 记录签收与用户补签未齐，**不写「W3 收口」**。
2. **342 vs 345**：维持 342 裁定；345/343 是文档陈旧文字，由 REQ 纯文档修正，不重钉 manifest。
3. **R3-2 红证 baseline 字段**：已闭合（[整改报告 §3](ref1-w3-remedy.md)）：31 个红提交按实际父提交逐条映射，
   红/绿父子 31/31，message 历史不改写；J-12 接受该映射。
4. **W5/W6 的 8 个 >400 函数**：不属 W3，留给 R5/R6。
5. **LIR 共享 `OwnershipAnalyzer`**：P2 只把 planner 迁入 `semantics`；
   LIR 的 `lw_sb_*` 仍是一份独立实现，删除/共享决策归 W5（方案 §P4）。
6. **D-046 自然人签字**：ARCH/EDITOR 为记录式，USER 未签；补签前不得写
   「D-046 已由自然人签收」或「D-040 已改判」。

## 10 sha 索引

| 项 | sha |
| --- | --- |
| W3 第三轮基线（R3-2 开工） | `a56dd6ba2` |
| R3-4 第二片基线 | `065cb4aaa`（docs 后实际父提交 `f70f87667`） |
| R3-4 第一片（前两轮）红 / 绿 | `31f9319b6` / `34d51f667` |
| Memory 字段 红 / 绿 | `40b640063` / `eda34ef3b` |
| `chk_*` 红 / 绿 | `9f6a50e8e` / `80f46946c` |
| OwnershipPlanner 红 / 绿 | `691f4edb9` / `88683e814` |
| 文档 / p88 重钉 | `7365e3d8f` |
| 门禁夹具重钉（lower_layout / dogfood） | `198eeb194` |
| 门禁夹具重钉（p88helpers） | `8062e28c8` |
| 门禁夹具重钉（b4_layout） | `b83dc680c` |
| R3-6 B2 代码提交（rows/module_check） | `6cadb74f4` |

## 11 REVIEW 复核（2026-12-05）

> 席位：REV（J-7 诊断逐字/golden）兼 REVIEW（W3 独立复核）；单会话 `self-review`，
> 用户补签待。复核树 HEAD `3e0ae885c`；只写报告/治理，不改源码/版本/seed/tag。
> 完整命令与证据见 [REV 报告](../reviews/2026-12-05-ref1-w3-rev.md)。
>
> **本节保留当轮（B1/B2/B3 未闭合时）的原始复核结论；整改轮复核见 §12。**

- **E5-4 通过**：`Expr` 16/18、`Stmt` 15/25、`Parser` 20/23；W3 >400 = 0；
  `semantics` 对 `backend::emit|lir` import = 0；J-7 3/3（342 诊断逐字、`--types` 58、
  goldens 4/4）；REF-1 81/0；check-all 10 道、seed 104+106、sanitizer 711。
- **P2 交付不签**：D4.4 范围（`81aa71037..HEAD` 命中 8 个 `backend/emit` 文件）、
  `ct_OwnHost` 26 字段 vs `module_check` 20 上限（row 口径未在 module.toml 落地）、
  T-7 baseline 30/31 非父提交（28 非祖先 + 2 祖先非父）；VERIFY/EDITOR/REQ 未签。详见 REV §7。
- **342 裁定**：manifest 自 `v1.3.1` 起 342 行未变，342 为准；345/343 是陈旧文字。
- **报告更正**：§2/§3/§10 的 R3-4 第二片 sha 已按本分支实际红/绿对改写；
  §3 的「已知证据缺口」从 R3-2 十处扩大到 31 个红提交中的 30 处（28 非祖先 + 2 祖先非父）。

## 12 整改轮（2026-12-05，记录式）

- B1/B2/B3 的闭合、8 文件白名单、`ct_OwnHost` 26/14 与 31 行 T-7 映射、门禁复跑与
  记录式签收：见 [W3 整改轮报告](ref1-w3-remedy.md)。
- 整改轮代码提交 `6cadb74f4`；文档提交 `ae450775f`。版本保持 `1.3.1`；不 bump、不 tag、不 push。
- 结论：**W3「P2 交付」（记录式，2026-12-05；D-046/用户补签待）**；不写「W3 收口」「重构完成」。
