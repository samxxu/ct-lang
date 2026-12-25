---
id: d045-symbols-vec
head: 0693688b0
round: 1
---

# battle/d045-symbols-vec 裁决（EDITOR）

## 0 席位声明

三席同源（`deviation: single-session-workflow`，DEV/ARCH/EDITOR 均由本会话按角色产出），
不构成独立复核；以可复跑证据为据。`verify.json` 的 E1 三条均 `--rerun` 复现。

## 1 逐条判定

| 判据 | 内容 | 判定 | 依据 |
| --- | --- | --- | --- |
| J-1 | Symbols 外部函数数与 +66 增量可测 | **成立** | 现状 19 / cap 10 / 0 个 `ct_Vec_symbols__`；P1 预期 ≥80 |
| J-2 | D-045 是否仍在生效 | **成立（仍在生效）** | D-045 accepted、D-052「只降不升」未撤销 |
| J-3 | 改回 `Vec<T>` 会不会打红现有门禁 | **成立（会）** | `module_check --externals` rc=1，baseline 处只降不升 |
| J-4 | 三类账（seed/p88/dogfood）能否解释并重 pin | **成立（可解释，但属决策级变更）** | 增量可测但须重签 D-052 baseline |
| J-5 | 保持裸行块的 D2 替代口径 | **成立（1 处 grower + 调用点封装）** | symbols 域 17 处 realloc 中 13 处为 `SymRows::rows_ensure` 调用 |

## 2 裁定

**P1 不成立；采 P2。**

理由：

1. D-045/D-052 是 **accepted 决策**，P1 需要 EDITOR 批 baseline 上调——那是决策级变更，
   不属于 SH-195 D2 切片能顺手做的事；
2. `ct_Vec_symbols__*` 66 个外部函数是 D-045 的**成果**，P1 直接回滚 REF-1 W2 的 202→136；
3. 反方自己给出的失效条件（通用 `void **` grower 使 P2 只是固定样板）**不成立**：
   P2 可以把 `rows_ensure` 收成「每表一个 typed push 包装 + 一个私有 grower」，
   调用点由 13 句 `(void **)&…` 变成类型化的 `push` 调用，`realloc` 直调降到 1 处，
   且不改变 `Symbols.h`。

因此 SH-195 D2 在 `symbols/Symbols` 单元的落地口径改为：

- **唯一 grower**：`SymRows::rows_ensure`（1 处 `realloc`，由 SH-194 棘轮登记）；
- **调用点**：六张表的 push 走类型化包装（`push_type_row` / `push_bare_row` …），
  **不再出现 `SymRows::rows_ensure((void **)&…, …)` 的散点直调**；
- **不**把六张私有表改回 `Vec<T>`；`Symbols.h` 外部函数保持 19（cap 10，只降不升）。

## 3 后续

- SH-195 卡追加「D2·symbols 单元采用唯一 grower 口径」并给出可复跑夹具。
- 若将来编译器提供「本单元私有 `Vec` 实例化」（不导出到 header），本裁决自动失效，
  可重新评估 P1（记 open-question）。
