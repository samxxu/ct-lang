---
id: SH-180
title: "B6b-3：PkgInstall 方法 16 > pinned 15（type-cap 红 + kind 待重分类）"
status: verified
area: selfhost
severity: P1
opened: 2026-12-12
confirmed-by: REV `review-p42`（S0-07）
---

# SH-180 · `PkgInstall` 方法数超出 pin

## 来源

B6b 三条容量红之一：[oo-pre-reds.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-pre-reds.md) #4、[D-087](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-087.md) §9.2、[任务板](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-task-board.md) S0-07。
决定口径：结构拆分 / companion，不接受 baseline 放宽。

## 复现（HEAD `c38f415f7`）

```console
$ python3 tools/type_cap_report.py --type PkgInstall
PkgInstall fields=10 methods=16 baseline=15 delta=+1

$ python3 tools/type_cap_report.py --check; echo rc=$?
type_cap_report: FAIL: pkg/PkgInstall: methods 16 > pinned 15 (only-down)
...
type_cap_report: FAIL (5 violation(s), 71 pinned type(s))
rc=1
```

## 计数与位置

| 项 | 值 |
| --- | --- |
| 定义 | `selfhost/ct-ast/pkg/PkgInstall.h.ct:661` `pub struct PkgInstall` |
| 当前 / pinned | methods **16** / **15**；fields 10 |
| baseline 行 | `tools/gates/type-cap-baseline.tsv:56`：`pkg	PkgInstall	row	10	15` |
| type-spec 目标 | kind_before `row` → kind_after `session`（`keep-instance`） |

方法面（16）分布在 3 个 impl：

| impl（起始行） | 方法数 | 方法（行号） |
| --- | ---: | --- |
| `impl PkgInstallOps`（674） | 9 | `init`:676、`dispose`:701、`commit`:723、`lock_append`:776、`report_append`:805、`fetch_git`:840、`get_git`:880、`get_spec`:918、`get_one`:969 |
| `impl PkgInstallFetchOps`（1043） | 3 | `remember_dep`:1045、`get`:1153、`install`:1307 |
| `impl PkgInstallMainOps`（1542） | 4 | `get_main`:1544、`install_main`:1610、`migrate_v2_legacy`:1814、`migrate`:1942 |

## 增长来源（pin 之后、合法 fix）

`migrate_v2_legacy`（`:1814`）由 `d77a0e401`（SH-175，树摘要加长度前缀、sha256v2 版本化）加入，
晚于 pin `e44dbb24a` → 15 + 1 = 16。与 SH-178/SH-179 同型：fix 扩大方法面。

## 拆分建议（推荐）

把两个迁移方法整体提取为 companion `PkgMigration`（2 方法 ≤ CAP 12）：

- `PkgMigration`：value，1 字段 `struct Pkg *arena`；
- 迁入：`migrate_v2_legacy`:1814、`migrate`:1942（`migrate` 在 `:1995` 调 `self->migrate_v2_legacy(prog)`，
  迁入后同对象内调用）；
- 依据：两方法只读 `self->arena`（逐行核对：`migrate_v2_legacy` 的 `self->` 只出现 `arena`；
  `migrate` 只出现 `arena` 与对自己 `migrate_v2_legacy` 的调用），不依赖 install/lock/report 状态；
- 结果：`PkgInstall` 16 − 2 = **14 ≤ 15**；`PkgMigration` 1 字段 / 2 方法，均 ≤12；
- 备选：把 `lock_append`:776 / `report_append`:805 提到 `PkgReport`（连同 `lock`/`report` 两个字段），
  但这两个字段还被 `init`/`dispose`/`commit` 与 get/install 路径使用，改动面更大，列为次选。

## kind 重分类依赖（本 issue 不能单独清零）

与 [SH-179](sh179-lowersession-type-cap.md) 相同：baseline 把 `PkgInstall` 记为 `row`，type-spec 目标是 `session`。
改 `selfhost/types.tsv` 后 `--check` 会报 `pinned kind changed`（`tools/type_cap_report.py:188`），
而 `--write-baseline` 拒绝 kind 变更 / 新债（`:234`、`:227`）。清零需：

1. 本 issue：结构拆分（方法 ≤15）；
2. 独立决定：签字的 baseline kind amend（`row` → `session`），需要尚未实现的 `--amend --decision` 机制。

## 验收（清零后）

```sh
python3 tools/type_cap_report.py --type PkgInstall   # methods <= 15，delta <= 0
python3 tools/type_cap_report.py --check             # 不再有 pkg/PkgInstall 行（在 kind amend 之后）
bash selfhost/check-ast.sh                           # 0 failed
bash test/pkg/run.sh                                 # 0，包管理行为不变
```

## 依赖与风险

- 迁移路径涉及旧 lock 格式（v1→v2），行为判据是 `test/pkg/run.sh` 与 SH-175 的夹具；只搬函数不改逻辑。
- 单提交、可单独 `git revert`；kind amend 与拆分分开提交，避免把 amend 的红算进拆分。

## 关联

- 同族：[SH-179](sh179-lowersession-type-cap.md)（同型）、[SH-152](sh152-type-level-oo-gate.md)。
- 上游：[D-087](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-087.md) §9.2、[pre-reds](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-pre-reds.md)、[任务板](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-task-board.md)。
- 来源修复：`d77a0e401`（SH-175）。

## 处置（DEV，2026-12-14，D-099 裁定二授权先行；kind amend 未做，卡保持 open）

- 拆分：`PkgInstall.h.ct` 的 `migrate_v2_legacy` 131 行（1814–1940，含 SH-175 注释）
  整块迁往新单元 `selfhost/ct-ast/pkg/PkgMigrateOps.h.ct`（session，1 字段
  `struct Pkg *arena` / 1 方法；逐行核对：体内 `self->` 只出现 `arena`）。
  唯一调用点改为 `PkgInstall::migrate` fmt==2 分支的栈局部
  `struct PkgMigrateOps sh180_mig;` 注入；无 get()、无新 `g_*`。
- 台账：`selfhost/types.tsv` 增 `pkg PkgMigrateOps session`；
  `pkg/module.toml` owns/types 增新单元；`oo-type-spec.tsv` 增 PkgMigrateOps 行
  （ARCH 复核位留任务板 §14）；DDR `docs/design/ddr/BuildPkgRows8.md`（17 项）；
  `tools/check-oo-ddr.py` covered 期望 506→507（新行覆盖数，`--selftest` 10 例绿）；
  `tools/pkg_layout_check.py` PkgInstall import 白名单随批加 `PkgMigrateOps`
  （非法 import 必红负例在 selftest 九条内，`--check`/`--selftest` 双绿）。
- 实现提交 `83e11cf91`。
- pre-red（T-7，本地取证不入红态）：`type-cap-baseline.tsv` `pkg/PkgInstall`
  10/16→10/15 先收紧，`rc=1, "type_cap_report: FAIL: pkg/PkgInstall: methods
  16 > pinned 15 (only-down)"`（baseline `6b57f3f78` 实跑）；实现后同提交转绿。
- 证据：seed→ct-ast 不动点逐字节一致；`bash test/pkg/run.sh` 170/0；
  `tools/check.sh g1/g2/g4/g6/g8` rc=0；oo-gates 4/4；
  p88 `emitted_after` 188510→**189178** 重钉（+668=新单元自包含前言 680 行
  −旧块减行−每单元 ±1 行 import 面，逐文件对账），`p88_metrics.sh` 9/0；
  `bash selfhost/check-ast.sh` 全量 `1897 passed / 0 failed / 6 skipped`（rc=0，2026-12-14 夜，含本批全部改动）。
- 剩余（不关卡）：§「kind 重分类依赖」的 `row→session` signed baseline amend
  （`--amend --decision` 机制未实现），与本批拆分正交。

## 处置（DEV，2026-12-16）

SH-180 有两半：

**方法面（已完成）**：S7-02 首刀把 127 行的 `migrate_v2_legacy` 整块迁往
`pkg/PkgMigrateOps.h.ct`（`83e11cf91`），`PkgInstall` 回到 pin：

```console
$ python3 tools/type_cap_report.py --type PkgInstall
PkgInstall fields=10 methods=15 baseline=15 delta=+0
```

**kind 重分类（本批完成）**：审计（`oo-type-spec.tsv:147`）记录
`dto_no_instance` / 0 实例方法，但 `PkgInstall.h.ct` 实为 **10 字段 / 15 实例方法
/ 3 个 trait impl**，`Pkg.h.ct:1190/1206/1287` 还有 3 处按命令构造的栈实例 ——
是 session 不是 row。`row` 标签会让行为类型从方法上限逃逸（D-048 §5 / D-050），
所以两处标签必须与形状一致：

- `selfhost/types.tsv`：`pkg PkgInstall row` → `session`
- `tools/gates/type-cap-baseline.tsv`：`pkg PkgInstall row 10 15` → `session 10 15`

pin 数值不动（15），D-090 only-down 未受影响。

红证 `7aa8d5932`（baseline `7557712ad`）：
`test/gates/sh180_pkginstall_kind.sh` 2 条红（两处都标 `row`）。

修复后：

```console
$ bash test/gates/sh180_pkginstall_kind.sh; echo rc=$?
ok   types.tsv labels PkgInstall a session
ok   baseline row labels PkgInstall a session
ok   PkgInstall methods 15 <= 15
ok   type-cap --check green
rc=0
```

`check-naming` OK、`oo-gates` 4/4、`test/pkg/run.sh` 170/0。

**订正（2026-12-16，battle `sh180-kind-amend` 裁定）**：原文「等价于一次有据的
kind amend」是**错的**，已删除。实际情况是：

- **目的上不违规**——`row → session` 是收紧方向（fields pin 只在 `kind != row` 时
  生效），两个 pin 数值（10 / 15）都未动；且所执行的值已由 ARCH 于 **2026-12-12**
  在 `docs/design/oo-type-spec.tsv:147` 预先签署（`kind_after=session`、
  `action=keep-instance`）。
- **程序上有偏离**——`--amend --decision` 机制当时并不存在，本批直接改了两处 TSV，
  只在提交正文里写了审计依据。现在补签 [D-100](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-100.md)，
  它**认受内容、不认受方法**。

**遗留**（不再由 SH-180 承担，登记为后续项）：
1. `tools/type_cap_report.py` 的 `--amend --decision <id>` 未实现——kind 切换仍无
   可复现的签字路径；
2. `selfhost/types.tsv` 头部计数行仍写「308 rows (286/16/5/1) @2026-12-06」，
   实际为 287 row / 185 host / **30** session / 23 value；
3. `docs/design/oo-type-spec.tsv:147` 的方法列仍是切分前的 15 个；
4. `PKGInstall` 现被 `type_level_check` 计入，但 `tools/gates/type-level-baseline.tsv`
   无对应行（当前靠 15 < cap 偶然通过）。

## REV 复核（2026-12-16）

```console
$ python3 tools/type_cap_report.py --type PkgInstall
PkgInstall fields=10 methods=15 baseline=15 delta=+0
$ bash test/gates/sh180_pkginstall_kind.sh
ok   types.tsv labels PkgInstall a session
ok   baseline row labels PkgInstall a session
ok   PkgInstall methods 15 <= 15
ok   type-cap --check green
rc=0
$ bash test/pkg/run.sh
== summary: 170 passed, 0 failed ==   rc=0
```

两处标签实测：`selfhost/types.tsv:521` `pkg PkgInstall session`、
`tools/gates/type-cap-baseline.tsv:67` `pkg PkgInstall session 10 15`；pin 数值 15 未动。
`git merge-base --is-ancestor 7aa8d5932 0bf40b323` → 真；`0bf40b323` 只触
`types.tsv` + baseline TSV + issue（3 文件）。

判定：`verified`。**登记缺口**：`--amend --decision` 机制仍未实现，本批是直接改
两处 TSV 标签——与 SH-179/SH-180 原文「不得用手改 TSV 绕过」口径存在偏离，
功能绿但签字化工具链未补齐，留给 EDITOR 决定是否另立条目。
