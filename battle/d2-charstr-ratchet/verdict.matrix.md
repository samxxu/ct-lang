# battle/d2-charstr-ratchet 判决矩阵草稿（EDITOR 逐条填）

> 由 `tools/battle.sh verdict` 生成，不是判决。裁判只对「判据 × 证据」做二元判定（§7.9）。

| 判据 | 内容 | 通过方式 | 证据（V-id） | 判定（成立/不成立/无法判定） |
| --- | --- | --- | --- | --- |
| J-1 | 两种形参在 `AmalgamWriter` 上的实际计数增量 | `python3 tools/gates/charstr_ratchet_check.py . --report`、`bash tools/check.sh libc-ratchet` | | |
| J-2 | 两种做法的 D2 收益是否相同 | `sh test/gates/d2_build_realloc.sh`（build realloc 目标 7） | | |
| J-3 | 登记例外是否已有先例与格式 | `tools/gates/libc-ratchet-baseline.tsv` 的手工 pin 行 + 卡面记录 | | |
| J-4 | 对 seed / p88 / type_cap 的影响 | `gen-seed`、`test/ast/p88_metrics.sh`、`type_cap_report.py` | | |

## 附加检查

- H-1/H-2、E1–E5、轮次：见 `python3 tools/check-battle.py d2-charstr-ratchet`。
- 判决写入 `verdict.md`，ADR 写入 `docs/decisions/D-<n>.md`；未决按 §7.10 记 open-question。
