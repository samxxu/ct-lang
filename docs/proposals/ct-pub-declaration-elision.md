# 提案：Ct 源文件取消重复的 `pub` 声明

| 项 | 值 |
| --- | --- |
| 状态 | **有条件接受并已排期（2026-12-08）**：进入 [REF-4](../planning/ref4-pub-declaration-elision.md)；R4-1 S2 通过前不删源码 |
| 范围 | `.ct` 源文件的 `pub` 声明/定义形态；不改 C ABI、不改生成 `.h`/`.c` 的分离模型 |
| 关联 | [CallTemps.h.ct](../../selfhost/ct-ast/ast/CallTemps.type.ct#L60-L66)、[TBuilder.h.ct](../../selfhost/ct-ast/tir/TBuilder.type.ct#L550) 的 static 前向声明 |
| 结论 | `pub` 定义本身就是对外契约；源文件不再手写同签名的 `pub` 声明。`static` 只在前向引用/互递归时保留声明 |

## 0. 问题

`CallTemps.h.ct` 现在是：

```ct
pub struct CallTemps { ... }

pub int  calltemps_nargtemp(void);
pub void calltemps_set_nargtemp(int v);
pub int  calltemps_noutconv(void);
pub void calltemps_set_noutconv(int v);
pub struct ct_ArgTemp *calltemps_argtemp_at(int i);
pub struct ct_OutConv *calltemps_outconv_at(int i);
pub void calltemps_reset(void);

pub int calltemps_nargtemp(void) { return g_calltemps.nargtemp; }
/* ... */
```

这里有两份同签名 `pub`：

- 第一份是传统 C 的“头文件声明”习惯；
- 第二份是实际定义；
- 对 Ct 来说，`pub` 已经是导出契约，第一份是重复的源级样板。

同样的问题散布在 `ast/`、`grammar/`、`emit/` 等单元；它让源码看起来像 C 的 `.h` + `.c`，而不是“一个对象/单元 + 接口”。

## 1. 现状验证：`pub` 定义已经能生成 C 原型

当前 `ct v1.3.7` 的最小验证（无前置声明）：

```ct
pub int bar(void)
{
    return foo();
}

pub int foo(void)
{
    return 7;
}
```

`ct compile` 生成：

```c
int ct_bar(void);
int ct_foo(void);

int ct_bar(void) {
    return ct_foo();
}
int ct_foo(void) {
    return 7;
}
```

这说明：

- 源文件的 `pub` 定义已经被 emitter 用来生成 C 原型；
- `foo` 定义在后、调用在前，也不需要源级前置声明；
- 源级 `pub` 声明不是“让 C 能编译”的必要条件。

**生成后的 C 仍然保留 `.h` 声明 + `.c` 定义**，那是 C 的分离编译要求；本提案只取消 **`.ct` 源文件里的重复声明**，不取消生成 C 的头文件声明。

## 2. 规则

### 2.1 `pub` 定义即契约

```ct
pub int calltemps_nargtemp(void)
{
    return g_calltemps.nargtemp;
}
```

不再写：

```ct
pub int calltemps_nargtemp(void);   // 删除
```

导出面由 `pub` 定义决定；emitter 负责：

- 在单文件 C 里生成必要的原型；
- 在多文件模式下把 `pub` 定义写进生成的 `.h`；
- 保持 ABI/符号名不变。

### 2.2 `static` 仍按 C 的“先声明后使用”处理

`static` 不是导出契约，生成的 `.h` 里没有它；它只需要满足 C 单元内的可见性。

#### A. 定义在前，使用在后：不需要声明

```ct
static int helper(int x)
{
    return x + 1;
}

pub int api(void)
{
    return helper(1);
}
```

这里 `helper` 的定义在 `api` 之前，C 编译器已经看到它，**不需要**：

```ct
static int helper(int x);   // 不必要
```

#### B. 使用在前，定义在后：需要前向声明，或调整顺序

```ct
pub int api(void)
{
    return helper(1);       // C 此时还没看到 helper
}

static int helper(int x)
{
    return x + 1;
}
```

这不能直接编译，因为 `helper` 在使用点还没有声明。两种合法写法：

```ct
static int helper(int x);   // 必要：先给 C 一个原型

pub int api(void) { return helper(1); }
static int helper(int x) { return x + 1; }
```

或者把 `helper` 的定义移到 `api` 前面。

**建议优先调整定义顺序**；只有顺序无法调整时才写 forward declaration。

#### C. 互递归：必须保留声明

```ct
static int even(int n);
static int odd(int n);

static int even(int n)
{
    if (n == 0) return 1;
    return odd(n - 1);
}

static int odd(int n)
{
    if (n == 0) return 0;
    return even(n - 1);
}
```

两个函数互相调用，谁也不能“先定义再使用”，所以两个 `static` 原型都需要保留。  
这不是传统 C 的坏习惯，而是 C 的可见性规则；`pub` 自动原型不覆盖 `static` 的互递归。

### 2.3 现有 `TBuilder` 的例子

[TBuilder.h.ct:550](../../selfhost/ct-ast/tir/TBuilder.type.ct#L550)：

```ct
static int tb_type_of(struct TBuilder *tb, int n, int hint);
```

这是合法的前向声明：`tb_type_of` 在后面定义，且被更早的 helper 调用；不能因为“看起来像 C”就删。

同文件还有：

- `tb_expr` 原型（[L1211](../../selfhost/ct-ast/tir/TBuilder.type.ct#L1211)）
- `tb_stmt` 原型（[L1224](../../selfhost/ct-ast/tir/TBuilder.type.ct#L1224)）
- `tb_block` 原型（[L1602](../../selfhost/ct-ast/tir/TBuilder.type.ct#L1602)）

这些应按“是否真的前向引用/互递归”逐一判断，而不是一刀切。

## 3. 实施步骤

### S1：夹具与红证

先加一个负例和正例，不改源码：

- 正例：只有 `pub` 定义、没有 `pub` 声明；`ct compile` 生成的 C 必须含原型；
- 正例：`ct build --emit-c=multi` 生成的 `.h` 必须含该 `pub` 定义的原型；
- 负例：`static` helper 使用在前、定义在后且无声明，必须报 C 可见性错误（或 Ct 明确诊断）；
- 正例：`static` 互递归两个声明必须通过。

### S2：确认 emitter 的导出来源

验证当前 `pub` 定义是否已经进入：

- 单文件 C 的 prototype 生成；
- multi-file `.h` 的导出面；
- 跨 unit import 的符号表。

如果 multi-file 仍依赖显式 `pub` 声明，需要改 emitter 的导出登记，不是直接删源码。

### S3：机械清理 `pub` 声明

只删除“同文件、同签名、后面有 `pub` 定义”的声明：

```ct
pub int f(void);          // 删除
pub int f(void) { ... }   // 保留
```

不删除：

- 只有声明、没有定义的 ABI/外部符号；
- `pub trait` 的方法声明（trait 合约不是函数定义）；
- 有特殊属性/文档语义的声明（若 emitter 尚未搬运这些信息）。

### S4：`static` 清理

按文件逐一处理，不跨文件自动改：

- 先调整定义顺序；
- 无法调整才保留 forward declaration；
- 互递归成对声明保留；
- 删除“定义在前、使用在后”的冗余 static 声明。

### S5：门禁

至少跑：

```sh
ct compile fixture.h.ct
ct build --emit-c=multi fixture.h.ct
sh selfhost/check-seed.sh
bash selfhost/check-ast.sh
```

重点断言：

- 生成 C 的 `.h` 原型齐全；
- `.c` 定义/调用顺序不变或只差允许的声明顺序；
- 生成 C 的 ABI/符号不变；
- 所有既有 goldens 通过。

## 4. 风险

| 风险 | 处置 |
| --- | --- |
| multi-file 头文件当前可能从显式声明生成，而非定义 | S2 先验证；必要时改 emitter 导出登记，不能只删源码 |
| `pub` 声明上带文档/属性，删除会丢语义 | 先确认属性/文档是否随定义；不确认就不删 |
| `static` 前向声明被误删 | 按文件看调用图；互递归/前向引用保留 |
| 生成 C 的声明顺序变化 | 只允许“原型由 emitter 统一生成”的顺序变化；ABI/行为不变 |
| 与旧 seed 的生成差异 | 重新生成 seed，`check-seed` 两轮；不把源码清理与行为改动混在一次提交 |

## 5. 不做什么

- 不改 C 的 `.h`/`.c` 分离模型；生成头仍需要原型；
- 不删除 `static` 互递归声明；
- 不删除只有声明、没有定义的 ABI 符号；
- 不在本次改动中改 `pub` 语义、可见性或 ABI；
- 不把“删声明”与“改函数体/行为”放进同一提交。

## 6. 验收

- `CallTemps.h.ct` 的 7 个 `pub` 声明删除后，生成 C 的 `.h` 仍含 7 个原型；
- 单文件 `ct compile` 与 multi-file `ct build --emit-c` 均通过；
- 跨 unit `import ast::CallTemps` 仍能调用；
- `static` 互递归夹具仍需要且保留声明；
- `check-seed`、`check-ast`、相关 goldens 全绿；
- 生成 C 的符号/ABI 与基线一致，只有源级声明块消失。

## 7. 结论

**同意取消 Ct 源文件里的重复 `pub` 声明。**  
`pub` 定义是契约；emitter 生成 C 原型和头文件。  
`static` 不走这个规则：先定义后使用可省略声明；使用在前、定义在后，或互递归时，保留前向声明——这是 C 的可见性，不是重复样板。
