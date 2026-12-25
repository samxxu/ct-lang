# battle/symrows-private-helper 反对席（ARCH）— 该记例外，不该用「单点化」冒充 D2 完成

## 立场摘要

主张席的 P1 只是把 17 处散点收敛到 1 处 grower，这**没有实现 D2 的「大表走 core 容器」**；
它只是把 C 形态的裸行块留在原地。主张 P2：D2 在 `Symbols` **记登记例外**，并另立 LANG 卡
（companion 方法可单元私有 / 私有行记录可作 helper 参数），等语言补齐再清算。

## E1 — 命令与原始输出

```console
$ python3 tools/module_check.py --externals --leaves Symbols
module_check: Symbols  externals  19 (cap 10) baseline 10
$ grep -c "ct_Vec_symbols__" bootstrap/ct-ast/Symbols.h
0
$ sed -n '85p' selfhost/ct-ast/symbols/Symbols.type.ct
    pub static int rows_ensure(void **rows, int *cap, int need, int size, int initial)
```

## E2 — 锚点

- `docs/decisions/D-045.md:5`（accepted）、`docs/decisions/D-052.md:5`（只降不升）。
- `battle/d045-symbols-vec/verdict.md`（P2 裁定的上下文）。
- **不利于己方**：D2 的验收文字是「`realloc` 直调归零」，单点 grower 确实把散点归零了——
  按字面 P1 也达标。

## E3 — 可证伪预测

1. 若记例外而不改形状，`symbols` 域 `realloc` 停在 17，SH-194 棘轮会把 17 钉住，D2 永不收口。
2. 若按 P1 单点化，`realloc` 降到 3 且 `Symbols.h` 不变，D2 可以真正收口。

## E4 — 代价量化

- P2：`symbols` 域 D2 永远挂账 17 处；棘轮只能钉住不改。
- P1：一处 grower + 两处文本表；代价是保留 `void **` 通用签名（类型安全不提升）。

## E5 — 对主张席最强论点的 steelman 回应

主张席说「语言未补齐前不欠账」。这句话成立，但它恰恰说明**该记的是语言债，不是 D2 的完成**：
把 17 → 3 说成「D2 在 symbols 收口」会让下一个人以为该单元已经容器化。正确姿势是
「D2 口径 + LANG 债登记」两行同时落。

## 失效条件

- P2 成立需：D2 卡上明确写「symbols 域以裸行块收口，原因 = LANG 缺口，编号 xxx」。
- P1 成立需：单点化后 `symbols` 域 realloc 实测 ≤ 3 且 `Symbols.h` 19/0 不变（可复跑）。
