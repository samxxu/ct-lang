---
id: symrows-private-helper
head: 95ca9140a
round: 1
---

# battle/symrows-private-helper 裁决（EDITOR）

## 0 席位声明

三席同源（`deviation: single-session-workflow`），不构成独立复核；`verify.json` 六条 E1 均 `--rerun` 复现。

## 1 逐条判定

| 判据 | 内容 | 判定 | 依据 |
| --- | --- | --- | --- |
| J-1 | 四种 helper 写法是否都被拒绝 | **部分成立** | `e.ct`/`f.ct` 证明「私有静态 helper + 私有行记录」**可行**；失败来自既有声明顺序与 header 可见性，不是语言不可能 |
| J-2 | P1 的 realloc 降幅与改动面 | **成立** | 单点 grower + 文本表 2 处 → 3，改 1 文件 |
| J-3 | P2 记例外的追踪格式 | **成立** | SH-194 棘轮 + 卡面登记行 |
| J-4 | 两方案对 `Symbols.h` 的影响 | **成立（都不变）** | 19 / cap 10，`ct_Vec_symbols__` 0 |
| J-5 | 语言缺口是否该单独立卡 | **成立** | 文件作用域 helper 拿不到 `self`（`g.ct` 实证） |

## 2 裁定

**两者各取一半**：

1. **D2 口径**：`Symbols` 采 P1 的**单点化**（唯一 grower `SymRows::rows_ensure` 一处 `realloc`；
   13 处散点直调改由各自 `*_capacity` 方法内部调用），`symbols` 域 `realloc` 由 17 降到 3
   （本单元 1 + `SymbolsTypeText` 2）。**不新增任何 helper 形状**（类型化 push 暂缓）。
2. **记账口径**：D2 卡同时登记一条 **LANG 债**——「companion 方法可单元私有 / 文件作用域 helper 可
   receive `self`」是语言缺口（`g.ct` 实证），类型化 push 待该能力落地后再做；**不得**把
   「17 → 3」写成「`Symbols` 已容器化」。

## 3 后续

- 关本 battle；SH-195 卡追加「D2·symbols：单点 grower + LANG 债登记」两行。
- 语言债由 DEV 另立 LANG 卡（不在本 battle 处理）。
