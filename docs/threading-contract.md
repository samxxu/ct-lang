# Ct 线程所有权契约（THREAD-1 T0/T2）

> 状态：**推荐契约，2026-12-10**；不新增语言关键字、不实现线程运行时。
> 适用：包作者用 C shim/线程库实现线程、线程池、mutex、channel 时。
> 非目标：Ct 语言内 scheduler / mutex / channel / 线程池。
> 语义源：[Ct 内存模型](memory-model.md)（所有权/借用/释放/线程语义）；本文件只写包作者义务，不复述语义。

## 1 定位

Ct 只提供**能被包安全使用**的基础语义：

- `own` 所有权；
- `atomic` 原子操作；
- C 函数指针 + `void *context` 入口；
- 句柄不跨线程共享的规则。

线程 API、线程池、同步原语、平台适配全部由包实现。

## 2 所有权

### 2.1 `own`

- `own T *p` 是 owning 指针，作用域结束自动释放；
- 只在语言已定义的 move 位置转移（局部 return、ADT 载荷等）；
- 不把 `own` 当“可随便跨线程传递”的句柄；
- 跨线程传递必须由包显式约定：**转移后原线程不再访问**。

> T1/T3 已确认当前编译器实际支持的 move 位置：函数形参**不是** move 位置，形参位置写
> `own` 是编译期硬错（`'own' is only allowed inside a function body`）；包不要用 `own` 形参
> 传递所有权，改用显式 `transfer-in` 约定或工厂返回值。

### 2.2 引用计数句柄

`String` / `Vec` / `Map` / `Box` 的引用计数**不是原子操作**；`Rc<T>` 是 `Box<T>` 的 M2 别名，仍非原子；`Arc<T>` / `Weak<T>` 在 1.x 不提供（2.0 才落地）。因此本契约不包含跨线程原子共享句柄。

规则：

- 同一句柄不得被两个线程同时持有；
- 跨线程只能：
  1. **move**：原线程不再使用；或
  2. **深拷贝**：各线程独立句柄；
- 不得用 `retain()` 把同一句柄“共享”给另一个线程；
- 需要共享只读数据时，包自己提供不可变/深拷贝策略。

### 2.3 借用视图

`Str`、切片、`Vec.get` / `Map.get` 结果是借用视图：

- 不拥有、不延长生命周期；
- 不得跨线程保存；
- 需要跨线程时先复制成 owning 句柄。

## 3 原子操作

现有：

```ct
atomic int
atomic long
atomic bool
atomic void *
```

操作：

```ct
ct_atomic_load(&x)
ct_atomic_store(&x, v)
ct_atomic_cas(&x, &expected, desired)
```

规则：

- 当前一律 **seq_cst**；
- 够用于标志、计数、一次性发布；
- 不把 `atomic` 当容器/字符串的线程安全方案；
- acquire/release 内存序不在首版；需要时另立需求；
- 不用原子操作实现 `String`/`Vec`/`Map` 的引用计数。

## 4 线程入口

推荐 ABI：

```c
int worker(void *context);
```

- Ct 侧只传函数指针 + `void *context`；
- context 的所有权、释放、错误码由包定义；
- Ct 闭包不可逃逸，不能直接作为线程入口；
- 需要捕获数据时，包用显式 context struct，不用闭包。

## 5 禁止项

- 不做 `Send` / `Sync` 标记；
- 不提供 `Arc` / `Weak`；`Rc` 是 `Box` 的 M2 别名，仍非原子；
- 不做 async/await；
- 不做借用检查器；
- 不保证全局可变状态线程安全；
- 不把 `own` 句柄同时给两个线程；
- 不把捕获闭包传线程；
- 不在语言内实现 mutex/condvar/channel。

## 6 包作者义务

| 项 | 要求 |
| --- | --- |
| context | 明确 `transfer-in` / `borrow` / `transfer-out` |
| 错误 | 线程创建/加锁/等待失败要有显式错误码 |
| 释放 | context、线程句柄、同步对象成对释放 |
| 平台 | pthread / Windows / RTOS 由包 shim 适配 |
| 全局状态 | 包自行保证或文档声明不安全 |
| 文档 | 每个 API 标注“是否可跨线程”“谁释放” |

## 7 T1 探针清单

| 探针 | 目的 |
| --- | --- |
| `own` 局部 return | 确认 move 不重复释放 |
| `own` 作为参数 | 确认当前实际语义；不通过则包不走该路径 |
| `atomic int` 计数 | 多线程累加无丢失 |
| `atomic void *` 发布 | 一次性初始化可见 |
| 函数指针 + context | 线程入口可调用，context 可释放 |
| 共享 `String` 负例 | 证明不能跨线程 retain/共享 |

## 8 验收

- 契约每项有“允许/禁止”；
- T1 探针编译/运行；
- 包作者能按本文写出 pthread shim；
- 不引入语言线程关键字/运行时；
- 不改变现有 C ABI。
