# CI-20 · CI 未运行 g1/g2/g4/g5/g6/g7/g9

| 项 | 值 |
| --- | --- |
| 模块 | CI / governance |
| 严重度 | **High** |
| 状态 | **verified** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 来源 | [门禁审计](../../docs/reviews/2026-12-11-antigravity-gate-audit-evaluation.md) S-3 |

## 现象

- `selfhost/check-all.sh` 只跑 `g0`/`g8` 治理检查；
- `.github/workflows/ci.yml` 只跑 `g0`/`g8` 和部分 selftest；
- `g1`（`free_fn_check`/`type_level_check`）、`g2`、`g4`、`g5`、`g6`、`g7`、`g9` 不在主 CI；
- PR 可新增无限未标自由函数/自由实例/secret 仍绿。

## 修复

- 在 CI 中显式运行 `tools/check.sh g1`、`g7`；
- 评估 `g2`/`g4`/`g5`/`g6`/`g9` 的 CI 接入；
- 加前置检查 Python >= 3.7；
- 不允许缺脚本时 skip。

## 验收

- CI 日志显示每个 gate 的退出码；
- 注入一个未标自由函数/secret，CI 红；
- 正常提交全绿；
- 文档更新 gate 列表。

## 处置（DEV，2026-12-12）

`fixed` 主张；状态字段按 5.4 留给 REV。

- 红证：`2924c1d34`（父 `f98b96f29`）。`git archive f98b96f29` 展开后跑新增
  夹具：`sh test/gates/ci20_gate_coverage_test.sh` → `ubuntu-gcc` 与
  `macos-clang` 都不调用 `tools/ci-gates.sh g1 g2 g4 g5 g6 g7 g9` 与
  `tools/ci-preflight.sh`，两脚本缺失，exit 1；`sh test/gates/g7_lock_test.sh`
  → 篡改 `bootstrap/MANIFEST.sha256` 后 g7 只在 check-warnings 间接失败
  （`G7 failed without judging the seed lock`），exit 1。
- 实现：`8c9024fae`。两个主 job 在 checkout 后先跑 `tools/ci-preflight.sh`
  （Python >= 3.7，`python3`/`git`/`tar` 与 20 个门禁脚本/账本/规范副本齐全，
  缺一命名并 exit 1）再跑 `tools/ci-gates.sh g1 g2 g4 g5 g6 g7 g9`（逐门
  `tools/check.sh`，打印 `gate <g>: exit <n>`，任一非 0 整体失败；不设
  `continue-on-error`）。`tools/check.sh g7` 增 seed 锁判据
  （`bootstrap/MANIFEST.sha256` 逐文件匹配 `bootstrap/ct-ast`，
  `seed_verify` fail-closed，编译前报 `seed lock`）。负例：
  `test/gates/ci20_gate_coverage_test.sh`、`test/gates/g7_lock_test.sh`。
- 绿证（实现提交工作树）：
  - `bash tools/ci-gates.sh g1 g2 g4 g5 g6 g7 g9` →
    `gate g1..g9: exit 0`、`ci-gates: OK (7/7 governance gates green)`
  - `sh test/gates/ci20_gate_coverage_test.sh` → 9 项 ok，`OK`
  - `sh test/gates/g7_lock_test.sh` → 2 项 ok，`OK`
  - `ruby -ryaml -e 'YAML.load_file(".github/workflows/ci.yml")'` → OK
  - `bash tools/check.sh g0` / `g1` / `g4` / `g6` / `g8` → 全 OK
  - `python3 test/docs/check-docs.py` → OK（v1.7.9，10 hard gates）
  - `bash selfhost/check-seed.sh` → 两轮重建逐字节，`check-seed: OK`
  - `bash selfhost/check-all.sh` → `check-all: OK (10 hard gates green)`
    （`check-ast` 1890 passed / 0 failed / 7 skipped；`p80/p81/p82` 版本探针 OK）
- 版本：CI-20 为已立案缺陷（High），按 V-4 的「被立案缺陷」例外计一次 fix，
  `CTC_VERSION 1.7.9`、CHANGELOG v1.7.9、seed 以 v1.7.9 banner 重钉、55 个
  expected banner 重钉。未 push、未打 tag（按派工指令）。
