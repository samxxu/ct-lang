# S0 冻结记录（2026-12-12）

## 1 基线

| 项 | 值 |
| --- | --- |
| HEAD | `9054fc3ad7d83e8bce9c98961831093140b2fdbb` |
| type-spec sha256 | `2aa8a31e187163c49b58811e3768d4a7ca934d9e5dc3cbacd852688bda9f32c7` |
| type-spec | 555 行，21 列 |
| 真实类型 | 517（38 排除：34 deleted + 4 phantom） |
| 工作树 | 仅 S0 文档/工具/issue 变更；未改 selfhost |

## 2 已跑命令

```text
python3 tools/type_cap_report.py --check
  FAIL (5 violations, 71 pinned types): ct_AmalgamTrim / Parser / LowerSession / PkgInstall / ct_OwnDecl

python3 tools/check-oo-view.py --report
  const_views=0 mutable_views=0 legacy_accessors=6 view_writes=141 host_writes=84 view_method_calls=0

python3 tools/check-naming.py --check
  OK ct_lower=48 ct_upper=337 ct_unique=323 target_non_pascal=0 target_ct=0

python3 tools/check-oo-ddr.py --report
  covered=0 excluded=38 missing_ddr=517 owner_dash=335 c_name_dash=7

python3 test/docs/check-docs.py
  OK

python3 tools/check-battle.py oo-refactor-1
  PASS (0 errors, 0 warnings)
```

## 3 未完成

- `bash selfhost/check-ast.sh` 在临时运行中停在 p88/helpers，未产出最终 summary；
- 因此 S0-01 不能标记完成，S0-08 不能签；
- S0.5 不得整体启动；只允许 S0.5-03 DDR checker 先行。

## 4 说明

- view 的 141/84 是 S1 前预期红，不是失败；
- naming 的 48/337/323 是 385 次出现/323 唯一类型的实测口径；
- 5 条 type-cap 红见 [oo-pre-reds.md](oo-pre-reds.md)。
