# LANG-32 · 模板字面量（T）+ 方法可变参数（V）

| 项 | 值 |
| --- | --- |
| 模块 | lang / selfhost（lexer、parser、Symbols、emit） |
| 定性 | 能力增量（新语法，两项独立特性合并立项） |
| 严重度 | **Medium**（不改变既有程序；T 提升打印安全，V 为 C 兼容选项） |
| 锚点 | `70108c33`（2026-11-29） |
| 依据 | 所有者 2026-11-29 裁定：**T 与 V 两种方案都支持**；V 用裸 `...`、不做类型检查、由程序员自负；属可选能力，用于兼容 C 程序员习惯 |
| 状态 | open |
| 负责人 | ARCH（ADR `D-035` 起草，不得缺位）；EDITOR（ADR 签收）；DEV（实施）；REVIEW（复核）；REQ（排期与验收） |
| 交付窗口 | **1.2 之后**：v1.2 窗口已冻结（`stable-subset`），本项在 `D-035` 签收后由 REQ 排入下一窗口 |
| 处置证据 | ADR [`D-035`](../../docs/decisions/D-035.md) 已由 ARCH 起草（`f1043c56`，`proposed`），待 EDITOR 签收；ARCH 实测更正：`CharStr` 的 34 条 binding **已含** `print`/`println`（D-036 落地），故 R2 必须 `char *` 候选优先、无候选才兜底 `Str`，否则 `"a\0b".print()` 会从 1 字节变成 2 字节 |

## 1 决定（所有者 2026-11-29）

两种写法都要，但它们是**两项独立特性**，不许互相依赖：

| 代号 | 形态 | 类型安全 | 说明 |
| --- | --- | --- | --- |
| **T** | `"Hello, {name}! I am {age} years old.".println()` | 编译期 | 占位符由编译器解析、按静态类型转换；不引入运行期类型约定 |
| **V** | `int println(...)` + `"…%s…".println("Ct", 5)` | 无（可变参数段不检查） | 裸 `...`，与 C 一致；**程序员自负**；可选、少见，只为 C 兼容 |

**V 的边界由所有者明确定死**：可变参数段**不做类型检查**（也不做 arity 上限检查），这是有意为之，不是缺陷；
文档必须写明「这一段的错误在运行期才暴露，责任在调用方」。

## 2 现状与实测（三个前置缺口，缺一不可）

| # | 事实 | 证据（2026-11-29 实测） |
| --- | --- | --- |
| R1 | 方法**不能**变参（trait 与 struct 固有都禁） | `impl S { void show(int n, ...) }` → `a struct method cannot be variadic` |
| R2 | 字符串字面量静态类型是 `char *`，`println` 挂在 `Str` 上，所以**字面量直接调 `.println()` 不成立** | `"hello".println();` → `no method 'println' for type 'char *'` |
| R3 | 模板占位符尚无任何词法/语法支持 | 规范无此节；全仓 `.println(` 18 处，带 `{ident}` 的字符串 **0** 处（兼容风险低） |

因此 T 至少包含 **R（字面量接收者按 `Str` 处理）** 与 **模板解析/展开**；V 包含 **放开方法变参**。
R 必须限定范围：**只对字符串字面量**按编译期已知长度物化为 `Str` 视图，不得推广成任意 `char *` 的隐式转换
（后者要运行期 `strlen`，会改变语义与性能）。

## 3 语义规则（ADR 定稿前的工作口径）

1. **T 触发**：字符串字面量的接收者位置 + 字面量内含 `{ident}` 或 `{expr}` → 模板模式。
   每个占位符在当前词法作用域求值并按静态类型转换（`Str` / `String` / `char *` / `int` / `long` / `bool`）；
   其它类型报「先 `.to_str()`」的硬错。
2. **T 的实参**：模板模式**不接受**多余实参；出现即硬错（`a template literal takes no extra arguments`）。
3. **V 触发**：被调方法是变参方法，且字面量**不含**占位符 → 实参原样透传，不做类型/arity 检查。
4. **消歧**：占位符与多余实参**同时出现** → 硬错，要求二选一（不猜用户意图）。
5. **转义**：`{{` → `{`、`}}` → `}`；不合法占位符（如 `{}`、`{1+}`）在**编译期**报错，不静默当字面量。
6. **`...` 拼写**：裸 `...`，必须有至少一个具名参数在前（与 §4.22 一致）；不给参数包起名（Ct 无包遍历语法，命名无用）。
7. **vtable**：变参 trait 方法的槽类型为 `ret (*)(Self *, ...)`；`.m.ct` 静态 trait 的变参转发规则不变。
8. **检查豁免**：`ct check` 与 `--types` 对变参方法的**可变段**不报错，但应在首次遇到时给一条 warn 说明「该段不检查」。

## 4 验收判据（草案，ADR 可细化）

1. `"…{name}…".println()` 编译并输出正确；占位符类型错、未定义名字、多余实参、非法占位符四类均**编译期**红；
2. `int println(...)` 可声明、可实现、可经 vtable 派发；`"…".println(a, b)` 原样透传并按 C 语义运行；
3. `"…{x}…".println(a)` 为硬错（消歧规则 4）；
4. 生成 C 不新增 ABI、不改既有命名契约；goldens 不因本项变化（除非新增样例）；
5. `check-ast` fixpoint 两轮、`check-seed` 两轮、`check-warnings` 0、`check-docs` + `--selftest` 全绿；
6. 文档：spec 新节（T/V 各一节）、`glossary` 加「模板字面量」「可变参数方法」、`stable-subset` 新增冻结行、
   `tutorial` 一节、`bindings-and-patterns` 的变参配方同步（现有 §2 已讲 C 变参，补方法侧）。

## 5 不做

- 不做 `fmt` 之类的前缀（所有者 2026-11-29 明确否决）；
- 不沿用 `%s`/`%d` 作为模板占位语法（模板只用 `{}`；`%` 形式仅出现在 V 的 C 兼容路径里）；
- 不做宽度/精度/进制等格式化选项（走 `std::num` 的 `to_base` 等既有 API）；
- 不推广 `char * → Str` 的隐式转换（只限字面量接收者）；
- 不承诺模板展开的零分配（MVP 可落 `String`；分段写出属后续优化，另立卡）；
- 不改既有 `print()` / `println()` 零参语义。

## 6 关联

- [language-spec §4.22 变参函数](../../docs/language-spec.md)、[§4.31 变参函数指针](../../docs/language-spec.md)
- [c-shim-contract A-7](../../docs/c-shim-contract.md)（变参跨边界与 shim 包装）
- [D-030 / §4.78](../../docs/decisions/D-030.md)（`print` / `println` 的零分配出口）
- [D-034](../../docs/decisions/D-034.md)（`index` 上下文修饰词——本项不采用该机制，仅作对照）
- [requirements-pool REQ-PRINT-T1](../../docs/planning/requirements-pool.md)
