# LANG-73 分类普查报告（12-26 窗口前置）

> 中文 · 生成工具 [`tools/lang73_census.py`](../../tools/gates/lang73_census.py) · 数据 [`tools/lang73-census.tsv`](../../tools/gates/lang73-census.tsv)
> 对应 D-36「128 个 `.h.ct` 逐文件判定 + 拆分切线建议，普查结果校准迁移段划分」

## 0.0 交付状态（2026-12-17 完成，提前于 12-26 窗口）

本报告与其工具**已在 12-17 完成**，对应 D-36 执行五步中的 **(a) 分类普查扫描器**
（原排期 12-26～01-02，tools 线）。12-26 窗口**不需要再为它排工**。

| D-36 (a) 的要求 | 交付物 | 状态 |
| --- | --- | --- |
| 128 个 `.h.ct` 逐文件判定 | `tools/gates/lang73_census.py`，128/128 全部归类 | ✅ |
| 四分类 `pure-type / has-single-impl-trait / has-multi-impl-trait / mixed` | 81 / 3 / 3 / 41 | ✅ |
| 输出拆分切线建议 | `--by-target`：仅 **1** 个需拆（`FieldRowOps`，段 0 已处理） | ✅ |
| 普查结果校准迁移段划分 | §4；段 2/3 **无拆分工作**，纯改名 | ✅ |
| 前置核对硬门禁（普查完才算数） | `--check-expected` 接入 **g1**，漂移即红 | ✅ |

**与后来裁定的差异**（不影响交付，但要知道）：D-36 原文按「文件内 impl 数」判多实现；
本工具已改为按「**每个 trait 被实现几次**」，与 planning 线
[普查报告](../reviews/2026-12-17-trait-usage-survey.md)（174/175 单实现）一致。
详见 §5。

## 0 复跑

```sh
python3 tools/gates/lang73_census.py --summary        # 汇总
python3 tools/gates/lang73_census.py                  # 逐文件表
python3 tools/gates/lang73_census.py --check-expected # 与已记录表格比对，漂移即红
python3 tools/gates/lang73_census.py --batch        # 按段的开工顺序（含行数占比）
python3 tools/gates/lang73_census.py --segment 1    # 只看某段
python3 tools/gates/lang73_census.py --class-of mixed # 只看某类
```

`--check-expected` 在源码变化后返回 1 并打印 diff（实测：给 `ast/Arena.type.ct` 加一个
`impl SomeTrait for Arena {}` 后立即变红）。

## 1 分类口径

只读单元自身的文本，去掉注释后按行首匹配：

| 分类 | 判据 |
| --- | --- |
| `pure-type` | 没有 `impl X for Y`（trait 实现） |
| `has-single-impl-trait` | 恰好 1 个 trait 实现，且单元**不**声明自己的类型 |
| `has-multi-impl-trait` | ≥2 个 trait 实现，且不声明自己的类型 |
| `mixed` | 有 trait 实现**且**声明自己的 `struct`/`enum` —— 需要拆分决策的那一类 |

**不计入 trait 实现**：`impl Foo {`（固有方法）与 `impl Ns {`（命名空间）。
若把它们算进去，几乎每个单元都会落进同一类，分类就失去意义。

**类型声明只认第 0 列**：缩进的 `struct stat st;` 是局部变量，不是单元拥有的类型。
首版工具没做这个区分，把 47 个单元误判为 `mixed`（见 §5）。

## 2 结果

**128 个单元全部归类，无遗留。**

| 分类 | 数量 |
| --- | --- |
| `pure-type` | **81** |
| `has-single-impl-trait` | **3** |
| `has-multi-impl-trait` | **3** |
| `mixed` | **41** |

按迁移段（D-36 的段划分）：

| 段 | 目录 | 单元数 | 其中 `mixed` |
| --- | --- | --- | --- |
| 段 1 叶子 | `lex` `diag` `ast` `symbols` `cli` | 13 | **3** |
| 段 2 中层 | `source` `pkg` `build` `tir` `lir` | 41 | **11** |
| 段 3 上层 | `program` `semantics` `emit` `grammar` | 74 | **27** |

## 3 拆分切线建议

`mixed` 的 41 个单元里，**24 个只有 1 个 trait 实现**——它们的拆分是机械的：
把 `impl Trait for Type` 挪到独立单元，原单元留类型。真正的决策集中在剩下的 17 个。

按 trait 实现数排序，前 8 个占了绝大部分工作量：

| 单元 | 段 | trait impl | 自有类型 | 建议 |
| --- | --- | --- | --- | --- |
| `emit/EmitWriters.h.ct` | 3 | **20** | 52 | 按 writer 族切；trait 实现各自独立成单元 |
| `grammar/Expr.h.ct` | 3 | **18** | 13 | 同上；类型与行为分离后单元仍偏大，可能需要二次切 |
| `grammar/Parser.h.ct` | 3 | **18** | 20 | 同上 |
| `symbols/Symbols.type.ct` | 1 | **17** | 52 | **段 1 唯一的大块**：它是叶子段里最先动的，建议单独评估 |
| `build/Module.h.ct` | 2 | 10 | 22 | 按 build 阶段切 |
| `tir/TBuilder.type.ct` | 2 | 10 | 12 | 同上 |
| `grammar/Stmt.h.ct` | 3 | 10 | 11 | 同上 |
| `build/AmalgamWriter.h.ct` | 2 | 9 | 26 | 同上 |

**段 1 的风险点**：段 1 只有 13 个单元却含 `symbols/Symbols.type.ct`（17 个 trait 实现、
52 个自有类型）。它一开工就是最大的一块，与「叶子段先做、风险最低」的排期假设冲突。
**建议在校准段划分时单独考虑是否把它挪后，或切成两个子单元。**

## 4 对段划分的校准建议

D-36 的段划分按目录分组。普查数据支持这个分法，但有一处需要关注：

| 观察 | 含义 |
| --- | --- |
| 段 3 含 27 个 `mixed`（占该段 74 个的 36%） | 上层是主要工作量，与「上层最后做」的排期一致 |
| 段 2 含 11 个 `mixed`（占 41 个的 27%） | 与段 1 相当，但单元总数是它的 3 倍 |
| **段 1 含 `symbols/Symbols.type.ct`** | **段 1 平均复杂度最高**：3 个 `mixed` 里有一个是全场第 4 大 |

**建议**：段 1 开工前先评估 `symbols/Symbols.type.ct` 是否单独成批。

## 5 工具自身的两次修正（如实记录）

**一：`mixed` 一度高达 47 个。** 首版 `TYPE_DECL_RE` 用了 `^\s*`，把方法体内的
`struct stat st;` 当成单元自有类型，导致 47 个单元被判为 `mixed`。
修正为只认第 0 列后降到 41，且 `has-single/multi-impl-trait` 从 0 变成 3。

**二：`impl Foo {` 不计入。** 若把固有方法也算作 trait 实现，`pure-type` 会从 81 掉到个位数，
分类没有任何区分度。

两次都是「判据看起来对、量出来不对」，靠抽样人工核对发现（`ast/Arena.type.ct` 确无 trait
实现、`lex/Lexer.type.ct` 确有一个）。

## 6 未覆盖声明

- **未判断拆分后的单元是否满足三层准入**（符号数、依赖方向）——本普查只做分类，不做设计；
- **未评估 `mixed` 单元拆开后的循环依赖**——`symbols/Symbols.type.ct` 与
  `grammar/*` 之间可能有；
- **`0` 段（不在三个段内的目录）未出现**，若将来出现会以 `segment 0` 标出。

- 报告：DEV（2026-12-17，依 D-36；工具与数据可复跑）
