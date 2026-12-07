# LANG-58 · trait 成员方法的 C ABI 适配层

| 项 | 值 |
| --- | --- |
| 模块 | language ABI / `--lib` / EmitHeader / package-guide |
| 定性 | **能力缺口 + 契约设计**：trait 成员方法目前不能进入 C ABI；需要一个受控 adapter，不是把 Ct vtable 直接暴露给 C |
| 严重度 | **P2**（不影响现有 C ABI；影响 trait API 的 C 消费与库设计） |
| 锚点 | `77c6a3ff8`（2026-12-08） |
| 依据 | [language-spec §4.57](../../docs/language-spec.md#457-c-abi-静态库ct-build---libphase-39仅-ct-ast)、[package-guide §5](../../docs/package-guide.md#5-c-abi-静态库ct-build---lib)、[c-interop-semantics-matrix](../../docs/c-interop-semantics-matrix.md) |
| 状态 | **open** |
| 提出 | REVIEW，2026-12-08 |
| owner | ARCH 定契约；DEV 做 emitter/adapter；VERIFY 做 C 消费者夹具 |
| next | 先定 A（不透明句柄 + 自由函数 wrapper）为默认；wrapper 由 emitter/`--lib` 自动生成，不手建 adapter 源文件；不直接导出 Ct vtable。非 1.3.x patch，排入下一 MINOR/phase 设计 |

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

Ct 侧由 `--lib` 的 ABI pass 从 trait/impl 自动生成 wrapper；包作者不写 adapter 文件：

```ct
// 只在源 trait 上显式标记；具体语法由 ARCH 定
pub c_abi trait Step {
    int step(int n);
}

pub struct Counter { int n; }
impl Step for Counter { ... }
```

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

- 只有显式标记/显式清单的 trait/方法进入 ABI；
- wrapper 由 emitter 生成，不新增手写 `.h.ct` adapter；
- 参数/返回只能使用 C ABI 支持的类型；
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

- 扫描显式导出的 trait/impl；
- 为每个可导出方法生成 C 自由函数定义；
- 把声明写进 `.abi.h`，把定义写进本次构建的生成 `.c`（或编译器-owned 的 ABI 目标文件）；
- 只对显式候选生效，不自动导出所有 trait 方法，不扩大现有 `.abi.h` 面。

显式候选的载体二选一，由 ARCH 定：

1. 源级标记（如 `pub c_abi trait` / `c_abi` 方法标记）；
2. 包清单的显式导出清单（`ct.pkg` 的 ABI 列表），不新增语言语法。

手工 wrapper 只允许作为临时探针，不作为交付形态。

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
| A1 | 显式标记的 trait 方法可由 `--lib` 自动生成 wrapper；C 消费者只看到不透明句柄与自由函数，包作者不写 adapter 源文件 |
| A2 | `.abi.h` 不出现 `_iface` / `_vtbl` / 内部 vtable 槽 |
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
- 不把 thin wrapper 与对象内部重构混为一个提交。

## 6. 关联

- [SH-137 OO 单元化](../selfhost/sh137-oo-unitization.md)：区分“C ABI 薄壳”与内部自由函数债务；
- [LANG-51](lang-51-exported-header-generic-layout.md)：导出头的布局/不透明规则；
- [REQ-ABI-2](../../docs/planning/requirements-pool.md)：ABI 哈希只折叠名字，不是签名；本 issue 不依赖哈希做契约。
