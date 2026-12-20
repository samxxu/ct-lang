# LANG-73 迁移落地：从 `.h.ct` 到 `.type.ct` / `.trait.ct`

> 中文 · 依 D-36（USER 2026-12-17 裁定）+ [分类普查](lang73-census-report.md)
> 数据：[`tools/gates/lang73_census.py --by-target`](../../tools/gates/lang73_census.py)

## 0 一句话结论

**128 个单元里，只有 15 个真的需要拆出 `.trait.ct`；108 个纯改名，还有 5 个有多个 impl
但声明在别处、本单元无可移。**

我先前把它写成「41 个 mixed 全要拆」，方向是错的。
按 D-36 的判定闭合规则重算后，真正的工作量比直觉小一半以上。

## 0.5 拆的是什么：battle 裁定（`lang73-multi-impl-meaning`）

原争点「多实现 trait 指文件还是指 trait」已裁定，且**两读法都不完全对**。
编译器规则是决定性证据：

```c
/* selfhost/ct-ast/grammar/Parser.h.ct */
"a .trait.ct unit may only declare traits"     /* 只放行 tok_is("trait") */
"a .type.ct unit cannot define a function"     /* 只禁自由函数定义 */
```

`impl T for X` 既不是 trait 声明、也不是自由函数：
**放不进 `.trait.ct`**（第一条拦下），**可以留在 `.type.ct`**（第二条不拦）。

### 裁定二（本方案的执行口径）

> 对一个含 ≥2 个 trait 实现的 `.h.ct`：
> **把该单元内声明的 `trait` 块移入 `.trait.ct`；`impl T for X` 与类型声明全部留在 `.type.ct`。**

所以拆出去的是**声明**，不是实现。先前写「拆出 trait 实现」是错的，已改。

**不是**为每个 trait 建一个文件：15 个拆分单元各产出 1 个 `.trait.ct`，共 15 个文件。

## 1 D-36 的两条规则决定了工作量

### 规则一：只有多实现 trait 才独立

> 单一实现的 trait **可不建独立 `.trait.ct`**（随宿主类型留在 `.type.ct`），
> 多实现 trait 必须独立 `.trait.ct`
>
> —— D-36 ②

所以判定不是「有没有 trait」，而是「**有几个 trait 实现**」：

| 单元形态 | 迁移目标 |
| --- | --- |
| `pure-type`（无 trait 实现） | `.type.ct`（改名） |
| 仅含单实现 trait | `.type.ct`（改名，trait 跟着宿主类型走） |
| 含多实现 trait | `.type.ct` + **`.trait.ct`**（拆分） |

### 规则二：兼容期内四后缀并存

> 导入搜索顺序：`.trait.ct` → `.type.ct` → `.h.ct` → `.m.ct`

`.h.ct` 的 loader 查找**保留不删**（USER 12-17 追加裁定），
所以迁移可以分段落、逐单元推进，不需要一次性切换。

## 2 核算结果

```console
$ python3 tools/gates/lang73_census.py --by-target
D-36 target split over 128 unit(s):
  rename only (.type.ct)         31
  rename only, impls no decl     96
  split (.type.ct+.trait)         1

units that must split a .trait.ct:
  seg1 symbols/Symbols.type.ct    multi-impl trait(s)=1  impls=17 types=52  4729 lines
```

**只有 1 个单元需要拆，而且只拆 1 个 trait。**

### 我先前两次算错，根因是同一个

| 版本 | 数字 | 错在哪 |
| --- | --- | --- |
| 第一版 | 41 | 忘了「单实现 trait 内联」规则 |
| 第二版 | 20 | 数的是**文件内 impl 总数** |
| **正解** | **1** | 该数的是**每个 trait 被实现几次** |

D-36 的规则是「**多实现 trait** 必须独立」，主语是 trait 不是文件。
`symbols/Symbols.type.ct` 有 17 个 impl，但分布在 16 个 trait 上——**15 个只实现一次**，
只有 `FieldRowOps` 被 `StructDef` 与 `StructTmpl` 各实现一次：

```console
$ grep -n "impl FieldRowOps for" selfhost/ct-ast/symbols/Symbols.type.ct
587:impl FieldRowOps for StructDef {
993:impl FieldRowOps for StructTmpl {
```

**全仓唯一的多实现 trait 就是它。** planning 线的 2026-12-17 普查
（[报告](../../docs/reviews/2026-12-17-trait-usage-survey.md)：175 个 trait 中 174 个单实现）
与修正后的工具结论一致。

### 对迁移工作量的结论

**没有 trait 拆分批量。** 128 个单元全是改名（`.h.ct` → `.type.ct`），
只有 `Symbols.h.ct` 要额外把 `FieldRowOps` 的声明挪出去。

### 2.1 五「多实现但无可移」的单元

裁定二说移的是 **trait 声明**。以下 5 个单元有 ≥2 个 trait 实现，但
**trait 全部声明在别的单元**，本单元只有 `impl`：

| 单元 | impl 数 | 本单元 trait 声明 | 自有类型 |
| --- | --- | --- | --- |
| `grammar/ExprOptional.type.ct` | 2 | **0** | 0 |
| `grammar/ExprInstantiate.type.ct` | 2 | **0** | 0 |
| `grammar/ExprTypes.h.ct` | 2 | **0** | 0 |
| `grammar/ExprStaticType.type.ct` | 2 | **0** | 1 |
| `grammar/StmtMatch.type.ct` | 2 | **0** | 6 |

以 `ExprOptional.h.ct` 为例：

```console
$ grep -nE "^impl .* for " selfhost/ct-ast/grammar/ExprOptional.type.ct
162:impl ExprOptional for ExprOptionalHost {
374:impl ExprTraitInst for ExprOptionalHost {

$ grep -ln "^pub trait ExprOptional " selfhost/ct-ast/grammar/*.ct
selfhost/ct-ast/grammar/ExprCore.type.ct      <-- 声明在这里，不在本单元
```

**处置**：`.type.ct` 改名即可。`impl` 不是自由函数，`.type.ct` 的白名单允许它
（只禁自由函数定义）。**不需要也不应该**建一个空的 `.trait.ct`。

### 需要拆分的 15 个（按 trait 实现数排序）

| 单元 | 段 | trait impl | 自有类型 | 行数 |
| --- | --- | --- | --- | --- |
| `emit/EmitWriters.h.ct` | 3 | 20 | 52 | 8938 |
| `grammar/Expr.h.ct` | 3 | 18 | 13 | 7956 |
| `grammar/Parser.h.ct` | 3 | 18 | 20 | 7212 |
| **`symbols/Symbols.type.ct`** | **1** | **17** | **52** | **4729** |
| `build/Module.h.ct` | 2 | 10 | 22 | 4728 |
| `tir/TBuilder.type.ct` | 2 | 10 | 12 | 3098 |
| `grammar/Stmt.h.ct` | 3 | 10 | 11 | 4396 |
| `build/AmalgamWriter.h.ct` | 2 | 9 | 26 | 3057 |
| `emit/DeclWriter.type.ct` | 3 | 6 | 1 | — |
| `emit/EntryWriter.h.ct` | 3 | 6 | 3 | — |
| `pkg/PkgInstall.type.ct` | 2 | 5 | 5 | 2061 |
| `emit/LirPrint.type.ct` | 3 | 5 | 8 | 2797 |
| …另 8 个 | — | 2–4 | — | — |

**`symbols/Symbols.type.ct` 是段 1 唯一的拆分件**（见 §4）。

## 2.7 真拆一次的结果：同基名并存被拒是**正确行为**（我的判断错了）

按裁定二把 `pkg/PkgStore.type.ct` 的两个 trait 声明拆到 `PkgStore.trait.ct`（同基名）：

```console
$ ct build --emit-c ...
error: import 'pkg/PkgStore' is ambiguous:
  both .../PkgStore.h.ct and .../PkgStore.trait.ct exist
```

改名 `.type.ct` 后再试，同样报错。

**我一度把这条判为缺陷并立了 SH-218，那是错的。** USER 已于 2026-12-17 12:34–12:35
裁定**同基名互斥不变量**：

> `X.h.ct` / `X.type.ct` / `X.trait.ct` / `X.m.ct` **四者同一包内不得并存**（语义歧义禁则），
> 改名一律 `git mv` **同 commit 原子改名**，门禁查同名冲突

**loader 报歧义是对的**，不是需要修的东西。

### 正确的拆分形态：拆到**不同基名**

现有夹具已经示范了这个形态（`test/modules/lang73_trait_unit/lib/`）：

```console
$ ls test/modules/lang73_trait_unit/lib/
base.h.ct        <-- 类型与实现
names.trait.ct   <-- trait 声明，基名是 `names` 不是 `base`
```

`names.trait.ct` 声明 `Named` / `ReadsBase` 两个 trait；`base.h.ct` 是另一个基名。
**没有 `base.trait.ct`**——正因为同基名不许并存。

### 2.7.1 按正确形态真拆一次：**循环 import**

用正确形态（拆到不同基名 `PkgStoreTraits.trait.ct`）重做试验：

| 步骤 | 结果 |
| --- | --- |
| traits 移到 `PkgStoreTraits.trait.ct`（不同基名） | ✅ 不再报同基名歧义 |
| 编译 | ❌ `struct 'PkgShaNsRec' uses undefined trait 'ct_PkgShaNsRecOps'` |
| 在 `PkgStore` 加 `import pkg::PkgStoreTraits;` | ✅ 首轮通过（127 个 `.c`） |
| 编译生成的 C（第二轮自举） | ❌ `struct ShaPaths` 与 `struct pkg_ShaPaths` 类型不一致 |
| 在 `PkgStoreTraits` 加 `import pkg::PkgStore;`（取 `ShaPaths`） | ❌ **`circular import`** |

```console
$ ct build ...
error: circular import: '.../PkgStoreTraits.trait.ct' imports '.../PkgStore.h.ct',
  which is still being loaded
```

**循环来源**：

- `PkgStore` **需要** `PkgStoreTraits`——它的 struct 要 `use ct_PkgShaNsRecOps`；
- `PkgStoreTraits` **需要** `PkgStore`——trait 签名里写着 `struct ShaPaths *sp`，
  而 `ShaPaths` 定义在 `PkgStore`。

两个方向都是必需的，形成环。

### 这不是个例，是结构性约束

trait 的签名往往引用宿主单元的类型（`ShaPaths`、`Pkg`……），而宿主单元要用该 trait。
**只要 trait 签名里出现本单元定义的类型，拆分就会成环。**

对 15 个拆分件的含义：**不能机械地「把 trait 搬走」，要先处理类型依赖**。
可选方向（本席未验证，交 ARCH）：

1. **把被 trait 引用的类型一并搬到 `.trait.ct`**——但 `ShaPaths` 是数据层类型，
   搬走后 `PkgStore` 又要反向 import；
2. **让 trait 签名用不依赖具体类型的抽象**——改签名，影响所有实现；
3. **拉出第三单元**：`PkgStoreTypes.type.ct`（类型）+ `PkgStoreTraits.trait.ct`（契约）
   + `PkgStore.type.ct`（实现），让依赖成链而非成环；
4. **允许 loader 处理循环 import**——但那是改 loader，且风险高。

### 修正后的拆分动作

> 对一个含 ≥2 个 trait 实现的 `.h.ct`：
> 1. 把它的 `trait` 块拆成多个 `.trait.ct`：**一 trait 一文件，基名 = trait 名**
>    （语言规范 §1 命名锚定：`Foo.trait.ct` 内恰为 `trait Foo`）。
>    例：`ct_PkgShaNsRecOps` → **`ct_PkgShaNsRecOps.trait.ct`**；
> 2. `impl T for X` 与类型声明留在原单元，原单元改名 `.type.ct`（**包级，一个包一个**）；
> 3. 两步在**同一个 commit** 内完成（`git mv` 原子化，杜绝过渡期同名双文件）。

**命名规则**（语言规范 §1「类型文件家族」命名锚定，权威）：

| 文件 | 基名 | 例 |
| --- | --- | --- |
| `.trait.ct` | **trait 名**（与文件内那个 trait 完全一致） | `ct_PkgShaNsRecOps.trait.ct` |
| `.type.ct` | **主类型名** | `Foo.type.ct` 以 `Foo` 为主类型 |

加上「一个 `.trait.ct` 只允许一个 trait」，多宿主 trait（`FieldRowOps`）的问题**自动消失**——
基名取 trait 名，与宿主个数无关。

（§2.7.1 试验里用的 `PkgStoreTraits.trait.ct` 与本节先前的「宿主类型名」写法都不符合规范，已作废。）

**基名怎么起**：现有夹具是 `base` → `names`（按内容命名），不是 `base.traits`。
LANG-73 未规定命名规则，迁移时按内容取有意义的名字；这一点在 §7 列为未决。

## 3 每段的实际工作

| 段 | 目录 | 单元数 | 改名 | **拆分** |
| --- | --- | --- | --- | --- |
| 段 1 叶子 | `lex` `diag` `ast` `symbols` `cli` | 13 | 12 | **1**（`Symbols`） |
| 段 2 中层 | `source` `pkg` `build` `tir` `lir` | 41 | 41 | **0** |
| 段 3 上层 | `program` `semantics` `emit` `grammar` | 74 | 74 | **0** |

**段 2 与段 3 完全没有拆分工作**——纯改名。

**段 1 的工作量集中在唯一那个拆分件上**：12 个改名是机械的，`Symbols.h.ct`
（4729 行 / 17 个 trait / 52 个类型）才是段 1 真正的时间。

## 4 `Symbols.h.ct` 的拆分（段 1 唯一拆分件）

### 4.1 实测可行性：已真拆过一次

在 `git archive` 副本上拆了最独立的 `SymRows`（39 行）验证方法：

| 步骤 | 结果 |
| --- | --- |
| 切出到新单元 | ✅ |
| 直接编译 | ❌ `no function of that name in that namespace` |
| 加 `import symbols::SymRows;` | ✅ 首轮通过（126 → 127 个 `.c`） |
| 第二轮自举 | ❌ `use of undeclared identifier 'CAP_LIMIT'` |
| 补宏镜像 | ✅ **自举成功，`ct-ast v1.8.2` 正常** |

**两条约束**：

1. **拆出去必须加 `import`** —— 同 `namespace` 内单元不自动可见；
2. **宏不跨单元** —— 不是缺陷，是 Ct 约束。正确做法是按
   `tools/limits_sync.py` 的规矩加一条值一致的**镜像 `#define`**
   （权威在 `symbols/Limits.type.ct`，实测 `52 caps, 120 mirrors, 0 drift`）。

### 4.2 循环依赖：不阻塞

`struct Symbols` 持有 11 个子结构的**值**，15 个子结构持有 `struct Symbols *owner` **反向指针**。
`struct Symbols;` 的前向声明（第 612 行）本来就存在，拆分沿这个既有方向走：

- 子结构搬走 → 保留前向声明即可 ✅
- 主结构是聚合根，不搬 ✅

### 4.3 切线

按「注册表族」切，每组 = 类型 + 它的 trait + 它的 impl：

| 新单元（目标后缀） | 内容 | 规模 |
| --- | --- | --- |
| `SymbolsTypes.type.ct` | 纯数据类型 + 单实现 trait | ~1400 行 |
| `SymbolsScopes.type.ct` | `Scope` `ScopeStack` `ParseCtx` + 各自单实现 trait | ~900 行 |
| `SymbolsTables.type.ct` | `TypeTable` `BareTable` `AliasTable` `AdtTable` `FnRegistry` `CNameTable` | ~1500 行 |
| `SymbolsRegistries.type.ct` | `TmplReg` `InstReg` `ImplReg` `AdtReg` | ~800 行 |
| `Symbols.trait.ct` | **该单元声明的 trait 块**（不含 impl） | 16 个 trait 声明 |
| `Symbols.h.ct`（迁移期）→ 删 | 聚合根 `Symbols` | ~100 行 |

**注意**：`Symbols.h.ct` 的 17 个 trait 实现里，多数是「一个 trait 一个 impl」——
按 D-36 规则这些**不需要独立 `.trait.ct`**，跟着各自宿主类型留在 `.type.ct` 即可。
真正需要 `.trait.ct` 的只是那部分**一个 trait 被多个类型实现**的（`FieldRowOps`
有 `StructDef` 与 `StructTmpl` 两个实现，是明确的一例）。

## 5 执行顺序（依 D-36 三段）

```
段 0  02-09～13  loader 双扩展名（红测试先行，硬前置）
      ↓
段 1  02-16～20  12 改名 + Symbols 拆分
      ↓
段 2  02-23～27  41 全改名（无拆分）
      ↓
段 3  03-02～05  74 全改名（无拆分）
      ↓
收口  03-06      128 归零 → fmt 锁形 → 棘轮重 pin → seed 两轮逐字节
```

**每段内部**：改名字 → 分类落位 → 拆分 → `check-all` + seed 自举绿 → PATCH。

## 6 与先前方案的差异（明确撤回）

| 先前说法 | 实际 |
| --- | --- |
| 「41 个 mixed 都要拆」 | **只有 1 个单元要拆，只拆 1 个 trait**（`FieldRowOps`）——先前数的是文件内 impl 数，D-36 数的是每个 trait 的实现次数 |
| 「20 个多实现单元」/「15 个真拆」 | 同上，都错在计数口径；正解 **1**，与 planning 线普查（174/175 单实现）一致 |
| 「拆成更小的 `.h.ct`」 | **目标后缀是 `.type.ct` / `.trait.ct`**，`.h.ct` 最终归零 |
| 「新单元要 import 宏」 | **宏无法 import**，按 `limits_sync` 规矩加镜像 |
| 「`CAP_LIMIT` 两份定义是漂移隐患」 | 是**设计**：权威 + 镜像 + `limits_sync.py` 校验（120 镜像 0 漂移） |
| 「loader 拒绝同基名并存是缺陷」（曾立 SH-218） | **判错了，已撤卡**。USER 12-17 裁定的同基名互斥不变量，loader 报歧义是对的；拆分的正确形态是拆到**不同基名**（见 §2.7） |

## 7 未覆盖

- **未评估三层准入**（符号数上限、依赖方向）——ARCH 职责；
- **未验证拆分后循环依赖**在真实大件上的表现（只在 `SymRows` 小样本上验过）；
- **未确定 `Symbols.trait.ct` 的具体内容**——需要逐 trait 判断哪些是多实现，
  `--by-target` 只给出「这个单元要拆」，不给出「拆哪些」；
- 段 2/3 的拆分件未逐一做方案；
- ~~`.trait.ct` 的基名命名规则未定~~ **已由 battle `lang73-trait-per-type` 裁定**：
  一 trait 一文件、基名 = 宿主类型名、多宿主用能力名；`.type.ct` 保持包级；

- 方案：DEV（2026-12-17，依 D-36；工具与实测数据可复跑）
