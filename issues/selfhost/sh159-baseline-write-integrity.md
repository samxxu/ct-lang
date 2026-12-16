# SH-159 · free_fn/type_level baseline 写入完整性

| 项 | 值 |
| --- | --- |
| 模块 | tools/gates |
| 严重度 | **High** |
| 状态 | **open** |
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
