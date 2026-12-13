# SH-189 · 生成 C 的 ISO C99 严格符合性（空结构体 pad + `(void)` 原型 + GNU 语句表达式）

| 项 | 值 |
| --- | --- |
| 模块 | emit / 发射器 |
| 严重度 | P2（严格 C99/MSVC 兼容；一次消除 98.6% 严格警告） |
| 状态 | **open** |
| 窗口 | **02-07～02-08**（LANG-65 后、SH-178/179/180 实施前；USER 批 2026-12-13，[D-094](../../docs/decisions/D-094.md)） |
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

## 修复方向（发射器改动，`selfhost/ct-ast/emit/`）

- 空结构体发射 `char _ct_pad;` 成员；
- 零参函数发射 `(void)`；
- `?` 后缀降级改为提升临时语句，不产 `({ ... })`。

## 验收

- 严格开关下警告数从 6,874 降至 < 100（残余为 `-Wconversion` 等独立面）；
- 生成 C 语义不变：seed 两轮逐字节（pad 改变 sizeof 的情形需逐一确认无二进制面依赖）；
- `check-all` 绿。
