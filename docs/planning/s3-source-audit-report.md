# SOURCE-AUDIT S3 W 规则实现报告

- 日期：2026-12-20
- 状态：**W1–W6 全部实现，REV 复核通过（2026-12-20，见[复核报告](../reviews/2026-12-20-source-audit-s3-rev.md)）**；S5 G1 接线已交付并在修复后复核通过（2026-12-20，[S5 复核报告](../reviews/2026-12-20-source-audit-s5-rev.md)）
- 依据：D-074/D-075/D-076、battle/s3-w-facts-gap/verdict.md

## 交付

- `tools/gates/source_audit.py --warn`：对 `ct-audit/v1` facts 输出 W 警告（exit 0，不阻断）：
  - W1 ADT tag + switch/if；
  - W2 void* + 函数指针；
  - W3 int 错误码重复 if/return（当前 facts 的保守启发式）；
  - W4 char* + 长度字段/参数；
  - W5 for 循环内下标访问；
  - W6 `&&` + `->` 判空链。
- `tools/audit_node_fields.py` 增加 additive selected-node 字段：
  - `switch.discriminant`；`if/while.condition`；`for.header`（来自节点行的语句文本）；
  - 既有字段语义不变，规则仍只读 facts/JSON；不新增 parser。
- 夹具 `test/audit/source_audit.sh` 14/14：W1–W6 正/负例、H4 同变量/例外、H2/H3 例外、H5 category、report、diff、selftest。
- 全树当前 `--warn` 计数（仅报告）：3842 findings（W3 1456、W5 1271、W6 935、W4 167、W2 10、W1 3）。
- 性能：facts 读取/扫描 < 1s（沿用 S2 实测，warn 路径无额外编译）。

## 边界 / 未做

- W1/W3/W5/W6 仍是保守启发式（W1 依赖 tag 字段名、W3 依赖 int 返回 + 多 if/return、W5 依赖 for span + subscript、W6 依赖 `&&`+`->` 文本）；W 规则只告警，不阻断，后续可按 D-072 采样评估误报；
- S3 交付时未接入 G1；S5 已接入（warn 仍只报告、不阻断，由 `source_audit_gate.py` 最后一步执行）；未新增 baseline；warn 计数仅供趋势。
- schema_version 仍为 1；新增 selected-node fields 是 additive；如 REV 要求 schema minor 数值升级，再单独处理。
