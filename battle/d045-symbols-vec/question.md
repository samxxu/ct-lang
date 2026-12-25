---
id: d045-symbols-vec
head: 0693688b0
trigger: B-5
proposer: DEV
opposition: ARCH
judge: EDITOR
forbidden: selfhost/**, lib/**, bootstrap/**
---

# battle/d045-symbols-vec — `Symbols` 的六张私有行表能否无条件从 D-045 的裸行块改回 `Vec<T>`

## 争点

SH-195 D2 要求「大表全部走 core 容器，`realloc` 直调归零」。`D-045`（2026-12-07，`9a759e0e9`）
把 `Symbols` 的六张私有 backing 表从 `Vec<T>` 改成 typed raw block（`rows/nrows/cap` + `realloc`），
理由是生成头从 202 降到 136 个外部函数——其中 66 个是 `ct_Vec_symbols__*` 私有表实例化带出的。

两个方案：

- **P1（DEV 主张）**：D2 口径优先——六张私有表直接改回 `Vec<T>`，`Symbols` 生成头接受那 66 个
  `ct_Vec_symbols__*` 重新出现（`module_check --externals --leaves Symbols` 由 19 → 约 85）。
- **P2（ARCH 反方）**：`Symbols` 是 G1 不透明化叶子，`Vec<T>` 实例化在 `Symbols.h` 里是泄漏
  （`REF-1 W2` D-045 的 66 个函数就是证据）；D2 对它应保持「裸行块」，只在 21 处调用点做薄包装，
  `realloc` 直调保留并由 SH-194 棘轮登记。

## 背景与触发

- 触发：B-5（USER 2026-12-25「不要停，继续推进；不确定的就 battle」）。
- 当前 HEAD：`0693688b0`。
- 相关 Issue：SH-195（D2 剩余 74 处 `realloc`，其中 `Symbols` 15 处）、SH-194（libc 棘轮）、
  REF-1 W2 / D-045、`docs/planning/ref1-workstream.md`。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | `Symbols.h` 当前外部函数数，与六张表改 `Vec<T>` 后的增量是否可测 | `python3 tools/module_check.py --externals --leaves Symbols`；`grep -c "ct_Vec_symbols__" bootstrap/ct-ast/Symbols.h` |
| J-2 | D-045 的约束是否仍在生效（是否已被废止/superseded） | 查 `docs/decisions/D-045.md` 的 status 行与 `docs/planning/ref1-workstream.md` 的登记例外 |
| J-3 | `Symbols` 是否被 `module_check --externals` 当作不透明叶子门禁的一部分（即改回去会不会打红现有门禁） | 跑 `module_check --externals --leaves Lexer,Arena,Symbols` 看退出码与 baseline |
| J-4 | 若改 `Vec<T>`，seed / p88 / dogfood 三类账是否能同时解释并重 pin | `gen-seed`（`Symbols.h` 行数）、`test/ast/p88_metrics.sh`、`dogfood_metrics --check` 的 diff |
| J-5 | 若保持裸行块，D2「`realloc` 直调归零」在此单元的替代口径是什么 | 给出可在夹具里复跑的命令口径（例：`SymRows::rows_ensure` 1 处 + 6 个 backing 表各 1 处封装） |

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | DEV |
| opposition | ARCH |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, lib/**, bootstrap/** |

- 证据按 §7.7 E1–E5 提交；每轮至少新增 1 条 E1/E2（§7.11）。
