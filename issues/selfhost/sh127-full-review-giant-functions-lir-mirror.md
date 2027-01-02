# SH-127 · 全项目评审 P1：巨型函数与 LIR/emitter 镜像谓词

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（可维护性重构；行为保持，不改语言/ABI/诊断） |
| 定性 | 架构债 / 回归面 |
| 严重度 | **High（P1）** |
| 锚点 | `a00c8037`；[全项目评审](../../docs/reviews/2026-12-01-full-project-review.md) FR-01/FR-02；[评估](../../docs/reviews/2026-12-01-full-project-review-assessment.md) |
| 状态 | **verified** |
| 窗口 | **v1.2.5**（架构批；在 SH-126 B3/B4 之前） |
| 负责人 | DEV（拆分）；ARCH（谓词边界）；REV（对拍复核） |
| 依据 | `parse_postfix` 约 1658 行、`parse_primary` 1509、`build_main` 1299；LIR 6 处“必须与 emitter 的 `sb_*` 一致” |
| 关联 | [SH-126](sh126-selfhost-large-unit-split-backlog.md)、[SH-94](sh94-giant-units-duplicate-constants.md)、[OO 分析](https://github.com/samxxu/ct-governance/blob/main/docs/design/2026-11-30-selfhost-oo-refactor-analysis.md) |

## 1 范围

1. **FR-01 巨函数**：先拆 `Parse/Expr.h.ct::parse_postfix`，按表达式形态拆子函数/表驱动；再评估 `parse_primary`、`Module::build_main`、`Lower::lw_one_stmt`。不按文件行数硬切，按职责边界切。
2. **FR-02 镜像谓词**：把 LIR 与 emitter 的 `sb_*` 共享判定抽到单一谓词单元；若暂不抽，必须加 AST/LIR 对拍 fixture，覆盖 `lw_tir_rhs_place`、`lw_container_body`、`lw_ret_unsafe_place` 对应路径。

## 2 处置

- 先出拆分设计（职责、输入输出、错误路径），再在 `/tmp` 做等价原型；仓内只做搬移，不改行为。
- 每拆一个函数，保持生成 C 与诊断逐字节不变；新增入口必须有单测或 fixture。
- `parse_postfix` 单独一个 PR；后续函数按回归风险排序，不一次性大改。

## 3 验收

- `check-all.sh` 硬门禁全绿；`check-seed.sh` 两轮字节一致。
- 拆分前后 `--emit-c` 逐字节一致；错误诊断码/位置不变。
- FR-02 对拍 fixture 覆盖三个谓词；任一 AST/LIR 分支改动必须同时跑对拍。
- 函数行数目标：`parse_postfix` 降到 ≤400 行；其余被拆函数 ≤500 行（不追求数字，优先职责边界）。

## 4 风险与依赖

- 与 SH-126 共用 `Parser`/`Lower`/`EmitExpr`，必须排在 SH-126 对应批次之前或作为其前置；与 Q-7 冲突时 Q-7 先做。
- 拆分期间 seed 必须每批重生；禁止手改 `bootstrap/`。

## 5 DEV 处置（2026-12-03）

> `status` 字段不动（维持 `open`）：本节是 DEV 的 `fixed` 主张与证据，等待 REV
> 独立复核。窗口 v1.2.5 架构批；版本仍 `1.2.4`（无 bump、无 tag、未 push）。

### 5.1 S1 FR-01：`parse_postfix` 按表达式形态拆分

- 红：`68928db2`（`tools/fn_size.py` 棘轮首跑，baseline `815b586f`：
  `parse_postfix ... 1653 lines (cap 400)`，exit 1；selftest 的红/绿两态同提交）。
- 实现：`c9164d9b`。`parse_postfix` **1653 → 136 行**；循环只留形态分派，
  五个 postfix 形态各成文件级 static 函数，类型/成员调用再按职责下切，
  共 14 个 `pf_*` 片（最长 `pf_call_inherent` 205 行，全部 ≤400）。
  `$`、`[`（slice / 容器糖 / 嵌套 map / iface / 用户结构 / 普通下标）、
  `.`/`->`（as-to 转换 / 调用 / 字段）、`(`（函数指针调用）；调用侧
  generic / inherent / trait / fnptr / static-map 五路分居。
- 等价判据（同一输入，baseline 编译器 vs 本提交编译器）：
  - 1,254 个 `.ct`（`test/cases` + `test/ast` + `examples` + `lib`）：
    成功 546 份 emit C 逐字节相同、失败 708 份 stderr 逐字节相同、
    成功/失败集合相同（`diff -r` 空；manifest 逐字节相同）。
  - 82 个模块入口 `build --emit-c`：`differences=0`（含产物树与退出码）。
  - `CT_C_BOUNDARY=allow bash selfhost/check-goldens-ast.sh <ct>`：`25/25`。
  - `bash selfhost/check-ast.sh`：`1820 passed, 0 failed, 6 skipped`
    （含 self-hosting 2 轮不动点与 fn_size）。
  - seed：`bash selfhost/gen-seed.sh` 只改 `bootstrap/ct-ast/Expr.c`；
    `check-seed.sh` 两轮重建逐字节一致、manifest 与手改负例全绿。

### 5.2 S2 FR-02：LIR / emitter 镜像谓词对拍

- 红：`b3b610ac`。8 件对拍夹具（`test/ir/mirror/`，`cases.tsv` 钉死
  accept/reject）逐一双跑 `CT_LIR=0`（AST seam）与 `--ir=on`（LIR seam），
  要求退出码相同、诊断逐字相同；接受型还要求 C 逐字节相同且有 body 从 LIR
  打印。红跑：h7/h8 两件 `AST seam exit 1, LIR seam exit 0`。
- 修复：`629bec09`。`lw_container_body` 之前只按函数名前缀（`Vec_`/`Map_`）
  认容器 glue，把用户自由函数 `Vec_probe`/`Map_probe` 误判成内置容器实例
  方法，于是 LIR seam 放过了 AST seam（`sb_container_glue_body`，按出处标志）
  拒绝的 whole-struct shallow copy。修法：还要求当前 TDecl 是 impl 方法行
  （`d->is_method`）再匹配实例拼写。诊断文本与位置不变；同样的输入现在走
  AST 写者既有的 E-LANG-001 路径。
- 覆盖对应：`lw_tir_rhs_place`（`h1` ternary 声明、`h2` comma 声明、
  `h4` ternary return）、`lw_ret_unsafe_place`（`h3` 参数 return、
  `h4` ternary return）、`lw_container_body`（`h5` `Vec<Node>` 正例、
  `h7`/`h8` 用户 `Vec_`/`Map_` 名），另 `h6` 是 local-return 控制。
- 绿：`ir: mirror 8 fixtures, 0 failures`；`ir: OK (...)`。
- 覆盖证（变异测试，变异体不入库）：把 `lw_container_body` 强制为“总是
  容器 glue”后重编，`h7`/`h8` 的 LIR seam 从 reject 变 accept —— 对拍夹具
  确实能抓住该谓词的漂移。

### 5.3 S3 FR-01：`Lower::lw_one_stmt` 按语句种类拆分

- 红：`324a26e9`（fn_size 增 `lw_one_stmt` ≤500 与 `lw_stmt_*` ≤500；
  baseline `629bec09` 上 `lw_one_stmt ... 1016 lines (cap 500)`，exit 1）。
- 实现：`f719d382`。`lw_one_stmt` **1016 → 67 行**；19 个 TStmt kind 按语句
  种类拆为 17 个 `lw_stmt_*` slice（最长 `lw_stmt_decl` 291 行，全部 ≤500）；
  `TS_EMPTY` 与 `TS_BLOCK` 留在分派体内。切片体是原 case 体，仅把
  `switch` 的 fall-through 改成函数返回；块/循环/清理顺序未动。
- 等价判据：同 5.1 的 1,254 语料 `diff -r` 空；82 模块入口 0 differences；
  自举源码 `--ir=on` 与 `CT_LIR=0` 的 C 树 `diff -r` 空
  （`bodies printed=101`）；seed 两轮；`check-all: OK (9 hard gates green)`。

### 5.4 `parse_primary` / `Module::build_main` 评估（本轮不拆）

`tools/fn_size.py` 继续报告（不入强制）：

| 函数 | 行数 | 结构 | 建议切片（按职责） | 本轮决定 |
| --- | --- | --- | --- | --- |
| `parse_primary` | 1530 | 字面量/`$`/`_Generic`/`offsetof`/`va_arg` 约 250 行；`T_ID` 块约 1,230 行（调用、限定名、构造、变量引用） | 字面量读取器；调用/实参；限定路径解析；构造/类型宿主；变量引用 | **延后**。`T_ID` 块共享 `id_line`/`id_col`/`args`/`rtype` 状态，诊断顺序与节点编号强耦合；每个分支需独立红夹具，回归面大于 S1/S3 |
| `Module::build_main` | 1302 | 选项/输入 ~290、单元解析 ~120、检查/dirty/emit ~730、cc 调用 ~160 | `bm_options` / `bm_build` / `bm_emit` / `bm_cc` | **延后**。驱动层的选项优先级与退出码只有部分被模块夹具覆盖，逐字节/对拍 oracle 对 CLI 选项组合不够强；宜先补驱动夹具 |

两者都留在 fn_size 的报告段，下一片按 issue §2“按回归风险排序”推进。
`parse_postfix` 已按 issue 要求单独成片（S1），S3 是第二个低风险切片；
`parse_primary` 与 `build_main` 不在本轮 12h 窗口内硬拆，以免在完整可编译的
片之外引入未验证的驱动/语法回归。

### 5.5 边界与未覆盖

- 未改用户 ABI、命名或诊断文本；版本仍 `1.2.4`；未 push、未 tag。
- FR-02 的修复只把 LIR seam 与 AST seam 对齐（同一输入同一诊断），没有新增
  诊断文本；变的是“此前 LIR 单独放过的形状现在按 AST 的既有拒绝处理”。
- 逐字节证据覆盖编译模式 1,254 个 `.ct` 与 82 个模块入口；模块的
  `build --emit-c` 产物树与退出码都比对，但 CLI 选项组合不在逐字节证据内
  （见 5.4 的 build_main 延后理由）。

## 6 REV 复核与关闭（2026-12-03，EDITOR/REQ 落账）

- 复核报告：[2026-12-03-sh127-rev.md](../../docs/reviews/2026-12-03-sh127-rev.md)（REV 只读，
  HEAD `1702d54e`，基线 `815b586f`）。
- 结论：**`REV: 通过`**。A1–A8 逐条通过：`parse_postfix` 136 行（≤400）；`lw_one_stmt` 67 行、
  17 个 `lw_stmt_*` 最长 291 行（≤500）；1,254 语料 + 82 模块入口 + 自举树 `0 differences`；
  8 件镜像对拍中 2 件在基线红、HEAD 绿，变异回红；`check-all: OK (9 hard gates green)`、
  `check-ast` 1,820 passed / 0 failed / 6 skipped、seed 两轮逐字节、goldens 25/25、
  warnings 633/0、`g1`/`g6`/`g8` 绿。
- 红证：`68928db2`（fn_size 棘轮）、`b3b610ac`（镜像对拍）、`324a26e9`（`lw_one_stmt` ≤500）；
  实现 `c9164d9b` / `629bec09` / `f719d382`；父子关系与 `baseline` 由 REV 独立核验。
- **剩余边界（如实登记，不阻断本条）**：① `parse_primary`（1,530 行）与 `Module::build_main`
  （1,302 行）只评估、未拆；② `parse_postfix` 的 `?`/`?.`/`?[` 与 `++`/`--` 两段仍在分派体内，
  issue“五个形态各成函数”的表述偏强（实际 4 个外部 `pf_*` 形态）；③ 镜像探针的
  `frontend::sym::` 右边界永不命中、`abi_param_row` 未入 `FUNCS` 冻结表（报告 O1/O2）；
  ④ CLI 选项组合没有独立逐字节 oracle，证据口径为语料 + 模块入口 + 自举树 + seed 两轮。
- 状态变更：`open` → `verified`（依据上述独立复核；DEV 处置段保留为历史记录）。
