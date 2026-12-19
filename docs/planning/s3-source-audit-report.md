# SOURCE-AUDIT S3 W 规则实现报告（进行中）

- 日期：2026-12-20
- 状态：**W2/W4 已实现，待 REV；W1/W3/W5/W6 待 baseline additive facts 扩展**（battle/s3-w-facts-gap 已裁）
- 依据：D-074/D-075/D-076、battle/s3-w-facts-gap/verdict.md

## 已实现

- `tools/gates/source_audit.py --warn`：对 `ct-audit/v1` facts 输出 W 警告（exit 0，不阻断）。
  - W2：同一 struct/function 同时含 `void *` 与函数指针（trait/generic 提示）；
  - W4：同一 struct/function 同时含 `char *` 与长度命名整数字段/参数（String/Str 提示）。
- 夹具：`test/audit/source_audit.sh` 当前 12/12，含 W2/W4 正例与 lone void*/char* 负例。
- 全树当前 `--warn`：177 条 W2/W4（仅报告，不阻断）。

## 待办（battle 裁定）

- W1（ADT tag + switch/if）、W3（手写错误码）、W5（手写下标循环）、W6（手写判空链）需要 selected node 的条件/判别式/循环事实；当前 fields 为 0；
- 按 battle 允许 additive/schema-minor 扩展 facts 后实施，并补 S1 回归和正/负例；
- S3 尚未进入 G1 接线（S5）。
