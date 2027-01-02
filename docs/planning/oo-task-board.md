# OO 重构任务板（2026-12-12）

> 状态：active。  
> 唯一排期：[oo-refactor-schedule.md](oo-refactor-schedule.md)；唯一类型表：[type-spec.tsv](../design/oo-type-spec.tsv)。

## 1 席位

| 角色 | 席位 |
| --- | --- |
| ARCH/REQ | `lead` |
| DEV | `dev-v136` |
| REV | `review-p42` |
| EDITOR | `judge-p39-2` |

## 2 S0 冻结（12-12～12-18）

| ID | 任务 | Owner | 交付 | 验收 |
| --- | --- | --- | --- | --- |
| S0-01 | baseline 冻结 | ARCH | `oo-s0-freeze.md`：HEAD、TSV sha、6 红原文、check 输出 | **done**（2026-12-12，命令逐条贴出） |
| S0-02 | 审计附录 | ARCH | D-087 §3 八项映射到判据/命令/阈值/责任 | **done**（八项无空项，见 `oo-s0-freeze.md` §5） |
| S0-03 | DDR schema + join | ARCH | `ddr`/`ddr_signed` 列；**不交 checker**（checker 归 S0.5-03/DEV） | **schema done**；checker 归 S0.5-03 |
| S0-04 | view/naming checker | DEV | `tools/check-oo-view.py`、`tools/check-naming.py` | **done**（已入库；不接 CI） |
| S0-05 | 6 张批次卡 | ARCH | [oo-batches/](oo-batches/) 7 卡冻结（含 B5.5） | **done**（冻结日期/签字/锚点 + verify/回滚） |
| S0-06 | `#c-name` 规范 | ARCH | D-087/S5.5 的语法、raw 映射、ABI 对照 | **done**（37 名/464 次、511 行 baseline、4 负例、normative） |
| S0-07 | B6b 立案 | REV | `Parser`/`LowerSession`/`PkgInstall` 三个 issue | file:line + 复现 |
| S0-08 | S0 冻结评审 | REV/EDITOR | 冻结结论 | **done**（2026-12-12，`review-p42` REV 复核 + `judge-p39-2` EDITOR 复签；[rev3](../reviews/2026-12-12-oo-s0-freeze-rev3.md)）；S0.5 可整体启动，S0.5-03 先行 |

## 3 S0.5 DDR（12-21～02-05）

| ID | 任务 | Owner | 起止 | 验收 |
| --- | --- | --- | --- | --- |
| S0.5-01 | TSV 数据修复 | ARCH | 12-21～12-25 | 存活类型无 `owner='-'`/`c_name='-'` | **done**：`c_name`/`owner` 均 0（见 [报告](oo-s0.5-01-owner-report.md)） |
| S0.5-02 | W1 DDR：TModule/S1–S3 类型 | DEV+ARCH | 12-28～01-15 | **done**：517/517，REV PASS |
| S0.5-03 | DDR checker | DEV | 12-21～01-08 | **done**：`--check` 517/38，selftest 10 |
| S0.5-04 | W2 DDR：其余类型 | DEV | 01-16～02-05 | **done**：517 全覆盖，REV PASS |
| S0.5-05 | 抽样复核 | REV | 01-11～02-05 | **PASS**：host/session 101/101、row 27/27（[rev6](../reviews/2026-12-12-oo-s0.5-ddr-rev6.md)）；见 [复核](../reviews/2026-12-12-oo-s0.5-ddr-rev.md) |
| S0.5-06 | S0.5 收口 | REV/EDITOR | 02-05 | **done**：五条 exit（[closeout](../reviews/2026-12-12-oo-s0.5-closeout.md)） |

## 4 S1 TModule（02-08～03-05）

| ID | 任务 | Owner | 验收 |
| --- | --- | --- | --- |
| S1-01 | TModule DDR/6 view | ARCH | 48 方法、6 const view、graph_has_cycle | **done**：6 const view + graph_has_cycle（`5eac6e567`） |
| S1-02 | 删 6 facade | DEV | `grep ct_Tmod` = 0 | **done**：6 facade 全删（B1–B6，`c8e16c4f9`）；legacy=0；view_writes 136 留 S1-03 |
| S1-03 | 141 写穿归零 | DEV | `check-oo-view.py` view_writes=0 | **done**：136 view 写 + 5 计数器改为 TModule 写行为方法（41 setter + 4 计数器，`ae8185482`）；`const_views=6 mutable_views=0 legacy=0 view_writes=0 host_writes=0 view_method_calls=0`；seed 重钉（`a2d0c3a72`），check-seed 两轮逐字节；p88 emitted pin 189501 -> 189939；`CT_C_BOUNDARY=allow` 下 `check-all` 10 门绿 |
| S1-04 | 调用点迁移 | DEV | 724 `.ct` 引用 | **done**：`tmod_adt_add_*` -> `adt_view_add_*`（4 处），seed 重钉；`grep ct_Tmod=0` |
| S1-05 | 编译 green | DEV | `check-ast` 0 failed | **done**：默认 strict `bash selfhost/check-ast.sh` 为 `1895 passed / 0 failed / 6 skipped`（`TMPDIR` 在仓外，`a018502c4` 后）；`check-all` 亦 `OK (10 hard gates green)`。不再需要 `CT_C_BOUNDARY=allow`；6 红根因与护栏见下条 S1-05 复核 |
| S1-06 | S1 复核 | REV | 单提交可 revert | **done**（REV PASS 2026-12-12）：单提交在 HEAD 上 B6/seed/任务板各有冲突、边界清楚；逆序批量 4 提交 4/4、完整 15 提交 15/15 clean；回退后 `ct_Tmod` 724 引用 / 6 facade、`check-oo-view view_writes=141 legacy=6`、`--check` rc=1（预期）、seed 编译通过。报告 [2026-12-12-oo-s1-06-rev.md](../reviews/2026-12-12-oo-s1-06-rev.md)；EDITOR `judge-p39-2` 复签 2026-12-12 |

> S1-03 交接（2026-12-12）：默认 `CT_C_BOUNDARY`（strict）下 `check-ast` 为 `1887 passed / 6 failed / 7 skipped`，6 项红为 `p64_freestanding`、`lang32/r2`、`lang32/t`、`lang37/format`、`lang43/payload`、`PH-72-R1 maxcalls`。干净 HEAD 归档（`bf721e7b2` 的 seed 编译器）逐项复现：SH-158 strict 边界把运行时 helper（`ct_str_*`）、`--alloc` 映射的 `malloc` 与未定义原型误拒，不属 S1-03。`CT_C_BOUNDARY=allow bash selfhost/check-ast.sh` 为 `1893 passed / 0 failed / 7 skipped`，`CT_C_BOUNDARY=allow bash selfhost/check-all.sh` 为 `OK (10 hard gates green)`；该基线红需由 SH-158 后续或 REQ 另立案处理。

> S1-05 复核（2026-12-12，DEV）：上条的 6 红是**仓内 `TMPDIR` 假红**，不是 SH-158 误拒——6 个夹具都把 `.ct` 写进 `${TMPDIR}`，`test/c-boundary-wrap.sh` 只把仓外临时副本当临时文件。逐项复核：`TMPDIR` 在仓外 6/6 全绿，在仓内 6/6 全红（报错文本与 SH-181 记录逐字一致）；默认 strict 全量 `1895 passed / 0 failed / 6 skipped`，`check-all` 亦 `OK (10 hard gates green)`。护栏 `a018502c4`：`selfhost/tmp-outside.sh` 在构建前拒绝仓内/不存在的 `TMPDIR`/`CT_SHORT_TMP`（exit 2），负例 `test/ast/sh181_tmp_outside.sh` 接入门禁。SH-181 归因见其处置段与 [D-091](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-091.md)；S1-05 不再需要 `CT_C_BOUNDARY=allow`。

> 哈希口径与计数更正（REV，2026-12-12）：S1-02/S1-03 行引用的 `c8e16c4f9`、`ae8185482`、`a2d0c3a72` 在 `issue/s102f`，不在 main；main 对应 `d26402cb7`、`8a97926ae`、`fe2907f00`（patch-id 相同）。`c8e16c4f9` 只是 B6 一个 facade，不是 6 个。S1-06 表 §1 的“第 94 个方法”归因也不成立：DDR 方法列实为 49（5 static 含 `get` + 44 instance，含 6 view 与 `graph_has_cycle`），`49+45=94`；见 [复核报告](../reviews/2026-12-12-oo-s1-06-rev.md) §4。


## 5 后续

| 阶段 | 起止 | Owner |
| --- | --- | --- |
| S2 CallTemps | ~~03-08～03-19~~ → 实际 **2026-12-13 完成**并 REV PASS（压缩版排期提前） | DEV |
| S3 facade 1 | 03-22～04-09 | DEV |
| S4 facade 2 | 04-12～04-30 | DEV |
| S5 accessor/global | 05-03～05-14 | DEV |
| S5.5 c_name | 05-17～06-04 | DEV+ARCH |
| S6 命名 | 06-07～06-25 | DEV+ARCH |
| S7 门禁 | 06-28～07-10 | DEV+REV |

## 6 关键路径

```text
S0-03 → S0.5-03 → S0.5-06 → S1-05 → S2 → S3/S4 → S5.5 → S6 → S7
```

S0.5-01/02 未完成，S1 不开工；S5.5 未完成，S6 不改名。

## 7 状态

当前（2026-12-12）：

- S0：done；
- S0.5：done（517/517，REV PASS）；
- S1-01～S1-04：done；
- S1-05：done（默认 strict `1895 passed / 0 failed / 6 skipped`；6 红为仓内 `TMPDIR` 假红）；
- S1-06：done（REV `review-p42` PASS 2026-12-12；EDITOR `judge-p39-2` 复签 2026-12-12）；**S1 已收口**（OO 维护程序，不 bump），S2 可开工；
- S2-01～S2-04：done（S2-04 REV `review-p42` PASS 2026-12-12）；S3 已开工；
- S3-01～S3-04：done（S3-04 REV `review-p42` PASS 2026-12-13，R2）；**S3 已收口，S4 已开工**；
- S4-01～S4-03：done（批次代码）；S4-04：done（REV `review-p42` PASS 2026-12-13，R2）；**S4 已收口**；
- S5-01～S5-04：done（S5-04 REV `review-p42` PASS 2026-12-13）；**S5 已收口**；S5.5 R3 已把 owner 表按宽扫更新为 147（替代原 119 行证据）；
- S5.5-01～S5.5-03：done（批次代码）；S5.5-04：done（REV `review-p42` PASS 2026-12-13，R3）；**S5.5 已收口，S6 可开工**；
- S6：S6-01/S6-02 done（`0c7d98a02`）；**S6-03 done**（B6a 两条全关：① AmalgamTrim 死字段删除 type-cap 16→14；② OwnDecl→OwnHost 合并 17 方法/215 调用面/账本清零，`64b01da2f`，合并终链 1895/1→p88 重钉 188462 后 9/0）；S6-04 **done**（[复核报告](../reviews/2026-12-14-oo-s6-04-abi-rev.md)：abi_adapter 51/0、p73 OK、ff4 终链 1895/1→p88 重钉 188462 后 9/0、seed 两轮逐字节；**S6 全面收口**）；
- SH-182：**三批全关闭**——批① inherent/模板 N_METHOD 前登记（`d50ccf354`）；批② 复验不存在独立缺口（五形态矩阵，正例钉固）；批③ static-call 接收者四钩物化 + `<` 模板守卫（`1d9fc161d`+`c28604a2c`+seed `adabf34c4`），双探针 `sh182_inherent_selfrec`/`sh182_static_recv` 均已注册 check-ast 硬段；待 REV 复核转 verified；
- SH-180：**done**（2026-12-16；方法面 pin 15 已由 `83e11cf91` 恢复，本批改 kind `row`→`session`；红 `7aa8d5932`）
- LANG-72：**done**（2026-12-16，v1.7.18；`?` 错误边先物化返回值再释放 `_ct_eN`，refs 2→1、live 1→0；红 `e268547ee`）
- S7：**进行中**——S7-01 **done**（2026-12-14，D-099 裁定一：`tools/oo-gates.sh` 新子节 + check-all 硬链 + ci-gates `oo` + preflight 无跳过清单；负例夹具 `test/gates/s701_oo_negative.sh` 8/8——命名注入/type-cap 增长必红、干净镜像绿控；naming 基线收紧 48/337/0/323→0/0/0/0 消除假绿余量；红 `d4feddd80`→绿 `abd21a2f5`，check-all 全链 10/10 硬门禁绿，两提交逆序 revert 干净）。S7-02 **首刀 done**（2026-12-14，D-099 裁定二授权先行：`migrate_v2_legacy` 131 行整块迁往新单元 `pkg/PkgMigrateOps.type.ct`，PkgInstall 16→15 回到 pin，DDR `BuildPkgRows8.md` 留 ARCH 复核位，`83e11cf91`；OwnHost 冻结、LowerSession 160/Parser 38 归 ARCH M0 窗 D-14③）。偏离收敛主体完成：S7 子批1 ExprTypesHost 5 个 ck_*（`6f33ba720`）、子批2 Parser 16 个 ct_parse_* + 55 外部调用入口绑定（`d8edc505f`）、seed 重签（`b231fd011`）、p88 终钉 188510（合并态全链 1897/1→单跑 9/0）；SH-210 立案并已修复（见下 v1.7.12 行）；S7-04 清单建档（25 单例基线）。（2026-12-16 清账：S7-02 两容量均已达标——Parser 33→17、LowerSession 160→86，`type_cap_report --type` 实测 delta=-16/-74，`84854663e`（Parser，批 1）/`d5a88d2ca`（LowerSession，批 4）两批；S7-04 复判 PASS（`2026-12-16-s7-04-closeout.md` §复判）并已 EDITOR 复签——本节原「余量…归 M0 窗 D-14③」一句已作废）；
- S7-03：**done**（2026-12-14）——终 HEAD `ef84ca8e5` 全量 `check-all` 绿（10 硬门禁 + S7-01 新增 oo-gates 前置）。首轮红在 gate 13：S7-02 新增 pub struct 使每发射单元 +1 前向声明行，seed 快照未随源（S1-02 同类涟漪先例）；`gen-seed.sh` 重签 + `check-seed` 两轮逐字节（hand-edit 负红）后转绿。
- S7-04：**DEV 侧证据齐**——S7-01 两提交逆序 revert（revert rc=0、回滚后 g0/g1 绿）、S7-02 单提交 revert（rc=0、回滚后 oo-gates/g1/g6/ddr 绿、新单元消失、type-cap 回到自洽 16/16）、全链原始输出 `/tmp/s703all2.log`。收口判定与 REV 复核留 12-18～24 窗（D-14 授权"先推进能做的事"边界内不代判）。
- SH-210 / SH-211 → **v1.7.12**（2026-12-14，tag `v1.7.12` → `4feaed37b`）：SH-210 实为**双重求值缺陷**（AST 路径 `em_mc_aux11` 缺 text3 具名短路，`_ct_tmpN` 声明不用、静态调用重发两次，非仅 parity）；红 `f69d2a7ce`（baseline `6a1582b63`）→ 绿 `4c5182cf5` → release `4feaed37b`；链验 check-seed 两轮逐字节、check-ast 1897/1(=p88 pin)→重钉 **189182** 单跑 9/0、`test/ir` rc=0、`check-all` rc=0、g0–g9 全绿；链式 `T::get()->m()` 自此两路径一致，S7 子批3 起 ct-ast 源可正式采用链式形态。SH-211：`64b01da2f` 误入库的 248 个 `emit2/` 生成物出库 + ignore（`b110a1e74`，纯清理不占 PATCH）。协调注记：另一会话在主树工作副本有同修复未提交实现，已留档 `/tmp/w210b/counterpart-sh210-wip.patch` 供其会话对照收敛。
- 阻塞：LANG-66、LANG-69、CI-22、CI-23；
- LANG-63/67/70/71：verified。

## 8 S2 CallTemps（旧排 03-08～03-19；实际 2026-12-13 完成并 REV PASS）

| ID | 任务 | Owner | 验收 |
| --- | --- | --- | --- |
| S2-01 | CallTemps DDR | ARCH | 责任/不变量/生命周期/无 get | **done**：ARCH `lead` + REV `review-p42` 签（`7f521e79f`）；落点 `ct_ParserScratch.calltemps`、入口字段/free accessor、`CallTemps row->host` |
| S2-02 | 7 实例方法 | DEV | `ct_CallTempsNs`/`g_calltemps` = 0 | **done**：7 实例方法落 `impl CallTemps`；`grep ct_CallTempsNs`/`g_calltemps` = 0；表移 `Parser.scratch.calltemps`（`c247c917d`） |
| S2-03 | 109 调用点 | DEV | 按 parser/session 迁移 | **done**：109 处（Expr 38 / EmitWriters 56 / LirExpect 7 / Lower 2 / ParseUnit 4 / BuildChecks 1 / Driver 1）；默认 strict `check-ast` `1895 passed / 0 failed / 6 skipped`（`c247c917d`） |
| S2-04 | 编译/复核 | DEV/REV | `check-ast` 0 failed | **done**（REV PASS 2026-12-12）：范围 10 `.ct` + `module.toml`/`types.tsv`/type-spec/DDR/p88/audit appendix/`check-oo-ddr` + seed（246），无越界；`grep ct_CallTempsNs\|g_calltemps`=0；`check-oo-ddr` 516/39；`type_cap` 原 6 条；`check-oo-view` 六项 0；DEV strict `1895/0/6` + REV 抽跑 lang37/lang32_t/p72 全绿；revert `c247c917d` rc=0 无冲突（含 seed）。报告 [2026-12-12-oo-s2-04-rev.md](../reviews/2026-12-12-oo-s2-04-rev.md) |

## 9 S3 facade 批 1（03-22～04-09）

| ID | 任务 | Owner | 验收 |
| --- | --- | --- | --- |
| S3-01 | TIR/TGraph facade | DEV | 2 个 facade 删除 | **done**：`ct_TgNs`→`ct_layers`（8 实例方法，`337ea0319`）、`ct_TirEntry`→`TirEntry`（4 实例 + get + static pure，`595543773`）；seed 两轮、默认 strict check-ast 1895/0/6、type_cap 6、oo-view 0、oo-ddr 516/39 |
| S3-02 | Expr/grammar A | DEV | 4 个 facade 删除 | **done**：`ct_ExprAdtCtorNs`→`ExprNew`（`304cb7d38`）、`ct_ExprCallCheckNs`→`ExprBinding`（`d5334ade2`）、Closure+Instantiate host-only namespace 删除（`2c4c74b4a`）；D-093 基线；每批 seed/check-ast 1895/0/6 绿；S3-03 下一项 |
| S3-03 | Expr/grammar B | DEV | 4 个 facade 删除 | **done**：`ct_ExprOptionalNs`→目标（`552106a8f`）、ParserApi/ParserCall namespace 删除 + 21 static 并入 `Parser`（`42e0e671d`）、`ct_ExprTypesNs` 删除 + 6 ck_* static + get（`9648893c7`）；D-093 基线；每批 seed/check-ast 1895/0/6 绿；static 偏差与 SH-182 留 S3-04 REV 复核 |
| S3-04 | 批 1 编译 | DEV | check-ast 0 failed | **done**（REV PASS 2026-12-13，R2）：D-092 恢复（与 `304cb7d38^` sha 一致）+ D-093 另立（写明不取代 D-092）；`module.toml` 10 个已删 facade `grep`=0；`deviation: s3-static-on-host` 用户签；g0/check-docs/oo-ddr 513/42/type-cap 5/view 6 项 0；DEV strict `1895/0/6` + REV 抽跑 4 夹具全绿。报告 [2026-12-13-oo-s3-04-rev.md](../reviews/2026-12-13-oo-s3-04-rev.md) |

## 10 S4 facade 批 2（04-12～04-30）

| ID | 任务 | Owner | 验收 |
| --- | --- | --- | --- |
| S4-01 | LIR facade | DEV | 4 个 facade 删除 | **done**：`ct_LmodPlanRows`→`LModule`（`7ba517c0c`）、`ct_LverNs1/2` 单例+view（`30ecf7bb1`）、`ct_LwHostNs1/2` 单例+view（`d320650d1`）；基线 D-096；seed/check-ast 1895/0/6 每批绿 |
| S4-02 | semantics/ownership | DEV | 3 个 facade 删除 | **done**：`ct_CheckEntryNs`→`ct_CheckOpts`（`6bcbb0776`）、`ct_TraitSlotNs`→`TraitSlot`（`a10560901`）、`ct_TypeCheckNs`→`TypeCheck`（`36910f00a`）；D-097 static-on-host；每批 seed/check-ast 1895/0/6 绿 |
| S4-03 | source/build | DEV | 3 个 facade 删除 | **done**：`ct_CcCommandNs`→`CcCommand`（`823df75fb`）、`ct_UnitGraphNs`→`UnitGraph`（`1a4522d1a`）、`ct_ModuleNs`→`Module`（`b127b0da2`，D-097 static）；每批 seed/check-ast 1895/0/6 绿 |
| S4-04 | 批 2 编译 | DEV | check-ast + IR | **done**（REV PASS 2026-12-13，R2）：D-096 落档（D-094 审计原文保留，任务板改引）；`module.toml` 7 名精确词=0（仅 `ct_UnitGraphNsRec` + 1 处注释残留）；`ct_CheckOpts session 3/8`、`TypeCheck host 7/5`、`LwHostNs1 host 4/13`；D-097 singleton/view `g_*` 豁免 + AGENTS deviation 签；gates 506/49、type-cap 5、view 0；DEV strict 1895/0/6 + REV 4 夹具 + IR 95/0。残留：UnitGraph 注释、D-097“保留”句、D-096/097 REV 签行。报告 [2026-12-13-oo-s4-04-rev.md](../reviews/2026-12-13-oo-s4-04-rev.md) |

## 11 S5 accessor/global（05-03～05-14）

| ID | 任务 | Owner | 验收 |
| --- | --- | --- | --- |
| S5-01 | 98 accessor 分类 | ARCH/DEV | **done（only-down）**：`docs/design/oo-accessors.tsv` 84 项（7 view / 77 behavior，36 host）；冻结 98 为 S3/S4 删除前旧值；`bash test/check-accessors.sh` 绿 |
| S5-02 | 140 `g_*` owner 表 | ARCH | **done（corrected）**：`docs/design/oo-global-owners.tsv` **147** 个唯一 `g_*`（155 处定义，宽口径含 `*g_`/大写段）/owner 唯一；`bash test/check-global-owners.sh` 绿；S5.5 REV 修正了 S5-02 的窄扫 119 |
| S5-03 | const view / 写穿清零 | DEV | **done**：`check-oo-view --check` 六项 0（const_views=6，其余 0），S1 已落；无新代码 |
| S5-04 | 批复核 | REV | 无新 `g_*` | **done**（REV PASS 2026-12-13）：S5-01 84 项抽样 16（7 view 全 const；behavior 均非 const；无 misclass；`ct_parser_calltemps`=Parser/behavior；`own_state`/`own_obj`=behavior）；S5-02 119 唯一/128 处/75 owner，表集合=scan，6 手工归属核对；S5-03 view 六项 0；门禁全绿。注记：`get` 24 项排除、`slices`/`slices_view` 树内无定义；owner 表当前 source 名（`g_agg`=ct_StmtAgg、`g_lir_range_k`=ct_LirPrinter）与 type-spec 目标名（StmtAgg/LirPrinter）留 S7 对齐；脚本未钉 98/140 上限，REV 手工核 84≤98/119≤140。报告 [2026-12-13-oo-s5-04-rev.md](../reviews/2026-12-13-oo-s5-04-rev.md) |

## 12 S5.5 c_name（05-17～06-04）

| ID | 任务 | Owner | 验收 |
| --- | --- | --- | --- |
| S5.5-01 | `#c-name` parser | DEV | **done**：`58cca2d33` 预扫描 + `s55_cname` 夹具；seed/check-ast 1895/0/6 |
| S5.5-02 | emitter/37 个 raw C 名映射 | DEV | **done**：`7a218e76f` 指令表在 `source::Intern`（pub 自由函数），Parser/TIR/EmitHeader/EmitWriters/DeclWriter 统一映射；夹具定义/引用/接收者全 `ct_s55_foo`；seed/check-ast 1895/0/6 |
| S5.5-03 | ABI baseline | ARCH/DEV | **done**：`p73_abi` OK、`abi_adapter` 51 checks OK；`oo-cname-abi-baseline.tsv` 未变；当前源无 `#c-name` 指令，C 符号不变 |
| S5.5-04 | 负例 | REV | **done**（REV PASS 2026-12-13，R3）：owner 表 147 唯一/155 处（4 个大写段补齐、phantom `g_ct_` 消除）；`ct_dir_cname_add` 同名不同 C 名返回 -2 + `conflicting #c-name for this type` 硬诊断，两-unit 负例过；typedef 硬诊断保留；`s55_cname`/negatives/p73/abi 全绿；DEV 1895/0/6；type-cap 5/oo-ddr 506/49/view 0/docs OK。残留见报告 §9.5 |

## 13 S6 命名（06-07～06-25）

| ID | 任务 | Owner | 验收 |
| --- | --- | --- | --- |
| S6-01 | `ct_[a-z]` 清理 | DEV | **done**（2026-12-14）：`3059f355a` 归零 + 二～二十九批 + `0c7d98a02` 终批；`check-naming --check` ct_lower=0 |
| S6-02 | `ct_[A-Z]` 清理 | DEV | **done**（2026-12-14）：`0c7d98a02` 终批 DiagCfg/EmitClosureHost 落地；ct_upper=0、ct_unique=0、target 两项 0 |
| S6-03 | B6a AmalgamTrim/OwnDecl | DEV | **done**（2026-12-14 两条关闭；见 §7） |
| S6-04 | C ABI 回归 | REV | **done**（[rev](../reviews/2026-12-14-oo-s6-04-abi-rev.md)，EDITOR 复签） |

## 14 S7 门禁（06-28～07-10）

| ID | 任务 | Owner | 验收 |
| --- | --- | --- | --- |
| S7-01 | naming/oo checker 接 CI | DEV | **done**（2026-12-14，D-099 方案 C：ci-gates `oo` 子节 + check-all 硬链 + 注入必红，见 §7） |
| S7-02 | B6b 三条容量 | DEV | **Parser 已达标**（2026-12-15，battle `s702-parser-batch2` 裁定 B：删 16 个 `ct_parse_*` 透传包装，33→**17** ≤20；红 `4dd04a463`，DDR `ParserWrappersRows1.md`，全链 1898/0/6，seed 125/127）；**LowerSession 批 4 done**（2026-12-16：`LwStmtRec` **19 个方法**（410-1538）迁 `LwStmtStep`，trait 声明随宿主迁入 `LowerStmt.h.ct`；**105→86**；SH-214 关闭；DDR `LwStmtStepRows1.md`；夹具红态 `baseline: 15a3c3b1e` 已复现 5 条 FAIL）；**早期记录：批 4 曾受阻**（2026-12-16：`LwStmtRec` 8 方法迁 companion 后 LIR 降低报 39 处 `E-IR-103`，同 recipe 在批 2/3 一次通过；已立案 **SH-214**，红测已回退，LowerSession 停在 105）；**LowerSession 批 3 done**（2026-12-15：`LwTypesRec` 8 个类型侧查询迁 `LwTypesStep`，trait 声明随宿主搬到 `LowerTypes.h.ct`；**113→105**，DDR `LwTypesStepRows1.md`）；**LowerSession 批 2 done**（2026-12-15，battle `lwstep-resolve`：根因是**固有 impl 无方法前向声明**（`inst_inherent_method` 只扫活 arena），26 个互相递归方法任何顺序都不满足；改 `pub trait LwStepOps` proto 作前向声明 + `LwStep` host，**139→113**；红 `b4fa68f15`，DDR `LwStepRows1.md`）；**LowerSession 批 1 done**（2026-12-15，battle `s702-lowersession` 裁定 B：11 有状态→`LwCleanupOps`（1 字段 companion）/ 8 无状态→`CleanupPlanner` static / 2 递归查询→新单元 `LwCleanupWalk`（显式栈去递归，绕开 SH-213）；**160→139**，type-cap 绿，seed 125→126 .c 两轮逐字节，DDR `LwCleanupOpsRows1.md`）；**部分**：PkgInstall done（`83e11cf91`，pre-red 16>15 红证 + 终链 1897/0）；**Parser 批 1 done**（2026-12-15：红 `b2c6dd422`→绿 `84854663e`→`release v1.7.16`，38→33，新单元 ParseUtilOps + 备料误测更正入 DDR；批 2/3 trait 块重宿主续占 PATCH）；OwnHost 冻结至 static→instance 完成；LowerSession 160 按 M0 裁定 §5 方案 A 待排（[容量备料](s7-02-capacity-prep.md) §5 定标 + 批 1 事实修正） |
| S7-03 | check-all 全绿 | DEV | **done**（2026-12-14，终 HEAD `ef84ca8e5`：10 硬门禁绿 rc=0；首轮 gate 13 红已按 `gen-seed.sh` 重签闭环，见 §7） |
| S7-04 | 回滚/收口 | REV/EDITOR | DEV 侧证据齐（S7-01/S7-02 revert 演练 + 全链输出，[REV 材料包](../reviews/2026-12-14-s7-04-rev-packet.md)）；**已提前复核（2026-12-15，USER 授权）：SH-182/210/211/204 逐条独立复现转 verified、SH-210 单批 revert 抽验通过，见 [复核记录](../reviews/2026-12-15-s7-closeout-rev.md)**；12-18～24 窗追加新增项；**12-16 追加项复判 PASS，见 [复核记录](../reviews/2026-12-16-s7-04-closeout.md)** |
