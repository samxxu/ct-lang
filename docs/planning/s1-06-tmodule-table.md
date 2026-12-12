# S1-06 TModule 方法面判定表（DEV，2026-12-12）

> 依据：[D-090](../decisions/D-090.md) §4「基线表 TModule 单行更新 + S1-06 判定表
> （含第 94 个方法列名）」；[D-087](../decisions/D-087.md) §7。
> 性质：S1-06 复核证据；不改源码，不批量改基线。签收归 REV `review-p42`。

## 1 实测与拆分

`python3 tools/type_cap_report.py --type TModule`：

```text
TModule fields=6 methods=94 baseline=94 delta=+0
```

94 个方法的来源（`p85_inventory`，`owner == TModule`）：

| 组 | 数量 | 内容 |
| --- | ---: | --- |
| 原有构造/查找/发射面 | 41 | `tir_reserve`、`tmod_new_*`、`tmod_*_add_*`、`tmod_find_*`、`tmod_report`、`graph_view_node`/`graph_view_edge` 等 |
| `get` + 6 个 const view | 7 | `get`、`stats_view`、`files_view`、`pools_view`、`body_view`、`adt_view`、`graph_view` |
| S1-03 写行为方法（setter） | 41 | expr 12、stmt 9、var 10、decl 9、struct 1 |
| S1-03 计数器 | 4 | `tmod_stat_fallback_type_inc`、`tmod_stat_unknown_target_inc`、`tmod_stat_void_expr_inc`、`tmod_stat_raw_expr_inc` |
| `graph_has_cycle` | 1 | S1-01 收回 `TModule`（`5eac6e567`） |
| **合计** | **94** | |

**第 94 个方法是 `graph_has_cycle`。** D-090 §1 的算式 `48 + 41 + 4 = 93` 把
S1-01 的 48 理解为“41 原有面 + 7 `get`/view”，漏计了同批交付的
`graph_has_cycle`；该方法的交付证据是 `5eac6e567`（S1-01），不属 S1-03 的
41 setter + 4 计数器。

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

## 4 待 REV 复核

- [ ] 94 的拆分与第 94 个方法 `graph_has_cycle` 列名；
- [ ] `row/94` vs D-090 字面 `host/94` 的 kind 口径（如需改 kind，先改 `types.tsv`）；
- [ ] 基线只降不升（94 为棘轮起点）。
