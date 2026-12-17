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

## 段 0 实测（2026-12-17）：`FieldRow.trait.ct` 撞的就是这条

D-38 段 0 要求做 `FieldRow.trait.ct` 示范（`Symbols.h.ct` 的 `FieldRowOps` → 独立文件）。
实测**卡在本条的循环 import 上**：

| 步骤 | 结果 |
| --- | --- |
| 把 `pub trait FieldRowOps` 移到 `symbols/FieldRow.trait.ct` | ✅ |
| `Symbols.h.ct` 加 `import symbols::FieldRow;` | ❌ `struct 'StructDef' uses undefined trait 'FieldRowOps'`（未导入前） |
| 导入后 | ❌ `FieldRow.trait.ct` 引用 `struct Field` → 需 `import symbols::Symbols::Field as Field;` |
| 加该 import | ❌ **`circular import: 'FieldRow.trait.ct' imports 'Symbols.h.ct'`** |

**环的三个边**：

1. `Symbols.h.ct:583` `} use FieldRowOps;` —— `StructDef` 要用这个 trait；
2. `FieldRow.trait.ct` 的签名 `struct Field *field_at(int i);` —— 要 `Symbols` 里的 `Field`；
3. 编译器规定 `.trait.ct` **只能有 trait 声明**（`Parser.h.ct:1143`），
   所以 `impl FieldRowOps for StructDef` **必须留在 `Symbols`**，无法随之移出。

**边 1 与边 2 互为必需，边 3 堵死了「把 impl 也搬走」这条出路。**

### 可选的破环方向（未验证，交 ARCH/段 0 裁定）

| # | 做法 | 代价 |
| --- | --- | --- |
| 1 | **`Field` 也移到独立单元**（`Field.type.ct`），`Symbols` 与 `FieldRow` 都 import 它 | `Field` 有 `impl`，`.type.ct` 可以放；但要检查 `Field` 是否反向依赖 `Symbols` |
| 2 | **trait 签名不用具体类型**（`void *field_at(int i)`） | 改签名，`StructDef`/`StructTmpl` 两个实现都要改；类型安全下降 |
| 3 | **允许 `.trait.ct` 内写 `impl`** | 与 `Parser.h.ct:1143` 的硬错冲突，要改编译器 |
| 4 | **放宽循环 import** | 风险高，与编译单元无环的一般预期冲突 |

**本席倾向 1**：`Field` 是纯数据类型，与 `Symbols` 的耦合可能只是被包含关系。
段 0 应先验证 `Field` 能否独立成单元——若能，环自然解开。

## 破环方案 1 实测成功（2026-12-17）

按上面「可选方向 1」在 `git archive` 副本上实做：

| 步骤 | 结果 |
| --- | --- |
| `Field`（516–528 行，13 行纯数据类型）移到 `symbols/Field.type.ct` | ✅ |
| `FieldRow.trait.ct` 改 `import symbols::Field;`（不再依赖 `Symbols`） | ✅ |
| `Symbols.h.ct` 加 `import symbols::Field;` | ✅ 环解开 |
| 首轮构建 | ✅ 128 个 `.c`（含 `Field.c` / `FieldRow.c`） |
| **第二轮自举** | ❌ 5 处 `incomplete definition of type 'struct Field'` |
| 5 个依赖单元补 `import symbols::Field;` | ✅ 0 error |
| **第三轮（用新编译器再构建）** | ✅ **两轮产物逐字节相同（不动点）** |

### 连带影响（真实代价）

`Field` 从 `Symbols` 移出后，**5 个单元**原本靠 `import symbols::Symbols` 间接拿到它，
现在必须显式导入：

```console
$ grep -rln "struct Field\b" selfhost/ct-ast/*/*.ct
selfhost/ct-ast/emit/Emitter.h.ct
selfhost/ct-ast/emit/EmitterCore.h.ct
selfhost/ct-ast/emit/ShellWriter.h.ct
selfhost/ct-ast/grammar/Parser.h.ct
selfhost/ct-ast/semantics/BuildChecks.h.ct
```

这是**拆分的普遍规律**：把一个类型从大单元里拿出来，所有直接用它但只 import 了外层单元的
地方都要补 import。段 0 的示范件因此实际改动 **8 个文件**（1 新建 + 1 改 + 5 补 import + 1 规范）。

### 结论

**破环可行**，代价是「补 import」这一类机械改动。
D-38 段 0 的 `FieldRow.trait.ct` 示范迁移有可执行路径了。

## 与 D-39 的一致性核对（2026-12-17）

D-39 裁定「**trait 随第二实现诞生**」——禁止为单实现立 trait，单实现 = 固有 impl，
第二个实现真实出现才晋升 trait。

**`FieldRowOps` 恰好是这条原则的正例**：

```console
$ grep -c "impl FieldRowOps for" selfhost/ct-ast/symbols/Symbols.h.ct
2                       <-- StructDef + StructTmpl，两个真实实现
```

所以 D-38 选它做 `FieldRow.trait.ct` 示范件是**对的**——它是全仓唯一满足
「第二实现真实出现」的 trait，也是唯一应该继续以 trait 形态存在的。

D-37 的折叠批次（180 个单实现）**不涉及它**，两者互不干扰。

## 段 0 第 2 项「一文件一 trait」的探索（2026-12-17，未完成）

D-38 段 0 第 2 项要在编译器侧收紧：一个 `.trait.ct` 只允许一个 trait。

**探索结果：现有白名单检查放过多个 trait。**

```console
$ cat Two.trait.ct
namespace lib;
pub trait A { int f(void); }
pub trait B { int g(void); }

$ ct build --emit-c main.ct -o out      # main.ct: import lib::Two;
（rc=0，正常产出）
```

**已排除的解释**（逐个实测）：

| 尝试 | 结果 |
| --- | --- |
| 在 `top_decl` 顶层白名单（`Parser.h.ct:1139`）加计数器 | **计数代码从未执行**（加了 `fprintf` 调试，零输出） |
| 移到 `top_decl` 内的 trait 分派点（`:1264`） | 仍未触发 |
| 对照：`.trait.ct` 里放非 trait 声明（`int bad(void)`） | ✅ **正确报错**「may only declare traits」 |

最后一行说明**白名单本身是生效的**，只是「同一文件里出现第二个 trait」不在它的判定范围内。
推测：`pub trait` 走了与 `int bad` 不同的分派——`top_decl` 里对 `pub` 的处理是
「吃掉 `pub` 再递归」，而递归进入分支后的计数时机与我假设的不一致。

**本轮未解决**，改动已全部还原（工作树干净）。段 0 开工时应从这里继续：
用 `--trace-expand` 式的路径追踪（或在 `parse_trait` 入口打点）确认
`pub trait` 的真实调用链，再决定计数器放在哪一层。
