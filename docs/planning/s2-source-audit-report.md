# SOURCE-AUDIT S2 H 规则实现报告

- 日期：2026-12-20
- 状态：**H2/H3/H4/H5/H7 扫描器与 baseline 已交付；首轮 REV 缺口已修正，REV 复核通过（2026-12-20，见[追加复核报告](../reviews/2026-12-20-source-audit-s2-rev2.md)）**；S5 的 G1 接线已交付并在修复后复核通过（[S5 复核报告](../reviews/2026-12-20-source-audit-s5-rev.md)）
- 依据：D-074/D-075/D-076、`docs/planning/feature-audit-rules.md`

## 交付

- `tools/gates/source_audit.py`：读取 `ct-audit/v1` facts，扫描 H 规则；
  - H2 空壳 struct（字段仅 `unused`，或无字段且无方法；`ct-audit: opaque` / `allow H2` 例外）；
  - H3 可变文件作用域全局（`generated/abi/entry` 路径与 `allow H3` 例外）；
  - H4 同函数内分配 + `free` 的同一局部变量（用 call 节点定位 + 语句文本匹配；`allocator/ffi/generated/test` 例外）；
  - H5 新 `goto`（解析 `ct-free:` 类别，`state_machine/generated` 例外）；
  - H7 新 `ct-free: pure|factory` 标签；
  - H1/H6 明确留给 type_level / c-boundary，不重复实现；
  - `--facts` / `--diff <base>` / `--baseline` / `--write-baseline` / `--selftest`；
- baseline `tools/gates/source-audit-baseline.tsv`：571 findings、174 行（含表头；173 条数据行，按 path+rule 计数，D-071）；
- 测试 `test/audit/source_audit.sh` 10/10：selftest 正负例、H 规则检出、clean、diff 过滤、缺失输入拒绝、H4 同变量/ffi 例外、H2/H3 例外、H5 类别解析；
- 性能：`source_audit.py --facts` 约 0.30s（REV 复核实测，满足 D-074 <1s）。

## 边界

- S2 交付时尚未接入 `tools/check.sh g1`；S5（`089d80057` + `2c4f153d5`）已接入，详见 [S5 复核报告](../reviews/2026-12-20-source-audit-s5-rev.md)。
- 基线只允许下降；抬高需 decision/用户签字；S5 接线时已加机械保护（`--write-baseline` 拒绝任何抬高，`2c4f153d5`）。
- 覆盖边界：`g1-source-audit` 的硬阻断在 `check-all` gate 8（`check-ast`）执行；CI governance job 的 G1 无 `CT_AST`/`CT_AUDIT_FACTS`，不覆盖该检查（显式缺口）。
