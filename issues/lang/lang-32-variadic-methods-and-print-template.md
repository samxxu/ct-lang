# LANG-32 · 模板字面量（T）+ 方法可变参数（V）

| 项 | 值 |
| --- | --- |
| 模块 | lang / selfhost（lexer、parser、Symbols、emit） |
| 定性 | 能力增量（新语法，两项独立特性合并立项） |
| 严重度 | **Medium**（不改变既有程序；T 提升打印安全，V 为 C 兼容选项） |
| 锚点 | `70108c33`（2026-11-29） |
| 依据 | 所有者 2026-11-29 裁定：**T 与 V 两种方案都支持**；V 用裸 `...`、不做类型检查、由程序员自负；属可选能力，用于兼容 C 程序员习惯 |
| 状态 | verified |
| 负责人 | ARCH（ADR `D-035` 起草，不得缺位）；EDITOR（ADR 签收）；DEV（实施）；REVIEW（复核）；REQ（排期与验收） |
| 交付窗口 | **v1.2.0 tag 前**（所有者 2026-11-29 追加进本窗口，与 C14 同口径；T+V 均实施，不再拆分取舍） |
| 处置证据 | ADR [`D-035`](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-035.md) **已无条件签收**（`3dea6723`；起草 `f1043c56`，补待修 `979c1096`）。关键口径：S3 取 (a)——实例方法允许零个显式具名参数（`self` 作 `va_start` 锚点），自由函数/静态方法仍要求具名参数；S4 必须同批改写 spec §4.22/§4.31 的旧否定句；R2 必须 `char *` 候选优先（`CharStr` 已有 `print`/`println`，否则 `"a\0b".print()` 从 1 字节变 2 字节）；**闭环签收**（EDITOR 2026-11-29）：S1–S4 红/绿/收尾 `51b5f96e`/`026589ca`/`b54fa4d1`、`80fd48b3`/`9ed33ebe`/`2fd0cc2e`、`fd61ae0d`/`b3bfd71e`/`dfc9db86`、`87513d33`；F1–F10 修复 `e652201c`/`b7c0c591`（F2）、`3dfba4f2`/`d3500f5e`（F3/F7/F8/F9/F10）、`b519a378`（F4/F5/F6）、`741c0f8d`/`e211a0dd`（F1）；处置记录 `b3967cd8`；REV 两轮报告 `4f6da485`/`a0a56661`；门禁 `check-all: OK (8 hard gates green)`、`lang32_r2` 20 / `lang32_t` 30 / `lang32_v` 22、g0/g1/g6 OK |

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
- [D-030 / §4.78](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-030.md)（`print` / `println` 的零分配出口）
- [D-034](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-034.md)（`index` 上下文修饰词——本项不采用该机制，仅作对照）
- [requirements-pool REQ-PRINT-T1](../../docs/planning/requirements-pool.md)

## 8 处置（DEV，2026-11-29；S1 → S2 → S3 → S4，按 D-035 与 §5）

每片「`test(...) 红` → `feat(...)` 绿 + seed 同批重生成」，S4 纯文档；顺序未跳片。

| 片 | 红提交 | 实现提交 | 收尾（pin / 账本） |
| --- | --- | --- | --- |
| S1 · R2 | `2d970419` | `6ee83ee3` | `3c56f99e`（p88 pin 99868→100033） |
| S2 · T | `c1e9e682` | `c396aa45` | `3321d0a5`（100033→100616） |
| S3 · V | `dc0bf1e9` | `c9d60893` | `7901638d`（100616→100758） |
| S4 · 文档 | —（纯文档） | `1955b089` | — |

> **F11 台账注（EDITOR，2026-11-29）**：上表 sha 属 `issue/lang32` 原链，不在本分支。本分支 replay 对应为
> S1 `51b5f96e`/`026589ca`（收尾 `b54fa4d1`）、S2 `80fd48b3`/`9ed33ebe`（`2fd0cc2e`）、
> S3 `fd61ae0d`/`b3bfd71e`（`dfc9db86`）、S4 `87513d33`；逐提交与上表只差
> `docs/phases/v1-PH-2/s10-closeout.md` 一处文档（`git diff --name-status` 已核），实现与探针内容逐字相同。
> 按本 issue 复现请用本分支 sha（REV rev1 §1 F11、rev2 §2 F11/F12）。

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
拒绝。扩展触发条件记在 [D-035 §2 D2.2 / §11](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-035.md)（需求 + 可重入解析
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


## 9 修复处置（DEV，2026-11-29；REV F1–F10，S1–S4 打回项）

上一轮 REV 报告 [`docs/reviews/2026-11-29-lang32-rev.md`](../../docs/reviews/2026-11-29-lang32-rev.md)
判 **S2 / S3 不通过、S1 / S4 条件通过**。本轮按 finding 逐条修；每组件
「`test(...) 红` → `fix(...)` 绿 + seed 同批重生成 + p88 live pin 同批」。F4/F5/F6 为纯文档单提交。
front-matter 的 `status` 未动（保持 `open`，等 REV 复核；AGENTS §5.4）。

| 组 | finding | 红提交 | 实现提交 |
| --- | --- | --- | --- |
| F2 | S3 P1 实例化 impl 不发射 `, ...` | `63f414a3` | `ec4b8662` |
| F3/F7/F8/F9/F10 | S2 P2 指针字段路径、D035-3b 重复/漏检、位置 | `1a1fab30` | `a1f2ca24` |
| F4/F5/F6 | S4 P2 tutorial NUL、英文 §22.2、c-shim A-7 | —（纯文档） | `c4e318ed` |
| F1 | S1 P2 括号/注释接收者三模式不一致 | `13f737f9` | `8885ea96` |

> **F11 台账注（EDITOR，2026-11-29）**：上表 sha 属 `issue/lang32fix2`，不在本分支；本分支 replay 为
> F2 `e652201c`/`b7c0c591`、F3/F7/F8/F9/F10 `3dfba4f2`/`d3500f5e`、F4/F5/F6 `b519a378`、F1 `741c0f8d`/`e211a0dd`。
> 两链树逐字节相同（逐对 `git rev-parse <sha>^{tree}` 同值；REV rev2 §2 F11 同结论），
> 按本 issue §9 表 checkout 请改用本分支 sha。

### F2 · 实例化 impl 的变参签名

- **复现**：`impl<T> Box<T> { int sum(int n, ...) }` → `ct compile` rc 0，生成 C
  `Box_int_sum(void *self, int n)`；`ct build` rc 1（`'va_start' used in function with
  fixed args` / `too many arguments`）。`impl<T> Box<T> use Show` 的 impl 与槽
  `int (*add)(void *, int, ...)` 类型不兼容。
- **修复**：`backend/emit/EmitShell.h.ct` 的 `impl_emit_method` 在 header 原型与
  definition 参数表后按 `sflags & 1` 追加 `, ...`（与具体 struct / trait impl / 默认体 /
  `.h.ct` 原型同源）；`_self` 的 void cast 增加“变参且零具名”条件（`va_start(ap, self)`
  之外不提 self 时不再 `-Wunused-variable`）。Parser 侧已置 flag，本组只补发射。
- **回归**：`lang32_v` 18 → **22 checks**（新增 `impl<T>` 固有零具名/具名、`use Show` 两条
  build+run；断言 `va_arg` 读回 42、vtable 槽与 impl 同型）；原有 18 项全绿。

### F3 · `{a.b.c}` 指针字段路径

- **复现**：`struct In *inner; "{o.inner.age}"`（及 `{p.age}`）`ct compile`/`check` rc 0，
  生成 `o.inner.age`，`cc` 报 `member reference type ... is a pointer`。
- **修复**：把普通 `.` 成员访问的接收者判定抽成 `member_recv_check`（接口值 / 指针接收者
  两条既有文案），普通成员访问与模板字段路径共用；模板每个字段先判定再建 `N_MEMBER`。
- **回归**：`{o.inner.age}` / `{p.age}` 在 ct 层报
  `'.' cannot access field 'age' through a pointer receiver; use '->age'`；值字段链
  `{o.inner.age}` 仍编译运行（`lang32_t` 新增 3 项）。

### F7 · D035-3b 每值位置恰好一条、位置指向字面量

- **复现**：函数实参 2 条（`4:23` ×2）；三元 3 条（`3:17` ×2 + `3:1`）；全局初值 2 条
  （`1:9` + `1:1`）。
- **修复**：模板 carrier 只在“整条表达式语句”合法——语句层展开时打 `sflags` bit 16；
  `parse_program` 末尾走一遍 arena，未标记 carrier 即值位置，每个位置恰好报一条
  D035-3b（字面量 `line`/`num`）；`TypeCheck::expr_type` 的同一判定按该 bit 去重；
  发射兜底与 TypeCheck 的报告都带字面量列。
- **回归**：三处 compile / check 均 **恰好 1 条** 且列为字面量 `"`（`4:23` / `3:17` /
  `1:9`）；既有 `e4.ct` 的 D035-3b 仍红。

### F10 · 复合初值绕过四类诊断

- **复现**：`int a[2] = { "x {n}".println(), 2 }`、`"x {nme}"`、`"x {1+}"` 与
  `struct S s = { .x = "x {n}".println() }` 全部 compile/check rc 0 并发射非法 C。
- **修复**：`N_RAW`（本地 / 全局 / 复合字面量三处捕获）记录 `{` 的源列到 `attr`；
  `check_tmpl_value_positions` 扫描其文本，带花括号的字符串字面量后跟
  `.print(` / `.println(` 即 D035-3b（注释与分组规则同扫描器）。
- **回归**：四种复合初值 compile 与 check 均红为 D035-3b，位置指向初值内字面量
  （如 `3:18`），不再产非法 C。

### F8 · D035-6 第二行的位置

- **复现**：freestanding 字面量接收者在 `2:1` 报，D035-5 同一字面量在 `2:5`。
- **修复**：发射器新增 `fail_from_col` / `ct_emit_error_col`，驱动新增
  `ct_parse_fail_at_col`；该行按 `N_STR.attr`（源列）定位；D035-3b 的发射兜底同样带列。
- **回归**：`fslit.ct:2:5: error: a string literal receiver needs ...`（`lang32_r2` 新增位置断言）。

### F9 · 字段路径 D035-1 丢点

- **复现**：`"v={o.inner.nope}"` 报 `undefined name 'oinnernope'`。
- **修复**：模板 path 缓冲在每个字段名之前补 `.`。
- **回归**：报 `undefined name 'o.inner.nope'`。

### F1 · 括号 / 注释形态的字面量接收者

- **复现**：`("b").println()` 单独 compile rc 1 / build rc 0；`"a"./* c */println()` 同；
  `("x {n}").println()` 在 compile/check 误报 freestanding（build rc 0）。
- **修复**：compile 模式的接收者扫描与解析层事实同源——字面量后的后缀允许注释分隔；
  `(…)` 仅在它是**分组**括号时剥离（`("b")` / `(( "b" ))`），调用括号 `f("x").m(` 与
  逗号组 `(a, "b")` 不剥离；`return etc.` 关键字后的 `(` 归为分组。只有该形状触发
  `Str` 单元的编译模式拼接，与 `r2_plain_literal` / 模板分支一致。
- **回归**：三种形态 compile / build / check 全部 rc 0 并运行出正确字节；模板形态不再
  出现 freestanding 文案；`lang32_r2` 13 → **20 checks**。

### F4 / F5 / F6 · S4 文档

- **F4**：`docs/tutorial.md:2611` 的字面 NUL 替换为 `\0` 两字符；全文 NUL 计数 0。
- **F5**：`docs/tutorial.en.md` 在 §22.1 后补 §22.2 英文镜像（informative，顶部声明中文
  normative），结构/要点与中文对应。
- **F6**：`docs/c-shim-contract.md` / `.en.md` 的 A-7 由“trait 方法不能变参”改为
  “方法可以变参（T/V 已支持，vtable 槽 `ret (*)(void *, <具名...>, ...)`，链 §4.83），
  跨 C 边界仍建议 shim 包成固定参数，可变段责任在调用方”。

### 最终门禁（提交 `8885ea96` 的树；compiler 由同批 seed 构建）

```console
$ bash selfhost/check-all.sh
test/run: 4 passed, 0 failed
== summary: 1799 passed, 0 failed, 7 skipped ==
check-warnings: 630 ok, 0 failed
check-semantics: OK (24 assertions)
check-docs: OK (4074 relative links in 495 files, ... 125/125 outline entr(ies), 638 EN link(s) ...)
check-goldens-ast: 25/25
check-seed: OK (73 .c + 75 .h, two rebuild rounds byte-identical, hand-edit negative red)
== summary: 20 pass, 0 new, 0 pending, 0 regression ==
check-all: OK (8 hard gates green)
```

```console
$ bash test/ast/lang32_r2.sh ./.temp/ct-ast.f1c   -> lang32_r2: OK (20 checks)
$ bash test/ast/lang32_t.sh  ./.temp/ct-ast.f1c   -> lang32_t: OK (30 checks)
$ bash test/ast/lang32_v.sh  ./.temp/ct-ast.f1c   -> lang32_v: OK (22 checks)
$ bash test/ast/lang33_charstr.sh ./.temp/ct-ast.f1c -> lang33_charstr: OK
$ bash test/ast/p88_emit.sh ./.temp/ct-ast.f1c    -> p88emit: 3 passed, 0 failed（85 corpus files byte-identical）
$ bash test/ast/p88_metrics.sh ./.temp/ct-ast.f1c -> p88metrics: 9 passed, 0 failed
$ bash tools/check.sh g0 / g1 / g4 / g6 / g8      -> 全部 OK
```

- `check-ast` 计数 `1799/0/7` 与 DEV 上一轮一致；REV 的 `1800/0/6` 差一个 `baremetal_qemu`
  （环境相关 skip，非回归）。
- **用户语料逐字节**：`p88_emit` 的 85 个语料文件仍逐字节一致；`p88_metrics` 的 live pin
  校准为 `Emitter.h.ct 1610` / 发射 C `101087`（F2 `ec4b8662` 100764 → F3/F7 `a1f2ca24`
  100988 → F1 `8885ea96` 101087）。
- 未改动 ADR 的技术裁定；本轮只落到 F1–F10，F11（issue §8 旧 sha）/F12（req 池与 s10 卡
  漂移）属台账项，未在本轮触碰，仍待 REQ。

**交接**：请 REV 独立复核 F1–F10（重点：F2 的 `ct build` vtable 运行、F3 的指针字段路径、
F7 的每值位置单条与列、F10 的复合初值、F1 的三模式一致）。`D1` dist 仍需在本项之后重出。

## 10 签收（EDITOR，2026-11-29，非作者）

> 状态 `verified` 依 REV 两轮复核：[初评](../../docs/reviews/2026-11-29-lang32-rev.md)（`4f6da485`，S2/S3 不通过、
> S1/S4 条件通过）与[复核](../../docs/reviews/2026-11-29-lang32-rev2.md)（`a0a56661`，**F1–F10 全部关闭、
> S1–S4 可 verified、LANG-32 可 closed**，门禁末行 `check-all: OK (8 hard gates green)`）。
> EDITOR 只落状态与证据，不改正文判据；ADR [`D-035`](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-035.md) 的技术裁定未动；S1–S4 的
> 结论归 REV，本段不替代复核。

| 项 | 落点 |
| --- | --- |
| 实现链（S1–S4） | S1 `51b5f96e`/`026589ca`（pin `b54fa4d1`）、S2 `80fd48b3`/`9ed33ebe`（`2fd0cc2e`）、S3 `fd61ae0d`/`b3bfd71e`（`dfc9db86`）、S4 `87513d33`；处置记录 `0196a3fa` |
| REV 打回修复（F1–F10） | F2 `e652201c`/`b7c0c591`；F3/F7/F8/F9/F10 `3dfba4f2`/`d3500f5e`；F4/F5/F6 `b519a378`；F1 `741c0f8d`/`e211a0dd`；处置记录 `b3967cd8` |
| 复核报告 | [初评](../../docs/reviews/2026-11-29-lang32-rev.md)（`4f6da485`）+ [复核](../../docs/reviews/2026-11-29-lang32-rev2.md)（`a0a56661`）：S1–S4 **verified**，F1–F10 **closed**，残余 F13 不阻断 |
| 台账动作 | F11 见 §8/§9 注（旧链 sha 与 replay 对应）；F12：`REQ-PRINT-T1` 池状态改 `done`、`s10-closeout` C15 改 ✅（只改状态与证据，不改判据）；F13 另立 [LANG-34](lang-34-print-raw-initializer-paren-receiver.md)（P3，不阻断） |
| 签收 | EDITOR（2026-11-29，非作者）：只改 `状态` 与 `处置证据`，并追加本段；不改源码/版本，不 push/tag |

**门禁末行（签收实跑，本工作树 `issue/lang32edit`）**

```console
$ python3 test/docs/check-docs.py | grep '^check-docs:'
check-docs: OK (4078 relative links in 496 files, 2116 fragment(s) in 880 Markdown files, v1.2.0, 8 hard gates, 73 phase status, 8 适用版本 header(s), 2 superseded link(s), 26 signoff(s), 12 briefing item(s), 34 J-6 row(s), 39 stability row(s), 3 compat marker(s), 20 capability row(s), 0 bare CT + 0 bare ct in 98 active file(s), 4 README snippet source(s), 125/125 outline entr(ies), 3 spec line anchor(s) in 3 ledger entr(ies), 47 diagnostic code(s), 638 EN link(s) in 24 English mirror(s))
$ bash tools/check.sh g1 | tail -2
g1: OK (phase IDs all v<M>-PH-<n>, window W2; 77 card(s), 77 ledger row(s))
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
$ bash tools/check.sh g6 | tail -1
g6: OK (334 issues; open=2 verified=315 rejected=13 deferred=2 superseded=2)
```
