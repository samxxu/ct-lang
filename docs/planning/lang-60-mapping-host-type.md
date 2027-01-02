# LANG-60 实施计划：`CharStr` 静态 type class

| 项 | 值 |
| --- | --- |
| 状态 | **设计已定（D-058，2026-12-09）；实现等 `v1.6.0` 开卡** |
| 性质 | 类型系统能力（MINOR），不是 1.5.x patch |
| 决策 | [D-058](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-058.md)：静态 type class + 单态化 |
| 目标 | `CharStr cs = "some char";` 推断具体宿主 `char *`，方法静态映射 |
| 非目标 | 不做运行时接口值、fat pointer、异构容器 |

## 1 语义

`CharStr` 是**约束**，不是可独立存在的运行时类型。

```ct
CharStr cs = "some char";   // 从初始化式推断 cs: char *
cs.len();                   // static map -> char * 的 len
```

编译期：

1. 声明点的约束是 `CharStr`；
2. 从初始化式求具体宿主（此例 `char *`）；
3. 物化为具体类型；
4. 方法走 map，单态化；
5. 不生成 iface/vtable/装箱；
6. C ABI 仍是 `char *`。

## 2 限制（首版）

| 写法 | 结果 |
| --- | --- |
| `CharStr cs = "..."` | 允许，推断 `char *` |
| `CharStr cs;` | 拒绝：无法推断具体宿主 |
| `CharStr f(CharStr s)` | 拒绝；改为 `f<T: CharStr>(T s)` 或具体类型 |
| `Vec<CharStr>` | 只允许同一具体宿主；异构不支持 |
| `CharStr` 字段无初始化式 | 拒绝；需显式类型/构造 |
| `CharStr` 返回值无来源 | 拒绝；需泛型或具体类型 |

## 3 任务

| 任务 | 日期 | 交付 | 验收 |
| --- | --- | --- | --- |
| D0 | 12-10 ～ 12-11 | 类型 class 的声明/推断设计 | D-058 签收 |
| D1 | 12-12 ～ 12-14 | 红测：局部推断、未初始化拒绝、方法、C 输出 | 红证 |
| D2 | 12-15 ～ 12-18 | parser/checker/emit：初始化式推断 + 单态化 | `CharStr cs = "..."` 通过 |
| D3 | 12-19 ～ 12-20 | 泛型/参数/容器边界、文档、负例 | 正负例；ABI 不变 |

> D1/D2 只做 **局部变量 + 初始化式推断**；函数参数/返回值/容器的泛型化另拆，避免首版过大。

## 4 验收

- `CharStr cs = "some char"; cs.len()` 通过；
- 生成 C 为 `char *cs`，无 struct/iface；
- `CharStr cs;` 固定诊断；
- `CharStr` 参数/字段未泛型化时固定诊断；
- `Vec<CharStr>` 同宿主可展开，异构拒绝；
- `import ... as` 与 `CharStr` 组合可用；
- `check-ast`/goldens/seed 绿。

## 5 不做

- 不做动态接口/fat pointer；
- 不做异构容器；
- 不做未初始化推断；
- 不把 `CharStr` 导出为 C ABI 类型。
