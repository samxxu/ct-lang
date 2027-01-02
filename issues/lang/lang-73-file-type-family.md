# LANG-73

| # | LANG-73 |
| --- | --- |
| 标题 | 文件类型家族：`.type.ct` / `.trait.ct`（形态层硬约束内建为编译器硬错） |
| 状态 | **open** |
| 严重度 | P2（特性提案，非缺陷；实施前置 = 四问过审） |
| 窗口 | **急件包 12-18～24 置顶**（USER 2026-12-15 裁定："OO 化一完成就着手，比较急"）：编译器检查实现 + [SH-207](../../issues/selfhost/sh207-types-ledger-reclass.md) 重分类 + OO 门禁子节灰度一包走；**编译器支持面已立 [v1-PH-8 phase 卡](../../docs/phases/v1-PH-8/card.md)（2026-12-16，USER 批准方案 A）——收口即 v1.8.0，目标 12-24 前**；SH-207 重分类已延期 P2（2027-07-06 起）；**迁移批次 02-09～03-06**（2026-12-16 撞车修正：1 月已批准窗 02-08 止腾空后启动，仍先于 SH-195（03-09 起），原"02-23 起"作废；**不占 MINOR，随批交付**）；四问结论全部就绪（Q1 已签、Q3 方向 M0 已裁） |
| 验收说明 | **迁移批次全程不做格式化**（USER 2026-12-15 裁定不变；2026-12-17 [D-34](https://github.com/samxxu/ct-governance/blob/main/docs/planning/task-dispatch-2026-12-13.md)/[D-35](https://github.com/samxxu/ct-governance/blob/main/docs/planning/task-dispatch-2026-12-13.md) 更新口径）：迁移只换扩展名不改布局；`ct fmt` MVP 已于 01-22～28 定形（tools 线），**首次全量锁形在本批收口日 03-06 执行**（源码线独占半窗 + 棘轮基线重 pin + seed 两轮逐字节）——SH-195 03-09 起在锁形基线上重写，无双格式化返工；06-01～06-19 为 M3 后最终复核锁形 |
| 迁移方案 | **D-36 定稿（USER 2026-12-17 裁定三点）**：①导入搜索顺序 `.trait.ct` → `.type.ct` → `.h.ct` → `.m.ct`，**同基名互斥**：`X.h.ct`/`X.type.ct`/`X.trait.ct`/`X.m.ct` **四者同包不得并存**（语义歧义禁则，USER 2026-12-17 追加 `.m.ct`）；改名一律 `git mv` 同 commit 原子改名 + 门禁查同名冲突；②**单实现 trait 内联**（随宿主留 `.type.ct`），多实现 trait 独立 `.trait.ct` 且**一文件一 trait**（USER 2026-12-17 裁定，已入语言规范 §1 类型文件家族节；1a 白名单收紧随段 0 同批落）——分类判定闭合，多实现 trait 按一 trait 一文件拆分；**命名锚定**：`.trait.ct` 基名 = trait 名，`.type.ct` 基名 = 主类型；③增量五步：普查扫描器（12-26～01-02 tools 线，校准段划分）→ 段 0 loader 双扩展名（**前移 12-18～24**，[D-38](https://github.com/samxxu/ct-governance/blob/main/docs/planning/task-dispatch-2026-12-13.md)：源码线实际腾空已核；含 1a 白名单收紧 + FieldRow.trait.ct 示范——全仓唯一真多态 trait，StructDef/StructTmpl 双实现）→ 段 1 叶子 ~13（02-16～20）→ 段 2 中层 ~41（02-23～27）→ 段 3 上层 ~74（03-02～05）→ **03-06 收口**（128 归零 + `.h.ct` 运行时查找**保留不删**（USER 2026-12-17 追加裁定，去留以后再议）+ fmt 锁形 + 棘轮重 pin + seed 两轮逐字节）。详见 [D-36](https://github.com/samxxu/ct-governance/blob/main/docs/planning/task-dispatch-2026-12-13.md)、[D-38](https://github.com/samxxu/ct-governance/blob/main/docs/planning/task-dispatch-2026-12-13.md) |
| 来源 | 外部提案（基线 `34dece6`，2026-12-13）+ 排期线评估核查 |
| Owner | 编译器检查实现 → DEV；M1/M2/M3 → DEV；四问裁决 → ARCH/USER |

> **迁移执行状态（2026-12-20，battle `lang73-remaining-hct` 采 A）**：段 1～3 共迁移 **104/128** 个类型单元为 `.type.ct`；剩余 **24** 个含 callback/ffi 顶层函数的单元按 Q1 保留 `.h.ct`，LANG-73 迁移阶段不宣称“128 归零”收口，剩余归零交接 M1/B6 或后续明确决策。各段验证与清单见 `docs/planning/lang73-segment{1,2,3}-readiness.md`。
>
> **迁出函数的归宿纪律（D-61，2026-12-21 USER 指令）**：trait impl 块中迁出的 `static` 辅助函数**不得降级为自由函数**——一律落为宿主类型固有 impl（`impl X { }`）的 `static` 静态方法（`Type::name` 调用，spec §4.3 口径）。Checker 复核逐条核对此项。

## 提案摘要（原文见外部提案，此处仅存要点）

新增两种单元文件类型，把 REF-3b/3c 的形态约束从脚本门禁升格为编译器硬错：
`.type.ct` 禁自由函数零豁免；`.trait.ct` 只含 trait 声明，import 白名单按"依赖数据（row/value/trait）放行、依赖行为（host/session）硬错"判定，机制复用 `selfhost/types.tsv`（kind ∈ value|session|host|row，已实查确认）。`.h.ct` 归零后 `free_fn_check.py` 退役。opt-in 严格化，不改用户语法 / C ABI / 诊断；方法体 C 味明确划归 SH-194（libc 棘轮）与 SH-195（D2/D3/D4），`ct_*Ns` 瘦身归 OO S4–S7。

## 评估核查修正（排期线，2026-12-13）

- 提案称"118 条 tagged 例外（ffi/entry/callback/test）"——**实测 138 条**：callback 77、ffi 34、entry 25、pure 1、factory 1；**test 类为 0**。M1 前提数字与例外类别口径以本修正为准。
- `.type.ct` / `.trait.ct` 命名全仓 grep 无既有语义占用。

## 待决四问（逐问裁决）

### Q1（实查完成 2026-12-14，**结论：现状不能承载**——分支 B 生效；待 ARCH/EDITOR 签收确认）

我们代 ARCH 完成只读实查（USER 2026-12-14 授权"先推进能做的事"）。代码级证据链：

1. **`.m.ct` 是纯编译期映射层，不发射任何产物**：`build/Module.h.ct:3149-3154`
   "A `.m.ct` unit is a compile-time mapping: it is loaded through `import`, never as a
   build input, and it never writes an artefact"；作构建输入直接报错
   "a .m.ct unit produces no output; import it from a .ct unit"；
2. **import 通道存在**：`.h.ct`/`.m.ct` 单元可被 import（Module.h.ct:604-614 解析规则、
   :685 `map_unit_cross` 测试钉住 `.h.ct` importing `.m.ct`）——但 import 到手的只有
   **映射条目**，不是符号；
3. **映射条目指向"已存在"的实现**：`test/ast/303_map_binding` 的 `ops.m.ct` 只含
   `map binding`（自述 "This unit emits nothing"），被引用的 `node_to_num` 住在普通单元
   `shapes.h.ct`；`test/ast/154_into_shim` 的 `map trait` 条目映射到 `ops.shim.c` 里
   **已存在的 C 符号**（`ct_slot_bump`）——C 侧实现不在 `.m.ct`；
4. **解析器对 map 单元短路正常函数定义**：Parser.h.ct:1852/1888 `unit_is_map` 早退两条
   定义路径；:961 map 单元声明必须 `pub`；:718（Module.h.ct）`.m.ct` 豁免 strict C
   boundary——它被定位为 C 互操作粘合层，不是代码容器；
5. 与既有注记一致：[i2-implementation-notes](https://github.com/samxxu/ct-governance/blob/main/docs/design/i2-implementation-notes.md)
   L15/L19（`.m.ct` 静态 map trait 不识别）。

**结论**：M1 拟搬入的 111 条 callback/ffi 函数**定义**在现状语义下搬入 `.m.ct` 即不可
引用、也不发射。**分支 B 生效**：M1 重新定界为编译器特性（给 `.m.ct` 增"可定义、可发射、
可引用"语义），与 LANG-73 编译器检查实现**同窗**（B6 邻接，06 月）；提案"M1 工作量小、
可提前任意窗"作废。唯一可复用面：34 条纯 ffi 标签的声明可评估改走既有 shim-map 机制
（随 M1 设计一并评估，不单独承诺）。

**待办**：ARCH/EDITOR 签收本结论后，M1 定窗并入 B6 邻接段；签收前 M1 维持阻塞。

### Q2（已决，USER 2026-12-13）：pure / factory 与"零豁免"的冲突

实查：真例外仅 1 个——`grammar/Parser.h.ct:4694` `pat_arg_room`（3 行边界谓词，`ct-free: pure`）；
`grammar/Expr.h.ct:7947` 的 `ct-free: factory` 打在孤立注释上，函数本体已不存在（孤儿标签）。

**结论**：`.type.ct` 维持**零豁免、不开豁免清单**。动作 = `pat_arg_room` 改静态方法（放 `Parser` 既有 impl 或命名空间 struct）+ 删除孤儿 factory 标签，随 M1 段顺手完成。例外清单以实查为准修正提案"118 条"口径。

### Q3（已决，USER 2026-12-13）：types.tsv 不进编译器，M2 收口日退役

- 编译器**内部推断** kind（单遍编译内从类型声明判 value/session/host/row），`.trait.ct` 白名单检查查推断结果，**从出生起不读 TSV**——消除"编译器依赖生成物"的自举循环；
- 新增一道对账门禁：diff"编译器推断 vs types.tsv"，防两套口径漂移；
- **硬前置（2026-12-14 评审 DG-02，[SH-207](../selfhost/sh207-types-ledger-reclass.md)）**：types.tsv 现对账率仅 67.4%（37 个 row 带方法、14 个 value/session 超限）——对账门禁上线前必须完成重分类，并钉定零字段 `*Ns` 类型的 kind 归类规则（host vs 新增 `ns`，归 ARCH 裁）；
- types.tsv 保留至 **M2 完成（`.h.ct` 归零）**，期间仍是 `type_level_check` 的过渡账本；M2 验收含**删除 types.tsv + type_level_check 收缩**（退出条件，ratchet 纪律）；
- type-cap 基线是另一份文件（type-cap-baseline.tsv，D-090），S7 清零节奏不变，本卡不触；
- **每类型一个 `.type.ct` 文件明确不做**（非目标：236 个行为类型拆分 = 碎片化灾难，提案 §3.3 反碎片化原则一致）。

### Q4（已决，USER 2026-12-13）：与 SH-193 的先后

**结论**：M1 开工的硬前置 = **g1 双门禁已绿**（谁清、何时清不限——SH-193 本就"随批清"，不另催）；
LANG-73 各段（M1/M2/M3）验收清单**并入 g1 双门禁**（与 [D-095](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-095.md) §2.4 批次验收规矩同款）。

**根因补充（USER 2026-12-13 查实后指令）**：g1 红不是施工噪声——违规文件与在途 dirty 文件不相交；
假绿根因是 `check-all.sh` 硬门链不含 g1（"10 门绿"不含 g1）。结构性修复已归
[SH-193](../../issues/selfhost/sh193-g1-residual-closeout.md) 验收（check-all 接 g1 + 负例检验）。

### Q2–Q4 原始问题（历史记录）

- Q2：pure/factory 各 1 条既有标签与"零豁免"的冲突归宿（改静态方法或搬迁）；
- Q3：types.tsv 升格为编译器输入后的变更纪律与 seed 两轮逐字节可复现性（含 D-090 type-cap 纪律衔接）；M2 的 P0 前置；
- Q4：与 SH-193 的先后——g1 现状为红（5+1），"每段独立过门禁"的前置是 SH-193 先绿。

## 验收

### 急件包 item 1（REQ 补写 2026-12-16，battle `lang73-compiler-check` 裁定）

**本窗只交付形态层硬错（1a）；`.trait.ct` 的 §3.2 import-kind 白名单、编译器 kind
推断、对账门禁与 SH-207 重分类延期（1b），见下「延期项」。**

1. **文件类型识别**：`.type.ct` / `.trait.ct` 与 `.h.ct` 同族——可被 `import`、可作
   build/check/compile 输入、按 `.h.ct` 发射 `<base>.c` / `<base>.h`（base 去掉完整
   后缀，不是 `<base>.type`）；同 base 不同后缀同时存在时 import 必须报 ambiguous，
   不得静默择一。
2. **`.type.ct`**：impl/trait 块外、带函数体的**函数定义**一律硬错；`pub`/`static`/
   `inline`/`ct-free` 标签全部不豁免、无例外清单。函数**原型**（无函数体）、`extern`
   声明、`map`、`_Static_assert`/`static_assert`、全局变量、const、type alias、
   struct/enum/union、impl（含静态方法）、trait 声明，均保持 `.h.ct` 现状，不新增拒绝。
3. **`.trait.ct`**：顶层**只允许** `[pub] trait` 声明（含默认方法）；`import` 与
   `namespace` 照旧允许；其它顶层声明（struct/enum/union/typedef/type、impl、函数定义/
   原型、const、全局、`extern`、`map`、`_Static_assert`/`static_assert`）一律硬错。
   本包不要求 trait 必须 `pub`。
4. **诊断**：不新增诊断码、不改 `DiagRegistry.h.ct` 与诊断表；复用
   `DiagBanner::sem_error`。固定文本：
   - `.type.ct`：`a .type.ct unit cannot define a function`
   - `.trait.ct`：`a .trait.ct unit may only declare traits`
   位置在声明首 token，路径用当前单元。
5. **边界**：编译器不读 `selfhost/types.tsv`，不实现 kind 推断；本包不检查
   `.trait.ct` 的 import 对象 kind。现有 selfhost `.h.ct` 单元零改名；
   `pat_arg_room` 静态方法化归 M1；不动 `free_fn_check.py` / `type_level_check.py` /
   `types.tsv`。

### 判据（每条可复跑；阈值=退出码与原文）

- **N1** `.type.ct` 负例：普通、`pub`、`static`、`inline`、`static inline`、
  `pub static inline`、带 `ct-free: pure` 标签各至少 1 例；`ct-ast check`（单文件）与
  `ct-ast build`（经 import）两条路径都必须非零退出且 stderr 含
  `error: a .type.ct unit cannot define a function`。
- **N2** `.trait.ct` 负例：struct、enum、union、impl、函数定义、函数原型、const、
  type alias、全局、`extern`、`map`、`_Static_assert` 各至少 1 例；`check` 与 `build`
  两条路径都必须非零退出且 stderr 含 `error: a .trait.ct unit may only declare traits`。
- **N3** import 解析：同目录同 base 同时有 `X.h.ct` 与 `X.type.ct` 时 build 必须非零并报
  ambiguous（不得静默取一个）。
- **P1** `.type.ct` 正例：`test/modules/lang73_type_unit/`，`main.ct` import `lib::lib`
  （`lib/lib.type.ct`）；该单元含 struct、enum、union、impl（实例+静态方法）、trait、
  const、type alias、全局、函数原型、`_Static_assert`；build 退出 0，产物含
  `lib.c`/`lib.h`，可执行输出与 `expected.out` 逐字一致；`ct-ast check
  lib/lib.type.ct` 退出 0。
- **P2** `.trait.ct` 正例：`test/modules/lang73_trait_unit/`，trait 含默认方法并被
  消费者 struct 实现，`names.trait.ct` import 一个非 trait 单元（`base.h.ct`）并把其
  类型用于签名；build 退出 0、输出匹配、产物含 `names.c`/`names.h`。
- **P3** 无回归：`bash tools/check.sh g1`、`bash selfhost/check-all.sh`、
  `bash selfhost/check-seed.sh` 两轮逐字节、`check-goldens-ast`、`check-warnings`
  对 P1/P2 零警告、`bash tools/oo-gates.sh` 全绿；`.h.ct` 含自由函数仍被接受（opt-in）。
- **P4** 零越界：`git diff` 不含 `selfhost/types.tsv`、`free_fn_check.py`、
  `type_level_check.py`、`selfhost/ct-ast/diag/`、`type-cap-baseline.tsv`；
  `selfhost/` 下不出现 `*.type.ct`/`*.trait.ct`，无 `.h.ct` 改名。
- **T7** 先红后绿：测试提交 `0b682fe88`（LANG-73 夹具 + 正例 + check-ast 段）是实现
  提交的父提交；红证 `baseline: f029697c9`，命令
  `bash test/gates/lang73_file_types.sh <ct>` → 22 failure(s)，rc=1。

### 延期项（本窗明确不做，不得悄悄实现；battle 裁定）

- **`.trait.ct` §3.2 import-kind 白名单**（host/session import = hard error）。
- 编译器 kind 推断（value/session/host/row）、`types.tsv` 对账门禁、SH-207 重分类。
- 触发条件（全部满足后另开 T-7 任务，目标不晚于 M3）：① ARCH/EDITOR 签署精确的
  单遍推断规则（至少钉死 `g_*` 是否计入、零字段 `*Ns` 特例、跨单元 impl/`use` trait
  计数、builtin String/Vec/Map、enum/union、import 到单元还是到类型）；② SH-207
  账本 ≥99% 对齐；③ 对账门禁设计定稿。ARCH battle 备忘录给出的候选规则：
  `m=0 → row`；`m>0 且 f=0 且全 static → host`（M0/D-14② `*Ns`）；`f<=5 且 m<=5 →
  value`；`f<=10 且 m<=12 → session`；其余 `host`；builtin（lib/core）一律 value
  且不进对账；import 到 trait → 放行、到类型则按 kind ∈ {value,row} 放行。
- M1/M2/M3 的 `.h.ct` 归零、`free_fn_check` 退役、共享 trait 搬迁、`ct fmt` 锁形、
  `pat_arg_room` 搬迁，均不在本窗。
- 旧验收里「`.h.ct` 归零」一句与 Q1 签收冲突（111 条 callback/ffi 定义留在 `.h.ct`），
  待迁移设计时重写；不属本窗。



## Q1 事实签收（ARCH，2026-12-15）

- 签收 DEV 2026-12-14 实查的 Q1 事实链（`Module.h.ct:3149-3154`「.m.ct 不产出、只 import」、
  `Parser.h.ct:1852/1888` `unit_is_map` 短路函数定义、`test/ast/303_map_binding` 映射条目
  指向既有 C 符号）——**`.m.ct` 现状不能承载函数定义，分支 B 生效**。
- 设计落点：M1 的 111 条 callback/ffi **定义**留在 `.h.ct`（行为 host），`.m.ct` 仅承载
  map 声明；Q3 对账门禁按修正后账本首批灰度。
- 签收：ARCH（2026-12-15，单会话席位）

## 迁移执行记录（2026-12-20）

- 段 1：迁移 11 个类型单元（`ast`/`cli`/`diag`/`lex`/`symbols` 的无顶层函数单元）；`cli/Driver`、`diag/Diag` 按 Q1/battle `lang73-segment1-free-functions` 留 `.h.ct`。提交 `56cd44acc`。
- 段 2：迁移 33 个单元（2a 24 + 2c 9）；剩余 8 个含 callback/ffi 顶层函数单元留 `.h.ct`。提交 `77c7d6024`、`f100d8399`。
- 段 3：迁移 60 个单元；剩余 14 个含顶层函数单元留 `.h.ct`（详见 `docs/planning/lang73-segment3-readiness.md`）。提交 `94e648ba7`。
- 当前 census：**104 migrated / 24 remaining**。battle `lang73-remaining-hct` 采 A：迁移阶段不宣称全部收口，24 个 callback/ffi 单元交接 M1/B6 或后续决策；不得伪造“128 归零”。
- 每段均完成 `check-seed` 两轮逐字节、`check-docs`、`g1` 与 `selfhost/check-all.sh` 16 硬门禁。
- 剩余收口事项：LANG-73 卡面旧“128 归零”验收需按 battle A 重写；`p85_inventory` 函数指针签名漏计已修复（`ParseUnit`/`ParseBoundary`/`Emitter` 三个函数已纳入 free_fn_check 的 tagged 例外）。
