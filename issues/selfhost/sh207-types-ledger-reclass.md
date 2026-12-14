# SH-207 · types.tsv kind 账本重分类（37 row 带方法 + 14 超限条目）

| 项 | 值 |
| --- | --- |
| 模块 | selfhost/types.tsv + kind 判定规则（ARCH） |
| 严重度 | **P1**（账本失真直接危及 LANG-73 Q3 对账门禁） |
| 状态 | **open** |
| 窗口 | **S7 后队列**（2027-07-06 起定序；[D-098](../../docs/decisions/D-098.md) 同批；已并入 [S7 后队列定序草案](../../docs/planning/post-oo-queue-ordering.md) **P2 波次**——先于 LANG-73 Q3 门禁） |
| 锚点 | `68c345c71`，2026-12-14 |
| 来源 | 2026-12-14 狗粮化评审 DG-02（[评审报告](../../docs/reviews/2026-12-14-selfhost-dogfooding-review.md) §G） |

## 现象

- 全量对账（规则化推断 vs 账本）仅 **347/515 = 67.4%**（抽样 30 类 40%）；
- **37 个 `row` 类型实有 1–22 个方法**（`ExprStaticTypeHost` 22、`BareTable` 14、`StmtDefer` 13、`AdtTable` 13、`Scope` 10），被静默豁免于 `--limits`、`type_level_check` 与未来 `.trait.ct` import 规则；
- **14 个 `value`/`session` 超尺寸界**（`EntryWriter` 14f/68m、`TokenStream` 5f/53m、`ShellWriter` 2f/50m 等）；
- 另有 6 个 S6 改名悬挂名（DG-03，随批清处理，不入本卡）。

## 处置

1. 重分类 37 + 14 条目，以推断为准修正 `selfhost/types.tsv`；
2. **钉定零字段 `*Ns` 类型的 kind 归类规则**（推断为 `host` 还是新增第 5 类 `ns`）——归 ARCH 裁定，与 LANG-73 Q3 设计合并；
3. 本卡是 **LANG-73 Q3 对账门禁的硬前置**：门禁上线前账本必须 ≥99% 对齐；
4. 重分类时核对 D-090 type-cap 行（只降不升纪律不被破坏）。

## 验收

- 全量推断 vs 账本 diff ≥99%（37+14 归零，新漂移按规则即时修正）；
- `type_level_check`/`--limits` 语义一致；
- LANG-73 Q3 门禁以修正后账本做首批灰度。

## 证据

评审报告 §G 全表（30 样本逐类对照 + 168 处 mismatch 清单）。
