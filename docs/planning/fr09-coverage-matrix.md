# FR-09 覆盖矩阵（TEST-28）

| 项 | 值 |
| --- | --- |
| 状态 | **已排期（TEST-33，2026-12-15 ～ 12-19）** |
| 依据 | [TEST-28](../../issues/testing/test28-full-review-gates-conformance-goldens.md) FR-09 |
| 源清单 | [capabilities.tsv](../capabilities.tsv)（20 项）· [diagnostics/codes.md](../diagnostics/codes.md)（当前 63 码）· [feature-examples-matrix](feature-examples-matrix.md) |
| 目标 | 每个 implemented 能力 ≥1 positive golden；每个 active 诊断码 ≥1 negative 夹具（code + 位置） |

## 1 为什么不是 365

365 是负例夹具数量，不是覆盖面。一个诊断码可能由多个夹具覆盖；一个能力可能只需 1–2 个 positive golden。
**验收单位是“能力/诊断码行”，不是夹具数。**

## 2 矩阵列

`test/planning/fr09-coverage.tsv`（生成物）至少六列：

| 列 | 含义 |
| --- | --- |
| `kind` | `capability` / `diagnostic` |
| `id` | capability id 或诊断码 |
| `source` | spec 节号 / 诊断表行 |
| `fixture` | positive case 或 negative 夹具路径 |
| `assertion` | `golden` / `code+pos` / `code+pos+text` |
| `status` | `covered` / `exception` / `missing` |

## 3 完成规则

1. `capabilities.tsv` 中每个 `implemented` 能力至少一行 `covered`；
2. `diagnostics/codes.md` 中每个 active 码至少一行 `covered`，断言至少包含 `[E-...]`/`[W-...]` 与 `file:line:col`；
3. 关键错误文案继续 `grep -Fq`（`assertion=code+pos+text`），其余只断言 code+pos；
4. `exception` 只允许：
   - 诊断码已 `retired`；
   - 能力是 `planned`；
   - 内部 `E-IR-*` 码无用户语法入口但有单元夹具；
5. 不允许空白行、`missing` 留到 v1.3.5 收口、或用“夹具很多”代替矩阵完整。

## 4 生成与检查

- `tools/fr09_matrix.py --check`：
  - 解析 `capabilities.tsv`、`codes.md`、金标目录、负例清单；
  - 每行必须有 fixture 或合法 exception；
  - `--strict` 在 v1.3.5 收口时硬红；
- `test/goldens/ast` 增加 case 后，矩阵行同批更新；
- negative 夹具增加后，矩阵行同批更新。

## 5 目标

| 项 | 当前 | v1.3.5 目标 |
| --- | ---: | ---: |
| positive golden | 25 | 覆盖全部 20 个 implemented 能力（约 40 个用例） |
| active 诊断码 | 63 | 每码至少 1 个负例断言 |
| 365 裸负例 | 部分 | 不要求全量；先覆盖 63 码与高风险交互 |

## 6 不做什么

- 不为凑数给每个 `test/ast` 目录加 golden；
- 不要求 365 个负例都逐字断言文案；
- 不把 `planned` 能力算成覆盖缺口；
- 不生成“有行无夹具”的矩阵。
