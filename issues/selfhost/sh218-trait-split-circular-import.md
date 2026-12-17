---
id: SH-218
title: "LANG-73 拆分 turns circular: trait 签名引用宿主类型导致双向 import"
status: open
area: selfhost
severity: P2
opened: 2026-12-17
confirmed-by: DEV（按正确形态真拆 PkgStore 时实测）
---

# SH-218 · 拆 trait 会成环：trait 签名引用宿主类型

| 项 | 值 |
| --- | --- |
| 模块 | selfhost / LANG-73 迁移 |
| 严重度 | **P2**（结构性阻塞：15 个拆分件都可能遇到） |
| 状态 | **open** |
| 窗口 | LANG-73 段 1～3 的拆分步 |
| 锚点 | `438127c7c`（方案）· 实测见 `docs/planning/lang73-symbols-split.md` §2.7.1 |
| 来源 | DEV 真拆 `pkg/PkgStore.h.ct` |

## 现象

按 D-36 正确形态拆分（traits 移到**不同基名**的 `PkgStoreTraits.trait.ct`）：

```console
# 1. 只做拆分，不加 import
error: struct 'PkgShaNsRec' uses undefined trait 'ct_PkgShaNsRecOps'

# 2. PkgStore 加 import pkg::PkgStoreTraits  -> 首轮构建通过（127 个 .c）
# 3. 编译生成的 C（第二轮自举）
error: incompatible function pointer types ... 'struct ShaPaths *'
       with ... 'struct pkg_ShaPaths *'

# 4. PkgStoreTraits 加 import pkg::PkgStore（为了拿到 ShaPaths）
error: circular import: '.../PkgStoreTraits.trait.ct' imports '.../PkgStore.h.ct',
       which is still being loaded
```

## 根因

**双向依赖**：

| 方向 | 原因 |
| --- | --- |
| `PkgStore` → `PkgStoreTraits` | struct 声明 `use ct_PkgShaNsRecOps`（用它的 trait） |
| `PkgStoreTraits` → `PkgStore` | trait 签名 `int sha_collect_rec(..., struct ShaPaths *sp)`，`ShaPaths` 定义在 `PkgStore` |

两个方向都是**必需的**，形成环。Ct 的 `import` 不允许环——编译器有专门检查（`build/Module.h.ct:699`）。

## 为什么这是普遍问题

trait 的签名天然引用宿主单元的类型（`ShaPaths`、`Pkg`、`Stmt`……），
而宿主单元天然要用该 trait。**只要 trait 签名里出现本单元定义的类型，机械拆分就成环。**

对 15 个拆分件的含义：**不能「把 trait 搬走」了事**，必须先处理类型依赖。

## 可选方向（未验证，交 ARCH 裁定）

| # | 做法 | 代价 |
| --- | --- | --- |
| 1 | 被 trait 引用的类型一并搬到 `.trait.ct` | 数据层类型搬走后，原单元要反向 import → **仍然成环**，只是换了个环 |
| 2 | trait 签名改用不依赖具体类型的抽象（如 `void *` + 长度） | 改签名，影响所有实现与调用点；类型安全下降 |
| 3 | **拉出第三单元**：`XTypes.type.ct`（类型）/ `XTraits.trait.ct`（契约）/ `X.type.ct`（实现），依赖成链 | 每个拆分件从 2 个文件变 3 个；需要逐件设计 |
| 4 | 让 loader 支持循环 import | 改 loader，风险高；且与「编译单元无环」的一般预期冲突 |

**本席倾向 3**（成链不成环），但要 ARCH 判断是否值得为 LANG-73 引入第三个文件。

## 验收（任一方向落地后）

- 15 个拆分件中至少一例（`PkgStore`）能完整拆开并通过两轮自举 + `check-seed`；
- 现有 128 个单元行为不变；
- `ct build` 对循环 import 仍报错（不放松这条检查）。

## 与其它条目的关系

- **不重复** SH-218 上一次的误判（同基名并存）——那条是**正确行为**，已撤回；
- 本条是真缺陷：**即使完全按正确形态拆，也会撞上循环**。
