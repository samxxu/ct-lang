# REF-3c O7.0 启动卡

| 项 | 值 |
| --- | --- |
| 状态 | **已启动（2026-12-10）** |
| 批次 | `REF-3c O7.0`（前置，不缩 baseline） |
| Owner | DEV（实现）；ARCH（口径）；REV（复核）；REQ（验收） |
| 基线 | `3e489ec74`；`v1.7.0` 之后 |
| 窗口 | 2026-12-10 ～ 12-17（提前启动；原 12-11） |
| 约束 | **不改 `selfhost/**`**；只改 `tools/**` 与 `test/ref1/check_type_caps.py` |
| 依据 | [REF-3c 计划](ref3c-free-function-closeout.md) §2.4 · [D-067](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-067.md) |

## 1 启动快照

```text
free_fn_check: 98 units, 1425 legacy, 72 tagged
type_level_check: 79 behaviour types, 0 pinned, 0 new
```

两个关键产物当前不存在：

```text
tools/type_cap_report.py
tools/gates/type-cap-baseline.tsv
```

## 2 交付

1. `tools/type_cap_report.py`：
   - 字段来自 `module_check.collect_types`；
   - 方法计数来自 `p85_inventory` 的 `kind == "method"`；
   - 输出 Markdown/TSV。
2. `tools/gates/type-cap-baseline.tsv`：
   - 只降不升；
   - 覆盖 22 条 `--limits` 与 31 个既有超限类型；
   - 新 `row` 不带方法。
3. `test/ref1/check_type_caps.py` / `run.sh` 改消费新报告。
4. B1–B4、B6–B12 的 9 项裁定落点说明；B5 只记录 `Symbols` 方法化方向，不在 O7.0 改源码。
5. A9/A2 口径定稿：`ParseSupport 84`、`Stmt 15>12` 等按真实方法面判/记。

## 3 验收

```sh
python3 tools/type_cap_report.py --check
python3 test/ref1/check_type_caps.py
python3 tools/gates/free_fn_check.py --root . --baseline tools/gates/ct-free-baseline.tsv
python3 tools/gates/type_level_check.py --root . --baseline tools/gates/type-level-baseline.tsv
```

- 新报告可复跑；
- baseline only-down；
- `free_fn_check` 仍 1425（O7.0 不缩）；
- `type_level_check` 仍 79/0/0；
- 不改 `selfhost/**` 源码。

## 4 停止条件

- O7.0 未绿，O7.1 不开工；
- 工具口径改不动时，先报告 A9/A2 缺口，不硬改 baseline；
- 不允许把 O7.0 扩大成 O7.1 的 unit 改造；
- 不改 C ABI/诊断/用户语法。

## 5 下一步

O7.0 收口后，O7.1 窗口 2026-12-25 ～ 2027-01-05；O7.6 的 LANG-61 前置已满足。
