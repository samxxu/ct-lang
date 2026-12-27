# battle/sh192-fwddecl 判决（EDITOR）

| 项 | 值 |
| --- | --- |
| 日期 | 2026-12-27 |
| 基线 HEAD | `e6be5fb23` |
| 触发 | B-5（用户显式 `battle: sh192-fwddecl`） |
| 席位 | proposer=DEV（主张席）；opposition=REV（反对席）；evidence=VERIFY（证据席）；judge=EDITOR |
| 路线 A（按单元引用裁剪） | **成立**（J-1…J-4 中 A 侧成立；实施受窗口与门禁约束） |
| 路线 B（集中 `ct_fwd.h`） | 技术可行，但**不采**：改变 `--emit-c` 产物集与自包含口径，需先有新的 accepted 决策/范围签收 |
| 路线 C（本轮登记不实施） | **不采**：会把路线与卡面 `< 10%` 目标继续留白；窗口已存在，不是取消目标的理由 |
| 本轮处置 | 路线判 **A**；本席不改源码；实施按 D-64 窗口 **01-19～01-23** 由 **DEV** 执行 |
| 生效范围 | 仅 SH-192 的「前置声明膨胀」切片及其卡面登记；范围外不得引用本判决 |
| 本席写入 | 仅 `battle/sh192-fwddecl/verdict.md`；未改源码、卡、主规范、claim、counter、verify |

判决：A（按单元引用裁剪）——A 对 J-1…J-4 成立；本轮不改源码，实施按 SH-192 窗口。

> 本文件是 battle 裁判结论，**不是** D-055 的修订，也不产生新的 accepted 契约。本判决
> **不授权**实施中对 `.abi.h`、`ct_runtime.h/.c`、`--emit-c` 产物集、自包含口径或任何
> accepted 决策的改动；若实施需要这些改动，必须先有新的 accepted D-<n>（或按 §7.12.1
> 的追加注记 + `superseded-by` 形态），不得以本判决或 SH-192 卡单独充当授权。

## 1. 判据 × 证据（逐条二元判定）

| 判据 | A | B | 判定依据（证据席 ID + 本席复核） |
| --- | --- | --- | --- |
| J-1 当前重复前置声明的真实规模与产生位置可复现 | 成立 | 成立 | 见 §1.1；`verify` J1-A-1/A-2/B-1/B-2；本席重跑命令结果一致；卡面基线是旧锚点 |
| J-2 保持单元自足、不破 include 顺序/类型可见性/自举 | **成立**（文本/语法层已验；发射器实现与两轮自举属窗口验收） | 语法层成立，但产物集/自包含口径变更需决策 | 见 §1.2；`verify` J2-A-1/J2-SIM-1/J2-B-1/J2-B-2/J2-SKIP-1；本席独立重跑 A/B 模拟 |
| J-3 达到 `< 10%` 目标、成本/收益 | 成立 | 成立（成本多出新文件与清单/规范面） | 见 §1.3；`verify` J3-A-1/A-2/B-1/B-2/B-3；本席纠正排除面上的数字 |
| J-4 是否需新 accepted 决策/ADR、owner 与窗口 | **A 无需新 accepted 决策**；owner DEV、窗口 01-19～01-23 | **B 需新的 accepted 决策/至少范围签收** | 见 §1.4；`verify` J4-A-1/A-2/B-1/B-2 |

**总体**：A 的路线证据成立；B 的收益与语义证据也成立，但 B 触及的是**已文档化的产物契约**，
超出卫生切片的授权；C 不解决路线。故采 **A**，按窗口实施。

### 1.1 J-1：规模与产生点均可复现（数值已增长，卡面基线过时）

本席在 HEAD `e6be5fb23` 独立重跑与证据一致：

```text
C=128 H=130
282019 9555399          # bootstrap/ct-ast/*.c + *.h 总行/字节
142290 3543735          # 其中顶层 struct/union 前置声明行/字节
558                     # 唯一 tag 数
前置声明占比：50.45% 行 / 37.09% 字节
每文件分布：3 个文件 0 条；255 个文件 558 条
```

- **产生点**（`verify` J1-A-2，本席核对）：`selfhost/ct-ast/emit/EntryWriter.h.ct:1491-1503`
  对全局 `nstructs` 逐个 `LPS_STRUCTFWD` 入队、只按 `unit` 过滤；`selfhost/ct-ast/emit/EmitHeader.type.ct:495-518`
  的 `emit_struct_fwd()` 只按 `row_unit(r)==u` 打印；调用点为
  `selfhost/ct-ast/emit/ShellWriter.type.ct:412`（单元 `.c`）与 `:1216`（单元 `.h`）、
  `selfhost/ct-ast/emit/Emitter.h.ct:1101`（单文件/编译态）。
- 卡面 `issues/selfhost/sh192-codegen-hygiene-backlog.md:15` 的「248 文件 / 133,770 行 / 3.40 MB」
  是 v1.7.11 锚点（同文件 `:16` 与 `:9` 也承认是旧数据）；当前量级更大，但**占比量级与症状一致**，
  卡面目标 `:37` 仍按「前置声明 < 10% 总行数」执行。
- `verify` J1-B-2 补出的同单元重复：**127/128 个 `.c` 已 `#include` 自己的 `.h`**
  （唯一例外是 `main.c`），`.c` 副本 71,424 行、`.h` 70,866 行；只删 `.c` 副本仍为 33.65%，
  达不到 `< 10%`（本席复算一致）。这是 A 必须同时裁 `.h` 的直接理由。

**J-1 结论**：成立（A/B 共同事实，不构成路线分歧）。

### 1.2 J-2：A 保持自足；B 的语法面也成立，但要动产物契约

**A 的自足性**（本席独立模拟，不只采信 `verify`）：

- 规则：对每个单元，把 `.c` 与其同名 `.h` 的**最终文本**视为一对，取正文（去掉前置块）里
  出现的所有整词标识符集合 `R`，保留 tag 名 `∈ R` 的 `struct/union X;` 行。
  本席在 `/tmp` 副本上按此规则裁剪后：
  - `cc -std=c99 -fsyntax-only` 检查 **128/128 个 `.c` 通过**；
  - 对 **130/130 个 `.h`** 各自 `#include` 后单独语法检查也通过（比现状更强的自足判据）；
  - 剩 2,857 条前置行 / 142,586 总行。`verify` J2-SIM-1 的数字与之一致。
- A **不新增文件、不改 include 列表**；生成的 `.c` 仍 `#include` 自己的 `.h`
  （现状结构，`bootstrap/ct-ast/EmitHeader.c:3`），不改变「头文件在各 `#include` 处各自
  发布自己的裁剪后集合」的解析顺序。
- 现状 vtable 原型为什么要全量前置（`docs/history/phase-log.md:392`：「否则 vtable 参数里的
  `struct S *` 会落进原型作用域」）在 A 下**仍被满足**：扫描的是**最终文本**，任何在函数原型、
  vtable、宏体文本里出现的 tag 都会被保留。这正面回应了反对席最有力的「需要新增引用分析」：
  A 不需要 plan 级引用索引，A1 的「写前缓冲/写后过滤」即可拿到正文文本（现有 `ShellWriter.type.ct:270-282`
  的 `product_open(... "w")` 是逐文件可拦截点）。
- **未实测（必须如实计入）**：`verify` J2-SKIP-1 明确发射器源码改动、全树 `--emit-c` 重生成、
  seed 两轮逐字节自举均未做。本席的模拟只证明「当前 seed 的文本规则可编译」；
  A 落地后的自举必须由 `selfhost/check-seed.sh`（128 `.c` + 130 `.h` 两轮逐字节）与
  `selfhost/check-all.sh` 证明。这是**窗口内验收门禁**，不是本轮已绿。

**B 的影响面**（本席复核）：B 模拟同样 0 编译失败（558 前置行 / 140,545 总行 / 255 条 include），
但它：

1. 新增 `ct_fwd.h` 生成文件 → `docs/language-spec.md:200` 的「只写生成的 C：用户 `.c`/`.h`
   + 一份 `ct_runtime.c`/`ct_runtime.h`」**字面不再成立**；
2. 改变 seed 文件集（`.h` 130→131）与 `selfhost/check-seed.sh:153-160`
   「only regular `.c`/`.h` files … pinned by the manifest」的精确清单；
3. 让每个生成 `.c` 再多依赖一个生成头，与 `AGENTS.md:706`「生成的 `.c` 必须自包含
   （不 `#include` 生成的 `.h`）」的现有措辞冲突（注意：该措辞与当前多文件产物
   **本来就冲突**——127/128 `.c` 已包含自己的 `.h`；这是既有文档债，B 会把它坐实并扩大）。

**J-2 结论**：A 成立（文本/语法层已证；自举为窗口验收）；B 在纯编译层也成立，但需要先解决
产物集与自包含口径的契约变更（见 §1.4）。

### 1.3 J-3：两条路线都能到 `< 10%`，但 A 的收益/合同面更优

**目标量化**（本席复算，规则必须钉死）：

| 路线/口径 | 保留前置行 | 总行 | 占比 |
| --- | --- | --- | --- |
| A（`verify` 规则：pair + 整词任意标识符，含 `ct_runtime` 一起裁） | 2,857 | 142,586 | **2.00%** |
| A（按主张书边界**排除 `ct_runtime.c/.h`**，本席修正上界） | 3,961 | 143,690 | **2.76%** |
| B（`verify` 规则，含 `ct_runtime` 一起裁） | 558 | 140,545 | **0.40%** |
| B（排除 `ct_runtime`，本席修正上界） | 1,674 | 141,649 | **1.18%** |

- 所有口径都远低于卡面 `< 10%`，**A 达标是确定的**；`verify` 的 J2-SIM-1/J3-A-1 把
  `ct_runtime.c/.h` 也裁了，而主张书 §7 要求保留它们，因此本判决采用**排除后的上界 2.76%**，
  不引用 0.67%/2.00% 作为承诺值。
- 现存的三个候选数字**规则不同**：主张书 1,902（同文件整词任意标识符）、反对席 1,835
  （只认 `struct X`/`union X` 形态）、证据席 2,857（pair + 任意标识符，且有编译验证）。
  本席复算三者均一致。**接受的口径必须是证据席已验证的保守规则**（pair + 任意整词标识符）；
  1,835 的「只认 `struct X`」规则未证明足够（若生成 C 经别名/裸名引用会漏），不得作为实现规则，
  除非补红/绿证。
- **收益差异**：A 同时降低每 TU 文本量与每 TU 实际解析的声明数（E1 只有 1,835–2,857 / 142,290
  条被引用）；B 只降低文件字节，每 TU 仍解析 558 条，不解决卡面 `:16` 的第一症状
  「拖慢 install 构建」的解析部分。
- **成本差异**：A 的生成物变化 → seed 两轮重签/MANIFEST（文件数不变）、**p88 发射 C 计数重钉
  （当前 pin 是 `199,948`，见 `docs/history/p88_metrics.md:1759`；主张书引用的 199,964 已过时）**、
  `test/modules/p39_lib/baseline.sha`（r8 的 `--emit-c` 逐字节基线）、多文件 golden
  （如 `test/goldens/ast/sh130/multi/`）、`test/probes/p85_corpus_sha.tsv`（若多文件语料受影响）、
  以及任何入库的 `.generated.c` 重签；`.abi.*` 不应变。B 额外要：新增 `ct_fwd.h` 进入
  manifest/check-seed/`--emit-c` 基线/golden 文件集，以及 `docs/language-spec.md:200` 的规范修订。
  **主张书 E4 的清单不全**（漏了 sh130 multi、p85、r8 等），但其量级仍可控、可机械重签。
- 两者都要跑的门禁：`bash selfhost/check-seed.sh`、`bash selfhost/check-all.sh`（19 hard gates）、
  `bash test/ast/p88_metrics.sh`、`bash tools/check.sh g1/g7`、`bash selfhost/check-goldens-ast.sh`、
  `python3 test/docs/check-docs.py` 等；若改 `.ct` 行数，`tools/gates/lang73-census.tsv` 同步。
- **回退**：A 回退 = revert 发射器提交 + 重跑 `bash selfhost/gen-seed.sh` 两段自举回到旧 seed +
  恢复上述 pin 文件，再跑 check-seed/p88/g1；不涉及运行时/ABI/数据迁移（对比 `verify` J3-A-2）。

**J-3 结论**：A 成立（目标 2.76% < 10%，已验证的保守规则）；B 也达标但合同/清单面更大。

### 1.4 J-4：A 无需新 ADR；B 需要；owner 与窗口已定

**A 不需要新的 accepted 决策/ADR**，理由逐条：

1. **D-055 只约束 `.abi.h`**：`docs/decisions/D-055.md:191-193` 的「排序后的 `struct X;` 前置声明」
   与 `D9` 顺序/hash 只属于 `.abi.h`（`:135` 也只写 `ct_StepObj` 在 `.abi.h` 里只有前置声明）。
   A **明令排除** `.abi.*`（以及 `ct_runtime.h/.c`、shim、单文件 amalgam），因此不触碰 D-055、
   不改 `ABI_HASH`、不改任何 accepted 运行时契约（对照 D-111 先例：那类「改 accepted 运行时契约」
   才必须新 ADR）。
2. **不改 `--emit-c` 产物集、不改 include/自包含口径**：`docs/language-spec.md:200` 的
   「用户 `.c`/`.h` + `ct_runtime.c/h`」输出集合不变，`AGENTS.md:706` 的生成 `.c` 自包含边界
   也不因 A 改变（A 连一条 `#include` 都不增删）。
3. **改的是发射器内部不变量**：`EntryWriter.h.ct:1491-1492` 的注释「every product prints them」
   与 `docs/history/phase-log.md:392` 的设计理由会被改成「按本单元最终文本引用保留」。该不变量
   **不是 accepted 决策**，且卡面 `:32` 已把 A 列为修复方向、`:37` 已给出 `< 10%` 验收——卡面 +
   本判决足以授权这一卫生切片；记录落在 SH-192 卡的处置记录并链接本判决即可，**不新开 D-<n>**。
4. **边界内约束**：A 必须显式排除 `.abi.h`/`ct_runtime.h`/单文件 amalgam（见 §3）。若实施中发现
   必须改这些面或产物集，**停止并按新 accepted 决策流程走**。

**B 需要新的 accepted 决策（或至少 EDITOR/REQ 的范围签收）**：

- B 改变 `docs/language-spec.md:200` 的 `--emit-c` 产物集、`selfhost/check-seed.sh:153-160` 的
  seed 精确文件集（`.h` 数 +1）、以及 `AGENTS.md:706` 的自包含读法（每个 `.c` 多一个生成头依赖），
  这些都是用户可见的发射产物契约/规范面，不能只由 DEV 在窗口内静默实施。
- B **不得**把 `.abi.h` 改成 include `ct_fwd.h`：`D-055.md:191-193` 的排序前置声明与 hash 是
  accepted 契约，改它就是改 D-055 D9，需新 accepted D-<n>（或追加注记 `superseded-by`），不是本卡授权。
- 若最终改选 B，需先立新的 accepted 决策（失败面/golden/回退/install 清单一起写），再实施；
  否则 `.abi.h` 继续保留自身全量排序声明，形成两套前置声明形态。

**owner / 窗口**（已核实）：

- SH-192 状态 **open**、严重度 P3（`issues/selfhost/sh192-codegen-hygiene-backlog.md:6-7`）；
  窗口 **01-19～01-23**（`:9`，D-64 2026-12-22 USER 提前），与 SH-209 同窗；
  `docs/planning/master-schedule.md:135` 该行 owner **DEV**。
- D-098 的「pass-3 新发现等 OO S4–S7 后再排」(`docs/decisions/D-098.md:15`) 针对 pass-3 新发现；
  前置声明条目来自更早的 R-11（`docs/reviews/2026-12-13-bootstrap-c-audit-disposition.md:31`），
  已被 D-64 提前到 01-19～23，不是 S7 后队列（D-098:27 只并入 F-12/13/14）。
- **本轮（2026-12-27）不实施**：窗口未到；实施 owner = DEV，记录/复核 = EDITOR/REQ，
  验收 = 本判决 §3 的门禁。窗口不等于可以越权改契约；但本切片 A 在边界内，无需新 ADR。

**J-4 结论**：A 无需新 accepted 决策/ADR；B 需要；owner DEV、窗口 01-19～01-23；卡保持 open。

## 2. A / B / C 的取舍

### 2.1 采 A

- A 达到同一 `< 10%` 验收（排除面修正后仍 2.76%），同时减少每 TU 解析量；
  不新增产物、不改 include、不改 ABI/运行时，合同面最小。
- 反对席最有力的三条已被证据/本席复核化解：
  ①「没有引用索引」→ A 不需要 plan 索引，A1 对最终文本做过滤（已编译验证）；
  ②「改变可见性不变量」→ 该不变量非 accepted 决策，卡面 `:32/:37` 已授权本方向；
  ③「漏隐式发射点」→ 过滤发生在**最终文本**，宏/vtable/生成名只要在文本出现就被保留；
  漏的是「文本根本不出现却语义需要」的 tag，P1 编译判据能一次性证伪，且 seed 现状模拟 128/128 绿。
- 反对席的失效条件 6（seed/p88/gate 同步）与本席 §3 的门禁清单一致，已作为实施合同纳入，
  不构成对路线的否决。

### 2.2 不采 B

- B 更保守、更小，但改变 `--emit-c` 产物集/自包含口径，须新 accepted 决策；且不降低每 TU
  解析量，对卡面第一症状只治标。B 只可作为 A 实施不可行时的 fallback，且届时先走新决策；
  本轮不与 A 混用。

### 2.3 不采 C

- C 会把「路线」与卡面 `< 10%` 目标一起推给后续窗口，使验收失去负责方；SH-192 已有窗口与
  owner，本轮应作出路线判定，而不是继续留白。若窗口/owner 最终失效，再按 §7.10 登记
  open-question（owner、截止条件、默认裁决规则），而不是现在选 C。

## 3. A 的执行合同（窗口内）

> 本节规定路线判 A 后的实现边界与验收；本席未改源码/卡/测试。

### 3.1 规则（须钉死，可复现）

- 对每个**多文件**单元（`.c` 与其同名 `.h`；`main.c` 无同名 `.h` 时按单文件处理）在最终发射
  文本上：
  1. 收集正文（去掉前置声明块）中以**整词**出现的标识符集合 `R`；
  2. 对每条 `struct/union <C名>;` 前置声明，保留当且仅当 `<C名> ∈ R`；
  3. 按**渲染后的 C 名**比较（`EmitHeader.type.ct:512` 的 `ct_dir_cname_for` 结果），
     并**保留 `union`/`struct` 种类**（`row_aux`；当前 seed 中 `union` 前置行为 0，必须另加夹具覆盖）；
  4. 不重排、不改其余行；不得只按 `struct X` 形态匹配（用 §1.3 的保守规则）。
- **范围**：只作用于多文件 `--emit-c`/`ct build` 的单元 `.c`/`.h` 产品。**必须排除**：
  `*.abi.c` / `*.abi.h`（D-055）、`ct_runtime.c` / `ct_runtime.h`、`*.shim.c` / `*.shim.h`、
  单文件 amalgam / 编译态单产物（已由 `AmalgamWriter.h.ct` 去重）、任何 `--emit-c=single` 路径。
  若走公共发射函数（`Emitter.h.ct:1101` 那条路），必须按模式/单元显式判掉，不得顺带改单文件产物。
- 实现落点建议（非授权）：在 `ShellWriter.type.ct:270-282` 的逐文件写出处做缓冲/写后过滤（A1）；
  亦可评估复用仓库既有的 SH-133 `AmalgamTrim` 后处理（`selfhost/ct-ast/build/AmalgamWriter.h.ct`），
  但不得改变其既有可达性语义，也不得借机改 ABI/运行时。

### 3.2 必须新增的验证（红/绿）

- 单元夹具：至少 1 个含 `union` 前置的用例 + 1 个 vtable 参数出现 `struct S *` 的用例，
  证明裁剪后仍编译且 `struct/union` 种类正确；1 个「本文件不引用某 tag」的用例证明该行被删。
- 边界夹具：`--emit-c` 产物中 `ct_runtime.h` 与 `.abi.h` 与现状逐字节不变（除版本 token）；
  单文件 `.c` 产物不变。
- 门禁：`bash selfhost/check-seed.sh`（两轮逐字节，128 `.c` + 130 `.h`）、
  `bash selfhost/check-all.sh`、`bash test/ast/p88_metrics.sh`（重钉后）、
  `bash tools/check.sh g1`、`bash tools/check.sh g7`、`bash selfhost/check-goldens-ast.sh`、
  `python3 test/docs/check-docs.py`、`python3 tools/check-battle.py`（如相关）；
  重签 `bootstrap/MANIFEST.sha256`（由 `gen-seed` 生成，不手改 `bootstrap/`）、
  `docs/history/p88_metrics.md:1759` 行数、`test/modules/p39_lib/baseline.sha`、
  `test/goldens/ast/sh130/multi/` 与 `test/probes/p85_corpus_sha.tsv` 的受影响行、以及任何
  入库的 *.generated.c；确认 `*.expected.abi.h` 不变。
- 不得用「只删 `.c` 副本」（33.65%）冒充达标；不得手改 seed；不得以 `.c`/`.h` 之外的新文件
  绕过（那是 B 的形态）。

### 3.3 owner / 窗口 / 回退

- owner：**DEV**（发射器实现）；记录与复核：EDITOR/REQ（在 SH-192 追加处置记录并链接本判决）；
  验收基线签收：按现有门禁流程。窗口：**01-19～01-23**（D-64；与 SH-209 同窗）。
- 回退：见 §1.3；纯生成物/基线重签，无运行时/ABI/数据迁移。
- 卡面状态：SH-192 保持 **open**（本切片未实施；其他 hygiene 条目如 `__ct_*`、attribute 等不动）。

## 4. 证据复核与双方事实修正

1. **p88 pin 过时（主张书/预测）**：`docs/history/p88_metrics.md:1759` 当前发射 C pin 是
   **199,948**，不是主张书 P2/§5 写的 199,964（后者是更早的历史值）。重钉基线以 199,948 为起点；
   不影响 A 的结论。
2. **保留量规则三分歧**：主张书 1,902（0.67%）、反对席 1,835、证据席 2,857（2.00%），
   分别是「同文件任意整词」「只认 `struct X`」「pair+任意整词」；本席复算完全一致。
   差异来自规则而非矛盾。**采用有编译验证的 pair 规则**；卡面只要 `< 10%`，三者都过，
   但实现/验收必须引用同一可复现命令。
3. **`verify` A 模拟含 `ct_runtime`**：J2-SIM-1 按 pair 裁了全部文件（含 `ct_runtime.c/.h`），
   而主张书 §7 要求排除它们。本席修正：按主张书边界 A 的上界是 **3,961 / 143,690 = 2.76%**，
   仍 `< 10%`；B 排除 `ct_runtime` 后为 1,674 / 141,649 = 1.18%。结论不变，但判决不采用
   0.67%/2.00% 作为承诺值。
4. **反对席「B 不改变自包含」不成立到字面**：B 改变 `docs/language-spec.md:200` 的产物集并
   在每个单元新增生成头依赖；虽然当前多文件已「树级自包含」，但那正是 `AGENTS.md:706`
   与现状的既有冲突（127/128 `.c` 包含自己的 `.h`，仅 `main.c` 不含）。该文档债应另行登记；
   B 会扩大它，不能拿来证明 B 零契约面。
5. **主张书 E4 清单不全**：除 p88/census/seed 外，A 还必须重签 r8 `baseline.sha`、多文件
   golden（`test/goldens/ast/sh130/multi/`）、`test/probes/p85_corpus_sha.tsv` 受影响行及
   入库的 `.generated.c`；成本仍可控，但清单必须完整（已纳入 §3.2）。
6. **union 覆盖缺口**：`verify` J2-SIM-1 明确当前 seed `union` 前置行为 0，B 模拟统一输出
   `struct`。A 实现必须按 `row_aux` 保留种类，并加 union 夹具（§3.2）。
7. **自包含现状**：本席实测 127/128 `.c` 含自己的 `.h`，`main.c` 不含；`AGENTS.md:706`
   的绝对措辞与现状不符——属既存文档债，不因 A 产生，A 也不改它。
8. **检查器**：`python3 tools/check-battle.py sh192-fwddecl` 本轮为 **PASS（0 errors, 17 warnings，
   均为 short-name anchor 找不到文件的提示）**；证据席 `verify.json` 已有非空 `checks` 矩阵，
   T4/T5 机器检查通过。本席未改 `verify.json` 去消警告。

## 5. 生效范围与失效/重开条件

**生效范围**：仅 SH-192 的「生成 C 前置声明膨胀」切片（本判决 J-1…J-4 之 A 路线）及其在
`issues/selfhost/sh192-codegen-hygiene-backlog.md` 的登记。范围外不得引用本判决；不改
D-055、D-111、任何 accepted 契约、`lib/**`、`selfhost/**`、`test/**`、`docs/**`（登记动作由
owner 按 §3.3 执行）；不改 `--emit-c` 产物集、自包含口径、版本号、ABI 或 seed（本轮）。

**重开/失效条件**（任一成立须重开一场或由 EDITOR 新裁）：

1. 实施必须触碰 `.abi.h`、`ct_runtime.h/.c`、`--emit-c` 产物集或自包含口径 → 先有新 accepted
   D-<n>，否则停止实施。
2. A 在窗口内无法用最终文本过滤实现（如写后过滤破坏 `product_open` 语义），或 seed 两轮自举
   失败、目标无法达到 `< 10%` → 按 §7.10 出 C 或 open-question；转 B 须先立新决策，不需/不得
   借本判决直接转。
3. 出现「tag 不在最终文本出现却被语义需要」的编译失败（宏/生成名路径）且保守规则无法覆盖 →
   重新评估 A，缩小到安全子集或退回保留。
4. 窗口/owner 失效，或 SH-192 窗口到期仍无实施 → 按 §7.10 登记 owner/截止条件/默认规则，
   不得静默把卡面验收删掉。
5. 用户或所有者明确改选 B/C 或改前置声明策略 → 按其新裁，不沿用本判决。

在本判决与 SH-192 窗口内，A 有效：**路线 = A（按单元引用裁剪）；B 不采；C 不采；本轮不改源码**。
