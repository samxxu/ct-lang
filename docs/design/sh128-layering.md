# SH-128 FR-12 · selfhost 前后端依赖方向清单（v1.2.5 架构批）

| 项 | 值 |
| --- | --- |
| 基线 | `1702d54e`（v1.2.4 架构批；Q-7 / SH-127 已合入） |
| 对象 | `selfhost/ct-ast` 的 `frontend` / `backend` / `runtime` / `tool` 四层 |
| 依据 | [全项目评审](../reviews/2026-12-01-full-project-review.md) FR-12；[评估](../reviews/2026-12-01-full-project-review-assessment.md) §1 |
| 机械判据 | `tools/layering_check.py --check`（`test/ast/p128_layering.sh` 挂 `check-ast`） |
| 执行卡 | [SH-128](../../issues/selfhost/sh128-full-review-layering-capacity.md) |

## 1 允许的方向

| 方向 | 基线实测 | 规则 |
| --- | --- | --- |
| `frontend → runtime` / `frontend → tool` | 共享层 | 允许；`runtime` / `tool` 不反向依赖 `frontend` / `backend` |
| `frontend → backend` | **40 行 import** | 只允许三类：①`frontend/module` 的构建驱动缝（12 行，见 §2）；②`frontend/parse → semantics::Memory`（28 单元 → 26）；③`frontend/parse → semantics::TypeChk`（2 单元，R3-4 第二片，见 §2.3） |
| `backend → frontend` | **178 行 import** | 只允许只读数据面：`Symbols*` / `MapTable` / `Unit` / `TypeCheck` / `Lexer`，以及已解析 AST 缝 `parse::Expr` / `parse::ExprTypeText`（≤178 行棘轮） |
| `backend → runtime` / `backend → tool` | 共享层 | 允许 |
| `backend → backend` / `frontend → frontend` | 树内 | 允许，但不得成环（`p85_inventory.py cycles` 现为 0） |

机械判定：`frontend/parse` 只准 import `semantics::Memory` / `semantics::TypeChk`；其他
`frontend → backend` 行必须在 §2 的缝表里，或在 import 行（或其上一行）带
`SH-128` 例外标记并登记到本文。`backend → frontend::parse` 只认
`Expr` / `ExprTypeText`。

## 2 `frontend → backend` 逐项

### 2.1 构建驱动缝（12 行，允许）

| 单元 | 目标 |
| --- | --- |
| `build/Module.h.ct` | `emit::Emitter`、`emit::EmitterMapText`、`emit::EmitterQuery`、`emit::EmitterText`、`emit::Init`、`tir::TBuilder`、`tir::TGraph`、`lir::Lower`、`verify::Verifier`、`mem::Memory` |
| `build/ModuleBoundary.type.ct` | `emit::Emitter`、`mem::Memory` |

这张表是"驱动者知道被驱动者"的窄缝：`Module` 负责 build/emit 顺序，不能把
emit/LIR/TIR 下移进 frontend；反过来 backend 也不 import `Module`。

### 2.2 `frontend/parse → backend::mem::Memory`（28 单元 → 26）

解析单元只需要 AutoDrop 账本（`mark_owned` / `leak_*` / `own_*` 与
`self->sup->mem->path`）。基线 28 个 import 单元，其中 3 个是死 import（单元内
除 import 行外没有任何 `Memory` / `mem` 引用）：

| 单元 | 处置 |
| --- | --- |
| `frontend/parse/ExprTry.h.ct` | 本片删除 import（死依赖） |
| `frontend/parse/ExprTypeText.h.ct` | 本片删除 import（死依赖） |
| `frontend/parse/StmtRangeText.h.ct` | 同为死 import，留作下一片（不一次性大改） |

剩余 26 个（棘轮上限，只减不增）：
`Expr`、`ExprAdtCtor`、`ExprBinding`、`ExprCallCheck`、`ExprClosure`、
`ExprInstantiate`、`ExprNewObject`、`ExprOptional`、`ExprRecvMut`、
`ExprStaticType`、`ExprSubscript`、`ExprTraitInst`、`ExprTypeParse`、
`ExprTypes`、`MapBuild`、`ParseSupport`、`Parser`、`Stmt`、`StmtControl`、
`StmtCore`、`StmtDefer`、`StmtLoop`、`StmtMatch`、`StmtSwitch`、`StmtUninit`
（另加 `StmtRangeText`，共 26）。

> 评审 FR-12 写"32 个 parse 单元依赖 `Memory`"，按 `import` 行实测是 28
> 个单元（基线 40 行 = 28 parse + 12 module 缝）。本表以源码为准。

### 2.3 `frontend/parse → semantics::TypeChk`（R3-4 第二片，2 单元）

`chk_*` 判断面入口化后，parse 只经 `semantics::TypeChk` 的入口取值/判型：

| 单元 | 用途 | 上限 |
| --- | --- | --- |
| `frontend/parse/ExprCore.h.ct` | `ct_ChkPos`（判断位置值对象） | 1 |
| `frontend/parse/ExprTypes.h.ct` | `chk_bind`（绑定判断调度表） | 1 |

2 单元是棘轮上限（`PARSE_TYPECHK_BUDGET`），只减不增；
`semantics::Other` 一类的新语义单元仍然照旧报红（selftest 负例）。
其余调用点经 `ExprCore → TypeChk` 的传递 import 取得原型，不新增 import 行。

## 3 `backend → frontend`（178 行，只读数据面）

| 目标 | 行数 | 性质 |
| --- | --- | --- |
| `frontend::sym::Symbols`（含 `Adt` / `Field` / `Closure` / `Struct*` / `MethodSig` 等成员） | 92 | 只读符号表行 |
| `frontend::module::MapTable`（含 `Call` / `MapBind`） | 28 | 只读 map 记录 |
| `frontend::type::TypeCheck` | 13 | 只读类型判定 |
| `frontend::module::Unit` | 13 | 构建单元描述 |
| `frontend::lex::Lexer` | 10 | 只读 token 视图 |
| `frontend::parse::Expr` | 9 | 已解析 AST 缝（emit / TIR 读节点） |
| `frontend::sym::SymbolsTypeText` | 7 | 只读类型文本 |
| `frontend::parse::ExprTypeText` | 6 | 已解析类型文本缝 |

棘轮：这 178 行只减不增。长期方向是把 backend 需要的行收敛成 shared 的只读
视图（`Memory` / `MapTable` 下移，见 §5），而不是让 backend 读 parser 的单例。
新增任何一行都必须同时改本节数字与 `BACKEND_FRONTEND_BUDGET`，并在评审里说明。

## 4 文件级 static 单例（先列清单，不一次性改）

`tools/p85_inventory.py scan` 口径：**29 个单元、74 个文件级状态符号**（评审
FR-12 的 "70 个" 是近似值）。其中真正的全局单例（`g_*` 实例）是下面这些；其余
是并行数组的容量/计数（`g_emit` / `g_module` 等对象自身的字段在 struct 里）。

| 层 | 单元（状态符号数） |
| --- | --- |
| backend/emit | `EmitDecl`(4)、`EmitExpr`(2)、`EmitShell`(2)、`Emitter`(1)、`Init`(1) |
| backend/lir | `LModule`(2)、`Lower`(3) |
| backend/tir | `TBuilder`(1)、`TModule`(1) |
| backend/verify | `Verifier`(4) |
| backend/mem | `Memory`(1) |
| frontend/module | `Module`(9) |
| frontend/parse | `Expr`(3)、`ExprTypeParse`(1)、`MapBuild`(1)、`Mem2Writes`(6)、`ParseSupport`(3)、`Parser`(2)、`Stmt`(1)、`StmtMatch`(1) |
| frontend/sym | `Symbols`(12) |
| frontend/type | `TypeCheck`(1) |
| frontend/lex | `Lexer`(1) |
| runtime | `Arena`(1)、`Intern`(3) |
| tool | `Diag`(1)、`Driver`(1)、`Cache`(1)、`Pkg`(3) |

收敛顺序（后续片，不在本片）：先 `Memory` / `MapTable` 下移 shared，再按
调用方拆 `MapBuild` / `Mem2Writes` 的模块级数组，最后才是 `Symbols` / `Module`
的会话对象化。文件级单例的准入门槛：新增一个必须在本节加行，并在
`check-ast` 的 `p85_inventory` 快照里可见。

## 5 本片收窄（行为保持）

只改 2 个 parse 单元的 import，不动任何函数体：

| 单元 | 前 | 后 |
| --- | --- | --- |
| `frontend/parse/ExprTry.h.ct` | `import backend::mem::Memory;` | 删除（单元内无 Memory 引用） |
| `frontend/parse/ExprTypeText.h.ct` | `import backend::mem::Memory;` | 删除（单元内无 Memory 引用） |

等价判据（基线编译器 vs 本片编译器，同一输入）：

- 1,715 份 `.ct`（`test/` + `examples/` + `lib/` + `selfhost/ct-ast/`）：
  退出码、stdout、stderr、生成的 `.c` 全部逐字节相同（`diff -q` 无差异）；
- `check-ast` 的全部模块入口（`test/modules/**`）`build --emit-c` 产物树与退出码不变；
- 编译器的 seed 重生后 `check-seed` 两轮逐字节一致（生成 C 只因这 2 行
  `#include` 减少）。

方向计数变化：`frontend → backend` 40 → **38 行**；parse→Memory 28 → **26 单元**；
`backend → frontend` 178 行不变。`tools/layering_check.py` 的棘轮从 26 / 178 起。

## 6 例外与后续

- 新增 `frontend → backend` 依赖：必须在 §2 缝表加行 + import 行带 `SH-128`
  标记 + 更新 `FRONTEND_BACKEND_SEAMS`；只写代码不登记，`p128_layering` 红。
- 新增 `backend → frontend`：先说服 §3 的棘轮（只减不增）；把数据面做成 shared
  只读视图是唯一长期解。
- 动态化容量表（FR-13 的后半）与 `Memory` / `MapTable` 下移都是后续 hotfix，
  本片不混入，避免与 SH-126 / SH-127 的文件搬移冲突。
