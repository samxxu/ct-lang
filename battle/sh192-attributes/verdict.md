# battle/sh192-attributes 判决（EDITOR）

| 项 | 值 |
| --- | --- |
| 日期 | 2026-12-28 |
| 基线 HEAD | `9930c2ab5` |
| 触发 | B-5（用户显式指令） |
| 席位 | proposer=DEV；opposition=REV；evidence=VERIFY；judge=EDITOR |
| 方案 A（`CT_UNUSED` + 非 GNU 兼容） | **rejected** |
| 方案 A′（仅宏化 `unused`，不宣称非 GNU） | **rejected（本轮不采；作为重开候选保留）** |
| 方案 B（保留原属性 + 登记 out-of-scope/P3） | **adopted** |
| 方案 C（只守手写 shim/头） | **not adopted** |
| 本轮处置 | **B**：生成 C 的 `__attribute__((unused))` 保持原样；非 GNU 编译器支持按 `docs/planning/requirements-pool.md:731` 登记为 out-of-scope/P3；SH-192 保持 `open`，attribute 条目保留，不称已关闭；本窗口不实施 `CT_UNUSED` 宏化 |
| 新 accepted D | **需要**：下一可用 **D-114**，记录 B 判决并把非 GNU 明列为平台范围外、收窄 SH-192 验收口径；它不授权任何源码/seed 改动 |
| 生效范围 | 只约束 SH-192 的 attribute 切片、平台范围口径与卡面/文档措辞；不改 `--emit-c` 产物集、ABI、runtime、seed、测试或 accepted 决策；本席未改源码/卡/规范 |
| 本席写入 | 仅本文件 `battle/sh192-attributes/verdict.md` |

> 本文件是 battle 裁判结论，**不是**新的 accepted 决策本身，也不是 D-111/D-112/D-113 的修订。
> 按主规范 §7.8 T6 与 SH-192 先例（D-111 记录 VLA 判 B、D-112 记录 fwddecl 判 A、D-113 记录
> reserved-ids 判 C′），本判决应由 REQ 起草、EDITOR 签收一份新的 accepted D（建议 **D-114**）；
> 在该 D 落盘前，不得以本判决授权改源码、卡面验收或对外平台承诺。卡面事实更正与文档措辞
> 修正随该 D 执行，不需要另立第二份 D。

立案条件满足：`question.md` 含 J-1…J-4 逐条判据、proposer/opposition/judge 与禁止触碰路径；
claim/counter 均含 E1–E5；`verify.json` 给出命令、原始输出与环境。本席按 §7.7 复核证据成立性，
按 §7.9 对每条判据做二元判定。

## 1 判据 × 方案（J-1…J-4 二元判定）

| 判据 | A（完整非 GNU） | A′（仅宏化） | B（保留 + 登记） | C（只守手写边界） |
| --- | --- | --- | --- | --- |
| J-1 计量与位置可复现 | **成立** | **成立** | **成立** | **成立** |
| J-2 平台/编译器契约是否要求非 GNU | **不成立**（无授权） | 成立（明示不宣称非 GNU），但因此放弃卡面 :37 | **成立** | 成立（不改范围） |
| J-3 可行性/自包含/成本 | **不成立** | **成立（可实施；成本高）** | **成立** | **成立（成本低但覆盖窄）** |
| J-4 门禁/测试/新决策 | **不成立** | **不成立** | **成立** | **不成立** |

**总体**：A 按其“非 GNU 严格编译路径可编译”的承诺同时不满足 J-2/J-3/J-4；A′ 比 A 诚实且范围小，
但仍不能满足卡面 `:37` 的非 GNU 验收（J-4），且在无平台需求时仍要改动 1,102 行发射属性、
39 个 golden、55 个 test 文件、62 个 seed 文件并做两轮自举（J-3）；B 与现存 accepted 平台范围
相容、零代码零 seed，是唯一可执行处置；C 只覆盖 43 处手写属性，留下 1,102 行发射属性，不采。

### 1.1 J-1：计量与位置可复现（成立）

- 当前 HEAD `9930c2ab5` 的冻结 seed `bootstrap/ct-ast`（128 `.c` + 130 `.h`）中
  `__attribute__((unused))` 为 **1,129 次 / 1,102 行 / 62 文件**（`.c` 58 文件 + `.h` 4 文件）。
- 发射器源码 `selfhost/ct-ast/**/*.ct` 为 **89 次 / 14 文件**：其中发射侧 8 文件 82 次
  （ShellWriter 30、Emitter.h 13、DeclWriter 12、EmitWriters 9、LirPrint 8、AmalgamWriter 5、
  EmitHeader 4、OwnershipPlanner 1），输入侧识别 6 文件 7 次（Stmt.h 2，ParseSupport/Parser/
  TBuilder/TModuleTypes/LowerStmt 各 1）。
- 手写 shim `lib/core/Str.shim.h` **43 处**；`test` 中 **437 次 / 55 文件**，其中
  `test/goldens` **401 次 / 39 文件**。
- 证据：claim E1.2/E1.3/E1.5；counter E1；`verify` J1-A-1、J1-B-1、J1-S-1…J1-S-4。本席抽查
  `git rev-parse`、seed/源码/测试计数，一致。
- **卡面陈旧**：`issues/selfhost/sh192-codegen-hygiene-backlog.md:18` 的「824 行」是
  v1.7.11 口径，不是 HEAD；`:18` 的示例 `main.c:565` 在 HEAD 也不是 attribute（`main.c` 仅
  `:40`、`:52` 两处）。HEAD 口径应记 1,102 行/1,129 次/62 文件，并保留 89/14（发射源）与
  43（shim）的分层。这是卡面计量更正，不需要新决策。
- 关键区分成立：发射字符串 vs 输入侧识别字符串（用户源码里的 `__attribute__` 仍须识别并原样
  透传，`docs/language-spec.md:1830`、`:1840`）；seed 生成物 vs 手写 shim vs 测试字面量。
  A′ 的「不改 7 处识别串」区分正确。J-1 对四个方案同源成立。

### 1.2 J-2：当前契约不要求非 GNU（A 不成立；A′ 因此不能关闭卡面）

- **权威范围**：`docs/planning/requirements-pool.md:731` 明写「不做 C23 / MSVC 的标准映射；
  本仓平台仍为 Linux / macOS 的 `cc`。」同节 `:735` 还保留 `--emit-c` 的“非稳定 C ABI”边界。
- **CI**：`.github/workflows/ci.yml:32`（`ubuntu-gcc`，`CC: gcc`）、`:183`（`macos-clang`，
  `CC: clang`）、`:241`（`ubuntu-clang-smoke`，`CC: clang`）三个 job；没有任何非 GNU C 编译器、
  MSVC 或 Windows 构建路径。
- **对外文档**：`README.md:340-341` 写「平台：Linux 与 macOS 可从源码构建（C99 编译器；
  `atomic` 需要 C11…」；`README.en.md:371` 同义。这是比 requirements-pool 更宽的措辞，
  **不是**已 accepted 的“任意 C99 实现”承诺。`test/ast/sh131_portability.sh:9` 更自称
  `cc -std=c99 -pedantic-errors -c (no C11/GNU extension)`，见 §3.3。
- **结论**：当前平台/编译器契约**不要求**非 GNU 支持，GCC/Clang 之外**不在范围**。A 的完整
  方案以非 GNU 严格编译为验收前提，J-2 不成立；要改这一前提，必须先有新 accepted D 改平台
  范围、CI 与对外承诺。A′ 明示「不宣称因此进入非 GNU 平台支持」，因此不触犯 J-2，但也就
  不能满足卡面 `:37` 的非 GNU 验收——A′ 的 J-2 成立是以 J-4 不成立为代价的。
- **引用纠偏**：`docs/decisions/D-113.md:27` 的「C99 严格/非 GNU 平台要求」只是 `__ct_*`
  切片的重开条件，不是 attribute 授权。排期中的「D-64 2026-12-22」（`master-schedule.md:96`）
  是 **D-64 日期重锚**，与 `docs/decisions/D-064.md`（指针型临时接收者的方法调用，2026-12-10）
  不是同一记录；J-4 说“对照 D-064/requirements 与 SH-192 窗口”时须分开引用，不能把 D-064 当
  attribute 依据。

### 1.3 J-3：A 到不了非 GNU；A′ 可行但不应在本轮做；B 零成本

**A（完整）不成立。** 即使把全部 `unused` 宏化，生成 C 仍有非 GNU 阻断项：

- **constructor**：发射点 `selfhost/ct-ast/emit/DeclWriter.type.ct:1072`；golden
  `test/goldens/ast/27_static_file_scope.c`、`test/goldens/ast/23_file_scope.c` 含
  `__attribute__((constructor))`；`test/ast/p64_no_init_array.sh:45` 还断言默认编译**必须**
  保留它。
- **visibility**：发射点 `selfhost/ct-ast/emit/EmitHeader.type.ct:1525/1546/1559/1593`、
  `selfhost/ct-ast/emit/EmitWriters.h.ct:6412`、`selfhost/ct-ast/emit/DeclWriter.type.ct:1397/1746`；
  `test/modules/p39_lib/r4_probe.sh:21-22` 断言 `--lib` 导出头有 3 处
  `__attribute__((visibility("default")))`，并要求 cc 带 `-fvisibility=hidden`。
- **`__atomic_*`**：`selfhost/ct-ast/emit/ShellWriter.type.ct:367+` 为 atomic 单元发射
  `_ct_atomic_*`（`__atomic_load_n`/`__atomic_store_n`/`__atomic_compare_exchange_n`），
  `selfhost/ct-ast/emit/Emitter.h.ct:1056` 同；golden 中 `test/goldens/codegen/match_adt.c`、
  `codegen/greeter.c`、`ast/sh130/multi/ct_runtime.c`、`ast/sh130/single/emit.c`、
  `ast/38_error_try.c` 共 5 文件/40 次；sh131 的 15 语料中 `atomic|examples/44_atomic_counter/prog.ct`
  也会走该路径。
- **GNU 语句表达式**：发射点 `selfhost/ct-ast/emit/EmitWriters.h.ct:3295`（out 实参转换临时）、
  `:3501`（arg 临时）、`:3722`（SH-224 模板字面量表达式形）、`:8033`（match 表达式形）；
  `test/ast/298_binding_conv_out/prog.ct:1-5` 明确记录该特性生成
  `({ Num tmp = Node_as(&node); …; r; })`。当前 golden 与 sh131 的 15 语料中 `({ ` 命中 0，
  这只说明这些语料没触发，不能证明发射点消失或整类绝迹。
- **VLA**：`battle/sh192-vla-policy` 已判 B，`lib/core/Str.shim.h` 的 C99 VLA 保留（D-111）；
  非 GNU/`__STDC_NO_VLA__` 目标仍会拒绝。
- **用户属性**：`docs/language-spec.md:1830`/`:1840` 要求用户写的 `__attribute__((…))` 原样透传，
  因此不能对生成文本做无差别替换；能宏化的只是编译器为卫生注入的 `unused`。

所以完整 A 要动初始化语义（constructor）、符号可见性语义、原子语义、语句表达式降级、VLA
与用户属性透传边界，远超「引入一个宏」。这些都必须先有新 accepted D，且需要真实非 GNU 编译器
作为验收面。A 的 J-3 不成立。

**A′ 技术可行，但本轮不采。** 它的机制本身是干净的：单一宏，GNU 下展开
`__attribute__((unused))`，否则为空；落点在生成文件的自包含前导（claim §3），不改用户源码识别。
但：

1. **落点冲突**：把宏放进公共 `ct_runtime.h` 会碰到 `test/ast/p192_fwddecl.sh:171-179` 的
   「`ct_runtime.h`/`ct_runtime.c` unchanged (outside A's scope)」与 D-112 的排除面；逐文件
   前导则要动 258 个生成文件（或 62 个实际使用文件）的 banner / 指标，并影响 `p88/census`。
2. **成本不是 82 处字符串**：还包括 `selfhost/ct-ast/build/AmalgamWriter.h.ct:2459` 的 trim
   前缀字面量、`tools/ct_ror_check.py:165` 的生成期望、`test/ast/p192_no_dup_attr.sh:48` 的
   行首前缀断言、9 个 `test/ast/*.sh` 的 `__attribute__` 命中、39 个 golden、55 个 test 文件
   与 437 处字面量、seed 两轮逐字节与两段自举（claim E4；counter E4；本席复核）。
3. **它不买断卡面验收**：A′ 之后 `unused` 归零，但 sh131 所说的“no GNU extension”仍不成立
   （atomic 语料仍有 `__atomic_*`，constructor/visibility/语句表达式路径仍在）；claim 的 P1/P2
   只证 `unused` 这一类。claim 的 P4 也自认 A′ 后 constructor 仍为 1、`__atomic_` 仍为 24。
4. **没有平台需求**：业务理由（i)“卡面销账”因第 3 点不成立；(ii)“消除 sh131 假绿”只需改
   sh131 措辞，不需要重写 1,102 行生成物；(iii)(iv) 是未来选择权，不是本窗口收益。

因此 A′ 技术上可行（J-3 成立）但本轮不采；若未来平台范围或卡片验收改变，A′ 是可复用的最小候选，
但需按 §4 重开并重新评估成本。

**B 成立。** 0 行源码、0 seed、0 golden、0 test 改动；宏定义位置、自包含、ABI/runtime/产物集
问题全部不产生。只做 D 记录、卡面登记与计量更正、文档措辞收窄（§3）。

**C 不采。** 它技术上可行、成本最低，但只处理 `lib/core/Str.shim.h` 43 处，漏掉发射侧 1,102 行（1,129 次）；而
`visibility` 等属性恰是生成器写到 `--lib` 导出头的，所谓“只守手写边界”会把导出边界留在外面。
C 不能替代 B（也不能关闭卡面 :37）。

### 1.4 J-4：当前门禁证明不了非 GNU；B 的验证面是文档登记

- **现有门禁**：`test/ast/p192_fwddecl.sh:129/142` 只做 `-std=c99 -fsyntax-only`；
  `selfhost/check-warnings.sh:75` 是 `-Wall -Wextra -std=c99`；`test/ast/sh131_portability.sh:9`
  与 `:59` 的 `-std=c99 -pedantic-errors` 由 GNU `cc` 执行。claim E1.6 与 `verify` J4-S-2 都实测
  含 `__attribute__((unused))` 的探针在该组合下 exit 0：**现有“严格”门禁对本案是盲的**。
- **无可用的非 GNU 编译器**：本机没有 `tcc`/`pcc`/`cl`/`chibicc`/`cproc`；`gcc` 是 Apple clang
  shim，`zig` 属 clang 系（`verify` J4-S-3）。CI 也没有非 GNU job。因此 A 的“非 GNU 严格编译
  路径可编译”当前既不能出绿证，也不能出红证；实现 A 只能是“无编译器验证的兼容性承诺”。
- **B 的验证面**：B 不改代码，不需要新二进制门禁。out-of-scope 的证据就是
  `requirements-pool:731` 与 CI 三 job 的矩阵；工程核对是 D-114 记录与卡/文档修订。若要防措辞
  回漂，可后续加文档检查或 CI 注释，但那不是本轮必须项，也不属本庭可改的 `test/**`。
- **A 若未来重开的最低门禁**（现在不执行）：① CI 引入真实非 GNU C 编译器 job，先对当前
  128 `.c` + 130 `.h` 出红证（首个 `__attribute__` 错误），再全量出绿证；② 宏展开探针
  （如 `clang -std=c99 -U__GNUC__ -U__clang__ -E`，claim P2）只能证明宏分支，不能替代平台
  编译；③ `check-seed` 两轮逐字节、`check-all` 19 gates、p88/census、39 golden 重签；
  ④ 用户写 `__attribute__` 仍原样透传的夹具。A′ 的 P1–P3 可复用，但它不满足卡面 :37。
- **owner / 窗口**：SH-192 owner=DEV（`docs/planning/master-schedule.md:135`）；窗口
  **01-19～01-23**（卡 `:9`，D-64 重锚）。B 零代码，**不消耗该窗口**（与 D-113 的处置同类）；
  D-114 由 REQ 起草、EDITOR 签收，可即刻进行。若 A′/A 未来获批，实施 owner=DEV，另排窗口。
- **是否需新 accepted D**：**需要**，见 §3。除此之外无代码/seed/门禁/测试决策。

## 2 阻断项正面处理（对 A 与 A′ 的四项事实）

| 阻断项 | 事实（锚点） | 对方案的影响 | 本轮处置 |
| --- | --- | --- | --- |
| 平台范围 | `requirements-pool:731` 只到 Linux/macOS `cc`；CI 只有 gcc/clang | A 无契约授权；A′ 只能放弃卡面非 GNU 验收 | 采 B；收窄 README/sh131 措辞 |
| 生成 C 仍含其它 GNU 依赖 | constructor：golden 2 文件 + `DeclWriter:1072`；visibility：`--lib` 导出头 3 处（`p39_lib/r4_probe.sh:21-22`）；`__atomic_`：golden 5 文件/40 次 + `ShellWriter:367+`；语句表达式：`EmitWriters:3295/3501/3722/8033`，`298_binding_conv_out/prog.ct:1-5`；VLA：D-111；用户属性：`language-spec:1830/1840` | 宏化 `unused` 不能使“非 GNU 严格编译路径”成立；A 需新 D，A′ 不完整 | 保留为未来完整 portability D 的范围，不在本窗口拆半 |
| 卡面非 GNU 验收 | `issues/selfhost/sh192-codegen-hygiene-backlog.md:37`「非 GNU 严格编译路径可编译」 | 与 `requirements-pool:731` 冲突；A′ 无法满足，B 不能声称满足 | 由 D-114 收窄为“范围外、需新 accepted D 另案纳入”；卡保持 open，条目保留，不假称关闭 |
| README/sh131（及 SH-189）过宽措辞 | `README.md:340-341`、`README.en.md:371`「C99 编译器」；`sh131_portability.sh:9`「no C11/GNU extension」；`issues/selfhost/sh189-c99-conformance-emit.md:4`「严格 C99/MSVC 兼容」 | 会让用户误以为任意 C99/MSVC 已受支持，掩盖 1,102 行裸属性与其他 GNU 依赖 | 随 D-114 做文档/卡措辞修订；不改测试行为、不改 SH-189 的 verified 状态 |

## 3 B 的执行合同（D-114 + 卡/文档修订）

> 本节规定登记内容与 owner；本席未改卡、D、README、测试或源码。实施者按权责落盘。

### 3.1 新 accepted D（建议 **D-114**；REQ 起草，EDITOR 签收）

按 §7.12 记录最小集：

- **裁定**：battle `sh192-attributes` 判 **B**。生成 C 的 `__attribute__((unused))` 本轮不改；
  非 GNU 编译器支持按 `requirements-pool:731` 为 out-of-scope/P3；A 与 A′ 不采，C 不采。
- **平台范围**：当前平台为 Linux/macOS 的 `cc`（CI 实证为 GCC/Clang）；非 GNU（MSVC/tcc/
  其他 C99 实现）不在范围。README/README.en 的「C99 编译器」收窄为“GCC/Clang 兼容的 `cc`”，
  并说明生成 C 可含 GNU 扩展（`__attribute__`、`__atomic_*`、GNU 语句表达式）。
- **计量**：HEAD `9930c2ab5` 的生成 C 为 1,102 行/1,129 次/62 文件；发射源 89 次/14 文件
  （发射侧 8 文件 82 次 + 输入侧识别 6 文件 7 次）；`lib/core/Str.shim.h` 43 处；卡面 824 是
  v1.7.11 口径，示例 `main.c:565` 已不适用于 HEAD。
- **验收**：SH-192 `:37` 的「非 GNU 严格编译路径可编译」改记为“范围外，需新的 accepted D 另行
  纳入”；不作为当前关闭条件，也不声称已满足。卡保持 `open`，attribute 条目保留，不得从卡面删除。
- **授权边界**：本 D 不授权改源码、seed、golden、测试或运行时/ABI；不授权 A′ 宏化。任何 A′/A
  型实施需新的 accepted D（含完整 portability 范围、非 GNU 编译器门禁与成本评估）。
- **owner / 窗口 / 重开条件**：owner=SH-192 owner（DEV）登记，EDITOR/REQ 复核；零代码，不占
  01-19～01-23 窗口；重开条件见 §4。若收窄 README 对外兼容承诺被 USER 视为承诺变更，在 D-114
  内补 USER 确认，不另开 D。

### 3.2 卡面修订（SH-192 owner=DEV；随 D-114）

1. 新增「非 GNU attribute 切片处置（2026-12-28，battle `sh192-attributes` 判 B）」段：
   不实施宏化；保留原属性；非 GNU 为 out-of-scope/P3；卡保持 open；链接本判决与 D-114。
2. `:18` 计数从「824 行」更正为 HEAD 的「1,102 行（1,129 次，62 文件）」，并保留旧锚点说明；
   示例从 `main.c:565` 改为 HEAD 有效锚点（如 `bootstrap/ct-ast/main.c:40` 或
   `bootstrap/ct-ast/EmitWriters.c` 的命中）。
3. `:19` 的「非 GNU 编译器不识别，宜包 `#ifdef __GNUC__` 宏」**保留原文**（历史建议），在其后
   加注记：方向保留、本轮未授权、A/A′ 不采、需新 accepted D 才可实施。
4. `:37` 验收行加注记：非 GNU 条款为范围外、需新 D；不得据 B 宣称该验收已满足。
5. `:32` 修复方向中的「attribute 宏化」保留，但标为“待新 D”。

### 3.3 文档措辞修订（随 D-114；不改测试逻辑）

- `README.md:340-341` 与 `README.en.md:371`：把「C99 编译器」限定为与本仓 CI 一致的
  GCC/Clang 兼容 `cc`；补一句生成 C 可能使用 GNU 扩展（`__attribute__`、`__atomic_*`、
  GNU 语句表达式），因此需要 GNU 兼容 C 编译器。`atomic` 的 C11 说明保留。
- `test/ast/sh131_portability.sh:9`：把「(no C11/GNU extension)」改为如实描述：该门禁只证明
  15 个语料在 `cc -std=c99 -pedantic-errors -c` 下通过；GCC/Clang 在 `-pedantic-errors`
  下仍接受 GNU `__attribute__`，故它**不能**证明生成 C 不含 GNU 扩展。`test/**` 本庭禁改，
  由后续 test owner 执行；这只是文档措辞，不改门禁行为。
- `issues/selfhost/sh189-c99-conformance-emit.md:4`：将「严格 C99/MSVC 兼容」中的 MSVC 标为
  范围外/非目标（与 `requirements-pool:731` 对齐）；不改 SH-189 的 `verified` 状态与既成事实。
- `docs/decisions/D-113.md:27` 的「C99 严格/非 GNU 平台要求」仍只属 `__ct_*` 切片；卡/文档
  不要把它改写成 attribute 授权。

### 3.4 本轮不做

- 不改 `selfhost/**`（8 个发射源/82 处、trim/判重逻辑）、不改 `--emit-c` 生成物、不重签
  seed/goldens、不改 `test/**`、不新增非 GNU CI job、不引入 `CT_UNUSED`。
- 不关闭 SH-192，不删除 attribute 条目，不把非 GNU 说成“已处置/已支持”。
- 不修改 D-111/D-112/D-113 或任何 accepted 决策的结论四段。

## 4 重开条件

本判决（B）持续有效，直到出现任一条件；出现即重开并重新走 battle/新 accepted D，且应做完整
portability 工程，而不是只做 `CT_UNUSED`：

1. USER/REQ 把非 GNU C 编译器（MSVC、tcc、pcc、其他 C99 实现）列入支持平台，或 CI 新增非 GNU
   编译器 job/硬门禁；
2. `README.md:340` 的「C99 编译器」被 USER 解释为对任意 C99 实现的承诺，且出现真实非 GNU 构建
   失败报告；
3. SH-189 的「严格 C99/MSVC 兼容」被升级为强制验收并进入硬门禁；
4. 任一现有或新增硬门禁在非 GNU 编译器上对当前生成 C 失败；
5. 出现必须交付的 `--emit-c` 上游消费者明确要求无 GNU 扩展；
6. USER 明确指令实施 A′ 或 A，或 REQ 立项重新审查 SH-192 验收口径；
7. SH-192 窗口/平台范围变化，且仍无新 accepted D 覆盖非 GNU 问题。

重开后若只做 A′：必须以新的 accepted D 修改 SH-192 的验收口径（因为 A′ 故意不满足当前
`:37`），并重新评估 §1.3 的 1,102 行/39 golden/55 test/两轮自举成本与宏定义落点（`ct_runtime.h`
与 258 文件前导二选一）。若做 A：必须包含 constructor/visibility/`__atomic_*`/语句表达式/VLA/
用户属性透传的完整语义方案与真实非 GNU 编译器门禁。

## 5 生效范围与本判决未做的事

- **生效**：SH-192 的 attribute 切片处置、非 GNU 平台范围口径、卡面计量/验收注记与
  README/sh131/SH-189 措辞修订；B 的登记与 D-114 的记录要求。
- **不生效**：任何源码、seed、golden、测试、ABI、runtime、`--emit-c` 产物集、`--lib` 导出头、
  自包含口径，或对 D-111/D-112/D-113 及其他 accepted 决策的修改。
- **未做**：本席只写了本文件；未创建 D-114，未改卡/README/测试/规范，未运行 seed 两轮自举或
  check-all（B 不改代码，不要求本轮跑；A/A′ 的探针与门禁均未执行，不得默绿）。
