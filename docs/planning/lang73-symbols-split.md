# `symbols/Symbols.h.ct` 拆分方案（LANG-73 段 1 最大件）

> 中文 · 承接 [分类普查报告](lang73-census-report.md) §3/§4 的「段 1 风险点」
> 普查判定：`mixed` · 17 个 trait 实现 · 52 个自有类型 · **4728 行**

## 0 为什么单独出这一份

普查发现段 1（叶子段，排期假设「先做、风险最低」）里有一块异常大的单元：

| 单元 | 行数 | 占段 1 |
| --- | --- | --- |
| **`symbols/Symbols.h.ct`** | **4728** | **43.5%** |
| `cli/Driver.h.ct`（段 1 第二大） | 1584 | 14.6% |
| `diag/Diag.h.ct` | 1245 | 11.5% |

段 1 共 13 个单元 10872 行，**一个文件占掉四成**。若不预先拆分，
段 1 的「13 个小单元」实际是「12 个小单元 + 一个四千七百行的大块」。

## 1 内部结构（可机械切分）

92 个顶层声明。其中 **16 个 trait + 17 个 impl**，配对关系清楚：

| trait | 实现者 | 说明 |
| --- | --- | --- |
| `TypeAliasOps` | `AliasExport` | 别名导出 |
| `MethodSigOps` | `MethodSig` | 方法签名 |
| `FieldRowOps` | `StructDef` / `StructTmpl` | **唯一一对多**：同一组操作被两个类型实现 |
| `ScopeCoreOps` | `Scope` | 作用域 |
| `DeclOps` | `ParseCtx` | 声明注册 |
| `TypeOps` | `TypeTable` | 类型表 |
| `NameOps` | `BareTable` | 名表 |
| `TraitOps` | `AliasTable` | 别名表 |
| `MethOps` | `ImportAliasTable` | 导入别名表 |
| `StructOps` | `AdtTable` | ADT 表 |
| `FnOps` | `FnRegistry` | 函数注册 |
| `CNameOps` | `CNameTable` | C 名表 |
| `TmplOps` | `TmplReg` | 模板注册 |
| `InstOps` | `InstReg` | 实例注册 |
| `ImplOps` | `ImplReg` | 实现注册 |
| `AdtOps` | `AdtReg` | ADT 注册 |

**规律**：除了 `MethodSigOps`（方法签名上的操作）与 `FieldRowOps`（行访问），
其余 14 组都是「**一个注册表 / 表结构 + 一组操作**」。这个规律让拆分可以按组机械进行。

## 2 建议的切线

按「注册表族」切，每组 = 类型 + 它的 trait + 它的 impl：

| 新单元 | 内容 | 规模估计 |
| --- | --- | --- |
| `SymbolsTypes.h.ct` | 全部纯数据类型（`SymRows` `TypeAlias` `FnParam` `FnParamSet` `Fn` `Var` `Closure` `MethAnn` `MethodSig` `Trait` `Field` …）及其固有 impl | 最大的一块，~1400 行 |
| `SymbolsScopes.h.ct` | `Scope` `ScopeStack` `ParseCtx` + `ScopeCoreOps` + `DeclOps` 及其 impl | ~900 行 |
| `SymbolsTables.h.ct` | `TypeTable` `BareTable` `AliasTable` `ImportAliasTable` `AdtTable` `FnRegistry` `CNameTable` + 对应 trait/impl | ~1500 行 |
| `SymbolsRegistries.h.ct` | `TmplReg` `InstReg` `ImplReg` `AdtReg` + 对应 trait/impl | ~800 行 |
| `Symbols.h.ct`（保留） | `Symbols` 主结构 + 汇总入口 | ~100 行 |

**切线的依据**：现有文件里这四组的行号区间本来就基本连续
（如 `TmplOps`/`InstOps`/`ImplOps`/`AdtOps` 集中在 3817–4382 行），
说明作者写的时候就是按这个顺序组织的。按它切不需要重新组织代码。

## 2.5 循环依赖：已经查清，是真实障碍

方案里写的「待确认 1」其实**现在就能答**：

```ct
struct Symbols {          // 聚合：持有 11 个子结构的值
    struct Scope scope;
    struct ParseCtx ctx;
    struct TypeTable types;
    ...
}
```

```ct
pub struct Scope {
    struct Symbols *owner;   // 反向指针：子结构持有父结构
    ...
}
```

全文件有 **15 处 `struct Symbols *owner`**，分布在 `Scope` `ParseCtx` `TypeTable`
`BareTable` `AliasTable` `AliasExport` `ImportAliasTable` `AdtTable` `FnRegistry`
`CNameTable` 等结构里。

**这是双向引用**：
- `Symbols` 持有子结构的**值**（不是指针）；
- 子结构持有 `Symbols` 的指针，注释写明用途是「让托管在此的方法能经 `self->owner` 访问任意表」。

### 对拆分的影响

| 切法 | 可行性 |
| --- | --- |
| 把子结构整体搬到新单元 | **可行**——`struct Symbols *owner` 只需要前向声明 |
| 把 `Symbols` 主结构也搬走 | 不可行，它是聚合根 |
| 完全不改设计就想拆干净 | 不可行——只要 `owner` 存在，子结构单元就必须知道 `Symbols` 这个名字 |

**`struct Symbols;` 的前向声明已经存在**（第 612 行），说明当初就是按「子结构先写、
主结构后定义」组织的。拆分沿这个既有方向走，不需要改设计。

**结论**：循环依赖**不阻塞** §2 的四条切线，但要求每个新单元保留
`struct Symbols;` 前向声明。这一条要写进迁移清单。

## 2.6 试验性拆分：已做过，成功（2026-12-17）

方案不能只停在纸上。在 `git archive` 副本上真拆了一个单元验证方法：

**样本**：`SymRows`（63–101 行，39 行代码）——选它是因为它不依赖任何 symbols 结构，
是整份文件里最独立的一块。

| 步骤 | 结果 |
| --- | --- |
| 切出 63–101 到新的 `sym/SymRows.h.ct` | ✅ |
| 直接编译 | ❌ `Symbols.h.ct:1659: no function of that name in that namespace` |
| 加 `import symbols::SymRows;` | ✅ 首轮构建通过，产出 127 个 `.c`（原 126） |
| 编译生成的 C（第二轮自举） | ❌ `SymRows.h.ct:561: use of undeclared identifier 'CAP_LIMIT'` |
| 在新单元里补 `#define CAP_LIMIT 65536` | ✅ **自举成功，`ct-ast v1.8.2` 自报正常** |

### 两个方案里原本没写的约束

**约束一：拆出去必须加 `import`。** 同一 `namespace` 内的单元不会自动可见——
`Symbols.h.ct` 要调 `SymRows` 的方法，须显式 `import symbols::SymRows;`。
这一条 §2 的切线里没提，**四个新单元每一个都要加**。

**约束二：宏不跨单元（语言约束，非缺陷）。** `CAP_LIMIT` 原本定义在 `Symbols.h.ct:35`，
拆走后新单元看不到它，第二轮自举才报错——这是**为什么必须跑两轮自举**的直接例证。

修法不是「import」，因为宏根本无法 import。正确做法是按 `tools/limits_sync.py` 的规矩：
在新单元里**加一条镜像 `#define`**，值必须与权威 `symbols/Limits.h.ct:37` 一致，
同步工具会校验。试验里补的就是这条镜像。

**关于「两份定义」——不是漂移点，是设计。** 我一开始以为 `Symbols.h.ct:35` 与
`Limits.h.ct:37` 各写一份是维护隐患，查了之后发现**恰恰相反**：

- Ct 宏**不跨翻译单元**（每个 `.h.ct` 单独成 `.c`，生成的 header 只带类型），
  所以一个 cap 被 N 个单元使用，就需要 N 份 `#define`；
- `symbols/Limits.h.ct` 是**唯一权威**，其余全部是**镜像**；
- `tools/limits_sync.py` 专门校验：每个镜像与权威一致、每个权威 cap 至少被镜像一次、
  没有单元自造 cap、每个镜像确实被使用（未使用的算死拷贝）。

实测：

```console
$ python3 tools/limits_sync.py --check
limits_sync: 52 caps, 120 mirrors, 0 drift
```

**120 个镜像、零漂移、有工具兜着。** 我误判了一次，记在这里，因为「看起来像重复代码」
和「语言约束下的必要重复 + 校验工具」是两回事——只看代码不看工具就会得出相反结论。

### 对 §2 切线的修正

原切线按「类型 + trait + impl」分组是对的，但要补一条：

> **每个新单元需要**：①`import symbols::Symbols;` 前向（若引用 `owner`）；
> ②`import` 它实际调用的兄弟单元；③把它用到的宏一并带过去或改为 import。

## 3 拆之前必须确认的三件事

| # | 要确认什么 | 怎么确认 |
| --- | --- | --- |
| 1 | ~~**循环依赖**~~ | **已查清（§2.5）**：15 处 `struct Symbols *owner` 反向指针，不阻塞拆分，但新单元须保留前向声明 |
| 2 | **私有类型的可见性**：`struct FnParam`（非 `pub`）跨单元是否可达 | 拆 `SymbolsTypes.h.ct` 时若被其它单元使用，需改 `pub` |
| 3 | **三层准入**（符号数上限、依赖方向） | 本方案**未做**这套评估——那是 ARCH 的职责，不在本次普查范围 |

## 4 与段划分的关系

**方案 A（保守）**：段 1 照原计划开工，但**把 `Symbols.h.ct` 单独作为一段的子批量**，
不与其余 12 个小单元混在一批。好处是不动排期，代价是段 1 的实际工期由它决定。

**方案 B（激进）**：先拆 `Symbols.h.ct`（四个新单元），再按段 1 正常走。
好处是段 1 真正变「叶子段」，代价是多出一批拆分工作，且拆分本身要过 check-all + seed。

**建议 A**：拆分是在迁移过程中顺带完成的动作，先拆再迁等于把一个动作做两遍。
但**开工前必须知道**段 1 的实际重心在这里——这正是本文件的目的。

**最终由 REQ/ARCH 定**，本文件只提供切线与前置确认项。

## 5 段 2/3 的同类大件（普查 `--batch` 视图）

做完本方案后跑 `--batch` 才发现这不是段 1 独有的问题：

| 段 | 大件 | 行数 | 占该段 | trait impl |
| --- | --- | --- | --- | --- |
| 1 | `symbols/Symbols.h.ct` | 4729 | **43.4%** | 17 |
| 2 | `build/Module.h.ct` | 4728 | 14.3% | 10 |
| 2 | `tir/TBuilder.h.ct` | 3098 | 9.4% | 10 |
| 3 | `emit/EmitWriters.h.ct` | 8938 | **12.1%** | **20** |
| 3 | `grammar/Expr.h.ct` | 7956 | 10.8% | **18** |
| 3 | `grammar/Parser.h.ct` | 7212 | 9.7% | **18** |

**段 1 的问题最尖锐**（单文件 43.4%），但段 2/3 也只是「分散在更多文件上」——
段 3 里前三个文件合计就占 32.6%。

`build/Module.h.ct` 恰好也是 4727 行，与 `Symbols.h.ct`（4728）只差一行。
这两个数看着像复制错误，实际不是：md5 不同，是巧合。

**建议**：这三个段的「大件」开工前都过一遍同样的三问（循环依赖、私有类型可见性、三层准入），
不必现在就写各自的拆分方案——先把段 1 的做出来验证方法。

## 6 未覆盖

- 未做三层准入评估（符号数、依赖方向）；
- ~~未验证切分后是否存在循环依赖~~ **已在 §2.5 查清**：前向声明即可，不阻塞；

- 未估算拆分后各单元的编译时间变化；
- `FieldRowOps` 一对多的情形（`StructDef` 与 `StructTmpl` 两个实现）拆到哪里需要单独决定——
  两个 impl 在源文件里相距 406 行（587 与 993），不是相邻写的。

- 方案：DEV（2026-12-17，依普查数据）
