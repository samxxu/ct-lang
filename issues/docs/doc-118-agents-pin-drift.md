# DOC-118 · AGENTS.md pin 表与生成块头规范版本不一致

| 项 | 值 |
| --- | --- |
| 模块 | 治理 / AGENTS.md / g9 门禁 |
| 严重度 | P2 |
| 状态 | **verified** |
| 指派 | REQ（核对权威侧）+ EDITOR（评估 g9 一致性断言）；2026-12-12 EDITOR 签收立案（USER 授权） |
| 锚点 | `v1.7.11`，2026-12-12 |
| 触发 | REQ 核对权威侧版本后 EDITOR 修（2026-12-13 立案） |
| 来源 | DEV `dev-v136` 执行中报告（S1-03 交接）；GLM 复核属实 |

## 现象

[AGENTS.md](../../AGENTS.md) 内两处规范版本记录互相矛盾：

| 位置 | 内容 |
| --- | --- |
| pin 表（`AGENTS.md:23-24`） | `spec-version 1.17.0` / `spec-sha256 c22c85ee…` |
| 生成块头（`AGENTS.md:33`） | `<!-- spec:begin version=1.18.0 sha256=27a6456d… -->` |

规范文件实际已升 1.18.0；pin 表两行未同步更新。

## 为什么门禁没有红

`g9` 只读生成块头（`AGENTS.md:173` 记载的判定口径），不读 pin 表——检查器存在单侧盲区，两处不一致时静默通过。

## 影响

当前无消费方读取 pin 表旧值，纯台账错误；但治理文件的版本数字必须可信，且未来任何新增门禁若读 pin 表会拿到过期值。

## 处置建议（Owner：REQ/EDITOR 核对后定）

1. 核对哪一侧是权威（预期：生成块头 1.18.0/27a645… 为准），同步 pin 表；
2. 评估给 g9（或 check-docs）补一条"pin 表与生成块头必须一致"的一致性断言，消除单侧盲区；
3. 处置结果回填本 issue 处置段。

## 处置

- 2026-12-12：立案（GLM，USER 批准）。执行方不代改治理文件；本 issue 只立案不修。

## 处置（DEV，2026-12-16）

**红证** `b73a7e327`（baseline `02c03e5d3`）：`test/gates/doc118_pin_table.sh` 4 条 FAIL——
pin 表 `1.17.0 / c22c85ee…` 与生成块头 `1.18.0 / 27a6456d…` 不一致，且 g9 仍 OK；
两条负例（临时副本改错 pin 表）同样静默通过。

**修复两处**：

1. **同步 pin 表**（`AGENTS.md`）：`spec-version` `1.17.0` → `1.18.0`，
   `spec-sha256` `c22c85ee…` → `27a6456db1b1…`。权威侧确认：块头与
   `docs/spec/ai-coding-workflow.md` 实算 sha256 都是 `27a6456db1b1…`（1.18.0）。
2. **补 g9 一致性断言**（`tools/gates/spec_pin.py`）：除原「块头 sha == 规范」外，
   新增「pin 表 `spec-version`/`spec-sha256` == 块头」两条判据，缺任一键即红。
   诊断含 `pin table` 字样，便于与旧判据区分。

**绿证**：

```console
$ bash test/gates/doc118_pin_table.sh; echo rc=$?
ok   pin table spec-version 1.18.0 == block header
ok   pin table spec-sha256 matches block header
ok   g9 green
ok   a stale pin-table version turns g9 red
ok   a stale pin-table sha turns g9 red
doc118_pin_table: OK
rc=0
$ bash tools/check.sh g9
g9: OK (spec 1.18.0, sha256 27a6456d…, in-repo full copy)
$ bash tools/check.sh g0
g0: OK (block 1.18.0, session-map present)
$ python3 test/docs/check-docs.py    # 0 FAIL
```

单侧盲区已消除：任何一侧写错都会红。

## 复核（REV，2026-12-16；D-20③：「DOC-118 与 SH-193 的验收复核由 planning 线径行」）

复核基线 `216d9960a`。只读复核，不改 `AGENTS.md`、不改 `spec_pin.py`、不放宽 g9。

### C1 修复提交在链上

```console
$ git show --stat 067a9fe97 | tail -4
 AGENTS.md                               |  4 ++--
 issues/docs/doc-118-agents-pin-drift.md | 35 +++++++++++++++++++++++++++
 tools/gates/spec_pin.py                 | 17 ++++++++++++++++
 3 files changed, 54 insertions(+), 2 deletions(-)
$ git merge-base --is-ancestor 067a9fe97 HEAD; echo ancestor=$?
ancestor=0
```

### C2 红证独立复跑（修复前 = `b73a7e327`，非当前工作树）

```console
$ git archive b73a7e327 | tar -x -C /tmp/doc118base && cd /tmp/doc118base
$ bash test/gates/doc118_pin_table.sh; echo rc=$?
ok   g9 green
FAIL doc118: pin table spec-version '1.17.0' != block header '1.18.0'
FAIL doc118: pin table spec-sha256 'c22c85ee08f26cd1e98087a42e2156a59b63c6ba2179a450ea8e92b3bc69a3f9' != block header '27a6456db1b1809d657c4478ed5680edddb7b9d1f5f906fdf0d9c5090ca9300e'
FAIL doc118: a stale pin-table version still passed g9 (DOC-118 blind spot)
FAIL doc118: a stale pin-table sha still passed g9
doc118_pin_table: 4 failure(s)
rc=1
```

红证要点：修复前 g9 对「pin 表写错」**静默通过**（`ok g9 green`），两条负例同时证明单侧盲区。

### C3 绿证（复核基线 HEAD）

```console
$ bash test/gates/doc118_pin_table.sh; echo rc=$?
ok   pin table spec-version 1.18.0 == block header
ok   pin table spec-sha256 matches block header
ok   g9 green
ok   a stale pin-table version turns g9 red
ok   a stale pin-table sha turns g9 red
doc118_pin_table: OK
rc=0
$ bash tools/check.sh g9
g9: OK (spec 1.18.0, sha256 27a6456db1b1…, in-repo full copy)
rc=0
```

### C4 逐条对照（处置建议三条）

| # | 处置建议 | 证据 | 判定 |
| --- | --- | --- | --- |
| 1 | 核对哪一侧权威，同步 pin 表 | `AGENTS.md` pin 表 `spec-version 1.18.0` / `spec-sha256 27a6456d…`，与块头、`docs/spec/ai-coding-workflow.md` 实算 sha 三者一致（C3 两条 `ok`） | 满足 |
| 2 | 给 g9 补「pin 表与生成块头一致」断言，消除单侧盲区 | `tools/gates/spec_pin.py` +17 行（`git show --stat 067a9fe97`）；C2 两条 `still passed` → C3 两条 `turns g9 red` 为同一负例的修前/修后对照，证明**双向都能红** | 满足 |
| 3 | 处置结果回填处置段 | 本卡「处置（DEV，2026-12-16）」段已含红/绿证与单侧盲区消除说明 | 满足 |

### C5 结论

三条处置建议逐条满足，且单侧盲区是否真的消除由**修前红、修后红**的同一负例对照证明
（不是只看绿）。`g9` 与 `g0` 在复核基线均绿；`g6` 台账绿（519 issues）。

无遗留工程项：剩余动作只有 §5.4 的状态字——DEV 的 `fixed` 主张在处置段，`verified`
由 REV 写。

## 签收（REV，2026-12-16）

- 签收：REV（`review-p42` 席位，D-20③ planning 线径行；独立复跑 C2–C3，红证取自
  `b73a7e327` 归档而非当前工作树）
- 处置：`open` → `verified`
