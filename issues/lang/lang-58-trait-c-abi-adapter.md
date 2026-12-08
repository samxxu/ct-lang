# LANG-58 · trait 成员方法的 C ABI 适配层

| 项 | 值 |
| --- | --- |
| 模块 | language ABI / `--lib` / EmitHeader / package-guide |
| 定性 | **能力缺口 + 契约设计**：trait 成员方法目前不能进入 C ABI；需要一个受控 adapter，不是把 Ct vtable 直接暴露给 C |
| 严重度 | **P2**（不影响现有 C ABI；影响 trait API 的 C 消费与库设计） |
| 锚点 | `77c6a3ff8`（2026-12-08） |
| 依据 | [language-spec §4.57](../../docs/language-spec.md#457-c-abi-静态库ct-build---libphase-39仅-ct-ast)、[package-guide §5](../../docs/package-guide.md#5-c-abi-静态库ct-build---lib)、[c-interop-semantics-matrix](../../docs/c-interop-semantics-matrix.md) |
| 状态 | **verified** |
| 提出 | REVIEW，2026-12-08 |
| owner | ARCH 定契约；DEV 做 emitter/adapter；VERIFY 做 C 消费者夹具 |
| window | **v1-PH-4 / v1.4.0（已开卡，2026-12-08）**：S0 契约/ADR 先行；S2 等 `v1.3.8` 收口 |
| next | 进入 [v1-PH-4](../../docs/phases/v1-PH-4/card.md) S0：先定 `ABI` 标记、`pub` 兼容、根/项目模型、生命周期、命名；S0 签收前不写代码。不直接把 Ct vtable 暴露给 C。 |

## 1. 问题

当前 `--lib` 只导出**根 `.h.ct` 内、C 兼容签名的 `pub` 函数**。trait 成员方法：

```ct
pub trait Step {
    int step(int n);
}

impl Step for Counter {
    int step(int n) { ... }
}
```

不能出现在 `.abi.h`：

- 没有独立的 C 函数名；
- 有隐式 receiver；
- 方法可能依赖 vtable 分派；
- Ct 不承诺跨版本 vtable 槽 ABI（[§4.57](../../docs/language-spec.md#457-c-abi-静态库ct-build---libphase-39仅-ct-ast) / vtable 说明）。

因此 C 消费者看不到 `step`，只能看到自由函数。现在缺的是**官方、自动生成、可测试的 adapter 规则**；不应要求包作者再维护一个手写的 adapter 文件。

## 2. 建议契约

### A（默认）

**不透明句柄 + 每个方法一个 C 自由函数**：

```c
struct Counter;                    /* 不透明，不暴露布局 */

struct Counter *counter_new(void);
int  counter_step(struct Counter *self, int n);
void counter_free(struct Counter *self);
```

Ct 侧由 `--lib` 的 ABI pass 从 **方法定义** 自动生成 wrapper；包作者不写 adapter 文件：

```ct
pub trait Step {
    int step(int n);
}

pub struct Counter { int n; }

impl Step for Counter {
    ABI int step(int n)
    {
        return self.n + n;
    }
}
```

设计已敲定：

- `pub` 只表示 Ct 单元/模块可见性，不再兼任 C ABI 导出；
- `ABI` 是独立关键字，只标在**方法定义**上，不标 impl 块；
- `ABI` 与 `pub` 可以同时出现，但语义互不替代；
- `ABI` 方法所属的 receiver 类型来自 impl，因此 wrapper 有明确类型；
- 一个项目只生成一个公共 `.abi.h` 和一个 ABI `.c`。

生成的 C 侧：

```c
struct Counter;                         /* 不透明 */
int Counter_step(struct Counter *self, int n);   /* 生成的 .abi.h 声明 */
```

```c
int Counter_step(struct Counter *self, int n)     /* 生成的 .c 定义 */
{
    return Counter_step_impl(self, n);
}
```

规则：

- 只有带 `ABI` 的方法进入 ABI；`pub` 不再自动导出；
- wrapper 由 emitter 生成，不新增手写 `.h.ct` adapter；
- 参数/返回只能使用 C ABI 支持的类型；
- 一个项目汇集为一个 `.abi.h` + 一个 `.abi.c`；
- receiver 用 `struct X *` 显式传入；
- trait/vtable/`_iface` 不出现在 `.abi.h`；
- 生命周期/释放函数必须成对出现在 C 接口；
- 泛型方法不能直接导出；按具体实例生成具体 wrapper，或拒绝；
- static trait 方法天然映射为自由函数，不需要 receiver。

### B（需要多态时）

如果 C 侧需要在多个实现之间切换，但不暴露 vtable：

```c
struct StepObj;
struct StepObj *step_new_counter(void);
struct StepObj *step_new_other(void);
int step_call(struct StepObj *self, int n);   /* 内部仍走 Ct trait */
```

这是一条单一 dispatch 入口；C 不需要知道有几个实现，也不需要 vtable 布局。

### C（不推荐默认）

显式、版本化 vtable：

```c
struct step_vtbl {
    uint32_t abi_version;
    size_t   size;
    int (*step)(void *self, int n);
};
```

只有插件/回调系统确实需要函数指针表时才做。必须：

- 布局 append-only；
- 版本/大小字段；
- 明确 `self` 生命周期；
- 有独立 ABI 文档和 ABI 版本检查。

**不采纳直接暴露 Ct 内部 vtable 的方案**：目前没有槽位 ABI 承诺，暴露即冻结内部布局。

## 3. 实现范围

### S1 契约与文档

- 在 `package-guide` 增加“trait 的 C ABI 适配”小节，给出 A/B 示例；
- 明确 C 侧只看到不透明 `struct X;` + 自由函数；
- 明确不能导出泛型方法/接口值/`Box<T>` 等。

### S2 emitter/`--lib` 自动生成（必需）

不新增手写 adapter 文件；`ct build --lib` 的 ABI pass 负责：

- 扫描所有带 `ABI` 的方法定义；
- 在方法所属 impl 的生成单元里发出一个内部 bridge 符号（用于 ABI C 文件调用）；
- 把所有 wrapper 声明汇总到一个项目的 `.abi.h`；
- 把所有 wrapper 定义生成到一个项目的 `.abi.c`；
- 只对 `ABI` 方法生效，不自动导出所有 trait 方法，不扩大现有 `.abi.h` 面；
- `pub` 不影响 ABI，`ABI` 不自动获得 Ct 的 `pub` 可见性。

手工 wrapper 只允许作为临时探针，不作为交付形态。

### S2.1 单 ABI C 文件的可见性前提

一个项目的所有 wrapper 放进一个 `.abi.c`，wrapper 仍要能调用方法实现。  
ABI pass 必须为每个 `ABI` 方法在**定义单元**发出一个内部 bridge：

```c
/* 定义单元生成，hidden/内部链接 */
int Counter_step_bridge(struct Counter *self, int n);
```

```c
/* 唯一的项目 ABI C */
int Counter_step(struct Counter *self, int n)
{
    return Counter_step_bridge(self, n);
}
```

规则：

- bridge 可以由 ABI pass 生成，不需要作者手写；
- bridge 使用 hidden visibility / 内部链接，不进 `.abi.h`；
- 不能要求把 trait 方法改成 `pub` 才能生成 bridge；
- 如果实现单元只能提供 static 方法，bridge 必须与它在同一个 C 单元生成；
- 不能为了单 ABI C 文件而把整个项目拼成一个 translation unit；那会重新引入 static/宏/顺序问题。

### S3 多实现与命名规则

- 单实现：`<Type>_<method>`；
- 多实现：生成 B 的 opaque dispatch handle，或为每个实现生成明确后缀的 wrapper；不把 vtable 暴露给 C；
- 重名/重载/泛型实例冲突在 ABI pass 前硬错；
- wrapper 命名、可见性、版本号和 `.abi.h` 顺序由 ARCH 定规则。

### S4 测试

- 单实现：opaque `Counter` + `counter_step`，C 编译/链接/运行；
- 多实现：B 的 `StepObj` dispatch，C 侧不依赖具体类型；
- 静态 trait 方法 → 自由函数；
- 泛型方法/接口值/Box 等负例：明确拒绝；
- `.abi.h` 断言：无 `_vtbl` / `_iface` / Ct vtable 符号；
- 现有 `--lib` golden 不变（除新增 fixture）。

## 4. 验收判据

| # | 判据 |
| --- | --- |
| A1 | 带 `ABI` 的方法定义可由 `--lib` 自动生成 wrapper；C 消费者只看到不透明句柄与自由函数，包作者不写 adapter 源文件 |
| A2 | 一个项目只生成一个 `.abi.h` 和一个 `.abi.c`；`.abi.h` 不出现 `_iface` / `_vtbl` / 内部 vtable 槽 |
| A2.1 | `pub` 不再自动导出 C ABI；`ABI` 方法即使不是 `pub` 也能生成 bridge/wrapper |
| A3 | receiver 的创建/销毁/空指针/失败语义在头文件文档中明确 |
| A4 | 泛型方法、接口值、`Box<T>` 等不能进入导出面，给出稳定诊断 |
| A5 | 多实现可用 B 的单一 dispatch，不需要 C 看到 vtable |
| A6 | 不改变既有 `--lib` 导出面；golden 仅在新增 fixture 处变化 |
| A7 | 文档示例可从 C 侧编译运行，`package-guide` 与 spec 口径一致 |

## 5. 不做什么

- 不把 Ct trait/vtable 直接作为 C ABI；
- 不承诺 vtable 槽跨版本稳定；
- 不自动导出所有 trait 方法；不要求包作者新增手写 adapter 单元；
- 不做泛型 C ABI；
- 不在本 issue 中改现有 Ct 语义或现有 `.abi.h` 面；
- 不把 thin wrapper 与对象内部重构混为一个提交；
- 不为了“单 ABI C 文件”把整个项目拼成一个 C translation unit。

## 6. 关联

- [SH-137 OO 单元化](../selfhost/sh137-oo-unitization.md)：区分“C ABI 薄壳”与内部自由函数债务；
- [LANG-51](lang-51-exported-header-generic-layout.md)：导出头的布局/不透明规则；
- [REQ-ABI-2](../../docs/planning/requirements-pool.md)：ABI 哈希只折叠名字，不是签名；本 issue 不依赖哈希做契约。

## 处置（DEV，2026-12-08）

> 主张已修复；状态字段留给 REV 复核后改 `verified`。

| 判据 | 结果 |
| --- | --- |
| A1 显式 ABI 方法 → 不透明句柄 + 自由函数 | `ABI` 标记已由 `Parser.h.ct` 识别（`ABI f()` 仍是返回类型 `ABI` 的普通方法）；A 夹具 `.abi.h` 只有 `struct Counter;` 与 `ct_Counter_new/free/step` |
| A2 一个项目一个 `.abi.h` / `.abi.c` | `--lib` 产物 `<root-base>.abi.h` + 至多一个 `<root-base>.abi.c`；无 ABI 方法时产物集合不变 |
| A3 `pub` 既有行为不变 | `test/ast/lib_contract.sh` 27 项绿；`test/modules/p39_lib/lib.expected.abi.h` 逐字节不变 |
| A4 泛型/接口/Box 稳定诊断 | `test/ast/abi_adapter.sh` 10 条负例，含 `trait value`、`Box<T>`、`by-value struct`、`std type`、`own`、`variadic method`、`generic impl`、ADT receiver；均在写产物前失败 |
| A5 多实现 B 单一 dispatch | B 夹具 C 消费者输出 `12 15`；`.abi.h` 无 `_vtbl/_iface/__vptr`；`.abi.c` 内 `struct ct_StepObj { int tag; void *self; }` |
| A6 既有 `--lib` 面不变 | `lib_contract.sh` 与 p39 golden 同上；无 ABI 项目 `ABI_HASH` 不变 |
| A7 文档示例可编译运行 | spec §4.57.1 / package-guide §5.2 / D-055 示例名已对齐实际 `ct_` 前缀；A/B 夹具的 C 消费者由 `cc -Wall -Wextra` 编译、链接、运行 |

证据：

```console
$ sh test/ast/abi_adapter.sh ./.temp/ct-seed
abi-adapter: OK (51 checks)
$ sh test/ast/lib_contract.sh ./.temp/ct-seed
lib-contract: OK (27 checks)
$ bash selfhost/check-seed.sh
check-seed: OK (123 .c + 125 .h, two rebuild rounds byte-identical, hand-edit negative red)
```

实现提交见 v1-PH-4 卡的 S2–S5 记录；`v1.4.0` tag 未自动打。
