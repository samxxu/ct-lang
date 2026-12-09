# SH-152 · 类型级 OO 契约：22 个行为类型仍有自由实例/工厂

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（type-level API / OO 契约） |
| 定性 | **结构债 + 检测缺口**：unit 级对象化通过，但类型级自由实例/工厂仍在 |
| 严重度 | **P1**（系统性的对象边界失真；不是单个运行期 bug） |
| 锚点 | `0aff40a2d`（v1.4.1，2026-12-09） |
| 依据 | [类型级审计](../../docs/reviews/2026-12-09-selfhost-type-oo-audit.md) · [REF-3b 计划](../../docs/planning/ref3b-type-level-oo.md) |
| 状态 | **open** |
| 提出 | REVIEW，2026-12-09 |
| owner | ARCH（类型边界）/ DEV（对象化）/ REV（门禁复核） |
| next | T0 类型级基线 + 门禁；T1–T4 见计划；不改源码前先签 T0 |

## 现象

`selfhost/types.tsv` 的 379 个类型中，85 个是行为类型；仍存在：

- 22 个行为类型有同模块自由实例或全局工厂；
- 406 个同模块自由实例函数；
- 14 个全局工厂/单例入口；
- 5 个过程式类型（0 方法）：`TokenStream`（52 自由）、`Symbols`（39）、`Diag`（34）、`ct_PsSem`（1）、`ct_CheckOpts`（1）；
- 17 个混合对象，含 `ParseSupport`（82）、`Expr`（66）、`Emitter`（33）、`Memory`（30）、`Stmt`（18）等。

典型：

- `Arena`：1 方法、6 自由实例、`arena_get` 工厂；
- `TokenStream`：0 方法、52 自由、`token_stream` 工厂，且 `ts_tok_cstr` 的 `cbuf` 无 release/复制规则；
- `Parser`：13 方法，但入口仍是 `parse_get` 自由工厂。

## 根因

不是“文件大”，而是验收口径停在 unit 级：

- `free_fn_check` 是 unit 级基线，允许 1,818 条 legacy；
- `types.tsv` 只分类，不约束“行为必须方法化”；
- 没有类型级门禁把 `foo(struct T *self, ...)` 和 `T_new` 判红；
- REF-3 O0–O6 完成后，类型边界仍未闭合。

## 期望

请按 [REF-3b 计划](../../docs/planning/ref3b-type-level-oo.md)：

| 阶段 | 内容 |
| --- | --- |
| T0 | 类型级基线 + `type-level` 门禁 + 5 条负例；不源码 |
| T1 | Arena/TokenStream/Diag/Cache/Init/Reg 等低风险对象 |
| T2 | Memory/Lexer/Stmt/MapBuild/Module/Driver |
| T3 | ParseSupport/Expr/Parser/Emitter |
| T4 | 收口审计 |

硬规则：

- 行为类型：工厂为静态方法，实例为方法；
- 同模块不允许 `foo(struct T *self, ...)` 自由实例；不允许 `T_new` 自由工厂；
- 纯函数用静态方法/明确 namespace，不允许 `ct-free: pure` 继续全局化；
- **一个项目只有一个 ABI 文件**，只有它的自由函数豁免；
- `main`、C 回调/分发、生成、测试可窄例外；
- 不新增 `g_*`、不新增 import 环、不新增 `int unused` 空壳。

## 验收

- 22 个候选清零，或逐条有 row/ffi/入口理由；
- T0 的 5 条负例全红；
- `Arena`/`TokenStream`/`Diag`/`Symbols`/`ParseSupport` 样板通过；
- 类型级门禁只缩不涨；
- 全量 check-all/seed/goldens/诊断逐字；
- 不 bump/不 tag；与用户语法/C ABI 解耦。

## 与既有条目

- `SH-137` 只完成了 unit 级修正；本条目是类型级追加验收，**不把 SH-137 的 verified 当作类型级完成**；
- `LANG-58` 负责 C ABI 生成与唯一 ABI 文件；本条目负责 Ct 内部类型 API。
