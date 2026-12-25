# battle/d045-symbols-vec 判决矩阵草稿（EDITOR 逐条填）

> 由 `tools/battle.sh verdict` 生成，不是判决。裁判只对「判据 × 证据」做二元判定（§7.9）。

| 判据 | 内容 | 通过方式 | 证据（V-id） | 判定（成立/不成立/无法判定） |
| --- | --- | --- | --- | --- |
| J-1 | `Symbols.h` 当前外部函数数，与六张表改 `Vec<T>` 后的增量是否可测 | `python3 tools/module_check.py --externals --leaves Symbols`；`grep -c "ct_Vec_symbols__" bootstrap/ct-ast/Symbols.h` | | |
| J-2 | D-045 的约束是否仍在生效（是否已被废止/superseded） | 查 `docs/decisions/D-045.md` 的 status 行与 `docs/planning/ref1-workstream.md` 的登记例外 | | |
| J-3 | `Symbols` 是否被 `module_check --externals` 当作不透明叶子门禁的一部分（即改回去会不会打红现有门禁） | 跑 `module_check --externals --leaves Lexer,Arena,Symbols` 看退出码与 baseline | | |
| J-4 | 若改 `Vec<T>`，seed / p88 / dogfood 三类账是否能同时解释并重 pin | `gen-seed`（`Symbols.h` 行数）、`test/ast/p88_metrics.sh`、`dogfood_metrics --check` 的 diff | | |
| J-5 | 若保持裸行块，D2「`realloc` 直调归零」在此单元的替代口径是什么 | 给出可在夹具里复跑的命令口径（例：`SymRows::rows_ensure` 1 处 + 6 个 backing 表各 1 处封装） | | |

## 附加检查

- H-1/H-2、E1–E5、轮次：见 `python3 tools/check-battle.py d045-symbols-vec`。
- 判决写入 `verdict.md`，ADR 写入 `docs/decisions/D-<n>.md`；未决按 §7.10 记 open-question。
