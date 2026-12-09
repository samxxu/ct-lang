---
phase-id: v0-PH-30
version-minor: 30
---

# Phase 30 · 接收者语境块（`expr into { … }`）

> 中文。

> 迁移注记（v1-PH-5 S2c，2026-12-09）：`v1.5.0` 起静态方法调用统一写 `Type::name(...)`；本文件是历史文本，正文里的点形态按原样保留，不随迁移改写。
>
> **状态：完成**（2026-11-11 立项；2026-11-11 按独立评审修订并冻结；2026-11-11 实施完成，
> E30-1–E30-10 全部满足。按本轮实施约束不 bump、不打 tag，§1.1 的 `v0.30.0` 留待发布动作）。
> **实施进展**：`into` 的解析边界（上下文关键字、语句/值形态、`.name` 与 `$`）、三类接收者的
> 提升与发射、L30-1…L30-7 诊断、`.m.ct` 静态映射宿主（指针别名 / C 值结构体 / 标量 / 不透明
> 句柄）、`$ =` 重绑、块后后缀链与连续多段 `into` 全部落地；夹具 148–164、八个负例与样例
> `examples/29_into_block/` 均进真门禁；`check-ast.sh` 1073 passed / 0 failed、`test/run.sh`
> 141 passed、`check-warnings.sh` 353 ok / 0 failed、`check-docs` OK（984 links / 179 files）、
> `check-all.sh` 11 道硬门禁全绿（版本仍 `v0.26.4`，未 bump）。
> **deviation:** G4 `g4-size` 要求单份文档 ≤ 300 行；本卡承载语义表、脱糖矩阵、battle 与
> 覆盖矩阵，修订后约 670 行，经需求提出方 2026-11-11 签字保留单卡、不拆分。
> **主题来源**：需求侧在「现代化 OO 差距评估」之后提出的语法糖提案——
> `AppConfig::instance() into { .host = "0.0.0.0"; … }`，块内省略接收者名字。
> 关联：[language-spec.md](../../language-spec.md) §4.47（`$` 的既有绑定）、
> [phase24.md](../v0-PH-24/card.md)（range 初值）、[phase25.md](../v0-PH-25/card.md)（静态映射链）、
> [polymorphism.md](../../polymorphism.md)（胖指针与派发边界）、[roadmap.md](../../roadmap.md)。

---

## 1. 立项

### 1.1 编号与版本

**Phase 30**。按「版本 ↔ 阶段」规则，收口时 bump 到 **`v0.30.0`**；本卡阶段内
不 bump、不改 `CTC_VERSION`，实现若需重生成 golden 则用 patch 位。

> **发布注记（2026-11-11，用户授权）**：Phase 27–30 合并发布，`CTC_VERSION` 一次性推进到
> **`v0.30.0`**（跳过 `0.28.x` / `0.29.x`）；下方「本卡阶段内不 bump」是实施期约束，发布动作
> 已在收口后单独完成。

### 1.2 一句话目标

新增**语句形态**与**值形态**的接收者语境块：`<receiver> into { … }`，块内用 `.name`
访问接收者成员/方法、用 `$` 指代接收者自身，编译期完全脱糖为铺开的 C，不引入运行时。

### 1.3 范围

| # | 内容 |
| --- | --- |
| S1 | 上下文关键字 `into`：只在「表达式之后、紧跟 `{`」的位置识别；其余位置仍是普通标识符 |
| S2 | 语句形态 `expr into { stmt… };`（末尾 `;` 可省） |
| S3 | 值形态：声明初始化器 `T x = expr into { … };`、赋值右值 `x = expr into { … };`、`return expr into { … };` |
| S4 | `.name` 语法糖：无括号取字段；有括号按既有顺序解析方法（struct 方法 → trait impl → 静态映射，含 `.m.ct` 类型宿主与 shim） |
| S5 | `$` = 当前语境的自身；与 Phase 24 的 `$` **符号复用、绑定不同**（range 是当前下标值，见 §2.2） |
| S6 | 接收者只求值一次，按 value category 提升为 `__ct_recvN`（§2.3） |
| S7 | 诊断 L30-1–L30-7，编译路径与 `ct check` 共用解析期诊断 |
| S8 | 正例/负例夹具与 `check-ast.sh` 断言；生成物断言「接收者表达式恰好一次、无 `$`、不出现 `into {`」 |
| S9 | language-spec / tutorial / glossary / roadmap 中英文档 |
| S10 | 接收者可以是 `.m.ct` **类型宿主**（指针别名 / C 值结构体 / 标量 / 不透明句柄），含 `.shim.h` / `.shim.c`；命名空间宿主与接口值不支持（§2.7） |
| S11 | `$` 是可写左值（`own` 接收者除外）：`$ = expr` 接住「返回新值」的链式宿主方法；值宿主重绑提升量，指针接收者只重绑块内指针变量（§2.7 规则 5） |
| S12 | `into` 是后缀表达式：块结束后仍返回接收者，可继续接 `.m()` / `->f` / `.f` / `[i]`，也可连续接多段 `into`（§2.8） |

### 1.4 不做

| 不做的东西 | 一句话理由 |
| --- | --- |
| 嵌套接收者块 | 内层 `$` 指向哪层需要额外规则与诊断；先禁，出现真实需求再放开 |
| `with (expr) { … }` 形态 | 接收者作为函数参数需要括号；`into` 是后置词，形态更短（B30-1） |
| 裸形态 `expr { … }`（无关键字） | 与控制块视觉混淆、难 grep、诊断无法点名（B30-2） |
| 块嵌在任意子表达式中（如 `f(x into { … })`） | 提升语句的插入点不唯一；v1 只开「三个值位置 + 语句位置」的完整后缀链（§2.8） |
| 接口值 / 动态类型接收者 | `.name` 的字段与方法无法在编译期解析；与动态派发的「静态类型必须已知」同源 |
| `own` 接收者（AutoDrop） | `$ = …` 会经过旧值释放路径，双重释放 / 泄漏面未定；本相显式拒绝（L30-4），留待专用阶段 |
| 命名空间宿主的静态映射（`tick::Ticker`）作接收者 | 没有对象可绑定；`A::B::T.m(…)` 已能表达，`into` 无从谈起 |
| 匿名函数 / 块内新作用域语义 | 块与宿主函数同一作用域，不做闭包 |
| `const` / 文件作用域 `static` 初始化里的块 | 块内有语句，不是常量表达式 |
| 宏、属性、反射形式的替代语法 | 与零运行时、C 超集口径冲突 |

### 1.5 交付物

| # | 路径 | 作用 |
| --- | --- | --- |
| D1 | `docs/phases/v0-PH-30/card.md` | 本卡 |
| D2 | `selfhost/ct-ast/frontend/parse/Stmt.h.ct` | 语句形态与 `into` 识别 |
| D3 | `selfhost/ct-ast/frontend/parse/Expr.h.ct` | 值位置接入、接收者边界、`.name` 与 `$` 节点 |
| D4 | `selfhost/ct-ast/frontend/sym/Symbols.h.ct` | 接收者静态类型查询（复用 trait 派发的类型判定） |
| D5 | `selfhost/ct-ast/backend/emit/Emitter.h.ct` | 提升、`.name` 发射、`$` 替换、值形态结果 |
| D6 | `test/ast/` 正例 | 指针/左值/右值/方法/外呼/值形态、静态映射宿主（含 shim）、`into_chain` 四组对比样例、后缀链 |
| D7 | `test/ast/errors/` 负例 | L30-1–L30-7；L30-4 两条（interface / `own`），共八个夹具 |
| D8 | `selfhost/check-ast.sh` | 产物断言与负例文案/位置断言 |
| D9 | `docs/language-spec.md` / `docs/tutorial.md` / `docs/glossary.md` | 中英条目与 `$` 语义分列 |
| D10 | `docs/roadmap.md` | Phase 30 行与本卡索引 |
| D11 | `examples/29_into_block/` | 可运行样例：`into` 配置 + 后缀链 + `int into = 1;` 标识符兼容，带 `.expected.out` |

### 1.6 退出判据

| # | 判据 | 命令 / 锚点 |
| --- | --- | --- |
| E30-1 | 三类接收者（指针、左值值类型、右值值类型，含 C 宿主）与两种形态的正例构建、运行、输出逐字节匹配 | `bash selfhost/check-ast.sh` 的 Phase 30 块 `cmp -s` |
| E30-2 | 生成 C 中接收者表达式恰好出现 **1 次**；产物不含 `$`、不出现 `into {`（`int into = 1;` 的标识符用法不计入） | `grep -c` 计数断言 + `[ "$(grep -c 'into {' gen.c)" = 0 ]`（显式比较，避免 0 计数退出码为 1） |
| E30-3 | 七个 L30 诊断、八个负例夹具（L30-4 覆盖 interface / `own` 两例）各只有一条错误，位置与文案精确匹配 | `check-ast.sh` 的 `fixture|line:col|message` 表 |
| E30-4 | 既有 **1019** 条断言零回归；非本相 golden 逐字节不变 | `check-ast.sh` 汇总（分母 = 末行 `passed` 计数）；`check-goldens.sh`。1019 = Phase 29 收口实测；本相新增 50 条后为 1069，High-1 负例后 1071，Medium-2 正例后 1072，第三轮 `p30_chk` 补 `into_recv_reserved` 后 1073 |
| E30-5 | 11 道硬门禁全绿 | `bash selfhost/check-all.sh` 末行 |
| E30-6 | `ct check` 对八个负例夹具给出同一 L30 文案 | `ct check test/ast/errors/into_*.ct` |
| E30-7 | 文档门禁绿，Phase 30 状态与 roadmap 一致 | `python3 test/docs/check-docs.py` |
| E30-8 | 静态映射宿主（`.m.ct` + `.shim.h` / `.shim.c`）夹具 `ct build` 后运行输出逐字节匹配；生成物是裸 C 调用，无 wrapper / vtable | §3.2 的三个夹具：`153`（指针宿主）、`155`（值宿主）、`156`（标量 / C 拼写），各 `ct build` + `cmp -s` |
| E30-9 | §3.1 四组对比样例的两种写法运行输出一致；`into` 版与手写对照源归一化后逐字节相同 | 两侧同一命令归一化：`sed -E -e '/^\/\* Generated by /d' -e '/^#line /d' -e 's/__ct_recv[0-9]+/__ct_recvN/g' -e 's/recv_demo[0-9]+/__ct_recvN/g'`，再 `cmp -s`；夹具的手写侧变量名取普通标识符 `recv_demo0…`（`__ct_` 前缀保留给编译器），归一化后与 `into` 侧的提升量映射到同一占位符（§3.1 的 `cfg` / `b` / `f` 仅为示意） |
| E30-10 | 后缀链：块后接 `.m()` / `->field` / `[]` 与链上连续多段 `into` 的正例运行一致 | 后缀链 + 重复 `into` 夹具 |

### 1.7 依赖

| 依赖 | 说明 |
| --- | --- |
| 接收者静态类型子集 | **本相自建**，不依赖尚未落地的「类型检查档 1」：只需「接收者表达式静态类型 + 值/指针/`own` 类别」，工作量计入 §1.9 |
| 既有 trait 派发的类型判定 | `.m()` 复用「struct 方法 → trait impl（按 `use` 顺序取第一个）→ 静态映射」；多候选不新增歧义诊断，与块外一致（D30-19） |
| Phase 24 `$` | 符号复用、绑定不同：range 是当前下标值 `((int)k)`，本相是接收者；不新增第二个含义 |
| 28 / 29 | **无依赖**：不涉及泛型约束、泛型 struct 与容器 |

### 1.8 已知风险

| # | 风险 | 触发信号 | 缓解 |
| --- | --- | --- | --- |
| R1 | 提升丢值类别，`*p into { … }` 改成临时副本 | 指针/左值夹具运行结果不落回原对象 | 按类别提升（§2.3）；夹具断言原对象被改 |
| R2 | 接收者重复求值，工厂函数被调多次 | 计数侧效应的夹具输出 > 1 | 提升为 `__ct_recvN`，E30-2 硬断言 |
| R3 | `.name` 与局部变量同名时误解析 | 局部 `host` 存在时 `.host` 指错 | 前导点优先绑定接收者（D30-5），夹具覆盖 |
| R4 | `$` 的两种绑定被混写 | 文档把 range 下标与接收者写成同一语义 | §2.2 分列两种绑定；块外 `$` 沿用既有 `unexpected token`（`range_index_outside`），不新增 L30 文案、零 golden 变更 |
| R5 | `into` 作为普通标识符的既有代码被破坏 | C 代码里 `int into = 1;` 失败 | 上下文关键字；只在 `expr into {` 位置识别 |
| R6 | 值形态右值接收者的写入被丢弃 | `T x = expr into { … }` 后字段未变 | 值形态返回接收者本身（§2.4），E30-1 覆盖 |
| R7 | C 宿主没有成员表，`.field` 只能透传，拼错由 cc 报在生成 C 上 | 错误不指回 `.ct` 行 | 复用 `#line`；L30-5 只对已知成员表生效（§2.7） |
| R8 | `$ = …` 在 `own` 接收者上触发旧值释放路径 | 双重释放 / 泄漏 | 本相显式排除 `own` 接收者（L30-4）；V3/V6 改为「确认被拒」 |

### 1.9 代价估算

口径：新增行按 `git diff --shortstat` 的 insertions 计（含测试与文档，不含生成的 `.c`）；
三段构成 =「编译器层 / 夹具与样例 / 文档」，三者相加即本相净增，也是本表唯一的「分母」。
校准样本统一用 `git diff --shortstat <from>..<to>`（编译器层取 `-- selfhost/ct-ast`，文档取
`-- docs`）：

- Phase 19 `v0.18.0..db4cae4`：编译器 **838**（11 文件）/ 文档 61；
- Phase 21 `v0.20.0..v0.21.0`：编译器 **2185**（14 文件）/ 文档 2329；
- Phase 25 `v0.24.0..v0.25.0`：编译器 **304**（3 文件）/ 文档 296；
- Phase 26 `v0.25.0..v0.26.0`：全量 **1181**（107 文件），其中编译器 303（6 文件）/ 文档 496（5 文件）；
- Phase 28 `1c87fab~6..1c87fab`：编译器 **198**（4 文件）；
- Phase 29 `1c87fab..1877a95`：全量 **4726**（79 文件），其中编译器 2437（13 文件）/ 文档 498（4 文件）/ 夹具与样例 1407（56 文件）。

| 层 | 文件 | 估算（新增行） | 校准依据 |
| --- | --- | --- | --- |
| 解析 | `frontend/parse/Expr.h.ct`、`Stmt.h.ct` | 100–180 | Phase 25 编译器层 304 的三分之一量级；本相多「后缀块 + 位置判定」 |
| 接收者类型子集 | `frontend/sym/Symbols.h.ct`（或 parser 内联） | 120–200 | Phase 26 编译器层 303（含泛型符号）；本相只判 value category 与 `own` |
| 发射 | `backend/emit/Emitter.h.ct` | 120–200 | Phase 28 编译器层 198 的整量级；本相有提升与 `$` 改写 |
| 诊断 | `tool/diag/Diag.h.ct` + parser | 50–80 | 七条 L30 文案与位置 |
| **编译器小计** | | **390–660** | 介于 Phase 28 编译器层 198 与 Phase 19 编译器层 838 之间 |
| 夹具与样例 | `test/ast/148–164`、`test/ast/errors/`、`examples/29_into_block/` | 120–250 | Phase 29 夹具与样例 1407（56 文件） |
| 文档 | spec / tutorial / glossary / roadmap / 本卡 | 100–180 | Phase 25 文档 296、Phase 26 文档 496 |
| **合计** | | **610–1,090** | 低于 Phase 25 全量 1457、Phase 19 全量 1625；高于 Phase 28 编译器层 198 |

---

## 2. 语义

### 2.1 语法与解析边界

```c
/* 语句形态 */
AppConfig::instance() into {
    .host = "0.0.0.0";
    call_outer_function($);
    log_config(.host, $->port);
};

/* 值形态：初始化器 / 赋值 / return */
AppConfig *cfg = AppConfig::instance() into {
    .host = "0.0.0.0";
    .port = 8080;
};
```

- `into` 是**上下文关键字**，写法与 `foreach` 一致：词法仍是标识符，解析器在
  「一个 primary/postfix 表达式之后 + 下一个 token 为 `into` + 再下一个为 `{`」时进入块；
- 接收者表达式只接受 **primary/postfix 形态**（标识符、字段访问、调用、限定名、`$` 除外）。
  `a + b into { … }` 报 L30-2，不静默绑定到 `b`；
- 值位置仅三处：声明初始化器、赋值右值、`return`；其他位置出现 `into {` 报 L30-1；
- 语句形态末尾 `;` 可省（省掉时按空语句处理）。

### 2.2 `$` 与 `.name`

`$` 在两种语境里**同名不同绑定**：range 初值的 `$` 是生成序列的当前**下标值**
（§4.47 的 `((int)k)`，从 `start` 起），`into` 的 `$` 是**接收者本身**。两者都不是标识符、
不进符号表，但语义不能互相套用。

| 语境 | 绑定 | 能力 | 发射 |
| --- | --- | --- | --- |
| range 初值 `a..b(expr)` | 生成序列的当前下标值（从 `start` 起） | 只读整数；`&$` / `$++` 报错 | `((int)k)` |
| 接收者语境块 | 接收者表达式本身 | 按 C 左值规则；可 `&$`、`$->x`、作实参、`$ = expr`（`own` 接收者除外） | `__ct_recvN` 或 `(*__ct_recvN)` |

- `.name` 与 `$` 同源：`.name` = 「自身的成员」，`$` = 「自身」；
- `.name` **优先绑定接收者**，不与同名局部变量/参数竞争；带点的名字才走接收者；
- 名字解析顺序：字段 → struct 方法 → trait impl（按 `use` 顺序取第一个）→ **类型宿主静态映射**；
  多候选完全沿用块外规则（类型宿主沿用其既有 `ambiguous type-host map` 文案），本相**不新增
  歧义码**；只有无候选才报 L30-5；静态映射宿主的细则（shim、成员表、recipe 替换）见 §2.7；
- 块外 `$` 维持既有诊断 `unexpected token`（`range_index_outside` 已钉住），本相不新增 L30
  文案、不改既有 golden；
- L24-11（`the range index '$' is not a variable`）只约束 **range 语境**；进入 `into` 块后 `$`
  是接收者左值，`&$` / `$ = expr` 合法——本相**部分取代** L24-11 的适用范围，Phase 24 的三条
  定点检查与既有 golden 均不变。

### 2.3 接收者求值与 value category

接收者只求值一次，提升规则按表达式类别而定，**不得一律按值提升**：

| 接收者类别 | 提升 | `.name` | `$` | 静态映射实参 |
| --- | --- | --- | --- | --- |
| 指针 | `T *__ct_recvN = expr;` | `__ct_recvN->name` | `__ct_recvN` | `__ct_recvN` |
| 左值值类型 | `T *__ct_recvN = &expr;` | `__ct_recvN->name` | `(*__ct_recvN)` | `(*__ct_recvN)` |
| 右值值类型（仅值形态） | `T __ct_recvN = expr;` | `__ct_recvN.name` | `__ct_recvN` | `__ct_recvN` |

静态映射 recipe 的首个绑定参数是**值语义**，用最后一列替换；成员糖用 `.name` 列。两者不能混：
把 `int n` 的左值接收者按指针传给 recipe，会变成 `host_twice(&n)` 而不是 `host_twice(n)`。

若左值也按值提升，`*p into { .x = 1 }` 会改成临时副本而不是 `*p`，属静默错误。

### 2.4 值形态的结果

值形态的结果是**接收者本身**（Kotlin `apply` 语义），不是块内最后一条语句的值：

- 指针接收者 → 结果类型是指针；
- 值类型接收者 → 结果是（配置后的）值；左值接收者先原地修改，再把值复制给目标；
- 块内语句的值一律丢弃；块内允许 `return` / `break` / `continue`，它们作用于宿主函数
  与宿主循环（本块不建立函数作用域、不建立新的跳转边界）；
- 结果可继续接后缀（`.m()` / `->f` / `.f` / `[i]`）；块只决定接收者，链上后续调用的返回值
  才是整个表达式的值（§2.8）。

### 2.5 诊断

| 码 | 触发 | 文案（草案） |
| --- | --- | --- |
| L30-1 | `into {` 出现在不允许的语法位置（任意子表达式等） | `'into' block is not allowed here` |
| L30-2 | 接收者不是 primary/postfix 表达式（如 `a + b into`） | `'into' needs a variable, field or call on its left` |
| L30-3 | 接收者静态类型未知 | `cannot determine the receiver type of this 'into' block` |
| L30-4 | 接口值或 `own` 接收者 | `'into' cannot take an interface or 'own' receiver` |
| L30-5 | `.name` 在已知成员表上找不到成员/方法（歧义沿用既有文案） | `no member '<name>' on the 'into' receiver` |
| L30-6 | 裸语句形态（无后缀）的右值接收者（写入会丢弃） | `an 'into' statement needs a writable receiver` |
| L30-7 | 嵌套 `into` 块 | `nested 'into' blocks are not supported` |

常量/文件作用域初始化里的块：`initializer is not a constant expression`（复用既有诊断，
不新增码）。

### 2.6 与既有语法的关系

- `foreach` / `loop` / `if` 均以关键字开头，不冲突；
- `(Type){ … }` 是复合字面量，走既有「类型名 vs 表达式」判定，不受影响；
- `expr into { … }` 的首 token 是表达式，C 语法里该位置后接 `{` 原本非法，因此不破坏
  既有 C 代码；`into` 作标识符的代码也仍合法（上下文关键字）；
- `into` 是后置后缀：`}` 之后的 `.` / `->` / `[` 一律归块外（§2.8），不参与块内语句。

### 2.7 静态映射（含 shim）宿主

`.m.ct` 的类型宿主与 `into` 天然同构：两者都只依赖接收者的**静态类型**，都在调用点展开为裸 C，
都不产生 wrapper / vtable / 运行时。因此静态映射对象可以直接当接收者，**不需要新机制**；这也让
「块内 `.name`」与「块外 `recv.name`」保持同一套查找规则。

| 宿主形态 | 例子 | 作 `into` 接收者 | 说明 |
| --- | --- | --- | --- |
| 指针别名 / 不透明句柄 | `pub type FileHandle = struct ct_file *;` | ✅ | 指针类别；`.read(5)` → `ct_file_read(r, 5)` |
| C 值结构体 | `pub type CBuilder = struct Builder;` | ✅ | 左值/右值值类型；链式方法返回新值，用 `$ =` 接 |
| 内建 C 拼写 | `for type char *` / `int` / `double` | ✅ | 走同一 `type_key`；数组按既有规则 decay |
| 命名空间宿主 | `for namespace tick` | ❌ | 没有对象；写 `tick::Ticker.bump(2)` |
| 接口值 / 动态派发 | trait 变量 | ❌ | L30-4；字段与方法无法静态解析 |

规则：

1. `.m(args)` 走与块外完全相同的查找：struct 方法 → trait impl（按 `use` 顺序取第一个）→
   类型宿主；类型宿主多候选沿用既有 `ambiguous type-host map for method '<m>' ...`，不另立
   L30 码。
2. 方法必须带括号；无括号的 `.name` 按字段处理。CT 结构体有成员表，缺成员走 L30-5；
   **不透明 C 宿主没有成员表**，`.field` 原样发射 `recv->field`，由 C 编译器判定（`#line` 映回 `.ct`）。
3. recipe 的首个绑定参数在被提升的接收者上替换 **1 次**，用 §2.3 最后一列的值形态：
   指针 `ct_file_read(__ct_recv0, 5)`、左值值类型 `host_twice((*__ct_recv2))`、
   右值值类型 `builder_value(__ct_recv1)`。
4. 接收者已提升为变量，recipe 里对它的多次引用总是满足「实参可重复」的约束；`into` 因此
   放宽了 `s.trim().len()` 这类写法，而不是收紧。
5. `$` 是提升量的左值（`own` 接收者整体拒绝，见 L30-4）：值宿主 `$ = .add(1)` 重绑提升量；
   指针接收者的 `$ = other` 只重绑块内变量，**不写回**调用点的指针变量，需要在块外另行赋值。
6. shim 装配不变：消费者 `.c` 自动 `#include "<base>.shim.h"`，`ct build` 追加 `-I`，存在的
   `.shim.c` 进同一条 `cc` 行；`into` 不新增 shim 约定，也不改变 `--emit-map` 条目
   （仍是 `"static": true`、`"host": "type"`）。
7. 链式调用：只有**首个前导点**绑定接收者，链上后续 `.m()` 是普通 postfix，按前一步返回值的
   静态类型照常解析。因此块内 `.add(1).add(2)` 与块外 `b.add(1).add(2)` 语义完全一致，
   `into` 只是省掉了链头的接收者名字。

### 2.8 块结束后继续链式（后缀链）

`into` 的结果是接收者本身，所以它整体是一个**后缀表达式**：`}` 之后可以继续接 `.m(args)`、
`->field`、`.field`、`[i]`。块负责“进入语境配置对象”，出块后对象继续沿链往前推：

```c
int pos = open_file("a.txt") into {
    .write(9);
}->pos;

struct Builder b = builder_make(10) into {
    $ = .add(1);
}.add(2).add(3);

int len = read_line() into {
    .trim();
}.len();                  /* 静态映射宿主同样适用 */

AppConfig *cfg = AppConfig::instance() into {
    .host = "0.0.0.0";
} into {
    .port = 8080;
    printf("%s\n", $->host);   /* 第二段看到的仍是同一对象 */
};
```

展开（链头替换为接收者的值形态，块内语句提到宿主语句之前）：

```c
struct ct_file *__ct_recv0 = open_file("a.txt");
ct_file_write(__ct_recv0, 9);
int pos = __ct_recv0->pos;

struct Builder __ct_recv1 = builder_make(10);
__ct_recv1 = builder_add(__ct_recv1, 1);
struct Builder b = builder_add(builder_add(__ct_recv1, 2), 3);

AppConfig *__ct_recv2 = AppConfig::instance();
__ct_recv2->host = "0.0.0.0";
AppConfig *__ct_recv3 = __ct_recv2;
__ct_recv3->port = 8080;
printf("%s\n", __ct_recv3->host);
AppConfig *cfg = __ct_recv3;
```

规则：

1. **绑定方向**：`{` 前的表达式是接收者；`}` 后的后缀作用在块的结果（接收者）上；块内最后
   一条语句不会“漏”到块外。
2. **可以连续多段**：`a into { … } into { … }` 合法，等价于对同一对象连续进入两个语境；每段
   的接收者是上一段的结果（指针仍指向同一对象；值类型按 §2.3 提升，必要时产生一个临时副本，
   语义不变）。**嵌套**（块内再写 `into`）仍禁（L30-7），因为内层 `$` 的归属会歧义。
3. **位置**：允许出现在三个值位置（初始化器 / 赋值右侧 / `return`）与表达式语句；仍不允许
   作为任意子表达式（如 `f(x into { … }.m())`，L30-1），以保证提升语句的插入点唯一。
4. **可写性**：裸语句 `x into { … };`（无后缀）仍要求可写接收者（L30-6）；带后缀时是值表达式，
   右值接收者合法，如 `builder_make(10) into { … }.print();`。
5. **求值次数**：链头仍是提升量 `__ct_recvN`（左值值类型为 `(*__ct_recvN)`），不是原表达式；
   工厂函数只调用一次，链上第一个方法看到的正是块内修改后的对象；多段 `into` 按书写顺序
   依次提升。

---

## 3. 脱糖矩阵

```c
/* 语句形态，指针接收者 */
AppConfig *__ct_recv0 = AppConfig::instance();
__ct_recv0->host = "0.0.0.0";
call_outer_function(__ct_recv0);
log_config(__ct_recv0->host, __ct_recv0->port);

/* 值形态，右值值类型接收者 */
AppConfig __ct_recv1 = make_config();
__ct_recv1.host = "0.0.0.0";
AppConfig cfg = __ct_recv1;

/* 值形态，左值接收者 */
AppConfig *__ct_recv2 = &cfg2;
__ct_recv2->port = 8080;
cfg = *__ct_recv2;
```

静态映射宿主（`map trait … for type …`，含 shim）。源码：

```c
/* A. 指针宿主：pub type FileHandle = struct ct_file *; */
FileHandle f = open_file("a.txt") into {
    printf("tell %d\n", .tell());
    printf("read %d\n", .read(5));
};

/* B. 值宿主：pub type CBuilder = struct Builder;（方法返回宿主本身） */
struct Builder b = builder_make(10) into {
    $ = .add(1).add(2).add(3);
    printf("mid %d\n", .value());
};

/* C. 标量宿主：map trait IntOps for type int */
int n = 21;
n into {
    printf("twice %d\n", .twice());
};
```

展开：

```c
/* A */
struct ct_file *__ct_recv3 = open_file("a.txt");
printf("tell %d\n", ct_file_tell(__ct_recv3));
printf("read %d\n", ct_file_read(__ct_recv3, 5));
FileHandle f = __ct_recv3;

/* B */
struct Builder __ct_recv4 = builder_make(10);
__ct_recv4 = builder_add(builder_add(builder_add(__ct_recv4, 1), 2), 3);
printf("mid %d\n", builder_value(__ct_recv4));
struct Builder b = __ct_recv4;

/* C：左值值类型，recipe 拿的是值不是指针 */
int *__ct_recv5 = &n;
printf("twice %d\n", host_twice((*__ct_recv5)));
```

三例都不生成 wrapper / vtable / 盒装接口值：`.read` / `.add` / `.value` / `.twice` 在调用点消失，
产物与手写 `ct_file_read(f, 5)`、`builder_add(b, 1)`、`host_twice(n)` 一致。

### 3.1 可读性对比样例（`into` × 链式）

本节四组样例同时是**文档示例与夹具**（`test/ast/160–163`）：同一逻辑各写两遍，断言运行输出
一致；生成 C 经 E30-9 的归一化命令（去 banner / `#line`，并把 `__ct_recvN` 与 `recv_demoN`
折叠到同一占位符）后逐字节相同。**夹具**的手写侧把接收者变量命名为普通标识符 `recv_demo0…`
（`__ct_` 前缀保留给编译器），归一化后与 `into` 侧的提升量对齐；下文 `cfg` / `b` / `f`
只是可读性示意，不是夹具里的实际变量名。
对比口径是**接收者名字出现次数**与**用户可见的临时变量 / 自赋值**，不是行数——`into` 省掉的
是重复的主语，不是把语句压成一行。

**A. 字段配置 + 外部调用（指针宿主）**

```c
/* 手写：主语 cfg 出现 5 次 */
AppConfig *cfg = AppConfig::instance();
cfg->host = "0.0.0.0";
cfg->port = 8080;
validate_config(cfg);
register_shutdown(cfg, cfg->port);
```

```c
/* into：主语出现 1 次，动作按顺序排列 */
AppConfig *cfg = AppConfig::instance() into {
    .host = "0.0.0.0";
    .port = 8080;
    validate_config($);
    register_shutdown($, .port);
};
```

**B. by-value 链式（`$ =` 接整条链）**

```c
/* 手写：临时变量 + 自赋值 */
struct Builder b = builder_make(10);
b = b.add(1).add(2).add(3);
return b;
```

```c
/* into：无用户可见临时变量、无自赋值 */
return builder_make(10) into {
    $ = .add(1).add(2).add(3);
};
```

生成物：`return` 前只有一次提升与一次嵌套调用
`__ct_recv0 = builder_add(builder_add(builder_add(__ct_recv0, 1), 2), 3);`。

**C. 句柄连续操作（生命周期动作留在块外）**

```c
/* 手写：主语 f 出现 4 次 */
struct ct_file *f = open_file("a.txt");
int n = ct_file_read(f, 5);
ct_file_write(f, n);
printf("tell %d\n", ct_file_tell(f));
close_file(f);
```

```c
/* into：块只描述“对 f 做什么”，close 留在块外 */
struct ct_file *f = open_file("a.txt") into {
    int n = .read(5);
    .write(n);
    printf("tell %d\n", .tell());
};
close_file(f);
```

**D. 块后继续后缀链（`into` 作为后缀表达式）**

```c
/* 手写：临时变量只为读一个字段 */
struct ct_file *f = open_file("a.txt");
ct_file_write(f, 9);
int pos = f->pos;
```

```c
/* into + 后缀链：配置完直接沿链读字段 */
int pos = open_file("a.txt") into {
    .write(9);
}->pos;
```

```c
/* 链式宿主：块内接第一跳，块后继续推 */
struct Builder b = builder_make(10) into {
    $ = .add(1);
}.add(2).add(3);
```

| 组 | 接收者名（前 → 后） | 用户可见临时变量 | 自赋值 | 生成 C（归一化后） |
| --- | --- | --- | --- | --- |
| A | 5 → 1 | 0 → 0 | — | 逐字节相同 |
| B | 4 → 0 | 1 → 0 | 1 → 0 | 逐字节相同 |
| C | 4 → 1 | 0 → 0 | — | 逐字节相同 |
| D | 2 → 0 | 1 → 0 | — | 逐字节相同 |

两者配合的读法是「**主语只出现一次，动词按顺序排**」：块内每行以 `.` 开头，视觉上天然对齐；
链式负责把同一主语的连续变换串成一个表达式，`into` 负责把不同类动作（字段写入、方法、
外部函数调用）收进同一个语境。B / D 两组收益最大：手写版的 `b = b.add(…)` 自赋值、
只为读一个字段而引入的临时变量，在 `into` 版里都消失了，块结束后还能继续沿链往前推。

### 3.2 样例覆盖矩阵

编号自 **148** 起（`142`–`147` 已被 Phase 29 / 26 的夹具占用）；负例放 `test/ast/errors/`，按名字而非编号。
每行都必须有夹具与门禁归属，不允许「只在正文里举例、没有断言」。

| 角度 | 正例 / 夹具 | 负例 | 门禁 |
| --- | --- | --- | --- |
| 指针 × 字段 × 语句 | `148` | — | `check-ast` |
| 指针 × struct 方法 × 值 | `149` | — | `check-ast` |
| 左值值类型 × 方法 × 值 | `150` | — | `check-ast` |
| 右值值类型 × 方法 × 值 | `151` | — | `check-ast` |
| 指针 × trait impl 方法 | `152` | — | `check-ast` + `ct check` |
| 类型宿主 `.m.ct` × 指针 × 方法 | `153` | — | `ct build` + `cmp -s`（E30-8） |
| 类型宿主 + `.shim.c` | `154` | — | `ct build` + `cmp -s`（E30-8） |
| 值宿主 × `$ =` × 后缀链 | `155` | — | `ct build` + `cmp -s`（E30-8 / E30-10） |
| 内建标量 / C 拼写（`int`、`char *`） | `156` | — | `ct build` + `cmp -s`（E30-8） |
| 连续多段 `into` | `157` | — | `check-ast` |
| `break` / `continue` / `return` 穿透 | `158` | — | `check-ast` |
| 接收者只求值一次 | `159` | — | `grep -c` + 运行输出 |
| 可读性对比 A–D（§3.1） | `160–163` | — | 双源同输出 + 归一化 `cmp`（E30-9） |
| 位置 / 任意子表达式 | — | `into_not_position` | `check-ast` + `ct check` |
| 接收者非 primary/postfix | — | `into_receiver_expr` | 同上 |
| 接收者静态类型未知 | — | `into_unknown_type` | 同上 |
| 接口接收者（L30-4） | — | `into_interface` | 同上 |
| `own` 接收者（L30-4） | — | `into_own` | 同上 |
| 已知成员表缺成员 | — | `into_no_member` | 同上 |
| 裸语句右值接收者 | — | `into_rvalue_statement` | 同上 |
| 嵌套块 | — | `into_nested` | 同上 |
| 块外 `$` | — | 既有 `range_index_outside` | `check-ast`（零改动，沿用 `unexpected token`） |
| `into` 作标识符 | `examples/29_into_block` 的 `int into = 1;` | — | `ct build` + 运行 |

八个负例夹具对应七条 L30 文案（L30-4 覆盖 interface / `own` 两例）；`examples/29_into_block` 同时
承担 D11 的可运行样例。

---

## 4. 决策

| 编号 | 决策 | 判据 |
| --- | --- | --- |
| D30-1 | 用**后置关键字 `into`**，不用 `with` | `with` 在 Kotlin/Swift 都是函数，需要括号传参；`into` 直接吃前面的表达式（B30-1） |
| D30-2 | `into` 是**上下文关键字** | C 里 `into` 是合法标识符；全局保留会破坏 C 超集（Z3 / Z6） |
| D30-3 | 不支持裸形态 `expr { … }` | 可 grep、可诊断、不与控制块混淆（B30-2） |
| D30-4 | `$` 复用为「当前语境的自身」 | 与 Phase 24 的 `$` **符号复用、绑定不同**（range = 当前下标值，本相 = 接收者）；`$` 不是合法 C 标识符，比 `self` 安全（B30-3） |
| D30-5 | `.name` 优先绑定接收者 | 前导点是显式标记，消除 Pascal/D `with` 的遮蔽问题 |
| D30-6 | 接收者只求值一次，按 value category 提升 | 工厂有副作用；左值不得退化成副本（R1 / R2） |
| D30-7 | 值形态返回接收者本身 | 配置对象的用例要求结果就是它（B30-4） |
| D30-8 | 值位置只开初始化器 / 赋值 / `return` | 控制优先级与诊断面；其余位置的 `into {` 报 L30-1 |
| D30-9 | 禁止嵌套块 | `$` 的归属会出现二义；先禁 |
| D30-10 | 接口值 / `own`（AutoDrop）接收者拒绝 | 接口字段与方法无法静态解析；`own` 的 `$ =` 会经过旧值释放路径，双重释放 / 泄漏面未定（L30-4） |
| D30-11 | 语句形态要求可写接收者 | 右值写入会静默丢弃；值形态才允许右值 |
| D30-12 | 块不建立新作用域、不建立跳转边界 | 它是语句序列，不是闭包；`return` 语义与宿主函数一致 |
| D30-13 | **静态映射类型宿主**（含 `.shim.h` / `.shim.c`）可作接收者 | 两者都只依赖静态类型、都在调用点展开；不支持会让 `.name` 在块内外语义不一致（B30-6） |
| D30-14 | recipe 的接收者实参用**值形态**（左值值类型 `(*r)`），成员糖用 `->` / `.` | recipe 的绑定参数是值语义；传 `&r` 会把 `host_twice(n)` 变成 `host_twice(&n)`（§2.3） |
| D30-15 | `$` 是可写左值（`own` 接收者除外）；`$ = expr` 只重绑块内提升量 | 值宿主的链式方法返回新值（`builder_add`），没有 `$ =` 就无法用 `into` 配置它 |
| D30-16 | 命名空间宿主不可作接收者 | 没有对象；`A::B::T.m(…)` 已达意，`into` 无绑定目标 |
| D30-17 | `into` 是后缀表达式，结果为接收者，可继续接 `.m()` / `->f` / `.f` / `[i]`，也可连续多段 `into` | 「进入语境、出来仍是我」；块后接链才能把配置与后续读取写成一条表达式；多段只是同一后缀的重复应用，无需额外限制 |
| D30-18 | `$ = expr` 在**非 `own`** 的值宿主与指针接收者上都开放：值宿主重绑提升量，指针只重绑块内指针变量（§2.7 规则 5）；`own` 接收者整体拒绝 | 与 L30-4 同一条边界；不让释放语义在语法糖里隐式发生 |
| D30-19 | `.name` 多候选完全沿用块外规则，不新增歧义码 | 同一表达式在块内外的解析结果必须一致，否则 `into` 会改变语义（B30-6） |

---

## 5. Battle 记录

### B30-1 `into` vs `with`

- **`with` 派**：Kotlin `with(x) { … }`、Swift `with` 辅助函数心智成熟，读者零成本。
- **`into` 派**：两者都是**函数**，需要括号与参数位置；本构造是后置词，接收者就是前面的
  表达式，`with` 会迫使写法变成 `with (expr) { … }`，多一层括号与一个参数槽。
- **裁决**：`into`。判据是「形态贴合」：本构造不是函数调用，不应借用函数形态；
  词义上把 `into` 定义为「进入接收者语境」，不取 Rust `Into` 的转换义。

### B30-2 关键字 vs 裸形态

- **裸形态派**：`expr { … }` 更短，省一个词。
- **关键字派**：可 grep、诊断能点名「接收者语境块」、不与 `if/loop` 块视觉混淆；
  且裸形态在 `a + b { … }` 这类边界上无法给读者明确提示。
- **裁决**：关键字。判据是可维护性（N4）压过每处少 5 个字符。

### B30-3 `$` vs `self` / `this`

- **`self`/`this` 派**：主流语言心智直接。
- **`$` 派**：CT 是 C 超集，`self`/`this` 都是合法 C 标识符，保留为关键字会破坏既有代码；
  `$` 在 C 里非法，作 sigil 零冲突；且 Phase 24 已把 `$` 用作 range 的当前下标值，
  复用同一符号比引入第二个 sigil 更省心智（绑定不同，§2.2）。
- **裁决**：`$`。判据是 1.0 兼容与语义统一。

### B30-4 值形态返回接收者 vs 最后一条语句的值

- **最后值派**：更像 Rust 块 / Kotlin `run`，表达力更强。
- **接收者派**：用例是「构造 + 配置 + 交出」，返回接收者才让 `T x = expr into { … }` 成立；
  返回最后值会迫使读者在块尾写 `$`，反而更啰嗦。
- **裁决**：接收者。判据是目标用例的直接性；需要最后值时用普通语句块。

### B30-5 按类别提升 vs 一律按值提升

- **一律按值派**：实现简单，一个 `T __ct_recvN` 走天下。
- **按类别派**：左值/指针接收者的写入必须落回原对象，否则 `*p into { .x = 1 }` 静默失效。
- **裁决**：按类别。判据是语义正确性优先于实现便利。

### B30-6 只支持 CT struct vs 静态映射宿主同权

- **只支持 CT struct 派**：成员表只在编译器里已知，`.name` 能严格校验；实现面更小。
- **同权派**：`.name` 应只依赖**静态类型**，不应依赖「这个类型是谁声明的」；否则同一个
  `.read(5)` 在 `into` 内外行为不同。静态映射（含 shim）正是 CT 与 C 互操作的主场景，
  把它排除会让新语法在最需要的地方不可用。
- **裁决**：同权。不透明 C 宿主没有成员表，`.field` 交给 C 编译器判（`#line` 映回 `.ct`）；
  方法查找、歧义、recipe 替换全部复用既有路径（D30-13 / D30-14）。

### B30-7 `into` 与链式编程的协同

- **独立看待派**：`into` 解决「配置一个对象」，链式解决「连续变换」，是两个特性。
- **协同派**：两者叠加时收益最大——块内首跳省掉接收者名字（`.add`），后续跳保持链式
  （`.add(1).add(2)`），by-value 宿主再用一条 `$ =` 接住整条链；读者看到的是
  「对谁、做什么」，而不是重复的对象名与中间变量。
- **裁决**：协同。示例：`struct Builder b = builder_make(10) into { $ = .add(1).add(2).add(3);
  printf("%d", .value()); };`，展开为一次嵌套的三层 `builder_add` 调用，无中间变量、无 wrapper。

---

## 6. 切片

| 切片 | 内容 | 出口 |
| --- | --- | --- |
| S0 | 词法/解析识别 `into` 与两种形态；只支持指针接收者与 `.field` | 正例 1 条 + L30-1/L30-2 |
| S1 | `.method(args)` 解析、`$`、外部函数实参 | 正例 2–3 条 |
| S2 | 左值/右值接收者与按类别提升 | 正例覆盖三类接收者 |
| S2b | 静态映射宿主（类型宿主 + shim）与 `$ =` 接链 | `ct_file` / `Builder` / `int` 三夹具运行；E30-8 |
| S3 | 值形态（初始化器/赋值/`return`） | 正例 + 类型不匹配负例 |
| S3b | 后缀链：块后接 `.m()` / `->f` / `.f` / `[i]`，以及连续多段 `into` | 后缀链 + 重复 `into` 夹具；E30-10 |
| S4 | 诊断收口、文档、golden 与门禁 | E30-1–E30-10 |

---

## 7. 与 28 / 29 的关系

- 28/29 解决类型系统与数据建模（约束泛型、泛型 struct、内置容器）；本相只改语句形态
  与名字解析，**不引入任何运行时**，产物与手写 C 同构；
- 无依赖关系：本相可在 28/29 之后或并行立项；共用 parser/emitter 文件时注意合并次序；
- 本相不改 `foreach` 容器协议，也不改 `$` 在 range 初值中的既有实现。

---

## 8. 待验证

| # | 问题 | 验证方式 |
| --- | --- | --- |
| V1 | `into` 作为标识符的既有 C/CT 代码是否全部仍合法 | 全仓 `\binto\b` 扫描 + 一个 `int into = 1;` 夹具 |
| V2 | 接收者类型判定的最小子集能否复用 trait 派发路径 | 先做 S0 探针，统计需要新增的类型查询点 |
| V3 | 值形态在 `own` / `Drop` 交互下的行为 | 只验证「被拒」：`own` 接收者命中 L30-4，不进入释放路径 |
| V4 | `ct check` 与编译路径的诊断一致性 | 八个负例夹具双模式断言 |
| V5 | 不透明 C 宿主的 `.field` 透传能否经 `#line` 把 cc 报错映回 `.ct` | 拼错字段的 shim 夹具 + 生成 C 的 `#line` 断言 |
| V6 | `$ = …` 与 `own` / AutoDrop 的交互（重绑是否触发旧值释放） | 本相已排除 `own` 接收者（D30-18）；夹具断言 `into_own` 报 L30-4 |
| V7 | 类型宿主 + `.shim.c` 的组合（现有 `.shim.c` 样例只有命名空间宿主） | 补一个 type host + `.shim.c` 夹具并计入 E30-8 |
| V8 | `}` 后后缀与块边界的解析（`into { … }.m()` 的 `.m()` 必须归块外） | 后缀链正例 + `f(x into {…}.m())` 负例 |
| V9 | E30-9 的归一化命令对 banner / `#line` / 提升量编号是否足够稳定 | 对四组对照各跑两次，`diff` 为空 |

---

## 9. 变更记录

> 下表按**当时编号**记录：早期行里的 `E8` / `E9` / `E10`、`L30-8` / `L30-9` 已被后续修订行
> 取代（现为 `E30-8` / `E30-9` / `E30-10`，嵌套诊断重编号为 `L30-7`）；立项行「`$` 统一为
> 当前成员」也已由 D30-4 的「符号复用、绑定不同」取代。

| 日期 | 变更 |
| --- | --- |
| 2026-11-11 | 立项：`into` 后置上下文关键字、`$` 统一为当前成员、值/语句两形态、按 value category 提升 |
| 2026-11-11 | 追加：静态映射类型宿主（含 shim）可作接收者；recipe 接收者用值形态；`$` 可写接链；D30-13–D30-16、B30-6、E8、V5–V7 |
| 2026-11-11 | 补充链式协同：只有首个前导点绑定接收者，B30-7 与 §2.7 规则 7 |
| 2026-11-11 | 新增 §3.1 三组可读性对比样例（A 字段配置 / B by-value 链 / C 句柄操作），D6 与 E9 落为夹具与判据 |
| 2026-11-11 | `into` 升为后缀表达式：结果返回接收者，块后可继续接 `.m()` / `->f` / `.f` / `[i]`；新增 §2.8、D30-17、E10、V8，§3.1 增 D 组对比 |
| 2026-11-11 | 撤销「一条链最多一个 `into`」：允许连续多段 `into`，删除 L30-9；嵌套仍禁（后重编号为 L30-7） |
| 2026-11-11 | 登记 Medium：L24-11 只约束 range 语境，`into` 块内 `&$` / `$ = expr` 合法，属部分取代（§2.2） |
| 2026-11-11 | 按独立评审修订：E 编号统一为 `E30-n`；E30-2 限定为「无 `into {` 关键字序列」；L30-1 去掉「后不是 `{`」触发；L30-7（块外 `$`）作废、沿用既有 `unexpected token`；E30-4 基线统一为 1019；类型检查档 1 改为本相自建接收者子集；`own` 接收者显式排除（L30-4 / D30-18）；E30-3 去掉旧编译器红证判据；E30-9 补归一化命令；`$` 两种绑定分列；`.name` 多候选沿用块外规则（D30-19）；新增 §1.9 代价估算与 §3.2 覆盖矩阵（夹具 148+、`examples/29_into_block/`）；补 G4 deviation |
| 2026-11-11 | 二次复核：E30-4 基线统一为 **1019**（Phase 29 收口实测）；D30-18 与 §2.7 规则 5 对齐（值宿主 / 指针接收者均可 `$ =`，仅 `own` 拒绝），S11 / §2.2 / D30-15 加「非 `own`」限定；E30-9 夹具手写侧固定 `recv_demo0…`（§3.1 名字仅为示意；初版曾用 `__ct_recv0…`，收口按 §10.1 改回普通标识符）；§2.1 补 `{` 限定；E30-2 删「关键字节点」半句并写明 `[ "$(grep -c …)" = 0 ]`；E30-3 删失效的 §9 括注；§1.9 改为可复现区间（P28 198 / P26 1181 / P29 4726）并把「三段分母」改为「三段构成」 |
| 2026-11-11 | 收口评审 NO-GO 勘误：见 §10（High-1 撤 `__ct_recv` 白名单、High-2 锚点回退 1.0.0、Medium-1 基线统一 1019、Medium-2 补块后 `[i]` 正例、Low 路径归一） |

## 10. 收口评审勘误（2026-11-11）

> 本节只记录勘误、回退与夹具修正，**不修改任何 E30-n / L30-n / D30-n 的原文**。

### 10.1 High-1：撤掉 `__ct_recv` 白名单

- 事实：第一轮实现为了手写侧能命名 `__ct_recv0`，在 `Symbols.h.ct` 给 `reserved_name()`
  开了 `__ct_recv<digits>` 例外，并让 `ParseSupport.h.ct` / `Parser.h.ct` 的声明检查改走该函数。
  这是让语言迁就夹具，必须撤回。
- 修法：`reserved_name()` 恢复为 `__ct_` 前缀全保留；两处解析器检查也恢复为直接前缀判断。
- 夹具：§3.1 四组的手写侧改用普通标识符 `recv_demo0…`；E30-9 的归一化命令增加
  `s/recv_demo[0-9]+/__ct_recvN/g`，与丙侧 `s/__ct_recv[0-9]+/__ct_recvN/g` 映射到同一占位符。
- 判据状态：**E30-9 原文未动**，实质要求仍是「归一化后逐字节相等」；改变的只是手写侧可以使用的
  标识符与归一化命令的两条替换，属夹具层勘误，不是判据放宽。
- 新增负例 `test/ast/errors/into_recv_reserved.ct`：`int __ct_recv0 = 7;` 必须报
  `identifier '__ct_' is reserved for the compiler`，并由 `check-ast.sh` 主门禁看住。

### 10.2 High-2：规范锚点退回已发布版本

- 事实：`2fa1b4e`、`5f82fae` 两条“机械刷新”把 `AGENTS.md` 的 spec pin 先后追到
  1.1.0 / 1.3.0 / 1.4.0，但这些版本只存在于 `~/trae-ws/.ai-engineering` 的**工作树**，
  外部仓 HEAD 仍是 1.0.0。`check-docs.py` 对工作树做哈希，`spec pin: ok` 只证明与脏树一致。
- 修法：pin 退回已发布版本
  `1.0.0` / `93a8e968f76cefd5151e60b3d3c476a023910fa92dc768731467d1fa66aa2b67`；
  `check-docs.py` 改为读取外部仓 `HEAD` 的规范内容做摘要（git 不可用才回退工作树），
  让 `spec pin: ok` 重新表示“与已发布版本一致”。
- 记录：上面两条机械刷新均视为已回退的错误中间态，不作为有效变更保留。

### 10.3 Medium-1：E30-4 基线统一为 1019

- 事实：`948` / `962` / `972` 三个数字在卡片里互相打架，真正的 Phase 29 收口实测是
  **1019**（`check-ast.sh` 末行 passed）。
- 修法：E30-4 与变更记录统一写 **1019**；本相新增 50 条后为 **1069**，High-1 新增
  `into_recv_reserved` 负例后为 **1071**，Medium-2 的 164 正例后为 **1072**。
- 判据语义未变，仍是「既有断言零回归、非本相 golden 不变」；这次只是把分母改对。

### 10.4 Medium-2：补「块后接 `[]`」正例

- 事实：判据与 §2.8 都要求 `into { … }[i]` 这种后缀链，但原有夹具只覆盖了
  `.m()` / `->field` / 连续 `into`，没有 `[i]`。
- 修法：新增 `test/ast/164_into_index`（`char *s` 接收者，块内 `$ = "world"`，
  块后 `[1]` 读到 `o`），进 `check-ast.sh` 主夹具循环，完成 build + run + `cmp -s`。
- 不新增判据，E30-10 原文仍是「后缀链与连续多段 `into` 正例」。

### 10.5 Low：样例路径归一

- 事实：D11、§3.2 与变更记录里残留旧样例路径，与实际样例目录不一致。
- 修法：全部改为 `examples/29_into_block/`；夹具范围同步为 `test/ast/148–164`。
- 样例本身未改，仍在 `test/run.sh` 真门禁里。

### 10.6 第三轮复核：E30-9 文本与门禁对齐

- 事实：E30-9 判据行与 §3.1 仍写「手写侧变量名同样取 `__ct_recv0…`」，归一化命令也只列了
  `s/__ct_recv[0-9]+/__ct_recvN/g`；按卡片原文复现会与真实门禁不符（High-1 之后手写侧已改为
  `recv_demo0…`，门禁命令多了 `s/recv_demo[0-9]+/__ct_recvN/g`）。
- 修法：E30-9 与 §3.1 的命名改为 `recv_demo0…`，归一化命令补上 `recv_demo` 一条替换；变更记录
  里「手写侧固定 `__ct_recv0…`」的旧表述同步订正为 `recv_demo0…` 并注明由来。
- 判据语义未变：E30-9 的实质要求仍是「归一化后逐字节相等」，这次只是让卡片文本与实际门禁一致。
- 顺带：`p30_chk` 补上 `into_recv_reserved` 的 `ct check` 路径（`check-ast.sh` 断言数 1072 → **1073**）；
  `check-docs.py` 的 `published_spec()` 在 git 不可用回退工作树时打印一行提示，避免静默降级。
