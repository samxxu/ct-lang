# LANG-73

| # | LANG-73 |
| --- | --- |
| 标题 | 文件类型家族：`.type.ct` / `.trait.ct`（形态层硬约束内建为编译器硬错） |
| 状态 | **open** |
| 严重度 | P2（特性提案，非缺陷；实施前置 = 四问过审） |
| 窗口 | 触发式：ARCH 四问过审后，编译器检查实现（2–3 天独立窗）+ M1/M2/M3 按提案 §5；M2 与 B6（S6，06-07～25）同窗避免全单元两轮 churn |
| 来源 | 外部提案（基线 `34dece6`，2026-12-13）+ 排期线评估核查 |
| Owner | 编译器检查实现 → DEV；M1/M2/M3 → DEV；四问裁决 → ARCH/USER |

## 提案摘要（原文见外部提案，此处仅存要点）

新增两种单元文件类型，把 REF-3b/3c 的形态约束从脚本门禁升格为编译器硬错：
`.type.ct` 禁自由函数零豁免；`.trait.ct` 只含 trait 声明，import 白名单按"依赖数据（row/value/trait）放行、依赖行为（host/session）硬错"判定，机制复用 `selfhost/types.tsv`（kind ∈ value|session|host|row，已实查确认）。`.h.ct` 归零后 `free_fn_check.py` 退役。opt-in 严格化，不改用户语法 / C ABI / 诊断；方法体 C 味明确划归 SH-194（libc 棘轮）与 SH-195（D2/D3/D4），`ct_*Ns` 瘦身归 OO S4–S7。

## 评估核查修正（排期线，2026-12-13）

- 提案称"118 条 tagged 例外（ffi/entry/callback/test）"——**实测 138 条**：callback 77、ffi 34、entry 25、pure 1、factory 1；**test 类为 0**。M1 前提数字与例外类别口径以本修正为准。
- `.type.ct` / `.trait.ct` 命名全仓 grep 无既有语义占用。

## 待决四问（逐问裁决）

### Q1（已指派 ARCH，2026-12-13 USER 授权）：`.m.ct` 承载 M1 搬迁的可行性

M1 拟把 callback/ffi 类（111 条）搬入 `.m.ct`。但 `.m.ct` 现为 C shim 映射层而非普通可 import 单元（见 [i2-implementation-notes.md](../../docs/design/i2-implementation-notes.md) L15/L19：`.m.ct` 静态 map trait 不识别）。

**ARCH 任务**：核实解析/发射现状——业务 Ct 单元能否引用 `.m.ct` 内定义的 callback 符号（注册路径是否可达）。

**预置分支**：
- 答"能"→ M1 维持提案口径（搬文件，机械活，可提前任意窗）；
- 答"不能"→ M1 重新定界为编译器特性（给 `.m.ct` 增可引用语义），与编译器检查实现同窗，"工作量小可提前"作废，时间表重排。

### Q2（已决，USER 2026-12-13）：pure / factory 与"零豁免"的冲突

实查：真例外仅 1 个——`grammar/Parser.h.ct:4694` `pat_arg_room`（3 行边界谓词，`ct-free: pure`）；
`grammar/Expr.h.ct:7947` 的 `ct-free: factory` 打在孤立注释上，函数本体已不存在（孤儿标签）。

**结论**：`.type.ct` 维持**零豁免、不开豁免清单**。动作 = `pat_arg_room` 改静态方法（放 `Parser` 既有 impl 或命名空间 struct）+ 删除孤儿 factory 标签，随 M1 段顺手完成。例外清单以实查为准修正提案"118 条"口径。

### Q3（已决，USER 2026-12-13）：types.tsv 不进编译器，M2 收口日退役

- 编译器**内部推断** kind（单遍编译内从类型声明判 value/session/host/row），`.trait.ct` 白名单检查查推断结果，**从出生起不读 TSV**——消除"编译器依赖生成物"的自举循环；
- 新增一道对账门禁：diff"编译器推断 vs types.tsv"，防两套口径漂移；
- types.tsv 保留至 **M2 完成（`.h.ct` 归零）**，期间仍是 `type_level_check` 的过渡账本；M2 验收含**删除 types.tsv + type_level_check 收缩**（退出条件，ratchet 纪律）；
- type-cap 基线是另一份文件（type-cap-baseline.tsv，D-090），S7 清零节奏不变，本卡不触；
- **每类型一个 `.type.ct` 文件明确不做**（非目标：236 个行为类型拆分 = 碎片化灾难，提案 §3.3 反碎片化原则一致）。

### Q4（已决，USER 2026-12-13）：与 SH-193 的先后

**结论**：M1 开工的硬前置 = **g1 双门禁已绿**（谁清、何时清不限——SH-193 本就"随批清"，不另催）；
LANG-73 各段（M1/M2/M3）验收清单**并入 g1 双门禁**（与 [D-095](../../docs/decisions/D-095.md) §2.4 批次验收规矩同款）。

**根因补充（USER 2026-12-13 查实后指令）**：g1 红不是施工噪声——违规文件与在途 dirty 文件不相交；
假绿根因是 `check-all.sh` 硬门链不含 g1（"10 门绿"不含 g1）。结构性修复已归
[SH-193](../../issues/selfhost/sh193-g1-residual-closeout.md) 验收（check-all 接 g1 + 负例检验）。

### Q2–Q4 原始问题（历史记录）

- Q2：pure/factory 各 1 条既有标签与"零豁免"的冲突归宿（改静态方法或搬迁）；
- Q3：types.tsv 升格为编译器输入后的变更纪律与 seed 两轮逐字节可复现性（含 D-090 type-cap 纪律衔接）；M2 的 P0 前置；
- Q4：与 SH-193 的先后——g1 现状为红（5+1），"每段独立过门禁"的前置是 SH-193 先绿。

## 验收

待四问裁决后由 ARCH/REQ 补写（编译器负例 + `.h.ct` 归零 + 门禁退役条件，提案 §6 为底稿）。
