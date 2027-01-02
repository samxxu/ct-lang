# TEST-33 · FR-09 能力/诊断码覆盖矩阵

| 项 | 值 |
| --- | --- |
| 模块 | testing（覆盖矩阵/夹具；不改产品行为） |
| 定性 | 测试覆盖缺口：FR-09 的矩阵与检查工具缺失 |
| 严重度 | P2 |
| 锚点 | `v1.6.0`，2026-12-10 |
| 状态 | **verified** |
| 窗口 | **2026-12-15 ～ 12-19**（THREAD-1 T1 之后） |
| 来源 | [TEST-28](test28-full-review-gates-conformance-goldens.md) FR-09 |
| 计划 | [FR-09 覆盖矩阵](https://github.com/samxxu/ct-governance/blob/main/docs/planning/fr09-coverage-matrix.md) |
| owner | DEV（矩阵/工具/夹具）；REV（覆盖复核） |

## 1 现象

- `test/planning/fr09-coverage.tsv` 不存在；
- `tools/fr09_matrix.py` 不存在；
- `TEST-28` 顶部状态与正文“FR-09/19 未完成”不一致；
- 20 个 implemented 能力、63 个 active 诊断码没有逐行覆盖清单。

## 2 目标

1. 生成 `test/planning/fr09-coverage.tsv`：
   - `kind` / `id` / `source` / `fixture` / `assertion` / `status`；
2. 实现 `tools/fr09_matrix.py --check`：
   - 解析 `capabilities.tsv`、`codes.md`、goldens、负例；
   - 每行必须有 fixture 或合法 exception；
   - `--strict` 在收口时硬红；
3. 每个 implemented 能力至少 1 条 `covered`；
4. 每个 active 诊断码至少 1 条 `covered`，断言含 code+pos；
5. 修正 TEST-28 状态/说明。

## 3 验收

```sh
python3 tools/fr09_matrix.py --check
# 期望：rc=0；无 missing（合法 exception 除外）

python3 tools/fr09_matrix.py --strict
# 期望：rc=0；所有 implemented 能力/active 诊断码 covered
```

- `test/planning/fr09-coverage.tsv` 行数与能力/诊断码集合一致；
- 不允许空白行、`missing` 遗留、用“夹具很多”代替矩阵完整；
- `TEST-28` 不再声称 FR-09 已 verified；
- 不改产品行为、不 bump、不占 phase。

## 4 不做什么

- 不要求 365 个裸负例都逐字断言文案；
- 不给每个 `test/ast` 目录加 golden；
- 不把 `planned` 能力算成缺口；
- 不新增语言特性。

## 5 DEV 处置（2026-12-10，基线 `233f08c22` / v1.6.0）

> front-matter/表格 `status` 保持 `open`，交 REV 复核；未 push、未 bump、未打 tag。
> 本节只写 DEV 主张与可复跑证据；`verified` 由 REV 独立复现后写。

### 5.1 交付物

| 交付 | 路径 | 说明 |
| --- | --- | --- |
| 覆盖矩阵 | `test/planning/fr09-coverage.tsv` | 83 行 = 20 implemented 能力 + 63 active 诊断码；生成物 |
| 检查工具 | `tools/fr09_matrix.py` | `--check` / `--strict` / `--write` / `--selftest`；解析 capabilities、codes.md、goldens、负例 |
| 计划口径 | `docs/planning/fr09-coverage-matrix.md` | 更新为 65 行注册表 = 63 active + 1 retired + 1 dead；写明生成/检查口径 |
| TEST-28 状态 | `issues/testing/test28-full-review-gates-conformance-goldens.md` | 表格 `status` 只写状态词 `deferred`（G6 合法）；正文补 2026-12-10 口径，不再把 FR-09 算作本卡已验证 |
| 负例断言 | `test/ast/p_lang25.sh`、`p_sec19a.sh`、`p82_cycle.sh` 等 | 补 `E-PARSE-011/019`、`W-MEM-005` 的 code 断言；把关键脚本收紧到 code+position |

### 5.2 矩阵统计

```console
$ python3 tools/fr09_matrix.py --check
fr09-matrix: rows=83 caps=20/20 diags=63/63 exceptions=0 retired=1 dead=1 missing=0 tc=0 goldens=33 mode=check
$ python3 tools/fr09_matrix.py --strict
fr09-matrix: rows=83 caps=20/20 diags=63/63 exceptions=0 retired=1 dead=1 missing=0 tc=0 goldens=33 mode=strict
$ python3 tools/fr09_matrix.py --selftest
fr09-selftest: ok: blank fixture cell is red
fr09-selftest: ok: nonexistent fixture is red
fr09-selftest: ok: exception on an active diagnostic is red
fr09-selftest: ok: dropping an implemented capability is red
fr09-selftest: ok: extra unknown row is red
```

- `rows=83`、`caps=20/20`、`diags=63/63`、`missing=0`、`tc=0`；
- 65 行注册表 − `E-LOWER-002`（retired）− `W-LANG-001`（dead，无产出路径）= **63 active**；
  两者都不占矩阵行，但工具摘要必须打印 `retired=1 dead=1`，且 `codes.md` 保留行与编号；
- 9 个能力用 `test/cases` 静态 golden，其余用探针目录的 `prog.expected.out` 或
  已接入 `check-ast` 的探针脚本；每个诊断码都有负例夹具 + code+pos（关键码加文案）。

### 5.3 覆盖修正（本批发现并修掉）

| 项 | 发现 | 处置 |
| --- | --- | --- |
| `E-PARSE-011` | `codes.md` 指向 `test/modules/autodrop_layout`，但该 fixture 只做模块行为、不断言码 | `p_lang25.sh` 增加 `--diag-codes` 断言（fixture 复用 autodrop_layout，code+pos） |
| `E-PARSE-019` | `codes.md` 写 `p_sec19a.sh`，实际没有“字面量到 EOF 未闭合”夹具 | `p_sec19a.sh` 增加无结尾引号/换行的负例，断言 `E-PARSE-019` + 位置 |
| `W-MEM-005` | `p82_cycle.sh` 只断言文案，不检查码 | compile 加 `--diag-codes` 断言码；`ct check` 通道断言 code+pos |
| `W-NAME-002` / `W-MEM-007` | 编译模式沿用 `file:line:`（默认文本冻结）；`ct check` 有列 | 矩阵用 `ct check` 通道断言 code+pos，不改默认文本 |
| `E-DRIVER-002/003/004` | 驱动级错误无源码位置（LANG-25 §2） | 矩阵记 `code+pos`，位置锚点为驱动 `ctc:` 行；`E-DRIVER-001` 有位置 |
| `W-LANG-001` | LANG-24 Stage B 起 `box<T>` 是硬错误，弃用警告无产出路径 | 矩阵按 **dead** 排除（工具打印 `dead=1`），`codes.md` 语义格注明不可达；**不删源码**——`check-seed` 要求源码与冻结 seed 逐字节一致，置 `retired` 需重新生成 seed（D-022 发布动作），不由测试批做 |

`W-LANG-001` 的处置不是“为了让 strict 变绿而删码”：该码自 Stage B 起不可达，
`test/ast/p81_box.sh` 现在断言的是硬错误 `E-PARSE-999`。它本应 retired，但 retired
要求源码不再引用该码，而删 `DiagRegistry` 的一行会破坏 `check-seed` 的源码/seed
逐字节一致；因此本批把它登记为 dead 并在工具摘要里显式计数，retired 化随下一次
seed 再生（发布）完成。

### 5.4 门禁（本批实跑）

| 门禁 | 命令 | 结果 |
| --- | --- | --- |
| 覆盖矩阵 | `python3 tools/fr09_matrix.py --check` / `--strict` / `--selftest` | 见 §5.2，全部 rc=0 |
| 负例码表 | `sh test/ast/test28_diag_codes.sh <ct-ast>` | `365/365 pinned, 26 specifically coded (require_all=1, unpinned=0)` |
| IR 校验 | `sh test/ir/run.sh <ct-ast>` | `ir: OK (95 corpus byte-identical, 4 TIR negatives, 6 LIR negatives, 9 LIR fixtures, 2 module builds, selfhost=1, 17 checks)` |
| docs | `python3 test/docs/check-docs.py` | `check-docs: OK (... v1.6.0, 10 hard gates, ... 65 diagnostic code(s) ...)` |
| check-all | `bash selfhost/check-all.sh` | 见 §5.5 |
| g0 / g4 / g6 / g8 | `bash tools/check.sh g0` 等 | 全部 OK，见 §5.5 |
| g1 | `bash tools/check.sh g1` | **红：基线 `233f08c22` 遗留**（THREAD-1 T3-C1 的 6 个未标注自由函数）；修它需改 `selfhost/**`，会让 `check-seed` 红，本批不修，见 §5.5 |

### 5.5 门禁原始输出

```console
$ bash tools/check.sh g0
g0: OK (block 1.18.0, session-map present)
$ bash tools/check.sh g1
g1: OK (phase IDs all v<M>-PH-<n>, window W2; 80 card(s), 80 ledger row(s))
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
selfhost/ct-ast/emit/EmitWriters.h.ct:4016: free function 'em_cast_operand_primary'; add `ct-free: <category> -- <reason>` or make it a method
... (em_cast_write / em_postfix_base / ct_lir_try_body / lw_pw_params / ct_lir_emit)
free_fn_check: FAIL (6 violation(s), 1431 legacy free function(s))
（g1 exit 1）
$ bash tools/check.sh g4
check-docs: OK (... 65 diagnostic code(s) ...)
matrix: OK (every feature row has example/test/doc/status)
$ bash tools/check.sh g6
g6: OK (435 issues; open=1 verified=414 rejected=15 deferred=2 superseded=3)
$ bash tools/check.sh g8
g8: OK (PN-2 version coherence; 9 legacy offsets)
$ bash selfhost/check-all.sh
check-all: OK (10 hard gates green)
```

说明：`g1` 在基线 `233f08c22` 上已经是红的——`EmitWriters.h.ct` / `LirPrint.h.ct` 有 6 个
THREAD-1 T3-C1 新增的未标注自由函数，另有 2 个 `struct Emitter *` 自由实例伪装（type-level）。
修它需要改 `selfhost/**`：加 `ct-free:` 注释或把函数收进 `impl`，但这会让 `check-seed`
（gate 13）红——冻结 seed 与源码必须逐字节一致，seed 只能在发布时由 `gen-seed.sh` 再生。
因此本批**不修 g1**，把它作为基线遗留如实报告；FR-09 的矩阵/工具/断言不依赖 g1。

### 5.6 不改什么

- 不改产品行为、不改默认诊断文本、不 bump 版本、不打 tag、不 push；
- 不改 365 个裸负例的既有 pin；新增断言只加在已有探针里；
- 不给每个 `test/ast` 目录加 golden；不把 planned 能力算缺口。
