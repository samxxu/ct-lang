# battle/sh192-vptr-reserved 判决（EDITOR）

| 项 | 值 |
| --- | --- |
| 日期 | 2026-12-28 |
| 基线 HEAD | `ac60af198` |
| 触发 | B-5（用户显式 `battle: sh192-vptr-reserved`） |
| 席位 | proposer=DEV；opposition=REV；evidence=VERIFY；judge=EDITOR |
| 方案 A（全量改 `__*_vptr` → `ct_<low>_vptr`） | **成立（有条件）**：路线采 A；J-1…J-3 成立，J-4 以**新 accepted D + 另排窗口**为硬前置；本轮零实施 |
| 方案 B（保留当前名 + 登记） | **不采为最终处置**；在新 D 签收前，现状（零代码、SH-192 保持 open/P3）继续作为过渡登记态 |
| 方案 C（只改部分路径/拆未来） | **不采**：声明、初始化与派发必须同批改；部分路径会产生新旧双拼写与硬编译错，且当前违规数不降 |
| 本轮处置 | 路线判 **A（有条件）**；本庭不改源码/seed/测试/规范；由 REQ 起草新 accepted D（当前下一可用号 **D-115**），EDITOR 签收 + USER 联签后另排实施窗口 |
| 新 accepted D | **需要**（不是本判决本身）：REQ 起草 → EDITOR 签收 → USER 联签 |
| 生效范围 | 仅 `battle/sh192-vptr-reserved` 的 J-1…J-4 判决、SH-192 的 `__*_vptr` 命名族处置与后续 D 的前置条件；范围外不得引用 |
| 本席写入 | 仅 `battle/sh192-vptr-reserved/verdict.md`；未改源码、卡、主规范、claim/counter/verify |

判决: **A（有条件/路线）**——路线采 A，本轮零实施；新 accepted D 未签收前保持 B 式登记，不做半吊子改名。

> 本文件是 battle 裁判结论，**不是**新的 accepted 决策本身，也不修改 D-055、D-064、D-111、
> D-112、D-113、D-114 或任何 accepted 决策。按主规范 §7.8 T6，本判决由 REQ 落盘为新的
> accepted D（建议 D-115，号由 REQ 排）；在该 D 由 EDITOR 签收、USER 联签之前，不得据本判决
> 改 `selfhost/**`、`bootstrap/**`、`test/**`、`docs/**`、seed 或卡面验收。规范 §7.9 的判决
> 结论为：**路线 A 在下列条件下成立；B 不采为最终处置；C 不采**。

立案条件满足：`question.md` 含 J-1…J-4 逐条判据、proposer/opposition/judge 与禁止触碰路径；
`claim.md`/`counter.md` 均含 E1–E5；`verify.json` 含环境、命令与原始输出。本席按 §7.7 复核
证据成立性，按 §7.9 对每条判据做二元判定。

## 0 事实基线（本席独立重跑后采纳）

| 计量（HEAD `ac60af198`） | 本席实测 / 证据席复核 |
| --- | --- |
| seed `__*_vptr` 不同名 | **181** |
| seed `__*_vptr` 出现 | **7,495**（96 个 `.c/.h`，共 258 seed 文件） |
| 名字形状 | 181/181 匹配 `^__[A-Za-z0-9]+(_[A-Za-z0-9]+)*_vptr$`；160 个含 `ops`，21 个不含（如 `__grammar_exprstatictype_vptr`），仍同族 |
| 词法级 `__` 标识符 | 8,547 次 / 182 个不同名；`__*_vptr` 占 7,495 次（87.7%），其余为 `__attribute__` 1,052 次（token；原文 1,157 = 1,150 `.c` + 7 `.h`） |
| 唯一被跟踪 `.abi.h` | `test/modules/p39_lib/lib.expected.abi.h`，**vptr 命中 0** |
| 发射器格式串 | **5 文件 / 12 行**（`DeclWriter`×2、`EmitWriters.h`×4、`Init`×2、`LirPrint`×2、`LowerTypes`×2） |
| 发射器源码对成员名的可执行引用 | 0；其余 8 处为注释 |
| 已存在的 `ct_*_vptr` | 3 个普通函数符号、10 次（`ct_emit_Init_emit_InitOps_type_has_vptr`、`ct_lir_LowerSession_lw_decl_array_vptr`、`ct_lir_LowerSession_lw_decl_ptr_vptr`）；**不是**结构体成员 |
| test 侧 `__*_vptr` | 102 文件 / 362 次（任一类型）；其中 `.c/.h` 93 文件、`*.expected.*` 65 文件 |
| spec 侧 | `docs/language-spec.md` 26 行具体名（含 `__<trait>_vptr` 占位形态为 33 行）、`docs/language-spec.en.md` 28 行 |
| 真实保留名残留 | 本轮 A 后仍有 `__attribute__` 约 1,052 token、文件作用域 `_ct_init`/`_ct_cl_*`；`__ct_` 词首 26 次仍全在字符串字面量（D-113） |

- 证据：claim E1-a/E1-b/E2、counter E1/E2、`verify.json` J-1…J-4；本席重跑了 E1 与 ABI 扫描，数值一致。
- 事实与 ABI 边界两边一致：vptr 是生成 C struct 的**内部成员名**，不是链接符号、不进导出面；
  改名不移动字段、不改类型/顺序/`sizeof`/对齐。`verify` 的 `-g` 探针显示成员名进入调试信息（单 TU
  20 个），这是可观测产物但不是 ABI/门禁契约。
- C99 §7.1.3 的不合规成立（以 `__` 开头任何用途保留）；`cc -std=c99`/`-Wpedantic` 当前不报错，
  `-Wreserved-identifier` 在单 TU 报 11 条警告——是“未观测到失败”，不是“合规”。

## 1 判据 × 方案（J-1…J-4 二元判定）

| 判据 | A | B | C | 判定依据 |
| --- | --- | --- | --- | --- |
| J-1 分布/ABI/C99 可复现 | **成立** | 成立（同一事实） | 不成立（无消除） | 181/7,495/96；ABI 0；C99 保留；`verify` J-1；本席重跑 |
| J-2 目标拼写与全量改名可行性、是否改 ABI/契约 | **成立（有条件）**：`ct_<low>_vptr` 非保留、12 处同批切换、ABI 不变；需新 D + 撞车策略 | 成立（不改即无 ABI/契约问题），但不能消除保留名 | 不成立：双拼写会硬错，见 §1.2 | `verify` J-2；D-055；spec；本席撞车分析 |
| J-3 成本/回归面与收益 | **成立**：成本已量化、可回退；消除 7,495/8,547 个 `__` 标识符中的 vptr 族 | 成立（零成本、零收益），债务冻结 | 不成立：收益 0 且增加并存复杂度 | claim E4；counter E4；`verify` J-3；本席纠正 seed/计数口径 |
| J-4 新 accepted D、owner/窗口、与 VLA/attribute 分离 | **成立（条件改正窗口）**：需新 D、REQ→EDITOR+USER；owner=DEV/REQ；**不得占 01-19～01-23**，另排窗口 | 成立（不需新 D、不占窗口），但只应作为 D 未签收前的登记态 | 不成立：无明确 owner/窗口/触发条件 | D-113/D-114/D-112；master-schedule；§2.4 |

**总体**：A 的实体路线（J-1 事实、J-2 目标与 ABI 边界、J-3 成本收益）成立；J-4 的“新 D +
执行窗口”成立，但 claim §5.2 把窗口写成 01-19～01-23 **不成立**（该窗已被占用，见 §2.4），
故本席把 A 判为**有条件成立**：新 accepted D 与另排窗口是硬前置，本轮不实施。B 的“保留 +
登记”不是最终处置：登记不能把 `__` 保留名变成合规；但在新 D 签收前，现状就是 B，SH-192 保持
open/P3，不得称已消除。C 不采（§1.2）。

### 1.1 J-1：成立——真实分布、非 ABI、C99 冲突

- 181 个名字 / 7,495 次全部是生成 C 的内部 struct 成员（`. __name_vptr` / `->__name_vptr`），
  96/258 个 seed 文件命中；词法级扫描无注释/字符串伪影（`verify` 已用 token 扫描剔除）。
- 目标不是 `__ct_*`：D-113:14 记录词首 `__ct_` C 标识符为 0；本战仅处理 D-113:17 自己登记的
  `__*_vptr` 残留。`__attribute__` 与文件作用域 `_ct_*` 不在本战（§3 边界）。
- 181 名中 160 个以 `ops_vptr` 结尾、21 个不以 `ops` 结尾，但都满足 `__..._vptr` 形状；
  “`__<unit>_<trait>ops_vptr`” 不能覆盖全部 181（question/claim 的表述略窄），不影响本战对象。
- ABI：`.abi.h` 0 命中；生成 C 的 vtable 符号（如 `ct_*_vtable`）在内部对象文件，链接符号名
  不变；成员名不参与调用约定/布局。改名即使改变调试信息，也不改变 ABI/`ABI_HASH`。
- 结论：J-1 成立，且 A/**B/C 共用同一事实**；这也是 A 与 D-113 的 `__ct_*`（0 个标识符）不同
  的根本原因。

### 1.2 J-2：成立（有条件）——可行性与必须遵守的两条契约

**目标拼写与范围。** `ct_<low>_vptr` 是 1:1 映射（181/181 形状通过），不落入 C99 §7.1.3 的
`__`/`_大写` 保留规则；`ct_` 是既有生成符号前缀（`.abi.h` 的 `ct_abi_bridge_` 同族）。
目标名选取本身可接受；`ct_vptr_<low>` 会扩大 diff 且丢掉与 `use` 拼写的对应，不必要。

**可行面。** 只有 5 文件 / 12 个格式串决定输出：
`DeclWriter.type.ct:631,1972`、`EmitWriters.h.ct:5709,5718,5727,5736`、
`Init.type.ct:157,190`、`LirPrint.type.ct:1563,1567`、`LowerTypes.type.ct:1168,1212`。
声明、初始化（含静态指定初始化）、派发三处必须**同批**切换：同结构每个 trait 只有一个 vptr
成员，混用新旧名会直接 `no member named ...` 编译失败。因此 C（只改新路径/部分路径）不成立。
selfhost 源码对成员名的 8 处引用全是注释，无硬编码可执行引用。

**ABI/产物契约。** 改名不改字段布局、`sizeof`、对齐、调用约定、vtable 符号名、派发函数、
wrapper、bridge、导出符号、`--lib` 导出面、`.abi.h/.c`、`ABI_VERSION/ABI_HASH`，也不改
`--emit-c` 产物集或 runtime。`test/modules/p39_lib/lib.expected.abi.h` 不改。

**必须由新 D 解决的两点。**

1. **规范/决策漂移**：`docs/language-spec.md` 实际示例（422、454–459、477、489、502–503 等，
   26 行具体名 / 含占位为 33 行；en 28 行）、命名表（`:2286` 等）把旧拼写写成发射契约；
   `docs/decisions/D-035.md:337`、`D-055.md:94,200,357`、`D-113.md:17` 也含旧拼写文字。
   实现与 spec 目前一致，A 后必须**同批**由 REQ 改 spec，否则形成实现—规范漂移。按
   D-113:18-21、D-113:28 及 §7.12.1 A-1…A-3：不能被本判决直接改 accepted 决策；D-055 的
   “vtable/`_vptr` 不得进 `.abi.h`”规范结论不变，新 D 应把禁入拼写**扩展到 `ct_<low>_vptr`**；
   D-035/D-055/D-113 若需记账，只允许追加注记（`superseded-by`/指向 D-115），不得改写其结论四段。
2. **生成名与用户字段撞车**：Ct 语言只硬保留 `__ct_`（`ParseSupport.h.ct:1014`）；对 `__`/`_大写`
   名只发警告（`:1016-1025`）；`ct_` 前缀**不是** Ct 保留前缀。因此用户 struct 字段
   `ct_<low>_vptr` 是合法 Ct 声明、且无警告；若与生成的 vptr 成员同名，生成 C 会出现重复成员
   硬编译失败。旧名也容许这种撞车，但旧名有 Ct 警告、新名没有，风险更高。claim §1.2 已诚实
   承认“应带撞车检查/稳定硬错，不能静默”，本席采纳为 **A 实施的硬条件**：新 D 必须指定
   非静默策略（建议在类型检查阶段给稳定硬诊断，或在确认不可行时定义其他非保留目标）并附负例；
   当前证据席明确“user-field collision 未测”，实施窗口必须补测。
   （目标名与既有 3 个 `ct_*_vptr` **函数**符号不同 C 命名空间，不能撞；但它们会被朴素
   `grep ct_*_vptr` 误计，验收口径见 §4。）

**结论**：J-2 的“全量改名/不改 ABI”成立；但只有同时满足“新 accepted D + spec 同批 +
撞车策略”，A 才能落地。否则保持登记，不实施。

### 1.3 J-3：成立——成本已知、收益明确且不宣称关闭 SH-192

| 面 | 规模（本席按证据口径） | 说明 |
| --- | --- | --- |
| 发射器 | 5 文件 / 12 格式串；另有注释引用 | 改名本身；若加撞车检查，可能增加类型检查/发射源代码行 |
| seed | **96/258** 文件实际含名；生成时 258 全量重跑，预期仅 96 个内容变化 + `MANIFEST.sha256` 重签 | 两段自举：旧 seed 编出新编译器，再 `CT_BOOTSTRAP_CT=<新编译器> bash selfhost/gen-seed.sh` 重签最终 seed |
| 测试 | 102 文件 / 362 次（任一类型）；93 个 `.c/.h`；65 个 `*.expected.*` | 另 5 个按名脚本 + `test/modules/p39_lib/baseline.sha`；goldens 重生成 |
| 按名脚本 | `test/ast/p64_const_vtable.sh:60`、`sh183_cache_key_a0.sh:32`、`test/probes/j5_leaf_overhead.sh:74`、`test/ast/c2p_limits.sh:904`（动态）、`test/ast/l29b2_methods.sh:66`（反向） | 不同步即红 |
| 文档 | spec 中 26 / 英 28 行；spec 占位形态合计 33；D-035/D-055/D-113 注记 | 由 REQ 随新 D 同批；本庭禁改 `docs/**` |
| 度量 | `p88_metrics` 发射 C 行数预期不变（只换标识符）；若加撞车检查改变了 `selfhost/**` 源行数，**`lang73-census.tsv` 需重钉** | 不能假设“只改文本所以 census 一定不变” |
| 门禁 | `check-seed` 两轮逐字节、`check-all`（19 hard gates）、`p88_metrics`、`p192_fwddecl`、`p192_ct_ror`、`p192_no_dup_attr`、goldens、`abi_adapter`、`p39_lib` r8 | 缺一不可 |

- **收益**：生成 seed 中 `__*_vptr` 从 181 名 / 7,495 次降到 0；即 8,547 个 `__` 标识符中的
  7,495 个。此后每次生成不再复制这一族；A 只消 vptr，**不能**关 SH-192（仍有 `__attribute__`、
  文件作用域 `_ct_*`、VLA 等），也不提升非 GNU 可编译性、不改变 ABI（ABI 收益为 0）。
- **B 的成本/收益**：0 代码/0 seed，但保留全部 181/7,495；且新切片会继续复制该族。B 的
  “无当前失败”是事实，不是合规豁免；P3 决定优先级/时机，不决定“永远不清理”。本席因此不采
  B 为最终处置，但在新 D/窗口未到位前承认 B 的现状是唯一可执行的过渡。
- **回退**：A 是单目的改动，可 revert 5 文件 + 恢复父提交 `bootstrap/`/`MANIFEST` + 恢复测试
  期望/goldens/baseline。注意：若新 accepted D 已签收后要整体回退发射名，按 §7.12.1 还需新的
  取代记录，不能只 revert 代码；此代价应在 D 中写明。
- **C 的收益**：0（当前 181/7,495 不减少），并新增旧/新成员名双轨维护；不采。

### 1.4 J-4：新 accepted D、owner、窗口与边界

**需要新 accepted D：是。** 依据链：D-113:18-21（发射名契约漂移需 REQ 起草新 accepted D，
EDITOR+USER 签收，不得直接改 accepted 决策/spec）；D-113:28（与 `__*_vptr` 同批改则范围重开，
本战即该范围）；spec 示例与 `--emit-c` 文档是语言可见契约；D-055/D-035 的文字含旧拼写。
D-112/D-114/D-111 的先例也表明：触及发射契约或验收口径须先有 accepted D。

- **编号**：当前 next 可用为 **D-115**（现有至 D-114）；若并行占用由 REQ 顺延。
- **签收**：**REQ 起草 → EDITOR 签收 → USER 联签**。USER 联签沿用 D-113 对命名漂移的口径
  （spec/D-064 签收层含 USER；此处虽只改 vptr 成员，但改的是发射名与规范示例，按同一口径办理）。
  测试改动由 test owner 按 §7.12/T6 复核；battle 判决本身只需 EDITOR 签收。
- **新 D 必须写清**：目标拼写 `ct_<low>_vptr`、1:1 范围、12 个发射点、ABI/运行时/产物集不变、
  撞车策略与负例、spec 同批、seed/golden/测试回归清单、回退、owner/窗口、SH-192 保持 open、
  不解决属性/VLA/非 GNU、以及重开条件。
- **owner**：实施 owner=DEV（发射器/seed/测试/goldens）；D 与 spec owner=REQ（D 签收
  EDITOR+USER）；测试脚本复核=test owner；SH-192 卡面注记由 SH-192 owner（DEV）落盘。
- **窗口（关键现实）**：SH-192 卡 `:9` 的 01-19～01-23 已按 D-64 排期；`master-schedule.md:135`
  该窗已安排 **SH-209 与 SH-192 其余随批项**，D-112（前置声明实施）也占用/已按此窗执行；
  D-113:22 仅自己的零代码处置不占窗。因此 **A 不得使用 01-19～01-23**；claim §5.2 的窗口建议
  不成立，本席不批准。新 D 签收后由 USER/lead 在 master-schedule 另锚执行窗口（不早于该窗、
  不与现有窗冲突；在“下一个 SH-192 清算窗”或单独工具窗中选择）。若新 D 在窗口前拿不到，
  本项不自动获得该窗，保持登记；不得以“窗口快到了”越权插入。
- **本轮**：零源码/seed/测试/spec/卡改动；本席不改 `docs/**`、`selfhost/**`、`test/**`。

**与相邻决定的边界（不混杂）：**

| 决定/事项 | 本判决的关系 |
| --- | --- |
| D-111（VLA 维持，新 ADR） | 不动；A 不改 `lib/core/Str.shim.h` 的 VLA/大小/cap，VLA 条目仍 open |
| D-114（attribute 判 B，非 GNU out-of-scope） | 不动；A 不宏化 `__attribute__`、不处理 constructor/visibility/`__atomic_*`/语句表达式；A 后非 GNU 仍不在范围，不能声称“非 GNU 可编译” |
| D-113（`__ct_*` C′、`_ct_*` 漂移、保留前缀） | 不重开 `__ct_*`；A 只处理 D-113:17 已登记的 `__*_vptr`；`_ct_tmp`/spec 漂移仍另案；D-113 的 C′ 结论保持不变 |
| D-112（前置声明路线 A） | 不动其裁剪逻辑/自包含口径；其窗口 01-19～01-23 不被本战挤占；A 后仍需重跑 `p192_fwddecl` |
| D-055（ABI/vtable 不进 `.abi.h`） | 不删不改结论；`.abi.h` 继续 0 vptr；新 D 将禁入拼写扩展为 `ct_<low>_vptr` |
| D-035（含 `__sink_vptr` 示例） | 只作 accepted 决策文字漂移处理：新 D 追加注记/指向，不改其结论 |
| SH-189 / SH-209 / SH-192 其余项 | 不夹带；A 后 SH-192 仍 open，`verified`/范围口径不变 |

## 2 A 的执行合同（写入新 D；本庭不改源码）

1. **前置**：D-115 accepted 且 EDITOR+USER 签收（REQ 起草）；先 D 后实现。建议先出红证
   （仅改发射器而不同步测试时，`p64_const_vtable.sh` 应按 claim E3 失败），再实施绿证。
2. **目标与范围**：`__<low>_vptr` → `ct_<low>_vptr` 全量 1:1；只改成员拼写；不动 ABI/导出/布局/
   vtable 符号/产物集/运行时；不夹带 `__ct_*`、attribute、VLA、非 GNU。
3. **撞车策略**：新 D 给出非静默策略 + 负例（用户字段 `ct_<low>_vptr` 与生成成员同名不得静默
   产出重复 C 成员）。若不能接受任何语言可见新诊断，则 D 必须另选目标并重新证明非保留；
   不得默认忽略。
4. **同批文件**：5 发射文件 + 注释；`bootstrap/` 两段自举 + `MANIFEST.sha256`；65 个 expected
   /测试期望与 5 个脚本、`p39_lib/baseline.sha`；spec 中英 + D-035/D-055/D-113 追加注记；
   p88/census（如源行数变化）。
5. **验收（修正 claim E3 的计数预期）**：
   - 对实施后 seed 扫 `\b__[A-Za-z0-9_]+_vptr\b` = **0 名 / 0 次**；
   - 对成员名断言：目标成员 **181 名 / 7,495 次**；若对全仓 token 扫
     `\bct_[A-Za-z0-9_]+_vptr\b`，预期是 **184 名 / 7,505 次**（含既有 3 个函数符号/10 次），
     不要拿 181/7,495 去断言全 token 计数；
   - `.abi.h` vptr = 0、`git diff -- '*.abi.h'` 空、`ABI_HASH` 不变（`p39_lib` r8）；
   - `check-seed` 两轮 rc=0、`check-all` 19 gates 绿、`p88_metrics` 行数不变（若加了新发射行则
     按实测重钉）、`p192_fwddecl`/`p192_ct_ror`/`p192_no_dup_attr` 绿、`abi_adapter` 绿
     （建议把禁入模式扩到 `ct_*_vptr`）、goldens/expected 重签、p39 r8 重签；
   - 残余：`__attribute__`、文件作用域 `_ct_*` 仍 >0，SH-192 仍 open；不得宣称 SH-192/
     非 GNU/保留标识符合规完成。
6. **回退**：revert 发射器改名 + 恢复父提交 seed/MANIFEST + 恢复测试/goldens/baseline；
   若已签收 D，按 §7.12.1 走新的取代记录；不涉及用户项目迁移与 ABI/运行时回滚。

## 3 重开/失效条件

本判决的 A 路线持续有效，直到新 D 落地；出现任一条即须停止、重开或另裁：

1. 新 accepted D（含目标拼写、撞车策略、窗口）未获 EDITOR+USER 签收，或被否决；此时保持
   SH-192 open/P3 的登记态（B 式过渡），不得实施。
2. 01-19～01-23 或任何既有窗口被安排为执行窗（必须另排；若 USER 明确把本项插入并给出新 D，
   则按新指令重裁，仍需先有 D）。
3. 用户/REQ 把“生成 C 无 C99 保留名”升为硬验收，或 CI 增加 `-Wreserved-identifier`/
   `-pedantic-errors`/真实非 GNU 编译器 job，使 vptr 从 P3 登记变成红灯；必须走新的 D/battle。
4. 发现 `__*_vptr` 不只作 struct 成员（文件作用域、导出符号、跨 TU 硬编码约定），或 A 必须
   改 `.abi.h`/导出符号/字段布局/`--emit-c` 产物集/运行时契约；立即停止并另开 accepted D，
   不得沿用本判决。
5. A 目标拼写与用户字段撞车，且新 D 的撞车策略不能接受或无法稳定检测；或外部消费者/脚本
   明确依赖旧 `__*_vptr` 名。
6. 新发射路径产生新的 `__*_vptr`/其他 `__` 成员族，或 D-113 的 `__ct_*`/D-111 VLA/D-114
   attribute 范围被改；需按新范围重算，不能借 A 夹带。
7. D-055 的 `.abi.h` 禁入被突破（导出面出现 vptr/`_vtbl`），或用户指令改变优先级/范围。

## 4 证据与程序复核（不改写他人产物）

- **验证席**：`verify.json` 已按新 schema 给出顶层 environment/evidence/checks；J-1…J-4 的
  命令与输出由本席抽查复现（181/7,495/96、ABI 0、12 发射点、spec 26/28、test 102/362/65）。
  其 `submissions`/`overall` 仍写“claim.md 未落盘”，是扫描时序造成的过期描述；本判决基于磁盘上
  实际存在的 `claim.md` 与 `counter.md`。归档前建议证据席补一条时序注记，不改本判决。
- **claim 修正**：
  1. E1-b 的 `spec_lines=33` 与证据席 `spec.md=26` 是正则口径差（前者含 `__<...>_vptr` 占位
     形态）；本席同时列出 26/33/28，不以任一冒充另一。
  2. E3 预测 A 后 `ct_*_vptr` 为 181/7,495 不准确：未计入既有 3 个 `ct_*_vptr` 函数符号/10 次；
     正确全 token 预期为 184/7,505，成员口径才是 181/7,495（见 §2.5）。
  3. §5.2 把窗口建议为 01-19～01-23 与排期/D-113:22 冲突，本席不采；其余 J-4 要求
     （新 accepted D、REQ/EDITOR/USER、owner）成立。
- **counter 修正/采纳**：
  1. E4 的“重签 258 个 seed 文件”夸大实际 diff：96/258 含名、预期只 96 个内容变化；
     258 个会重跑但不必都改变。
  2. “A 的必要改动全在禁区、故 A 不成立”不成立：禁区是本轮 battle 纪律（本席只写 verdict），
     D-112 先例同样“判路线、窗口实施”；它是否决本轮实施的理由，不是否决路线 A 的实体理由。
  3. “D-055/D-113 文字失真、必须改 accepted 决策”不完全成立：D-055 的规范结论继续有效，
     新 D 扩展禁入拼写即可；D-113 是带日期的记录，只可追加注记/由新 D 指向，不得原地改写。
  4. counter 的“B 零成本、P3、窗口被占”事实成立，本席采纳为**时机/窗口约束**，但不采永久保留。
  5. counter 的 B 失效条件（非 GNU 失败、合规升级、ABI 面出现 vptr、新命名 D、分布证伪、
     窗口授权）作为本判决重开条件的主要来源，已并入 §3。
- **未测面（不默绿）**：全量改名、用户撞车探针、两段自举、check-seed/check-all、goldens、
  `check-goldens-ast`、p88/census、p39 r8、完整 `-g` diff 均未执行；GCC 本机未测（仅 Apple clang）。
  这些必须在 A 实施窗口由 DEV 完成并出红/绿证；不影响本庭对路线与前置条件的判定。
- **本席独立命令摘要**：`git rev-parse`；`grep` 计数 seed 181/7,495/96、ABI 0、发射器 12、
  spec 26/28、test 102/362/65、既有 `ct_*_vptr` 3/10；`grep` 确认 selfhost 8 处引用均为注释；
  `grep` 确认 Ct 只硬保留 `__ct_`、无 `ct_` 保留前缀；核对 `master-schedule.md:135` 与 D-112/D-113。

## 5 生效范围

**生效**：仅本战 J-1…J-4 的二元判定、SH-192 的 `__*_vptr` 命名族处置路线、A 实施前必须满足
的新 accepted D 与窗口/签收/回归条件，以及 §3 重开条件。

**不生效**：不改 `__ct_*`、attribute、VLA、非 GNU、CT_ROR、前置声明、ABI、seed、`--emit-c`
产物集、runtime、`.abi.h` 或任何 accepted 决策；不授权任何源码/测试/规范修改。不得据本判决
宣称 SH-192 已关闭、C99 已合规或非 GNU 已支持。B 的登记态持续到新 D 签收；该期间零代码。

**结论**：路线 A（全量 `ct_<low>_vptr`）在“新 accepted D、撞车策略、spec 同批、另排窗口”
条件下成立；B 不采为最终处置（仅过渡登记）；C 不采。当前不实施。
