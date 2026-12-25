# battle/d045-symbols-vec 主张席（DEV）— D2 口径应优先于 Symbols 的 66 个 Vec 实例

## 立场摘要

SH-195 D2 的验收是「大表走 core 容器、`realloc` 直调归零」。D-045 的回头（`9a759e0e9`）发生在
D2 开工之前，它是**为了外部函数计数**而不是为了存储形态本身；D2 之后该单元成了全树最后一块
「用裸 `realloc` 存表的叶子」。主张：六张私有表改回 `Vec<T>`，接受 `Symbols.h` 的 +66 个
`ct_Vec_symbols__*`，在 `module_check --externals` 上按 D-052 的「只降不升」口径重 pin。

## E1 — 命令与原始输出

```console
$ git log -1 --format=%H
0693688b011888893ac5c5feab132485c600914b

$ python3 tools/module_check.py --externals --leaves Lexer,Arena,Symbols
module_check: Lexer    externals  12 (cap 6) baseline 6
module_check: Arena    externals   5 (cap 5) baseline 5
module_check: Symbols  externals  19 (cap 10) baseline 10
rc=1

$ grep -c "ct_Vec_symbols__" bootstrap/ct-ast/Symbols.h
0

$ python3 - <<'PY'  # symbols 域干净 realloc 计数（Mode 3）
...
symbols domain realloc: 17
PY
```

## E2 — 锚点

- `selfhost/ct-ast/symbols/Symbols.type.ct:104` — D-045 的注释本身（「66 functions」）。
- `docs/planning/ref1-w2-report.md:333` — D-045 的对外面计数口径（G1 债）。
- **不利于己方**：`docs/decisions/D-045.md:5` 状态 **accepted**，且 `docs/decisions/D-052.md`
  把 `Symbols` 生成头签为**只降不升**；改回去就是让一个 accepted 决策的度量反向。
- **不利于己方**：`9a759e0e9` 的提交正文写明「66 个 `ct_Vec_symbols__*` 方法……不是 Symbols 的对外面」。

## E3 — 可证伪预测

1. 若按 P1 改六张表为 `Vec<T>`，`module_check --externals --leaves Symbols` 会从 19 升到
   ≥ 80（+66 量级），且 `check-all` 的 AST 编译器门禁会在 baseline 处打红（D-052 只降不升）。
2. 若按 P2 保持裸行块，`Symbols` 的 17 处 `realloc` 里至少 13 处集中在 `SymRows::rows_ensure`
   的调用点；把它换成「调用点薄包装 + 单一 grower」，`realloc` 直调可降到 1 处而不动 `Symbols.h`。

## E4 — 代价量化

- P1：`Symbols.h` +66 个外部函数；seed 重签体积 +；p88 `emitted_after` +（≈ 千行量级）；
  `module_check` 需重签 baseline，等于**推翻 D-045/D-052 的度量方向**。
- P2：只动 `Symbols.type.ct` 一处 grower + 13 个调用点；`Symbols.h` 不变；seed 只重签该单元 C；
  D2 的「直调归零」在该单元以「唯一 grower」口径达成（与 `TModule::tir_reserve` 同形）。

## E5 — 对反对席最强论点的 steelman 回应

反对席最强的一击是：**D-045 就是为了把私有存储从生成头里赶出去，P1 等于开倒车**。
回应：D-045 赶的是「实例化带出的方法」，不是「用容器存表」；如果语言能给 `Vec` 加一种
「本单元私有实例化」形态（不导出到 header），两者就不冲突——但那是编译器特性，需要另立项。
在特性落地前，P2（单一 grower + 调用点封装）不牺牲任何 D-045 成果，唯一代价是 D2 的字面口径
在该单元从「0 处直调」变成「1 处直调且由棘轮登记」。
