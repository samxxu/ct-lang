# SH-207 · types.tsv kind 账本重分类（37 row 带方法 + 14 超限条目）

| 项 | 值 |
| --- | --- |
| 模块 | selfhost/types.tsv + kind 判定规则（ARCH） |
| 严重度 | **P1**（账本失真直接危及 LANG-73 Q3 对账门禁） |
| 状态 | **open** |
| 窗口 | **延期为 P2 波次 2027-07-06 起**（battle `lang73-compiler-check` 2026-12-16 裁定 + D-16/D-17 紧急包只做 1a）：原排「急件包 12-16～24」与 ARCH 2026-12-15 初裁的「重分类执行归 P2」冲突；紧急包本窗只交付 LANG-73 形态硬错（1a），本卡的账本重分类与 Q3 对账门禁一并顺延，且是 1b 白名单的硬前置 |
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


## 初裁（ARCH，2026-12-15）—— 零字段 `*Ns` 归 `host`，不新增 `ns`

- 裁定见 [m0-prep-answers §5](https://github.com/samxxu/ct-governance/blob/main/docs/planning/m0-prep-answers.md)。三要点：`*Ns` 有
  static 行为方法契合 `host`；`source PosNs host` 已确立惯例；新增第 5 类会迫使编译器内部
  推断（Q3/M2）与 `--limits`/type-cap/free_fn 四消费方在对账门禁上线前同步扩词汇，风险不划算。
- 37 row 带方法 + 14 超限的**重分类执行**仍归 P2 波次（2027-07-06 起，先于 LANG-73 Q3 门禁）；
  本窗只出规则初裁，不动 168 处账本（避免与 S7-02 拆分账本 churn 叠加）。
- 若 Q3 首批灰度 diff 显示 `*Ns→host` 系统性失真（>阈值），据实复议 `ns` 类。
- 签收：ARCH（2026-12-15，单会话席位，USER 授权）
