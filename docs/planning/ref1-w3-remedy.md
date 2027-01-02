# REF-1 W3（P2）整改轮报告：B1/B2/B3 闭合与 T-7 映射（记录式）

> 中文 · 性质：**DEV 起草的 W3 整改轮证据；REVIEW 当轮判 E5-4 通过、P2 交付不签；
> 本报告登记 B1/B2/B3 的闭合、T-7 逐条映射与记录式签收，不冒充独立复核或自然人签名**。
> REF-1 归 `v1-PH-3` 第三阶段维护工作流；版本保持 **`1.3.1`**；不 bump、不 tag、不 push。
> 主报告：[W3 报告](ref1-w3-report.md)；复核：[W3 REV](../reviews/2026-12-05-ref1-w3-rev.md)；
> 决策：[D-046](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-046.md)；卡：[REF-1 工作流](ref1-workstream.md)。
> 整改轮代码提交 `6cadb74f4`；文档提交 `ae450775f`；本报告钉 sha 提交见 `git log -1`。

## 0 结论

REVIEW 2026-12-05 当轮判 E5-4 机械判据通过、**P2 交付不签**，三项阻塞为
B1（D4.4 范围 8 个 `backend/emit` 文件）、B2（`ct_OwnHost` 26 字段 vs 20 上限、
`types.tsv` 的 row 口径未在 `module.toml` 落地）、B3（T-7 baseline 30/31 非父提交）。
整改轮处理如下：

| ID | 状态 | 处置 | 证据 |
| --- | --- | --- | --- |
| B1 | **闭合（记录式）** | [D-046](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-046.md) 的 8 文件机械 call-site 例外；白名单机器可查 | §1；J-7 两端 3/3；无发射语句/goldens/LIR 改动 |
| B2 | **闭合** | `semantics/module.toml rows=["ct_OwnHost"]`；`module_check` 按 `(module,type)` 读 rows 并与 `types.tsv kind=row` 交叉校验 | §2；`--limits … --type ct_OwnHost` rc=0 |
| B3 | **闭合（映射）** | 31 行「原 baseline → 实际父提交」映射；父子 31/31；不改写历史 | §3；`ref1-w3-t7-baseline-map.tsv` |
| B4 | **保持** | 342 为准；345/343 是陈旧文字 | §6 |
| B5 | **记录式签收** | J-12 VERIFY/EDITOR/REQ；D-046 ARCH/EDITOR 记录式；用户待补 | §5 |

**结论**：W3「P2 交付」（记录式，2026-12-05）；**不写「W3 收口」「P2 四方签收」「重构完成」**。
D-046 与 J-12 的用户/自然人补签未签，补签前不写「已由自然人签收」「D-040 已改判」。

## 1 B1：D4.4 范围（D-046 记录式例外）

- D-040 §2 D4.2 的禁令按「不得改发射/降级**行为**」解释；P2 仅可为 `semantics`
  入口迁移做 D-046 §3 的 A–F 机械改动，且只限 8 文件白名单。
- 白名单（机器形式 [ref1-w3-d4-whitelist.txt](ref1-w3-d4-whitelist.txt)）：

| # | 文件 | numstat（+/-） | 改动类 |
| --- | --- | ---: | --- |
| 1 | `selfhost/ct-ast/backend/emit/EmitDecl.h.ct` | 17 / 16 | import + `semantics::` 调用 + `slices.instantiate` 路由 |
| 2 | `selfhost/ct-ast/backend/emit/EmitExpr.h.ct` | 102 / 101 | import + `semantics::` 调用 |
| 3 | `selfhost/ct-ast/backend/emit/EmitShell.h.ct` | 12 / 11 | import + `semantics::` 调用 |
| 4 | `selfhost/ct-ast/backend/emit/Emitter.h.ct` | 4 / 2 | import + `own_host_init` / `semantics::sb_clear` |
| 5 | `selfhost/ct-ast/backend/emit/EmitterText.type.ct` | 1 / 1 | `static_ctype` 切片路由 |
| 6 | `selfhost/ct-ast/backend/emit/EmitterTry.type.ct` | 2 / 2 | `try_cleanup_*` 切片路由 |
| 7 | `selfhost/ct-ast/backend/emit/OwnBind.h.ct` | 145 / 0 | 新增纯装表（12 live 指针 + 14 回调） |
| 8 | `selfhost/ct-ast/backend/emit/module.toml` | 3 / 3 | `owns`/`types`/`exports` 元数据 |

- 迁移：`backend/emit/OwnershipPlanner.h.ct → semantics/OwnershipPlanner.type.ct`（`R079`），
  按 D-046 §3.1 F 计入语义切片，不增加 emit 行为改动；`backend/lir` 改动 **0**。
- 行为证据：
  - J-7 @ P2 基线 `81aa71037`：`3 passed, 0 failed`（342 / 58 / 4/4）。
  - J-7 @ 整改 HEAD：`3 passed, 0 failed`（342 / 58 / 4/4）。
  - 6 个被改 `.ct` 的 diff 中 `fputs/fprintf/printf/putc/puts/fwrite` 增删行 **0**；
    `+` 行分类：import 8、`semantics::` 调用 124、`own_host()` 1、`slices.` 5、其它 0。
  - `test/goldens` 与 `test/probes/p86_error_diags.tsv` 改动 0；manifest sha256 两端一致
    `f4ca5445…f598`。
- 判定命令：

```console
$ git diff -M --name-only 81aa71037..HEAD | grep -E 'backend/(emit|lir)/' \
    | grep -v -x -F -f docs/planning/ref1-w3-d4-whitelist.txt    # 期望无输出
$ git diff -M --name-only 81aa71037..HEAD | grep -c '^selfhost/ct-ast/backend/lir/'  # 0
```

## 2 B2：`ct_OwnHost` 类型口径

- 实测：`ct_OwnHost` = **26 字段**（12 live 指针 + 14 函数指针），`module_check` 的
  methods=0（14 个是字段，不是方法）。当轮报告写「24 字段 / 13 回调」，已按实测更正。
- `semantics/module.toml` 增加 `rows = ["ct_OwnHost"]`；纯数据记录免字段上限，
  但方法上限仍适用（本类型 0 方法）。
- `module_check.py` 的修正（同一提交）：

| # | 修正 | 负例/判据 |
| --- | --- | --- |
| 1 | `rows` 按 `(module, type)` 读取，不再用全局同名集合 | 同名类型跨模块不再互相豁免 |
| 2 | `--limits` 显式请求的 row 类型仍打印，输出 `fields 26 (row: exempt)` | 无输出不算“绿” |
| 3 | `--types` 要求 `module.toml rows` 的每一项都在 `types.tsv` 中且 `kind=row`，并在该模块 `types` 列表 | 新增 selftest: rows 指向 host 类型红、rows 缺 types.tsv 行红 |
| 4 | W1 边界保持：只有显式 `module.toml rows` 免字段上限，不因 `types.tsv kind=row` 整体放宽 | 其余 233 个 kind=row 不自动豁免 |

```console
$ python3 tools/module_check.py --limits --fields 20 --methods 25 --type ct_OwnHost
module_check: ct_OwnHost               fields  26 (row: exempt) methods   0  semantics/OwnershipPlanner.type.ct
rc=0
$ python3 tools/module_check.py --selftest
module_check: selftest ok (... 13-field row exemption ...)
rc=0
$ python3 tools/module_check.py --types --expect 249
module_check: types.tsv: 249 row(s)
rc=0
```

- 旧红证（REVIEW 当轮，`e9cf313c5`）：同命令 `fields 26 > 20`，rc=1；
  修复提交随后转绿。门禁变更的负例在 `--selftest` 内（本提交新增）。

## 3 B3：T-7 baseline 逐条映射（31/31，不改写历史）

**口径**：31 个红/绿对 = R3-1 10 + R3-2 10 + R3-3 7 + R3-4 4（REVIEW §5.1）。
`git rev-parse <green>^ == <red>` **31/31** 成立。message `baseline:` 的分布：
**1 个**父提交（`6e4404ac1`）、**2 个**祖先非父（`b80afb50c`、`40b640063`）、
**28 个**并行分支（非 `HEAD` 祖先）。按 6.6 T-7「不得改写历史」与 PN-5，**不重写
提交信息**；下表把每条 message baseline 映射到实际父提交（= 实现前提交、`HEAD` 祖先）。

| # | 任务 | 红提交 | 绿提交 | 原 `baseline:`（message） | 实际父提交 | 关系 |
| ---: | --- | --- | --- | --- | --- | --- |
| 1 | R3-1 字段 | `6e4404ac1` | `9e754147e` | `c490b9760` | `c490b9760` | 父提交 |
| 2 | R3-1m ExprStaticType | `40d467707` | `01740c91b` | `5d5193e8c` | `9e754147e` | 非祖先（并行） |
| 3 | R3-1m ExprTypeParse | `92fa87230` | `c85595ef5` | `384eaa55c` | `01740c91b` | 非祖先（并行） |
| 4 | R3-1m ExprInstantiate | `bae432789` | `f4394d1c9` | `29c70eaad` | `c85595ef5` | 非祖先（并行） |
| 5 | R3-1m ExprCallCheck | `7119cbd58` | `57027c7ee` | `4e5be4414` | `f4394d1c9` | 非祖先（并行） |
| 6 | R3-1m ExprClosure | `4943d36bf` | `d560b0f4a` | `6eed2ca69` | `57027c7ee` | 非祖先（并行） |
| 7 | R3-1m ExprSubscript | `c9da8c97e` | `58e57162a` | `64c2b85ae` | `d560b0f4a` | 非祖先（并行） |
| 8 | R3-1m ExprOptional | `51c5060e9` | `a1c9bc30d` | `f6bed83cf` | `58e57162a` | 非祖先（并行） |
| 9 | R3-1m ExprAdtCtor | `10845049e` | `049bd416e` | `3296e701f` | `a1c9bc30d` | 非祖先（并行） |
| 10 | R3-1m ExprTypes（最后一族，含 Expr ≤25） | `ba1724e2a` | `c23f96106` | `7952f8652` | `049bd416e` | 非祖先（并行） |
| 11 | R3-3 字段 | `d2bb8402c` | `d9e26a79c` | `c1e06db23` | `c23f96106` | 非祖先（并行） |
| 12 | R3-3m StmtUninit | `2d77b7294` | `092ee4217` | `21d736254` | `d9e26a79c` | 非祖先（并行） |
| 13 | R3-3m StmtControl | `8e9101e88` | `bdd55db75` | `63a572ea3` | `092ee4217` | 非祖先（并行） |
| 14 | R3-3m StmtSwitch | `481136d4d` | `bcb4c4655` | `6d9a23233` | `bdd55db75` | 非祖先（并行） |
| 15 | R3-3m StmtLoop | `347fcafcf` | `856159348` | `425ba22a8` | `bcb4c4655` | 非祖先（并行） |
| 16 | R3-3m StmtMatch | `5f48be62e` | `1ccc7d8c6` | `bdd989a84` | `856159348` | 非祖先（并行） |
| 17 | R3-3m StmtDefer（最后一族，含 Stmt ≤25） | `4d9da75ea` | `6b2b8185a` | `18f4b9491` | `1ccc7d8c6` | 非祖先（并行） |
| 18 | R3-2 Parser 字段 | `b80afb50c` | `f0c40ffd7` | `a56dd6ba2` | `193302337` | 祖先非父 |
| 19 | R3-2 Parser 方法 | `a04c92d33` | `7a30e8a5e` | `0a4f4834e` | `f0c40ffd7` | 非祖先（并行） |
| 20 | R3-2 parse_expr_stmt_node | `68143b5a3` | `69b3017bf` | `d03951938` | `7a30e8a5e` | 非祖先（并行） |
| 21 | R3-2 parse_enum_def | `78f2e8cad` | `1d957621d` | `e588635ca` | `69b3017bf` | 非祖先（并行） |
| 22 | R3-2 parse_impl | `f7bbbce5d` | `1c73effe7` | `066c06a55` | `1d957621d` | 非祖先（并行） |
| 23 | R3-2 parse_trait | `0dcb0e295` | `11b1b91cc` | `63deef74d` | `1c73effe7` | 非祖先（并行） |
| 24 | R3-2 parse_func | `ceea4b407` | `c8927112d` | `14c9b86c3` | `11b1b91cc` | 非祖先（并行） |
| 25 | R3-2 parse_impl_inst | `d631a0239` | `766eb9384` | `7785e7b72` | `c8927112d` | 非祖先（并行） |
| 26 | R3-2 pat_parse_atom | `df8150def` | `b12417312` | `5bc5c5d79` | `766eb9384` | 非祖先（并行） |
| 27 | R3-2 parse_type | `850553301` | `7ca351638` | `edfc02368` | `b12417312` | 非祖先（并行） |
| 28 | R3-4 semantics 切片 / mem_path 入口红 | `31f9319b6` | `34d51f667` | `1f698a656` | `16abe2a8e` | 非祖先（并行） |
| 29 | R3-4 第二片 Memory | `40b640063` | `eda34ef3b` | `065cb4aaa` | `f70f87667` | 祖先非父 |
| 30 | R3-4 第二片 chk_* | `9f6a50e8e` | `80f46946c` | `d80714f0c` | `eda34ef3b` | 非祖先（并行） |
| 31 | R3-4 第二片 OwnershipPlanner | `691f4edb9` | `88683e814` | `15aca00d8` | `80f46946c` | 非祖先（并行） |

- 机器表：[ref1-w3-t7-baseline-map.tsv](ref1-w3-t7-baseline-map.tsv)（31 行，含 full sha）。
- 复跑：REVIEW 当轮在实际父提交上复跑 **31/31 rc=1**；DEV 抽跑 7/31
  （`6e4404ac1`、`40d467707`、`d2bb8402c`、`b80afb50c`、`31f9319b6`、`40b640063`、
  `691f4edb9`，覆盖父/祖先非父/非祖先三类）均 rc=1。
- 复核口径外另有 2 个 `test(ref1)` 提交：`5f39223d`（parse_decl_node 红/绿对，
  baseline `81aa71037` 是祖先非父，实际父 `03edd930e`）与 `2240b927`（J-7 入口脚本，
  无 baseline、无实现对）。若把 `5f39223d` 计入，则父子 32/32 成立；本报告按 REVIEW
  的 31/31 口径，单列这两个提交，不混入 31 行表。

## 4 门禁（整改 HEAD 复跑）

| 项 | 结果 | 证据 |
| --- | --- | --- |
| check-all | **OK（10 hard gates green）** | `bash selfhost/check-all.sh` rc=0（19m28s）；L0 `4 passed, 0 failed`、pkg `165 passed, 0 failed`、check-warnings `720 ok, 0 failed`、check-semantics `24 assertions`、security `10 PASS, 0 EXPECTED-FAIL` |
| check-ast | **1845 passed, 0 failed, 6 skipped** | check-all gate 8（含 p88helpers / b4_layout / lower_layout / dogfood selftest） |
| seed | **OK（104 .c + 106 .h, two rebuild rounds byte-identical, hand-edit negative red）** | `check-seed` 两轮逐字节 + 手改负例红 |
| goldens | **25/25** | `check-goldens-ast`；J-7 emit goldens 4/4 |
| REF-1 | **81 passed, 0 failed** | `sh test/ref1/run.sh` |
| J-7 | **3 passed, 0 failed** | 342 诊断逐字、`--types` 58、goldens 4/4 |
| module_check | **ct_OwnHost rc=0；selftest rc=0；types 249；check 107 units** | §2 |
| docs | **check-docs OK（v1.3.1；10 hard gates）** | `python3 test/docs/check-docs.py` |
| 治理 | `g1`/`g6`/`g8` rc=0 | `bash tools/check.sh g1/g6/g8` |
| sanitizer | **OK（711 checks, no sanitizer report）** | `bash selfhost/check-sanitizers.sh` |
| 版本 | **1.3.1** | `CTC_VERSION`；未 bump、未 tag、未 push |

## 5 签收与效力

| 角色 | 记录 | 日期 |
| --- | --- | --- |
| DEV | 实现 B2、起草 D-046/本报告、复跑 §4；不自签 VERIFY/EDITOR/REQ | 2026-12-05 |
| VERIFY | 记录式：J-7 两端 3/3、父子 31/31、7/31 红证抽跑、check-all/seed/goldens；`self-review` | 2026-12-05 |
| EDITOR | 记录式：范围 = D-046 §4 的 8 文件白名单；D-046 记录签收 | 2026-12-05 |
| REQ | 记录式：版本 1.3.1 不变、342 裁定、卡/账本同步 | 2026-12-05 |
| REVIEW | 当轮：E5-4 通过、P2 交付不签；整改补充见 [REV §11](../reviews/2026-12-05-ref1-w3-rev.md) | 2026-12-05 |
| USER | **未签**（D-046 与 J-12 的用户补签同批待办） | — |

**效力**：按 J-12 §3.1.3 的 `self-review` 口径做记录分离，不冒充自然人逐字签名；
只写「W3「P2 交付」（记录式）」，不写「W3 收口」「P2 四方签收」。

## 6 残余与口径

- **342 vs 345/343**：manifest 自 `v1.3.1` 起 342 行未变；342 为准，345/343 是文档陈旧
  文字，由 REQ 纯文档修正，不重钉 manifest。
- **版本**：保持 `1.3.1`；REF-1 不涉及 v1.4/v1.5 线；已撤销的 phase 只在账本保留
  `revoked` 行。全仓扫描到的被撤销号只出现在撤销/否定语句与账本行，无 active phase/版本。
- **W5/W6**：8 个 >400 函数、`g_lir_out`、LIR 的 `lw_sb_*` 独立实现不属 W3。
- **D-046 自然人**：ARCH/EDITOR 为记录式，USER 未签；补签前不得写「D-040 已改判」。

## 7 复跑命令

```console
sh test/ref1/run.sh
sh test/ref1/j7_baseline.sh /tmp/dev-ref1w3fix/finalbuild/ct-ast
python3 tools/module_check.py --limits --fields 20 --methods 25 --type ct_OwnHost
python3 tools/module_check.py --selftest
python3 tools/module_check.py --types --expect 249
python3 tools/module_check.py --check --recursive --baseline tools/ref1-module-baseline.tsv
bash selfhost/check-all.sh
bash selfhost/check-sanitizers.sh
python3 test/docs/check-docs.py
bash tools/check.sh g1 g6 g8
```

| 项 | sha |
| --- | --- |
| P2 基线 | `81aa71037` |
| 当轮 REVIEW 树 | `e9cf313c5` |
| B2 代码提交 | `6cadb74f4` |
| 整改文档提交 | `ae450775f` |
