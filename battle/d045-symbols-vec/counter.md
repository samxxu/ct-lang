# battle/d045-symbols-vec 反对席（ARCH）— D-045 是 accepted 决策，D2 应让步于不透明叶子

## 立场摘要

`Symbols` 是 REF-1/G1 的不透明叶子；`module_check --externals --leaves Symbols` 的 19/10 是
D-052「只降不升」的活跃基线。P1 会让该基线一次性回到 ≈85，等于把 REF-1 W2 的成果回滚。
主张 D2 在此单元采用 P2：保留裸行块，只做「单一 grower + 调用点封装」。

## E1 — 命令与原始输出

```console
$ python3 tools/module_check.py --externals --leaves Lexer,Arena,Symbols
module_check: Symbols  externals  19 (cap 10) baseline 10
rc=1

$ grep -c "ct_Vec_symbols__" bootstrap/ct-ast/Symbols.h
0

$ sed -n '1,8p' docs/decisions/D-045.md
# D-045 · D-040 D3 的对外面计数是 G1 终局目标，W2/P1 出口只判不透明
- 日期：2026-12-05
- 状态：**accepted（2026-12-05；EDITOR/REQ 签收）**
```

## E2 — 锚点

- `docs/decisions/D-045.md:5` — accepted。
- `docs/decisions/D-052.md:5` — `Symbols` 外部函数「只降不升」。
- `docs/planning/ref1-workstream.md:3` — REF-1 的登记例外与 REF-2 W12 的清偿记录。
- **不利于己方**：D-045 的原始动机是「计数」，不是「存储形态」；若编译器能私有实例化，
  双方其实不冲突（见 E5）。

## E3 — 可证伪预测

1. 若按 P1 改，`module_check --externals --leaves Symbols` 上升 ≥ 66，`check-all` 在 baseline
   处打红；要让它绿必须重签 D-052 baseline——那是一次**决策级**变更，不是切片级。
2. 若按 P2 做单一 grower，`Symbols.type.ct` 的 `realloc` 从 17 降到 1，`Symbols.h` 不变、
   seed 只重签该 C，D2 其余单元不受影响。

## E4 — 代价量化

- P1：+66 外部函数、+seed/p88 体积、D-052 baseline 重签（决策级）、回滚 REF-1 W2 的 202→136。
- P2：1 处 grower 保留 + 13 个调用点改写为封装调用；D2 在该单元记为「1 处直调，棘轮登记」。

## E5 — 对主张席最强论点的 steelman 回应

主张席说「D-045 赶的是实例化方法，不是容器」。这句成立，但它恰好说明**在特性缺失时
两者不可兼得**：容器实例化必然带方法。要兼得需要「本单元私有实例化」的编译器特性，
那是 LANG 立项，不是 D2 切片能顺手解决的。因此 P2 是本轮唯一不欠账的解。

## 失效条件

- 主张 P1 成立需同时满足：D-052 baseline 被 EDITOR 批为可上调；且 `p88`/seed 的增量被接受。
- 反对 P2 成立的失效条件：若「单一 grower」仍需 `void **` 通用签名导致类型安全退化为
  `rows_ensure(void **, int *, int, int, int)`（现状），则 P2 只是把 17 处调用点收敛成 13 句固定
  样板，收益有限——此时应改判「D2 对 `Symbols` 记登记例外，不做存储改造」。
