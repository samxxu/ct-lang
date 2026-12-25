# battle/symrows-private-helper 判决矩阵草稿（EDITOR 逐条填）

> 由 `tools/battle.sh verdict` 生成，不是判决。裁判只对「判据 × 证据」做二元判定（§7.9）。

| 判据 | 内容 | 通过方式 | 证据（V-id） | 判定（成立/不成立/无法判定） |
| --- | --- | --- | --- | --- |
| J-1 | 上述四种 helper 写法是否**确实**都被拒绝（不是本席用法错误） | 四种最小复现各自的编译器错误原文（E1） | | |
| J-2 | 若走 P1，`symbols` 域 `realloc` 能降到多少、改动面多大 | `test/gates/d2_symbols_realloc.sh` 的口径 + 改动文件数 | | |
| J-3 | 若走 P2 记例外，D2 的「直调归零」在 `Symbols` 如何被追踪（棘轮/登记格式） | SH-194 棘轮基线 + 卡面登记行 | | |
| J-4 | 两种方案对 `Symbols.h` 外部函数（19/cap 10，D-052 只降不升）的影响 | `module_check --externals --leaves Symbols` | | |
| J-5 | 语言侧缺口是否应单独立 LANG 卡（「companion 方法可单元私有」） | 需要在 §4/§6 trait 章节与 `Parser.h.ct` 里改什么，能否用现有语法近似 | | |

## 附加检查

- H-1/H-2、E1–E5、轮次：见 `python3 tools/check-battle.py symrows-private-helper`。
- 判决写入 `verdict.md`，ADR 写入 `docs/decisions/D-<n>.md`；未决按 §7.10 记 open-question。
