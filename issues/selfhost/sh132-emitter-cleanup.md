# SH-132 · 发射器清理：defer 死代码、重复调用/原型/include、空白与 `const self`

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（backend/emit、backend/mem、frontend/lower） |
| 定性 | 生成 C 的冗余与风格；CQ-4 非 double free |
| 严重度 | **Medium（P2）；P3 项随本卡收口** |
| 锚点 | `a5c249c9`；[生成 C 质量评审](../../docs/reviews/2026-12-02-generated-c-quality-review.md) CQ-3/4/7/8/9/10/11/12；[评估](../../docs/reviews/2026-12-02-generated-c-quality-review-assessment.md) |
| 状态 | **open** |
| 窗口 | **v1.2.6**（代码生成批） |
| 负责人 | DEV（emit/lower）；REV（逐样本审计） |
| 依据 | `42_defer` 在 `return` 后重复 flush/close；`53_match_adt` 连写两行 `String_release`；同一原型多次声明；`<stdlib.h>` ×4；`.age = age  ,`；`_self = (struct X *)self` 65 处 |
| 关联 | [SH-130](sh130-single-file-emit-layout.md)、[SH-131](sh131-codegen-portability-symbols.md)、[TEST-30](../testing/test30-codegen-quality-gates.md)、[SH-111](sh111-lowering-invariants.md)、[LANG-47](../lang/lang-47-str-const-ptr-abi.md)（CQ-11 另立，不在本卡） |

## 1 范围

1. **CQ-3**：`return` 之后不再发第二组 defer 清理，消除不可达块。
2. **CQ-4**：显式 `release()` 后抑制同作用域的自动 release 调用；`String.release` 幂等，本项是清理，不是修 double free。
3. **CQ-7/CQ-8**：每 TU 去重原型声明与 `#include`。
4. **CQ-9/CQ-10**：shim 原文的 attribute 空格归一为 `__attribute__((unused))`；聚合初始化统一 `, ` 与 `.f = v`；`$` 标识符按样例清单确认后改 `_`。
5. **CQ-12**：只读 `self` 加 `const`；去掉 `(struct X *)self` 自转换；内部保留名由 `__ct_*` 收敛为单下划线前缀（需与 SH-131 符号清单同批）。
6. P3：最长行、头文件 guard 前缀、恒等宏、冗余前置声明、`String_retain(&(name))` 括号。

> CQ-11（`Str.ptr` 改 `const char *`）是 ABI/源码契约变更，已按所有者拍板另立 [LANG-47](../lang/lang-47-str-const-ptr-abi.md)，**不在本卡**。

## 2 处置

- 按 [TEST-30](../testing/test30-codegen-quality-gates.md) G4 的计数逐项下降；每项单独提交，避免“大扫除”式 diff。
- CQ-3/CQ-4 改动要求先加对拍：同输入运行输出一致，且 `-fsanitize=address` 下无新增报错。
- CQ-11 已另立 [LANG-47](../lang/lang-47-str-const-ptr-abi.md)（同批 v1.2.6，排在本卡之后），本卡不碰 `Str` 结构。

## 3 验收判据

- G4 计数：重复 include 0、重复原型 0、`__ct_sret` 0、列 0 裸块 0、`$` 标识符 0。
- `42_defer` 的 `return` 后无清理块；`53_match_adt` 同一对象 `release` 只出现一次。
- 运行输出与改动前一致；`check-all` 绿。

## 4 风险与依赖

- defer 去重与 SH-111 的清理边不变量同源，改动必须回看该卡的不变量清单。
- 内部保留名收敛与 SH-131 的 `static`/`ct_` 前缀同改 emit，需排在其后或同批。
