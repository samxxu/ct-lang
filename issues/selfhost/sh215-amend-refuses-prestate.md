---
id: SH-215
title: "type_cap_report --amend 拒绝它本应转换的前态（kind amend 不可用）"
status: verified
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

- 由 [D-101](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-101.md)（`LowerSession` kind amend）触发；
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

## REV 复核（2026-12-16）

独立复核，不采信 DEV 正文；以下命令与输出均为本次 REV 实测。

### 1. 提交链

```console
$ git log --oneline b5f1e68f4..f78f96ae8
f78f96ae8 fix(oo): LowerSession kind row→session 经 --amend --decision D-101；修 SH-215 前态拒绝
cab73939c docs(review): S7-04 复核记录 EDITOR 复签通过
bb949d7f5 docs(review): SH-154 REV 复核 verified（P1 安全审计收口）
2b3abf1e6 docs(planning): pull-forward plan executed (USER confirmed) — OO closed 12-16; P2+P3 windows formalized: SH-201 01-22~23, LANG-73 migration 01-26~02-20, SH-195 02-23~04-10, SH-209 04-13~24; P4 unchanged; D-17 dispatch: urgent package starts now (SH-207 window 12-16~24), M1 four cards follow 12-25~01-02
$ git rev-parse f78f96ae8^
cab73939c6769acb05c3d1ba927a2ea8149373d2
$ git rev-parse b5f1e68f4^
fb95b779838c5dc11e0dd3d3b9dab737ee08271c
$ git diff --stat b5f1e68f4 f78f96ae8^ -- tools/type_cap_report.py selfhost/types.tsv tools/gates/type-cap-baseline.tsv
（无输出）
```

结论：`b5f1e68f4` 是 `f78f96ae8` 的祖先，但**不是**直接父提交；直接父提交是
`cab73939c`，中间隔着 `2b3abf1e6` / `bb949d7f5` / `cab73939c` 三个纯文档/评审
提交（另一会话的无关提交）。三者均未改动工具与两处 TSV，红证与修复之间这些
文件无变化；红证基线 `fb95b7798` 确实是红提交的父提交。因此 T-7 的「红提交是
实现的直接父提交」在本例因并发提交插入而不严格成立（仅此项保留意见，不影响
SH-215 的功能判定）。

### 2. 红/绿态独立复跑

```console
$ git archive b5f1e68f4 | tar -x -C /tmp/rev215-red
$ cd /tmp/rev215-red && python3 tools/type_cap_report.py --selftest; echo rc=$?
type_cap_report selftest: FAIL: amend transforms the pre-state (rc=2, want 0, needle 'amended')
type_cap_report: decision says host -> row but the tree says host -> host
type_cap_report selftest: FAIL: amend did not write both kind cells
type_cap_report selftest: FAIL: second amend refuses (rc=2, want 2, needle 'already reads row')
type_cap_report: decision says host -> row but the tree says host -> host
rc=1

$ git archive f78f96ae8 | tar -x -C /tmp/rev215-green
$ cd /tmp/rev215-green && python3 tools/type_cap_report.py --selftest; echo rc=$?
type_cap_report selftest: ok (9 negative/positive cases)
rc=0
```

### 3. `amend()` 逻辑核对

代码（`tools/type_cap_report.py`）：前态要求 `pin["kind"] == kind_before` 且
`cur["kind"] == kind_before`；两者均为 `kind_after` 时打印
`already reads <kind>; nothing to amend`；其余不符打印
`decision says A -> B but the tree says baseline X / inventory Y`，两处拒绝均在
写文件之前返回。

在 `/tmp/rev215-green` 副本上的实测（真实数据，改动仅在 /tmp）：

```console
$ python3 tools/type_cap_report.py --amend --decision D-998   # 决定 host->row，树为 session/session
type_cap_report: decision says host -> row but the tree says baseline session / inventory session (both must be host before the amend)
rc=2    # 两处 TSV 的 sha256 前后相同（NO-WRITE）

$ # 将两处 kind 手动回退为 row（真实前态）后：
$ python3 tools/type_cap_report.py --amend --decision D-101
amended type-cap-baseline.tsv: lir/LowerSession kind row -> session (D-101)
amended types.tsv: lir/LowerSession kind row -> session (D-101)
rc=0

$ python3 tools/type_cap_report.py --amend --decision D-101
type_cap_report: lir/LowerSession already reads session; nothing to amend
rc=2

$ # 半前态：baseline=session、inventory=row
$ python3 tools/type_cap_report.py --amend --decision D-101
type_cap_report: decision says row -> session but the tree says baseline session / inventory row (both must be row before the amend)
rc=2    # sha256 前后相同（NO-WRITE）
```

### 4. kind / pin 标签

```console
$ awk -F'\t' '$1=="lir" && $2=="LowerSession" {print FILENAME": "$0}' selfhost/types.tsv tools/gates/type-cap-baseline.tsv
selfhost/types.tsv: lir	LowerSession	session
tools/gates/type-cap-baseline.tsv: lir	LowerSession	session	7	160
$ python3 tools/type_cap_report.py --type LowerSession
LowerSession fields=7 methods=86 baseline=160 delta=-74
```

修复前（`f78f96ae8^`）两处均为 `row`（baseline：`row 7 160`），修复后均为
`session`；fields pin 7、methods pin 160 未变。

### 5. D-101 与落地通道

`docs/decisions/D-101.md` 存在，写明 `module: lir` / `type: LowerSession` /
`kind_before: row` / `kind_after: session` / `signer: ARCH 席位`，并记
`fields pin 7（不变）`、`methods pin 160（不变）`。`f78f96ae8` 提交正文含：

```console
amended type-cap-baseline.tsv: lir/LowerSession kind row -> session (D-101)
amended types.tsv: lir/LowerSession kind row -> session (D-101)
```

### 6. 夹具与 `--check`

```console
$ python3 tools/type_cap_report.py --check; echo rc=$?
type_cap_report: OK (84 pinned type(s), 41 over-cap behaviour type(s), 35 row-with-methods type(s), 0 removed)
rc=0
$ bash test/gates/sh180_amend_decision.sh
ok   --amend without --decision is refused
ok   refusal names the missing --decision
ok   --amend with an unknown decision id is refused
ok   D-100 exists
ok   D-100 names kind_before
ok   D-100 names row
ok   D-100 names kind_after
ok   D-100 names session
ok   D-100 names signer
ok   type-cap --check green
rc=0
$ bash test/gates/sh179_lowersession_kind.sh
ok   types.tsv labels LowerSession a session
ok   baseline row labels LowerSession a session
ok   LowerSession methods 86 <= 160
ok   type-cap --check green
rc=0
```

### 7. 未核与说明

- 当前 HEAD `92394d5ee` 与 `f78f96ae8` 在本 issue 涉及的文件上 diff 为空
  （`git diff --stat f78f96ae8 HEAD -- tools/type_cap_report.py selfhost/types.tsv
  tools/gates/type-cap-baseline.tsv docs/decisions/D-101.md
  issues/selfhost/sh215-amend-refuses-prestate.md
  issues/selfhost/sh179-lowersession-type-cap.md` 无输出）。
- 按指令**未运行** `selfhost/check-ast.sh`，也未重跑全量门禁；本次只核 SH-215
  的 A1–A5 及上述点名夹具。
- HEAD 之后的 `79ff3dba3`（callback type-level exception）与 `92394d5ee`
  （planning）为无关提交，未纳入本次判定。

### 判定

**`verified`。** A1（前态转换成功、两处 kind 改写、pin 7/160 不变）、A2（二跑
拒绝并报已读）、A3（不匹配拒绝且不写文件）、A4（selftest 覆盖三例，9 例全绿）、
A5（`--check` 既有行为不变）均独立复现成立。唯一保留意见是上述 T-7 直接父提交
的并发提交插入问题，属流程事项，不改变 SH-215 功能复核结论。
