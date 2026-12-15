# LANG-73

| # | LANG-73 |
| --- | --- |
| 标题 | 文件类型家族：`.type.ct` / `.trait.ct`（形态层硬约束内建为编译器硬错） |
| 状态 | **open** |
| 严重度 | P2（特性提案，非缺陷；实施前置 = 四问过审） |
| 窗口 | **急件包 12-18～24 置顶**（USER 2026-12-15 裁定："OO 化一完成就着手，比较急"）：编译器检查实现 + [SH-207](../../issues/selfhost/sh207-types-ledger-reclass.md) 重分类 + OO 门禁子节灰度一包走；**迁移批次**随后于 post-oo P2+P3（02-23 起，先于 SH-195）；四问结论全部就绪（Q1 已签、Q3 方向 M0 已裁） |
| 验收补充 | **迁移批次产出必须已格式化**（USER 2026-12-15 要求）：迁移工具内置规范化通道（缩进/空白/换行机械统一，随换扩展名一次完成）；全量语法感知 `ct fmt` 仍在 [T4](../../docs/decisions/D-089.md) 做最终锁形（SH-195 触碰文件届时复读一遍） |
| 来源 | 外部提案（基线 `34dece6`，2026-12-13）+ 排期线评估核查 |
| Owner | 编译器检查实现 → DEV；M1/M2/M3 → DEV；四问裁决 → ARCH/USER |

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
5. 与既有注记一致：[i2-implementation-notes](../../docs/design/i2-implementation-notes.md)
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


## Q1 事实签收（ARCH，2026-12-15）

- 签收 DEV 2026-12-14 实查的 Q1 事实链（`Module.h.ct:3149-3154`「.m.ct 不产出、只 import」、
  `Parser.h.ct:1852/1888` `unit_is_map` 短路函数定义、`test/ast/303_map_binding` 映射条目
  指向既有 C 符号）——**`.m.ct` 现状不能承载函数定义，分支 B 生效**。
- 设计落点：M1 的 111 条 callback/ffi **定义**留在 `.h.ct`（行为 host），`.m.ct` 仅承载
  map 声明；Q3 对账门禁按修正后账本首批灰度。
- 签收：ARCH（2026-12-15，单会话席位）
