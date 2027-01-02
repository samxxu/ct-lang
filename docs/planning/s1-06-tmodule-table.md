# S1-06 TModule 方法面判定表（DEV，2026-12-12）

> 依据：[D-090](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-090.md) §4「基线表 TModule 单行更新 + S1-06 判定表
> （含第 94 个方法列名）」；[D-087](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-087.md) §7。
> 性质：S1-06 复核证据；不改源码，不批量改基线。REV `review-p42` 已复核
> （2026-12-12，[报告](../reviews/2026-12-12-oo-s1-06-rev.md) §4）：无“第 94 个方法”，
> 方法列为 49，见 §1 更正。

## 1 实测与拆分

`python3 tools/type_cap_report.py --type TModule`：

```text
TModule fields=6 methods=94 baseline=94 delta=+0
```

94 个方法的来源（`p85_inventory`，`owner == TModule`）：

| 组 | 数量 | 内容 |
| --- | ---: | --- |
| 既有方法面（DDR 方法列） | 49 | 5 static（含 `get`）+ 44 instance（含 6 个 `*_view` 与 `graph_has_cycle`）；`tir_reserve`、`tmod_new_*`、`tmod_*_add_*`、`tmod_find_*`、`tmod_report` 等 |
| S1-03 写行为方法（setter） | 41 | expr 12、stmt 9、var 10、decl 9、struct 1 |
| S1-03 计数器 | 4 | `tmod_stat_fallback_type_inc`、`tmod_stat_unknown_target_inc`、`tmod_stat_void_expr_inc`、`tmod_stat_raw_expr_inc` |
| **合计** | **94** | 49 + 45 |

**更正（REV 2026-12-12，报告 §4）：不存在“第 94 个方法”。** DDR 方法列是
**5 static（含 `get`）+ 44 instance（含 6 个 `*_view` 与 `graph_has_cycle`）= 49**；
S1-03 新增 41 setter + 4 计数器 = 45；49 + 45 = 94。D-090 §1 的
`48 + 41 + 4 = 93` 来自 DDR 验收文本“43 instance”的笔误（列里是 44）；
`graph_has_cycle` 已在 49 内，不是被漏计的第 94 个。基线 94 不受影响。
DEV 先前“48 + 7 + 1 + 41 + 4”的拆法只是把同一个 49 拆成了 48+1，归因表述错误。

## 2 基线落点

```text
tir	TModule	row	6	94
```

`tools/gates/type-cap-baseline.tsv:74` 单行编辑，未用 `--write-baseline`。
基线 kind 保持 `row`：`types.tsv` 里 `TModule` 的 kind 是 `row`，type-cap 的
kind-change 检查（D-048 §5/D-050）会拒绝 `host` 基线：

```console
$ python3 tools/type_cap_report.py --check
type_cap_report: FAIL: tir/TModule: kind changed from host to row; a pinned type must not escape the cap by re-classification
```

D-090 的 `host/94` 读作“授权 94 这个实测方法数”；机械落点是 `row/94`（kind 不动，
methods 94）。若 ARCH 要的是**真正改 kind 为 host**，那要先改 `types.tsv`
（另一件事，D-090 未授权），请 REV/ARCH 在 S1-06 复核时明确。

## 3 验证

```console
$ python3 tools/type_cap_report.py --check
type_cap_report: FAIL: build/ct_AmalgamTrim: fields 16 > pinned 15 (only-down)
type_cap_report: FAIL: grammar/Parser: methods 17 > pinned 14 (only-down)
type_cap_report: FAIL: lir/LowerSession: methods 160 > pinned 159 (only-down)
type_cap_report: FAIL: pkg/PkgInstall: methods 16 > pinned 15 (only-down)
type_cap_report: FAIL: semantics/ct_OwnDecl: new type has 17 methods > 12 ...
type_cap_report: FAIL: semantics/ct_OwnType: new type has 13 methods > 12 ...
type_cap_report: FAIL (6 violation(s), 71 pinned type(s))
```

TModule 行已转绿（`delta=+0`）；其余 6 条即 D-090 §2.5 所指的原容量红
（AmalgamTrim、Parser、LowerSession、PkgInstall、OwnDecl、OwnType），
按 SH-178/179/180 与 B6b 轨道处理，不在本条内改。

## 4 REV 复核（2026-12-12，`review-p42`）

- [x] 94 的拆分：REV 更正为 49 + 45；无“第 94 个方法”（见 §1 与复核报告 §4）；
- [x] `row/94` 口径：REV 接受；D-090 的 `host/94` 读作“目标 kind=host + 实测 94”，
      kind 迁移另事（改 `types.tsv`，D-090 未授权），不在 S1-06 内做；
- [ ] 基线只降不升（94 为棘轮起点）——S5/S7 轨道继续跟踪。
