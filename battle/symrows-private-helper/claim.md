# battle/symrows-private-helper 主张席（DEV）— D2 只做「唯一 grower」单点化，不追求类型化 push

## 立场摘要

`battle/d045-symbols-vec` 裁 P2 要求「唯一 grower + 类型化 push」，但实施时发现 push 的三种形态都被
现有语言/发射链拒绝（E1）。主张 P1：D2 在 `Symbols` 只保留**唯一 grower 单点**（`SymRows::rows_ensure`
一处 `realloc`，由 SH-194 棘轮登记），**不引入新的 helper 形状**；类型化 push 记为语言缺口，另立 LANG。

## E1 — 命令与原始输出

```console
$ # (a) 类内 static 被跨 impl 调用 —— 可行（Ct 为文件作用域伴生函数生成前向声明）
$ ct d.ct -o out.c ; grep -n grow out.c | head -2
13:static __attribute__((unused)) int ct_Helper_grow(void * * rows, int need) {
20:    if (ct_Helper_grow(r, n) != 0)     {

$ # (b) 私有行记录作参数 —— 可行
$ ct e.ct -o oute.c ; grep -n grow oute.c | head -2
17:static __attribute__((unused)) int ct_Helper_grow(struct Row * rows, int need) {
24:    if (ct_Helper_grow(rows, need) != 0)     {

$ # (c) 文件作用域 static helper —— 可行（有前向声明）
$ ct f.ct -o f.c ; grep -n grow f.c | head -3
13:static __attribute__((unused)) int ct_grow(struct Row * *, int *, int);
19:static __attribute__((unused)) int ct_grow(struct Row * * rows, int * cap, int need) {

$ # (d) 文件作用域 helper 想拿 self —— 不可行（Ct 不会把 self 改写成 _self 传参）
$ ct g.ct -o g.c
g.ct:17:25: error: use of an undeclared variable
```

**实测于 `Symbols.type.ct` 的失败形态（HEAD `95ca9140a` 之前的分支实验，已回滚）**：

```console
error: conflicting types for 'ct_symbols_SymRows_type_row'          # (1) 前向声明/定义不一致
error: declaration of 'struct TypeRow' will not be visible outside of this function  # (2) 行记录不进 header
error: call to undeclared function 'ct_symbols_SymRows_var_row'      # (3) 类内 static 跨方法不可见
error: call to undeclared function 'symrow_var_row'                  # (4) 文件作用域 static 需前向声明
error: no function of that name in that namespace                    # (5) SymRows::symrow_* 解析失败
```

## E2 — 锚点

- `selfhost/ct-ast/symbols/Symbols.type.ct:85` — 现有唯一 grower `SymRows::rows_ensure`。
- `selfhost/ct-ast/grammar/Mem2Writes.type.ct` — 本单元的静态方法全部 `pub static`（同一约束的旁证）。
- **不利于己方**：`e.ct/f.ct` 的复现说明「私有静态 helper + 私有行记录」**本身是可行的**，
  失败来自既有 `Symbols` 的类内声明顺序与 header 可见性约束，而非语言根本做不到——所以 P1 的
  「只能单点化」是保守选择，不是唯一解。

## E3 — 可证伪预测

1. 若按 P1 只保留单点 grower，`symbols` 域 `realloc` 可由 17 降到 3（`Symbols` 1 + `SymbolsTypeText` 2），
   且 `Symbols.h` externals 保持 19、`ct_Vec_symbols__` 为 0。
2. 若按 P2 重排 `Symbols.type.ct` 的声明顺序（helper 先于使用它的方法声明）并把行记录移出 header，
   类型化 push 应当能编译通过——本条**未验证**，列为语言实验候选。

## E4 — 代价量化

- P1：改 1 个文件，`Symbols.h` 不变，seed 只重签该单元；D2 记「symbols 域 3 处（grower + 2 文本表）」。
- P2：需重排一个 4700 行单元的声明顺序并改动 header 可见性策略，风险回到 D-045/D-052 的度量上。

## E5 — 对反对席最强论点的 steelman 回应

反对席会说：「既然 `e.ct` 证明私有静态 helper 可行，你就该把 `Symbols` 理顺而不是记例外」。
回应：理顺需要重排声明顺序 + 把行记录移出 header，而后者正是 D-045 要保护的度量；在 LANG 侧
给出「companion 方法可单元私有」之前，P1 是**不欠账**的解——它不新增任何语言债，只承认现状。
