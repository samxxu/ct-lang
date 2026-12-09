# TEST-33 · FR-09 能力/诊断码覆盖矩阵

| 项 | 值 |
| --- | --- |
| 模块 | testing（覆盖矩阵/夹具；不改产品行为） |
| 定性 | 测试覆盖缺口：FR-09 的矩阵与检查工具缺失 |
| 严重度 | P2 |
| 锚点 | `v1.6.0`，2026-12-10 |
| 状态 | **open** |
| 窗口 | **2026-12-15 ～ 12-19**（THREAD-1 T1 之后） |
| 来源 | [TEST-28](test28-full-review-gates-conformance-goldens.md) FR-09 |
| 计划 | [FR-09 覆盖矩阵](../../docs/planning/fr09-coverage-matrix.md) |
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
