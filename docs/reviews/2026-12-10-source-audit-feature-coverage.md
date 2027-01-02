# selfhost 特性审计覆盖矩阵（2026-12-10）

| 项 | 值 |
| --- | --- |
| 对象 | [源码审计门禁方案](https://github.com/samxxu/ct-governance/blob/main/docs/planning/selfhost-source-audit-gate.md) vs Ct 特性/现代语法 |
| 输入 | [capabilities.tsv](../capabilities.tsv)、[language-spec](../language-spec.md) §4 |
| 结论 | 现有审计只覆盖“类型所有权 + 部分 C 风格”；多数 CT 特性没有逐项审计项 |

## 1 覆盖图例

| 符号 | 含义 |
| --- | --- |
| ✅ | 自动硬门禁 |
| 🟡 | 自动警告 / 人工复核 |
| ❌ | 没有审计项 |

## 2 特性矩阵

### 2.1 类型与 OO

| CT 特性 | 现审计项 | 覆盖 | 缺口 |
| --- | --- | --- | --- |
| trait / impl / use / 接口值 | `type_level` 行为类型方法；人工 | 🟡 | 没有“该用 trait 却用 void* + 函数指针”的自动检查 |
| 默认方法 / 方法级 `pub` | 无 | ❌ | 无审计 |
| 静态方法 `Type::name` | 无 | ❌ | 新自由函数仍可绕过；无 `::` 使用报告 |
| 泛型函数 / struct / 约束 | 无 | ❌ | 无泛型使用/退化检查 |
| 泛型 trait | 无 | ❌ | 无审计 |
| type class（`CharStr`） | 无 | ❌ | 无审计 |
| 类型别名 `type` / `import as` | 无 | ❌ | 无审计 |
| `map trait` / 静态映射 | C boundary 部分 | 🟡 | 没有“该用 map 却写裸 C”检查 |
| 空壳对象 / 自由工厂 | `type_level` | ✅ | 已覆盖 |

### 2.2 ADT、错误与所有权

| CT 特性 | 现审计项 | 覆盖 | 缺口 |
| --- | --- | --- | --- |
| ADT + `match` | `switch` 警告 + 人工 | 🟡 | 无 ADT/match 使用计数；无“tag + if/switch”识别 |
| `Option` / `Result` | 无 | ❌ | 无审计 |
| `?` 错误传播 | 无 | ❌ | 无“手动错误码传播”检查 |
| `errdefer` / `return err:` | `goto` 红 | 🟡 | 只间接覆盖 goto；无 errdefer 使用报告 |
| `own` / `Drop` / `delete` | 手动 malloc/free 红 | 🟡 | 无 `own`/Drop 使用报告；无“malloc+free 应改 own”语义检查 |
| `defer` | `goto` 红 | 🟡 | 无 defer 使用报告 |
| `borrow` / `Handback` | 无 | ❌ | 无审计 |
| `ref` / `out` / 切片 | 无 | ❌ | 无“指针+长度应改切片”检查 |
| `Box<T>` / `new` | 手动 malloc/free 红 | 🟡 | 无 Box 使用报告 |
| `String` / `Str` | 无 | ❌ | 无“裸 char*+len 应改 String/Str”检查 |
| 泄漏防护 / `leaks` | 现有 `leaks` 门禁 | ✅ | 不在源码审计，但已有运行时门禁 |

### 2.3 模块、C 边界与并发

| CT 特性 | 现审计项 | 覆盖 | 缺口 |
| --- | --- | --- | --- |
| namespace / import / pub | 无 | ❌ | 无模块边界审计 |
| `import ... as` | 无 | ❌ | 无审计 |
| `.m.ct` / shim / `c-boundary` | `c-boundary` 门禁 | ✅ | 已覆盖 C 边界本身 |
| `#ct-raw` / passthrough | `c-boundary` 门禁 | ✅ | strict 下已红；allow 包不在审计 |
| C ABI `--lib` | ABI 例外 | 🟡 | 不按普通代码审；需继续豁免 |
| `atomic` / `ct_atomic_*` | 无 | ❌ | 无线程/原子使用审计 |
| `closure` / `=>` / 函子糖 | `void*` + 函数指针警告 | 🟡 | 无闭包使用报告；无“该用闭包却写回调表”检查 |

### 2.4 现代语法

| CT 特性 | 现审计项 | 覆盖 | 缺口 |
| --- | --- | --- | --- |
| `?.` / `?[` 可选链 | 无 | ❌ | 无审计 |
| `expr$name` 链中物化 | 无 | ❌ | 无审计 |
| `into` 接收者块 | 无 | ❌ | 无审计 |
| `loop(n)` | 无 | ❌ | 无审计 |
| `loop(a..b)` | 无 | ❌ | 无审计 |
| `foreach` | 无 | ❌ | 无“手写下标循环应改 foreach”检查 |
| `match` 表达式/语句 | `switch` 警告 | 🟡 | 只覆盖 switch，不覆盖 if 链/标签分派 |
| `switch` / `do-while` | `switch` 警告 | 🟡 | do-while 未审 |
| `goto` | 新代码红 | ✅ | 已覆盖 |
| `union` / 位域 / 匿名成员 | 无 | ❌ | C 兼容特性，不强制；按需人工 |
| `_Static_assert` / `alignof` / `_Generic` | 无 | ❌ | 无审计 |
| `attribute` / `#ct-raw` | C boundary | 🟡 | 只在 strict 边界 |

### 2.5 容器与构建

| CT 特性 | 现审计项 | 覆盖 | 缺口 |
| --- | --- | --- | --- |
| `Vec` / `Map` / `foreach` | 无 | ❌ | 无容器使用/退化检查 |
| 链式构建器（两档路径） | 无 | ❌ | 无审计 |
| 泛型实例/单态化 | 无 | ❌ | 无审计 |
| `type` 契约一致性 | 无 | ❌ | 无审计 |
| 可选类型检查 `ct check --types` | 无 | ❌ | 未接入审计 |

## 3 缺口总结

1. **正向特性使用没有审计**：只有“不要用什么”，没有“该用什么”。
2. **语义判断不可全自动**：`match` vs `switch`、trait vs 函数指针、String vs `char*`，都需要人工复核。
3. **已有自动项集中在少数负面模式**：free function、`g_*`、malloc/free、goto、switch。
4. **现代语法几乎全空白**：`?.`、`$`、`into`、`loop`、`foreach`、typeclass、闭包都没有审计项。
5. **C 边界已有门禁**，但审计方案没有复用它做“该走 shim 却写裸 C”的二级检查。

## 4 建议补充到审计

### 4.1 自动：`feature_usage` 报告（不硬红）

按 unit 统计：

- trait/impl、方法数、`::` 静态调用；
- ADT 定义、`match` 数；
- `own`/`Drop`/`defer`/`errdefer`/`?`；
- generic/typeclass；
- closure/`=>`；
- `map`/shim；
- `?.`/`$`/`into`/`loop`/`foreach`；
- `String`/`Str`/`Vec`/`Map`/`Box`。

先报告，不红；用于人工复核和趋势。

### 4.2 自动：新增 C 风格等价警告

| 模式 | 建议 |
| --- | --- |
| `switch`/if 链按 tag 分派 | 提示优先 `match` |
| `goto` 清理 | 已有红；提示 `defer`/`errdefer` |
| `malloc`+`free` | 已有红；提示 `own`/`Box`/`Arena` |
| `void*` + 函数指针业务分发 | 提示 trait/generic/typeclass |
| 手动错误码逐层返回 | 提示 `?`/`errdefer` |
| `char*` + len 手写 | 提示 `String`/`Str`（C 边界除外） |
| 手写下标循环 | 提示 `foreach`/`loop` |
| 手写可选链判空 | 提示 `?.`/`?[` |

这些先是 warning，稳定后再逐项评估是否升硬门禁。

### 4.3 人工：phase 收口特性矩阵

每 phase 抽 5–10 个改动 unit，逐项标：

- 使用了什么 CT 特性；
- 哪些地方“本该用但没用”；
- 哪些地方“不适用”；
- 是否新增 C 风格债务。

不要求每个 unit 用所有特性，只要求“该用的地方用了”。

## 5 结论

> **现有审计只覆盖了约三分之一：类型所有权、少量 C 风格负面模式、C 边界。**
>
> 大多数 CT 特性/现代语法没有审计项。  
> 需要补：`feature_usage` 报告 + C 风格等价警告 + phase 人工特性矩阵；不能只靠自由函数计数。
