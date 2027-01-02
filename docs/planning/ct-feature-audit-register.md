# Ct 特性审计 register（权威清单）

| 项 | 值 |
| --- | --- |
| 状态 | **权威清单（2026-12-10），审计规则/夹具/报告按本表 ID 对齐** |
| 来源 | [capabilities.tsv](../capabilities.tsv) 20 项 + [language-spec](../language-spec.md) §4 全部小节 |
| 原则 | 每个特性必须有审计项；新增语言特性必须补本表行，否则 G1 不算完成 |
| 范围 | [D-068](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-068.md)：首版只审 `selfhost/ct-ast/**` 的 `.ct` / `.h.ct` |
| 治理 | [D-075](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-075.md)：spec-feature-map 为完整性锚点，F-ID 不复用 |
| 关联 | [源码审计门禁](https://github.com/samxxu/ct-governance/blob/main/docs/planning/selfhost-source-audit-gate.md) · [特性覆盖矩阵](../reviews/2026-12-10-source-audit-feature-coverage.md) · [自动化方案](https://github.com/samxxu/ct-governance/blob/main/docs/planning/source-audit-automation.md) · [落地计划](https://github.com/samxxu/ct-governance/blob/main/docs/planning/feature-audit-rollout.md) · [规则规格](https://github.com/samxxu/ct-governance/blob/main/docs/planning/feature-audit-rules.md) · [A1 映射](../../test/planning/feature-audit-coverage.tsv) |

## 1 审计级别

| 级别 | 含义 |
| --- | --- |
| **H** | 新代码硬红 |
| **W** | 新代码警告，作者改或豁免 |
| **R** | 只报告使用情况，不阻断 |
| **B** | C 边界门禁；只查逃逸，不要求使用 |
| **N/A** | C 兼容项，不强制；仍要有正向夹具 |

## 2 能力清单（capabilities.tsv）

| ID | 能力 | spec | 审计项 | 级别 |
| --- | --- | --- | --- | --- |
| F-01 | paths 两档写法 | 4.10.1 | report:builder | R |
| F-02 | trait / impl / use / 默认方法 / 接口值 | 4.1/4.3/4.5/4.8/4.39 | type-level + report:trait | H/R |
| F-03 | memory：Drop/delete/own/defer/borrow/泄漏 | 4.9/4.9.1/4.40 | manual-free/goto + report:ownership | H/R |
| F-04 | ref/out 参数与切片 | 4.68/4.69 | report:params；char-len W | R/W |
| F-05 | String / Str | 4.70 | char-len W + report:string | W/R |
| F-06 | namespace / import / pub | 1/4.11.1 | report:module | R |
| F-07 | map trait 静态映射与 shim | 4.10 | c-boundary B + report:map | B/R |
| F-08 | `#ct-raw` 透传 | 4.41 | c-boundary B | B |
| F-09 | 泛型函数与约束 | 4.48/4.50 | report:generic | R |
| F-10 | 泛型 struct 与嵌套 impl | 4.51/4.54 | report:generic | R |
| F-11 | Vec / Map / foreach | 4.49/4.51/4.52.1/4.56 | index-loop W + report:container | W/R |
| F-12 | 泛型 trait | 4.55 | report:generic | R |
| F-13 | Option / Result | 4.51/4.52.1 | error-code W + report:option | W/R |
| F-14 | Box / new | 4.71 | manual-free H + report:box | H/R |
| F-15 | ADT 与 match | 4.73 | adt-switch W + report:match | W/R |
| F-16 | C ABI 静态库 | 4.57 | ABI 例外 | N/A |
| F-17 | atomic / ct_atomic_* | 4.59 | report:atomic | R |
| F-18 | impl 方法级 pub | 4.60 | report:trait | R |
| F-19 | errdefer / return err | 4.58/4.61 | goto H + report:error | H/R |
| F-20 | 后缀 `?` | 4.62 | error-code W + report:error | W/R |

## 3 现代语法 / Ct 特有语法

| ID | 语法 | spec | 审计项 | 级别 |
| --- | --- | --- | --- | --- |
| F-21 | 静态方法 `Type::name` | 4.51/4.57 | free-fn H + report:static | H/R |
| F-22 | type class / mapping host | D-058 | report:typeclass | R |
| F-23 | `import ... as` | 4.42.1 | report:import-alias | R |
| F-24 | 类型别名 `type` | 4.42 | report:alias | R |
| F-25 | 闭包 / `=>` / 函子糖 | 4.44/4.77 | void-fnptr W + report:closure | W/R |
| F-26 | `?.` / `?[` 可选链 | 4.65 | null-chain W + report:optional | W/R |
| F-27 | `expr$name` 链中物化 | 4.11.3 | report:chain | R |
| F-28 | `into` 接收者块 | 4.52 | report:into | R |
| F-29 | `loop(n)` / `loop(a..b)` | 4.45/4.46 | report:loop | R |
| F-30 | `foreach` | 4.49/4.56 | index-loop W + report:foreach | W/R |
| F-31 | 链式构建器（两档路径） | 4.10.1 | report:builder | R |
| F-32 | 类型契约一致性 | 4.63 | report:contract | R |
| F-33 | 自定义类型下标 | 4.64 | report:subscript | R |
| F-34 | 可选类型检查 `ct check --types` | 4.53 | report:typecheck | R |
| F-44 | 字段级可见性 | 4.11.2 | report:visibility | R |
| F-45 | libc I/O 内置补头 | 4.67 | c-boundary B | B |
| F-46 | 泄漏防护 / 直接环 | 4.72 | 现有 leaks 门禁 | H |
| F-47 | 绑定点转换 | 4.76 | report:binding | R |
| F-48 | print/println/printf 数据/格式通道 | 4.78 | report:string-exit | R |
| F-49 | 常量键折叠 | 4.79 | report:const-fold | R |
| F-50 | 接口值下标 | 4.80 | report:subscript | R |
| F-51 | 解析器/检查器/发射器内部切片 | 4.74/4.75 | N/A（实现内部） | N/A |
| F-52 | 外部 C 符号识别 | 4.43 | c-boundary B | B |
| F-53 | 数组 range 初值 | 4.47 | N/A（C 兼容） | N/A |
| F-54 | 内置层宿主映射/CharStr | 4.81 | report:typeclass | R |
| F-55 | 模板字面量 `.format()` | 4.82 | report:format | R |
| F-56 | 方法可变参数 | 4.83 | report:variadic | R |
| F-57 | 静态 type class `CharStr` | 4.84 | report:typeclass | R |
| F-58 | 显式 `unsafe` 边界 | 4.85 | unsafe boundary W | W |

## 4 C 兼容项（不强制使用，仍要有夹具）

| ID | 语法 | spec | 审计策略 |
| --- | --- | --- | --- |
| F-35 | `switch` / `do-while` | 4.13 | switch W；do-while B |
| F-36 | `goto` / 标签 | 4.16 | goto H |
| F-37 | `union` / 位域 / 匿名成员 | 4.15/4.17/4.18 | N/A；C 边界/ABI |
| F-38 | `static` 局部 / 复合字面量 | 4.19/4.20 | N/A |
| F-39 | 变参函数 / 函数指针 | 4.22/4.31/4.12 | void-fnptr W；ABI 例外 |
| F-40 | attribute / inline asm / `#ct-raw` | 4.36/4.41 | c-boundary B |
| F-41 | `_Static_assert` / `alignof` / `_Generic` | 4.26/4.35 | N/A |
| F-42 | 头文件类型/顺序/C 拼写 | 4.33/4.38/4.37 | N/A；c-boundary B |
| F-43 | 数组/范围/位宽等 C 表达式 | 4.14/4.21/4.23–4.32 | N/A |

> C 兼容项不是“应该多用”，而是“允许用，但不得越界”；审计只查边界/危险模式。

## 5 完整性规则

1. **每个特性必须有 ID**；新增语言特性必须补本表行，否则 G1 失败。
2. 每个 ID 必须有：
   - 至少 1 个正向夹具；
   - 一个审计项（H/W/R/B/N/A）；
   - 若是 H/W，必须有负例。
3. `capabilities.tsv` 的 20 项必须全部映射到 F-ID；spec §4 的新小节必须归入某 F-ID。
4. phase 收口时：
   - H/W 规则必须接入 G1；
   - R 报告必须能输出该 ID 的计数；
   - N/A 必须有“为什么不强制”的理由。
5. 不允许“审计项为空”或“只有人工复核”作为唯一覆盖；人工只处理 H/W 的豁免和 R 的异常。

## 6 与自动化的关系

- `feature_usage` 按 F-ID 统计；
- AST 规则按 F-ID 挂 hard/warn；
- 夹具按 F-ID 命名；
- 报告缺某个 F-ID 即视为审计缺口，不是“没用到”。

## 7 结论

> **以后不再按“审计项”临时想特性，而是按本 register 逐项对齐。**
>
> 特性、夹具、规则、报告四者用同一个 F-ID；漏一项就是 G1 缺口。
