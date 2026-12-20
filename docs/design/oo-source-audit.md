# OO 源码形态审计（2026-12-11）

> 范围：`selfhost/ct-ast/**` 与 `lib/core/**`，共 135 个源文件。  
> 方法：结构扫描 + 人工核对关键类型；计数是候选，不是 AST 结论。

## 1 结论

同类问题不止 `TModule`。全仓发现：

| 形态 | 数量 | 裁定 |
| --- | ---: | --- |
| 空 struct + static host facade | 26 | 全部并入 host，不新建对象 |
| `g_*` 文件级状态 | 140 | 必须有 owner；只经 owner 访问 |
| 源类型 `ct_*` / 非 PascalCase | 357 | 源层禁用，C 名由 emitter 生成 |
| 指针返回型 accessor 候选 | 98 | 只允许 row-view，禁止当领域对象 |

## 2 26 个 host facade

| facade | host | 数量 |
| --- | --- | ---: |
| `ct_TmodTypes` / `ct_TmodLinks` / `ct_TmodStore` / `ct_TmodBody` / `ct_TmodInsts` / `ct_TmodAdt` | `TModule` | 6 |
| `ct_LmodTypes` / `ct_LmodBody` / `ct_LmodFunc` | `LModule` | 3 |
| `ct_StmtRangeTextNs` / `ct_StmtScopeNs` | `Symbols` | 2 |
| `ct_ExprSubscriptNs` / `ct_ExprSubscriptLookupNs` | `Expr` | 2 |
| `ct_OwnRec` / `ct_OwnDecl` | `ct_OwnHost` | 2 |
| `ct_TgNs` | `ct_layers` | 1 |
| `ct_ExprCallCheckNs` | `ct_ExprCallCheck` | 1 |
| `ct_Mem2WritesNs` | `Arena` | 1 |
| `ct_TypeChkNs` | `ct_ChkPos` | 1 |
| `ct_ExprAdtCtorNs` | `ct_ExprAdtCtor` | 1 |
| `ct_StmtRangeScanNs` | `TokenStream` | 1 |
| `ct_MatchGroupNs` / `ct_StmtMatchNs` | `PatGroup` / `ct_StmtMatch` | 2 |
| `ct_SourceFileNs` | `SourceFile` | 1 |
| `ct_LineIndexNs` | `LineIndex` | 1 |
| `ct_TypeInferQuery` | `TypeCheck` | 1 |

**统一裁定：**

- 删除空 facade；
- 方法改为 host 实例方法；
- 删除首参 `Host *`；
- 不新建同名对象；
- 不新建单例。

这不是“候选”：上表 26 个全部按此执行。

## 3 TModule 的最终裁定

### 3.1 对象身份

```text
TModule = 进程级 TIR session host
get() = &g_tir
```

`TModule` 保留 6 个组合记录：

```text
pools / body / adt / files / graph / stats
```

### 3.2 方法归属

- 43 个接收 `TModule *m` 的方法 → `TModule` 实例方法；
- 4 个纯 helper：
  - `tir_reserve`
  - `tir_free_param`
  - `tir_type_kind`
  - `tmod_spelling_free`
  
  保留为 `TModule` 的 **static pure**；
- `tir_type_intern` 接收 `m`，改实例；
- 删除 6 个 `ct_Tmod*` 空 struct。

### 3.3 6 个 accessor 的决定

`ct_TmodLinks` 的 6 个访问器：

```text
tmod_stats
tmod_files
tmod_pools
tmod_body
tmod_adt
tmod_graph
```

裁定：**它们是 TIR row-view 端口，不对象化。**

- 并入 `TModule`；
- 改名为：
  ```text
  stats_view
  files_view
  pools_view
  body_view
  adt_view
  graph_view
  ```
- 只读；不得增加 setter；
- 不得把 `TirStats` / `TirFiles` / `TirPools` / `TirBody` / `TirAdt` / `TGraph` 对象化；
- 若调用方需要修改，必须调用 `TModule` 的行为方法，不得直接改 view。

这是明确的 row-view 例外，不是“留给 DEV 选”。

### 3.4 graph 行为

`tmod_graph_node`、`tmod_graph_edge`、`tmod_mark`、`tmod_report` 不是 view：

- 改为 `TModule` 实例方法；
- 不再放在 `ct_TmodLinks`。

## 4 Accessor 规则

全仓 accessor 只允许两类：

### A. row-view

- 返回 row/record 的内部视图；
- 名字以 `_view` 结尾；
- 只读；
- 不允许作为领域对象；
- 不允许增加 setter；
- 不允许在 view 上挂行为。

### B. 行为方法

- 需要修改状态时，调用 owner 的行为；
- 不返回内部可变指针；
- 不把 getter 当业务接口。

`TModule` 的 6 个 accessor 属于 A 类；其余 92 个候选必须按此规则分类，逐项落到类型契约。

## 5 全局状态

扫描到 140 个 `g_*`：

- 每个 `g_*` 必须有 owner；
- 只允许 owner 的 `get()` 暴露；
- 非 owner 只持 owner 指针；
- 禁止新增 `g_*`；
- 现有 `g_*` 按 owner 分组，不能各建一份状态。

## 6 命名

357 个源类型命名违规：

- `^ct_` 源类型：必须改为 PascalCase；
- `^ct_[a-z]`：立即红；
- C 名 `ct_` 由 emitter 生成；
- ABI 例外必须有 `c_name` 和 reason。

TModule 的类型最终叫：

```text
TModule
```

不叫 `ct_Tmod*`。

## 7 与现有试点的关系

- `ExprCallCheck`：已按本审计的 facade 规则完成完整编译试点；
- `CallTemps`：属于 stateful table，不是 facade；仍需 parser-owned 所有权改造；
- `TModule`：本审计已定，但 729 个引用尚未迁移；
- `LowerSession`：session，已正确，不重写。

## 8 未完成

- `TModule` 的 729 引用迁移；
- 其余 20 个 facade 的编译迁移；
- 98 个 accessor 的逐项分类；
- 140 个 `g_*` 的 owner 表；
- 357 个命名的存量清理；
- 结构/命名门禁接 CI。

本审计只定规则与 `TModule` 裁定；不声称这些迁移已经完成。

## 9 `TModule` 迁移尝试状态

2026-12-11 在 `/tmp/ct-oo-tmodule` 做了完整副本试验：

- 已删除 6 个 `ct_Tmod*` facade；
- 47 个方法合并到 `TModule`；
- 6 个 accessor 改为 `_view`；
- 已批量改调用点。

完整 `check-ast` **未通过**：

```text
selfhost/ct-ast/tir/Verifier.type.ct:120:35:
error: no variable of that name in that namespace
```

原因是调用点仍带 `tir::m->...` 限定，批量替换产生错误。  
后续修正后仍有下一轮错误，未达到 green。

结论：

> 这批试验代码未进入仓内源码，也不得宣称 `TModule` 已迁移完成。
> 它是下一批需要逐错误收敛的编译任务，不是“已处理”。
