# LANG-60 · 所有静态 mapping trait 按 type class 使用

| 项 | 值 |
| --- | --- |
| 模块 | language（map trait / 类型系统） |
| 定性 | **能力缺口**：static mapping trait 不是类型；按静态 type class + 单态化支持声明 |
| 严重度 | P2（类型化写法/API 易用性） |
| 锚点 | `ct v1.5.0`，2026-12-09 |
| 状态 | **verified** |
| 提出 | USER，2026-12-09 |
| 窗口 | `v1.6.0` 候选（新语法，MINOR） |
| 调研 | [实现前阻塞调研](../../../docs/reviews/2026-12-09-lang59-60-blockers.md) |
| 决策 | [D-058](../../decisions/D-058.md)：静态 type class + 单态化 |
| owner | ARCH（类型语义）；DEV（parser/checker）；REV（复核） |

## 1 现象

```ct
CharStr cs = "some char";
```

当前 `CharStr` 是 `lib/core/CharStr.m.ct` 的：

```ct
pub trait CharStr { ... }
map trait CharStr for type char * { ... }
```

它是静态映射 trait，不是类型；不能当变量类型用。

这不是 `CharStr` 独有：**所有 static mapping trait** 都应按 type class 使用，而不是运行时接口值。

## 2 期望

按 [D-058](../../decisions/D-058.md)，允许以**初始化式推断**使用 type class：

```ct
CharStr cs = "some char";   // 透明映射为 char *cs
cs.len();                   // 方法仍走 CharStr map
```

- 透明映射，不新增运行时布局；
- C ABI 仍看到 `char *`；
- 所有 static mapping 类型行为一致；
- 现有 `char *` 写法不回归；
- 方法查找仍走 `map trait CharStr`。

## 3 设计选项

### A. 静态 type class + 单态化（已选，D-058）

```ct
map type CharStr for char *;   // 或等价声明
```

- `CharStr` 是约束；`CharStr cs = "..."` 从初始化式推断 `char *`；
- 可作局部变量；参数/返回值需显式泛型或具体类型；
- 方法由 map trait 提供；
- 不改生成 C / ABI；
- 不需要 trait/type 同名双身份。

### B. 名义类型（不推荐首版）

```ct
pub struct CharStr { const char *p; }
```

- 强类型、不可隐式转 `char *`；
- 需要转换、字面量、ABI、生命周期规则；
- 会改变 C ABI，成本高。

已选 A；B（名义类型）不做。

## 4 语义要求

- `CharStr cs = "some char"` 等价于 `char *cs = "some char"`；
- `CharStr` 可作参数/返回/字段/局部变量；
- 与 `char *` 可互操作（至少赋值/传参）；
- 不拥有内存；生命周期与 `char *` 一致；
- 方法解析优先 `CharStr` map，不产生 vtable/iface；
- 与 `Str`/`String` 的转换保持显式，不自动深拷贝；
- 与 `type` 别名、trait 同名冲突要有固定诊断；
- 与 LANG-59 的 `import ... as` 组合可用。

## 5 验收

- `CharStr cs = "some char"; cs.len()` 通过；
- `CharStr cs;` 固定诊断；
- 第二个 static mapping 类型（如 `U16Str` 或测试宿主）同样可声明；
- `char *p = cs;` 或显式转换规则明确；
- `void f(CharStr s)` 可调用；
- 现有 `char *` 代码不变；
- 生成 C 仍为 `char *`，ABI 不变；
- 与 `type` 别名/trait 冲突负例。

## 6 不做

- 不把 map trait 变成 iface/vtable；
- 不自动复制字符串；
- 不改 `Str`/`String` 所有权；
- 不在 1.5.x patch 中加语法。

## 7 红证（DEV，v1-PH-6 S3/S4 test 提交，先于实现）

`baseline: 6294d12a5`（S2 实现 + seed 再生之后；本 test 提交是实现提交的父提交）。

```console
$ git archive 6294d12a5 | tar -x -C /tmp/v160baseS3
$ cc -Wall -Wextra -std=c99 -D_DEFAULT_SOURCE -I /tmp/v160baseS3/bootstrap/ct-ast \
      /tmp/v160baseS3/bootstrap/ct-ast/*.c -o /tmp/v160baseS3/ctc
$ /tmp/v160baseS3/ctc -v
ctc v1.5.0
$ TMPDIR=/tmp/v160tmp bash test/ast/p160_charstr.sh /tmp/v160baseS3/ctc
FAIL p160charstr: S3 build: main.ct:5:5: error: a static trait has no interface value
FAIL p160charstr: S3 run: main.ct:5:5: error: a static trait has no interface value
FAIL p160charstr: S3 no initializer diagnostic: main.ct:3:18: error: a static trait has no interface value
FAIL p160charstr: S3 bad initializer diagnostic: main.ct:3:18: error: a static trait has no interface value
FAIL p160charstr: S3 alias: main.ct:5:5: error: a static trait has no interface value
FAIL p160charstr: S4 second host: main.ct:7:5: error: a static trait has no interface value
ok   S4: param keeps the fixed 'static trait is not a type' diagnostic
ok   S4: ret keeps the fixed 'static trait is not a type' diagnostic
ok   S4: vec keeps the fixed 'static trait is not a type' diagnostic
FAIL p160charstr: S4 ABI: main.ct:5:5: error: a static trait has no interface value
p160charstr: 3 passed, 7 failed
$ echo exit=$?
exit=1
```

7 红：初始化式推断、未初始化/坏初始化式、alias 组合、第二个宿主、ABI 无
`CharStr` 都还停在“静态 trait 没有接口值”。3 绿是 S4 的边界守门断言
（参数/返回/容器本就应该继续给固定诊断），实现后必须保持绿。

## 8 处置（DEV，2026-12-10，v1-PH-6 S3/S4；主张 fixed，状态待 REV）

### 交付

| 阶段 | 提交 | 内容 |
| --- | --- | --- |
| S3 | `da0841ae2` + seed `ecda89152` | `Stmt::parse_type_class_decl`：局部 `Trait name = expr` 按初始化式推断宿主并物化为宿主 C 拼写；未初始化/指针/坏初始化式/无宿主/不可推断固定诊断 |
| S4 | `cf3024848` | spec §4.84 + §4.42.1、tutorial §10.21、CHANGELOG；参数/返回值/容器边界守门；生成 C 无 `CharStr` 拼写（ABI 不变） |

### 验证（原始输出）

```console
$ TMPDIR=/tmp/v160tmp bash test/ast/p160_charstr.sh /tmp/ctc-v160
ok   S3: a CharStr local with an initializer is accepted
ok   S3: the emitted C is the host type (char *), no struct / iface / vtable
ok   S3: the inferred local runs and its methods map to the char * host
ok   S3: an uninitialized CharStr local is a fixed diagnostic
ok   S3: an initializer incompatible with the host is refused
ok   S3: an aliased type class infers the same host
ok   S4: a second static mapping trait infers its own host
ok   S4: param keeps the fixed 'static trait is not a type' diagnostic
ok   S4: ret keeps the fixed 'static trait is not a type' diagnostic
ok   S4: vec keeps the fixed 'static trait is not a type' diagnostic
ok   S4: the C ABI carries no CharStr spelling; char * interop is unchanged
p160charstr: 11 passed, 0 failed
$ echo exit=$?
exit=0
```

`CharStr cs = "some char"; cs.len()` 发射 `char * cs = "some char";` 与 `ct_str_len((cs))`；
第二个静态映射宿主（synthetic `W16 for type unsigned short *`）发射
`unsigned short * w = p;`，证明推断不是 `CharStr` 特例。红证见 §7（baseline `6294d12a5`）。
