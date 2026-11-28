---
id: SH-123
title: "生成 C 可读性残留：Symbols 54 行 / EmitExpr 159 行超 120，D2/D3 未清零"
status: open
area: selfhost
severity: P2
opened: 2026-11-28
confirmed-by: REV-s8-ir2
---

# SH-123 · 生成 C 可读性残留

## 来源

[2026-11-27-s8-ir2-diff-list](../../docs/reviews/2026-11-27-s8-ir2-diff-list.md) §3e.3；
[dogfooding §3.7 REV-NOTE](../../docs/planning/dogfooding.md)（2026-11-28）。

## 现象

- `bootstrap/ct-ast/Symbols.c` 有 **54 行**超过 120 字符；
- `bootstrap/ct-ast/EmitExpr.c` 有 **159 行**超过 120 字符（多为长条件/声明）；
- §3.6 的 D2（`realloc` 表）与 D3（`snprintf` 拷贝）剩余仍在：
  `Pkg` 53、`Symbols` 41 等；D2 的 `funcs`/`vars`/`structs` 仍是裸指针 + 容量；
- REV 已抽查：未发现 minify 式压缩；但按“机械对等 ≠ 已降级”，这些不計入已降级。

## 定性

不是新回归，而是可读性/结构债的**未完成部分**；四项签收通过不等于这些剩余项已关闭。

## 期望

- D2/D3 按 §3.6 原清单逐项收敛，或登记明确的“不降级”边界；
- 120 字符长行给出规则（哪些允许、哪些拆），不靠个人抽查；
- 生成 C 行为/逐字节不因可读性重构改变；每片可独立回退。

## 验收

- `awk 'length>120'` 的计数有基线/目标，不静默增长；
- D2/D3 每项有“改完/不改理由”；
- `check-goldens-ast`（带 `CT_C_BOUNDARY=allow`）、`check-seed`、`check-docs` 绿；
- REV-NOTE 与本 issue 保持交叉引用，不把未完成项算作已降级。

## 范围

P2；v1.2.0 pre-tag 清理；不改产品语义。

## 状态口径（REQ，2026-11-29）

**canonical: `open`。** v1.2.0 pre-tag 清理；不是 v1.3，不新增语言特性。

## 处置（DEV，2026-11-29，分支 `issue/sh123`）

> 按 card §7.1 冻结顺序执行；本 issue 保持 `open`，片末证据交 REV 复核。
> `bootstrap/**` 未经手改；改 `selfhost` 的片由 `gen-seed.sh` 重生成 seed。

### S1a：120 列规则与基线

- 规则与逐文件快照：[readability-120](../../docs/planning/readability-120.md)、
  [readability-120-baseline.tsv](../../docs/planning/readability-120-baseline.tsv)；
  交叉引用 [dogfooding §3.8.2](../../docs/planning/dogfooding.md#382-120-列规则与基线sh-123-s1a2026-11-29)。
- 实测（HEAD `cccb4c3a`，`code` 口径 = 排除每文件第 1 行 banner）：
  `bootstrap/ct-ast/Symbols.c` **76**（`all` 77）、`EmitExpr.c` **171**（`all` 172）；
  全部生成 C **2,956**（`.c` 2,882 + `.h` 74），`target` 只降不升。
- 口径差异：本 issue 与 card §7.1 写的 `54 / 159` 是更早的引用值；本分支历史提交
  （`981f2ee9`、`233727d5`、`cbdf359c`）的 `Symbols.c` 已是 75–76 行、`EmitExpr.c`
  170–172 行，按较严的实测 **76 / 171** 冻结（与 card §6 E-V3-9b 的 REV 结论一致），
  不把 54/159 当作可达目标。
- 生成 C 未变（未动 `selfhost`，未重生成 seed）；`CT_C_BOUNDARY=allow check-goldens-ast` 25/25。

### S1b：D3 `snprintf` 一组（Pkg / Symbols）

- **改完 7 项**：`Pkg.h.ct` 的 `index_row_check` 把 `kind` 出参改为 `const char **`，
  7 处 `snprintf(kind, kcap, "%s", "…")` 改借用字面量；3 个调用点同步。7 个字面量都短于
  旧的 32 字节 `kcap`，字符串与 `index_err_add` / `fprintf` 输出逐字不变；`test/pkg` 165/0。
- **不改 59 项**（逐项行号与理由）：[readability-120 §4.2](../../docs/planning/readability-120.md#42-s1bd3-snprintf-一组2026-11-29)：
  `vsnprintf` 4、`ct.lock` 3、调用方 `out/cap` 3、定长字段 25（Pkg）、Symbols buffer API 13、
  `MAX_TEXT`/`1024` 行 9、`ct_inst_resolve` 2。
- 计数：`Pkg.h.ct` 43→**36**（实际调用 42→35）、`Symbols.h.ct` 24→24、全仓 292→**285**；
  `Pkg.c` 长行 115→**114**（`code`，排除 banner）；发射 C 98,785→98,787（`p88_metrics` live pin 同批校准）。
- 门禁：`check-seed` 两轮逐字节 + 手改负例红；`CT_C_BOUNDARY=allow check-goldens-ast` 25/25；
  `check-ast` 1786/0/6；`check-warnings` 629/0；`check-docs` OK；`g1/g6/g8` OK。
