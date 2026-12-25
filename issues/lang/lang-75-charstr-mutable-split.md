---
id: LANG-75
title: "CharStr 常态化：const 宿主 + MutableCharStr 拆分 + 字段位物化"
status: open
area: lang
severity: P2
opened: 2026-12-23
confirmed-by: USER（2026-12-22～23 设计讨论亲裁）
window: 02-09～02-11
---

# LANG-75 · CharStr 常态化：const 宿主 + MutableCharStr 拆分 + 字段位物化

## 背景

`CharStr` 目前是 `char *` 的静态 type class（map trait），仅在「局部声明 + 初始化式」一处
物化；字段位被固定诊断拒绝（`a static trait has no interface value`，spec §4.84）。
USER 2026-12-22～23 设计讨论裁定：**CharStr 做字段没有问题**——概念层「C 形状字节串」
不等于裸指针拼写，源码面写 `CharStr text;` 与指针退场方向（指针只存在于生成 C）一致；
且宿主应改 `const char *`、可变方法拆独立 trait——不可变是字符串使用的大头（intern 文本/
字面量/比较/传参全只读，可变只集中在缓冲区构建），const 宿主让字段/局部的只读保护回归。

## 终裁形态（USER 亲裁，2026-12-22～23）

| trait | 宿主 | 收纳 | 定位 |
| --- | --- | --- | --- |
| `CharStr` | `const char *` | 全部读方法（len/find/compare/…） | 常态/主入口：字面量、intern 文本、C 互操作出口 |
| `MutableCharStr` | `char *` | `copy_from`/`move_from`/`fill` 三原地写方法，标 `mut` 后缀 | 缓冲区构建：协议组装、读入 buffer、改名 |

- **同宿主多 map trait**（机制已支持）：未限定调用同名歧义用 `Trait::method` 消解；
  拆分后两 trait 方法名不相交，无歧义面。
- **CharStr 字段位物化**：`struct Node { CharStr text; }` 合法，发射 `const char *text;`。
  单宿主 type class 由字段声明直接取宿主（无需初始化式推断）；**多宿主 type class 用作
  字段 = 固定硬错诊断**（不可静默默认宿主）。
- C 生成物口径不变：指针只存在于生成 C，ABI 零改动（与 SH-227「Ct 源码面 char* 归零」同向）。

## 技术事实（2026-12-22 实测核实）

1. `map trait X for type const char *` 合法，发射 `const char *s`；方法查找宿主 key 剥
   const/volatile（[SymbolsTypeText.type.ct:749](../../selfhost/ct-ast/symbols/SymbolsTypeText.type.ct)），
   `const char *` 与 `char *` 同一 key——可变性隔离靠**方法分家 + `mut` 标注**，不靠类型 key。
2. `mut` 后缀机制已实现（SH-60/D-60-1）：const 变量接收者 → build 警告 / `ct check` 硬错；
   字面量接收者 → `ct check` 硬错。当前 [CharStr.m.ct](../../lib/core/CharStr.m.ct) 三方法
   尚未标 `mut`，拆分时补上。
3. `find_byte` 返回 `char *`（shim 内部 `(char *)memchr`）——宿主改 const 后构成 const 逃逸，
   需改返回 `const char *`（或偏移 int），可变版归 `MutableCharStr`。
4. 字段位拦截点 [ExprTypeParse.type.ct:981-984](../../selfhost/ct-ast/grammar/ExprTypeParse.type.ct)；
   局部声明物化走 parse_type_class_decl（[Stmt.h.ct:3698-3702](../../selfhost/ct-ast/grammar/Stmt.h.ct)）——
   字段位复用同一降层，发射器零新增。

## 边界

- 参数位/返回值位/`Vec<CharStr>` 物化**不在本卡**（首版只开字段位，其余位置另定）。
- SH-227 棘轮白名单口径随实施同步：`map CharStr for const char *` +
  `map MutableCharStr for char *` 两条绑定声明（A7）。
- 性能口径（USER 问询记录）：const 无直接性能差（不改布局/ABI/代码生成）；间接收益 =
  只读段共享、零拷贝借用、防误写免防御性拷贝。读密集逻辑用 Str（O(1) len）；
  CharStr 定位 = C 边界/互操作概念（D-59② / SH-227 口径）。

## 迁移面（实施时）

1. [CharStr.m.ct](../../lib/core/CharStr.m.ct) 宿主改 `const char *`；三可变方法迁
   `MutableCharStr`（宿主 `char *`）+ `mut` 标注。
2. p160 用例发射断言 `char * cs = "some char"` → `const char * cs`。
3. C 侧丢 const 调用点（`char *p = cs;` → `const char *p`）随批清。
4. spec §4.84 诊断表「字段」翻允许 + 同宿主多 trait 消歧/多宿主字段硬错文档。

## 排期约束

**锁形（02-03）之前不动语法面**（LANG-74 同款约束——宿主改动会冲掉 fmt 锁形）。
本卡 = 设计先行，实施挂锁形后随批清，不占源码线单写者。

## 验收

- A1：字段位 `CharStr text;` 合法且发射 `const char *text;`（红→绿 + 发射 C 断言）
- A2：局部 `CharStr cs = "..."` 发射 `const char *cs`（p160 断言更新）
- A3：`MutableCharStr` 三方法 + `mut` 标注；const 变量/字面量接收者调可变方法
  `ct check` 硬错（红→绿）
- A4：多宿主 type class 字段位固定硬错诊断（红→绿）
- A5：find_byte 返回 const 修正 + 丢 const 调用点清零
- A6：spec §4.84 更新 + CharStr/MutableCharStr 分工表入字符串章节（与 SH-227 A5 /
  SH-225 C7 锚点合并交付，不重复落文档）
- A7：SH-227 棘轮白名单口径同步（两条绑定声明）+ 棘轮基线重 pin + seed 两轮逐字节

## 关联

[SH-227](../selfhost/sh227-charstr-ratchet.md)（棘轮白名单口径同步）·
[SH-225](../selfhost/sh225-string-conversion-symmetry.md)（D-59② 三类型分工）·
[LANG-74](lang-74-methods-impl-split.md)（map trait 与 methods 正交，本卡不触碰 methods 语法面）·
[LANG-71](lang-71-unsafe-boundary.md)（C 边界逃生口）
