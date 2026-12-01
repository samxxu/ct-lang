# SH-131 · 生成 C 的可移植性（GNU 语句表达式、sret 脚手架）与符号卫生

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（backend/emit、backend/lir） |
| 定性 | 生成 C 的可移植性与链接边界；不改语言语义 |
| 严重度 | **High（P1：CQ-5/CQ-6）；P2：CQ-2** |
| 锚点 | `a5c249c9`；[生成 C 质量评审](../../docs/reviews/2026-12-02-generated-c-quality-review.md) CQ-2/CQ-5/CQ-6；[评估](../../docs/reviews/2026-12-02-generated-c-quality-review-assessment.md) |
| 状态 | **open** |
| 窗口 | **v1.2.5**（代码生成批） |
| 负责人 | DEV（emit）；VERIFY（`-pedantic` + `nm`）；REV（符号清单） |
| 依据 | `long v = ({ ... });` 1 处；`__ct_sret` 18 处；hello world 默认 build 导出 57 个全局 `T` |
| 关联 | [SH-130](sh130-single-file-emit-layout.md)、[SH-132](sh132-emitter-cleanup.md)、[TEST-30](../testing/test30-codegen-quality-gates.md) |

## 1 范围

1. **CQ-5**：把 GNU 语句表达式展开为具名临时变量与普通语句，保证 `cc -std=c99 -pedantic-errors` 可编译。
2. **CQ-2**：sret 返回改为具名局部变量 + 普通 `return`，消除列 0 裸块与 `__ct_sretN` 标识符。
3. **CQ-6（2026-12-02 所有者拍板 C：两者结合）**：
   - 非 `pub` 的函数/数据一律 `static`，包括运行时内部辅助；
   - `pub` API 与运行时导出统一加 `ct_` 前缀（如 `ct_String_release`、`ct_vec_push`）；
   - 目标：全局 `T` 只允许 `main` + 文档化的 `ct_*` 运行时导出白名单 + 用户 `pub` API；内部符号不得出现在全局。
4. **与 CQ-1 的协同（SH-130）**：默认 `--emit-c` 把运行时独立为 `ct_runtime.c/.h`，运行时导出只保留一套 `ct_*` 接口；
   非 `pub` 运行时辅助在 `ct_runtime.c` 内 `static`，用户 TU 只通过头文件消费。`--emit-c=single` 同一套命名规则，只是文件合并。
5. **跨 TU 链接影响**：`static` 后内部符号不再可跨 TU 链接，这是预期边界；现有跨 TU 隐式依赖必须显式改为 `pub` 并进 `ct_runtime.h`，不得靠保留全局符号兜底。
6. **调试可见性**：`-g` 下 `static` 符号仍以本地符号（`nm` 小写 `t`/`d`）保留，可调试；导出统一 `ct_` 前缀便于嵌入方识别与避让。
7. 不改变公开 API 语义、不改运行时行为、不改 ABI 头（除符号可见性与前缀）。

## 2 处置

- 先落 [TEST-30](../testing/test30-codegen-quality-gates.md) G2：记录当前 57 个符号，按“只降不升”推进。
- `static` 化按 TU 收敛；跨 TU 需要共享的运行时入口必须显式 `pub` 并进 `ct_runtime.h`，由 ARCH 确认白名单。
- 命名统一在本卡一次做完；与 SH-130 的运行时拆文件同批验证，避免两套命名并存。
- sret 与语句表达式改动要求 `--emit-c` 业务语义对拍（同输入输出一致），不只比字节。

## 3 验收判据

- 15 个语料 `cc -std=c99 -pedantic-errors -c` 全部通过；GNU 语句表达式 0 处。
- 全语料 `__ct_sret`/`__ct_ret` 0 处；无列 0 裸块。
- `nm -g --defined-only <exe> | awk '$2=="T"{print $3}'` 的结果是 `main` + `ct_*` 运行时白名单 + 用户 `pub` 的子集；
  白名单外的内部符号为 0。
- 内部符号在 `nm <objs>` 中只以本地符号出现（小写 `t`/`d`），不进入全局 `T`。
- `-g` 构建仍可解析本地符号；不得为了压 `nm` 而 strip 调试信息。
- 库产物仅导出 `ct_` 前缀的 `pub` API；同一程序默认多文件与 `=single` 两种形态的运行输出一致。
- 对拍：改动前后同输入的运行输出逐字节一致；`check-all` 绿。

## 4 风险与依赖

- `static` 化可能暴露既有跨 TU 隐式依赖；发现后按“该 `pub` 的补 `pub`”处理，不靠保留全局符号兜底。
- 依赖 v1.2.3 的 G2 baseline；CQ-6 口径已拍板（非 `pub` static + `pub`/运行时 `ct_` 前缀），见评估 §5.2。
