# FR-09 覆盖矩阵（TEST-28 / TEST-33）

| 项 | 值 |
| --- | --- |
| 状态 | **DEV 已交付（2026-12-10，基线 `233f08c22` / v1.6.0），待 REV 复核** |
| 依据 | [TEST-28](../../issues/testing/test28-full-review-gates-conformance-goldens.md) FR-09 · [TEST-33](../../issues/testing/test33-fr09-coverage-matrix.md) |
| 源清单 | [capabilities.tsv](../capabilities.tsv)（20 项 implemented）· [diagnostics/codes.md](../diagnostics/codes.md)（65 行 = 63 active + 1 retired + 1 dead）· [feature-examples-matrix](feature-examples-matrix.md) |
| 生成物 | [test/planning/fr09-coverage.tsv](../../test/planning/fr09-coverage.tsv)（83 行 = 20 能力 + 63 active 码）· [tools/fr09_matrix.py](../../tools/fr09_matrix.py) |
| 目标 | 每个 implemented 能力 ≥1 positive golden；每个 active 诊断码 ≥1 negative 夹具（code + 位置） |

## 1 为什么不是 365

365 是负例夹具数量，不是覆盖面。一个诊断码可能由多个夹具覆盖；一个能力可能只需 1–2 个 positive golden。
**验收单位是“能力/诊断码行”，不是夹具数。**

## 2 矩阵列

`test/planning/fr09-coverage.tsv`（生成物）固定六列：

| 列 | 含义 |
| --- | --- |
| `kind` | `capability` / `diagnostic` |
| `id` | capability id 或诊断码 |
| `source` | spec 节号（能力）或 `docs/diagnostics/codes.md:<行>`（诊断码） |
| `fixture` | positive golden 或 negative 夹具路径 |
| `assertion` | `golden` / `code+pos` / `code+pos+text` |
| `status` | `covered` / `exception` / `missing` |

- `golden`：`test/cases/*.ct` 的静态 golden（`test/goldens/ast/*.c`），或探针目录的
  `prog.expected.out`，或已接入 `selfhost/check-ast.sh` 且自带 golden/expected 比较的探针脚本；
- `code+pos`：负例运行断言 `[E-...]` / `[W-...]` **且**带 `file:line:col`（或 `ct check` 的带列形态）；
- `code+pos+text`：在 `code+pos` 之上用 `grep -Fq` 钉关键文案。

## 3 完成规则

1. `capabilities.tsv` 中每个 `implemented` 能力恰好一行 `covered`（`planned` 为 `exception`）；
2. `codes.md` 中每个 active 码恰好一行 `covered`，断言至少包含 `[E-...]`/`[W-...]` 与位置；
3. 关键错误文案继续 `grep -Fq`（`assertion=code+pos+text`），其余只断言 code+pos；
4. `exception` 只允许：
   - 诊断码已 `retired`（retired 码默认不占矩阵行，`codes.md` 保留行与编号；如列入矩阵则记 `exception`）；
   - 能力是 `planned`；
   - 内部 `E-IR-*` 码无用户语法入口但有单元夹具（本仓 10 个 IR 码均有负例，按 `covered` 计）；
5. 不允许空白行、`missing` 留到收口、或用“夹具很多”代替矩阵完整；
6. 不计入 active 集合的两类：
   - `retired`：`E-LOWER-002`（保留行，无产出路径）；
   - `dead`：`W-LANG-001`（LANG-24 Stage B 起 `box<T>` 是硬错误，弃用警告无产出路径）。
     dead 不占矩阵行，但 `tools/fr09_matrix.py` 必须在摘要打印 `dead=N`，且 dead 项必须仍在
     `codes.md`、不得同时是 retired；置 retired 需要重新生成冻结 seed（D-022），属发布动作，
     不在测试批做。
   当前 65 行注册表 − 1 retired − 1 dead = **63 active**。

## 4 生成与检查

```console
$ python3 tools/fr09_matrix.py --check     # 结构与每行可解析；missing 仅告警
$ python3 tools/fr09_matrix.py --strict    # 收口：全部 implemented / active 必须 covered
$ python3 tools/fr09_matrix.py --write     # 由 capabilities.tsv / codes.md 重新生成 TSV
$ python3 tools/fr09_matrix.py --selftest  # 空白 fixture / 不存在 fixture / 非法 exception 等负例
```

- `--check` / `--strict` 解析 `capabilities.tsv`、`codes.md`、`test/goldens/ast`、
  `test/ast/errors/diag-codes.tsv`、`test/ast/test28_diag_codes.sh` 与各探针脚本；
- 每行必须有 fixture 或合法 exception；摘要末段 `tc=N` 是“夹具/断言解析不到的 covered 行数”，
  收口必须 `tc=0`；
- `test/goldens/ast` 增加 case、negative 夹具增加或诊断码新增时，同一提交用 `--write` 重生成；
- `test/planning/fr09-coverage.tsv` 是生成物，不手改。

## 5 目标

| 项 | 当前（2026-12-10） | 收口目标 |
| --- | ---: | --- |
| positive golden | 33 个 `test/cases` 静态 golden | 覆盖全部 20 个 implemented 能力（20/20） |
| active 诊断码 | 63（65 行 − 1 retired − 1 dead） | 每码至少 1 个负例断言（63/63） |
| 矩阵行 | 83 | 20 + 63，无 missing、tc=0；dead 见摘要 |
| 365 裸负例 | 365/365 已钉码（26 个具体码） | 不要求全量逐字断言文案 |

## 6 不做什么

- 不为凑数给每个 `test/ast` 目录加 golden；
- 不要求 365 个负例都逐字断言文案；
- 不把 `planned` 能力算成覆盖缺口；
- 不生成“有行无夹具”的矩阵；
- 不改产品行为、不 bump 版本、不打 tag。
