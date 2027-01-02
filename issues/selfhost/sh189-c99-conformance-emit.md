# SH-189 · 生成 C 的 ISO C99 严格符合性（空结构体 pad + `(void)` 原型 + GNU 语句表达式）

| 项 | 值 |
| --- | --- |
| 模块 | emit / 发射器 |
| 严重度 | P2（严格 C99 / GCC 警告清理；MSVC 范围外/非目标，见 [D-114](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-114.md)；一次消除 98.6% 严格警告） |
| 状态 | **verified** |
> **状态更新（2026-12-22 planning 线径行，账实核查）**：验收项逐条对应提交 e72dbd11f、ef31139f2、f2575911d（严格警告 6610→160→0，< 100 达标）；REV 复核窗签收挂账。
| 窗口 | **02-07～02-08**（LANG-65 后、SH-178/179/180 实施前；USER 批 2026-12-13，[D-094](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-094.md)） |
| 锚点 | `v1.7.11` worktree，2026-12-13 |
| 来源 | [bootstrap C 审计处置](../../docs/reviews/2026-12-13-bootstrap-c-audit-disposition.md) R-10（外部报告 P2-3/P2-4，本地复核确认） |

## 现象

严格 C99 审计（GCC 12，`-Wpedantic` 等 9 开关）共 6,874 条，其中两条根因占 98.6%：

- **3,120 条 `struct has no members`**：145 个零字段 namespace/marker 结构体
  发射为空结构体（例 `bootstrap/ct-ast/main.c:561-562` `struct MainNs { };`）——
  ISO C99 §6.7.2.1 不允许，GNU 扩展；
- **3,655 条 `-Wstrict-prototypes`**：零参函数发射为 `foo()` 而非 `foo(void)`
  （例 `main.c:565`、`AbiPlan.h:582`）——C99 中声明未定参数，破坏实参检查；
- **1 条 GNU 语句表达式**：`bootstrap/ct-ast/Intern.c:714`
  `cap = ({ struct Result_int_int _ct_q17 = ...; })`（postfix `?` 降级产物）。

**pass-2 审计去重复核（2026-12-13）**：全量去重后 **773 处唯一现场**
（528 `strict-prototypes` + 146 `pedantic`[145 空 struct + 1 语句表达式] + 57
`-Wconversion` + 25 `-Wcast-qual` + 17 杂项）；本卡发射器三项修复可清
**673/773 ≈ 87%**；`-Wconversion`/`-Wcast-qual` 残余为独立面，归
[SH-192](sh192-codegen-hygiene-backlog.md) backlog。

## 修复方向（发射器改动，`selfhost/ct-ast/emit/`）

- 空结构体发射 `char _ct_pad;` 成员；
- 零参函数发射 `(void)`；
- `?` 后缀降级改为提升临时语句，不产 `({ ... })`。

## 验收

- 严格开关下警告数从 6,874 降至 < 100（残余为 `-Wconversion` 等独立面）；
- 生成 C 语义不变：seed 两轮逐字节（pad 改变 sizeof 的情形需逐一确认无二进制面依赖）；
- `check-all` 绿。

## 处置（DEV，2026-12-21）

- 基线实测（自举 emit）：严格开关下 6610 条警告（`strict-prototypes` 3617 + 空 struct 2993）。
- 修复两处发射器根因：
  - `DeclWriter` 的 `static` trait-method 原型在零参时漏写 `(void)`（`void ct_source_InternNs_reset();`）；
  - `DeclWriter` 的 `emit_struct` 对零字段 namespace/marker 类型补 `char _ct_pad;`。
- 效果：严格警告 **6610 → 160**（残余为 `-Wconversion` 等独立面，归 [SH-192](sh192-codegen-hygiene-backlog.md)）。
- 红证：`test/ast/sh189_strict_c99.sh`（旧发射器 123 个空 struct）。
- 绿灯：`check-seed` 两轮逐字节（自举通过）；`g1`、`p85_m0`（corpus 重签）、p88（`emitted_after` 193646）、`static_colon`（断言更新为 `(void)`）、`check-all` 16 硬门禁通过。

## 补完（DEV，2026-12-22）—— 验收达标

首轮交付后实测仍有 **160 条** `-Wstrict-prototypes`，未达卡片「< 100」：遗漏点是零参 `static` 方法的**定义**写作 `foo() {`（`DeclWriter` 的方法定义发射），此前只修了原型。

修复：`DeclWriter` 在零参 static 方法定义处补 `void`。

效果：严格开关（`-Wpedantic -Wstrict-prototypes`）下 **160 → 0**。

验证：`check-seed` 两轮逐字节；`g1`、`libc-ratchet`、`source_audit`（0 over baseline）、p88（`emitted_after` 193624）、`check-all` 16 硬门禁通过。
