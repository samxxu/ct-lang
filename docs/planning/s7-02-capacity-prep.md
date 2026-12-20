# S7-02 两容量拆分备料（Parser 38 / LowerSession 160，M0 窗 ARCH 定标）

> 中文 · 备料草案：只给**实测分布 + 拆分选项 + 出口候选**，目标值由 ARCH 在
> M0 窗（12-15～17，D-14③）签定；不代做决定。度量口径：
> `tools/p85_inventory.py scan --json`（owner=host 方法数，与
> `tools/gates/type-cap-baseline.tsv` 同源）。基线 `153cea372` 实测，2026-12-14。

## 1 Parser（`grammar Parser host 6 38`，单元 7351 行）

38 个方法的体量分布（span=到下一方法头的行数）：

| 家族 | 方法 | 行数 | 备注 |
| --- | --- | ---: | --- |
| 巨型 | `trait_default_edges` | **4053** | 单方法占单元 55%——先拆它，容量自然降 |
| impl 家族 | `parse_impl_inst` `parse_impl` `parse_impl_inherent` `parse_trait` `parse_trait_body` `parse_trait_inst_args` `impl_declares` `enum_adt_ahead` | ~1470 | 候选 companion `ParseImplOps`（PkgMigrateOps 先例：整块迁新 host，type-cap 同减） |
| out 家族 | `parser_out_check_body` `parser_out_index` `parser_out_report` `parser_out_scan` `parser_out_scan_chain` | ~300 | 候选 companion `ParseOutOps` |
| bounds/check 家族 | `check_borrow_param` `check_generic_bounds` `check_struct_bounds` `check_tmpl_value_positions` `check_trait_bounds` `borrow_struct_of` | ~250 | 候选 companion `ParseCheckOps`（注意与 semantics/TypeCheck 的边界，勿双迁） |
| 其余核心 | `parse_func` `parse_record_def` `parse_typedef` `parse_params` `parse_program` `parse_pat_arg` `pp_line_check` 等 | ~2400 | 留守 Parser |

要点：
- `trait_default_edges`（4053 行）未计入上面任何家族却占大头——它是 SH-178 的
  正主；M0 定标应先给它切片判据（按 kind 切 or 整块迁独立 host），**否则 38
  无论怎么搬都下不到有意义的目标**。
- 三家族迁出后 Parser 余 ~19（4053 拆掉则 ~13–16）；companion host 需各配
  fields pin 与 DDR（先例 `BuildPkgRows8.md`）。
- 拆分后发射名从 `grammar_Parser_*` 变 `<新host>_*`：bootstrap 内部 ABI，非发布
  ABI（S6-03② 先例已核）；`test/ir` 自举 parity 与 p88 pin 预计波动 +600 级
  （每新单元前言 ~680 行）。

## 2 LowerSession（`lir LowerSession row 7 160`）

160 = **跨 6 个单元同名 owner** 的方法总和（`impl LowerSession` 分布式声明）：

| 单元 | 方法数 |
| --- | ---: |
| `lir/LowerExpr.type.ct` | 41 |
| `lir/LowerTypes.type.ct` | 35 |
| `lir/LowerSession.type.ct` | 29 |
| `lir/LowerStmt.type.ct` | 29 |
| `lir/CleanupPlanner.type.ct` | 21 |
| `lir/Lower.h.ct` | 5 |

`LowerSession.h.ct` 本尊只有 29 个（583 行，最大方法 34 行，无巨型）——**160
不是单文件问题，是「一个 session 对象挂满全 LIR 域行为」的形状问题**。选项：

- **A（按域改 owner）**：CleanupPlanner 的 21 个迁往新 host（如 `LwCleanupOps`，
  持 `LowerSession *` 引用），单批 revert 友好；分域推进 160 → ~139 → …；
  每单元一个 companion，共 4 批。与 S7-04 清单（25 单例基线）核对新增
  `->session` 反向引用是否在允许面。
- **B（按簇切 session 内部字段）**：`groups` 显示会话内聚簇
  （`g_lw_proto`/hoist 表/into 表/own 类型表…），把表操作簇下沉为独立小对象
  （`HoistRefTable`/`IntoTable` 等已在 `selfhost/types.tsv` 有名分），
  `lw_hoist_*` 9 个 → `LwHoists` 对象，方法跟着数据走；改动更贴 D-087 精神但
  每批涟漪大。
- **C（混合）**：先 A 砍最大块（41 的 LowerExpr 域），B 做长尾。
- 出口候选（供 ARCH 定标参考）：M0 窗内先做 1 批（CleanupPlanner 21 或
  LowerExpr 41 择一），余量登记进任务板滚动窗；不追求 160→0。

## 3 顺序与联动（D-099 裁定二口径延伸）

1. 两容量都走「companion 单元 + DDR + type-cap 只降不升」既有管道（PkgInstall
   首刀 `83e11cf91` 模板可复制）；
2. SH-210 已关闭链式接收者形态障碍 → companion 内可用
   `Session::get()->m()` 入口绑定或直传引用，两写法产物已一致（v1.7.12）；
3. 每批链验最小组合：`check-seed` 两轮 + `check-ast`（p88 重钉）+ `test/ir` +
   `tools/oo-gates.sh`（S7-01 子节）；
4. OwnHost 维持冻结（D-099 裁定二）。

## 4 待 ARCH 签定点（M0 窗）

- [ ] Parser 目标值与 `trait_default_edges` 的处置（切片 or 整迁）；
- [ ] LowerSession 选 A/B/C 与首刀单元；
- [ ] 各 companion 的 fields pin 与 DDR 编号；
- [ ] 与 M0 内存模型定稿的耦合点：Lw 域方法的 `own` 参数若 M0/M1 改语义，
  拆分应连带适配（映射草表见 [m0-prep-answers](m0-prep-answers.md) §3）。

## 5 拆分归属裁定（ARCH，2026-12-15，M0 窗 / D-14③）

USER 授权「一路跑完」+ D-14③ 归 ARCH 席位。本窗交付**裁定与分批方向**；代码迁移
按裁定分批执行（每批一次全链 + 一个版本槽），不在本窗内合并。实测定标基于
`153cea372` 的 `p85_inventory` 快照。

**关键实据（本窗新增耦合盘点）**：CleanupPlanner 的 21 个 LowerSession 方法里仅
1 个无状态（`lw_active`），其余 16+ 深绑 `self->cursor.l` / `self->flags.hard` /
`self->cursor.l->blocks`。⇒ **不存在 PkgMigrateOps 那种自足单块搬迁**；首刀必须走
「companion 持 `struct LowerSession *s` + 方法体 `self->X`→`self->s->X` + 调用点重指」，
这是真实 OO 手术，每单元一批。

| 域 | 首刀 companion | fields pin（初值） | 目标 | 批次数 |
| --- | --- | --- | --- | --- |
| Parser 38 | `ParseTraitEdgesOps`（先切 `trait_default_edges` 4053 行单方法） | 需先盘 `self->` 依赖（同法） | 38→≤20 | 2（edges + trait/impl 家族 11） |
| LowerSession 160 | 方案 A：`LwCleanupOps`（CleanupPlanner 21）→ 再 `LwExprOps`（LowerExpr 41）… | 各 companion 1（session 指针） | 160→~100 | 4（每单元一 companion） |

**裁定要点**：
1. 选 **方案 A（按域改 owner + session 指针）**，非 B（下沉小对象）——B 改数据布局，
   与 S7-04 静态调用点归零清单叠加风险过高；A 只改方法归属与调用面，逐单元 revert 友好。
2. **OwnHost 维持冻结**（D-099 裁定二不变）。
3. 每批联动账本（PkgMigrateOps 先例）：`types.tsv` 增 companion 行 +
   `pkg|lir/module.toml owns/types` + `oo-type-spec.tsv` 增行 + 新建
   `docs/design/ddr/LowerSessionOps<N>.md` + `check-oo-ddr` 期望；type-cap 只降不升。
4. 发射名由 `ct_lir_LowerSession_*` 变 `<companion>_*`：bootstrap 内部 ABI（S6-03② 先例
   已核非发布 ABI）；`test/ir` parity 与 p88 pin 每批波动 +600 级，批批重钉。
5. **内存模型耦合点（§4 第 4 项）**：Lw 域方法签名若含 owning 参数，SH-210 已让链式
   `Session::get()->m()` 两路径一致（v1.7.12），companion 入口绑定可用；own 语义变更挂
   M1，拆分不提前绑定。
6. **执行序**：Parser-edges → CleanupPlanner → LowerExpr → 余量；每批一个
   `test(gates)` 红 + `refactor(oo)` 绿 + `release` 收口（占 PATCH，V-3）。

- 签收：ARCH（2026-12-15，单会话席位，USER 授权）
