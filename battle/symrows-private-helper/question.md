---
id: symrows-private-helper
head: 95ca9140a
trigger: B-5
proposer: DEV
opposition: ARCH
judge: EDITOR
forbidden: selfhost/**, lib/**, bootstrap/**
---

# battle/symrows-private-helper — D2 在 `Symbols` 的落地形态：能否用「不出 header 的私有 helper」

## 争点

`battle/d045-symbols-vec` 裁定采 P2（Symbols 保持裸行块，D2 以「唯一 grower + 类型化 push」落地）。
实施该 P2 时，下列四种写法**全部被现有编译器/发射链拒绝**（见 E1）：

1. `pub static int x_row(struct TypeRow *…)` —— 行记录不进 header → `-Wvisibility`，seed 构建不通过；
2. 只吃指针的 `pub static int x_row(struct TypeRow **…)` —— 类内无前向声明 → `conflicting types`；
3. 把 push 改成 `static`（类内） → `call to undeclared function`（Ct 静态方法不泄漏到文件作用域）；
4. 移到文件作用域 `static int symrow_*`（或 `SymRows::symrow_*`） → 调用点 `undeclared function` /
   `no function of that name in that namespace`。

两个方案：

- **P1（DEV）**：D2 在 `Symbols` 只保留**唯一公开 grower** `SymRows::rows_ensure` 的单点化（把 13 个
  散点直调收敛成少量本地 `*_capacity` 方法内的调用即可，不再引入新的 helper 形状），
  symbols 域 `realloc` 从 17 降到 3（含 `SymbolsTypeText` 的 2 处，后切片），并**接受**「本单元
  仍保留 `void **` 通用 grower」这一现实。
- **P2（ARCH）**：D2 在 `Symbols` 记**登记例外**（不改形状），把「单元私有 helper 不可导出」列为
  语言侧缺口，另立 LANG 卡，要求「companion 方法可声明为本单元私有」后再来清算。

## 背景与触发

- 触发：B-5（USER 2026-12-25「不要停，继续推进；不确定的就 battle」）。
- 当前 HEAD：`95ca9140a`。
- 相关：`battle/d045-symbols-vec`（P2 裁决）、SH-195 D2、`docs/design/lang73-*`（一文件一 trait /
  companion 命名）、Cs 的 `static` 语义。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 上述四种 helper 写法是否**确实**都被拒绝（不是本席用法错误） | 四种最小复现各自的编译器错误原文（E1） |
| J-2 | 若走 P1，`symbols` 域 `realloc` 能降到多少、改动面多大 | `test/gates/d2_symbols_realloc.sh` 的口径 + 改动文件数 |
| J-3 | 若走 P2 记例外，D2 的「直调归零」在 `Symbols` 如何被追踪（棘轮/登记格式） | SH-194 棘轮基线 + 卡面登记行 |
| J-4 | 两种方案对 `Symbols.h` 外部函数（19/cap 10，D-052 只降不升）的影响 | `module_check --externals --leaves Symbols` |
| J-5 | 语言侧缺口是否应单独立 LANG 卡（「companion 方法可单元私有」） | 需要在 §4/§6 trait 章节与 `Parser.h.ct` 里改什么，能否用现有语法近似 |

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | DEV |
| opposition | ARCH |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, lib/**, bootstrap/** |

- 证据按 §7.7 E1–E5 提交；每轮至少新增 1 条 E1/E2（§7.11）。
