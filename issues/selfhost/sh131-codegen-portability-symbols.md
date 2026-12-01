# SH-131 · 生成 C 的可移植性（GNU 语句表达式、sret 脚手架）与符号卫生

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（backend/emit、backend/lir） |
| 定性 | 生成 C 的可移植性与链接边界；不改语言语义 |
| 严重度 | **High（P1：CQ-5/CQ-6）；P2：CQ-2** |
| 锚点 | `a5c249c9`；[生成 C 质量评审](../../docs/reviews/2026-12-02-generated-c-quality-review.md) CQ-2/CQ-5/CQ-6；[评估](../../docs/reviews/2026-12-02-generated-c-quality-review-assessment.md) |
| 状态 | **open** |
| 窗口 | **v1.2.14** |
| 负责人 | DEV（emit）；VERIFY（`-pedantic` + `nm`）；REV（符号清单） |
| 依据 | `long v = ({ ... });` 1 处；`__ct_sret` 18 处；hello world 默认 build 导出 57 个全局 `T` |
| 关联 | [SH-130](sh130-single-file-emit-layout.md)、[SH-132](sh132-emitter-cleanup.md)、[TEST-30](../testing/test30-codegen-quality-gates.md) |

## 1 范围

1. **CQ-5**：把 GNU 语句表达式展开为具名临时变量与普通语句，保证 `cc -std=c99 -pedantic-errors` 可编译。
2. **CQ-2**：sret 返回改为具名局部变量 + 普通 `return`，消除列 0 裸块与 `__ct_sretN` 标识符。
3. **CQ-6**：非 `pub` 的内部函数/数据一律 `static`；必须导出的运行时符号统一 `ct_` 前缀；目标为 hello world 仅 `main` 一个全局 `T`。
4. 不改变公开 API 语义、不改运行时行为、不改 ABI 头（除符号可见性）。

## 2 处置

- 先落 [TEST-30](../testing/test30-codegen-quality-gates.md) G2：记录当前 57 个符号，按“只降不升”推进。
- `static` 化按 TU 收敛；跨 TU 需要共享的运行时入口必须显式 `pub`，由 ARCH 确认清单。
- sret 与语句表达式改动要求 `--emit-c` 业务语义对拍（同输入输出一致），不只比字节。

## 3 验收判据

- 15 个语料 `cc -std=c99 -pedantic-errors -c` 全部通过；GNU 语句表达式 0 处。
- 全语料 `__ct_sret`/`__ct_ret` 0 处；无列 0 裸块。
- `nm -g --defined-only`：可执行产物仅 `main`；库产物仅 `pub` 符号。
- 对拍：改动前后同输入的运行输出逐字节一致；`check-all` 绿。

## 4 风险与依赖

- `static` 化可能暴露既有跨 TU 隐式依赖；发现后按“该 `pub` 的补 `pub`”处理，不靠保留全局符号兜底。
- 依赖 v1.2.12 的 G2 baseline；符号目标需用户确认（评估 §5.2）。
