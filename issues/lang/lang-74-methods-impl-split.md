---
id: LANG-74
title: "methods/impl 语法分层：自有方法集与 trait 实现的关键字区隔"
status: open
area: lang
severity: P2
opened: 2026-12-22
confirmed-by: USER（2026-12-22 设计讨论亲裁）
---

# LANG-74 · `methods`/`impl` 语法分层

## 背景

`impl` 当前承载两种语义：固有方法集（`impl X { }`）与 trait 实现表（`impl T for X`）。
C 降层事实是：**vtable 只随 trait 实现存在**（每 trait 一张表），自有方法从来都是
具名 C 函数直调——但源码上两者共用一个关键字，读者无法预判「直调还是派发」，
语法在暗示一个不存在的对称性（USER 2026-12-22 指出）。

## 终裁形态（USER 亲裁，2026-12-22）

| 形态 | 语义 | C 降层 | 成本 |
| --- | --- | --- | --- |
| `struct Vec { ... }` | 纯数据，完全 C 风格 | 原样 struct | 0 |
| `methods Vec { ... }` | 自有方法集：成员方法（隐式 self，源码参数表不写）+ 静态方法 | 具名 C 函数直调（`ct_Vec_push(&v, 42)`） | 零抽象税 |
| `impl T for X { ... }` | 专职 trait 实现 | vtable + `__vptr` 派发 | 运行时多态的代价 |

**`impl` 从此只有一个含义：实现 trait。** 源码形态 = 生成物形态 = 成本模型。

## 唯一性与弃用（USER 补充裁定，2026-12-22）

1. **唯一性约束（硬错）**：
   - 一个 type **至多一个** `methods X { }` 块——重复声明编译错误；
   - 一个 (type, trait) 对 **至多一个** `impl T for X { }` 块——重复实现编译错误。
   （方法集与实现表都是「声明一次」的实体，不是可叠加的区域——重复 = 语义冲突，
   不做合并/覆盖。）
2. **`impl X { }` 自 1.x 引入 methods 起即为 deprecated**：编译器对固有 impl 形态发
   deprecation 警告（非静默别名），明确引导迁移 `methods X { }`（鼓励形态）；
   2.0 硬切删除。

## 解析规则（新增，验收项）

- **自有方法永远优先**：宿主 `use` 的 trait 方法与 methods 块自有方法同名时，
  直调自有方法；trait 方法被遮蔽给**可移除提示**（非错误）。归 SH-182 方法解析同族。

## 边界

- `methods` 仅服务 struct；`char *` 等 C 类型视角走 map trait（`map CharStr for char *`），
  两机制正交，本卡不触碰
- **C 生成物不变**：纯语法重定向，vtable 路径零改动，发射器改动集中在解析入口

## 迁移策略

1. **1.x 双形态兼容 + 弃用告警**：解析器同时接受 `impl X { }`（**deprecated 警告**）
   与 `methods X { }`（鼓励形态）；新代码一律 methods，存量代码随批迁移
2. **2.0 硬切**：删除 `impl X { }` 形态（与 LANG-67 `Box→Rc` 同班车，MAJOR）
3. **全库迁移**：selfhost 所有固有 impl → methods（机械重命名，量级与 LANG-73
   迁移相当）；spec §4.3 重写；golden/seed 重 pin；g1 census 口径不变

## 排期约束

**锁形（02-03）之前不动语法面**——fmt 锁形会被语法迁移冲掉。本卡 = 设计先行，
实施定窗 **02-12～02-14**（D-77 顺延，原 D-72 窗 02-09～02-11，Ct 版 `ct fmt` 插队
02-04～02-08）：解析器双形态（methods 鼓励形态 + `impl X { }` deprecation 警告）+
**全库 966 块固有 impl → methods 机械迁移同窗完成**（185 个 `impl T for X` trait 实现
永久保留，不迁移；**迁移重命名后跑 `ct fmt` 自归一化**——D-77 红利，Ct 版 formatter
已就位）。迁移不得拖至 2.0 前一波：deprecation 警告 × 966 处会打红 check-warnings
0 警告口径，必须实施与迁移同窗紧挨；红利 = fmt 最终复核锁形（03-19～03-30）直接锁
纯 methods 形态，golden 一次重 pin。

## 验收

- A1：解析器双形态通过（`impl X { }` 与 `methods X { }` 同义，golden 各 pin 一份）
- A2：methods 直调产物无 vtable 引用（`nm` 断言：无 `__vptr`/`_vtbl` 符号）
- A3：自有方法优先规则 + 遮蔽提示负例（红→绿）
- A4：seed 两轮逐字节
- A5：spec §4.3 重写（三形态分工表 + 隐式 self 口径 + 解析规则）
- A6：2.0 硬切随 2.0 收口验收（删 `impl X { }` 形态后全库编译绿）
- A7：唯一性负例——同 type 双 `methods` 块、同 (type, trait) 双 `impl` 块均硬错（红→绿）

## 关联

[LANG-67](lang-67-rc-naming-arc-weak.md)（2.0 班车）· [SH-225](../selfhost/sh225-string-conversion-symmetry.md)
（静态方法归宿，D-61 同方向终点）· [SH-182](../selfhost/sh182-method-resolution-limits.md)（解析同族）·
[LANG-73](lang-73-file-type-family.md)（`.type.ct` 文件家族——type + methods 同单元天然契合）

## 处置（DEV，2026-12-31）

实施提交 `feat(lang74)`（红提交 `test(ast): LANG-74 红`，`baseline: 0ece55ddf`）。

- **A1（双形态）**：`Parser.h.ct` 的 `parse_impl(is_pub, is_methods)` 同时承载 `impl`/`methods`；
  `methods X { … }` 与 `methods<T> Name<Args> { … }` 走既有 N_IMPL/固有方法发射路径；
  `impl X { … }` 仍接受并输出 deprecation 警告 `'impl X { … }' is deprecated; write 'methods X { … }'`
  （`--deny-deprecated` 沿用 LANG-63 机制）。`Stmt.h.ct` 关键字表加入 `methods`；`.m.ct` 白名单拒绝 methods。
  夹具 `test/ast/lang74_methods/prog.ct` 与 `test/ast/lang74_impl_compat/prog.ct` 各 pin 一份。
- **A2（无 vtable）**：`test/ast/lang74_methods.sh` 断言 `nm` 与生成 C 均无 `__vptr` / `_vtbl`。
- **A3（自有方法优先 + 遮蔽提示）**：`Expr.h.ct` 的 `pf_call_inherent` 选择自有方法时查宿主 `use` 的 trait
  方法，新增 W-TRAIT-003 非错误提示
  `method 'f' is declared by trait 'T' and shadowed by the own method; the own method is used`
  （复用 `record_amb_warn` 的记录通道、按消息判 kind 18，不新增 `Diag` 方法面）。
- **A4（seed）**：seed 重签；`check-seed` 两轮逐字节（见收口证）。
- **A5（spec）**：`docs/language-spec.md`（及 `.en.md`）§4.3 重写为三形态分工表 + 隐式 self 口径 + 解析规则
  （唯一性 / deprecated 别名 / 自有方法优先）；§3 总览、§4.60 同步；诊断码表登记 W-TRAIT-003。
- **A7（唯一性负例）**：相邻重复 `methods X` 块硬错 `duplicate methods block`；重复 `impl T for X` 硬错
  `duplicate impl of trait`；两者由 `test/ast/lang74_methods.sh` 红→绿覆盖。跨声明分段的存量
  `methods` 块（REF-3c 分节结构，如 Ns 伴随类型）保持可解析，同一 `(type, trait)` 重复实现仍全量拒绝。
- **全库迁移**：selfhost 966 + lib/test/examples 共 1094 块固有 `impl X {` → `methods X {`；
  `impl T for X` 与 `impl<T> … use Trait` 不迁移；仅注释/空行分隔的相邻同 type 非泛型分节块合并
  （泛型 pattern 块 `Map<char*,V>` / `Map<K,V>`、`Box<Box<T>>` / `Box<Box<Box<T>>>` 保留各自声明）。
  迁移脚本/红绿证见 `.temp/lang74/`；`ct fmt` 自归一化；seed 重签 129 `.c` + 131 `.h`（146603 行），
  `docs/history/p88_metrics.md` 同步 `emitter_after=1854` / `emitted_after=133220`。
- **A6**：2.0 硬切随 2.0 收口（保留卡片；本轮不实现）。

**红→绿证**：

- `baseline: 0ece55ddf`（red commit `test(ast): LANG-74 红`）
- red：`bash test/ast/lang74_methods.sh .temp/lang74/ct-ast-old` → `rc=1`，`2 passed, 5 failed`
- green：`bash test/ast/lang74_methods.sh .temp/lang74/ct-ast-final` → `rc=0`，`11 passed, 0 failed`
