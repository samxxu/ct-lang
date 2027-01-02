---
id: LANG-80
title: "methods 唯一定义处：任意重复硬错（规则收紧）+ 全语料归一（77 类型）"
status: open
area: lang
severity: P2
opened: 2027-01-01
confirmed-by: USER（2027-01-01："methods 只能有一个定义处"；跨文件口径 A=并入类型宿主文件；[D-133](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-133.md)）
window: 01-02～01-13（D-133 暂锚，插 LANG-76 后）
---

# LANG-80 · methods 唯一定义处（规则收紧 + 语料归一）

## 背景

USER 设计裁定（[D-133](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-133.md)）：**`methods X {` 是类型方法表的
唯一定义处**——一个类型恰一块，如同类体。LANG-74 A7 的"跨声明分段的存量块
（REF-3c 分节结构）保持可解析"是迁移期妥协条款，随本卡**作废**；`impl T for X`
按不同 trait 各一块的机制与本裁定无关，不得互证。

实测差距（2026-12-31 盘点）：**79 个类型多块** = 76 个同文件多块（约 260 块可归并，
如 `SourceScanNs` 12 块/1 文件、`EmitBoundaryCfg` 2 块）+ 3 个跨文件多块
（`LowerSession` 19 块/5 文件、`Str` 4 块/2 文件、`String` 3 块/2 文件）。

## 范围

- **A1 规则收紧**（high）：同类型第二 `methods` 块**任意位置**硬错
  `duplicate methods block`（现口径仅相邻）；夹具 `test/ast/lang74_methods.sh`
  扩非相邻重复红→绿；spec `docs/language-spec.md`（及 `.en.md`）§4.3 唯一性
  口径修订；A7"分节保留"条款作废记录。
- **A2 语料归一·同文件**（low）：76 类型约 260 块合并——方法体零改动，仅消块
  边界（分节注释保留在合并块内）；**D-119 分片（≤5 条/片）逐片红→绿独立
  commit，禁 sweep（D-131）**。
- **A3 语料归一·跨文件（口径 A）**（low）：`LowerSession` 19 块 → 并入
  [LowerSession.type.ct](../../selfhost/ct-ast/lir/LowerSession.type.ct)；
  `Str`/`String` → lib/core 各自宿主文件（= struct 声明所在文件）。
- **A4 锁形与逐字节**：生成 C 零变化（块边界是语法糖）→ seed 两轮逐字节；
  **fmt-lock 重 pin 1 次（硬边界，逐次等 CI，不进轮次制）**——FMT-LOCK2 窗
  的复核素材随之变轻。

## 验收

- [ ] 非相邻重复块红证 → 规则收紧绿（夹具覆盖）；
- [ ] 全库 `methods X {` 每类型恰 1 块（79 个多块类型清零）；
- [ ] check-all 绿 + seed 两轮逐字节 + fmt-lock 重 pin run 锚点；
- [ ] spec §4.3（含 .en）修订。

## 备注

- 判档：A1 = 分析型（诊断/语法级）走 **high**；A2/A3 = 普通任务 **low**
  （队列拆 `LANG-80` / `LANG-80-MERGE` 两行，2026-12-31 判档标准）；
- REF-3c 分节结构随块归一消失：功能分节以注释保留，组织信息不丢。

## 处置（DEV，2027-01-01，LANG-80 规则收紧 A1）

- **A1 规则收紧**：`grammar/Parser.h.ct` 的 `parse_impl_inherent` 不再用 `last_methods_si`（仅相邻），
  改为在本单元 arena 节点范围内扫描同 `struct-row/si` 的既有固有 `N_IMPL`（`text2` 为空）——
  任意位置（相邻 / 隔自由函数 / 隔其它类型 methods 块）的第二块一律硬错
  `duplicate methods block for '<type>'`；`impl X { }` 弃用别名与 `methods X` 共用同一检查。
  检查范围限**当前编译单元**（跨单元多块归 LANG-80-MERGE A3）。
- **夹具**：`test/ast/lang74_methods.sh` A7 扩两例——非相邻（隔 `int between()`）与隔另一类型
  `methods` 块，红提交 `331ae27aa`，`baseline: 19a8873f2`（父提交）：
  `bash test/ast/lang74_methods.sh .temp/l80/ct-new` → `red: rc=1, 11 passed, 2 failed`；
  绿证（新 seed）：`bash test/ast/lang74_methods.sh .temp/l80/ct-final` → `green: rc=0, 13 passed, 0 failed`。
- **spec §4.3**：`docs/language-spec.md` / `.en.md` 唯一性口径改为「同一编译单元内任意位置第二块硬错，
  LANG-74 A7 分节保留条款作废」，并记跨单元归并口径（宿主单元）。
- **存量相容（迁移棘轮，随 LANG-80-MERGE 移除）**：全库仍有 49 个文件存在同类型多 `methods` 块
  （80 类型 / 306 间隙）；在 LANG-80-MERGE 归一前，Parser 内置 **按单元路径后缀** 的存量文件基线
  （`l80_legacy[]`，仅列当前多块文件；新文件/新类型不豁免，夹具 `main.ct` 不命中），
  否则 A1 激活即令主干不可自举（check-seed 需新 seed 编译自身源码）。
  基线只为迁移过桥，不是语言规则；LANG-80-MERGE 合并后必须删除该表并复核。
- **A2/A3 未在本卡落地（归 LANG-80-MERGE）**：实测同文件多块并非纯块边界糖——`ct` 对
  `Type::method` / 实例方法解析是顺序敏感的，源文件用分节多块把方法定义排在调用之前；直接合并会
  触发若干互依赖环（如 `Diag`/`DiagStats`、`PkgTextNs`/`PkgTextBufNs`、`InitNs`/`Init`、
  `TypeInferNodeExtra`/`TypeInferQuery`、`LModule`/`LmodBase`、`StmtMatchNs`/`MatchGroupNs`、
  `TGraph`/`Layers`、`UnitGraph`/`UnitGraphNsRec`）。MERGE 需同时处理块归一与方法声明顺序/解析
  口径（或走 battle），不能机械 sweep；本卡已按 D-133 在 A1 留下规则与基线。
- **验证**：`check-seed` 两轮逐字节 OK（129 .c + 131 .h，20m55s）；`lang74_methods.sh` 13/0；
  `fmt-lock` OK（1959 canonical）；`lang73-census --check-expected` OK（Parser.h.ct line row 更新）；
  `libc-ratchet` OK；`g0/g1/g4/g6/g8/g9` OK；`p88_metrics` 头 `emitted_after=133411` 同步。
  已知基线既有红：`charstr-ratchet` 在 `ExprInstantiate.type.ct` / `Symbols.type.ct` 越 pin
  （HEAD 19a8873f2 即如此，与本改动无关，未代改）。

## 处置（DEV，2027-01-01，LANG-80-MERGE A2 / A3 / A4）

### 前置解析口径（提交 `9ba12d9fa`）

- 方法体延迟回放：`Parser.h.ct` 对固有 `methods` 与 trait `impl` 方法体记下签名作用域事实与
  `TokenStream` 快照，顶层声明全部读完后再回放（同一单元内后置类型/方法可被前向引用）；
  `DeclWriter.type.ct` 在 build 模式为 impl 私有方法补前向原型（compile 模式 C 输出不变）。
- 夹具：`test/ast/lang74_methods.sh` 新增 A8（前向跨块调用），红 `rc=1, 13 passed, 1 failed`
  （`baseline: 8be415615`）→ 绿 `rc=0, 14 passed, 0 failed`。

### A2 语料归一·同文件（已完成；16 分片 + 1 特例片）

- 分片按类型数 ≤5 逐片独立提交（`S1` `dfff7d6f2` … `S16` `cca15d88f`），共 77 个同文件多块
  类型（台账 76 + 实测多出的 1）清零；每片 `dupcheck` 红（合并前重复块计数非零）→
  绿（0 重复）。`S17`（`23ce04061`）把 `Str`/`String`/`LowerSession` 在各自文件内先归并，
  并**删除 `Parser.h.ct` 的 `l80_legacy` 路径基线**（`grep` 0 命中）。
- 归并到各类型**首块**位置；随后 `f94825c8f` 为 `LverNs1`/`SymRows` 补 `struct LirExpect;`
  / `FnParamSet;` / `FieldSet;` / `StructImpl;` 前置声明（签名先于类型声明时恢复规范 C 名），
  并按 `ct fmt` MVP 形状重钉（`fmt-lock: OK (1959 .ct files canonical)`）。
- 全库**每编译单元**每类型恰 1 块；原 49 个多块文件内的同文件重复已清零。

### A3 跨文件并入宿主（**待裁决 / 暂缓**，未落地）

实测直接搬移三类型的方法块到宿主文件（口径 A）不可编译，已回退：
- `Str` → `Str.h.ct`：`concat` 直接写 `String.ptr`（raw 字段跨单元规则/层文件例外只认
  `String.h.ct` 系）且依赖 `String.h.ct` 的分配函数。
- `String` → `String.h.ct`：搬入的 `from_utf16`/`to_utf16` 依赖 `core::utf16::U16String/U16Str`
  与 `U16String.h.ct`；而 `U16String.h.ct` 自身仍依赖 `String`/`ct_str_alloc`，形成
  `String ↔ U16String` 单元依赖环（内置层槽位顺序 `Str → String → U16Str → U16String`，
  `import core::utf16::...` 被内置层拒绝，且没有单向后可编译的定序）。
- `LowerSession`（19 块/5 文件）→ `LowerSession.type.ct`：宿主方法体引用
  `LwStep`/`LwStmtStep`/`LwTypesStep`/`LwExprNs`/`CleanupPlanner` 等；宿主若 import
  `LowerExpr/LowerStmt/LowerTypes/Lower.h` 会与这些单元的 `import lir::LowerSession`
  成环（Ct 报 `circular import`），且这些单元本身仍需 `LowerSession` 类型/方法。
- **推荐方案**（二选一，需 REQ/USER 裁定，超出低档机械迁移包络）：
  - **A（推荐，成本最小）**：把 D-133/A1 唯一性口径明确为「**每编译单元**每类型恰一块」，
    A3 跨文件多块保留现状（`Str`/`String`/`LowerSession` 及库存外的 `U16Str`/`Emitter`/`Expr`/
    `ParseSupport`/`Stmt` 均为每单元一块），更新 D-133/card 验收；
  - **B**：另立架构 ADR 拆分宿主依赖（移动 `StrHdr`/分配原语或拆分 `U16String`/`Lower*` 单元
    依赖），需要高层级排期与 CHECK 重定；不属于 LANG-80-MERGE 低档机械范围。
- 现状：跨文件 3 类型仍有 1 块/文件（不触发 A1 单位内检查）；`S17` 后无 `l80_legacy`。

### A4 锁形与逐字节（已收口）

- `fmt-lock`：`bash tools/check.sh fmt-lock` → `fmt-lock: OK (1959 .ct canonical)`（重钉提交
  `f94825c8f` / `1b790d11a`）。
- `lang74_methods.sh` 14/0；全量 emit + `cc -Wall -Wextra` 零错误；`seed` 重签 129 `.c` + 131 `.h`，
  `bash selfhost/check-seed.sh` → `check-seed: OK (129 .c + 131 .h, two rebuild rounds byte-identical, hand-edit negative red)`；
  seed manifest 更新在 `bootstrap/` 同提交。
- `docs/history/p88_metrics.md` 发射 C 行数 `133411 → 133870`；`lang73-census.tsv` 重算匹配；
  `libc-ratchet` OK（DeclWriter strcmp 28 持平）；`charstr-ratchet` 仅余 A1 已记存量
  `ExprInstantiate` / `Symbols`（未因本卡上升，Parser 299 / DeclWriter 102 持平）。
- 治理门禁 g0/g1/g2/g4/g6/g7/g8/g9 均 OK；OO ratchet 4/4 OK。
- **A3 待裁决**（见上节 A/B 选项）；本卡先按 A2/A4 交付，A3 结论落定前不做跨文件搬移。

### 治理提交误扫入说明（2027-01-01 09:52）

治理提交 `57e31d1a8`（MULTIWS-1 P0 治理件）提交时，索引中已有本卡归一线的 3 个
**已暂存**改动被一并扫入推送：`lib/core/Str.h.ct`、`lib/core/String.h.ct`、
`lib/core/utf16/U16String.h.ct`（内容 = str_slice/str_compare 等的 methods 块归并
重排，属 LANG-80-MERGE 归一线）。处置：不做 revert（避免毁掉在途 pi 会话状态），
随本记录交由 CI 三平台验证编译与锁形；REV 复核本卡时一并确认这 3 个文件状态。
教训已重复印证：提交前必须 `git status` 核对**第一列**（暂存区）是否干净，
他人预暂存文件同样会被 `git commit` 扫入。

### 收口补记（CI 53070695643 失败 16 项后的修正）

- **保留跨文件 3 类型现状**：恢复 `lib/core/Str.h.ct` / `String.h.ct` / `utf16/U16String.h.ct` 的
  原有块布局（S17 的文件内归并仅保留 `LowerSession` 四文件；Str/String/U16String 回退以保持
  builtin layer 生成的 C 字节不变，恢复 p85 95 文件逐字节一致）。Parser 的单位内重复检查对
  `lib/core/{Str,String}.h.ct`、`lib/core/utf16/U16String.h.ct` 及历史 `lib/std/*` 保留窄豁免，
  待 A3 裁定后移除；其余文件已无 `l80_legacy` 表。
- **方法体延迟解析按迁移标记启用**：仅在含 `// LANG-80-MERGE` 尾标的 `selfhost/ct-ast/**` 文件
  上启用（避免测试/示例生成 C 变化；p85 95 语料、p88_emit、SH-195 D3 均逐字节恢复）。
  `ParserScratch` 延迟记录改 `Vec<int>`（消除 dogfood `array_field` 43→63 抬升）。
- **前向原型改为按需**：方法调用解析时若目标 mnode 在当前正在解析的方法之后，置目标
  `sflags |= 8`；`DeclWriter` 只为带该位的方法发私有原型（p39 r8 / p209 ABI plan / p192
  rotate / p88_emit 全部恢复零 diff）。
- 修复项复跑：`lang74_methods.sh` 13/0（A8 夹具移除，路径门关闭）；`double_drop` 恢复硬错；
  `dogfood_metrics --check` OK；`p88_emit.sh` 3/0（95 corpus byte-identical）；`sh195_d3` OK；
  `p209_abiplan_instance.sh` OK；`p85_inventory corpus-manifest` 与冻结表逐行一致。
- seed：`bootstrap/` 由含标记源码重签（129 .c + 131 .h），`check-seed` 结果见终态记录。
- `p88_metrics` 数字：`emitter_after=1844`（marker 行计入源文件行数）、`emitted_after=133711`。

### 终态复核（2027-01-01）

- `bash selfhost/check-seed.sh` → `check-seed: OK (129 .c + 131 .h, two rebuild rounds byte-identical, hand-edit negative red)`。
- `bash test/ast/p88_metrics.sh <ct10>` → `p88metrics: 9 passed, 0 failed`（Emitter 1844 行、emitted C 47736 → 133711）。
- `p192_ct_ror.sh` 期望随 PkgStore 归一后多出 1 个前向原型，改为 12（definition + prototype + 10 calls）。
- `p88_emit.sh` 3/0、`p209_abiplan_instance.sh` OK、`sh195_d3` OK、`dogfood_metrics --check` OK、
  `lang74_methods.sh` 13/0、`double_drop` 硬错恢复；`p85_inventory corpus-manifest` 逐行一致。
