# SOURCE-AUDIT S6 · F-44 字段可见性夹具报告

- 日期：2026-12-20
- 状态：**REV 复核通过（2026-12-20，见[复核报告](../reviews/2026-12-20-source-audit-s6-rev.md)）**
- 依据：D-075 S6；`test/planning/feature-audit-coverage.tsv` F-44 行

## 夹具与执行

| 判据 | 夹具 | 命令与结果 |
| --- | --- | --- |
| 字段可见性正例（`pub struct` 混合 `pub`/私有字段、opaque 布局、按值拒绝） | `test/ast/p73_export.sh` | `bash test/ast/p73_export.sh <ct-ast>` → `OK p73/export` |
| 字段可见性负例（不透明布局/私有字段的导出边界） | `test/ast/lang51_export_layout.sh` | `bash test/ast/lang51_export_layout.sh <ct-ast>` → `lang51: 49 passed, 0 failure(s)` |
| S1 facts 的 F-44 关联 | `test/audit/ct_audit.sh` | `Field.type.ct: 7 fields, private, F-44 linked`；S1 全量字段 visibility 检查包含 `pub`/`private` |

## 结论

- F-44 的既有正/负夹具均可在当前编译器上运行通过；
- S6 不新增编译器行为，复用 p73/lang51 与 S1 audit facts；
- 待 REV 复核后把 `feature-audit-rollout.md` 的 S6 标记为完成。
