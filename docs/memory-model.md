# Ct 内存模型（LANG-70）

> 中文 · accepted（2026-12-12 EDITOR 签收；REV 终审 verified）。
> 状态：**accepted（2026-12-12 EDITOR `judge-p39-2` 签收；REV 终审 verified，commit ef2a32d48）**。D1–D8 已由 USER 2026-12-12 按推荐方案确认；本文件由 ARCH 落文，签收记录见 §12/§14。
> **补丁（2026-12-12，EDITOR 复签）**：§8.3 按 LANG-71 REV 复核重写——拆分「strict 硬错，`unsafe` 不豁免」与「U1–U3，`unsafe` 解除」，补 `printf`/§4.67 例外、strict-only 强制面、allow 单元隐式 unsafe、透明区域、braceless 与 trait 限制；§11 行、§12 判据 7、§14 同步。生效范围：`55c7f0818..0c2efc14d`（memory-model 的 §8.3、§11 unsafe 行、§12 判据 7、§14）；其余节未改。
> **补丁（2026-12-12，LANG-67 REV，EDITOR 复签）**：§4.6 补齐 `strong=1/weak=1`、隐式弱计数、`weak_count`、`Weak` 的显式 `retain`/`release`、零句柄 `release` no-op、payload drop 先于控制块 free、单块分配与 `downgrade`/`upgrade` 细节；生效范围 `57f17ed24..9776760ab`（§4.6、§14；其余节未改）。未改变 D1–D8 的既有签收结论。
> 决策记录：[LANG-70 方案](https://github.com/samxxu/ct-governance/blob/main/docs/design/lang70-memory-model-plan.md)；实现状态见 §11。
> 结构：§1 总表；§2–§4 = D1/D2；§5 = D3；§6 = D4；§7 = D5；§8 = D6；§9 = D7；§10 = D8；§11 三态。
> 适用范围：Ct 1.x 主线（ct-ast）。标 `[M2]` / `[M3]` / `[2.0]` 的条目只定义目标语义，在实现落地前**不构成可用承诺**。
> 规范地位（签收后）：本文件是所有权/借用/释放/线程语义的规范源；语法与代码生成以 [language-spec](language-spec.md) 为准，包作者线程义务以 [threading-contract](threading-contract.md) 为准，C 边界以 [c-shim-contract](c-shim-contract.md) 与 spec §4.66 为准。冲突处理见 §10。

## 0 术语与规范用语

| 术语 | 含义 |
| --- | --- |
| 值 / owning 句柄 | 值是标量、数组、无 owning 字段的 struct，按 C 赋值复制；owning 句柄自己持有堆对象所有权（`String`/`U16String`/`Vec`/`Map`/`Box`/`Rc`） |
| 借用视图 / 裸指针 | 借用视图是不拥有目标的 `{ptr, len}`（`Str`、`T[]`），不释放；裸指针是 `T *`/`void *`，无所有权、边界、空检查与生命周期保证 |
| 释放 / 析构 | 释放是归还一份引用，最后一个引用归零时释放对象；析构是调用 `Drop` 体（字段胶水按声明顺序递归），不等于 `free(self)` |
| 逃逸 / 转手 / immortal | 逃逸是流入比当前作用域活得更久的位置（全局、字段、容器、返回值）；转手是把 owning 句柄交给被调方/字段，原持有者不再释放；immortal 是 `String`/`Str` 字面量的 `refs = -1` 只读块，`release` 直接返回 |

规范用语：**必须** / **不得** 是硬性要求；**允许** 是可见行为；**不保证** 明确排除在契约外。`T` 指任意元素类型，`S` 指用户 struct。

## 1 总表

| 类别 | 语义 | 跨线程 | 释放 | 状态 |
| --- | --- | --- | --- | --- |
| 标量 / 数组 / 无 owning 字段的 struct | C 值语义；按值形参是副本；随栈帧 | 随字段；不检查 | 栈帧；无堆资源 | 已实现 |
| 含 owning 字段的按值 struct / ADT | 整结构拷贝硬错 `E-LANG-001`；按值形参入口 retain、出口 release；局部 `return` 按 move | 随字段；跨线程须 move 或深拷贝 | 出口 / 字段胶水 / ADT `_release` | 已实现 |
| `own T *` | 唯一作用域所有；只在局部 return / ADT 载荷等 move 位置转移；形参写 `own` 硬错 | **否**；只能 move，包用 `transfer-in` 约定 | 出口 `if (p) { S_Drop_drop(p); free(p); p = 0; }`；`delete` 提前 | 已实现 |
| `String` / `U16String` | 非原子 RC owning 值句柄；`refs = -1` 为 immortal；按值传参自动 retain、被调方出口 release | **否**；同一句柄不得被两线程同时持有；跨线程只 move 或深拷贝 | 作用域出口 `release()`；字段胶水；显式 `release()` | 已实现 |
| `Vec` / `Map` | 非原子 RC 共享 `ct_buf` 句柄；显式 `retain`/`release`；局部句柄出口自动 `release`；按值传参/赋字段/取地址按转手处理 | **否**；同 `String` | `release()` 归零；局部出口自动；容器 `release` 不递归额外释放 | 已实现 |
| `Box<T>`（1.x 规范名） | 单对象非原子 RC 句柄，16 字节 `{h, ptr}`；`new` move 构造、`::of` 复制构造；显式 `retain`/`release`；局部句柄出口自动 `release` | **否**；跨线程共享是数据竞争 | 最后 `release()` 按静态类型释放 payload；环是作者责任 | 已实现 |
| `Rc<T>` | 与 `Box<T>` 同布局/同符号/同 ABI 的编译期别名；不是 Rust `Rc::clone` 的自动克隆 | **否** | 同 `Box<T>` | 已实现（M2） |
| `Arc<T>` | 原子 RC；强引用归零 drop payload，弱引用归零释放控制块；显式 `retain`/`release` | **是**（`T` 可跨线程时；不检查） | 最后一个强引用释放 payload | 未实现（2.0） |
| `Weak<T>` | 非拥有句柄；不延长 payload 生命；`upgrade()` 返回 `Option<Arc<T>>` | **是**（配 `Arc`） | 不释放 payload；最后一个弱引用释放控制块 | 未实现（2.0） |
| `Str` | 借用视图 `{const char *, int}`；不拥有、不分配、不释放；字面量为 immortal | 只读安全以 owner 存活为前提；不得跨线程保存 | 无 | 已实现 |
| `T[]` 切片 | 借用视图 `{ptr, len}`；边界检查；只允许参数、局部、临时、返回值 | 同 `Str` | 无 | 已实现 |
| `T *` / `void *` | 裸指针；无所有权、无边界、无空检查、无生命周期；`void *` 需 cast 才能解引用 | 由 C 决定 | 手动 / 未知 | 已实现 |
| `unsafe` | C 调用边界标记：C 调用、`#ct-raw`、手工分配/释放、FFI context；调用方承担不变量 | 调用方负责，语言不保证 | 手动 | 语义已定（M3） |
| `atomic T` | `atomic int/long/bool/void *`；`ct_atomic_load/store/cas`，一律 seq_cst | 是（仅该原子对象） | 无（不是 owning 句柄） | 已实现 |
| `defer` / `errdefer` / `Drop` | `defer` 与 `errdefer` 单栈 LIFO；`errdefer` 仅错误出口；`defer` 先于 `own`；字段 Drop 按声明顺序 | 否 | 见 §6 | 已实现 |

## 2 值与按值聚合

标量、数组、无 owning 字段的 struct 按 C 值语义复制；按值形参是独立副本；不产生隐式堆分配。含 owning 字段的按值 struct / ADT **不得**整结构拷贝：`b = a`、`N b = a`、`h->f = a`、`*out = a`、从形参/全局/字段/解引用/下标 place 直接 `return` 整结构都是硬错 `E-LANG-001`；替代写法是从调用结果初始化或返回（移交），或逐字段显式复制（`dst.s = src.s.copy()`）。

局部变量 `return a` 按 **move**：返回值接管，局部不再释放；条件/逗号右值按实际提供值的臂/末项判定。按值传参的 owning 聚合在入口 retain、在被调方所有出口 release；`?` 错误边先物化返回值再释放；`Option<T>`/`Result<T,E>` 的 owning 载荷按各自 `_release` 级联，`none()`/`ok()`/`err()` 零初始化未用载荷。`match` 的 owning 载荷绑定是 **retain 副本**，arm/块出口统一 release，用户不得手动 release。值语义**不保证**跨线程安全：是否可跨线程取决于每个字段，编译器不做 Send/Sync 检查（§9）。

## 3 唯一所有权：`own` 与 `borrow`

### 3.1 `own T *`

`own` 是上下文关键字，只允许在函数体内、声明行行首；`T` 必须是 `use Drop` 的具名 struct 指针。初始化式只允许 `malloc(...)`、`calloc(...)`，或返回 `struct X *` 的自由函数调用；`= 0` 合法但不登记 AutoDrop。释放点：声明作用域的闭合 `}`、每个 `return` 之前、每个 `break`/`continue` 之前；同一作用域多个 `own` 按**声明逆序**释放；生成 `if (p) { S_Drop_drop(p); free(p); p = 0; }`。`delete p;` 提前释放并**取消** AutoDrop，不重复释放；`p = …;` 重新赋值取消 AutoDrop；`q = p;` / `return p;` 让 `p` 以独立值出现即视为逃逸，取消 AutoDrop；读取 `p->n` / `p[i]` 不算逃逸。逃逸判定是**保守**的：宁可漏放（泄漏）不可错放（重复释放 / 释放借用对象）。`own` 不得出现在文件作用域、形参位置、数组形态、`switch` 体内、`static` 局部。跨线程：`own` 不是可共享句柄，只能 **move**，包必须用显式 `transfer-in` 约定，转移后原线程不得再访问。

**返回值所有权（M0 定标，REQ-1）**：函数**返回 `own` 值时，所有权归调用者**——被调方交出、调用方负责释放；`?` 错误边上 owning payload 的释放时机由 [LANG-72](../issues/lang/lang-72-question-owning-payload-overretain.md) 定（错误载荷随返回值转移，临时句柄按 §6 清理顺序释放）。本条不改 §5 的 OOM 语义。

### 3.2 `borrow`

参数注解 `void f(borrow S *p)` 与局部 `borrow S *p = …` 表示「借来的」；出口只 `handback`，**不** `free`。借用句柄不得 `delete`、不得重新赋值、不得存入 `static` 局部或文件作用域；`impl Handback for S` 必须与借用点同单元；`return` 借用局部会警告并取消注入。已知限制：`store(c)`（实参未标 `borrow`）与字段级 `s->p = c` 不检查；`goto` 跨过声明静默失效。**不得**宣称「有了 `borrow` 就不会悬垂」。

## 4 引用计数句柄

### 4.1 共同规则

`String`/`U16String`/`Vec`/`Map`/`Box`（以及 M2 的 `Rc`）的 refcount 都是**非原子 `int`**；同一句柄不得被两个线程同时持有。除 §4.2 的 `String` 值拷贝规则外，持有者必须显式 `retain()`/`release()`；只有容器元素 glue 会自动 retain。最后一个引用归零时按静态类型释放 payload。二次 `release()` 分两类：`String`/`U16String`/`Box` 在 release 时把句柄置零（immortal `String`/`U16String` 直接返回，不置零），二次 `release()` 是 no-op（直接返回）；`Vec`/`Map` 也在 release 后置 `h = 0`，但二次 `release()` 检测到零句柄会 `abort()`。这是 1.x 既有行为（§11），不是目标契约。

### 4.2 `String` / `U16String`

`String` 是 owning 值句柄（`char *ptr` + `int len`，16 字节 LP64）；`refs = -1` 为 immortal 字面量/空串。按值传参、字段赋值、容器插入按静态类型 **retain**；局部 `return` 按 move；重新赋值先 retain 右值再 release 旧值。作用域结束释放 owning 局部；字段释放取决于宿主：`use Drop` 且无显式 `impl Drop` 时生成字段胶水。不可变；`s[i] = …` 硬错；`s[i]` 是只读单码点 `Str` 视图，越界为空视图。跨线程：否（§9）。

### 4.3 `Vec` / `Map`

共享 `ct_buf` 句柄；`retain()` 增加、`release()` 减少并在归零时释放；容器 `release` 逐元素按元素协议释放，不额外递归释放元素。局部按值声明的 `Vec`/`Map` 在作用域出口自动 `release()`；**转手即不释放**：赋给字段/全局、按值传参、取地址、作为视图/闭包被带走时，编译器保守地不注入出口释放（漏放优于错放）。按值传参是**转手**：被调方负责恰好一次 `release()`；容器插入 glue 会 retain；静态泛型工厂 `Type<Args>::name(...)` 的 owning 实参按普通方法协议保留调用方引用。`get` 越界/缺键返回零值/空指针；`at` 返回借用指针，修改或 release 容器后失效；`set(i, v)` 在 `i < 0` 或 `i > 1073741823` 时 `abort()`，`i >= len` 时以零值补到 `i+1` 再写入（零扩展，不是 no-op）。跨线程：否（§9）。

### 4.4 `Box<T>`

单对象非原子 RC 句柄，`{ struct BoxHdr *h; T *ptr; }`，16 字节；头 `{int refs; int aux;}`。`new T { ... }` 是 move 构造；`Box<T>::of(v)` 是复制构造（payload owning 叶各自 retain）；`new` 只接受具名非泛型 struct。`retain()`/`release()` 显式协议；按值传参、字段赋值、容器插入**不自动 retain**；容器元素 glue 会 retain。局部句柄出口自动 `release()`（LANG-44）；转手时不再注入。`b.at()` 返回借用 `T *`，`release()` 后失效；失效后读取由 ASan 抓，不做运行期检查。引用环是作者责任；`leaks` 只对 `Box<X>` 字段的直接环（限深 3 条边）告警，不做运行期环回收。**验收口径（M0 定标，REQ-2）**：不把「Rc 环必须有 Weak 断路」作为硬验收项（环的可判定性不成立）；改为**要求 `leaks` 报告点名环**——`leaks` 发现环时必须报出环上的类型与边，`allow-cycle` 维持既有 warn 档、语义不变。跨线程：否（§9）。

### 4.5 `Rc<T>`（M2，已实现别名）

`Rc<T>` 是 `Box<T>` 的编译期拼写别名：同布局、同 C 符号、同 ABI、同显式 retain 协议。1.x 规范名仍是 `Box<T>`；`Rc<T>` 在 M2 加入，2.0 才转正并把 `Box<T>` 硬切为 `Rc<T>`。它不是 Rust `Rc`：**不会**自动克隆，也不提供 `Weak`。M2 起 `Rc<…>` / `core::Rc<…>` 静默可用，生成物不出现 `Rc_` 符号。

### 4.6 `Arc<T>` / `Weak<T>`（2.0，未实现）

> **补丁（2026-12-12，LANG-67 REV）**：补 `strong=1/weak=1`、隐式弱计数、`weak_count`、`Weak` 显式 `retain`/`release`、零句柄 `release` no-op、payload drop 先于控制块 free、单块分配与 `downgrade`/`upgrade` 的接口细节；**EDITOR 已复签**（见 §14）。

以下只是目标语义，1.x 不提供；写 `Arc<…>`/`Weak<…>` 报 `E-LANG-005`。`Arc<T>`：16 字节 `{cb, ptr}`；控制块 8 字节 `{atomic int strong; atomic int weak;}`，与 payload **同块分配**（控制块 + `round_up(8, _Alignof(T))` 对齐填充 + payload；`ptr = (char *)cb + round_up(8, _Alignof(T))`），因此 `Weak` 只需 `cb` 就能在 `upgrade()` 时按静态 `T` 重算 payload 地址。`retain`/`release` 改原子计数（seq_cst）；初值 `strong = 1`、`weak = 1`（强引用自带一个隐式弱计数）；strong 归零时先 drop payload；若此时 `weak == 1`（没有 `Weak`）立即 `free(cb)`，否则保留控制块；`Weak` 释放时 `weak -= 1`，若 `strong == 0` 且 `weak == 1` 则 `free(cb)`。隐式弱计数作为哨兵**不递减、不使 weak 归零**，因此 `weak_count()` 始终是 raw − 1；**payload drop 先于控制块 free**。`Weak<T>`：8 字节 `{cb}`；不延长 payload 生命；只能由 `Arc<T>::downgrade()` 产生（`weak += 1`）；`upgrade()` 仅在 strong 非零时 CAS `strong + 1` 并返回 `Option<Arc<T>>`，否则 `none()`；`Weak` 有自己的显式 `retain()`/`release()`，零句柄 `release()` 是 no-op。`strong_count()` 读 raw strong；`weak_count()` 返回 raw weak − 1（无 `Weak` 时为 0；哨兵保证 raw 最小为 1）。`Weak` 只配 `Arc`；不提供 `Weak` 配 `Rc`/`Box`；`Rc` 的环仍由作者手工破环。跨线程：`Arc`/`Weak` 可以跨线程（`T` 可跨线程时），但这是文字契约，不是 `Send`/`Sync` 类型检查。

## 5 OOM 行为

**契约（2026-12-19 已按 SH-155 实现，REV 复核通过）**：

1. core 的 `String`/`U16String`/`Vec`/`Map`/`Box`/`Option`/`Result` 在分配失败时**必须** `abort()`；**不得**返回半初始化句柄，**不得**把 `{0,0}`/`{h=0}` 当 OOM 信号。
2. 零值只表示「空 / none / 未初始化」；`Vec.get` 越界返回零值、`Map.get` 缺键返回 0 是**软访问**语义，与 OOM 无关，保持。
3. `Result`/`Option` 不新增 OOM 变体；core 不把内存失败塞进领域错误通道。
4. C shim 自己可以返回可恢复错误码，由 `.h.ct` 包装层翻译成 `Result`（c-shim-contract E-4/E-5），core 不跟随这条路径。
5. 用户代码里的裸 `malloc` 仍需自己判 `0`；`own p = 0` 合法且不登记 AutoDrop。

**OOM 契约表（2026-12-19，SH-155 实现）**：

| API / 分配路径 | 分配失败时 |
| --- | --- |
| `ct_str_alloc` / `Str.to_string` / `Str.concat` / `String` append | `abort()`；不返回空 `String` 或半增长前缀 |
| `String.to_char_str` / `Str.to_char_str` | 栈缓冲，不分配；cap 不足返回 -1，不是 OOM 路径 |
| `Vec<T>::from` / `Vec.set` / `Vec.push` 的头与增长 | `abort()`；不留下零句柄或半写入 |
| `Map<char *, V>` / `Map<K, V>` / `Map<String, V>` 的头、增长与键复制 | `abort()`；不返回部分 map 或零键 |
| `U16String::from_utf8` / `from_utf16` 及其组合操作 | `abort()`；不返回空 `U16String` |
| `Box<T>::new` / `Box<T>::of`（发射器生成） | 分配失败 `abort()` |
| `Option` / `Result` | 不分配；不新增 OOM 变体 |
| `Vec.get` / `Map.get` 越界或缺失 | 零值属于软访问，**不是** OOM 信号 |

**实现证据**：`test/memory/sh155_oom/run.sh` 用 `-Dmalloc=ct_oom_malloc`
`-Drealloc=ct_oom_realloc` 注入 OOM，依次覆盖 String / Vec / Map / Box /
U16String / `String.from_char_str` / `Map<String, V>` 七条路径；要求每条路径
SIGABRT（rc=134）且 `ct_str_live_count()==0`，并复核不注入时正常路径仍通过。

**当前状态（2026-12-19）**：core 的分配失败分支已统一为 `abort()`（上述
契约表）；SH-155 已由 REV 复核通过（2026-12-19，见 `docs/reviews/2026-12-19-sh155-165-166-rev.md`）。OOM 不是
可恢复错误；需要可恢复分配的包走 C shim + `Result`，不依赖 core 句柄。

## 6 清理顺序：`Drop` / `defer` / `errdefer`

对任一出口，顺序**必须**是：

1. `return expr` 先把返回值物化到临时量；之后清理改写局部不改变返回值。
2. 正常出口：本块 `defer` 按注册逆序（LIFO）→ 本块 `own`/`borrow`/局部 owning 句柄按声明逆序（LIFO）；内层块先于外层块；`borrow` 只 `handback` 不 `free`。
3. 错误出口（`return err:` / `break err:` / `continue err:`）：同一条 `defer`/`errdefer` 栈按 LIFO，**`errdefer` 只在此路径执行**；随后才是 `own`/`borrow`/局部句柄；普通 `return`/`break`/`continue` 丢弃 `errdefer`，只跑 `defer`。
4. `break`/`continue`：释放该循环体（含嵌套块）自建立以来登记的 `own`，并跑被退出块的 `defer`。
5. `?` 错误传播：先物化返回的 `Result`，再按错误出口执行同一条 `defer`/`errdefer` 单栈 LIFO（`errdefer` 条目只在此路径执行），随后才是 `own`/`borrow`/局部句柄。

`Drop` 规则：无显式 `impl Drop for S` 时，编译器按字段**声明顺序**递归释放每个 `uses_drop` 字段和每个 by-value `Vec`/`Map`/owning ADT 字段；指针字段发 `Child_Drop_drop(field)` **不** `free`；值字段发 `Child_Drop_drop(&field)`。写了显式 `impl Drop for S` 即**自负全责**，编译器**不再**生成字段胶水（容器字段也由作者释放）。`drop()` 体只释放自己持有的资源，**不得** `free(self)`；外层负责 `free`。`goto` 跨出/跨入带 `own` 的块是硬错 `a goto cannot cross a block with own`（M4 / LANG-62 已落地）；带 `defer`/`errdefer` 的跨块同为硬错。不跨该块的 `goto` 正常，清理仍在块尾 / `return` / `break` / `continue` 前注入。

## 7 借用视图：`Str` 与 `T[]`

### 7.1 `Str`

布局 `{const char *ptr; int len;}`（16 字节 LP64）；`ptr` 为 `const`；`len` 是契约，保留内嵌 `\0`，不依赖结尾 NUL。**不拥有、不分配、不释放**；无 `Drop`。字面量为 immortal（`refs = -1`）；`as_str()`/`byte_slice()`/`slice()`/`get()`/`Str::from_char_str`/`Str::from_bytes` 返回借用视图；`to_char_str(buf, cap)` 是唯一 C 边界复制出口，`.data` 只可下标、不得作为值传出。`Str` **不得**作 struct 字段、`Map` 键（声明层硬错）；`Vec<Str>`、`Option<Str>`、ADT 载荷、全局 `Str` 允许，但存的是借用视图，owner 必须先于容器/值/全局存活；非 immortal 来源存容器/ADT/全局/`static` 报 warning `storing a non-immortal 'Str' view; the owner must outlive the container`（`ct check` 升 error）。视图不得跨线程保存；需要跨线程先复制成 `String`（§9）。

### 7.2 `T[]` 切片

唯一拼写 `T[]`；表示 `{ptr, len}`；空切片 `{0,0}`；数组→切片自动补长度；子切片 `a[lo..hi]` 半开区间，可判定越界硬错，否则运行期 trap；`s[i]` 是带边界检查的 place；`s.get(i)` 越界返回 0 指针。`const T[]` 元素写硬错；C 数组 `T[N]` 保持 C 下标、不做边界检查。位置白名单：只允许参数、局部变量、表达式临时量、返回值；字段、全局、接口值、`Box<T>`、`Option`/`Result`、容器、数组元素、泛型实参、闭包捕获一律硬错。返回局部数组或局部 owning 视图触发 lint；透传路径由作者负责。

### 7.3 诊断边界

**已实现**（warning；`ct check` 按 strict 升 error）：返回局部 owning 视图（SH-106）；从临时接收者取视图并返回或绑定局部（SH-106）；非 immortal 视图存入 `Vec`/`Option`/ADT/全局/`static`（LANG-22）；切片返回局部数组/局部 owning 视图。**硬错**：`Str` 字段、`Map<Str,V>` 键、切片位置白名单、`const T[]` 元素写、可判定的切片越界；`goto` 跨出/跨入带 `own` 的块（M4 / LANG-62）。**不保证**：跨过程、跨单元、字段级 owner 生命周期、容器修改后的失效、interface 值、async/ISR/DMA 生命周期；这些由契约 + ASan + 真板兜底，LANG-62 只补局部诊断，不做 borrow checker。逃生口 `/* ct: allow-escape */` 只抑制 warning，不抑制硬错；`Str` 的 16 字节布局冻结，LANG-62 不改布局。

## 8 C 边界：`T *` / `void *` / `unsafe`

### 8.1 裸指针

`T *`/`void *` 无所有权、无边界、无空检查、无生命周期保证；`0` 是空指针常量；`void *` 需 cast 才能解引用。裸指针的释放责任由 C 契约决定；Ct **不**自动 `free`；`own`/`Drop` 不会自动调用 shim 的释放函数，除非包装类型显式 `impl Drop`（c-shim-contract O-8）。跨线程由 C 决定；语言不保证。

### 8.2 当前 1.x 的 C 边界

默认 `c-boundary = strict`：`.ct`/`.h.ct` 的 `#include`、`extern` 原型、裸 C 声明、函数式宏、`#ct-raw` 都是硬错；出口是 `.m.ct`、`<base>.shim.h`/`<base>.shim.c`。`.m.ct` 是编译期映射单元：**不得**定义函数、不得分配、不得创建 `own`；每个映射的 C 声明来源必须是可审计的 shim 头（姊妹 `<base>.shim.h` 或它显式 `#include` 的 shim，如 `CharStr.m.ct` 用 `Str.shim.h`），并写明 `/* borrow */`/`/* transfer-in */`/`/* transfer-out */` 与 `/* ctx: isr|task */`。字符串跨边界只用 `const char * + len`（N-7）；shim 头不得出现 `Str`/`String`/切片/`Box`/容器/`own`（N-6）。`c-boundary = allow` 的包（`selfhost/ct-ast`、`lib/core`）是**审计面**，不是新语义：它们仍受本文件约束。

### 8.3 `unsafe`（M3，已实现：LANG-77）

**1.x 已实现**（LANG-77 / M3）：strict 单元默认 `--unsafe-level=warn` 报 `W-LANG-002/003/004`，
`--unsafe-level=error` 升为 `E-LANG-002/003/004`；`ct check` 不升级本族，2.0 默认硬错。
`unsafe` 是**调用边界标记**，不是指针 provenance 检查器。**强制面只有 strict 单元**（默认 `c-boundary = strict`）：`c-boundary = allow` 的包（`selfhost/ct-ast`、`lib/core` 与显式 allow 的宿主 mock）按 §8.2 的**单元级审计面（隐式 unsafe）**处理，不要求逐点标记。

**形态**：`unsafe { … }` 块语句 + 函数/方法定义处的 `unsafe` 修饰；只在语句位置后接 `{`、或声明位置修饰函数头时是上下文关键字，其余位置仍是普通标识符。`unsafe` 只能作为**块语句**：braceless 的 `if`/`else`/`for`/`while`/`do`/`loop` body 一律不接受（硬错；编译器不得替它补 `{}`，也不得因此改变 AutoDrop）。区域是**透明标记，不是作用域**：不开符号表帧、不新增清理层——`own`/`defer`/`errdefer` 仍在外层块登记并按原顺序执行，`own` 仍在外层块出口释放；区域不改变生成的 C。trait 声明与 trait impl 方法上的 `unsafe` 不在 M3 范围。

**A. strict 硬错，`unsafe` 不豁免。** strict 单元的 `#include`（本单元 shim 除外）、`extern` 原型/裸 C 声明、函数式宏、`#ct-raw`、调用未声明的 C 函数（含仅由 `<base>.shim.h` 声明的 shim 函数，以及 `malloc`/`calloc`/`realloc`/`free`）已是硬错；`unsafe` 区域里仍然不能写——`unsafe` 解除的是 B 段三类调用边界操作，不是文件/边界级规则。`printf` 族是 §4.67 的直接调用例外，**仍属 safe**。

**B. `unsafe` 解除的三类操作（U1–U3，strict 单元）**：U1 调用 `.m.ct` 静态映射方法（`char *.to_str` 属此类）；U2 调用声明为 `unsafe` 的 Ct 函数（公开 unsafe 构造器：`Str::from_char_str`、`Str::from_bytes`、`Vec<T>::from`、`Map<K,V>::from`）；U3 `void *` 或整数 → 指针类型的 cast（字面量 `0` 是空指针常量，不算）。以上必须在 `unsafe` 块/`unsafe` 函数内。`void *` 不能直接解引用，必须先 cast，故由 U3 覆盖。

**safe 仍 safe**：Ct 自有来源的 `T *` 解引用/下标/取字段（`malloc` 结果、`&local`、字段、数组元素、`Box.at`、`Vec.at`、`Map.get`），`own`/`delete`，数组与切片索引，`atomic`，容器 API，`Str`/`String` 的普通方法（被声明为 `unsafe` 的构造器除外）；空值判断由作者负责。Ct 自有指针解引用**不**要求 `unsafe`。

**safe wrapper**：只有 `.ct`/`.h.ct` 中未标 `unsafe` 的 Ct 函数可以暴露 safe wrapper（每个 C 函数一个）；体内所有 C 交互必须在 `unsafe` 区域内；签名只用 Ct 安全类型；入参先验空、长度、容量、上下文；失败返回 `Result`/`Option`。`unsafe` 函数是**调用方契约**标记（调用者须在 `unsafe` 区域），函数体同时是 unsafe 区域。

safe 包装规则：`/* borrow */` 不保存、不释放、不跨线程；`/* transfer-in */` 调用后归 shim；`/* transfer-out */` 必须配成对释放函数（返回 owning 或带 `impl Drop` 的包装类型）；ISR 回调禁止分配/阻塞/Drop/retain/release/`printf`。审计面：`grep -n 'unsafe'` 得全部 unsafe 点；`grep -n '#ct-raw'` 得全部 raw 块；`grep -n 'transfer-in\|transfer-out\|borrow'` 得全部所有权标注。M3 迁移窗按 LANG-63：1 个 MINOR warning，下个 MAJOR 硬错。

## 9 线程：真实支持与不承诺

**真实支持**：`atomic int`/`atomic long`/`atomic bool`/`atomic void *`；`ct_atomic_load`/`ct_atomic_store`/`ct_atomic_cas`，一律 **seq_cst**，只保护该原子对象，不是容器/字符串的线程安全方案。`own` 的 move：跨线程入口用 C 函数指针 + `void *context`，包以 `transfer-in` 约定转移，原线程不再访问。C shim/`.m.ct` 实现 pthread/平台线程、mutex、channel；Ct 语言内无线程运行时、无 scheduler。

**规则**：`String`/`U16String`/`Vec`/`Map`/`Box`/`Rc` 是非原子 RC，同一句柄不得被两个线程同时持有；跨线程只允许 **move**（原线程不再访问）或**深拷贝**，不得用 `retain()` 把同一句柄共享给另一线程。`Str`、切片、`Vec.get`/`Map.get`、`Box.at()` 的借用视图不得跨线程保存；需要时先复制成 owning 句柄。`ct_str_live` 已原子化（SH-153 verified），但它只是调试计数器，**不**使 `String` 变成线程安全。

**不承诺**：无数据竞争、无锁、acquire/release 内存序、全局可变状态线程安全、`Send`/`Sync` 编译错误、`Rc`/`Box` 跨线程、async/ISR/DMA 生命周期。**1.x 与 2.0 都不引入 `Send`/`Sync` 标记**；M5 的 `ThreadAffine`/`ThreadSafe` 只是文档标签，不是类型系统承诺。

## 10 与 spec / threading-contract / `.m.ct` 的接口

| 主题 | 规范源 | 本文件的关系 |
| --- | --- | --- |
| 语法、代码生成、诊断码 | [language-spec](language-spec.md) | 本文件只定语义；spec 涉及语义的节引用本文件 |
| 所有权/借用/释放/线程语义 | 本文件 | 单一语义源；与 spec 冲突时以本文件为准，并在同一变更修正 spec |
| 包作者的线程义务 | [threading-contract](threading-contract.md) | T3 已加 memory-model 总链接与 RC 边界句；逐节引用 T3 后续 |
| C 边界与 shim 作者义务 | [c-shim-contract](c-shim-contract.md)、spec §4.66 | 本文件 §8 引用其 N/O/E/D/C/A 条款 |
| 句柄布局与生成符号 | [language-spec](language-spec.md) §4.51/§4.70/§4.71、[D-013](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-013.md)、[D-016](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-016.md) | 本文件不重新定义布局；只定义所有权/释放 |

`.m.ct` 的接口约束：映射单元不得定义函数、不得分配、不得创建 `own`；映射调用是 C 调用，按 §8.3 的 M3 目标应视为 unsafe。每个映射的 C 声明来源必须是可审计的 shim 头（姊妹或显式 `#include`），写明 `/* borrow */`/`/* transfer-in */`/`/* transfer-out */` 与 `/* ctx: isr|task */`；C 侧所有权以 shim 头为准。`Str`/切片跨 `.m.ct` 只走 `const char * + len`；`.data` 只可下标，`to_char_str(buf, cap)` 是唯一复制出口。

文档入口已补齐（2026-12-20）：`docs/glossary.md` 已有 `Rc`/`Arc`/`Weak`/OOM/`unsafe` 词条；`docs/memory-guide.md` 顶部已加指向本文件的入口。

## 11 实现状态（三态）

| 条目 | 状态 | 证据或缺口 |
| --- | --- | --- |
| 值、`own`、`Drop`/AutoDrop、`defer`/`errdefer` | 已实现 | spec §4.9/§4.56/§4.58；SH-156 `v1.7.1` verified；`test/ast/329_struct_value_drop` |
| `String` 自动 retain/release、`Vec`/`Map`/`Box` 显式协议、局部句柄出口释放 | 已实现 | D-013 §3；spec §4.51/§4.70/§4.71；LANG-44 verified |
| `Box<T>` 布局、`new`、`::of`、`at()`、环告警 | 已实现 | D-016；spec §4.71；`test/ast/p81_box` |
| 二次 `release()`：`String`/`U16String`/`Box` no-op，`Vec`/`Map` abort | 已实现（既有行为） | `String.h.ct:291-293`、`U16String.h.ct:220-222`、`Box.h.ct:70-72`；`Vec.h.ct:271-279`（Vec）、`Vec.h.ct:713`（Map）；1.x 实测，不写成目标 |
| `Str`/切片布局、边界检查、位置白名单 | 已实现 | spec §4.69/§4.70；SH-106、LANG-22 |
| 局部视图逃逸告警（return/temp/store） | 已实现 | SH-106（v0.88.2）；LANG-22（v1.1）；`test/ast/p106_str_escape`、`lang22_str_store.sh` |
| `atomic` + `ct_atomic_*`、`own` move、函数指针 + context | 已实现 | spec §4.59；[THREAD-1](https://github.com/samxxu/ct-governance/blob/main/docs/planning/thread-language-support.md) T0–T3，`test/thread/run.sh` 11/11 |
| OOM 统一 abort | 已实现并复核（SH-155 verified，2026-12-19） | 2026-12-19 core 分配失败分支统一 `abort()`；`test/memory/sh155_oom/run.sh` 覆盖 7 条路径 |
| `Rc<T>` 别名 | 已实现（M2） | `test/ast/lang67_rc_alias.sh`；语义见 §4.5 |
| `Arc<T>`/`Weak<T>` | 未实现 | 仓内 `Arc<`/`Weak<` 零命中；2.0 落地；语义见 §4.6 |
| `unsafe` 块/函数标记 | 已实现（M3 / LANG-77） | `test/ast/lang71_unsafe.sh`：strict U1–U3 + `--unsafe-level` + 透明区域 + braceless 负例；allow 隐式 unsafe；见 §8.3 |
| `Send`/`Sync` | 语义已定（按设计不实现） | §9；M5 降为文档标签 |
| `goto` 跨 `own` 硬错 | 已实现（M4 / LANG-62） | 解析期路径判定（与 `defer` 同一 LCA 机制）报 `a goto cannot cross a block with own`；`test/ast/lang62_lifetime.sh` 负例（跨出/跨入/嵌套）+ 正例（同块/sibling/零值 own） |

**状态定义**：已实现 = 当前编译器/core 行为与本节一致且有测试；语义已定 = 规则已定但实现未落地或未统一；未实现 = 无可用实现。**未实现项不得在 1.x 代码中当作可用**；`Rc<T>` 已在 M2 落地；`Arc`/`Weak` 在 1.x 仍是未实现项（`Arc`/`Weak` 报 `E-LANG-005`）；`unsafe` 已随 LANG-77 落地。OOM abort 的代码与注入夹具已落（2026-12-19），并经 SH-155 REV 复核（2026-12-19）。

## 12 签收与验收

**签收**：EDITOR `judge-p39-2` 2026-12-12 签收（LANG-70 关闭条件）；REV 终审 verified（commit `ef2a32d48`）。ARCH 起草，不自签。签收项见 §13/§14；T2b/T4/ACC 非阻断。

**一致性判据**（本文件与实现的状态）：

1. `python3 test/docs/check-docs.py` 退出 0；本文件 ≤300 行；所有链接可解析。
2. 与 [threading-contract](threading-contract.md) 一致：`Box`/`Rc` 非原子、`Arc`/`Weak` 1.x 不提供、无 `Send`/`Sync` 类型、`atomic` 只有 seq_cst。
3. 与 spec 的句柄布局一致：`String`/`Str`/`Box` 的字节数与字段偏移不由本文件改动；本文件只引用 §4.51/§4.70/§4.71。
4. OOM 表与 SH-155 一致（2026-12-19 已补夹具）：`test/memory/sh155_oom/run.sh` 注入 malloc/realloc 失败，7 条 core 构造路径均 SIGABRT（rc=134）且 `ct_str_live_count()==0`；不注入时正常路径通过。
5. 清理顺序夹具覆盖嵌套 `defer`/`errdefer`/`own`、`return err:`、`break`/`continue`、显式 `impl Drop` 关闭字段胶水；ASan 无 double free/UAF（夹具待补：T1 后新增）。
6. SH-106 与 LANG-22 既有夹具全绿；新增负例证明跨过程逃逸**不被诊断**（如实标注，不假装覆盖）——负例已在 `test/ast/lang62_lifetime.sh`（`xproc_helper`）落地。
7. `unsafe` 的 M3 验收（LANG-77，夹具 `test/ast/lang71_unsafe.sh`）：strict 单元里 safe 代码调用 `.m.ct` 映射（U1）、调用 `unsafe` 声明的 Ct 函数（U2）、`void *`/整数转指针（U3，`0` 除外）负例 red→green；`unsafe` 块/函数正例绿；Ct 自有 `T *` 解引用**不**报；`grep -n unsafe` 能列出全部 unsafe 点；strict 单元 `#ct-raw`/`#include`/`extern`/`malloc` 仍是既有硬错（`unsafe` 不豁免）。
8. 线程夹具：两线程各持独立 `String` 干净（SH-153 已证）；故意共享同一 `String` 的 TSan race 只作为“契约违反可被 TSan 发现”，**不进入默认绿门禁**（共享句柄 TSan 负例待补）。
9. `Rc<T>` 与 `Box<T>` 布局/符号一致的正例（M2；`test/ast/lang67_rc_alias.sh`）；`Arc`/`Weak` 在 1.x 报 `E-LANG-005`。

**ACC 豁免**：本文件是 `docs/` 根下的规范文档，不占 `docs/design/acc-scope.tsv` 的 design 接口表；豁免理由是本文件不是 phase 卡/施工卡，接口承诺由 §1 总表与 §12 判据承担。若 REQ 要求登记，再按 G2 补 `ACC-70-*` 行与 `<!-- g2:interface -->`/`## ACC 映射`。

## 13 不承诺与签收项（2026-12-12 已签）

**不承诺**：完整 borrow checker、跨过程/跨单元生命周期分析、字段级 owner 生命周期；`Send`/`Sync` 类型检查、无数据竞争、无锁、acquire/release 内存序；Rust 级安全、GC、线程运行时、语言内 mutex/channel/调度器；`unsafe` 是沙箱或线程安全保证；OOM 在 core 中可恢复；未实现项（`Arc`/`Weak`）在落地前享有本节承诺。

**签收项（EDITOR `judge-p39-2` 2026-12-12 已签；与 [LANG-70 方案](https://github.com/samxxu/ct-governance/blob/main/docs/design/lang70-memory-model-plan.md) §7 对应）**：① 本文件整体签收（LANG-70 关闭条件）；② OOM 统一 abort 并据此改判 SH-155 验收；③ 1.x/2.0 不引入 `Send`/`Sync`、M5 标记降为文档标签；④ LANG-71 的 `unsafe` 采用“调用边界”口径（safe 不能调用 C/FFI、不能手工内存操作；Ct 自有 `T *` 解引用仍 safe）；⑤ LANG-62 边界：不做跨过程、容器存储维持 warning、`goto` 跨 `own` 在 M4 改硬错；⑥ LANG-67 的 M2 只加 `Rc` 别名、`Arc`/`Weak` 移到 2.0；`Box` 1.x 不加弃用 warning（USER 已确认 D1–D8，实施时仍需按版本政策落弃用窗）；⑦ 2.0 MAJOR：`Rc<T>` 转正、`Box<T>` 硬切；`Arc`/`Weak` 在 2.0 落地（plan §7-3，USER）。

## 14 签收记录（2026-12-12）

- REV 终审 verified：commit `ef2a32d48`。
- EDITOR `judge-p39-2` 2026-12-12 **accepted**：本文件整体；OOM abort + SH-155 改判；不引入 `Send`/`Sync`；LANG-71 调用边界；LANG-62 边界；LANG-67 M2/2.0。
- 2026-12-12 **补丁已复签**（LANG-71 REV verified：`0c2efc14d`；range `55c7f0818..0c2efc14d`）：§8.3 重写为「A 段 strict 硬错 / B 段 U1–U3」两段，补 `printf` 例外、strict-only 强制面、allow 单元隐式 unsafe、透明区域、braceless 与 trait 限制；§11 unsafe 行、§12 判据 7、§14 同步。EDITOR `judge-p39-2` 2026-12-12。
- 2026-12-12 **LANG-67 补丁已复签**（LANG-67 REV verified：`9776760ab`；range `57f17ed24..9776760ab`）：§4.6 补计数初值/隐式弱计数/`weak_count`/`Weak` 显式协议/零句柄 no-op/drop 顺序/单块分配/`downgrade`/`upgrade`；未改变 D1–D8 与既有签收结论。非阻断：N13 只覆盖 Rc（Arc/Weak 迁移检查未覆盖）；sed 只覆盖 `.ct`/`.h.ct`（文档手工）；§13⑥ 与无 warning 的对应待 2.0 decision。
- 非阻断后续：T2b（spec 逐节链接）、T4（glossary/memory-guide 后补）、ACC 豁免（§12）；LANG-71 补丁非阻断：A71-6 `grep -c` 零命中 rc=1（按输出 `0` 判）、`0L`/`0x0` 同为空指针常量（A71-4 暂只测 `0`）、`E-PARSE-024` 仅预分配候选（M3 开卡时取下一个空闲 parse 码）。三项不改变签收结论。
