# SH-192 · 生成 C hygiene backlog（前置声明膨胀 / `__ct_*` 保留标识符 / 非 GNU attribute / CT_ROR 宏）

| 项 | 值 |
| --- | --- |
| 模块 | emit / DeclWriter / ShellWriter / shim |
| 严重度 | P3（不急；随 [SH-189](sh189-c99-conformance-emit.md) 或 S7 后清账） |
| 状态 | **open** |
| 触发 | backlog：SH-189 实施时顺手项优先；未消化部分入 S7 后队列 |
| 窗口 | **04-27～05-08**（随 [SH-209](sh209-arch-hygiene-backlog.md) arch-hygiene 窗随批清——SH-189 顺手项消化后的余量归本窗；D-24 2026-12-16 USER 批准定序） |
| 锚点 | `v1.7.11` worktree，2026-12-13 |
| 来源 | [bootstrap C 审计处置](../../docs/reviews/2026-12-13-bootstrap-c-audit-disposition.md) R-11（外部报告 P3-1/P3-2/P3-3） |

## 现象

- **前置声明膨胀**：248 文件中 3.40 MB（38.1%）/ 133,770 行（50.0%）为重复
  `struct Foo;` 前置声明（每单元 ~550 行重复）；拖慢 install 构建、撑大仓体；
- **保留标识符**：1,834 处 `__ct_*`（ISO C99 §7.1.3 双下划线保留给实现）；
  本地实测 1,834（报告基线 1,860）；
- **非标准 attribute**：824 行 `__attribute__((unused))`（例 `main.c:565`）；
  非 GNU 编译器不识别，宜包 `#ifdef __GNUC__` 宏；
- **CT_ROR 宏**：`Pkg.shim.h` `#define CT_ROR(x,n)` 双求值 + `n==0` 时移位 UB
  隐患（当前 12 个调用点均安全，无活动 bug）；宜改 `static inline` 助手；
- **pass-3 并入三项（2026-12-13，[D-098](../../docs/decisions/D-098.md)）**：
  ①`Parser.c` 6 处未查 `n += snprintf(...)`（:5214-5290，被 7B 词法后缀掩蔽，防御性 P3）；
  ②`Str.shim.h:159` 32 KiB C99 VLA（`-Wvla`/MSVC/小栈目标不兼容，宜 1 KiB 栈 + malloc 回退）；
  ③trimmer 重复发射 `__attribute__((unused)) __attribute__((unused))`（ShellWriter 40+ 函数，
  `AmalgamWriter.h.ct:2470` 前宜查重）。

## 修复方向

- 前置声明按单元引用裁剪，或集中共享 `ct_fwd.h`；
- `__ct_*` → `_ct_`/`ct_int_`；attribute 宏化；CT_ROR → inline 函数。

## 验收

- 仓体 / 行数计量下降（前置声明 < 10% 总行数为目标）；
- 非 GNU 严格编译路径可编译；seed 两轮逐字节；`check-all` 绿。
