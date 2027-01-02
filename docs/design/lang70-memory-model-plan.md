# LANG-70 施工计划 · 内存模型规范

> 中文。ARCH 起草 2026-12-12，锚点 `v1.7.11`。
> 决策：D1–D8 已由 USER 于 2026-12-12 按推荐方案确认；本文件为 accepted design，normative 文档待 `docs/memory-model.md`。
> 性质：**决定稿**。本文件定 `docs/memory-model.md` 的内容、边界与后续依赖；不改源码、不改 issue 状态、不签收。
> 依据：[LANG-70](../../issues/lang/lang-70-memory-model-spec.md)、[MEM-OWN 路线](https://github.com/samxxu/ct-governance/blob/main/docs/planning/memory-model-roadmap.md)、
> [线程契约](../threading-contract.md)、[C Shim 契约](../c-shim-contract.md)、
> spec §4.9 / §4.40 / §4.56 / §4.69 / §4.70 / §4.71、[D-013](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-013.md)、[D-016](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-016.md)、
> [D-012](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-012.md)、[SH-156](../../issues/selfhost/sh156-struct-drop-not-called.md)、
> [SH-153](../../issues/selfhost/sh153-str-live-data-race.md)、[SH-155](../../issues/selfhost/sh155-oom-policy.md)。

| 项 | 值 |
| --- | --- |
| 目标 | LANG-70 M0 的 `docs/memory-model.md`：值 / `own` / `Rc` / `Arc` / `Weak` / `Str` / 切片 / 裸指针 / `unsafe` 的语义、跨线程、释放 |
| 结论 | 1.x 的模型是「C 语义 + 局部所有权检查 + 非原子 RC + 借用视图 + 显式 C 边界」，不是 Rust 级安全模型 |
| 命名 | 1.x `Box<T>` 仍是规范名；`Rc<T>` 是 M2 落地的同布局别名；`Arc`/`Weak` 只定语义、2.0 实现 |
| OOM | 所有 core owning 句柄分配失败一律 `abort()`；零值只表示空/none，不表示 OOM |
| 线程 | 不引入 `Send`/`Sync` 标记；`atomic` 只有 seq_cst；非原子句柄跨线程只允许 move 或深拷贝 |
| 签字 | 见 §7；本稿不自签 |

## 1 结论摘要

1. **1.x 只承诺「局部、可判定、保守」的所有权**：`own` 出口释放、`defer`/`errdefer` 顺序、`Drop` 字段胶水、`Str`/切片/interface 的局部逃逸告警。**不承诺**完整借用检查器、跨过程生命周期、跨线程生命周期或 Send/Sync 静态检查。
2. **`Box<T>` 不改名，`Rc<T>` 只做别名**：`Box<T>` 在 1.x 保持规范拼写与 C 符号，`Rc<T>` 在 M2 作为同布局、同 ABI、同符号的编译期别名加入；2.0 才把 `Rc<T>` 转正并硬切 `Box<T>`。`Arc<T>` / `Weak<T>` 在 1.x **只有语义，没有实现**，2.0 才落地。
3. **OOM 统一为 abort**：core 的 `String` / `U16String` / `Vec` / `Map` / `Box` / `Option` / `Result` 在分配失败时 `abort()`，**不得**返回半初始化句柄或把 `{0,0}` 当 OOM 信号；`Result`/`Option` 只承载领域错误。这条直接改判 [SH-155](../../issues/selfhost/sh155-oom-policy.md) 的验收口径。
4. **清理顺序固定为**：先物化返回值，再 `errdefer`（仅错误出口）→ `defer` → `own`/`borrow`/局部 owning 句柄（各自 LIFO）；字段 Drop 按**声明顺序**；显式 `impl Drop` 整体关闭字段胶水。
5. **借用视图只做局部诊断**：`Str` / `T[]` 不拥有、不释放；当前已实现 SH-106 与 LANG-22 两类告警，不覆盖跨过程、跨单元、字段级 owner 生命周期；LANG-62 只加诊断，不改布局、不做 borrow checker。
6. **`unsafe` 是 C 调用边界，不是指针 provenance 检查器**：M3 引入 `unsafe { … }` 与 `unsafe` 函数标记；safe 代码不能调用 shim/`.m.ct`/C 函数、不能手工 `malloc/free`、不能解引用 `void *`；Ct 自有 `T *` 的解引用仍属 safe。LANG-71 的「safe 代码不能裸解引用」按此口径改判，见 §7 签字项。
7. **线程层只给真实支持**：`atomic int/long/bool/void *`（seq_cst）、`ct_atomic_*`、`own` 的 move、函数指针 + `void *context`。**没有** `Send`/`Sync` 标记、没有线程运行时、没有内存序 API、不保证全局可变状态线程安全。M5 的 `ThreadAffine`/`ThreadSafe` 降为文档标签，不是类型标记。

## 2 总表

| 类别 | 1.x 语义 | 跨线程 | 释放 | 状态 |
| --- | --- | --- | --- | --- |
| 标量 / 数组 / 无 owning 字段的 struct | 按 C 赋值复制；按值形参是副本；栈生命周期 | 随字段；C 语义，不检查 | 栈帧；无堆资源 | 已实现 |
| 含 owning 字段的按值 struct / ADT | 整结构拷贝硬错 `E-LANG-001`；按值形参入口 retain、出口 release；局部 `return` 按 move（D-013 §3） | 随字段；跨线程须 move 或深拷贝 | 作用域出口 / 字段胶水 / ADT `_release` | 已实现 |
| `own T *` | 唯一作用域所有；只在局部 return / ADT 载荷等 move 位置转移；形参写 `own` 是硬错 | **否**；只能 move，包用 `transfer-in` 约定，原线程不再访问 | 出口 `if (p) { S_Drop_drop(p); free(p); p = 0; }`；`delete` 提前 | 已实现 |
| `String` / `U16String` | 非原子 RC 的 owning 值句柄；`refs = -1` 为 immortal；按值传参自动 retain、被调方出口 release | **否**；同一句柄不得被两线程同时持有；跨线程只 move 或深拷贝 | 作用域出口 `release()`；字段胶水；显式 `release()` | 已实现 |
| `Vec` / `Map` | 非原子 RC 的共享 `ct_buf` 句柄；显式 `retain`/`release`；局部句柄出口自动 `release`；按值传参/赋字段/取地址按转手处理，编译器不再注入 | **否**；同 `String` | `release()` 归零；局部出口自动；容器 `release` 不递归额外释放 | 已实现 |
| `Box<T>`（1.x 规范名） | 单对象非原子 RC 句柄，16 字节 `{h, ptr}`；`new` move 构造、`::of` 复制构造；显式 `retain`/`release`；局部句柄出口自动 `release`（LANG-44） | **否**；跨线程共享是数据竞争 | 最后 `release()` 按静态类型释放 payload；环是作者责任 | 已实现 |
| `Rc<T>`（1.x 别名） | 与 `Box<T>` 完全相同的类型/布局/符号/显式 retain 协议；不是 Rust `Rc::clone` 的自动克隆 | **否** | 同 `Box<T>` | 未实现（M2） |
| `Arc<T>` | 原子 RC；强引用归零时 drop payload，弱引用归零时释放控制块；显式 `retain`/`release` | **是**（`T` 可跨线程时；不检查） | 最后一个强引用释放 payload | 未实现（2.0） |
| `Weak<T>` | 非拥有句柄；不延长 payload 生命；`upgrade()` 返回 `Option<Arc<T>>` | **是**（配 `Arc`） | 不释放 payload；最后一个弱引用释放控制块 | 未实现（2.0） |
| `Str` | 借用视图 `{const char *, int}`；不拥有、不分配、不释放；字面量为 immortal | 只读安全以 owner 存活为前提；不得跨线程保存（线程契约 §2.3） | 无 | 已实现 |
| `T[]` 切片 | 借用视图 `{ptr, len}`；边界检查；只允许参数、局部、临时、返回值 | 同 `Str` | 无 | 已实现 |
| `T *` / `void *` | 裸指针；无所有权、无边界、无空检查、无生命周期；`void *` 需 cast 才能解引用 | 由 C 决定 | 手动 / 未知 | 已实现 |
| `unsafe` | 显式 C 边界：C 调用、`#ct-raw`、手工分配/释放、FFI context；调用方承担不变量 | 调用方负责，语言不保证 | 手动 | 语义已定（M3 实现） |
| `atomic T` | `atomic int/long/bool/void *`；`ct_atomic_load/store/cas`，一律 seq_cst | 是（仅该原子对象） | 无（不是 owning 句柄） | 已实现 |
| `defer` / `errdefer` / `Drop` | `defer` 与 `errdefer` 单栈 LIFO，`errdefer` 仅错误出口；`defer` 先于 `own`；字段 Drop 按声明顺序 | 否 | 见 D4 | 已实现 |

## 3 决定、理由、替代方案、影响

### D1 类型语义总则

**决定**：采用 §2 总表，特别钉死三条易混规则：（a）`String` 是值拷贝 + 自动 retain；`Vec`/`Map`/`Box` 是显式协议 + 按值转手，编译器不替调用方 retain，被调方对转手进来的句柄负责恰好一次 `release`；（b）`own T *` 是唯一所有权，move-only，不是「可随便跨线程传的句柄」；（c）`Str`/切片/`T *` 都不拥有目标，`Str`/切片不释放，`T *` 由 C 契约决定。
**理由**：现状已经如此（spec §4.9/§4.51/§4.56/§4.70/§4.71、D-013、D-016、LANG-44），规范化不能把现有合法程序改判；`String` 与容器协议本来就不同，混写会造成「以为自动 retain 了」的双重释放；`test/ast/lang44_local_container.sh` 的 J2 就是按值传入后由 callee `release()`。
**替代方案**：统一改成自动 retain/自动 release（否决：改 ABI/生成物，且与容器显式协议冲突）；统一改成 C 式纯手动（否决：丢掉 `own`/AutoDrop 的既有价值）；把 `String` 也改成显式协议（否决：破坏 D-013 与既有语料）。
**影响**：`docs/memory-model.md` §2 必须单列「String vs 容器 vs own」三张协议表；跨线程一节按此区分；spec 对应节只加一句「语义见 memory-model」。

### D2 `Box` / `Rc` 命名关系与 1.x 实现范围

**决定**：1. 1.x 规范名仍是 `Box<T>`；`Rc<T>` 在 **M2** 作为编译期别名加入，与 `Box<T>` 同布局（16 字节）、同 C 符号、同 ABI、同显式 `retain`/`release`，不新增 runtime。2. 1.x **不给 `Box` 加弃用 warning**：它仍是自举与全部既有语料使用的名字；2.0 才硬切为 `Rc<T>` 并报 `write 'Rc<T>'`（按 [LANG-63 政策](../process/breaking-change-policy.md) 的一个 MAJOR 硬切）。3. `Arc<T>` / `Weak<T>` 在 1.x **不实现**：本文件只定语义与布局（`Arc` 16 字节 `{cb, ptr}`，控制块 `{atomic int strong; atomic int weak;}`；`Weak` 8 字节 `{cb}`），2.0 实现；1.x 写 `Arc<…>` / `Weak<…>` 是未声明类型，M2 起加一条「not available in 1.x; lands in 2.0」的显式诊断。4. `Weak` 只配 `Arc`；**不提供** `Weak` 配 `Rc`/`Box`。`Rc` 的环仍由作者手工破环，编译器只保留 `leaks` 的直接环告警（D-012），不引入运行期环回收。
**理由**：`Box` 实际是 RC（[D-016](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-016.md) §1），改名方向正确；但 1.x 内再做一次 `box → Box → Rc` 的改名会违反 LANG-63 的弃用窗，且 `Box<T>` 跨单元尚不支持（D-016 §7），`Arc`/`Weak` 需要原子控制块与跨单元泛型句柄，M2 两周窗口做不出可承诺的并发类型；`Rc` 别名沿用 LANG-24 的内建类型拼写别名机制，不需要新语法。
**替代方案**：1.x 直接硬改名 `Box`→`Rc`（否决：破坏所有消费者，需要 MAJOR）；永远只留 `Box`（否决：名字继续误导，LANG-67 不闭环）；M2 做单单元 `Arc`/`Weak` 并声称可跨线程（否决：跨单元不可用，是半成品承诺）；给 `Rc` 配 `Weak`（否决：非原子控制块无法安全支持弱引用）。
**影响**：本计划**改判 MEM-OWN M2**：M2 只交付 `Rc` 别名，`Arc`/`Weak` 移到 2.0；LANG-67 的验收「Rc/Arc/Weak 正例」拆成 M2 的 `Rc` 正例与 2.0 的 `Arc`/`Weak` 正例。落点 `docs/memory-model.md` §3、LANG-67、spec §4.71；需 USER 签字（§7-2/§7-3）。

### D3 OOM 行为

**决定**：core 的 owning 句柄分配失败一律 `abort()`，**不返回可恢复空句柄**。① `String` / `U16String` / `Vec` / `Map` / `Box` / `Option` / `Result` 的构造、增长、复制路径统一 abort；② 零值 `{0,0}` / `{h=0}` 只表示「空 / none / 未初始化」，不表示 OOM；③ `Vec.get` 越界返回零值、`Map.get` 缺键返回 0 是**软访问**语义，与 OOM 无关，保持；④ `Result`/`Option` 不新增 OOM 变体，C shim 自己可返回可恢复错误码，由 `.h.ct` 包装层翻译（c-shim-contract E-4/E-5），core 不跟随；⑤ 用户代码里的裸 `malloc` 仍需自己判 `0`，`own p = 0` 合法且不登记 AutoDrop。
**理由**：Vec 的头分配已经 abort，并在 `lib/core/Vec.h.ct` 注释里写明「caller 无法 release 的句柄绝不能半初始化」；Map growth 返回 0 与 String `{0,0}` 是历史不一致（SH-155 现象），不是可恢复契约。abort 是唯一能保证「不静默半初始化」且不改变 ABI、不引入 runtime 的统一规则。
**替代方案**：一律返回空句柄（否决：`release()` 对零句柄仍 abort，调用方要对每个操作判空，且容器增长失败会留下半增长状态）；维持现状混合（否决：这就是 SH-155 的缺陷）；core 全改 `Result`（否决：破坏 API/ABI 与零 runtime，错误通道被内存错误污染）。
**影响**：SH-155 的验收改为「OOM 注入夹具下每个 core 构造器 SIGABRT，且 `ct_str_live_count()` 不增；不存在返回零句柄的 OOM 分支」；`docs/memory-model.md` §4 单列 OOM 契约表；spec §4.51/§4.70/§4.71 各加一句 OOM 口径。需 REQ 签字（§7-4）。

### D4 Drop / cleanup / errdefer 顺序

**决定**：① `return expr` 先把返回值物化到临时量，再跑清理；清理改写局部不改变返回值。② 正常出口：本块 `defer` 按注册逆序（LIFO）→ 本块 `own` / `borrow` / 局部 owning 句柄按声明逆序（LIFO）；内层块先于外层块；`borrow` 只 `handback` 不 `free`。③ 错误出口（`return err:` / `break err:` / `continue err:`）：同一条 `defer`/`errdefer` 栈按 LIFO，**`errdefer` 只在此路径执行**；随后才是 `own` / `borrow` / 局部句柄；普通 `return`/`break`/`continue` 丢弃 `errdefer`，只跑 `defer`。④ `break` / `continue`：释放该循环体（含嵌套块）自建立以来登记的 `own`，并跑被退出块的 `defer`。⑤ 字段 Drop：无显式 `impl Drop` 时按**声明顺序**递归；显式 `impl Drop` **整体关闭**字段胶水；指针字段发 `Child_Drop_drop(field)` 不 `free`，值字段发 `Child_Drop_drop(&field)`。⑥ `match` 的 owning 载荷绑定是 retain 副本，arm/块出口统一 release，用户不得手动 release。⑦ `goto` 跨出/跨入带 `own` 的块**不在安全子集内**：当前编译器不注入释放（spec §4.9/§4.16 已如实标注），M4 由 LANG-62 改为硬错 `a goto cannot cross a block with own`；带 `defer`/`errdefer` 的跨块已是硬错。
**理由**：D38-4 已定 `defer` 先于 `own`，§4.58 已定 `errdefer`/`defer` 单栈 LIFO，§4.56 已定字段声明序与显式 impl 关闭胶水；`?` 的错误边已按同一条 `defer`/`errdefer` 单栈 LIFO（`errdefer` 条目只在错误出口执行）实现，随后才是 `own`/`borrow`/局部句柄。规范化只需把顺序钉死并补 `goto` 缺口，不改变既有合法程序的行为。
**替代方案**：按种类分段执行（否决：与 §4.58 单栈 LIFO 冲突）；字段逆序 Drop（否决：与 §4.56 冲突，且会改变生成物）；保留 `goto` 静默泄漏（否决：唯一静默失效，违反“可审计”目标）。
**影响**：`docs/memory-model.md` §5 新增一个顺序夹具；LANG-62 增加 `goto` 硬错；`docs/memory-guide.md` §10 的 goto 条目改为「M4 起硬错」；spec §4.9/§4.56/§4.58 只引用该表。

### D5 `Str` / 切片的借用与逃逸诊断边界

**决定**：① `Str` / `T[]` 不拥有、不释放、不延长生命；owner 必须先于视图存活，视图不得跨线程保存。② 编译器只保证**局部、可判定**的形态，且分两级——**硬错**：`Str` 作 struct 字段、`Map<Str,V>` 键；切片作字段/全局/接口值/`Box`/`Option`/`Result`/容器/数组元素/泛型实参/闭包捕获；`const T[]` 元素写；可判定的切片越界写。**warning**（`ct check` 升 error）：返回局部 owning 视图（SH-106）；从临时接收者取视图并返回或绑定局部（SH-106）；非 immortal 视图存入 `Vec`/`Option`/ADT 载荷/全局/`static`（LANG-22）；返回局部数组/局部 owning 视图（切片）。③ **不升级**全部存储告警为硬错：`Vec<Str> = { "uart0", … }` 这类 immortal 常量表必须继续可用（LANG-22 理由）。④ **不承诺**跨过程、跨单元、字段级 owner 生命周期、容器修改后的失效、interface 值、async/ISR/DMA 生命周期；这些由契约 + ASan + 真板兜底，LANG-62 只补局部诊断。⑤ 逃生口 `/* ct: allow-escape */` 只抑制 warning，不抑制硬错；`Str` 的 16 字节布局冻结，LANG-62 不改布局。
**理由**：SH-106 与 LANG-22 已在主干（v0.88.2 / v1.1）落地，语料与常量表都依赖「warning 不改变可编译性」；升级全部为硬错会误杀设备名表，且硬错也拦不住「先存 String 再 as_str」的绕法。
**替代方案**：全量硬错（否决：误杀合法常量表，LANG-22 已论证）；引入生命周期参数（否决：不在 1.x 范围，零 runtime/C ABI 定位冲突）；完整 borrow checker（否决：LANG-70 明确不承诺）。
**影响**：`docs/memory-model.md` §6 写死该边界；LANG-62 的验收必须按此写：interface 值逃逸可加 warning，容器存储口径维持 warning，跨过程明确列为非目标；安全形态（owner 在作用域内、immortal、参数/字段借用）不误报。

### D6 FFI / 裸指针 / `unsafe` 的 safe 包装规则

**决定**：① `unsafe` 是**调用边界标记**，不是指针 provenance 检查器。M3 引入两种形态：语句块 `unsafe { … }` 与函数/方法定义前的 `unsafe` 修饰；`unsafe` 只在后接 `{` 或函数头时是上下文关键字，其余位置仍是普通标识符。② **safe 代码禁止**：调用 shim / `.m.ct` / `extern` C 函数；`#ct-raw`（strict 已硬错）；手工 `malloc/free`；解引用 `void *`；整数转指针；调用 `Str::from_char_str` / `Str::from_bytes` / `char *.to_str` / `Vec<T>::from` / `Map<K,V>::from`（既有公开 unsafe 构造器）；调用任何返回 C 指针的 shim 函数——以上必须在 `unsafe` 块/`unsafe` 函数内。③ **safe 代码允许**：解引用 Ct 自有来源的 `T *`（`malloc` 结果、`&local`、字段、数组元素、`Box.at`、`Vec.at`、`Map.get`），空值判断由作者负责；这是 1.x 的既有语义，M3 不改。④ **safe 包装规则**（每个 C 函数一个包装）：包装签名只用 Ct 安全类型（`Str`、切片、`String`、`Vec`、`own T *`、`Result`/`Option`）；入参先验空、长度、容量、上下文，失败返回 `Result`/`Option`，不 `abort`（core OOM 除外）；`/* borrow */` 只在本调用内读写，不保存、不释放、不跨线程；`/* transfer-in */` 调用后归 shim，Ct 侧不再碰；`/* transfer-out */` 必须配成对释放函数（c-shim-contract O-4）；回调必须标 `/* ctx: isr|task */`，ISR 内禁止分配/阻塞/Drop/retain/release/`printf`；`.m.ct` 映射视为 C 调用，映射单元不得定义函数、不得分配、不得创建 `own`，每个映射必须有姊妹 `.shim.h` 写明三种所有权之一。⑤ **审计面**：`grep -n 'unsafe'` 得到全部 unsafe 块/函数；`grep -n '#ct-raw'` 得到全部 raw 块；`grep -n 'transfer-in\|transfer-out\|borrow'` 得到全部所有权标注；CI 只检查 safe 单元里没有这些出口（strict 已覆盖），不新增门禁编号。⑥ 跨线程：unsafe 调用继承 C 函数契约，语言不保证；`own`/`Drop` 不会自动调用 shim 的释放函数，除非包装类型显式 `impl Drop`（c-shim-contract O-8）。
**理由**：strict 边界已经把 `#include`/`extern`/`#ct-raw` 挡在 `.ct` 外，唯一缺的是「哪个 Ct 函数是 C 包装」的显式标记；用调用边界标记可以在不引入完整 provenance 分析的前提下让 safe 代码无法独立调用 C。
**替代方案**：所有 `T *` 解引用都要求 `unsafe`（否决：现有几乎全部代码与自举都解引用 Ct 自有指针，破坏面过大）；不加关键字、只靠文件边界（否决：无法标记单条 C 调用，审计粒度不够）；只做 block 不做函数标记（否决：整段包装函数都需要标记，块会重复且易漏）。
**影响**：LANG-71 的验收从「safe 代码不能裸解引用」改判为「safe 代码不能调用 C/FFI、不能手工内存操作；Ct 自有 `T *` 解引用仍 safe」；需要 REQ/REV 签字（§7-6）。迁移窗按 LANG-63：1 个 MINOR warning，下个 MAJOR 硬错；落点 [LANG-71 方案](lang71-unsafe-boundary-plan.md) + [memory-model](../memory-model.md) §8.3（补丁，待 EDITOR 复签）。

### D7 Send / Sync 与跨线程的真实支持

**决定**：① **不引入** `Send`/`Sync` 标记、trait、编译期检查；1.x 与 2.0 都不把线程安全写进类型系统。本文件只用「线程亲和 / 线程安全」这类文字分类，不产生可引用的类型名。② 真实支持：`atomic int/long/bool/void *` + `ct_atomic_load/store/cas`（一律 seq_cst）；`own` 的 move；C 函数指针 + `void *context` 线程入口；C shim/`.m.ct` 实现 pthread/平台线程。③ 非原子句柄（`String`/`U16String`/`Vec`/`Map`/`Box`/`Rc`）：同一句柄不得被两线程同时持有；跨线程只允许 **move**（原线程不再访问）或**深拷贝**；不得用 `retain()` 把同一句柄共享给另一线程；借用视图（`Str`、切片、`Vec.get`/`Map.get`、`Box.at`）不得跨线程保存。④ **不能承诺**：无数据竞争、无锁、acquire/release 内存序、全局可变状态线程安全、`Send`/`Sync` 编译错误、`Rc`/`Box` 跨线程、async/ISR/DMA 生命周期。`ct_str_live` 已原子化（SH-153 verified），但那只是调试计数器，不使 `String` 变成线程安全。⑤ M5 的 `ThreadAffine`/`ThreadSafe` **降为文档标签**（无语法、无检查），M5 交付 TSan 夹具 + 线程契约文档；若将来要类型级标记，必须新开 MAJOR 提案，不在 1.x。
**理由**：[线程契约](../threading-contract.md) §5 已写「不做 Send/Sync」，§2.2 已写非原子 RC 规则；[现代性处置](../reviews/2026-12-11-antigravity-modernity-evaluation.md) §3 明确不照搬 Rust Send/Sync；1.x 没有线程运行时，类型级标记无法兑现。
**替代方案**：加 `Send`/`Sync` 标记（否决：需要全类型推导与跨单元一致性，等于引入 Rust 级线程检查）；把容器 refcount 改成原子（否决：改变布局/ABI 与性能，且不能解决并发修改）；提供 `Arc` 即声称线程安全（否决：Arc 只解决共享所有，不解决数据竞争）。
**影响**：LANG-67 的「文档写清 Send/Sync 边界」由 §8 的文字契约满足，不产生代码；M5 需重写为「TSan + 文档」，删除标记承诺；`docs/threading-contract.md` §2.2/§5 只加链接，不复制本表；落点 `docs/memory-model.md` §8。

### D8 与 spec / threading-contract / `.m.ct` 的接口

**决定**：① **单一规范源**：`docs/memory-model.md` 是所有权/借用/释放/线程语义的规范源；`docs/language-spec.md` 是语法与代码生成的规范源，涉及语义的节必须链接到 memory-model；两者冲突时语义以 memory-model 为准，并在同一变更里修正 language-spec。② `docs/threading-contract.md` 是**面向包作者的派生契约**：保留其 §2.2（非原子 RC）、§2.3（借用视图不跨线程）、§3（seq_cst）、§5（不做 Send/Sync）；T3a 已加总链接与 `Rc`/`Arc`/`Weak` 边界句，逐节改为引用 memory-model（T3b）后续做。③ `.m.ct` 是 FFI 边，不是内存管理构造：不得定义函数（既有硬错）、不得分配、不得创建 `own`；每个映射的 C 声明来源必须是可审计的 shim 头（姊妹 `<base>.shim.h` 或显式 `#include` 的 shim），写明 `/* borrow */` / `/* transfer-in */` / `/* transfer-out */` 与 `/* ctx: … */`；映射调用按 D6 视为 unsafe。C 侧所有权以 shim 头为准。④ `Str`/切片跨 `.m.ct` 只走 `const char * + len`（N-6/N-7）；`.data` 只可下标，`cstr()` 是唯一复制出口。⑤ 文档同步：spec §4.71 的 Box 局部释放旧句已改为自动 `release`（LANG-44）；`docs/glossary.md` 与 `docs/memory-guide.md` 的入口仍待补（T4）。
**理由**：现有文档已经多处描述同一件事（spec、memory-guide、threading-contract、c-shim-contract），没有单一规范源就会继续漂移；`.m.ct` 的接口事实（不能定义函数、shim 所有权标注）已经在 spec §4.10/§4.66 与 c-shim-contract 里，不需要新机制。
**替代方案**：把 memory-model 写成 language-spec 的一节（否决：spec 已 4900+ 行，g4 单文档 ≤300 行的分拆原则；且内存模型需要独立评审）；让 threading-contract 继续做第二规范源（否决：两处口径会漂移）；把 `.m.ct` 的所有权标注升级成语法（否决：C 头注释是既有契约，改语法会破坏 C 互操作）。
**影响**：memory-model 与 spec/threading-contract 的链接与漂移修正（T2/T3）须同变更提交；glossary/memory-guide 入口（T4）后补，不阻塞 memory-model 签收；这些是文档改动，不改代码、不改 ABI；`docs/memory-model.md` 自身控制在 300 行内；落点 `docs/memory-model.md` §1/§9。

## 4 已实现 / 语义已定 / 未实现

| 条目 | 状态 | 证据或缺口 |
| --- | --- | --- |
| 值、`own`、`Drop`/AutoDrop、`defer`/`errdefer` | 已实现 | spec §4.9/§4.56/§4.58；SH-156 `v1.7.1` verified；`test/ast/329_struct_value_drop` |
| `String` 自动 retain/release、`Vec`/`Map`/`Box` 显式协议、局部句柄出口释放 | 已实现 | D-013 §3；spec §4.51/§4.70/§4.71；LANG-44 verified |
| `Box<T>` 布局、`new`、`::of`、`at()`、环告警 | 已实现 | D-016；spec §4.71；`test/ast/p81_box` |
| `Str` / 切片布局、边界检查、位置白名单 | 已实现 | spec §4.69/§4.70；SH-106、LANG-22 |
| 局部视图逃逸告警（return/temp/store） | 已实现 | SH-106（v0.88.2）；LANG-22（v1.1）；`test/ast/p106_str_escape`、`lang22_str_store.sh` |
| `atomic` + `ct_atomic_*`、`own` move、函数指针 + context | 已实现 | spec §4.59；[THREAD-1](https://github.com/samxxu/ct-governance/blob/main/docs/planning/thread-language-support.md) T0–T3，`test/thread/run.sh` 11/11 |
| OOM 统一 abort | 已实现并复核（SH-155 verified，2026-12-19） | 2026-12-19 core 分配失败分支统一 `abort()`；`test/memory/sh155_oom/run.sh` 覆盖 7 条路径 |
| `Rc<T>` 别名 | 未实现 | 仓内 `Rc<` 零命中；M2 落地；语义已在本文件 D2 定 |
| `Arc<T>` / `Weak<T>` | 未实现 | 仓内 `Arc<`/`Weak<` 零命中；2.0 落地；语义已定 |
| `unsafe` 块/函数标记 | 语义已定 | 无 `unsafe` 关键字；当前只有 strict C 边界；M3 落地 |
| `Send`/`Sync` | 语义已定（按设计不实现） | 线程契约 §5；M5 降为文档标签 |
| `goto` 跨 `own` 硬错 | 未实现 | 当前静默泄漏（spec §4.9/§4.16）；LANG-62 M4 落地 |

## 5 与 LANG-67 / 71 / 62 的依赖顺序

| 顺序 | 条目 | 依赖 | 进入条件 | 退出条件 |
| --- | --- | --- | --- | --- |
| 0 | **LANG-70 M0**（本计划 → `docs/memory-model.md`） | 无 | 本计划签字 | REQ/USER 签 §7；check-docs 绿 |
| 1 | **SH-155**（M1，OOM） | D3 | LANG-70 D3 先签 | 每个 core 构造器 OOM abort 夹具绿；无零句柄 OOM 分支 |
| 2 | **LANG-67**（M2，`Rc` 别名） | D2 | D2 签字；M2 窗口；不与 O7 并行 | `Rc<T>` 与 `Box<T>` 同布局/同符号正例；不改 C ABI |
| 3 | **LANG-71**（M3，`unsafe` 边界） | D6 + LANG-67 的 RC 分类（`Box`/`Rc` 非原子、`Arc` 原子） | D6 签字；REV 复核决策 | safe 代码调用 shim 负例红；`unsafe` 可搜索；迁移窗 |
| 4 | **LANG-62**（M4，逃逸诊断） | D5 + D6 | D5 签字；LANG-71 的 unsafe 逃生口先落地 | 局部逃逸/存储负例红；安全形态不误报；不做跨过程 |
| 5 | **Arc/Weak 2.0** | D2 + MAJOR 授权 | USER 批准 2.0（§7-3） | 原子控制块 + `Weak::upgrade` 正例；跨线程 TSan 夹具 |

- **关键改判**：本计划把 MEM-OWN M2 的“`Box`→`Rc` 改名”改为“`Rc` 别名”，把 `Arc`/`Weak` 从 M2 移到 2.0。LANG-67 的验收随之拆分；这不是口头延后，是带签字项的排期改判（§7-2/§7-3）。
- **M3 不阻塞于 Arc 实现**：LANG-71 只需要 RC 的**分类**（非原子 vs 原子），分类已在 D1/D2 定死；`Arc` 代码可以 2.0 再落。
- **LANG-62 不得先于 LANG-71**：否则诊断没有 `unsafe` 逃生口，会误报 C 包装函数；LANG-62 也不得进入 `unsafe` 块内做借用分析。
- **与 O7 的冲突**：M1–M6 触碰 `selfhost/**`/`lib/core`，与 REF-3c O7.x 单写者冲突；本计划只写文档，不占用写者队列；M2–M6 仍受 MEM-OWN 路线 §3 的“不得并行”约束。

### 5.1 本计划的文档交付切片

| # | 交付 | 文件 | 验收 | 估算 |
| --- | --- | --- | --- | --- |
| T1 | memory-model.md 正文（D1–D8 落表；已落文 2026-12-12） | `docs/memory-model.md` | A70-1…A70-10；ACC 按 memory-model §12 豁免或后续登记 | M |
| T2 | spec 链接 + §4.71 漂移修正（已补 2026-12-12） | `docs/language-spec.md` | check-docs 绿；§4.71 不再说「作者显式 release」 | S |
| T3 | 线程契约加总链接 + RC 边界（T3a 已补）；逐节引用 T3b 后续 | `docs/threading-contract.md` | 总链接可解析；写明 `Arc`/`Weak` 1.x 不提供；`Rc` 仍非原子 | S |
| T4 | 术语与指南入口（待补） | `docs/glossary.md`、`docs/memory-guide.md` | 词条存在；链接可解析 | S |
| T5 | roadmap 与 LANG-67/71/62 验收改写（已补 2026-12-12） | 三个 issue、`docs/planning/memory-model-roadmap.md` | 与 §5 逐条一致；REQ 复核对齐 | S |

## 6 可验收判据与反例

**A70-P1**：`docs/design/lang70-memory-model-plan.md` 存在，`python3 test/docs/check-docs.py` 退出 0；文档 ≤300 行。
**A70-P2**：D1–D8 每节都有「决定 / 理由 / 替代方案 / 影响」；全文没有未决占位符或延后表述。
**A70-P3**：§2 总表覆盖 LANG-70 要求的九类（值、`own`、`Rc`、`Arc`、`Weak`、`Str`、切片、`T *`、`unsafe`），且每行都有「语义 / 跨线程 / 释放 / 状态」四格。
**A70-P4**：§4 三态表无空状态；每行至少一个 spec 节或 issue 作为证据。
**A70-P5**：§5 依赖表包含 LANG-67/71/62 的先后与进入/退出条件，且没有循环。
**A70-P6**：§7 只列 REQ/USER 签字项，本文件没有自签字段。

`docs/memory-model.md` 落地后的判据（写进该文档的验收节）：

- **A70-1**：每行都有语义/跨线程/释放；全文只在「不做」里出现 borrow checker，不写「完整借用检查器」承诺。
- **A70-2**：与线程契约一致：`Box`/`Rc` 非原子、`Arc`/`Weak` 1.x 不提供、无 `Send`/`Sync` 类型。
- **A70-3**：OOM 表与 SH-155 一致；OOM 注入夹具下每个 core 构造器 SIGABRT，`ct_str_live_count()` 不增；不存在返回零句柄的 OOM 分支。
- **A70-4**：清理顺序夹具覆盖嵌套 `defer`/`errdefer`/`own`、`return err:`、`break`/`continue`、显式 `impl Drop` 关闭字段胶水；ASan 无 double free/UAF。
- **A70-5**：SH-106 与 LANG-22 既有夹具全绿；新增负例证明跨过程逃逸**不被诊断**（如实标注，不假装覆盖）。
- **A70-6**：safe 代码直接调用 shim/`.m.ct` 负例红；`unsafe` 块/函数正例绿；`grep -n unsafe` 能列出全部 unsafe 点；safe 单元 `#ct-raw`/`#include` 仍硬错（strict 既有）。
- **A70-7**：两线程各持独立 `String` 的 TSan 夹具干净（SH-153 已证）；故意共享同一 `String` 的夹具产生 TSan race 并被登记为“契约违反可被 TSan 发现”，**不进入默认绿门禁**。
- **A70-8**：`Rc<T>` 与 `Box<T>` 布局/符号一致的正例；`Arc`/`Weak` 在 1.x 是硬错或未声明类型。
- **A70-9**：`.m.ct` 映射缺 `/* borrow */`/`/* transfer-* */` 时 lint/评审红；`#ct-raw` 只出现在 `.shim.c`/`.m.ct`；`Str` 跨 shim 只用 `const char * + len`。
- **A70-10**：`docs/memory-model.md` ≤300 行；check-docs 绿；所有链接可解析。

**反例（必须写进 memory-model，防误读）**：

| 反例 | 纠正 |
| --- | --- |
| `Box<T>` 是 move-only | 否；`Box` 是 RC，`retain`/`release` 共享 |
| `Rc<T>` 是原子的 | 否；1.x `Rc`/`Box` 非原子；原子的是 2.0 的 `Arc` |
| `Weak` 延长对象生命 | 否；`upgrade()` 可能返回 none |
| `Str`/切片拥有并释放 buffer | 否；无 Drop，不释放 |
| `T *` 跨线程安全 | 否；由 C 决定，语言不保证 |
| `unsafe` 是沙箱或线程安全保证 | 否；只是把 C 边界显式化 |
| OOM 返回空句柄可恢复 | 否；core 一律 abort；零值只表示空/none |
| `defer` 在 `own` 之后执行 | 否；`defer` 先于 `own` |
| 字段按逆序 Drop | 否；按声明顺序 |
| 显式 `impl Drop` 仍自动释放字段 | 否；显式 impl 整体关闭胶水 |
| 跨过程借用逃逸会被诊断 | 否；只做局部形态，跨过程由契约 + ASan |

## 7 需要 REQ/USER 签字的事项

| # | 事项 | 建议签署人 | 不签的后果 |
| --- | --- | --- | --- |
| 1 | 本计划整体（D1–D8）与 `docs/memory-model.md` 的内容边界 | REQ（LANG-70 关闭条件要求）+ USER | LANG-70 不能关闭；memory-model 不能作为规范发布 |
| 2 | **改判 MEM-OWN M2**：1.x 只加 `Rc` 别名，`Arc`/`Weak` 移到 2.0；`Box` 1.x 不加弃用 warning | USER | LANG-67 验收无法拆；M2 排期与 roadmap 冲突 |
| 3 | 2.0 MAJOR：`Rc<T>` 转正、`Box<T>` 硬切；`Arc`/`Weak` 在 2.0 落地 | USER | 命名迁移没有终点，LANG-67 只能长期挂起 |
| 4 | OOM 统一 abort，并据此改判 SH-155 验收（去掉“可恢复空句柄”选项） | REQ | SH-155 策略未定，M1 无法收口 |
| 5 | 1.x/2.0 都不引入 `Send`/`Sync` 标记；M5 的 `ThreadAffine`/`ThreadSafe` 降为文档标签 | REQ + USER | M5 承诺与线程契约 §5 冲突 |
| 6 | LANG-71 的 `unsafe` 采用“调用边界”口径；LANG-71 验收从「safe 不能裸解引用」改判为「safe 不能调用 C/FFI、不能手工内存操作」 | REQ + REV | LANG-71 无法在 1.x 实现原字面验收 |
| 7 | LANG-62 的边界：不做跨过程、容器存储维持 warning、`goto` 跨 `own` 在 M4 改硬错 | REQ | LANG-62 会被要求做 borrow checker |

> 本稿只列签字项，**不代签、不自签**；签字以 `docs/decisions/` 或 REQ/USER 的书面记录为准。

## 8 本计划不做什么

- 不写 `docs/memory-model.md` 正文（本文件只定内容；签字后另起文档）；
- 不改 `selfhost/**`、`lib/core/**`、测试或 issue 状态；
- 不实现 `Rc`/`Arc`/`Weak`/`unsafe`/`goto` 检查；
- 不承诺完整 borrow checker、跨过程生命周期、线程安全类型系统；
- 不新增语言关键字、运行时、GC 或线程库。
