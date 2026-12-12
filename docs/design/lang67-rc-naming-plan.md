# LANG-67 方案 · `Box` 改名 / RC 语义 / `Arc`/`Weak`

> 中文。ARCH 起草 2026-12-12，锚点 `v1.7.11`（issue 锚点 `v1.7.0`）。
> 状态：accepted（EDITOR `judge-p39-2` 2026-12-12 复签；REV 终审 verified `9776760ab`）。
> 决策：USER 2026-12-12 确认——Box 1.x 无 warning、2.0 硬切走 LANG-63 例外；Arc/Weak 只 2.0、Weak 只配 Arc；Rc 为编译期拼写别名；RC 计数按本方案；2.0 **既有 Box/Rc** 内部 ABI/符号不变，`Arc`/`Weak` 为 2.0 新增类型（additive，新增 16/8 布局、控制块、`Arc_*`/`Weak_*` 符号与 `lib/core/Arc.h.ct`）；Send/Sync 沿用 LANG-70 D7。
> 性质：**决定稿**。只写文档，不改源码、不碰 `selfhost/**`、不自签；签收与 issue 状态见 §11。
> 依据：[LANG-67](../../issues/lang/lang-67-rc-naming-arc-weak.md)、[内存模型](../memory-model.md)（accepted；§4/§5/§6/§9/§11/§13）、[LANG-70 方案](lang70-memory-model-plan.md) D2/D7、[spec §4.71](../language-spec.md)、[LANG-63 政策](../process/breaking-change-policy.md)、[线程契约](../threading-contract.md) §2/§5、[`Box.h.ct`](../../lib/core/Box.h.ct)（只读）。
> 语义口径：RC/线程语义的单一源是 [内存模型](../memory-model.md)；本文件引用它，并对 §4.6 打补丁（补计数初值、`weak_count`、`Weak` 显式协议、drop 顺序与单块分配；**补丁已复签**，见 memory-model §14），不另立第二套语义。

| 项 | 值 |
| --- | --- |
| 目标 | 1.x 落 `Rc<T>` 同布局拼写别名；定死 `Box` 保留/2.0 硬切；`Arc<T>`/`Weak<T>` 只定语义、2.0 落地 |
| 承担 | ARCH（本稿）；实现归 M2/2.0 的 DEV；签收见 §9 |
| 版本 | 锚点 `v1.7.11`；现状探针用 `ct-ast v1.7.11` seed（2026-12-12） |
| 不变量 | 1.x C ABI/布局/符号不变；2.0 只改用户源码规范名，**既有 Box/Rc** 布局与内部符号不变；`Arc`/`Weak` additive 新增；不引入 `Send`/`Sync` |
| 现状 | 1.x 规范名 `Box<T>`；`Rc<` 在仓内零命中；`Arc<`/`Weak<` 零命中；写它们报 `use of an undeclared variable`（实测 `ct-ast v1.7.11` seed，2026-12-12） |

## 1 结论摘要

1. **`Rc<T>` 是编译期拼写别名**，不是 typedef、不是新类型：在类型名解析层把 `Rc`/`core::Rc` 规范化为 `Box`/`core::Box`，IR、实例标签、C 符号只看到 `Box`。同布局、同符号、同 ABI、同显式 `retain` 协议。
2. **1.x `Box<T>` 仍是规范名，不加任何弃用 warning**；2.0 才把 `Rc<T>` 转正并把 `Box<T>` 硬切为 `error: 'Box<T>' was removed in Ct 2.0; write 'Rc<T>'`。
3. **`Arc<T>`/`Weak<T>` 在 1.x 只有语义、没有实现**；2.0 与 `Rc` 转正同一 MAJOR 落地。`Weak` 只能从 `Arc::downgrade()` 得到，永不配 `Rc`/`Box`。
4. **计数**：1.x `Box`/`Rc` 是 8 字节头里的非原子 `int refs`（初值 1）；2.0 `Arc` 是 `{atomic strong; atomic weak}`，初值 `1/1`（强引用自带一个隐式弱计数）。2.0 中 payload drop 先于控制块释放；无 `Weak` 时 strong 归零即 free，有 `Weak` 时最后一个 `Weak` 释放后 free（隐式弱计数作哨兵，`weak_count = raw − 1`）；OOM 一律 `abort()`，不返回零句柄。
5. **跨线程与 [memory-model](../memory-model.md) §9 完全一致**：1.x/2.0 都不引入 `Send`/`Sync`；非原子句柄（`String`/`Vec`/`Map`/`Box`/`Rc`）只能 move 或深拷贝；`Arc` 只保生命周期，不让 `T` 变成线程安全。
6. **API**：不存在 `Box::new`/`Box::get`（`new T {…}` 是语法，借用视图是 `at()`）；`Rc` 沿用同一组方法；`Arc` 用 `Arc<T>::of(v)`、`downgrade()`、`strong_count()`/`weak_count()`；**不提供 safe wrapper**，也没有 `Send`/`Sync`/`Mutex` 包装。
7. **2.0 的既有 RC 代码生成名不变**：`Box`/`Rc` 仍发 `Box_*`/`ct_Box_hdr`，句柄仍 16 字节、头 8 字节；只有**用户源码**的规范名从 `Box` 换成 `Rc`。`Arc`/`Weak` 是 2.0 新增类型：新增 16/8 字节布局、控制块、`Arc_*`/`Weak_*` 符号与 `lib/core/Arc.h.ct`，属 additive，不改既有 `Box`/`Rc` 的 ABI/符号。这样 2.0 可由最后一个 1.x（M2+）seed 直接构建，既有 RC ABI 不动。
8. **验收**：M2 用 `lang67_rc_alias.sh` 钉同布局/同符号/无 warning/不自动克隆/环告警；2.0 用 `lang67_arc_weak.sh` 钉 `Arc`/`Weak` 正例与 `E-LANG-006/007` 负例；跨线程复用 `test/thread` 的 compile-only 负例与 TSan 正例。

## 2 决策表

| # | 决策 | 决定 | 依据 / 后果 |
| --- | --- | --- | --- |
| D67-1 | `Rc` 的机制 | **编译期拼写别名**：类型位置 `Rc<…>`/`core::Rc<…>` → 规范化 `Box`/`core::Box`；不建 alias 类型、不发 `Rc_*`、不改 `lib/core/Box.h.ct` | 复用 LANG-24 的名字解析别名路径；typedef 需要泛型别名语法（LANG-24 非目标），新类型要新布局/新符号（违反 ABI 不变） |
| D67-2 | `Box` 生命周期 | 1.x 保留规范名且**不 warning**；2.0 硬切：`Box<` 报 `E-LANG-006`，不保留别名；`Box` 不接 `<` 时仍是普通标识符 | memory-model §13 签收项⑥/⑦（USER 2026-12-12 已确认）；无 warning 窗，2.0 需 LANG-63 §1.3 例外（D67-7） |
| D67-3 | `Arc`/`Weak` 范围 | 1.x 只定语义（[memory-model](../memory-model.md) §4.6），无实现、无 `lib/core` 单元；2.0 与 `Rc` 转正同一 MAJOR 落地；`Weak` 只配 `Arc` | LANG-70 D2；单单元 `Arc` 是半成品承诺（lang70 D2 替代方案已否决）；非原子控制块无法支持弱引用 |
| D67-4 | RC 计数语义 | 见 §4：1.x 非原子 `refs`；2.0 `strong`/`weak` 原子且 `1/1` 起，last strong drop payload、无 Weak 时即 free / 有 Weak 时最后一个 Weak 释放后 free（`weak_count = raw − 1`）；OOM `abort`；`refs` 仅诊断 | memory-model §4/§5；本方案补齐 §4.6 未写明的初值、隐式弱计数与可见性 |
| D67-5 | 跨线程 | 不引入 `Send`/`Sync` 标记/检查；非原子句柄禁止两线程同持，只 move/深拷贝；借用视图不得跨线程保存；`Arc` 可跨线程但 `T` 仍须满足线程约束 | memory-model §9、threading-contract §2.2/§5；编译器不检查，负例是 compile-only + TSan 手工证据 |
| D67-6 | API 迁移 | `new T {…}` 仍是构造语法（1.x 得 `Box`，2.0 得 `Rc`）；`::of`/`retain`/`release`/`refs`/`at` 同名；`Arc` 用 `::of` 不用 `new`；`Weak` 用 `upgrade`；**无 safe wrapper** | D-016 §4；不扩大语法面；`Rc` 是零成本别名 |
| D67-7 | 兼容/弃用窗 | M2：`Rc` 与 `Box` 都无 warning；`Rc` 必须至少在一个已发布 MINOR 中可用后才可发 2.0；2.0 硬切按 LANG-63 §1.3 由 USER 签例外 decision | LANG-63 §1.1/§1.3；不让 `Box` warning 破坏 1.x 语料，同时留下可审计的硬切依据 |
| D67-8 | 验收/负例 | §7/§8：别名正例、ABI 逐字节、`refs` 不变、跨线程 compile-only、2.0 `E-LANG-006/007` 负例 | LANG-67 验收五项逐条映射；每项有命令与阈值 |
| D67-9 | 2.0 代码生成与自举 | 用户源码名 `Box`→`Rc`，**既有 `Box`/`Rc` 的内部名不变**（`Box_*`/`ct_Box_hdr`/16+8 字节）；`lib/core/Box.h.ct` 保留内部模板声明；`Arc`/`Weak` 为 2.0 新增（16/8 布局、控制块、`Arc_*`/`Weak_*`、`lib/core/Arc.h.ct`，additive）；2.0 树由最后 1.x（M2+）seed 构建，再做 fixpoint | 避免 2.0 同时改既有 ABI/符号/goldens；新增 Arc/Weak 不触碰既有 RC 句柄；M2 别名让最后 1.x（M2+）seed 能读 2.0 树 |
| D67-10 | 诊断 | M2 新增 `E-LANG-005`（`Arc`/`Weak` 1.x 不可用）；2.0 新增 `E-LANG-006`（`Box` 已删）、`E-LANG-007`（`Rc` 无弱句柄）；`Rc` 别名本身不产生诊断；2.0 时 `E-LANG-005` 标 retired（`Arc`/`Weak` 已可用），不重编号 | LANG-25 码表只追加；码号按当前表预分配（`E-LANG-001` 已登记，002–004 由 LANG-71 预占），冲突时顺延、文本不变；`W-LANG-001`（`box<T>`）保持 dead/不可达 |

## 3 语法、布局与 ABI

### 3.1 M2：`Rc<T>` 别名（1.x）

- **语法**：`Rc`/`core::Rc` 只在**类型位置且后接 `<`** 时是别名；`int Rc;`、`r.Rc`、形参 `Rc` 仍是标识符。别名覆盖声明、参数、返回、字段、嵌套泛型（`Vec<Rc<T>>`）、`impl<T> Rc<T>` 模式与 `Rc<T>::of(...)` 接收者。
- **类型等价**：`Rc<T>` 与 `Box<T>` 是同一类型，可互赋值、互传参、互赋字段、互作容器元素，无转换诊断。`Rc<T> b = a;` 只复制 16 字节句柄，**不 retain**（“不自动克隆”）。
- **用户声明优先**：同单元声明 `struct Rc<T>` 时用户声明获胜（与 `struct Box` 同规则），不报重复定义；1.x 不为此 warning，2.0 前必须改名（§6.2）。
- **不是 typedef**：语言不引入泛型类型别名语法；`Rc` 本身不作为类型符号登记（用户声明仍可在符号表里遮蔽它），`--emit-c`/`--emit-h` 里没有 `Rc` 拼写。

```ct
/* M2：同一类型、同一符号、无 warning */
struct Record { int id; String tag; }
Rc<Record> a = new Record { 1, "x" };   /* 与 Box<Record> 等价 */
Rc<Record> b = a.retain();              /* refs = 2 */
Rc<Record> c = a;                       /* refs 仍 2：句柄拷贝，不自动 clone */
b.release();                            /* refs = 1 */
Record *p = a.at();                     /* 借用视图，release 后失效 */
```

- **诊断**：`Rc` 别名静默；`--deny-deprecated` 对它无效。`Arc<…>`/`Weak<…>`（M2 起）报 `E-LANG-005`，文本固定为 `'Arc<T>' is not available in Ct 1.x; it lands in 2.0`（`Weak` 同式）。`Box` 仍静默。2.0 起 `E-LANG-005` 标 **retired**（`Arc`/`Weak` 已可用），编号不回收。
- **扫描器**：`Driver`/`Module`/`SourceScan` 的“是否加载 `core::Box` 单元”判定必须同时认 `Box<` 与 `Rc<`；环告警（`W-MEM-005`）与容器 glue 走同一规范化路径。漏改的表现是 `Rc` 源文件不加载内建层或漏报直接环。

### 3.2 2.0：`Box` 硬切与 `Rc` 转正

- 2.0 源码规范名是 `Rc<T>`；`Box<`/`core::Box<` 报 `E-LANG-006`：`'Box<T>' was removed in Ct 2.0; write 'Rc<T>'`。`Box` 不接 `<` 仍是普通标识符。
- **不保留 `Box` 别名，也不降为 warning**；硬切依据是 §9-3 的 LANG-63 §1.3 例外 decision，不是默认路径。
- **内建模板保留内部名**：`lib/core/Box.h.ct` 继续声明 `pub struct Box<T>`，作为内建定义单元（按 built-in 层加载，不参与用户入口硬切）；2.0 只把用户入口 `core::Rc`/`Rc<` 映射到它、删掉 `core::Box`/`Box<` 入口。这样既有 `Box_*` 符号自然不变，2.0 不需要内部映射表；`lib/core/Box.h.ct` 顶部注释在 2.0 实现提交里补一句「用户规范名 `Rc<T>`，`Box<T>` 是内部模板名」（本方案不改源码）。
- `new T {…}` 在 2.0 产出 `Rc<T>`；`Rc<T>::of(v)` 仍是复制构造。`Box_*`/`ct_Box_hdr` 作为既有 RC 的内部稳定名保留（D67-9），既有 RC 源码迁移后 `--emit-c` 逐字节不变（`--no-line`）。

### 3.3 2.0：`Arc`/`Weak` 目标形态（语义见 memory-model §4.6）

- `Arc<T>` 16 字节 `{cb, ptr}`；`Weak<T>` 8 字节 `{cb}`；控制块 8 字节 `{atomic int strong; atomic int weak;}`。**单块分配**：控制块 + 对齐填充 + payload，`ptr = (char *)cb + round_up(8, _Alignof(T))`。`Weak` 只存 `cb`，`upgrade()` 用静态 `T` 重算 `ptr`，因此 §4.6 的 8 字节 `Weak` 可成立。
- `Weak<T>` 只能由 `Arc<T>::downgrade()` 产生；`Rc<T>`/`Box<T>` 没有 `downgrade`。2.0 对 `Rc<T>.downgrade()` 报 `E-LANG-007`：`'Weak<T>' can only be obtained from 'Arc<T>'; 'Rc<T>' has no weak handle`。
- `Arc<T>::of(v)` 是唯一构造；**不扩展 `new`**（`new` 仍绑定唯一的规范 RC 句柄，避免按期望类型推导分配类型）。`Arc<Str>`/`Arc<T[]>` 与 `Box` 同样硬错。

```ct
/* 2.0；1.x 对 Arc/Weak 报 E-LANG-005 */
Arc<Record> a = Arc<Record>::of(r);      /* strong=1, weak=1 */
Arc<Record> b = a.retain();              /* strong=2 */
Weak<Record> w = a.downgrade();          /* weak=2（含隐式弱计数） */
b.release(); a.release();                /* strong=0：drop payload；weak 仍 2（哨兵+1 个 Weak） */
Option<Arc<Record>> u = w.upgrade();     /* none()：强引用已归零 */
w.release();                             /* weak=1 且 strong=0：free 控制块 */
```

### 3.4 ABI 表

| 项 | 1.x（M2） | 2.0 |
| --- | --- | --- |
| 规范源码拼写 | `Box<T>`（`Rc<T>` 可用、静默） | `Rc<T>`（`Box<T>` 报 `E-LANG-006`） |
| 既有 Box/Rc 句柄布局 | 16 字节 `{h, ptr}`；头 8 字节 | **不变** |
| 既有 Box/Rc 内部实例标签/符号 | `Box_<T>` / `Box_<T>__new`、`__copy`、`__payload_release` | **不变**（源码改名不重命名既有内部符号） |
| C ABI 导出 | 不是 C ABI 类型（spec §4.71） | 同 |
| `Rc` 是否新增符号 | 否 | 否 |
| `Arc<T>` | 1.x 不可用（`E-LANG-005`） | **新增**：16 字节 `{cb, ptr}`；控制块 8 字节；`Arc_*` 符号；`lib/core/Arc.h.ct`（additive） |
| `Weak<T>` | 1.x 不可用（`E-LANG-005`） | **新增**：8 字节 `{cb}`；`Weak_*` 符号；由 `Arc` 单元提供（additive） |
| 构建 seed | 现有 seed 可编（无新语法） | 最后 1.x（M2+）seed 可编 2.0 树 |

## 4 RC 计数语义

### 4.1 1.x：`Box`/`Rc`（非原子）

| 项 | 决定 |
| --- | --- |
| 计数 | 8 字节头 `{int refs; int aux;}`；`refs` 非原子，`new`/`::of` 初值 1；`retain` +1，`release`/`drop` -1 |
| 归零 | `refs == 0` 时先按静态类型释放 payload（`String` Drop、容器/嵌套 `Box` release、普通 struct 递归），再 `free(h)`；句柄置零 |
| immortal | `Box`/`Rc` **不用** `refs = -1`；immortal 只属于 `String`/`U16String` 字面量与空串 |
| 二次 `release` | 已置零句柄是 no-op（沿用 `Box` 既有行为，不提升为目标保证；`Vec`/`Map` 仍 `abort`，不改） |
| `refs()` | 公开读数：零句柄返回 0；仅诊断快照，不得用于控制流、别名检测或并发决策 |
| 容器 glue | `Vec<Rc<T>>` 插入 retain、容器 release 释放；值拷贝/赋值/传参**不** retain（D-016 §4） |
| OOM | 分配失败 `abort()`；`Box_<T>__new/__copy` 已生成 `if (h == 0) abort()`，`Rc` 继承；不存在零句柄 OOM 信号 |
| `aux` | 保留为 0，不承载语义；`refs` 溢出（`INT_MAX`）不检查，属程序错误 |

`refs` 可见性：Ct 侧只能经 `refs()` 读；`ct_Box_hdr` 字段是实现细节，`b.h`/`b.ptr` 用户读写是硬错；C 输出里可见不等于 API 契约。

### 4.2 2.0：`Arc`/`Weak`（原子，seq_cst）

| 项 | 决定 |
| --- | --- |
| 计数初值 | `strong = 1`，`weak = 1`（强引用自带一个隐式弱计数） |
| `retain`/`release` | 原子加/减；`strong` 降到 0：drop payload，若 `weak == 1`（无 `Weak`）立即 `free(cb)`，否则保留控制块；`Weak.release()` 后 `strong == 0 && weak == 1` 时 `free(cb)`；隐式弱计数作哨兵不递减，`weak` 不归零；零句柄 `release` no-op，同一非零句柄的两份拷贝各自 release 仍是作者责任（不可检测） |
| `downgrade` | `weak += 1`，返回 `Weak{cb}`；零句柄返回 `{cb = 0}` |
| `upgrade` | 仅当 `strong != 0` 时 CAS `strong + 1`，成功返回 `Arc{cb, ptr}`，否则 `none()`；不分配 |
| 计数读数 | `strong_count()` 读 raw strong；`weak_count()` 返回 raw weak − 1（无 `Weak` 时为 0）；均为快照 |
| `Weak` 协议 | `Weak` 有自己的 `retain()`/`release()`；局部句柄出口按 LANG-44 注入 `release()`；`upgrade()` 不消耗 `Weak` |
| 局部释放 / Drop | `Arc`/`Weak` 声明 `use Drop`；局部句柄按 LANG-44 出口自动 `release()`，转手给字段/全局/按值传参时不再注入（同 `Box`）；字段胶水调 `Drop` |
| drop 顺序 | payload drop 先于控制块 `free`；`Weak` 释放不触发 payload drop；payload 只 drop 一次；哨兵使 `weak` 最小为 1，`weak_count()` 恒为 raw − 1 |
| 环 | `Arc` 环泄漏，作者责任；不做运行期环回收，`leaks` 的 `W-MEM-005` 只覆盖 `Box`/`Rc` 字段直接环 |
| OOM | 分配失败 `abort()`；`downgrade`/`upgrade`/`Weak.release` 不分配 |
| 可见性 | 只能经 `strong_count()`/`weak_count()` 读；控制块字段是实现细节；计数是快照，不作同步原语 |
| 内存序 | 内部一律 seq_cst，与 memory-model §9/threading-contract §3 一致；不新增 acquire/release API |
| 溢出 | `strong`/`weak` 溢出（`INT_MAX`）不检查，属程序错误（同 1.x `refs`） |

## 5 跨线程（与 memory-model §9 一致）

- **不引入 `Send`/`Sync`**：无关键字、无 trait、无编译期检查；`ThreadAffine`/`ThreadSafe` 只是文档标签。
- 1.x 的非原子句柄 `String`/`U16String`/`Vec`/`Map`/`Box`/`Rc`：同一句柄不得被两线程同时持有；跨线程只允许 **move**（原线程不再访问）或**深拷贝**；不得用 `retain()` 把同一句柄共享给另一线程。1.x 没有 `Arc`，因此不存在合法的跨线程 RC 共享。
- 2.0 的 `Arc`/`Weak` 可跨线程，但 `T` 必须自身可跨线程；`Arc` 只保证控制块与 payload 的生命周期，**不**保证 `T` 的并发修改安全；语言不提供锁/内部可变性，需要时由包的 C shim 提供 mutex。
- `Str`、切片、`Vec.get`/`Map.get`、`Box.at`/`Arc.at` 的借用视图不得跨线程保存；需要时先复制成 owning 句柄。
- 编译器**不**检查上述规则；违反是数据竞争，由 TSan/ASan/review 兜底。共享句柄仍能编译（见 §7 N6），这是如实声明的不承诺，不是缺口待补。
- **“不静默”的口径**：文字契约（本节 + [线程契约](../threading-contract.md) §2.2）+ 可搜索的 compile-only 负例 + TSan 证据，**不是**新增编译器诊断；memory-model D7 已裁定不引入 `Send`/`Sync` 类型级检查。

## 6 API 与迁移

### 6.1 API 对照

| 1.x | 2.0 | 说明 |
| --- | --- | --- |
| `Box<T> b = new T { … }` | `Rc<T> b = new T { … }` | `new` 是语法，不是 `Box::new`；2.0 产出 `Rc` |
| `Box<T>::of(v)` | `Rc<T>::of(v)` | 复制构造，payload owning 叶 retain |
| `b.retain()` / `b.release()` / `b.refs()` / `b.at()` / `b.drop()` | 同名 | 语义不变；`at()` 是唯一借用视图 |
| `Box<T>::new` / `Box::get` | **不存在** | 本方案不新增；`new` 是语法，取元素用 `at()` |
| — | `Arc<T>::of(v)`、`retain`、`release`、`at`、`downgrade`、`strong_count`、`weak_count` | 2.0；无 `Arc::new` |
| — | `Weak<T>`：`upgrade()`、`retain()`、`release()`；无 `new`/`at` | 只由 `Arc::downgrade()` 产生 |
| safe wrapper | **无** | `Rc` 是零成本别名；`Arc`/`Weak` 是 core 类型；不提供 `Send`/`Sync`/`Mutex` 包装，也不新增 C 包装层 |

所有 RC 类型都**没有** `::new` 静态方法：`new` 是语法，`::of` 是复制构造（`Arc` 也只提供 `::of`，不提供 `Arc::new`/`Rc::new`）。

1.x 的 `Rc` 与 `Box` 同受跨单元句柄限制（[spec §4.71](../language-spec.md)：`ct build` 跨单元 `Box<T>` 尚不支持）；2.0 的入口条件（§6.2）要求跨单元 RC 句柄，届时解除该限制。

`safe wrapper` 的边界：`Rc`/`Arc`/`Weak` 本身不调用 C、不需要 `unsafe`；但 `.m.ct`/shim 头仍不得出现这些 Ct 内部类型（沿 spec N-6），C 侧只传 `T *`/`void *`。跨线程可变共享只能由包用 C shim + mutex 实现，语言不给包装类型。

### 6.2 迁移步骤

**M2（1.x，落 `Rc` 别名）**

1. 解析/名字解析：类型位置认 `Rc`/`core::Rc` 并规范化为 `Box`；覆盖 `::of` 接收者、`impl<T> Rc<T>`、嵌套泛型。
2. 扫描器：`Driver`/`Module`/`SourceScan` 把 `Rc<` 纳入内建层加载与环分析的触发词；不改 `lib/core`。
3. 诊断：`Arc<`/`Weak<` 报 `E-LANG-005` 并在 [码表](../diagnostics/codes.md) 登记；`Rc`/`Box` 静默；`--deny-deprecated` 对两者都不触发。
4. 夹具：`test/ast/lang67_rc_alias.sh`（§8），含 `Rc`/`Box` 混用、`Vec<Rc<T>>`、`Rc` 字段直接环、用户 `struct Rc` 遮蔽、`Arc/Weak` 负例。
5. 文档：spec §4.71 加“`Rc<T>` 为 1.x 别名、2.0 规范名”一段；[memory-model](../memory-model.md) §11 `Rc` 行由“未实现”改“已实现”；[glossary](../glossary.md) 补词条（T4）。
6. 不动 seed/bootstrap：编译器源码只加字符串比较与解析分支，`lib/core` 无语义改动，旧 seed 仍可构建。

**2.0（MAJOR）**

1. **入口条件**：先交付跨单元 RC 句柄（`Rc`/`Arc`/`Weak` 能出现在导出签名，实例/助手在属主单元发射，消费单元拿到原型）；未过则 2.0 不发布（lang70 明确否决单单元 `Arc`）。
2. 实现 `Arc`/`Weak`：单块控制块+payload、C11 原子（seq_cst）、`downgrade`/`upgrade`、`strong_count`/`weak_count`、OOM abort。
3. 全仓**用户可写源码**改名 `Box<T>`→`Rc<T>`（selfhost、test、examples、活跃文档）；`lib/core/Box.h.ct` 的内建模板声明保留 `Box<T>`（内部定义单元，见 §3.2），并在该文件顶部注释补一句「用户规范名 `Rc<T>`，`Box<T>` 是内部模板名」；**不**改内部标识符/字符串里的 `Box_*`、`ct_Box_hdr`。
4. 解析器：`Rc` 转正、`Box<` 报 `E-LANG-006`、`Rc.downgrade()` 报 `E-LANG-007`、2.0 `struct Rc` 声明报保留名硬错；码表登记两条新码，`E-LANG-005` 标 retired。
5. seed：`sh selfhost/seed-ct.sh build <seed-out>` 得到最后 1.x（M2+）seed 二进制，`<seed-out> build <2.0-tree>` 构建 2.0 编译器；2.0 编译器再编同一棵树，`--emit-c` 逐字节一致（除版本字符串，若生成物含版本）。**约束**：1.x seed 不认 `Arc`/`Weak`，所以 2.0 **编译器自身源码**不得用这两个类型（只作为字符串/语法实现存在）；`lib/core/Arc.h.ct` 由 2.0 编译器在编译用户程序时按需加载，不进入 seed 构建。
6. 文档：spec §4.71/§4.72、tutorial、package-guide、idioms 的 `Box` 拼写与跨单元限制同步；[memory-model](../memory-model.md) §11 的 `Arc`/`Weak` 行改「已实现」；[threading-contract](../threading-contract.md) §2.2/§5 改 2.0 口径；CHANGELOG 标 breaking；提供 §6.3 迁移配方。

### 6.3 弃用窗、例外与 ABI 不变条件

- **M2 无 warning**：`Rc` 是前向名，`Box` 仍是规范名；两者同时静默可用（D67-2）。
- **2.0 前至少一个已发布 MINOR 含 `Rc`**：用上一发布 tag 的编译器编译 `Rc<T>` 探针必须 rc=0；否则 2.0 不得硬切（保证用户有迁移窗口与 seed 能力）。
- **2.0 硬切是 LANG-63 §1.3 例外**（无 warning 窗），必须由 USER 在 2.0 的 MAJOR decision 中签：`reason` 引 LANG-70 D2（1.x 不给 `Box` 加 warning）、`scope` 限 `Box<T>`→`Rc<T>`、`signer: USER`、`expiry: v2.0.0`；该 decision 同时满足 PN-9 的 `major: 2`/`target: v2.0.0`/`signer`/`date`。缺 decision → 2.0 不得删 `Box`；回退方案是 2.0 保留 `Box` 为 warning 别名、3.0 删除（须 USER 另裁）。
- **ABI 不变条件（M2 必须全部成立，否则不是别名）**：① 规范化发生在类型检查/发射之前；② `lib/core` 无新单元、无布局/字段/头变化；③ 同一程序用 `Box` 与 `Rc` 编译的 `--emit-c --no-line` 逐字节相同，输出无 `Rc_` 符号；④ `ct index`/`--emit-h`/conformance/goldens 零变化；⑤ `p81_box` 与 goldens 全绿（`check-tsan` 走冻结 seed，不用于判定 M2 codegen）。
- **2.0 的“不变”限定在既有 Box/Rc**：既有 RC 句柄的布局/内部符号不变，变的是源码拼写与诊断；因此既有 RC 的 C ABI 不动，迁移后的程序生成物与 1.x 相同。`Arc`/`Weak` 是 2.0 **新增**类型（16/8 布局、控制块、`Arc_*`/`Weak_*`、`lib/core/Arc.h.ct`），属 additive，不是对既有 ABI 的修改。若将来要重命名 `Box_*`/`ct_Box_hdr`，属另一个 MAJOR 决定，本方案不授权。

**迁移配方**（按 LANG-63 §3 四段；1.x 可选，2.0 前必须）：

```text
旧写法:
    Box<T>（2.0 起硬错）；Box 作裸标识符不受影响
新写法:
    Rc<T>（2.0 规范名）；Arc<T>/Weak<T> 是 2.0 新增，不属于本配方
sed 配方（不能自动时写手工步骤）:
    # 只对用户单元执行；排除内建单元 lib/core/**
    git ls-files '*.ct' '*.h.ct' | grep -v '^lib/core/' |
        xargs sed -i '' -E 's/(^|[^A-Za-z0-9_])Box</\1Rc</g'   # macOS/BSD
    # GNU sed 去掉 -i 后的空串
不能自动迁移的情况:
    - 字符串/诊断/注释里的 “Box<T>”（sed 会误改；逐处人工改，2.0 诊断文本以 E-LANG-006 为准）
    - Box_* / ct_Box_hdr 等内部符号（不改）
    - --emit-c/--emit-h/goldens 里的 Box_* 期望（不改）
    - Box < T > 带空格写法（手工）
    - 用户自建 struct/typedef Rc/Arc/Weak（2.0 前必须改名；2.0 起 Rc 为保留内建模板名，声明报硬错）
    - lib/core/Box.h.ct 等内建单元（保留内部模板名，不参与用户改名）
```

> `sed` 只是第一遍候选；提交前必须 `git diff` 逐处确认字符串、诊断与注释，且 `grep -n 'Box_'` 仍应只出现在内部符号/期望里。

## 7 负例（夹具骨架）

| # | 构造 | 期望 |
| --- | --- | --- |
| N1 | `Rc<Record> b = a;`（不 retain） | `a.refs()`/`b.refs()` 仍为 1；`a.release()` 后读 `b` → ASan UAF（证明不自动克隆；实测 `Box` 同形态输出 `1 1`） |
| N2 | 1.x `Arc<int> x;`、`Weak<int> x;` | `E-LANG-005`，rc=1，文本固定 |
| N3 | 1.x 对 `Box<T>`/`Rc<T>` 值调 `.downgrade()` | 普通“无此方法”错误；不得提示“请改用 Arc”，1.x 没有弱句柄 |
| N4 | 2.0 `Box<Record> b = …;` | `E-LANG-006`，rc=1，提示 `write 'Rc<T>'` |
| N5 | 2.0 `Rc<Record> r; r.downgrade();` | `E-LANG-007`，rc=1 |
| N6 | 两线程共享同一 `Box`/`String`/`Vec` 句柄（`void *context` 各传一次） | **仍编译** rc=0（compile-only，不运行）；证明无静态检查；TSan 手工复现，与 memory-model §12-8 同口径，不进默认绿门禁 |
| N7 | 用户声明 `struct Rc<T>` 后写 `Rc<int>` | 用户声明获胜、无重复定义；2.0 前必须改名（§6.2） |
| N8 | Arc：最后一个强引用释放后 `Weak::upgrade()` | `none()`；payload 只 drop 一次；最后 `Weak.release()` 后 ASan/leak 干净 |
| N9 | `Rc::of`/`Arc::of` 分配失败（OOM 注入） | `SIGABRT`；不产生零/半初始化句柄；`refs` 不参与 OOM 判断 |
| N10 | `Vec<Rc<Record>> v; v.push(a);` | 插入后 `a.refs()` +1；`v.release()` 后 `a` 仍有效；值拷贝本身不 retain |
| N11 | `struct N { Rc<N> next; } use Drop` | `W-MEM-005` 直接环告警；证明 `Rc<` 已进环分析扫描器 |
| N12 | `int Rc;`、`r.Rc`、形参 `Rc` | 合法标识符，不被当成类型（上下文拼写边界） |
| N13 | 2.0 `struct Rc<T> { … }` 声明 | 硬错 `'Rc' is a reserved built-in template name`；不得静默遮蔽为普通 struct |

## 8 验收命令与阈值

> `<ct-ast>` = 本次 M2 构建出的编译器（`selfhost/check-ast.sh` 的 `$work/ct-ast`），不是 `command -v ct`。`<rc2-ast>` = 2.0 分支构建的编译器。

| # | 判据 | 命令 | 阈值 |
| --- | --- | --- | --- |
| A67-1 | 本文件存在、≤300 行、无死链 | `wc -l docs/design/lang67-rc-naming-plan.md; python3 test/docs/check-docs.py; echo $?` | `≤300`；`0` |
| A67-2 | M2 别名正例/混用/容器/环/用户遮蔽 | `sh test/ast/lang67_rc_alias.sh <ct-ast>` | `OK lang67/rc-alias`，rc=0 |
| A67-3 | 同 ABI：`Box`↔`Rc` 生成物逐字节相同 | 同上脚本内 `--emit-c --no-line` 双跑 + `cmp`；`grep -c 'Rc_'` | 逐字节相同；`Rc_` 命中 `0`；含 `Box_Record__new`/`__payload_release` |
| A67-4 | `Rc` 不自动克隆 + N1 | 同上脚本：`refs` 断言 + `-fsanitize=address` 负例 | refs 保持 1；ASan 报 UAF |
| A67-5 | 1.x `Box` 无 warning、`Rc` 无 warning | 同上脚本 `<ct-ast> build --deny-deprecated` 双跑 | 两条 rc=0，日志无 `deprecated` |
| A67-6 | `Arc`/`Weak` 1.x 不可用 | 同上脚本 N2 | `E-LANG-005`，rc=1 |
| A67-7 | 既有 Box 行为/布局/环/goldens 不变 | `sh test/ast/p81_box.sh <ct-ast>; sh selfhost/check-goldens-ast.sh <ct-ast>; sh selfhost/check-ast.sh` | 全绿；goldens 0 差异 |
| A67-8 | 跨线程：共享句柄仍编译、独立句柄 TSan 干净 | `sh test/thread/run.sh <ct-ast>`（新增 `05b_contract_shared_rc.ct` compile-only）；`sh selfhost/check-tsan.sh`（走冻结 seed；M2 不改 codegen） | compile-only rc=0；TSan 现有独立 `String` probe 无报告；故意竞争不进默认门禁 |
| A67-9 | 2.0 `Arc`/`Weak` 正例、`E-LANG-006/007` 负例、N13 保留名负例 | `sh test/ast/lang67_arc_weak.sh <rc2-ast>` | `OK lang67/arc-weak`，rc=0；N13 命中保留名硬错 |
| A67-10 | 2.0 跨单元 + 自举 | 2.0 分支两单元 `ct build`（`Arc` 在导出签名）；`sh selfhost/seed-ct.sh build <seed-out>` 得到 1.x（M2+）seed 二进制；`<seed-out> build <2.0-tree>` 构建 2.0 编译器；再用 2.0 编译器重编同一棵树并 `cmp` 两次 `--emit-c --no-line` | 构建/运行 rc=0；两次生成 C 逐字节一致；1.x（M2+）seed 可编 2.0 树；跨单元 `Arc`/`Weak` 入口条件未过则 2.0 不发布 |

> A67-3 的 `grep -c` 零命中时 rc=1，验收按输出 `0` 判，不按该 rc（同 LANG-71 A71-6 口径）。D67-10 的 `E-LANG-005/006/007` 是当前码表的预分配；落地时若被占用，按 LANG-25 顺延编号，消息文本不变。
>
> A67-10 的两单元构建是 2.0 的**入口条件**，不是普通用例：`Arc`/`Weak` 未出现在导出签名并通过消费单元前，不得宣称 2.0 RC 家族完成。
>
> **实现侧红条件**：A67-3 出现 `Rc_*`、布局/头差异或生成物不一致 → 说明别名被做成了新类型；A67-5 对 `Box`/`Rc` 任一 `--deny-deprecated` 变红 → 违反 1.x 无 warning；A67-8 的 compile-only 共享句柄若被编译器拒绝 → 偷偷引入了静态检查；A67-9 若在 1.x 分支跑出 `Arc` 正例 → 违反 1.x 不提供。

## 9 签字项（2026-12-12 已签）

| # | 事项 | 建议签署人 | 不签的后果 |
| --- | --- | --- | --- |
| 1 | 本方案整体（D67-1…D67-10），尤其 `Rc` 是拼写别名而非 typedef/新类型 | REQ（LANG-67 关闭条件） | LANG-67 不能进入 M2；实现无设计基线 |
| 2 | `Box` 1.x 不 warning、2.0 硬切；`Rc` 至少一个已发布 MINOR 后才可发 2.0 | USER（2026-12-12 D2 已确认，本项为落地口径复核） | 硬切没有用户授权；2.0 排期无法定 |
| 3 | 2.0 硬切走 LANG-63 §1.3 例外，并在 2.0 MAJOR decision 中写 `reason/scope/signer: USER/expiry` | USER | 无 warning 窗的删除不可执行；只能回退为 2.0 warning 别名、3.0 删除 |
| 4 | `Arc`/`Weak` 只 2.0 落地；`Weak` 只配 `Arc`；`Arc` 用 `::of` 不用 `new` | USER（收窄 LANG-67 1.x 验收） | 1.x 被迫承诺半成品并发类型 |
| 5 | RC 计数细节 + [memory-model](../memory-model.md) §4.6 补丁（`1/1` 初值、隐式弱计数、`weak_count`、零句柄 no-op、单块分配、drop 顺序） | REQ 复核对齐；**EDITOR 复签 §4.6 补丁** | 计数/drop 顺序无法验收；memory-model 补丁不生效 |
| 6 | 跨线程不引入 `Send`/`Sync`、编译期不检查、共享句柄负例为 compile-only、故意竞争不进默认绿门禁 | REQ（复核 memory-model D7 落地口径） | 会被要求做类型级线程检查 |
| 7 | 2.0 **既有 Box/Rc** 内部符号/布局不变；`Arc`/`Weak` 2.0 新增（additive）；跨单元 RC 句柄为 2.0 入口条件；2.0 用户源码全仓改名（`lib/core` 内建模板保留内部名） | REQ + USER（2.0 范围） | 2.0 要么改 ABI，要么发单单元 `Arc` |
| 8 | 验收夹具名/命令与阈值（A67-1…A67-10） | REQ；VERIFY 在实现后独立复跑 | 无法判定 M2/2.0 是否完成 |

> USER 2026-12-12 已确认 1–8 项；REV 终审 verified `9776760ab`；第 5 项的 memory-model §4.6 补丁由 EDITOR `judge-p39-2` 复签（见 §11）。2.0 的 decision 编号仍由 REQ 按现有序列分配。

## 10 不做什么与反例

**不做**：不改源码/issue 状态/`selfhost/**`（本任务）；不引入泛型类型别名语法；1.x 不实现 `Arc`/`Weak`、不加 2.0 模式开关；不做 `Weak` 配 `Rc`；不做运行期环回收/自动克隆/GC；不引入 `Send`/`Sync`/线程运行时/mutex；不做跨线程静态检查；不改既有 Box/Rc 的 C ABI 布局或内部符号；`Arc`/`Weak` 只按 2.0 additive 新增；不另立第二套语义（只打 §4.6 补丁，已复签）。

| 误读 | 纠正 |
| --- | --- |
| `Rc<T>` 是新类型或 typedef | 否；编译期拼写别名，同一类型、同一符号、同一 ABI |
| `Rc` 会自动 clone | 否；`=`/传参只复制句柄不 retain；只有容器元素 glue 会 retain |
| 1.x 的 `Box` 会 warning | 否；1.x 全程静默；2.0 直接硬切（有 USER 例外 decision） |
| 2.0 会改既有 RC 句柄的内部符号/ABI | 否；只改源码拼写，`Box_*`/`ct_Box_hdr`/16+8 字节不变（`Arc`/`Weak` 是新增类型，另计） |
| `Arc` 让 `T` 线程安全 | 否；只保生命周期；`T` 的并发修改仍需包自己加锁 |
| `Weak` 延长对象生命 / 可配 `Rc` | 否；`upgrade()` 可能 `none()`；只能从 `Arc::downgrade()` 得到 |
| `refs()` 可用于并发/别名判断 | 否；非原子快照，仅诊断 |
| 1.x 已有 `Arc` 实现、只是没写文档 | 否；`Arc<`/`Weak<` 报 `E-LANG-005`，无 lib/core 单元、无符号 |
| 共享句柄会被编译器拦住 | 否；仍能编译（N6），是契约不是检查 |

## 11 签收（2026-12-12）

- USER 决策：2026-12-12 确认 Box 1.x 无 warning、2.0 硬切走 LANG-63 例外；Arc/Weak 只 2.0、Weak 只配 Arc；Rc 为编译期拼写别名；RC 计数按本方案；2.0 既有 Box/Rc ABI/符号不变、Arc/Weak additive；Send/Sync 沿用 LANG-70 D7。
- REV 终审 verified：commit `9776760ab`（方案 286 行；memory-model 223 行）。
- EDITOR `judge-p39-2` 2026-12-12 **accepted**：本方案整体；memory-model §4.6 补丁，生效范围 `57f17ed24..9776760ab`（§4.6、§14；其余节未改）。
- 非阻断：N13 只覆盖 Rc（Arc/Weak 迁移检查未覆盖）；sed 只覆盖 `.ct`/`.h.ct`（文档手工迁移）；§13⑥ 与无 warning 的对应在 2.0 MAJOR decision 复核。
