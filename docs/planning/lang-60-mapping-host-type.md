# LANG-60 实施计划：所有静态 mapping 类型可当普通类型

| 项 | 值 |
| --- | --- |
| 状态 | **设计立项（2026-12-09）；实现等 `v1.6.0` 开卡** |
| 性质 | 新语法/类型系统能力（MINOR），不是 1.5.x patch |
| 来源 | [LANG-60](../../issues/lang/lang-60-mapping-host-type.md) |
| 目标 | `CharStr cs = "some char";` 及所有 static mapping 类型都可声明，透明映射到底层 C 类型 |
| 非目标 | 不做名义类型；不自动复制；不改 C ABI |

## 1 设计问题

`CharStr` 现在是：

```ct
pub trait CharStr { ... }
map trait CharStr for type char * { ... }
```

它没有布局，不能声明变量。需要新增：

```ct
map type CharStr for char *;   // 概念语法，最终拼写待 ARCH
```

或等价的“宿主类型别名”，让 `CharStr` 同时具备：

- 类型身份：可声明/传参/返回/作字段；
- 适用范围：所有 static mapping 类型，不只 `CharStr`；
- 方法映射：`len()` / `parse_long_long()` 等仍走 `CharStr` map；
- 透明布局：生成 C 仍为 `char *`，ABI 不变；
- 与 `char *` 可互操作。

## 2 关键冲突

- trait 名 `CharStr` 与类型名 `CharStr` 同名；
- 当前 `type` 别名只允许 `.h.ct` / `.m.ct`，且与 trait 同名会冲突；
- 不能简单在 `CharStr.m.ct` 里写 `pub type CharStr = char *;`，会和 trait 冲突；
- 需要决定：
  - A：类型与 trait 同名但分属不同命名空间（推荐，若解析器可支持）；
  - B：trait 改名 `CharStrOps`，类型 `CharStr`（破坏现有 API）；
  - C：新声明 `map type CharStr` 同时生成类型与 map（最干净，但语法最多）。

## 3 推荐方案

首版选 **A/C 的透明宿主类型**：

- `CharStr` 是 `char *` 的完全透明别名；
- 不新增 C 布局、不产生 iface/vtable；
- 方法查找按现有 map trait；
- 仅允许与底层 `char *` 隐式互操作，不自动深拷贝；
- 生命周期/const 与 `char *` 一致。

不做名义类型（`struct CharStr { ... }`）；那会改 ABI、需要转换规则，成本过高。

## 4 任务与排期（provisional）

| 任务 | 日期 | 交付 | 验收 |
| --- | --- | --- | --- |
| D0 | 12-10 ～ 12-11 | 类型/命名空间/冲突设计 | ARCH/REQ 签收 |
| D1 | 12-12 ～ 12-14 | 红测：声明、传参、返回、字段、方法 | 红证 |
| D2 | 12-15 ～ 12-18 | parser/checker/emit 透明支持 | `CharStr cs = "..."` 通过 |
| D3 | 12-19 ～ 12-20 | 文档/goldens/负例 | 正负例；ABI 不变 |

> D0 与 LANG-59 的类型/名称解析设计可并行；实现按 `v1.6.0` 统一收口，不拆 1.5.x patch。

## 5 验收

- `CharStr cs = "some char"; cs.len()` 通过；
- 第二个 static mapping 类型同样可声明；
- `CharStr` 可作参数/返回/字段/局部变量；
- `char *p = cs;` 或明确的显式转换规则；
- 现有 `char *` 代码不回归；
- 生成 C 仍为 `char *`，ABI 不变；
- trait/类型同名、`type` 别名冲突、未导出等负例；
- `check-ast`/goldens/seed 绿。

## 6 不做

- 不把 trait 变成 iface/vtable；
- 不自动复制字符串；
- 不改 `Str`/`String` 所有权；
- 不在 1.5.x patch 中加语法。
