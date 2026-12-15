---
id: SH-215
title: "type_cap_report --amend 拒绝它本应转换的前态（kind amend 不可用）"
status: open
area: selfhost
severity: P2
opened: 2026-12-16
confirmed-by: DEV（D-101 落地时发现）
---

# SH-215 · `--amend --decision` 拒绝前态

## 现象

`tools/type_cap_report.py --amend --decision <id>` 是 pinned kind 切换的唯一合法
路径（D-100 / SH-180）。它在**前态**（`types.tsv` 与 baseline 两处都是
`kind_before`）会拒绝执行，于是该工具无法完成它唯一要做的事。

## 复现

以 `lir/LowerSession` 为例（`docs/decisions/D-101.md`：
`kind_before: row` / `kind_after: session`；两处 TSV 均为 `row`）：

```console
$ python3 tools/type_cap_report.py --amend --decision D-101; echo rc=$?
type_cap_report: decision says row -> session but the tree says row -> row
rc=2
```

同一条件在「已 amend」后反而满足——检查是拿 `kind_after` 去比工作树：

```console
$ python3 tools/type_cap_report.py --amend --decision D-100   # PkgInstall 已是 session
type_cap_report: decision says row -> session but the tree says session -> session
```

## 根因

`amend()` 的匹配检查写成了 `cur["kind"] != dec["kind_after"]`，其中
`cur["kind"]` 来自 `selfhost/types.tsv`（`facts()`）。前态下它等于
`kind_before`，所以必然不匹配；反过来「已 amend」后它等于 `kind_after`，
才会通过匹配——但随即被「nothing to amend」拒绝。

正确语义：amend 是一次**原子转换**，前态必然是 baseline 与 inventory 都等于
`kind_before`，转换后两者都等于 `kind_after`。

## 期望行为

| # | 判据 |
| --- | --- |
| A1 | 前态（baseline=kind_before 且 types.tsv=kind_before）下 `--amend --decision` 返回 0，两处 TSV 的 kind 均变为 `kind_after`，fields/methods pin 数值不变 |
| A2 | 已 amend 后再跑返回非 0，并给出「已是目标 kind」的诊断 |
| A3 | 决定的 kind 对与树不符时返回非 0，不写任何文件 |
| A4 | `--selftest` 覆盖 A1/A2/A3 |
| A5 | 不影响 `--check`、`--write-baseline` 既有行为 |

## 来源

- 由 [D-101](../../docs/decisions/D-101.md)（`LowerSession` kind amend）触发；
- 工具由 `cb2b8fe01` 引入（SH-180 收口）。

## 处置（DEV，2026-12-16）

**红证** `b5f1e68f4`（baseline `fb95b7798`，selftest 原 6 例全绿）：

```console
$ python3 tools/type_cap_report.py --selftest; echo rc=$?
type_cap_report selftest: FAIL: amend transforms the pre-state (rc=2, want 0, needle 'amended')
type_cap_report: decision says host -> row but the tree says host -> host
type_cap_report selftest: FAIL: amend did not write both kind cells
type_cap_report selftest: FAIL: second amend refuses (rc=2, want 2, needle 'already reads row')
type_cap_report: decision says host -> row but the tree says host -> host
rc=1
```

**根因**：`amend()` 写成 `cur["kind"] != dec["kind_after"]` 去比工作树（`facts()`
的 kind 来自 `selfhost/types.tsv`）；前态下它是 `kind_before`，必然不匹配，于是
拒绝它唯一要做的事。

**修复**：改为原子转换语义——前态要求 `pin["kind"] == dec["kind_before"]` 且
`cur["kind"] == dec["kind_before"]`；两者都已是 `kind_after` 时报
`already reads <kind>; nothing to amend`；其余不符报诊断
`decision says A -> B but the tree says baseline X / inventory Y`，且不写任何文件。

**绿证**（随 D-101 落地同提交）：

```console
$ python3 tools/type_cap_report.py --selftest
type_cap_report selftest: ok (9 negative/positive cases)
$ python3 tools/type_cap_report.py --amend --decision D-101
amended type-cap-baseline.tsv: lir/LowerSession kind row -> session (D-101)
amended types.tsv: lir/LowerSession kind row -> session (D-101)
$ bash test/gates/sh179_lowersession_kind.sh     # 4/4 ok, rc=0
$ bash test/gates/sh180_amend_decision.sh        # 10/10 ok, rc=0
$ python3 tools/type_cap_report.py --check
type_cap_report: OK (84 pinned type(s), 41 over-cap behaviour type(s), 35 row-with-methods type(s), 0 removed)
```

selftest 覆盖 A1（前态转换成功并改写两处 kind）、A2（二跑拒绝并报已读）、
A3（决定与树不符时拒绝、不写文件）。A5：`--check` 与 `--write-baseline` 既有
行为未动（selftest 原 6 例仍绿）。
