# SH-159 · free_fn/type_level baseline 写入完整性

| 项 | 值 |
| --- | --- |
| 模块 | tools/gates |
| 严重度 | **High** |
| 状态 | **verified** |
> **状态更新（2026-12-22 planning 线径行，账实核查）**：验收项逐条对应提交 975114e4c、4c400bb0f；REV 复核窗签收挂账。
| 锚点 | `v1.7.0`，2026-12-11 |
| 窗口 | GATE-SEC 01-17～21（2026-12-16 D-19/D-24 同步；起点微调待 REV 裁决 5，dispatch §2） |
| 来源 | [门禁审计](../../docs/reviews/2026-12-11-antigravity-gate-audit-evaluation.md) S-4/S-5 |

## 现象

`free_fn_check.py`：

```python
if p in old and n > old[p]:
```

新 unit/重命名 unit 不在 `old`，`--write-baseline` 可直接写入新债。

`type_level_check.py`：

```python
first_pin = not old
```

baseline 为空时 `first_pin=True`，`--write-baseline` 可把新债写进去。

## 修复

- `free_fn`：`if n > old.get(p, 0)`；
- `type_level`：用文件存在性/显式 `--init-baseline`，不要用空 dict 判断首次；
- 增加负例：新 unit、空 baseline、重命名 unit；
- `--write-baseline` 只能降。

## 验收

- 新 unit 加债 → 拒绝；
- 空 baseline 加债 → 拒绝；
- 正常降债 → 成功；
- selftest 覆盖。

## 处置（DEV，2026-12-20）

- `free_fn_check --write-baseline`：新 unit/重命名 unit 的计数按 `old.get(p, 0)` 比较，任何上涨（含从无记录直接写入）都拒绝。
- `type_level_check --write-baseline`：首次 pin 改用 baseline 文件是否存在判断；存在但为空/缺行的 baseline 不再是 first pin，新债务拒绝。
- 红证：两处 selftest 新增空 baseline、重命名 unit 负例（`baseline: af6acec75`，修复前写债成功）。
- 绿灯：`free_fn_check --selftest` 7 负例/2 正例、`type_level_check --selftest` 15 夹具通过；`g1` 通过。
