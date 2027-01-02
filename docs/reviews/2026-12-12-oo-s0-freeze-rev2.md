# OO S0 冻结复核（第二轮，REV，2026-12-12）

> 复核人：`review-p42`（REV，独立于 DEV/ARCH）
> 复核对象：S0-01…S0-07（[任务板](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-task-board.md) §2）
> 取样：`f1685ff05`（2026-12-12 07:59）；复核期间 HEAD 推进到 `0cdc21007`（仅 LANG-63 文档，`git diff f1685ff05..HEAD --name-only` 未触及 OO S0 路径），本报告证据在 `0cdc21007` 复跑，结论与 `f1685ff05` 相同。
> 冻结锚：S0-01 记录 `c7eebc1b`（`83d7585c1` 的父提交；该提交上 TSV sha256 与冻结记录一致）。
> 边界：只读源码与命令输出；只写本报告；未改 selfhost/tools；未 bump、未 tag、未 push。
> 结论：**S0 冻结不通过**。S0-01/02/03/04/05/07 通过；S0-06 §6 的 raw 映射实测口径不可复现（§3.1）。**不签 D-087 §10，不改 S0-08 状态。**

## 1 逐项结论

| ID | 判定 | 证据摘要 |
| --- | --- | --- |
| S0-01 | **通过** | HEAD/TSV sha/556 行/21 列/6 条 type-cap/check 输出齐全；粘贴略去前缀与 rc（§3.2-c，非阻断） |
| S0-02 | **通过** | 8 行、0 空项；第 2/7 行仍为描述性命令（沿用上轮口径，非阻断） |
| S0-03 | **通过** | 21 列含 `ddr`/`ddr_signed`；38 排除行 `-`、517 存活行空；schema/checker 入库；`--selftest` 10 例全过 |
| S0-04 | **通过** | 两个 checker 入库；view `--check` rc1（141 写穿为 S1 前预期红）；naming `--check` rc0；selftest 8/9 例 |
| S0-05 | **通过** | 7 卡均有冻结日期/签字/锚点/验收/回滚；B5.5 的“90 处”为过期值（§3.2-a） |
| S0-06 | **不通过** | §2.1/§7/§8/§9 通过；§6 的“8 个 `#ct-raw` 块、464 次”无法由当前树复现（§3.1） |
| S0-07 | **通过** | SH-178/179/180 已入库，`status: open`，file:line/复现/验收命令齐 |

## 2 逐项证据

### 2.1 S0-01 baseline 冻结

```console
$ git rev-parse HEAD
0cdc210071007102c8371854e09841b7819884f1
$ git log -1 --format='%P' 83d7585c1
c7eebc1b8e7c08a9ae953aa5a16794f88a21c444          # 冻结记录 HEAD 的父提交口径成立
$ shasum -a 256 docs/design/oo-type-spec.tsv
2aa8a31e187163c49b58811e3768d4a7ca934d9e5dc3cbacd852688bda9f32c7  docs/design/oo-type-spec.tsv
$ wc -l docs/design/oo-type-spec.tsv ; head -1 docs/design/oo-type-spec.tsv | tr '\t' '\n' | wc -l
556
21
$ python3 tools/type_cap_report.py --check ; echo rc=$?
type_cap_report: FAIL: build/ct_AmalgamTrim: fields 16 > pinned 15 (only-down)
type_cap_report: FAIL: grammar/Parser: methods 17 > pinned 14 (only-down)
type_cap_report: FAIL: lir/LowerSession: methods 160 > pinned 159 (only-down)
type_cap_report: FAIL: pkg/PkgInstall: methods 16 > pinned 15 (only-down)
type_cap_report: FAIL: semantics/ct_OwnDecl: new type has 17 methods > 12; split it or use a companion/namespace (D-067 B1-6)
type_cap_report: FAIL: semantics/ct_OwnType: new type has 13 methods > 12; split it or use a companion/namespace (D-067 B1-6)
type_cap_report: FAIL (6 violation(s), 71 pinned type(s))
rc=1
```

- `oo-s0-freeze.md:7/8` 的 HEAD 与 TSV sha 与实测一致；`oo-s0-freeze.md:16-22` 的 6 条 type-cap 对象、字段/方法数与阈值逐条一致。
- 冻结记录中的 `check-docs.py`、`check-battle.py`、`check-oo-view.py --report`、`check-naming.py --check`、`check-oo-ddr.py --report` 均在 §2.2–2.6 复跑，输出与记录一致（docs/battle 见下）。
- 排除计数：`rows=555`、`kind_after=deleted` 34、`drop-phantom-row` 4，合计 38 排除、517 存活，与记录一致。

```console
$ python3 test/docs/check-docs.py ; echo rc=$?
check-docs: OK (… v1.7.11 …)
rc=0
$ python3 tools/check-battle.py oo-refactor-1 ; echo rc=$?
check-battle: oo-refactor-1
  rounds: 1/3
  PASS (0 errors, 0 warnings)
rc=0
```

### 2.2 S0-02 审计附录八项

```console
$ awk -F'|' '/^\| [0-9]+ \|/{n++; for(i=2;i<=7;i++){gsub(/^ +| +$/,"",$i); if($i=="") e++}} END{printf "rows=%d empty=%d\n", n, e+0}' docs/design/oo-audit-appendix.md
rows=8 empty=0
```

八行（DDR、迁移、`check-ast`、view、docs、命名、diff、回滚）判据/命令/阈值/产物/责任/负例均非空。第 2 行的命令是“批卡 verify”、第 7 行的阈值是“批路径集合”，仍未给到逐条可执行命令；沿用第一轮“映射通过”的口径，本轮不作为阻断项，但 S1 前应补成命令。

### 2.3 S0-03 DDR schema + 列 + checker

```console
$ head -1 docs/design/oo-type-spec.tsv | tr '\t' '\n' | nl | tail -3
    19	pattern
    20	ddr
    21	ddr_signed
$ awk -F'\t' 'NR>1{if($3=="deleted"||$7=="drop-phantom-row"){ex++; a=$20;b=$21; sub(/\r$/,"",a);sub(/\r$/,"",b); if(a=="-"&&b=="-") exdash++} else {live++; a=$20;b=$21; sub(/\r$/,"",a);sub(/\r$/,"",b); if(a==""&&b=="") liveempty++}} END{printf "excluded=%d dash=%d live=%d empty=%d\n",ex,exdash,live,liveempty}' docs/design/oo-type-spec.tsv
excluded=38 dash=38 live=517 empty=517
$ git ls-files docs/design/oo-ddr-schema.md tools/check-oo-ddr.py
docs/design/oo-ddr-schema.md
tools/check-oo-ddr.py
$ python3 tools/check-oo-ddr.py --report | head -1 ; echo rc=$?
oo-ddr: covered=0 excluded=38 deleted=34 phantom=4 signed=0 missing_ddr=517 missing_file=0 missing_signed=0 bad_section=0 bad_class=0 bad_cname=0 owner_dash=335 c_name_dash=7 excluded_with_ddr=0
rc=0
$ python3 tools/check-oo-ddr.py --selftest | tail -1
check-oo-ddr selftest: ok (10 cases)
```

- `ddr`/`ddr_signed` 列已加（21 列）；38 排除行均为 `-`，517 存活行为空，符合“S0 只立列、S0.5 才填”的分工。
- `missing_ddr=517`、`signed=0` 是 S0.5 的待填项，不是 S0-03 的缺口；`owner_dash=335`/`c_name_dash=7` 归 S0.5-01 数据修复。
- owner 已归 S0.5-03：任务板 S0-03 写“不交 checker（checker 归 S0.5-03/DEV）”，S0.5-03 写“DDR checker”，`oo-ddr-schema.md` §6 写 checker 归 DEV `dev-v136`。
- `--selftest` 10 例覆盖 missing-ddr/missing-file/missing-signed/bad-section/bad-class/excluded-with-ddr/owner-dash/c-name-dash，负例可红。

### 2.4 S0-04 view/naming checker

```console
$ git ls-files tools/check-oo-view.py tools/check-naming.py tools/gates/naming-baseline.tsv
tools/check-oo-view.py
tools/check-naming.py
tools/gates/naming-baseline.tsv
$ python3 tools/check-oo-view.py --check | head -1 ; echo rc=${PIPESTATUS[0]}
oo-view: FAIL const_views=0 mutable_views=0 legacy_accessors=6 view_writes=141 host_writes=84 view_method_calls=0
rc=1
$ python3 tools/check-oo-view.py --report | head -1 ; echo rc=${PIPESTATUS[0]}
oo-view: const_views=0 mutable_views=0 legacy_accessors=6 view_writes=141 host_writes=84 view_method_calls=0
rc=0
$ python3 tools/check-naming.py --check | head -1 ; echo rc=${PIPESTATUS[0]}
naming: OK ct_lower=48 ct_upper=337 non_ct_snake=0 ct_unique=323 target_non_pascal=0 target_ct=0 ns_behavior=0 directive_bad=0 directive_duplicate=0 directive_orphan=0 directive_mismatch=0 c_name_directives=0
rc=0
$ python3 tools/check-oo-view.py --selftest | tail -1
check-oo-view selftest: ok (8 cases)
$ python3 tools/check-naming.py --selftest | tail -1
check-naming selftest: ok (9 cases)
```

- 三件均入库；view 141 写穿/0 const 是 S1 前预期红，`--report` rc0 符合“S0 只写脚本、不接 CI”。
- naming 48/337/323 与审计附录 §说明的 385 次/323 唯一口径一致（48+337=385）。

### 2.5 S0-05 批次卡冻结

```console
$ ls docs/planning/oo-batches/
B1-tmodule.md  B2-calltemps.md  B3-facade1.md  B4-facade2.md
B5-accessor-global.md  B5.5-cname.md  B6-naming-gates.md
# 每卡均有：卡状态=frozen、冻结日期=2026-12-12、签字=ARCH lead、锚点=3571d363e、验收、回滚
$ git cat-file -t 3571d363e ; git show 3571d363e:docs/design/oo-type-spec.tsv | shasum -a 256
commit
2aa8a31e187163c49b58811e3768d4a7ca934d9e5dc3cbacd852688bda9f32c7  -
```

- 7 卡（含新增 B5.5）字段齐全；锚点可解析，锚点上的 TSV sha 与 S0-01 冻结值相同。
- B5.5 的“范围：… 90 处 `#ct-raw` 映射”与 S0-06 §6 的“90 处为过期计数”矛盾，见 §3.2-a；这是卡内文字过期，不是缺字段，故本项仍判通过、但同批修正。

### 2.6 S0-06 c-name 规范与 ABI

通过的部分：

```console
$ grep -n '^## 2.1 c_name 语法\|^## 6 raw\|^## 7 ABI\|^## 8 负例\|^## 9 normative' docs/design/oo-naming-abi.md
28:## 2.1 c_name 语法
84:## 6 raw C 映射（S0-06）
136:## 7 ABI 对照（S0-06）
158:## 8 负例（S0-06）
171:## 9 normative
$ awk '/^## 8 负例/{f=1} /^## 9 normative/{f=0} f && /^\| [0-9]+ \|/{n++} END{print "negative_rows="n}' docs/design/oo-naming-abi.md
negative_rows=4
$ grep -n "唯一权威" docs/design/oo-naming-abi.md
173:**源码 `#c-name` 是唯一权威；`type-spec.tsv` 的 `c_name` 是登记副本。** …
$ wc -l docs/design/oo-cname-abi-baseline.tsv
511
$ diff <(awk -F'\t' 'NR>1 {print $1"\t"$2}' docs/design/oo-cname-abi-baseline.tsv | LC_ALL=C sort) <(awk -F'\t' 'NR>1 && $6!="-" {print $5"\t"$6}' docs/design/oo-type-spec.tsv | LC_ALL=C sort) ; echo diff_rc=$?
diff_rc=0
```

- §2.1 语法（行首、空格、合法 C 标识符、紧随类型、重复即红）已补。
- §7 baseline 入库；`target/c_name` 与当前 TSV 的 `target/c_name` 逐行 diff 为空，ABI 对照命令可执行。
- §8 四条负例（缺指令、非法标识符、与 TSV 不一致、raw 旧名）已登记，实现归 S5.5。
- §9 normative 与 D-087 §9.1 一致（源码 `#c-name` 权威、TSV 为登记副本）。

不通过的部分是 §6 的计数口径，见 §3.1；§7 还有一处“511 个类型”的计数措辞，见 §3.2-b。

### 2.7 S0-07 B6b 立案

```console
$ git ls-files issues/selfhost/sh178-parser-type-cap.md issues/selfhost/sh179-lowersession-type-cap.md issues/selfhost/sh180-pkginstall-type-cap.md
issues/selfhost/sh178-parser-type-cap.md
issues/selfhost/sh179-lowersession-type-cap.md
issues/selfhost/sh180-pkginstall-type-cap.md
$ grep -H '^status:' issues/selfhost/sh178-parser-type-cap.md issues/selfhost/sh179-lowersession-type-cap.md issues/selfhost/sh180-pkginstall-type-cap.md
issues/selfhost/sh178-parser-type-cap.md:status: open
issues/selfhost/sh179-lowersession-type-cap.md:status: open
issues/selfhost/sh180-pkginstall-type-cap.md:status: open
```

三份 issue 均含定义 `file:line`、当前/pinned、增长来源提交、拆分建议、验收命令与回滚/风险；`confirmed-by` 为 REV `review-p42`（S0-07）。issue 内的 `5 violation(s)` 是立案时 HEAD `c38f415f7` 的历史输出，当前 S0-01 已记录 6 条（多出 `ct_OwnType`），不构成 S0-07 缺口。

## 3 缺口

### 3.1 阻断：S0-06 §6 raw 映射的“8 块/464 次”不可复现

`docs/design/oo-naming-abi.md:88` 写：“`selfhost/ct-ast/**/*.ct` + `lib/core/**/*.ct` 共 **8 个 `#ct-raw` 块、37 个 C 名、464 次出现**”。实测：

```console
$ grep -rn '^#ct-raw' selfhost/ct-ast lib/core --include=*.ct | wc -l
0
$ grep -rn '^#ct-endraw' selfhost/ct-ast lib/core --include=*.ct | wc -l
0
$ sed -n '/^| raw C 名 | 次数/,/^规则：/p' docs/design/oo-naming-abi.md | grep -cE '^\| `'
37
$ sed -n '/^| raw C 名 | 次数/,/^规则：/p' docs/design/oo-naming-abi.md | grep -E '^\| `' | awk -F'|' '{gsub(/ /,"",$3); s+=$3} END{print s}'
464
```

- 当前树 `#ct-raw` 起始/结束标记均为 **0**，与“8 个块”不符；文档名为“`#ct-raw` 块内”的映射，实际没有块可映射。
- 37 行、表内合计 464 是文档自洽，不是源码实测：逐名计数（如 `ct_DiagBanner` 78、`ct_PosNs` 80）与源码中该名的出现数（本席实测 `grep -roh 'ct_DiagBanner' selfhost/ct-ast lib/core` 为 476）不一致；文档未给生成这组数字的命令或脚本，无法复核。
- 37 个名字本身在源码中存在（清单可用），§6 的规则（类型名走 `c_name`、函数/宏保持 ABI、raw 中禁旧名）也可用；问题在“实测口径”这一证据句不成立。

**修正要求（满足其一即可复核）**：

1. 给出精确的计数脚本/命令与块定位（例如只统计当前实际存在的 raw 区域，并把块数列为真实值）；或
2. 删去“8 个块/464 次”的实测表述，把表改为“源码 C 名清单”，并补一条可执行 `grep`/脚本作为生成口径（此时 `37 名` 可保留，`464` 不作为冻结证据）。

同时把 S0-05 的 B5.5 卡与任务板 §12 的“90 处/90 raw”改成与 §6 一致的值（见 §3.2-a）。

### 3.2 非阻断更正（建议与 §3.1 同批修）

| # | 位置 | 问题 | 建议 |
| --- | --- | --- | --- |
| a | `docs/planning/oo-batches/B5.5-cname.md:13`、`docs/planning/oo-task-board.md:120` | 仍写“90 处 `#ct-raw` 映射”“emitter/90 raw 映射”，与 S0-06 “90 处为过期计数”矛盾 | 改为 S5.5 采用 §6 的 37 名清单（或直接写“见 §6”） |
| b | `docs/design/oo-naming-abi.md:138` | “511 个存活且 `c_name` 非 `-` 的类型一行”；实测 baseline 511 行 = 表头 + 510 数据行，`c_name_dash=7` 时 517−7=510 | 改为“510 个类型 / baseline 文件 511 行” |
| c | `docs/planning/oo-s0-freeze.md:16-22` | 标为“原始输出”，但略去了 `type_cap_report:` 前缀与 `rc=1`；6 条内容本身正确 | 按实测原文补回前缀与退出码 |
| d | `docs/decisions/D-087.md:33/100-105/124`、`docs/planning/oo-pre-reds.md:5` | 仍写“5 条 type-cap 红”，S0-01 已记录 6 条（新增 `ct_OwnType`，REF-3c companion） | 更新为 6 条，或明确登记 `ct_OwnType` 的去向（并入 B6b 或拆 companion）后再进 S0.5/B6b |
| e | `docs/design/oo-audit-appendix.md` 第 2/7 行 | 命令列仍是“批卡 verify”“批路径集合”，非逐条可执行 | S1 前补成具体命令与阈值（沿用第一轮口径，不阻断 S0） |

### 3.3 未覆盖声明

- 本席未重跑完整 `bash selfhost/check-all.sh`（耗时门禁）；S0-01 的 `check-all` 输出是 ARCH 记录，本报告只复核可独立复跑的 docs/battle/type-cap/view/naming/DDR。
- `check-oo-view.py` 的 141 条写穿明细、`check-oo-ddr.py` 的 517 行 missing 明细未逐条展开；本报告只核计数与负例自测。
- S0-07 三份 issue 的 `5 violations` 历史输出未在 `c38f415f7` 归档树复跑；本轮只核当前 `--check` 为 6 条、三 issue 覆盖其中 3 条。

## 4 结论

**S0 冻结不通过。**

- S0-01/02/03/04/05/07 的交付物与证据通过复核；
- 唯一阻断项是 S0-06 §6 的 raw 映射“8 块/464 次”不可复现（§3.1）；§3.2 的五项是文档级更正，建议同批修，其中 a/b/d 与冻结记录的一致性直接相关；
- 按任务约定，本轮**不**在 D-087 §10 追加签收段，**不**改 `oo-task-board.md` 的 S0-08 状态；
- S0.5 不整体启动；S0.5-03（DDR checker）的 owner 已归一、checker 已入库并自测通过，可在 §3.1 修正前继续先行；S0.5-01/02 等 S0 复签后再开工。
