# LANG-57 · 导出 ADT 的可见性诊断与 `match (*ptr)` 类型推断

| 项 | 值 |
| --- | --- |
| 模块 | selfhost 检查器 / 导出面诊断 / `match` subject 类型推断 |
| 定性 | 诊断与易用性欠账；不改变 ADT 布局或运行时语义 |
| 严重度 | **P2**：应在 Ct 阶段给固定诊断，避免落到 cc 警告或要求中间值 |
| 锚点 | `ct v1.3.5`；外部报告 2026-12-07 §7 |
| 状态 | open |
| 窗口 | **1.3.6（patch，已排期，2026-12-07）**：LANG-55/56 之后做；容量不足则留到下个 patch，不预设版本号 |
| 负责人 | DEV（诊断/推断）；VERIFY（固定诊断码与负例） |
| 依据 | 外部报告 §7；**两项均未在本仓复现**（2026-12-07 仅核对报告与 LANG-55 导出路径，未跑夹具）；LANG-55 导出路径 |
| 关联 | [LANG-55](lang-55-exported-adt-glue-linkage.md)、[LANG-50](lang-50-exported-header-incomplete-instance-diagnostic.md) |

## 1 现象

> 2026-12-07：以下两条来自外部报告，本仓尚未复现；开工前先各写一个红证夹具。

### 1.1 非 `pub` ADT 用于导出的 `Vec<E>`

消费者 cc 报：

```text
declaration of 'struct Val' will not be visible outside of this function
```

期望：Ct 阶段给固定诊断，或按导出面自动提升可见性。默认选“固定诊断”，不静默提升。

### 1.2 `match (*ptr)`

```text
cannot determine the type of the match subject
```

目前必须先：

```text
JsonNode v = *ptr;
match (v) { ... }
```

期望：直接 `match (*ptr)` / 字段链可用；若暂不支持，文档明确要求中间值，并给可操作诊断。

## 2 修复要求

1. 非 `pub` ADT 出现在导出 `Vec<E>` / `Map<K,E>` 时，Ct 阶段给固定诊断码，指出需要 `pub` 或改用非导出面。
2. `match` subject 为解引用/字段链时，能推断类型则直接支持；不能推断时给固定诊断，并在文档写明中间值写法。
3. 不改变现有合法程序的生成结果；只补诊断与推断。

## 3 验收

| # | 判据 |
| --- | --- |
| A1 | 非 `pub` ADT 导出负例稳定报固定诊断，不再落到 cc 警告 |
| A2 | `pub` 版本同例构建通过 |
| A3 | `match (*ptr)` 正例通过；不支持时给固定诊断 + 文档 |
| A4 | `g6` / `check-docs` / 相关 goldens 全绿 |

## 4 排期

- `1.3.6` 低优先；LANG-55/56 完成后做。
- 若容量不足，留到下个 patch；不为此新开版本位。
