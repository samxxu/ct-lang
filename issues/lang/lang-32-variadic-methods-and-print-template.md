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
| 交付窗口 | **v1.2.0 tag 前**（所有者 2026-11-29 追加进本窗口，与 C14 同口径；T+V 均实施，不再拆分取舍） |
| 处置证据 | ADR [`D-035`](../../docs/decisions/D-035.md) **已无条件签收**（`3dea6723`；起草 `f1043c56`，补待修 `979c1096`）。关键口径：S3 取 (a)——实例方法允许零个显式具名参数（`self` 作 `va_start` 锚点），自由函数/静态方法仍要求具名参数；S4 必须同批改写 spec §4.22/§4.31 的旧否定句；R2 必须 `char *` 候选优先（`CharStr` 已有 `print`/`println`，否则 `"a\0b".print()` 从 1 字节变 2 字节） |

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

## 4 验收判据（草案；已由 `D-035` 细化，逐片判据见 §5）

1. `"…{name}…".println()` 编译并输出正确；占位符类型错、未定义名字、多余实参、非法占位符四类均**编译期**红；
2. `int println(...)` 可声明、可实现、可经 vtable 派发；`"…".println(a, b)` 原样透传并按 C 语义运行；
3. `"…{x}…".println(a)` 为硬错（消歧规则 4）；
4. 生成 C 不新增 ABI、不改既有命名契约；goldens 不因本项变化（除非新增样例）；
5. `check-ast` fixpoint 两轮、`check-seed` 两轮、`check-warnings` 0、`check-docs` + `--selftest` 全绿；
6. 文档：spec 新节（T/V 各一节）、`glossary` 加「模板字面量」「可变参数方法」、`stable-subset` 新增冻结行、
   `tutorial` 一节、`bindings-and-patterns` 的变参配方同步（现有 §2 已讲 C 变参，补方法侧）。

## 5 排期（REQ 2026-11-29，依 `D-035`；v1.2.0 tag 前）

前置：`D-035` 已无条件签收（`3dea6723`），DEV 可直接开工。**S1 → S2 → S3 → S4 顺序固定**，每片独立提交；
片内可再拆提交，但**一片的验收必须整片过**。

| 片 | 交付 | 前置 | 出口判据 |
| --- | --- | --- | --- |
| **S1 · R2** | 字面量接收者按编译期定长物化为 `Str`：在 `Expr.h.ct:2720` 取接收者类型前复用 `ExprTypes.h.ct:921` 的 `lit_coerce`；**`char *` 候选优先，无候选才兜底 `Str`** | D-035 | `"hello".println()` 编译并输出；`"a\0b".print()` 仍是 C 语义 **1 字节**；普通 `char *` 变量行为不变；新增 `test/ast/lang32_r2.sh` |
| **S2 · T** | 模板：`{ident}` / `{expr}` 词法、`{{`/`}}` 转义、表达式解析、类型白名单（`Str`/`String`/`char *`/`int`/`long`/`bool`）、展开；占位含 `int` 时合成走 `printf` 的 io-call 登记（补 `<stdio.h>`），纯 `Str` 占位不补头 | S1 | 四类编译期红：类型错、未定义名字、多余实参、非法占位；`{expr}` 本版仅字段路径并记 errata |
| **S3 · V** | 放开方法变参：删 `Parser.h.ct:4355/4727/5025/5506` 四处拒绝；放宽 `:2634` 的零具名参数门（`recv_declared`，`self` 作 `va_start` 锚点）；vtable 槽 `ret (*)(void *, 具名…, ...)`；检查豁免仅限 `>= nparams` + 每方法一次 warn；`.m.ct` 转发规则不变 | S2 | `int println(...)` 可声明/实现/经 vtable 派发；`"…".println(a, b)` 透传；**非变参方法仍报 arity 错**（不得借机放宽） |
| **S4 · 文档** | spec 新增两节 **并同批改写 §4.22:1388-1400、§4.31:1615-1618 的旧否定句**；`glossary`、`stable-subset` 冻结行、`tutorial` 一节、`bindings-and-patterns` 的变参配方 | S3 | `check-docs` + `--selftest`；冻结行落库；配方可跑 |

**全局判据**（每片片末）：`CT_C_BOUNDARY=allow` goldens 25/25、`check-ast` fixpoint 两轮、`check-seed` 两轮、
`check-warnings` 0、`check-docs` + `--selftest`；freestanding 夹具先断言「层未加载」再断言诊断。

**收口**：S4 后交 REV 复核 → EDITOR 落状态；**D1 必须在本项之后重出 dist**（当前 `64d67d00` 作废）。

## 6 不做

- 不做 `fmt` 之类的前缀（所有者 2026-11-29 明确否决）；
- 不沿用 `%s`/`%d` 作为模板占位语法（模板只用 `{}`；`%` 形式仅出现在 V 的 C 兼容路径里）；
- 不做宽度/精度/进制等格式化选项（走 `std::num` 的 `to_base` 等既有 API）；
- 不推广 `char * → Str` 的隐式转换（只限字面量接收者）；
- 不承诺模板展开的零分配（MVP 可落 `String`；分段写出属后续优化，另立卡）；
- 不改既有 `print()` / `println()` 零参语义。
## 7 关联

- [language-spec §4.22 变参函数](../../docs/language-spec.md)、[§4.31 变参函数指针](../../docs/language-spec.md)
- [c-shim-contract A-7](../../docs/c-shim-contract.md)（变参跨边界与 shim 包装）
- [D-030 / §4.78](../../docs/decisions/D-030.md)（`print` / `println` 的零分配出口）
- [D-034](../../docs/decisions/D-034.md)（`index` 上下文修饰词——本项不采用该机制，仅作对照）
- [requirements-pool REQ-PRINT-T1](../../docs/planning/requirements-pool.md)

## 8 处置（DEV，2026-11-29；S1 → S2 → S3 → S4，按 D-035 与 §5）

每片「`test(...) 红` → `feat(...)` 绿 + seed 同批重生成」，S4 纯文档；顺序未跳片。

| 片 | 红提交 | 实现提交 | 收尾（pin / 账本） |
| --- | --- | --- | --- |
| S1 · R2 | `2d970419` | `6ee83ee3` | `3c56f99e`（p88 pin 99868→100033） |
| S2 · T | `c1e9e682` | `c396aa45` | `3321d0a5`（100033→100616） |
| S3 · V | `dc0bf1e9` | `c9d60893` | `7901638d`（100616→100758） |
| S4 · 文档 | —（纯文档） | `1955b089` | — |

**S1 要点**：方法接收者是普通字符串字面量时，先看可见 `char *` 类型宿主有没有该方法；有候选完全走
原路径，没有才 `lit_coerce("Str")` 物化为 `N_STR aux = 2`（编译期 `sizeof` 长度、零 `strlen`）。
`"a\0b".print()` 在 build/check 仍 1 字节且产物仍含 `ct_str_print_cstr(`；普通 `char *` 变量
不变；`Str` 在而方法不在给 D035-5；freestanding 给 D035-6 第二行（`char *` 变量仍 D036-6，lang33
探针拆成两条断言）。编译模式按形状（字面量紧接 `.name(`）载入 `Str` 单元，普通格式串不引层。

**S2 要点**：`{ident}` / `{a.b.c}`、`{{` / `}}`、白名单 `Str/String/char*/int/long/bool`、按源码
顺序各求值一次的分段写（字面段 `Str.print`、占位段 `printf` / `Str.print`、`println` 末尾一个
`"\n"` 视图）；合成 `printf` 在展开时 `record_io_call` 登记，单元补 `<stdio.h>`，纯 `Str` 占位
不引系统头；D035-1/2/3/3b/4 四类（含 5 个 `<detail>`）编译期红，位置指向字面量 `"`。

**S3 要点**：删 `Parser.h.ct` 四处 `cannot be variadic`；`recv_declared` 放开 `(...)` 零具名门
（`self` 作 `va_start` 锚点，`va_start(ap, self)` 发射参数名而非 `_self`）；vtable 槽
`ret (*)(void *, <具名...>, ...)`，impl 定义 / 默认体 / 固有定义 / `.h.ct` 原型同步追加；
检查豁免 `got >= nparams`（非变参仍原 arity 检查），D035-7 / D035-8 / D035-W1（每 callee 一条
原始 stderr，rc/stdout 不变、自由函数与 `.m.ct` 静态 recipe 静默）。

**errata（本版有意收窄）**：`{expr}` 只支持 `{ident}` / `{a.b.c}`；调用、运算符、下标按 D035-4
拒绝。扩展触发条件记在 [D-035 §2 D2.2 / §11](../../docs/decisions/D-035.md)（需求 + 可重入解析
或分段 token + 求值/所有权/诊断定稿，三者同时满足才另立卡）。

**门禁（最终树）**：

```console
$ bash selfhost/check-all.sh
check-all: OK (8 hard gates green)
  L0 suite: 4 passed, 0 failed
  check-ast: 1799 passed, 0 failed, 7 skipped
  check-warnings: 630 ok, 0 failed
  check-semantics: OK (24 assertions)
  check-docs: OK (4073 links, 125/125 outline entries, 634 EN links)
  check-goldens-ast: 25/25
  check-seed: OK (73 .c + 75 .h, two rounds byte-identical, hand-edit negative red)
$ bash tools/check.sh g0 / g1 / g6 / g8   -> 全部 OK
$ bash test/ast/lang32_r2.sh <ct>           -> OK（13 项）
$ bash test/ast/lang32_t.sh  <ct>           -> OK（19 项）
$ bash test/ast/lang32_v.sh  <ct>           -> OK（18 项）
$ bash test/ast/lang33_charstr.sh <ct>      -> 19 ok / 0 fail（D4.6、34 binding 不回归）
$ python3 test/docs/check-docs.py --selftest-> OK（16 cases）
```

**遗留 / 交接**：① 本项属 v1.2.0 窗口，**tag 前**需由 REQ 走收口；`D1` dist 必须在 LANG-32 之后
重出（当前 `64d67d00` 作废）。② `v1-PH-3` 账本行缺失是分支上的既有 g1 缺口，已用 `0cfbfa98`
机械补录（与本项语义无关，请 REQ 复核）。③ 既有冻结探针随 V 落地更新：`variadic_impl.ct`
（D035-7 文案）、`test/probes/p86_error_diags.tsv` 对应 sha、`check-ast` batch 13/41 期望。

