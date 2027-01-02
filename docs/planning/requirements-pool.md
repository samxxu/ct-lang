# 需求池

> **位置与字段**：按 `AGENTS.md` §6.1 / P-3。`what` / `why` / `priority` / `status` / `owner` /
> `last-touched` 七项必填；`block` 为空表示未阻塞。
> **状态词**：`open` / `planned` / `in-phase` / `dormant` / `rejected` / `done`（P-4）。
> **纪律**：条目只写「做什么、为什么、优先级」，不写实现方案；实现方案在
> `docs/design/phase*-draft.md`，排期在 `docs/roadmap.md`。
>
> **2026-12-07 重排**：`v1-PH-2` 已结项，原挂该 phase 的 `planned` 条目逐条复核：
> 有测试/源码证据的置 `done`（JSACCESS-1、INDEX-1、FUNCTOR-1、ADT-PATTERN-1、CI-1、
> CI-2、CAP-1、STRICT-1、TYPE-1、CHARSTR-1、POINTERFREE-1、STRVIEW、MEM-2）；
> `REQ-PKG-CSTD-1` 的 A 路已随 PKG-26 在 1.3.2 交付，只剩 C 路待锁 schema；
> `REQ-ABI-2` 触发式；`REQ-VARARG-SLICE-1` **已于 2026-12-07 rejected**（改回 `min(T,T)` + `min_all(T[])`）。
> 当前排期见 [roadmap](../roadmap.md) 的 `1.3.6` / `1.3.7` 行；REF-3 O0 并行、O1 在 patch 收口后；REQ-ABI-2 等触发式项见各自条目。

## REQ-L1 — 自定义类型的 `[]` 下标语法

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-L1` |
| `what` | 允许自定义 struct 在 `impl` 中声明签名匹配的 `get` / `set` 后使用 `obj[key]` / `obj[idx]` 下标语法，由编译器展开为对应方法调用；类型未声明该协议时是编译期硬错，错误信息必须指名类型。 |
| `why` | Agent 内核与 Rill DSL 的 JSON/参数表需要在自定义容器上写 `env["key"]`、`args[i]`；今天只有 `Vec` / `Map` 有下标糖，用户类型只能写 `env.get("key")`，把宿主语言的容器习惯泄漏进上层 DSL，也让「换容器实现」变成调用点改写。该语法只做方法调用的语法糖，零运行时，符合 Z1/Z3。 |
| `priority` | `P0` |
| `status` | `done`（v0-PH-52 方案 A，v0.52.0；只主张单层字符串键，`v[0]` 的已知洞见 `REQ-JSACCESS-1` 与 `REQ-INDEX-1`） |
| `owner` | REQ（待指派） |
| `last-touched` | 2026-11-15 |
| `block` | 空（未阻塞） |

> **落地口径（2026-11-15 回填）**：v0-PH-52 按方案 A 交付，夹具以 `p52_*` 命名（`p52_read` / `p52_generic` /
> `p52_write` / `p52_c_passthrough` / `p52_str_only` / `p52_private` / `p52_subscript.sh`），下表 A1–A7 里
> `233_*` / `L1_*` 的旧命名未采用；判据内容由 `test/ast/p52_*` 与 `check-ast.sh` 的对应断言覆盖。
> `v[0]` 不在方案 A 的验收面内，已拆到 `REQ-JSACCESS-1` 与 `REQ-INDEX-1`。

### 验收判据（每条带命令）

| # | 判据 | 命令 / 锚点 |
| --- | --- | --- |
| A1 | 非泛型 struct 定义 `int get(int)` 后，`b[1]` 发射为 `b.get(1)`，生成 C 可编译并运行 | `./selfhost/check-ast.sh 2>&1 \| grep -F "ok    233_custom_index_read"` |
| A2 | 泛型实例 `Box<int>` 定义 `get` 后同样展开，错误/产物不残留 `Box_int` 之外的模板名 | `./selfhost/check-ast.sh 2>&1 \| grep -F "ok    235_custom_index_generic"` |
| A3 | `void set(int, int)` 存在时，语句 `b[1] = 9;` 发射为 `b.set(1, 9)`，且 `b[1]` 读回 `9` | `./selfhost/check-ast.sh 2>&1 \| grep -F "ok    234_custom_index_write"` |
| A4 | 未声明 `get` 的 struct 下标是编译期硬错，文案指名类型，且不落 `.c` | `./selfhost/check-ast.sh 2>&1 \| grep -F "L1_1_no_get"` |
| A5 | `get` 存在但 `set` 缺失时，写形态是编译期硬错，文案指名类型与缺失方法 | `./selfhost/check-ast.sh 2>&1 \| grep -F "L1_2_no_set"` |
| A6 | `Vec` / `Map` 既有下标语义与 L31-3/L31-4 文案零变化 | `./selfhost/check-ast.sh 2>&1 \| grep -F "L31_3_vec_assign"` |
| A7 | C 数组与指针下标语义不变（`int a[3]; a[0]`、`int *p; p[0]`） | `./selfhost/check-ast.sh 2>&1 \| grep -F "ok    236_custom_index_c_passthrough"` |
| A8 | 全量门禁零失败、自举 fixpoint 通过 | `./selfhost/check-ast.sh 2>&1 \| tail -3` |

### 负例（必须各有一条独立夹具）

| 编号 | 输入 | 预期红 |
| --- | --- | --- |
| L1-1 | `struct X { int n; }`，读写 `x[0]`，无 `get` / `set` | 编译期硬错，指名 `X` |
| L1-2 | 只有 `get`，写 `x[0] = 1;` | 编译期硬错，指名 `X` 与缺失的 `set` |
| L1-3 | `get` / `set` 参数个数不匹配 | 编译期硬错，指名 `X` 与期望参数个数 |
| L1-4 | `get` / `set` 声明为 `static` | 编译期硬错，指明必须是实例方法 |
| L1-5 | `x[0] += 1;`、`x[0]++;`、`&x[0]` | 编译期硬错，提示只支持 `=` / 不能取地址 |
| L1-6 | 右值是 `own` / `borrow` 变量：`x[0] = own_v;` | 编译期硬错，禁止把所有权/借用值交给自定义 `set` |
| L1-7 | 接收者是右值：`make()[0] = 1;` | 编译期硬错，写形态要求左值接收者与语句位置 |

### 范围外（本条目不做）

- 不做 `+` / `==` / `()` 等其他运算符重载；只做 `[]`。
- 不改 `Vec` / `Map` 的布局、生成代码或既有诊断。
- 不放宽 L29-11（容器不装 `own` / `borrow` 值）与 L29-13（容器不装带 vptr 的实体）。
- 不接受 trait 提供的 `get` / `set`；只认 `impl` 的固有方法。
- 不做 `set`-only 类型：读形态是写形态的解析前置，v1 要求 `get` 存在。
- 不做参数/返回类型的完整兼容检查；v1 只校验方法名、参数个数、非 `static`，类型错误仍由 C 编译器兜底（与 `ct check` 的 opt-in 边界一致）。
- 不做文件作用域/常量初始化器里的自定义下标。

### 来源

外部提案 L1（Agent 内核 + Rill DSL，2026-11-13 研判）。同批 L2/L6/L11/L12 走文档，
L4 走契约，L7/L10/L8 拒绝或后置；本池只登记 L1。

### 方案草案

- [custom-index-protocol.md](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/custom-index-protocol.md)（未立项；v0-PH-40 已由 errdefer 占用，等待 AN 与排期）。

## REQ-JSACCESS-1 — 自定义下标的参数类型匹配（支持 `v[0]`）

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-JSACCESS-1` |
| `what` | 自定义下标的协议匹配从「方法名 + 参数个数」扩展到「方法名 + 参数类型」：同一类型可并存 `get(char *)` 与 `get(int)`，`v["k"]` 与 `v[0]` 各选其版；无匹配时编译期硬错并列出候选签名。 |
| `why` | 「JS 风格访问」长期目标（`doc["a"]["b"]`、`doc[0]["k"]`）的组成部分。v0-PH-52 的方案 A 只覆盖单层字符串键；实测 `v[0]` 会展开成 `get(0)` 并静默返回空（v0-PH-52 D52-6）。用户 2026-11-15 明确：等语言特性更新完成后要完整实现该目标，**不得砍掉**。 |
| `priority` | `P1` |
| `status` | `done`（`v1-PH-2` S2，2026-11-28 结项；证据：`test/ast/i2_index_*`、`172_vec_subscript_index_ptr`） |
| `owner` | REQ（待指派） |
| `last-touched` | 2026-12-07 |
| `block` | 无（已交付，随 `v1-PH-2` 结项） |

### 验收判据（实现后生效）

| # | 判据 | 命令 / 锚点（实现后可用） |
| --- | --- | --- |
| A1 | 同类型并存 `get(char *)` / `get(int)`：`v["k"]` 与 `v[0]` 各展开为对应版本 | `./selfhost/check-ast.sh 2>&1 \| grep -F "ok    jsaccess_overload_both"` |
| A2 | 只有 `get(char *)` 时 `v[0]` 是编译期硬错（不再是静默空） | `./selfhost/check-ast.sh 2>&1 \| grep -F "JSACCESS_1_no_int_get"` |
| A3 | 实参类型无匹配时硬错，并列出候选签名 | `./selfhost/check-ast.sh 2>&1 \| grep -F "JSACCESS_2_no_candidate"` |
| A4 | v0-PH-52 的单层字符串键（`v["k"]`）零回归 | `./selfhost/check-ast.sh 2>&1 \| grep -F "ok    24x_custom_index_read"` |
| A5 | 多级连写 `v["a"]["b"]` 仍由包层承担，本条不主张 | 文档句 + `p52` 夹具不回归 |

### 范围外

- 多级连写、指针接收者进协议、其他运算符重载。
- 跨单元导出面的重载可见性（另案）。
- 不占相号：排期时另立，不得在 v0-PH-52 内扩面。

### 来源

裁决记录 U-1 A（2026-11-15 签字）+ 用户原话「等 Ct 完成了语言特性的更新之后，要完整实现这个目标」。
v0-PH-52 的 D52-6 指向本条。

## REQ-INDEX-1 — 用户类型下标运算符：把「名 + 参数个数」的糖补成完整协议

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-INDEX-1` |
| `what` | 用户类型在固有 `impl` 中声明 `V get(K)` / `void set(K, V)`（或借用形态 `V *get(K)`）后，`x[k]` 读、`x[k] = v` 写、`*x[k] = v` 借写三种形态都由编译器静态展开为方法调用；同类型可并存不同参数类型的 `get`，实参类型决定选哪一版；`+=` / `++` / `&x[k]` 要么明确支持、要么明确硬错。语言只规定「协议」，不规定缺失/越界语义（由包用 `NULL` 或 `Option<V>` 表达）。 |
| `why` | v0-PH-52 交付的方案 A 只按「名 + 参数个数 + 非 static」匹配，于是 `char *get(char*)` 存在时 `x[0]` 会静默展开成 `get(0)` 并返回空（D52-6）。下游 ct-json 的 `doc[0]["k"]`、rill-dsl 的容器下标都卡在这一层，今天只能提供 `get_idx(i)` 过渡方法，把容器的调用习惯泄漏进上层 DSL。用户 2026-11-15 拍板「方向是必须支持」。 |
| `priority` | `P1` |
| `status` | `done`（`v1-PH-2` S2，2026-11-28 结项；证据：`test/ast/i2_index_read/write/i2_index_explicit`） |
| `owner` | REQ（待指派） |
| `last-touched` | 2026-12-07 |
| `block` | 无（已交付，随 `v1-PH-2` 结项） |

### 验收判据（实现后生效）

| # | 判据 | 命令 / 锚点 |
| --- | --- | --- |
| A1 | 同类型并存 `int get(int)` 与 `char *get(char *)`：`x[0]` / `x["k"]` 各选其版，产物可编译运行 | `./selfhost/check-ast.sh 2>&1 \| grep -F "ok    index_overload_both"` |
| A2 | 只有 `char *get(char *)` 时 `x[0]` 是编译期硬错，文案列出候选签名 | `./selfhost/check-ast.sh 2>&1 \| grep -F "INDEX_1_no_candidate"` |
| A3 | 借用形态 `int *get(int)`：`*x[0] = 7;` 发射为对返回指针的解引用赋值，运行读到 `7` | `./selfhost/check-ast.sh 2>&1 \| grep -F "ok    index_borrow_write"` |
| A4 | `x[k] += 1` / `x[k]++` / `&x[k]` 的行为二值化：要么全支持（借用形态下等价于 `set` / 解引用），要么全部硬错且文案一致 | `./selfhost/check-ast.sh 2>&1 \| grep -F "INDEX_L"` |
| A5 | 写在值位置、右值接收者、`static`、参数个数不符仍是硬错，文案与 v0-PH-52 的 L52-* 逐字不回归 | 既有 `test/ast/p52_*` 与 `p52_subscript.sh` 全绿 |
| A6 | `Vec` / `Map` 内建下标零回归（`v[0]`、`m["k"]` 与写保护文案逐字不变） | 既有 `p52_str_only` / L31 负例全绿 |
| A7 | 全量门禁零失败 | `bash selfhost/check-all.sh 2>&1 \| tail -3` |

### 范围外

- 不放宽 L29-11 / L29-13（容器不装 `own` / `borrow` 值、不装带 vptr 的实体）。
- 不做其它运算符重载（`+` / `==` / `()`）。
- 不做 `x[k].field` / `x[k].m()` 的成员跳转（仍落 `cc`；见 `docs/proposals/user-index-operator.md` §5）。
- 不做接口值（trait 对象）上的下标派发；见同文档 §3 议题 A 的裁定。
- 不新增运行期语义：协议只做方法调用的静态糖。

### 来源

用户裁决（2026-11-15，「Ct 要增加用户类型可定义下标运算符的语言能力，方向是必须支持」）+ ct-json 复评实测。
承接 `REQ-L1`（v0-PH-52 方案 A 已交付）与 `REQ-JSACCESS-1`（参数类型匹配）。
设计草案：[user-index-operator.md](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/user-index-operator.md)。

## REQ-ABI-1 — 用 ABI 哈希做导出面校验（评估后不采纳）

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-ABI-1` |
| `what` | 评估「新增只读子命令：重算导出面 FNV-1a，与此前生成的 `.abi.h` 里的 `<BASE>_ABI_HASH` 比对」这一消费端校验方案。 |
| `why` | 结论**不采纳**。`<BASE>_ABI_HASH` 只折叠导出函数名（[Emitter.h.ct:5321-5329](../../selfhost/ct-ast/emit/Emitter.h.ct#L5321-L5329)），返回类型 / 参数类型 / 参数个数 / `const` 变化都不改变其值；名字直接首尾相接、没有分隔符，存在构造性碰撞。真正拦住导出面变更的是 `.abi.h` 与 golden 的逐字节比对，已在硬门禁内（[check-ast.sh:3600-3605](../../selfhost/check-ast.sh#L3600-L3605) → [r3_probe.sh:32-37](../../test/modules/p39_lib/r3_probe.sh#L32-L37)）。 |
| `priority` | `P2` |
| `status` | `rejected` |
| `owner` | REQ（2026-11-14 评估） |
| `last-touched` | 2026-11-14 |
| `block` | 空（未阻塞） |

### 结论

- 不新增子命令，不占相号。
- 需要比对导出面时用「重新生成头文件 + 归一化 diff」：两次 `.abi.h` 逐行 diff，忽略 banner 里的版本号行。

## REQ-ABI-2 — `ABI_HASH` 的折叠对象改为签名

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-ABI-2` |
| `what` | 把 `<BASE>_ABI_HASH` 的折叠对象从「导出函数名」改为「返回类型 + 函数名 + 参数类型」。 |
| `why` | 现状只哈希名字（[Emitter.h.ct:5321-5329](../../selfhost/ct-ast/emit/Emitter.h.ct#L5321-L5329)），签名变化不可见；改为签名后，返回类型 / 参数类型 / 参数个数 / `const` 变化都能改变哈希值。改动约 10 行 + 1 个 golden。**仅当需要下游用 `#if` 做编译期 pin 时才做**，否则以 `REQ-ABI-1` 的「重新生成 + 归一化 diff」为准。 |
| `priority` | `P2` |
| `status` | `open`（触发式；**不排日期**，等下游 `#if` 编译期 pin 需求出现再做；2026-12-12 写实触发条件，USER 批准） |
| `owner` | REQ（待指派） |
| `last-touched` | 2026-12-12 |
| `block` | **触发式（2026-12-12 写实）**：下游出现 `#if` 编译期 pin 需求时，ARCH 出 ADR 后排 patch 窗口（约 10 行 + 1 golden）；未触发前由 golden 逐字节比对兜底 |

## REQ-ABI-3 — 枚举类型作形参导出时 `.abi.h` 构建失败

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-ABI-3` |
| `what` | `--lib` 生成 `.abi.h` 时，导出签名里出现的枚举标签没有声明，消费方编译该头文件失败；需要为枚举形参补上等价的前置声明（`enum X;` 一类的写法需按 C 标准确认）。 |
| `why` | 前置声明循环只识别 `struct ` 前缀（[Emitter.h.ct:5347](../../selfhost/ct-ast/emit/Emitter.h.ct#L5347)），`enum` 形参被跳过。实测 `void f(enum E e);` 在 clang 下只给 `-Wvisibility`（标签只在参数表内可见），换 gcc / 开 `-Werror` 时构建失败；枚举按值传参必须完整类型。 |
| `priority` | `P2` |
| `status` | `done`（`v1-PH-2` S0，2026-11-25；[SH-121](../../issues/selfhost/sh121-abi-enum-forward.md) verified） |
| `owner` | REQ（待指派） |
| `last-touched` | 2026-11-25 |
| `block` | 无（缺陷；S0 可独立切 `v1.1.1`） |

## REQ-ABI-4 — `union *` 形参缺前置声明

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-ABI-4` |
| `what` | 导出签名里出现 `union *` 形参时，`.abi.h` 没有对应的 `union X;` 前置声明。 |
| `why` | 同一处前缀判断只认 `struct `（[Emitter.h.ct:5347](../../selfhost/ct-ast/emit/Emitter.h.ct#L5347)），`union` 被跳过。实测 `void f(union U *p);` 在 clang 下给 `-Wvisibility`，参数表内的标签与消费方的实际 `union U` 不是同一标签，调用点会出现不兼容指针诊断。 |
| `priority` | `P3` |
| `status` | `done`（`v1-PH-2` S0，2026-11-25；[SH-122](../../issues/selfhost/sh122-abi-union-forward.md) verified） |
| `owner` | REQ（待指派） |
| `last-touched` | 2026-11-25 |
| `block` | 无（缺陷；与 REQ-ABI-3 同批） |

## REQ-PKG-1 — 发布 lint 归 ct-pkg，`ct pkg check` 只做过渡

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-PKG-1` |
| `what` | 把 `ct pkg check` 当前的 4 条发布前 lint（ct.pkg 可读、name/publisher/version/ns-root 必填、ns-root 形状/存在、包树无绝对 `-I`）及其扩展（version/tag、namespace 目录、dep/requires、c-boundary）迁到 ct-pkg 的 shell 工具；`package.sh` 不再调用 `ct pkg check`；Ct 侧保留一个过渡版本后删除。`ct get/install` 的消费者校验不删。 |
| `why` | 发布 lint 属于包治理，不应反向依赖已安装的 `ct`；`package.sh` 当前靠 `ct pkg check` 才能跑，CI/维护者环境被编译器绑定。Ct 只应保留消费者必须的 manifest/identity/store/lock/digest/dep 校验。 |
| `priority` | `P1` |
| `status` | `planned`（外部前置；唤醒即做） |
| `owner` | REQ（ct-pkg 协调；Ct 侧只做 deprecation） |
| `last-touched` | 2026-11-25 |
| `block` | ct-pkg 先实现 shell `check` 并让 `package.sh` 脱离 `ct`；否则 Ct 不立 phase、不删 `ct pkg check`；不占 `v1-PH-2` stage |

### 验收判据（草案）

| # | 判据 | 命令 / 锚点 |
| --- | --- | --- |
| A1 | ct-pkg `check` 覆盖当前 4 条 + version/tag、namespace、dep/requires、c-boundary | ct-pkg CI 夹具；与 Ct 旧 4 条逐条对照 |
| A2 | `package.sh` 不再调用 `ct pkg check`，无 `ct` 安装的 CI 也能跑 | `grep -n 'ct pkg check' package.sh` 零命中；干净 CI |
| A3 | `ct pkg check` 过渡期保留并打印 deprecation；删除后 `ct pkg` 仍保持 install/check 语义 | 过渡夹具；删除提交 |
| A4 | `ct get/install` 的 identity/store/lock/digest/dep 校验不变 | 现有 `test/pkg` 全绿 |

### 落点

- **当前不占 phase**；这是跨项目需求，先入池。
- 若必须占 Ct phase，候选 **`v0-PH-72`**（类型检查 68–71 之后、v1.0 之前），但只装 Ct 侧 deprecation/删除；ct-pkg 的 shell check 不在 Ct phase 内。
- 触发条件：ct-pkg 受理并给出 shell `check` 的验收；否则保持现状。

## REQ-TYPE-1 — 默认路径全量类型检查

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-TYPE-1` |
| **现象** | `--types` 只对 `ct check` 有效；`ct build` / `ct compile` 不进入 §4.53 的三类判定，`ct compile` 可以 rc=0 写出 `cc` 拒收的 C。把它做成默认不是开关问题：CLI 语义、严重级、全部 golden 与 archive ratchet 会一起变。 |
| **证据锚点** | [language-spec.md:2206-2207](../language-spec.md#453-可选类型检查-ct-check---typesphase-32)（「`ct build` / `ct compile` 不进入这些判定」）；`check-goldens.sh`（已随 L1/L2 退役）（逐字节 golden）；`check-archive.sh`（已随 L1/L2 退役）（归档 oracle 逐字节 compare）；已知假阳性 `examples/18_generic_string_table/generic_string_table.ct:103`（由 `docs/phases/v0-PH-45/card.md` S1 先修）。 |
| **影响** | 461 语料 rc 与 `test/cases/*.expected.c` 全量重生成；`check-archive` 的 ratchet 口径变化；仓库方法论从「opt-in 检查」改为「默认严格」。 |
| **建议做法** | 等 `docs/phases/v0-PH-45/card.md` S1 落地、`--types` 在 40 个 example 上干净后，再按「CLI / 严重级 / golden 重生成 / 语料平价」拆 3–5 个切片评估；不在 43 / 45 内夹带。**同一要求另有一半已被覆盖**：默认路径不得以 rc=0 写出 `cc` 拒收的 C、`--types` 判得出的错必须与默认路径同判据——这是对 v0-PH-43 收口（`v0.43.0`）复查后确认的既有事实，`err:` 分支已硬错；剩余面是普通赋值 / `return` / 容器的全量判定。见 `docs/phases/v0-PH-45/card.md` §0.3。 |
| **当前判定** | **已交付**（`v1-PH-2` S7，2026-11-28 结项）：普通 build 的 `types_level` 默认 1，`--check-level=off` 仍可逃生。 |
| `priority` | `P2` |
| `status` | `done`（`v1-PH-2` S7；证据 `Module.h.ct:2100-2105` 默认 `types_level=1`） |
| `owner` | REQ（待指派） |
| `last-touched` | 2026-12-07 |
| `block` | 无（已交付） |

## REQ-MEM-1 — 基于 CFG 的所有权 / 资源数据流分析

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-MEM-1` |
| **现象** | 提案方向的「CFG + 数据流所有权」在仓库里没有承载物：无 CFG、无 IR、无基本块、无独立 pass 框架，判定全部内联在递归下降解析器与符号表里；泄漏诊断走 `check-archive` 的逐字节比对。 |
| **证据锚点** | 全仓 `cfg / basic block / dominator / dataflow` 只命中一处无关注释 [Expr.h.ct:3044](../../selfhost/ct-ast/grammar/Expr.h.ct#L3044)；[check-ast.sh:34-38](../../selfhost/check-ast.sh#L34-L38)（泄漏与错误恢复两段与 L2 逐字节比对）；[check-ast.sh:13](../../selfhost/check-ast.sh#L13)（通用等价判据明确「不比诊断」）；[Memory.h.ct:44-60](../../selfhost/ct-ast/semantics/Memory.type.ct#L44-L60)（`own_decl` / `own_base` 表）；[language-spec.md:1285](../language-spec.md#434-表达式里的赋值ct-ast)（值位置赋值绕过记账）。 |
| **影响** | 任何新分析要么输出与老实现完全一致的文本，要么改 golden——后者等于推翻「golden 是 oracle」；量级 5,000 行以上（AST→CFG、流敏感状态机、跨过程摘要、夹具与门禁四块）。 |
| **建议做法** | 不建新框架。先把已判得出的错误接到默认出口（v0-PH-43），再做 `REQ-MEM-2` 的单元内一层摘要；CFG 只作为「触发条件出现后再评估」的储备。 |
| **当前判定** | **`v1-PH-2` S7 只复评，不承诺实施**；量级 5,000+ 行。 |
| `priority` | `P3` |
| `status` | `dormant`（`v1-PH-2` S7 只复评） |
| `owner` | REQ（待指派） |
| `last-touched` | 2026-11-25 |
| `block` | 触发条件：出现必须靠流敏感分析才能抓的真实用户缺陷；`v1-PH-2` S7 只复评，不承诺实施 |

## REQ-MEM-2 — borrow 经未标注 C 调用或结构体字段逃逸

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-MEM-2` |
| **现象** | `borrow` 只是作用域 / 参数级注解，不是生命周期类型：`store(c)`（实参未标 `borrow`）与 `s->p = c` 不检查；`goto` 跨过声明会静默失效；不区分池对象与栈对象。 |
| **证据锚点** | [language-spec.md:1497-1498](../language-spec.md#440-borrow-与-handbackphase-5-续仅-ct-ast)（文档自认「不要宣称『有了 borrow 就不会悬垂』」）；[Memory.h.ct:44-60](../../selfhost/ct-ast/semantics/Memory.type.ct#L44-L60)；[Stmt.h.ct:284-324](../../selfhost/ct-ast/grammar/Stmt.h.ct#L284-L324)（`retire_before_return` / jump 出口注入）。 |
| **影响** | 栈地址写进全局或字段时 `check` / `--types` 均 rc=0；ASAN 默认配置也看不见（见 `REQ-CI-2`）。 |
| **最小可行形态** | 单元内、**一层调用**的写入摘要：被调函数若把某个形参写入全局 / 字段 / 容器，则该形参必须标 `borrow`，否则调用点硬错；函数指针与递归走保守放行；不做跨单元、不做完整生命周期。量级 300–600 行 + 夹具。 |
| **为什么不进 43 / 45** | v0-PH-43 只判 `return err:` 载荷可赋值；v0-PH-45 只做闭包 `return` 跳过与指针基类型 / 层数判据。二者都不引入「写入摘要」这一新判定族，也不需要新符号表；硬塞会把两个小相扩成类型系统相。 |
| **建议做法** | 等 43 / 44 / 45 收口后单独立项；先只做单元内一层摘要，跨单元与完整 lifetime 继续留在池里。 |
| **当前判定** | **已交付**（`v1-PH-2` S7-c）：单元内一层写入摘要在 `Module.h.ct:2261-2275` 接入，`ct check` 恒严格、build 跟随 `--check-level`。 |
| `priority` | `P2` |
| `status` | `done`（`v1-PH-2` S7-c；证据 `Module.h.ct:2261`、`test/ast/s7_mem2_probe.sh`、`315_mem2_literal` … `318_mem2_fnptr`） |
| `owner` | REQ（待指派） |
| `last-touched` | 2026-12-07 |
| `block` | 无（已交付；内置层与泛型模板按设计不在本档） |

## REQ-CI-1 — `nightly.yml` 缺 TSan job，与脚本 / 卡片口径不一致

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-CI-1` |
| **现象** | `check-tsan.sh` 与 v0-PH-41 卡都写「nightly Linux job 会跑」，但 `nightly.yml` 只有 `sanitizers` 与 `fuzz` 两个 job，没有 tsan。二者必须择一对齐：补 job，或改脚本 / 卡措辞。 |
| **证据锚点** | [nightly.yml:12-33](../../.github/workflows/nightly.yml#L12-L33)（仅 sanitizers + fuzz）；[check-tsan.sh:6-7](../../selfhost/check-tsan.sh#L6-L7)（「The nightly workflow runs it on Linux」）；[phase41-draft.md:240](../phases/v0-PH-41/card.md#L240)、[phase41-draft.md:324](../phases/v0-PH-41/card.md#L324)（R7「nightly Linux job」）。 |
| **影响** | TSan 实际未在 CI 执行；文档与 CI 事实不一致，读者会误以为并发回归有人守。 |
| **建议做法** | 二选一：① 在 `nightly.yml` 增加 ubuntu + `-fsanitize=thread` 的 tsan job；② 把脚本与 v0-PH-41 卡改成「TSan 仅本地手动跑」。**本轮只记录，不动 CI / 不动脚本 / 不改卡。** |
| **当前判定** | **已交付**（`v1-PH-2` S0）：`nightly.yml` 有独立 `tsan` job。 |
| `priority` | `P1` |
| `status` | `done`（`v1-PH-2` S0；证据 `.github/workflows/nightly.yml` 的 `tsan` job） |
| `owner` | REQ（待指派） |
| `last-touched` | 2026-12-07 |
| `block` | 无（已交付） |

## REQ-CI-2 — ASAN 默认配置看不到栈上悬垂（`detect_stack_use_after_return`）

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-CI-2` |
| **现象** | `check-sanitizers.sh` 只设 `ASAN_OPTIONS=detect_leaks=0`，没有 `detect_stack_use_after_return=1`；把栈地址写进全局的逃逸程序在默认 ASAN 下正常跑完，只有打开该选项才报 `stack-use-after-return`。 |
| **证据锚点** | [check-sanitizers.sh:14-24](../../selfhost/check-sanitizers.sh#L14-L24)（Leak 关闭说明，无栈逃逸选项）；[language-spec.md:1497-1498](../language-spec.md#440-borrow-与-handbackphase-5-续仅-ct-ast)（borrow 逃逸未覆盖）。 |
| **影响** | 「CI 有 ASAN」不等于「栈悬垂有人管」；提案最担心的那类悬垂目前只有手工开选项才可见。 |
| **建议做法** | 先在 nightly 加一个独立 job / 步骤，固定 `ASAN_OPTIONS=detect_stack_use_after_return=1:detect_leaks=0` 跑现有语料，评估噪声与耗时；稳定后再决定是否并入 `check-sanitizers.sh`。 |
| **当前判定** | **已交付**（`v1-PH-2` S0）：`check-sanitizers.sh` 已固定 `detect_stack_use_after_return=1`。 |
| `priority` | `P2` |
| `status` | `done`（`v1-PH-2` S0；证据 `selfhost/check-sanitizers.sh:42`） |
| `owner` | REQ（待指派） |
| `last-touched` | 2026-12-07 |
| `block` | 无（已交付） |

## REQ-FUNCTOR-1 — 函子签名糖 `(A,B) => R`

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-FUNCTOR-1` |
| `what` | 为函数/方法参数提供 `(A,B) => R` 的签名糖，等价于现有的函数指针或闭包类型；只做签名书写，不新增调用语义与运行期机制。 |
| `why` | 指针退场 S4 的最后一档：v0-PH-75 已让闭包进方法实参，但回调签名仍要写完整函数指针类型；S4 因此从 v0 推迟，并在 v1.1 排期文本里失去承接（“v1.1+ Wave 2”）。2026-11-25 所有者裁定并入 `v1-PH-2`。 |
| `priority` | `P2` |
| `status` | `done`（`v1-PH-2` S3，2026-11-28 结项；证据 `test/ast/p3_functor.sh`、`p3_functor_header/`） |
| `owner` | REQ（待指派） |
| `last-touched` | 2026-12-07 |
| `block` | 无（已交付，随 `v1-PH-2` 结项） |

## REQ-ADT-PATTERN-1 — ADT 模式扩展（字面量 / 嵌套 / 结构体 / or / 守卫 / 泛型 ADT）

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-ADT-PATTERN-1` |
| `what` | 在 v0-PH-84 最小 ADT 与 LANG-29 B1–B5 之上，扩展 `match` 模式：字面量模式、嵌套模式、结构体模式、or 模式、守卫，以及泛型 ADT（`enum Option<T>` / `Result<T,E>`）。 |
| `why` | 这些形态从 v0-PH-84 起就是明确非目标（D3-A），LANG-21 / LANG-29 也再次登记为“v1.1+ 增量提案”；v1.1 只补了递归布局、ADT 方法/下标、payload retain、`map binding` 与表达式 `match`，模式文法与泛型 ADT 仍是欠账。 |
| `priority` | `P2` |
| `status` | `done`（`v1-PH-2` S4–S6，2026-11-28 结项；证据 `test/ast/303_adt_literal_pattern` … `307_adt_guard`） |
| `owner` | REQ（待指派） |
| `last-touched` | 2026-12-07 |
| `block` | 无（已交付，随 `v1-PH-2` 结项） |

## REQ-CAP-1 — 容量上限动态化（L0 遗留）

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-CAP-1` |
| `what` | 把 L0 留下的“固定上限 + 越界硬报错”全部收到形式上限：49 个 `Limits.h.ct` 常量 + 8 个单元内本地常量 + 14 处硬编码；计数类动态倍增到 `CAP_LIMIT=65536`，文本/路径按需到 `TEXT_LIMIT=65536`，arena 到 `NODE_LIMIT=16777216`；只保留深度/错误恢复保护。 |
| `why` | L0 的固定上限（如 `MAX_METHODS` 64、`MAX_TEXT` 160）会挡住新增方法与长文本，是编译器实现债、不是语言规则；S1a-0 已把计数表改为初始值 + 倍增到形式上限，文本按需到 `TEXT_LIMIT`。策略见 [capacity-limits](https://github.com/samxxu/ct-governance/blob/main/docs/planning/capacity-limits.md)。 |
| `priority` | `P1` |
| `status` | `done`（`v1-PH-2` S1a-0，2026-11-26 C1–C4 收口；证据 [capacity-limits](https://github.com/samxxu/ct-governance/blob/main/docs/planning/capacity-limits.md)） |
| `owner` | REQ（待指派） |
| `last-touched` | 2026-12-07 |
| `block` | 无（已交付） |

## REQ-DOGFOOD-1 — selfhost 源码狗粮化（用最新特性压缩 .ct）

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-DOGFOOD-1` |
| `what` | 用已落地的语言特性压缩 `selfhost/ct-ast/**/*.ct`：自由函数方法化（329）、手写 realloc/并行数组容器化（82）、错误路径 `?`/`errdefer`、命名构建 `snprintf`→`String`（选域）、已 ADT 域用 `match`、函子签名。生成 C 只要求可读，不要求变短。 |
| `why` | 语言特性已存在，但自举代码仍以 C 风格为主。**2026-11-30 刷新基线**（去注释实测，HEAD `de1a6613`，见 [dogfooding 分析](https://github.com/samxxu/ct-governance/blob/main/docs/design/2026-11-30-selfhost-dogfooding-analysis.md) §2）：源码 85,585 行；`String`/`Str`/`Map<`/`Box<`/`new`/`Drop`/`foreach`/`into`/`?.`/模板字面量/`ref`/`out`/切片 **0 使用**，`Vec<` 9、`errdefer` 1、`return err:` 3；对照 C 信号：`->` 38,981、`char*`/`void*` 5,647、`return NULL/-1` 2,659、`#define` 3,142、`else if` 619、`goto` 176。L2 特征密度 selfhost ≈1.6/千行 vs examples ≈35/千行。 |
| `priority` | `P2` |
| `status` | `done`（S8b 等价微替换**已完成**（dogfooding §3.5–§3.8，D1–D6+R1–R8）；**范式级自食随 SH-126 hotfix v1.2.5 交付**，S10/S11 判据经 REV 复核（[B4e 报告](../reviews/2026-12-03-sh126-b4e-rev.md)）；边界见 SH-126 §20.8） |
| `owner` | REQ（待指派） |
| `last-touched` | 2026-12-03 |
| `block` | 无（v1.2.5 已交付；剩余范式项 `own_decide` DECL/ASSIGN/JUMP、`FldSnap` 128 行等见 SH-126 §20.8，下一窗口） |

## REQ-FMT-1 — 模板字面量：缺值出口与流出口（`.format()` / `.print_to`，LANG-37）

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-FMT-1`（缺陷侧施工卡 [LANG-37](../../issues/lang/lang-37-template-literal-outlet.md)） |
| `what` | **无出口**：模板只能由字面量接收者的 `.print`/`.println` 触发并写 stdout，不能产值；`String` 也没有 `int`/`long`/`bool` 转换入口，“值+文本”无解。**所有者 2026-11-30 第二次裁定（最终）**：“**template 归口为 format 方法解析，其他的都不要去改动它，就按照 string 的字面量来。print 一类的方法，保持透传到底层的 C 函数**”——① 模板解析**只**在 `"…{x}…".format()`（→ `String`）；② `print`/`println` 移除模板模式，回归纯透传（`ct_str_emit`→`vfprintf` 不变，花括号按普通字符）；③ `Str`/`String` 增加 `print_to(out)`/`println_to(out)` 纯写出到 `FILE*`（**不解析**；命名按 spec §5.1，`fprint`/`fprintln` 是 C 风格缩写不合约定），落 `lib/core`；④ 裸字面量始终是普通字符串，零新增诊断；⑤ 第三次裁定（2026-11-30）：不设 `format_into` 组合变体，**只留 `format` 单一入口**（D2.7 零分配承诺随之废止）。 |
| `why` | 所有者 2026-11-30 裁定：“**这个明显是 Template 的实现的 bug 呀，不能拖到 1.3，1.2 就要完成它。**” 客观代价：`selfhost/ct-ast/backend/**` 去注释 1,421 处 `fprintf`/`fputs`/`fputc` 写 `FILE *out`（其中 `backend/emit/` 1,017 处），一处都替换不了；selfhost 与 examples 的 `.ct` 源码模板使用 **0** 处。实测：`"n={n}".format()` → `no method 'format'`；`"n={n}".fprintln(f)` → `no method 'fprintln'`。注意 `"n={n}".to_string()` 输出 `n={n}` 是**正确行为**（字符串不被模板污染），不是缺陷。 |
| `priority` | `P0`（tag 前置；阻断 selfhost 发射器狗粮化） |
| `status` | `accepted`（所有者 2026-11-30 裁定进 **v1.2.0、tag 前**；第二/三次裁定锁定“format 唯一入口 + print 透传 + `print_to`/`println_to` 命名”；EDITOR 七审批准；ARCH 定签名 → DEV → REV） |
| `owner` | ARCH（出口语义/ABI）→ DEV（实施）→ REV（复核）；REQ 验收 |
| `last-touched` | 2026-11-30 |
| `block` | 无。**代价已登记**：改 `lib/core`（`Str`/`String`/shim）→ `p85`/`p88` 语料与 `emitted_after` 重钉、seed 两轮重生成、goldens 25/25、**D1 dist 重出**（`95f7acfb…` 作废）。D035-1…6 标签保留，但**触发位置从 print/println 迁到 format**（spec §4.82 消歧表改写；`lang32_t.sh` 29 行断言同批迁移、D2.7 零分配断言废止，改前/改后输出逐条记录）；`%` / `%n` 永不作格式串 |

## REQ-STRNAME-1 — `str_concat` / `str_dup` 的命名退场

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-STRNAME-1` |
| `what` | `lib/core/String.h.ct` 里三个 `str_` 前缀自由函数改为方法形态：① `str_concat(Str, Str)` → **`Str.concat(Str)`** 返回 `String`；② `str_dup(Str)` 与已存在的 **`Str.to_string()`** 完全重复 → **删除**（注释自述“migrated spelling of the old str_concat”，属历史包袱）；③ `str_dup_len(const char *, int)` 等价于已 `pub` 的 `ct_str_alloc` → **删除**或降为内部。 |
| `why` | 所有者 2026-11-30：“**str_concat 这个名字不好吧，前面为什么还要 STR 呢？**” 同文件里 `Str` / `String` 已是类型名，自由函数再带 `str_` 前缀属 C 时代残留；Ct 有方法与 trait，命名应回到接收者上。 |
| `priority` | `P1`（命名一致性；1.2 发布后内置层 API 即冻结，越晚越贵） |
| `status` | `accepted`（所有者 2026-11-30 裁定“**这几个问题全部在 V1.2 中实现。不要推到 1.3**”；施工卡 [LANG-38](../../issues/lang/lang-38-builtin-string-helper-naming.md)，与 LANG-37 同批落地、共用一次 pin 重钉与一次 dist 重出） |
| `owner` | ARCH（是否保留自由函数作为 C 边界）/ DEV / REV |
| `last-touched` | 2026-11-30 |
| `block` | 全仓 **116 处 / 73 个 `.ct` 文件**（已排除 `String.h.ct` 自身 6 处；`.h` 词边界口径下为 0，注意朴素子串会误判 `ct_str_concat`）；两个发射点 `Lower.h.ct:2803` / `EmitInit.h.ct:286` 把 `str_dup_len(` 写进生成 C，须成对改（改漏会让生成 C 编译失败，非静默）；**必须与 LANG-37 落在同一棵最终树后再重钉 pin、再出 dist** |

## REQ-STRICT-1 — 全局默认 strict（V1 欠账）

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-STRICT-1` |
| `what` | 把 C 边界默认从“Ct 仓四目录 allow、外部 strict”改为**全局 strict**：`selfhost/`、`lib/core/` 迁到 `.m.ct` / shim 边界并零 allow；`examples/`、`test/` 能迁则迁，C 互操作用例显式 allow；manifest 无 `c-boundary` 键改为 strict，`ct migrate` 为旧包写 `c-boundary = allow`；CLI `--c-boundary=allow` 保留。 |
| `why` | v0-PH-65 的四目录豁免是 pre-1.0 临时安排；selfhost 已不再以 L2 语法为基础，不应直接 `#include` C 库；spec 的“不再自称 C 超集”不等于“Ct 仓永久 allow”。2026-11-25 所有者裁定：这是 V1 欠账，不是 v1.2 新增的颠覆性变更。 |
| `priority` | `P1` |
| `status` | `done`（`v1-PH-2` S9，2026-11-28 结项；证据 `ModuleBoundary.h.ct:59-60`：manifest 无键即 strict） |
| `owner` | REQ（待指派） |
| `last-touched` | 2026-12-07 |
| `block` | 无（已交付；`selfhost/ct-ast` 与 `lib/core` 各一处显式 allow，见 D-032） |

## REQ-PRINT-1 — `Str` / `String` 的直接打印入口

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-PRINT-1` |
| `what` | 给借用视图加零分配输出入口：`Str.print()` / `Str.println()`，`String` 同名转发到 `as_str()`；按字节写 stdout，不调用 `cstr()`、不分配；`cstr()` 保留为 C 互操作出口。 |
| `why` | `Str` / `String` 目前没有直接输出入口，`cstr()` 会分配并要求调用方 `free`。于是 examples 里 26 个文件（[pointer-free-exemptions](https://github.com/samxxu/ct-governance/blob/main/docs/planning/pointer-free-exemptions.md) 的 E3 类）只能用 `printf("%s", s.cstr())`，「去指针」变成「多一次分配」，S8c 的指针清零目标无法达成。 |
| `priority` | `P2` |
| `status` | `accepted`（2026-11-27 所有者批准方案 A；**交付窗口 = v1.2，不顺延**；施工卡 [lang30-str-print-construction](https://github.com/samxxu/ct-governance/blob/main/docs/design/lang30-str-print-construction.md) 已交 DEV） |
| `owner` | DEV（实施）；REVIEW（ADR 签收）；REQ（验收） |
| `last-touched` | 2026-11-27 |
| `block` | 前置 ADR `D-030` 与 spec §4.78（与实现同批提交）；`fwrite` 声明走 `.m.ct` / shim（与 S9 同方向）。不依赖 IR；**必须在 S8c 收口前完成**（E-V3-9c 的 E3 清零依赖它），不接受顺延到 v1.3 |

## REQ-INDEXFOLD-1 — 常量键折叠 `p["x"]` → `p.x`

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-INDEXFOLD-1` |
| `what` | 字符串**字面量**键在编译期解析到结构体字段并折叠为字段访问；未知字段/非字面量键/非结构体接收者硬错；字段优先、并存 `get(char *)` 时给歧义诊断；只做读形态。 |
| `why` | 来稿 RFC-0000 的核心卖点（静态零开销下标），Ct 目前只有运行期 `get`；动态键已经可用，缺的只是“编译期已知的键”。 |
| `priority` | `P2` |
| `status` | `accepted`（2026-11-28 已交付 v1.2：T1 `93b1bc2c`、T2 `0c10bd2d`、T4 `27becd9a`、T5 `1ede1dce`；`D-031` accepted；`LANG-31` verified；REQ 验收见 issue §7） |
| `owner` | ARCH（ADR `D-031` 起草，不得缺位）；EDITOR（ADR 签收）；DEV（实施）；REVIEW（复核）；REQ（排期 + 验收） |
| `last-touched` | 2026-11-28 |
| `block` | 前置 ADR `D-031` + spec 新节（施工卡已交）；按所有者 2026-11-28 裁定随 1.2 交付，1.2.0 的 tag 推迟到本项与 I2 落地后 |

## REQ-I2-1 — 接口值下标（I2）

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-I2-1` |
| `what` | 接口值（trait 对象）支持 `o[k]`：在 trait 的 `get(K)` 签名后标 `index` 即表示该 `get` 是 `[]` 的解析目标，经 vtable 槽调用；单 trait、无独立标记 trait；读形态先行，写形态第二。 |
| `why` | 让同一段下标代码既能用于静态 struct（I1 / D-028），也能用于多实现的接口值；来稿 RFC-0000 的统一访问动机之一。Ct 目前只认固有 impl，接口值只能显式 `o.get(k)`。 |
| `priority` | `P2` |
| `status` | `accepted`（2026-11-28 已交付 v1.2：I2-1…I2-5 落地，`D-034` accepted，`E-V3-9e`/`E-V3-9f` 经 REV `verified`；REQ 验收见 [I2-C1 §10](https://github.com/samxxu/ct-governance/blob/main/docs/design/i2-interface-subscript-construction.md) 与 [REV 报告](../reviews/2026-11-28-i2-rev.md)） |
| `owner` | ARCH（ADR 起草，不得缺位）；EDITOR（ADR 签收）；DEV（实施）；REVIEW（复核）；REQ（排期 + 验收） |
| `last-touched` | 2026-11-28 |
| `block` | 前置 ADR `D-034`（ARCH 起草、EDITOR 签收）；不得破坏 D-028 的固有 impl 路径；`v1.2.0` 的 tag 推迟到 I1 与 I2 两阶段落地后。排期见 [I2-C1 §9](https://github.com/samxxu/ct-governance/blob/main/docs/design/i2-interface-subscript-construction.md)：`D-034` 签收 → REQ 排期 → I2-1 → I2-2（只读）→ I2-3 → I2-4（写入）→ I2-5；I1 的 `T1`/`T2` 先于 I2-2 改同一张解析表 |

> **四问裁定**：Q1 立项（随 1.2）；Q2 合并为方法级 `index`，取消 `Indexable`；
> Q3 阶段一只读、阶段二写入（同属 1.2）；Q4 暂不承诺 vtable 槽 ABI，语言稳定后统一发布。
> 样例与 D-028 边界（具体类型只认固有 impl，接口值走 trait 的 `index get`）见
> [RFC 评估 §3.1](../../docs/reviews/2026-11-27-indexable-rfc-evaluation.md)；
> 施工卡见 [I2-C1](https://github.com/samxxu/ct-governance/blob/main/docs/design/i2-interface-subscript-construction.md)。

## REQ-POINTERFREE-1 — 日常代码的指针退场

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-POINTERFREE-1` |
| `what` | 让日常 `.ct` 代码不再直接写指针：堆单对象、多返回、数组传递、字符串、回调五类场景各有值类型/句柄入口；指针、`own`、`defer`、`errdefer` 保留为逃生通道，不被禁止。 |
| `why` | 五类日常用途仍要求用户直接管指针与生命周期，和 Ct 的句柄/值类型方向不一致；希望把悬垂与泄漏路径收窄到可文档化、可机检的借用视图契约。 |
| `priority` | P1 |
| `status` | `done`（**本仓段**：主体与 P-1.3 迁移 lint 已交付，J-6 29/0/0；外部 5 项归 std 包，不在本仓判据） |
| `owner` | REQ（待指派） |
| `last-touched` | 2026-12-07 |
| `block` | 无（本仓段 J-6 已 29 通过 / 0 缺失 / 0 部分） |

> 方向与契约见 [pointer-free-v2](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/pointer-free-v2.md)，裁定见 [D-011](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-011.md)，
> phase 排期见 [pointer-free-phase-plan](https://github.com/samxxu/ct-governance/blob/main/docs/planning/pointer-free-phase-plan.md)。实现方案不在本池展开。

## REQ-STD-COVER-1 — 消费者无需为空 shim 付费（std 覆盖）

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-STD-COVER-1` |
| `what` | `ct-pkg/std` 补齐日常任务所需能力（打印、字符串比较与查找、内存与缓冲、文件读写、时间/环境），使普通消费者在 strict C 边界下完成常见任务时**不需要写 `.shim.h`、也不需要直接调 libc**。 |
| `why` | strict 的本意是让"直接调 C"留痕，而不是让每个消费者为 `printf`/`strcmp`/`fopen` 各写一个空 shim。2026-11-28 排查 selfhost 时确认：63/66 个 shim 只有 `#include`；同样的成本会落在消费者身上。编译器侧的豁免只解决 selfhost（[D-032](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-032.md)），消费者侧的答案是 std 覆盖，而不是放宽 strict。 |
| `priority` | P2 |
| `status` | `planned`（待 CTPKG 评估；已随 D-032 提出） |
| `owner` | CTPKG（包侧实施）；REQ（需求验收） |
| `last-touched` | 2026-11-28 |
| `block` | 需先在包仓列出"常见任务 → 现有 std 能力 → 缺口"清单；不阻塞本仓 v1.2 收口 |

> 边界：本条只主张**能力覆盖**，不主张新增语言语法；`#include` 的 strict 默认不变，
> 补头集合（spec §4.67）也不因本条扩张。缺口清单与 API 形态由 CTPKG 提包提案。

## REQ-SPELL-1 — emitter 的"拼写表"迁入 `LModulePlan`（S8 剩余）

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-SPELL-1` |
| `what` | 把 emitter 生成 C 名与类型文本时对符号表的直接读取（`sym->funcs[i].cname`、参数/返回类型文本、trait 方法返回类型等）改为消费 `LModulePlan` 的"拼写表"；`write_abi_header`、`emit_drop_defs`、map prologue 不再查 `Symbols`。 |
| `why` | S8 已把"选择"（哪些导出、哪些 Drop、哪些 map）迁入 plan，"拼写"仍是最后一条 emitter→Symbols 依赖；它挡住 emitter 的独立复用与多后端演进，也让 S8 的"emitter 只消费 LModule"无法真正成立。无用户可见收益，属架构债。 |
| `priority` | P3 |
| `status` | `done`（DEV 2026-12-03 实施 S1–S4：`356071f6` / `c3b6f5ef` / `f540c803` / `663230cf`，seed 各随片重建；三条路径零 `Symbols` 读取、生成 C 逐字节不变；REV 2026-12-03 复核通过（[报告](../reviews/2026-12-03-q7-rev.md)），随 hotfix **v1.2.5** 交付。ADR [`D-033`](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-033.md) 2026-11-29 无条件签收（`23eaab8d`）） |
| `owner` | ARCH（ADR `D-033` 起草，不得缺位）；EDITOR（ADR 签收）；DEV（实施）；REV（复核）；REQ（排期 + 验收） |
| `last-touched` | 2026-12-03 |
| `block` | 需新 ADR（拟 `D-033`）定义拼写表字段与不变量；ADR 由 ARCH 起草、EDITOR 签收，签收后 REQ 排期；实施排在 S8B-REM-1 R8（同属 `backend/emit`）之后，避免同文件集冲突；v1.3 取消后固定为 hotfix **v1.2.5** |

> 现状与边界见 [S8 差异清单](../reviews/2026-11-27-s8-ir2-diff-list.md) §3d 第 1 条、§3f；
> 立项不等于开工，开工前先出 ADR，不改 E-V3-9 已签的边界。

## REQ-PRINT-T1 — 模板字面量（T）+ 方法可变参数（V）

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-PRINT-T1` |
| `what` | 两项独立能力：**T** 字符串字面量占位插值（`"Hello, {name}!".println()`，编译期解析、按静态类型转换）；**V** 方法与函数可声明裸 `...` 变参（`int println(...)`），可变段不做类型/arity 检查。 |
| `why` | 现有 `println()` 只能打印接收者本身，多段输出要手写 `str_concat` 链；T 把格式串与实参的错配从运行期提前到编译期，V 为从 C 迁移的读者保留熟悉的 `printf` 风格（可选）。 |
| `priority` | P2 |
| `status` | `done`（2026-11-29 交付 v1.2：S1–S4 落地（S1 `51b5f96e`/`026589ca`、S2 `80fd48b3`/`9ed33ebe`、S3 `fd61ae0d`/`b3bfd71e`、S4 `87513d33`）；`D-035` accepted；REV 两轮 `4f6da485`/`a0a56661` 判 S1–S4 `verified`、F1–F10 关闭；[LANG-32](../../issues/lang/lang-32-variadic-methods-and-print-template.md) `verified`；残余 F13 已立案 [LANG-34](../../issues/lang/lang-34-print-raw-initializer-paren-receiver.md)（P3，不阻断）） |
| `owner` | ARCH（ADR `D-035` 起草，不得缺位）；EDITOR（ADR 签收）；DEV（实施）；REVIEW（复核）；REQ（排期 + 验收） |
| `last-touched` | 2026-11-29 |
| `block` | 需新 ADR（拟 `D-035`）：三条前置缺口（方法不能变参、字面量接收者不是 `Str`、无模板词法）、T/V 消歧规则与 vtable 变参槽。ADR 由 ARCH 起草、EDITOR 签收后才可排期 |

> 决定、实测证据与验收草案见 [LANG-32](../../issues/lang/lang-32-variadic-methods-and-print-template.md)。
> **纳入 v1.2**（所有者 2026-11-29）：新语法进冻结窗口是显式追加；`fmt` 前缀已被否决，V 的「不检查」是有意取舍而非缺陷。

## REQ-CHARSTR-1 — `CharStr` 迁入 `lib/core`（内置层宿主映射）

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-CHARSTR-1` |
| `what` | 让内置层支持 `.m.ct` 宿主映射单元（自动加载 + `core::` import 可解析），把 `std::str::CharStr` 的 trait 与 shim 迁入 `lib/core`，使 `char *` 与 `Str`/`String` 一样零 import 可用；迁移期 core 优先，std 随后删除。 |
| `why` | `char *` 原语是核心能力，却是外部包提供，而派生类型 `Str`/`String` 在内置层——分层顺序反了，且同一能力有两份实现、两套名字。 |
| `priority` | P1 |
| `status` | `done`（**本仓段**：v1.2 窗口交付，[LANG-33](../../issues/lang/lang-33-charstr-into-core.md) `verified`，`lib/core/CharStr.m.ct` 已入内置层；std 0.21.0 的删除是跨仓，不在本仓判据） |
| `owner` | ARCH（ADR `D-036` 起草）；EDITOR（ADR 签收）；DEV（编译器 + 搬迁）；REV（复核）；STD（std 0.21.0 删除）；REQ（排期 + 验收） |
| `last-touched` | 2026-12-07 |
| `block` | 无（本仓侧已交付；std 0.21.0 删除归 std 仓，LANG-33 §S5） |

> 详细范围、判据与排期见 [LANG-33](../../issues/lang/lang-33-charstr-into-core.md)。
> 本项进入 v1.2 窗口是所有者对冻结窗口的显式追加（先例：I2 同样在 1.2.0 提交后追加）。

## REQ-STRVIEW — `String` / 字面量 → `Str` 隐式视图转换

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-STRVIEW` |
| `what` | trait 方法接收 `Str` 参数时，调用点应能直接传 `String` 与字符串字面量，编译器自动插入零拷贝视图转换；不再需要每处手写 `.as_str()`。 |
| `why` | 当前实测硬错（安装版 `ct v1.2.0`）：`p.greet(jerry)` → `error: type mismatch: 'greet' argument 1: expected 'struct Str', got 'struct String'`；`p.greet("Jerry")` → `error: type mismatch: 'greet' argument 1: expected 'struct Str', got 'char *'`。所有者 2026-11-30 反馈：「这里还要将 string 转换成 STR，这不是给人显得很麻烦嘛？」`String→Str` 是零拷贝视图（直接取 ptr/len），字面量编译期已知 ptr/len，隐式插入的开销为零。 |
| `priority` | P1 |
| `status` | `done`（[LANG-40](../../issues/lang/lang-40-string-str-implicit-view.md) `verified`，v1.2.0 交付；零拷贝方向已落地） |
| `owner` | REQ（立案）→ ARCH（可行性评估 ✅）→ DEV → REV |
| `last-touched` | 2026-11-30 |
| `block` | **已转施工卡 [LANG-40](../../issues/lang/lang-40-string-str-implicit-view.md)，窗口 v1.2.0（tag 前）**——所有者 2026-11-30 裁定「**不要推到 v1.3，v1.2，全部搞定这些。请做排期**」，评估报告 §4 的「v1.3 首批」窗口建议随之作废；零拷贝方向仅实参位强制，分配方向待 [LANG-41](../../issues/lang/lang-41-arg-temp-owner-release.md) 开门后再议；README §4.1 已加注释 `// as_str() 是零拷贝借用视图` 缓解观感 |

> **ARCH 评估结论（2026-11-30，battle/string-cast-1/verdict.md 前案 + 代码实证）**：
> - **决策史**：转换全显式是 PH-80 基线（D-011.md:31「转换全显式」、D-013.md:23「不提供到 char* 的隐式转换」、D-035.md:88「不新增隐式转换」）；battle/string-cast-1/verdict.md:4（2026-11-28 B 胜）否决普通实参隐式转换，:29-33 留口：将来做须先解决临时 owner 释放与视图逃逸；
> - **可行方向**：`String→Str`（同布局 `{ptr,len}`，零拷贝，String.h.ct:43-46 / Str.h.ct:22-25）与字面量→`Str`（编译期长度，ExprTypes.h.ct:960-962）在**实参位**强制，改动面小（前端 2-3 文件，复用既有 `lit_coerce` 绑定 Expr.h.ct:5609-5619，补 trait/recipe 路径 Expr.h.ct:3669/4348/5141）；
> - **不可行方向**：`Str→String` / `String→char*` 必然分配，隐式化 = 隐藏所有权 → 泄漏（D34-8 自动释放未落地，verdict.md:11「隐式化把泄漏变默认行为」）——**内存问题的解法是等 D34-8，不是绕过**；
> - **方法解析无歧义**：同名方法（len/print）只在接收者位分派（Expr.h.ct:633-653），实参位强制不产生二义；
> - **Z6 影响**：全仓夹具无「expected 'struct Str', got 'struct String'」断言（test/ast 0 命中），既有报错调用变合法属单向放宽，不破坏已冻结语义；
> - **裁定**：能做，限零拷贝方向（String→Str、字面量→Str），窗口 **v1.2.0（tag 前）**，改动面约 battle 全案 1/3（v1.3 建议已由所有者 2026-11-30 裁定取代）。

## REQ-AUTODROP — 自动释放剩余档（D34-8 档1/档2）

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-AUTODROP` |
| `what` | D34-8 剩余面按档交付，**档1–4 已转施工卡**：**档1** 实参位表达式临时 owner 调用后释放（[LANG-41](../../issues/lang/lang-41-arg-temp-owner-release.md)）；**档2** 「返回借用视图」函数释放位次修正（[LANG-42](../../issues/lang/lang-42-view-return-release-order.md)，与档1 同批硬约束）；**档3** Option/Result 值载荷自动释放（[LANG-43](../../issues/lang/lang-43-option-result-payload-autodrop.md)，前置 P36 泛型 Drop 轴专项）；**档4** 局部 `Vec`/`Map`/`Box` 句柄作用域自动释放（[LANG-44](../../issues/lang/lang-44-local-container-autodrop.md)）。档5（全局）维持不做（设计口径即显式）。 |
| `why` | 档1 是 REQ-STRVIEW 分配方向（`Str→String` 等）与 `f(s.concat(t))` 易用性的共同钥匙；实测 `take(s.concat(…))` ×3 泄漏 3 块（评估报告 §1(f)）。callee 入口已 retain，caller 释放临时副本天然安全，无需新借用分析。 |
| `priority` | P1（v1.2.0 tag 前内存线第一优先） |
| `status` | `accepted`（所有者 2026-11-30 二次裁定「**不要推到 v1.3，v1.2，全部搞定这些。请做排期**」——档1–4 全部压进 **v1.2.0（tag 前）**，施工卡 LANG-41..44；ARCH 评估 [2026-11-30-d34-8-remaining-surface-arch-eval.md](https://github.com/samxxu/ct-governance/blob/main/docs/design/2026-11-30-d34-8-remaining-surface-arch-eval.md)） |
| `owner` | ARCH（✅ 评估完成；档3 另含 P36 前置专项）→ DEV → REV |
| `last-touched` | 2026-11-30 |
| `block` | 档1–4 已转 [LANG-41](../../issues/lang/lang-41-arg-temp-owner-release.md)–[LANG-44](../../issues/lang/lang-44-local-container-autodrop.md)，窗口 v1.2；档5 维持不做。档1 与档2 **同批硬约束**（档1 单独落地则泄漏变悬垂）；档3 前置 P0 ✅ 关闭（[P36 评估](https://github.com/samxxu/ct-governance/blob/main/docs/design/2026-11-30-p36-generic-drop-arch-eval.md) = M，留 v1.2；`unwrap()` retain 同批配套）；重钉口径：批内 goldens/seed 重钉过 `check-all`，p85/p88/bootstrap 与 D1 dist 在 v1.2 最终树统一 |

## REQ-AGGINIT — 聚合初始化内的方法调用载荷（LANG-43 U1 后续）

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-AGGINIT` |
| `what` | **a+b 同卡，均在 v1.2.0 tag 前交付**：a 档把不支持形态中聚合初始化内方法调用的裸 clang 错误改为 Ct 级可读诊断；b 档以通用结构化表达式通道支持 Option/Result/用户 struct 的扁平局部聚合初始化方法调用载荷，并保证 owning 字段的 fresh move / place retain、自动释放及 AST/LIR 一致性。 |
| `why` | LANG-43 U1（2026-12-01 REV 登记）：`{1, s.to_string()}` 裸泄 clang 错误、无任何 Ct 语义引导；用户不得不用工厂+字段写入绕行。ARCH 复核确认根因是聚合字段被捕获为 `N_RAW`，绕过正常表达式 AST/typecheck，属于前端 bug。 |
| `priority` | **P1（a+b 均按 bug）** |
| `status` | `accepted`（2026-12-01 所有者裁定「**A 和 B 都应该在 1.2 中完成，这应该是属于 bug，不要拖到后面。**」）；a+b 均已转 [LANG-45](../../issues/lang/lang-45-agginit-call-diagnostic.md)：a 档已落 `6fb84aa6`，b 档结构化通道 DEV 已落、J1–J9 夹具 42/0，待 REV 独立复核；**无 b 档 v1.3 遗留** |
| `owner` | ARCH（✅ 通用方案与施工卡）→ DEV → REV → EDITOR |
| `last-touched` | 2026-12-01 |
| `block` | 无排期阻塞：LANG-40…44 已 `verified`，DEV 可按卡直接施工。LANG-45 必须同批完成 a+b、spec §4.51、稳定诊断码、live/早退/`clear()`/`unwrap()`、ASan/UBSan 与 AST/LIR 判据；最终树再统一重钉 p85/p88/bootstrap 并重出 D1 dist |

## REQ-UNITPARITY-1 — 同一语言能力不得因单元边界而退化

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-UNITPARITY-1` |
| `what` | 同一份源码表达的语言能力，在单单元与多单元（`import`）两种组织下必须一致：**按值递归节点**（指针与容器两种形态）、**异构 ADT 含 owning payload**、**容器嵌套实例**（实例作元素 / 嵌套实例）、把上述类型**导出给其他单元使用**，跨单元必须同样可编译、可运行、语义一致。做不到即为缺陷，不得以「已知限制」「arena 绕法」「不透明句柄」声明为等价能力。 |
| `why` | 用户 2026-12-02 拍板：「单单元能做的事，跨单元做不了，这就是有问题的，不应该存在这种限制。」实测：非泛型递归 ADT 与非泛型递归树单单元可编译（`rc=0`），但 `Node<T>*`、`Vec<Tree<T>>` 直接 parse 失败；导出头把 `Vec<String>` 只写前向声明；`Vec<Pair<int>>` 的实例作元素没有 owner。语言能力不应由用户的文件切分方式决定。 |
| `priority` | **P0（`v1.2.6` / `v1.2.7` 前置裁定）** |
| `status` | `planned`（`battle/unit-parity-1` 未出 EDITOR 判决前不开工；判决后按裁定的 ABI 与逐字节口径拆施工卡） |
| `owner` | REQ（待指派）；裁定 EDITOR；证据 VERIFY |
| `last-touched` | 2026-12-02 |
| `block` | `battle/unit-parity-1` 的 B-1…B-5 未裁定；B-3 决定生成 C 逐字节不变是否可放弃，B-5 决定导出 ABI 方向；两项未定前不得改生成 C / ABI |

### 验收判据（实现后生效，可执行）

统一夹具形态：同一能力写两套组织——`ubp_<case>/single.ct`（单单元）与 `ubp_<case>/multi/{a,b}.ct`（`b.ct` 显式 `import a`）。断言两套组织的 `ct check` 退出码、`ct build` 退出码、程序 stdout/stderr、退出码、ASan/UBSan 报告逐项一致。

| # | 判据 | 命令 / 锚点（实现后可用） |
| --- | --- | --- |
| A1 | 泛型自引用 `struct Node<T> { T value; Node<T> *next; }`：单单元与多单元均可 parse、可构建、可运行 | `./selfhost/check-ast.sh 2>&1 \| grep -F "ok    ubp_node_ptr"` |
| A2 | 泛型容器递归 `struct Tree<T> { T value; Vec<Tree<T>> children; }`：两种组织一致 | `./selfhost/check-ast.sh 2>&1 \| grep -F "ok    ubp_tree_vec"` |
| A3 | 递归 ADT `enum N { Nil(), Arr(Vec<N> v) }`：两种组织均 `rc=0` 且 ASan 干净 | `./selfhost/check-ast.sh 2>&1 \| grep -F "ok    ubp_adt_recursive"` |
| A4 | 异构 ADT 含 owning payload，导出给消费单元后构建、运行、retain/release 正确 | `./selfhost/check-ast.sh 2>&1 \| grep -F "ok    ubp_adt_payload_export"` |
| A5 | 容器嵌套实例（实例作元素 `Vec<Pair<int>>`、嵌套实例 `Vec<Vec<Foo>>`）两种组织一致，无 incomplete / redefinition | `./selfhost/check-ast.sh 2>&1 \| grep -F "ok    ubp_container_nested"` |
| A6 | 导出头按值实例（`Vec<String>` / `Vec<UserStruct>` / `Map<String,UserStruct>` / `Map<String,UserStruct *>`）消费方可直接 `cc`，无 incomplete type | `./selfhost/check-ast.sh 2>&1 \| grep -F "ok    ubp_export_layout"` |
| A7 | 行为一致性：同一用例在 `single` 与 `multi` 下的 stdout、退出码、ASan 报告逐项相同（diff 为空） | `diff <(./ubp_<case>/single) <(./ubp_<case>/multi)` 为空；ASan 报告均 0 |
| A8 | 任何不一致必须是 Ct 阶段固定诊断，不得落到 `cc`；且必须登记为缺陷，不得写成「已知限制」 | `ct check` 非 0 且含稳定错误码；报告/规范不得出现等价声明 |
| A9 | 全量门禁零失败；golden/seed 变动按裁定口径单独提交 | `bash selfhost/check-all.sh 2>&1 \| tail -3` |

### 范围外

- 不规定实现路径：值布局进头、独立实例头、句柄或组合，由 `battle/unit-parity-1` 的 B-2 / B-5 裁定；本 REQ 只规定可观察能力一致。
- 不承诺跨语言（C 宿主）ABI 稳定性；若裁定为 ABI 面，另立判据。
- 不重开 JSON 包实现；用例一律中性 `Node` / `Tree` / `Result<T,E>`。
- 不做 COW、GC、运行时反射、跨线程引用计数。

### 来源

用户 2026-12-02 拍板（「单单元能做的事，跨单元做不了…不应该存在这种限制」）+ 评审 [2026-12-02-generic-tree-support-review.md](../reviews/2026-12-02-generic-tree-support-review.md) §3.1/§4/§5 + 本仓实测（见 `battle/unit-parity-1/claim.md` E1）。

## REQ-EMITSIZE-1 — 生成 C 的体积必须与真实依赖成比例

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-EMITSIZE-1` |
| `what` | 按产物口径分两类：**自用面**（默认 `ct build` 可执行、`--emit-c=multi/single`、compile 模式）不得包含从入口不可达的 Ct 函数、方法与 vtable 槽，运行时（`lib/core`）只发实际被用户代码或其传递调用触达的定义与声明；**契约面**（`ct build --lib` + `.abi.h`）必须全量——所有已加载单元、所有 `pub`、所有实例/vtable，不得依赖任何 consumer 或本次调用图。 |
| `why` | 用户 2026-12-04：3 行 `hello.ct` 的 `--emit-c=single` 产物 636 行，用户会据此判断编译器代码质量差。实测根因不是运行时本身必需，而是活性判定只到单元级、发射器整单元输出：`String.h.ct` 629 行在只用 `println()` / `release()` 时也全量进入产物。体积应当反映真实依赖，而不是源文件的组织方式。 |
| `priority` | **P1（用户可见质量；`v1.2.6` 代码生成批，不晚于 `1.3.0`）** |
| `status` | `done`（DCE 批次 2026-12-04 复核：SH-133 / SH-135 / SH-136 / TEST-31 / TEST-32 `verified`，SH-134 实测后 `rejected`；逐字节口径由 [D-038](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-038.md) 授权；报告 [2026-12-04-dce-batch-rev](../reviews/2026-12-04-dce-batch-rev.md)） |
| `owner` | REQ（待指派）；DEV；VERIFY（体积/符号证据）；REV（golden 签收） |
| `last-touched` | 2026-12-04 |
| `block` | 空（未阻塞；SH-134 已按实测 `rejected`，见该卡 §7） |

### 验收判据（实现后生效，可执行）

统一夹具：`test/ast/emit_size/` 下的 `hello_str.ct`（`String msg = "Hello, Ct!"; msg.println(); msg.release();`）与 `hello_lit.ct`（`"hello".println();`）。体积以生成 C 的物理行数计，运行时以 `ct_runtime.c` 计。

| # | 判据 | 命令 / 锚点（实现后可用） |
| --- | --- | --- |
| A1 | `hello_str` 的 `--emit-c=single` 产物 ≤ 150 行，且运行输出 `Hello, Ct!` | `sh test/ast/emit_size.sh /tmp/emit-size` 中 `single hello_str lines <= 150` 与运行断言 |
| A2 | `hello_str` 的 `--emit-c=multi`：用户 `.c` ≤ 60 行、`ct_runtime.c` ≤ 150 行 | 同上，`multi user <= 60` / `multi runtime <= 150` |
| A3 | `hello_lit` 的 `--emit-c=single` ≤ 30 行；`multi` 运行时段 ≤ 30 行 | 同上 |
| A4 | 未触达的运行时符号不得出现：`hello_str` 产物中 `ct_String_len` / `ct_String_slice` / `ct_String_copy` / `ct_String_concat` / `ct_Str_byte_index_of` 的定义数为 0，`ct_String_println` / `ct_String_release` / `ct_String_as_str` 存在 | `grep -cE '^(static )?(struct String|struct Str|int|void|char \*) ct_String_(len|slice|copy|concat)\('` = 0；正向符号存在 |
| A5 | 无派发的 trait vtable 不发射；部分派发只初始化可达槽（缺失槽为 `NULL`，且调用点保证不命中） | `test/ast/emit_size/trait_vtbl.ct` 的 `grep -c '_vtable = {'` 与槽位断言 |
| A6 | 程序行为不变：同一夹具在裁剪前后 stdout、stderr、退出码一致；ASan/UBSan 报告为 0 | `diff` 前后输出为空；`ASAN_OPTIONS=...` 运行无报告 |
| A7 | **契约面全量**：`--lib` 归档所有已加载层单元，符号族计数与基线一致；两个内部调用图不同的库变体，`nm -g --defined-only` 集合与 `.abi.h` 完全相同；SH-131 白名单通过 | `sh test/ast/lib_contract.sh` 全绿；`diff` 为空 |
| A8 | 确定性：同输入两次输出到不同目录，路径归一后逐字节一致 | TEST-30 G3 同规则；`cmp` 为空 |
| A9 | 全量门禁零失败；`--emit-c` golden 更新由 REV 逐条签收 | `bash selfhost/check-all.sh 2>&1 \| tail -3` |
| A10 | **自用面默认构建**：`hello_str` 的 outdir 运行时无死符号（同 A4 清单），可执行运行输出 `Hello, Ct!`；改 `main` 增删调用后不 clean 重建，内置 `.c` 同步变化且与 clean 构建一致 | `sh test/ast/emit_size.sh` 的 default-build 段；`cmp` 为空 |
| A11 | 用户单元本条不裁（第二阶段）：`main` 之外的 `pub` 用户函数保留；取地址/raw/shim 引用的函数保留 | `test/ast/emit_size/` 的正/反例 |

### 范围外

- 不裁剪用户单元（`main` 之外的 `pub` 函数保留，C 宿主或 raw 文本仍可直接调用）；本 REQ 只要求运行时按可达性裁剪；用户单元裁剪是第二阶段，需先有 keep-set 缓存摘要（见 SH-135 §4）；已立 [LANG-53](../../issues/lang/lang-53-emit-c-cleanup.md)，排入 `1.3.1`（[v1-PH-3 第二阶段](../phases/v1-PH-3/card.md)）。
- `--lib` 是契约面，反向要求全量，不在任何裁剪范围内；体积只能由 consumer 链接期处理。
- 不承诺 `--emit-c` 是稳定 C ABI；直接调用运行时私有函数的 C 宿主应改用 `--lib`（契约面）。
- 不要求 compile 模式（`ct hello.ct --emit-c=single`）达到同样行数：该路径会把 `*.shim.h` 整段展开，属另一问题。
- 不改语言语义、诊断码、`.ct` 语法或运行时行为。

### 来源

用户 2026-12-04 实测与拍板（「这样编译出来一个这么大的文件，让使用者一看就要吓到了」；要求排在当前 phase、`1.3.0` 之前完成）+ 本仓实测（见 [SH-133](../../issues/selfhost/sh133-emit-c-dead-code-elimination.md) §2）。

## REQ-STROUT-1 — 字符串出口必须区分数据通道与格式通道

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-STROUT-1` |
| `what` | `Str` / `String` / `CharStr` 的 `print` / `println` 只写字节：接收者的 `ptr`/`len` 或 NUL 终止内容原样输出，`%`（含 `%n`）与内嵌 `\0` 都是数据，不经 `va_list`、不调用格式化 kernel；`println` 只在末尾补一个 `\n`。格式化必须显式使用 `printf(...)`：`char *` 直映射 C `printf`，`Str` / `String` 经长度感知的格式路径；`printf` 不自动换行。数据通道的生成 C 不得依赖 `ct_str_emit` / `ct_str_emit_cstr`。 |
| `why` | 2026-12-04 所有者指出：`"hello".println()` 本应接近纯 C，却被 `ct_str_emit_cstr` 适配层承接；`println` 同时承担“写数据”和“格式化”两种语义，既让 hello 产物带上 shim，也让不可信文本存在格式串解释风险。拆开后，数据路径零 shim、`%`/`\0` 安全；格式解释变成显式 `printf` 的选择。 |
| `priority` | **P1（用户可见的产物质量与安全边界；`1.3.0` 破坏性 MINOR 窗口）** |
| `status` | `done`（`994b604ef`；[D-039](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-039.md) 已定；LANG-30 / LANG-35 的格式化旧语义由本条取代，测试与文档已迁移） |
| `owner` | REQ（口径）；ARCH（D-039 / §4.78）；DEV（Str/String/CharStr 与 shim）；VERIFY（字节/格式/负例）；REV（golden 与 release 签收） |
| `last-touched` | 2026-12-04 |
| `block` | 空（未阻塞；破坏性变更随 `1.3.0` 发布） |

### 验收判据（可执行）

统一夹具在 `test/ast/lang30_print/`、`test/ast/lang35_print.sh`、`test/ast/lang33_charstr.sh` 与 `test/ast/emit_size/`。

| # | 判据 | 命令 / 锚点 |
| --- | --- | --- |
| A1 | `"hello".println()` 的生成 C 不再出现 `ct_str_emit_cstr` / `ct_str_emit`，`main` 直接调用 `fprintf` / `fputs` / `fwrite` 之一；运行输出 `hello\n` | `sh test/ast/lang30_print.sh` / `grep -c 'ct_str_emit'` = 0 |
| A2 | `String msg = "Hello, Ct!"; msg.println();` 的 `println` 函数体是 `fwrite` + `fputc`，无 `va_start` / `va_list` / `ct_str_emit`；运行输出逐字节正确 | `sh test/ast/lang35_print.sh` 的 data 段；`hello_str` 运行断言 |
| A3 | `Str` / `String` 的 `print` / `println` 对 `%`、`%n`、内嵌 `\0` 只写字节；`printf` 才解释格式 | `test/ast/lang35_print.sh` 的 data/format 对照 |
| A4 | `CharStr.print` / `println` 映射 `fputs` / `fprintf`；`CharStr.printf` 映射 C `printf`，`NULL` 接收者为空串 | `sh test/ast/lang33_charstr.sh` 与 `lang35` 的 CharStr 段 |
| A5 | `Str.printf` / `String.printf` 对字面量格式直接是 C `printf`；对长度感知接收者走一次 `ct_str_emit`，且不追加换行 | `lang35/data + printf split` 与 `lang30` 的 printf 断言 |
| A6 | 删除 `ct_str_emit_cstr` / `ct_str_write_cstr` 后，树内无引用；`Str.shim.h` 仍保留 `ct_str_emit` 仅服务 `printf` 与模板 raw 段 | `grep -rn 'ct_str_emit_cstr\\|ct_str_write_cstr' lib test selfhost` 为空 |
| A7 | 迁移完整：树内所有 `println(...)` 格式化调用改为 `printf(...)`，没有静默改语义；spec §4.78 / tutorial / idioms / stable-subset 已改写 | `check-docs` OK；`lang30` / `lang35` 绿 |
| A8 | 体积与零 shim 回归：`hello_str --emit-c=single` ≤150 行且不含 `ct_str_emit`；`hello_lit` 不含格式化 kernel；`check-emit-size` 全绿 | `sh selfhost/check-emit-size.sh /tmp/emit-size`（37 checks） |
| A9 | 全量门禁与发布：`check-ast` 关键项、`check-warnings`、docs、goldens、P85 语料哈希通过；`v1.3.0` release 含源码/二进制/校验和/签名 | `994b604ef`；`v1.3.0` tag；release 资产清单 |

### 范围外

- 不新增 `printlnf`；带换行的格式化用 `printf("...\\n", ...)`，API 面只保留 `printf`。
- 不做编译期格式串类型校验；`printf` 仍是显式格式 API，格式串正确性由调用者与 C 编译器负责。
- 不改变 `write` / `puts` 的兼容别名语义；它们与 `print` / `println` 同为数据通道。
- 不保证 `--emit-c` 是稳定 C ABI；契约面仍走 `--lib`。
- 不解决 `String` / `CharStr` 单元仍 `#include "Str.shim.h"` 的问题；该 include 是单元级组织（SH-134 条件项），不是 `println` 的格式化依赖。

### 来源

用户 2026-12-04 拍板（「Printf 的目标是没有任何代码作为 SHIM。也就是直接生成的是纯 C 代码。但是现在的 println 做不到啊，加了自己的 SHIM 实现。」）+ [D-039](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-039.md) + 本仓实测（`hello_str` 636 → 117 行；`hello_lit` 21 行，`println` 走 `fprintf`）。

## REQ-PKG-CSTD-1 — 包的 C 标准必须可声明、可传播、可诊断

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-PKG-CSTD-1` |
| `what` | 当包内 C 代码（`.m.ct` / `.shim.h`）需要 C11 或更高标准时，工具链必须能自动识别或从包声明中获知，并让消费方的 `ct build` / `ct install` 得到同一标准；显式选择与包需求冲突时必须诊断，不得静默降级。 |
| `why` | P-001（2026-12-05，std 项目会话）：包内 `_Atomic` 在默认 `-std=c99` 下被严格编译器拒绝；清单无标准键，`ct build` 也不消费包元数据。当前自动升 C11 只覆盖 Ct 原子单元（`atomic_used`），不覆盖包内 C 代码。 |
| `priority` | **P2**（影响 C11 包的可消费性与可复现；不阻塞 REF-1 主线） |
| `status` | **open**（A 路已随 [PKG-26](../../issues/packages/pkg-26-c-standard-contract.md) 在 `1.3.2` 交付；剩余只有 C 路：清单键 + `ct build` 消费包元数据，触发式不排版本） |
| `owner` | REQ（口径）；ARCH（键与传递规则）；DEV（检测/传播）；VERIFY（夹具与冲突用例）；EDITOR（签收） |
| `last-touched` | 2026-12-12 |
| `block` | **触发式（2026-12-12 写实，USER 批准）**：任一包（含 std）实际声明 `c-std` 需求，或 CTPKG 契约评审要求锁 schema 时，ARCH 一周内出 schema ADR，随后排 patch 窗口；未触发前 A 路检测兜底，B 路包侧 guard 可用 |

### 验收判据（可执行）

| # | 判据 | 命令 / 锚点 |
| --- | --- | --- |
| A1 | 默认构建含 `_Atomic` 的 shim 时，`cc` 行出现 `-std=c11`；严格 `clang -std=c99 -pedantic-errors` 不再是消费方默认路径 | 新夹具：包内 `.shim.h` + `ct build`；`grep -F -- '-std=c11'` 命中的 cc 行 |
| A2 | 显式 `--std=c99` 与包内 C11 需求冲突时给出诊断，不静默 | 负例夹具；退出码与诊断码待 ARCH 定 |
| A3 | `ct install` 打印的消费方命令包含包声明的标准，且与 `cflags` 去重 | `ct install` 输出断言 |
| A4 | 包内 `ct build` 与 `ct install` 得到同一标准（build 消费已解析元数据） | 需先完成 C 路的元数据消费；A1 的 `ct build` 夹具复跑 |
| A5 | 传递冲突有确定结果：A(c11) + B(gnu99) → `gnu11` 或硬错并列出包名；B 要求“恰好 C99”时，全局单标准无法同时满足，必须确定性诊断或 per-TU 方案 | 两包依赖图夹具；锁记录解析结果 |
| A6 | 非 C11 包的命令、生成物与标准不变；`--std` 优先级写入文档 | 全量 `test/pkg` 回归 + `check-docs` |

### 范围外

- 不做 C23 / MSVC 的标准映射；本仓平台仍为 Linux / macOS 的 `cc`。
- 不把自由字符串 `cflags` 当作标准声明的唯一机制；`c-std` 若落地必须是枚举。
- A 路不引入清单键；C 路不在锁 schema 定案前开工。
- 包侧 `#if` guard 只接受“明确 `#error`”形态，不接受静默降级（会改公开结构体 ABI/语义）；std::atomic 的 `_Atomic` 同时在公开头字段与 shim，guard 不能替代检测或传播。
- 不改变 `--emit-c` 的“非稳定 C ABI”边界；`--lib` 导出头含 C11 契约时另行评估。

### 来源

P-001（std 项目会话，2026-12-05）+ [PKG-26](../../issues/packages/pkg-26-c-standard-contract.md) + 本仓路径核验（`Module.h.ct:5016-5021`、`PkgMeta.h.ct:120-129`、`PkgInstall.h.ct:1114-1118`）。

## REQ-VARARG-SLICE-1 — 静态方法调用点的 slice 变参糖

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-VARARG-SLICE-1` |
| `what` | 允许静态/固有方法声明 `static T min(T[] all)`，调用点写 `Comparison<T>::min(a, b, c)`；编译器把所有实参构造成同类型栈数组/slice 后调用该方法。**不是 C `...`，也不是新的 `T...` 类型包。** |
| `why` | `min`/`max` 等对称操作应挂在类型静态方法上，不应退回自由函数；当前 `T[]` 需要先声明数组，`T...` 又不存在且 C 变参不检查类型/个数。调用点 slice 糖兼顾类型安全与可用性。 |
| `priority` | P2 |
| `status` | `rejected`（2026-12-07 所有者取消：多参数糖成本高；改为 `min(T,T)` + `min_all(T[])`，不做 `T...`） |
| `owner` | REQ（需求/验收）；ARCH（语义/ADR）；DEV（实现）；REVIEW（复核） |
| `last-touched` | 2026-12-07 |
| `block` | 需先定 `T[]` 参数与调用点数组的生命周期、最多实参数、以及首批支持的类型（建议先限于可平凡复制 `T`） |

### 语义

```ct
impl<T> Comparison<T> {
    static T min(T[] all);
}

Comparison<int>::min(a, b, c);
```

降级为：

```ct
int __args[] = { a, b, c };
Comparison<int>::min(__args);
```

- 实参按源码顺序求值；
- 所有实参必须能转换为同一个 `T`；
- 至少 1 个实参；0 个报错；
- 生成的数组生命周期覆盖调用；
- 不经过 `va_list`，不改变 C ABI；
- 现有 `min(T[] all)` 的显式 slice 调用保持可用。

### 不做什么

- 不实现 `T ...` typed pack；
- 不复用 C `...`；
- 不改变函数指针/动态 trait 方法；
- 不支持 C ABI 导出方法；
- 首版不支持带 `Drop`/`own` 的 `T`（避免栈数组元素所有权/清理歧义）；
- 不为 `min` 单独开特例；所有静态/固有方法走同一规则。

### 验收

- 正例：`Comparison<int>::min(a,b,c)` 生成数组并调用；`min(a,b)`、`min(a)` 合法；
- 负例：0 实参、混合类型、目标不是 `T[]` 参数、动态 trait 方法、C ABI 导出，均有定位错误；
- `Comparison<int>::min(values)`（显式 slice）不回归；
- 生成 C 行为可用；`check-ast` / goldens / docs 绿；
- 语义/限制写进 spec 与 tutorial 后再标 accepted。

## REQ-STATIC-UNIFY-1 — 静态方法调用统一为 `::`，Arena 试点

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-STATIC-UNIFY-1` |
| `what` | 非泛型静态方法一律写 `Type::name(args)`，泛型写 `Type<Args>::name(args)`，限定写 `ns::Type::name(args)`；`Type.name(args)`（含泛型与限定点形态）一律硬错并给出迁移文案。Arena 作为首个试点：`arena_get/arena_alloc/arena_nnode/arena_truncate/arena_node` 改为 `Arena::get` / `a->make_node` / `a->nnode` / `a->truncate` / `a->node(i)`，5 个 C 符号全部改为 `ct_ast_Arena_*`；删除 `pub trait ArenaOps`，`alloc` 并入 `make_node`，公开方法面正好 5 个；不透明 struct 的 `pub` 方法按指针形态放宽。 |
| `why` | 同一语义（类型静态方法）现在有泛型 `::` 与非泛型 `.` 两种写法；点形态是 `pp_struct_static` 的成员访问兜底，`Type.name` 与变量成员访问二义，LANG-2 的 `use of an undeclared variable` 即由此产生。统一为 `::` 消除实现分叉，并让 Arena 的对外面回到类型方法。 |
| `priority` | P1（破坏性 MINOR，须单独 phase；不并入 PATCH） |
| `status` | `in-phase`（[v1-PH-5](../phases/v1-PH-5/card.md)，`v1.5.0`） |
| `owner` | REQ（卡/验收）；ARCH（S0 契约）；DEV（S1–S4）；VERIFY（C1–C13）；REVIEW（签收） |
| `last-touched` | 2026-12-09 |
| `block` | `v1.4.1` 收口后开工（与 REF-4 R4-4 串行：`v1.4.1 → v1-PH-5 → REF-4`） |

> 决策：[D-057](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-057.md)（2026-12-09，已签发：`v1.5.0` MINOR、硬切、
> 5 个 C 符号全部改为 `ct_ast_Arena_*`、删除 `ArenaOps`、恢复 `v1-PH-5` 的 PN-7 登记偏离）。
> 设计与迁移清单：[ARCH 方案](https://github.com/samxxu/ct-governance/blob/main/docs/design/static-method-unify.md) §2–§6。
> 不做什么：不改 ADT 构造 `Type.Variant`、不改 `.abi.h` 导出面、不提供 `ct migrate`、
> 不把 Arena 方法塞进 `.abi.h`。

## REQ-LANG-61-1 — 指针型临时接收者的方法调用（LANG-61）

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-LANG-61-1` |
| `what` | 放宽方法调用接收者的临时量判定：接收者静态类型是指针、且指针根是已存在存储、同语句左侧无未物化副作用操作数时，允许在实参/`if`/`while` 条件/`return`/比较操作数与链式中间节调用方法；值型临时量、`&f()`、`f().field` 等指向值临时对象的指针仍按 `E-LOWER-001` 拒绝。 |
| `why` | D-067 B5 已把 `Symbols` 的 9 条表访问器方法化，1,058 处 `s->sym_scope()->...` 链式调用按所有者裁定源码不改；当前 AST 降级只放行语句/赋值起点，实参/条件里的指针型临时接收者被一律拒绝，O7.6 因此无法开工。放宽只收窄既有诊断的触发条件，不加新语法、不改 ABI 与值接收者规则。 |
| `priority` | `P2`（语言行为放宽 → MINOR；阻塞 REF-3c O7.6，不影响现有用户代码） |
| `status` | `delivered`（[v1-PH-7](../phases/v1-PH-7/card.md)，`v1.7.0`；2026-12-10 收口，未打 tag / 未 push） |
| `owner` | REQ（卡/验收）；ARCH（规则边界）；DEV（S1 实现）；VERIFY（红/绿证）；REVIEW（签收） |
| `last-touched` | `2026-12-10` |
| `block` | 无（已解冻并收口）；REF-3c O7.6 的规则前置已满足，可开窗。 |

> 决策：[D-064](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-064.md)（只放宽指针型临时接收者；`E-LOWER-001` 文案/码不改）。
> 问题、红/绿证与负例：[LANG-61](../../issues/lang/lang-61-method-on-temporary.md)。
> 消费方：[REF-3c](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3c-free-function-closeout.md) O7.6（`Symbols` 方法化，1,058 处调用点不改）。

## REQ-FREE-FN-ZERO-1 — Ct 编译器 unit 级自由函数收口（untagged = 0）

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-FREE-FN-ZERO-1` |
| `what` | 把 `selfhost/ct-ast` 的 95 个基线单元、1,425 条未标自由函数逐条处置为实例方法、静态方法/工厂或明确无状态 namespace；仅 `ffi`/`entry`/`callback`/`test` 可标 `ct-free:`，`pure`/`factory` 不得作为例外。出口是 `free_fn_check` 报 `0 legacy` **且** `pure=0`（含 O7.11 的 23 条 tagged-only 单元 `pure`），`type_level_check` 保持 `0 pinned / 0 new`。 |
| `why` | REF-3 的 O0–O6 以“按子系统下降 + 不涨”为验收，O6 后没有 O7；`ct-free-baseline.tsv` 只是只缩不涨的棘轮，不逼归零。REF-3b 只覆盖 79 个行为类型，`row` 记录上的 1,425 条自由函数不在其判据内，所以类型级绿与 unit 级 1,425 并存。计划见 [REF-3c](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3c-free-function-closeout.md)；历史口径见 [REF-3](ref3-oo-unitization.md) 与 [REF-3b](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3b-type-level-oo.md)；开工判定见 [阻塞审计](../reviews/2026-12-10-ref3c-blocker-audit.md)。 |
| `priority` | `P2`（结构维护；不阻塞发布；所有者 2026-12-10 已确认全量 `untagged = 0` 口径） |
| `status` | `planned`（[REF-3c](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3c-free-function-closeout.md)；[D-067](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-067.md) 已裁定 B1–B4/B6–B12；B5 已裁（所有者 2026-12-10：`Symbols` 方法化）；O7.6 依赖 [LANG-61](../../issues/lang/lang-61-method-on-temporary.md)；O7.0 工具/壳待落地） |
| `owner` | REQ（口径/验收）；ARCH（对象边界/裁定）；DEV（O7.0–O7.11）；VERIFY（门禁/seed/goldens）；REV/EDITOR（签收） |
| `last-touched` | `2026-12-10` |
| `block` | **O7.6 冻结（依赖 LANG-61）**：B5 已由所有者 2026-12-10 裁为方法化（9 方法 + 14 inline + 6 private、删 10 条 facade 例外、1,058 处调用点不改），规则细节在 [D-064](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-064.md)；B1–B4/B6–B12 已由 D-067 落定；O7.0 剩余为 `type_cap_report` 与 companion 壳落地，不是裁定。 |

> 出口口径与批次划分见 [REF-3c](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3c-free-function-closeout.md) §2.2/§4.1；本条目只登记“做什么、为什么、优先级”，不重复实现方案。
> 2026-12-10 审计新增 O7.0（前置）与 O7.11（tagged-only 单元 `pure` 收口）：这三个单元的 54 条 tagged 不在 1,425 baseline 内，其中 23 条 `pure` 是 `pure=0` 出口的必要补充。
> 裁定：[D-067](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-067.md)（B1–B4/B6–B12 已签）；B5 由所有者 2026-12-10 改判为方法化，规则细节见 [LANG-61](../../issues/lang/lang-61-method-on-temporary.md) / [D-064](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-064.md)；O7.6 冻结至 LANG-61 落地。

## REQ-CAP-CONV-1 — 既有超限类型 cap 收敛与 row 归位

| 字段 | 值 |
| --- | --- |
| `id` | `REQ-CAP-CONV-1` |
| `what` | 对 31 个既有字段/方法超 12 的类型与 35 个带方法的 `row` 类型做字段瘦身、对象拆分与 kind 归位；以 `tools/type_cap_report.py` 的真实计数为准，`tools/gates/type-cap-baseline.tsv` 只降不升。 |
| `why` | D-067 B1：`check_type_caps`/`module_check --limits` 的方法计数失真（`ParseSupport` 读 2/真 84），既有超限不能继续藏在计数盲区；REF-3c 只要求新增/增长面 ≤12，存量收敛需独立工作流。 |
| `priority` | `P3`（结构维护；不阻塞 REF-3c/O7） |
| `status` | `planned`（独立卡 [req-cap-conv-1-card.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/req-cap-conv-1-card.md)；provisional `2027-07-06` 起（S7 收口 ~06-26 后）；C0 前置去重复核 2027-02-20 前） |
| `owner` | REQ（口径）；ARCH（拆分/kind）；DEV；REV/EDITOR |
| `last-touched` | `2026-12-12` |
| `block` | **OO S7 收口后；C0 去重复核先行**——2026-12-12 排期裁定（USER 批准）：原 provisional `2027-04-20` 与 OO S2–S7（03-08～07-10）撞车，改 S7 后接续；SH-178/179/180（02-23～03-06，D-090 轨道）为本卡前三刀；C0 复核对照 S 批次已消超限重估 70–130 天。 |

> 来源：[D-067](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-067.md) §2；[O7.0 裁定设计](https://github.com/samxxu/ct-governance/blob/main/docs/design/ref3c-o70-rulings.md) §1。
> 独立卡：[REQ-CAP-CONV-1 卡](https://github.com/samxxu/ct-governance/blob/main/docs/planning/req-cap-conv-1-card.md)——估时 **70–130 个工作日**（C0 3–5 + C1 20–40 + C2 21–42 + C3 17.5–35 + C4 8–12 + C5 1–3，按 70–130 归档）；provisional 自 `2027-04-20` 起，不承诺结束日期。
> 出口关系：REF-3c 只要求新增/增长面 ≤12；31 个既有超限类型与 35 个 `row` 带方法类型在本卡收敛，**不是 REF-3c 的出口**。


