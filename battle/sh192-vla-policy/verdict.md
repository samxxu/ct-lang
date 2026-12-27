# battle/sh192-vla-policy 判决（EDITOR）

| 项 | 值 |
| --- | --- |
| 日期 | 2026-12-27 |
| 基线 HEAD | `83f4cd57d` |
| 触发 | B-5（用户显式 `battle: <topic>`） |
| 席位 | proposer=DEV；opposition=REV；evidence=VERIFY；judge=EDITOR |
| 对方案 A | **`rejected`**（按 `claim.md` 现文本，不满足 J-1/J-2/J-3） |
| 本轮处置 | **B**：维持零堆 C99 VLA；SH-192 的 VLA 项登记为「需新决策（新 ADR）」，本轮不实施，卡片保持 `open` |
| 方案 C | 不采（见 §2.2） |
| 生效范围 | 只约束 SH-192 的 VLA 切片及其契约/夹具/登记；**不**改 D-030/D-036/D-039、**不**改 `lib/core/Str.shim.h`、**不**改主规范、`test/**` 或卡 |
| 本席写入 | 仅 `battle/sh192-vla-policy/verdict.md`；未改源码、卡、主规范、claim、counter、verify |

> 本文件是 battle 裁判结论，**不是** D-030/D-036/D-039 的修订，也不产生新的 accepted 契约。
> 本判决不授权以 heap fallback 改变运行时零分配契约；任何此类变更必须先有新的
> accepted 决策（§7.12.1 的「追加注记 + `superseded-by`」形态，或新的 D-<n>），
> 不得以本判决或 SH-192 卡单独充当授权。

## 1 判据 × 证据（逐条二元判定）

| 判据 | A（stack+malloc） | B（维持 + 登记） | 判定依据（证据席 ID + 本席复核） |
| --- | --- | --- | --- |
| J-1 零堆 + 栈 C99 VLA 是否仍为有效硬契约 | **不成立**（要改只能走新决策） | **成立** | 见 §1.1；D-030:4/:59/:115、D-036:4/:203/:250、D-039:4/:30-31；LANG-35 S1a 曾显式否决 heap 副本；`verify` J1-B-1…B-6 |
| J-2 SH-192 的条目/验收是否构成改契约授权 | **不成立** | **成立**（但需按 §3 登记） | 见 §1.2；SH-192:6/:7/:9/:26/:38/:42-43/:92；D-098:15-16/:27；卡内无 D-030/D-036 引用（J2-B-3） |
| J-3 若采 A，失败行为/契约/测试能否闭合 | **不成立**（现文本未闭合，且代价算错） | 不适用 | 见 §1.3；claim E4 漏 `38_error_try` golden / p85；OOM 表与注入夹具尚未落；`verify` J3-B-1…B-6 |
| J-4 若不采 A，非 GNU / 小栈风险如何登记/关闭 | 不适用 | **成立（登记，不称已关闭）** | 见 §1.4；SH-192:26；无 `-Wvla`/MSVC 门禁（J4-A-3）；MSVC 范围外（requirements-pool:731）；生成 C 内仍有 VLA 构造（38 golden:986） |

**总体**：A 现文本在 J-1/J-2/J-3 均不成立；B 是唯一与现有 accepted 契约相容、且可立即执行的处置。B 的 J-4 只承诺**登记**残余风险，不承诺关闭。

### 1.1 J-1：契约仍然有效，且不是「旧文笔误」

- **D-030（accepted，REVIEW 签收 2026-11-28）** 的契约表写「分配 = **零分配**；无 `cstr()` / `malloc` / `free` / 临时缓冲」（`docs/decisions/D-030.md:59`）；其 §8 LANG-35 追加段再次明写「仍是零堆分配——格式串视图是栈上 C99 VLA」（`:115`）。该 §8 是追加式修订，未把「分配」一项改成堆。
- **D-036（accepted，EDITOR 签收 2026-11-29）** 的 D6 写「零堆分配……判据不变」（`docs/decisions/D-036.md:203`），§4.1 冻结表把 `ct_str_emit` 的语义写成「构 NUL 终止栈视图（C99 VLA）」（`:250`），且明确 D-030「入口与字节契约不变」（`:277`）。
- **D-039（accepted，USER 2026-12-04）** 虽拆分数据/格式通道，但格式通道仍写「构造栈上 NUL 视图后调用唯一内核 `ct_str_emit`」（`docs/decisions/D-039.md:30-31`），32 KB 阈值只属于格式通道（`:51`）。它**没有**把格式视图改成堆。
- **LANG-35 S1a 已经显式比较过 heap 方案**：所有者 2026-11-30 选 B、阈值 32 KB；`issues/lang/lang-35-unified-variadic-print.md:56-68` 写「备选未采用：≥ 阈值时堆拷贝后仍 `vfprintf`（保留语义，但引入分配）；如将来要求『无断层』，改这一条即可」。这说明「零堆 VLA」不是漏写的实现细节，而是一次有 owner 选择的取舍。
- 后续 `docs/decisions/` 内无任何 heap fallback 授权（`verify` J1-B-6）；D-035 的废止范围仅 `.format()` 模板分配，并明说 `ct_str_emit*` 内核签名与语义不动（`verify` J1-A-1 注）。
- **规范口径**：中文主规范 §4.78 已不再写 VLA（`docs/language-spec.md:4335-4336,4349-4351`），但仍写数据通道零分配；英文 `language-spec.en.md:5311` 是 informative 镜像（文件头 `:5`；`AGENTS.md:604`），且落后于中文（仍描述已删除的 `Str.printf`/`String.printf`）。主规范的漂移是文档债，不能据此认定 D-030/D-036 已把 VLA 改为堆；claim 自己也承认「无任何后继决定豁免 VLA」，因此 A 要改必须走新决策。

### 1.2 J-2：SH-192 是待改建议，不是授权

- SH-192 状态 `open`、严重度 `P3（不急）`（`issues/selfhost/sh192-codegen-hygiene-backlog.md:6-7`）；VLA 条目只是「**宜** 1 KiB 栈 + malloc 回退」（`:26`）；验收是通用条款「非 GNU 严格编译路径可编译；seed 两轮逐字节；`check-all` 绿」（`:38`），并未逐条绑定 VLA 或 heap。
- 2026-12-27 的两条处置记录都明确把 VLA 留在未做清单、卡片保持 `open`（`:42-43`、`:92`）。
- **D-098（accepted，USER 2026-12-13）** 只做了两件事：把 pass-3 三项并入 SH-192 backlog（`docs/decisions/D-098.md:27`），以及把 pass-3 新发现统一排到 OO S4–S7 之后、新卡窗口记 S7 后队列（`:15-16`）。它没有改写 D-036 §4.1 的冻结签名，也没有在 D-030:59 的「零分配」上加例外。
- 因此「SH-192 卡 + D-098 排期」不构成修旧契约的授权。**B-5 用户触发**只是开了一个可以作决定的庭，不等于 owner 已签收；若本庭要判 A，仍须由 REQ/EDITOR（以及被修订决定的签收层：D-030 的 REVIEW、D-039 的 USER）落一份新的 accepted D-<n>。claim 提出的「给 D-030/D-036/D-039 追加 errata」不符合 `docs/spec/ai-coding-workflow.md:1025-1044` 的 §7.12.1：A-1 规定结论四段只读，A-2 要求注记必须有 `superseded-by: D-<n>` 并指向存在的决定，A-3 只允许 `accepted/rejected/superseded`。先改结论再补签不是本仓的合法路径。
- 排期口径也需对齐：SH-192 卡 `:9` 仍写 `04-27～05-08`（D-24 2026-12-16），但 `docs/planning/master-schedule.md:96,135` 已按 D-64（USER 2026-12-22 批准日期再调整）把 SH-192 提前到 **`01-19～01-23`**（原窗腾空）；D-098 最初对 pass-3 的「S7 后队列」已被这次用户重锚覆盖。**有窗口不等于已授权改契约**；VLA 切片仍须走新 ADR。§3 要求 EDITOR/REQ 把卡面 `:9` 对齐到当前排期，而不是引用过期窗口。

### 1.3 J-3：A 现文本的闭合材料不完整（即便方向可再议）

- **可复用的基础确实存在**：`docs/memory-model.md:93` 规定 core 分配失败「必须 `abort()`」；`test/memory/sh155_oom/run.sh:1-10` 有 `malloc`/`realloc` 注入框架；claim 也明确写了 `malloc` 返回 `NULL` → `abort()`。就「失败面」而言，claim 的方向是把 `ct_str_emit` 接到已经签收的 abort 语义上，可设计（加入 `docs/memory-model.md` §5 OOM 表一行 + 一条注入探针），并非无解。
- **但在 HEAD 上尚未闭合**：`docs/memory-model.md:99-110` 的 OOM 表没有 print/stdout/`ct_str_emit` 行，`test/memory/sh155_oom` 也不覆盖 `ct_str_emit`（`verify` J3-B-4）；`test/` 下没有 heap fallback 夹具（J3-B-5）。这些是 A 落地时必须提交的内容，不是现状。
- **claim 的 E4 有实质错误**：E4 写「golden 只含 `#include "Str.shim.h"`/调用名，不含 shim 函数体，预期不变（`38_error_try.c` 只出现调用引用）」。本席核对：`test/goldens/ast/38_error_try.c` **完整嵌入了 shim 内核体**——`char view[n + 1]` 在 `:986`、`vfprintf(stdout, view, ap)` 在 `:991`、cap 与 raw 分支在 `:982`；`selfhost/check-goldens-ast.sh:106` 对 golden 与产出做 `cmp -s`，所以 A 一旦改内核体，`38_error_try` **必须重钉**，`test/probes/p85_corpus_sha.tsv` 中该行也需重钉（counter E4 此处正确）。claim 的「golden 预期不变」会使 A 的提交在 `check-goldens-ast` 必红，E4 的改动清单不完整。
- **需要保留的既有断言**：`test/ast/lang30_print.sh:83` 的「`ct_str_emit` 体内无 `malloc`/`free`」必须改写（claim 已列）；`lang30:43` 只扫方法体，不受 A 影响；`test/ast/lang35_print.sh:96-100` 的签名与 `:470-478` 的 cap/raw 在不改签名、不改 32 KB 边界的前提下**不需要改**（claim 此处正确；counter E4 把这两项列为必须改是过度）。A 的「保留 32768 raw 边界、数据通道零分配」是正确的不变量。
- 另外 claim 未列的两处小债：`lib/core/Str.shim.h:39` 的文件头仍写「Nothing allocates」，`:11-15` 仍以已删除的 `Str.printf`/`String.printf` 描述入口；A 落地时需同步，否则文档与实现再次漂移。
- **小结论**：J-3 对 A 现文本不成立——失败面可设计但未落盘，且代价表低估了 golden/p85 与复核面。这不等于方向永久错误；若将来重开，§4 是完整清单。

### 1.4 J-4：B 只能登记，不能谎称关闭

- **已登记**：VLA 的 `-Wvla`/MSVC/小栈不兼容写在 SH-192:26，来源是 D-098:27 的 pass-3 并入；缓解措施是 `CT_STR_EMIT_STACK_CAP 32768` 与 `>=cap` 走 raw `fwrite`（`lib/core/Str.shim.h:54-60,154-160`）。`lang35_print.sh` 的 J8 边界夹具为绿（claim/counter 一致）。
- **真实暴露面**：VLA **构造**并不只在直接包含 shim 的 C 里；任何使用 `print`/相关 shim 内核的 Ct 程序，生成 C 都会带上完整内核体（`38_error_try.c:986`），因此严格非 GNU / `__STDC_NO_VLA__` / MSVC 目标仍会拒绝。生成路径的内核调用是 `ct_str_emit_raw` 的常量 `"%.*s"`，`sizeof("%.*s")-1 = 4`（`lib/core/Str.shim.h:180`；注意 counter 多处以 `n=3`、`view[4]` 表述是算错了，实际是 `n=4`、`view[5]`），所以 32 KiB 大 VLA 在 Ct 生成路径上不可达、栈风险被压到很小，但 VLA 声明本身不绝迹。
- **门禁现状**：`test/`、`tools/`、`.github/` 中没有 `-Wvla`/MSVC 门禁（`verify` J4-A-3）；`selfhost/check-warnings.sh:8,55` 用 `-Wall -Wextra -std=c99`，本席实测 `-Wall -Wextra` 不启用 `-Wvla`，故当前 check-warnings 仍绿；`docs/planning/requirements-pool.md:731` 明写不做 MSVC 映射、平台为 Linux/macOS 的 `cc`。所以 A 所称的「硬失败」只发生在自选的 `-Wvla -Werror` 组合下，不是当前 CI 门禁；但 `__STDC_NO_VLA__`/MSVC 目标的风险真实存在，且按卡验收:38 的「非 GNU 严格编译路径可编译」仍未满足。
- **B 的 J-4 结论**：风险已在 SH-192/D-098 登记，并有 cap/raw 缓解，但**未关闭**；本轮不改变源码，因此也不新增门禁。B 的义务是把 §3 的登记写清，并在重开条件出现时重开。

## 2 A / B / C 的取舍

### 2.1 为什么 A 现文本不通过（但方向未被判死）

1. **授权缺位**：D-030/D-036/D-039 均 accepted，D-039 在 D-036 之后仍取栈视图；SH-192 是 open、P3、「宜」，D-098 只是排期与 backlog；没有豁免。A 的交付要动的是 accepted 运行时判据，不是实现内务。
2. **形式不对**：claim 的自述交付是「给 D-030/D-036/D-039 追加 errata」，但 §7.12.1 只允许追加注记且必须 `superseded-by: D-<n>`；本庭的判决也不是对旧 ADR 的原地改写。
3. **闭合材料错/缺**：E4 漏 golden `38_error_try` 与 p85 重钉（已实测必红），OOM 表行与注入夹具尚未落；这些必须在动运行时之前一起设计，否则 J-3 不成立。
4. **与已批排期/取舍相关**：SH-192 现按 D-64（USER 2026-12-22）排在 01-19～01-23（`docs/planning/master-schedule.md:96,135`），并非本轮；D-098 最初的 S7 后队列已被后续用户重锚覆盖，不能当成永恒挡箭牌——但同样，**有窗口不等于有改契约授权**。大 VLA 分支在 Ct 生成路径 n=4 不可达；零堆是 owner 在 LANG-35 S1a 明确选过的取舍。在窗口到来且无新 ADR 时，A 仍不成立；要改应在窗口内先走新 ADR。
5. **不是永久否决**：若用户/所有者要在某个窗口实现，§4 给出最低交付；届时由新的 accepted D-<n> 承担授权，而不是本判决或卡。

### 2.2 为什么 C 不采

C（固定栈缓冲 + 长串 raw 回退）确实同时消除 VLA 与堆，但它把 `1 KiB..32 KiB` 的格式串从「按格式解释」改成「按原始字节」，引入了一个现状没有的第二阈值，且这个断层对直接 C/ABI 调用者可见；同时它同样是对已发布行为的变更，仍需要新决策。用「语义断层」替换「内部控制路径内的分配选择」，代价更大、可观察面更差，本庭不采。

### 2.3 为什么采 B

- 与 J-1 的既有契约一致，不需改 accepted 决策、不需要 new ADR 才能维持现状；
- 对 J-2 的「卡不是授权」给出正确处置：不实施、不删条目、不让卡假装关闭；
- 对 J-4 给出可执行的登记与重开条件，明确「登记 ≠ 关闭」；
- 源码、测试、golden、规范零改动，回退成本为零；把真正的取舍留到有 owner 签收、有失败面设计、有夹具的窗口；
- 代价如实计入：VLA 残留、非 GNU/`__STDC_NO_VLA__`/MSVC 不可编译、小栈直调风险未闭合、卡继续 open。

## 3 B 的执行合同（登记到 SH-192 卡）

> 本节只规定登记内容与 owner；本席未改卡。实施者按权责写入 `issues/selfhost/sh192-codegen-hygiene-backlog.md`，并在归档记录中引用本判决。

### 3.1 SH-192 卡追加处置记录（建议原文，日期 2026-12-27）

> **VLA 切片（2026-12-27，EDITOR battle/sh192-vla-policy 判 B）**：`lib/core/Str.shim.h:159`
> 的 C99 VLA 本轮**不实施改造**；`CT_STR_EMIT_STACK_CAP=32768`、`n >= cap` 走 raw
> `fwrite`、数据通道零分配与内核签名均不变。该条目的处置为 **「需新决策（新 ADR）」**，
> 不是「已完成」，也不是永久「不实施」；不得从卡面删除。卡片保持 **open**。
> 验收 `:38` 的「非 GNU 严格编译路径可编译」**不因 VLA 项闭合**；本轮不把 VLA 纳入
> 关闭条件。将来是否改 heap fallback，须先有新的 accepted D-<n>（含失败面、夹具、
> golden、回退），不得以本卡或 battle 判决直接改运行时。

- **owner**：SH-192 owner（DEV）落盘该记录；EDITOR/REQ 复核；REVIEW 在后续复核时确认记录存在。
- **卡面字段**：`:6` 的 `P3`、`:7` 的 `open` 保持；`:26` 的「宜 1 KiB 栈 + malloc 回退」**保留原文**（历史建议），但在其后加指向本判决的注记，明确「方向保留、未授权、待新决策」。
- **验收口径**：`:38` 的通用验收不变，但在 VLA 记录未闭合前，VLA 的「非 GNU/小栈」残余按 §3.2 登记，不得用卡关闭来声称该风险已消除。
- **排期对齐**：`:9` 的 `04-27～05-08` 已落后于 `docs/planning/master-schedule.md:96,135`（D-64，USER 2026-12-22：SH-192 提前到 `01-19～01-23`，原窗腾空）；由 **EDITOR/REQ** 把卡面 `:9` 对齐到当前排期（或给出新的书面窗口）。窗口变化不改变本判决对“需新 ADR”的要求。

### 3.2 残余风险登记（就地写在 SH-192「残余风险」小节，或在卡内单独表）

| 字段 | 登记内容 |
| --- | --- |
| 风险 | 生成的 C 中，使用 `print` 的编译单元带完整内核体，含 `char view[n + 1];`（`38_error_try` golden 实测）；`-Wvla -Werror`、`__STDC_NO_VLA__`、MSVC 及小栈 hosted 目标可能拒绝/出问题；直接 C 调用若传 `1024 <= n < 32768` 栈占用可到约 32 KiB |
| 当前暴露 | VLA **构造**存在于所有走该内核的生成 C；生成路径 `ct_str_emit_raw` 的 `n` 恒为 4（`lib/core/Str.shim.h:180`），大 VLA 分支在 Ct 生成路径不可达；直调 shim 的 C/互操作不受此限 |
| 缓解 | cap 32768 + `>=cap` raw fwrite（`:54-60,154-160`）；J8 边界夹具绿（`lang35_print.sh:470-496`）；数据通道与格式回退边界不变 |
| 门禁 | 无 `-Wvla`/MSVC 门禁；`check-warnings.sh` 使用 `-Wall -Wextra -std=c99`，不启用 `-Wvla`；平台范围见 `docs/planning/requirements-pool.md:731` |
| 状态 | **已登记、未关闭**；不应报告为已满足卡验收:38 |
| owner | SH-192 owner（DEV）维护登记；风险取舍由 EDITOR/REQ 决定；实现由 DEV 在新 ADR 下承担 |
| 重开条件 | ①出现新的 accepted D-<n> 授权 heap fallback；②支持目标新增要求无 VLA（或 CI 引入 `-Wvla`/MSVC 门禁）；③证据显示生成路径出现运行时 `n >= 1024`；④SH-192 窗口/平台范围变化且仍无决策；⑤用户明确指令 |
| 默认规则 | 在上述重开条件出现前，B 持续有效：保持零堆 VLA、卡片 open、不自动关闭；若 SH-192 窗口到期仍无新决策，也不得静默把 VLA 风险删掉，必须在本卡保留该登记 |

- **不得计入已关闭**：`issues/selfhost/sh155-oom-policy.md` 的 OOM 协议没有 `ct_str_emit` 行；本轮也不新增（因为不改运行时）。如将来 A 落地，才按 §4 加行与夹具。
- **链接**：卡内记录加 `[battle/sh192-vla-policy](../../battle/sh192-vla-policy/verdict.md)` 相对链接（从 `issues/selfhost/` 到仓根 `battle/`）。

## 4 若将来重开 A：最低交付清单（本节不是本轮授权）

> 这是给下一场决策/施工的检查表，列明 claim 漏掉和未闭合的部分；在获得新 D-<n> 前不得据此施工。

| 类别 | 交付物 | owner |
| --- | --- | --- |
| 决策 | 新的 `docs/decisions/D-<n>.md`（accepted）：把 `ct_str_emit` 的格式视图分配从「零堆栈 VLA」改为「1 KiB 栈 + `malloc` 回退、NULL→abort」，保留签名、32768 raw 边界、数据通道零分配；REQ 起草，EDITOR/REVIEW 及被修订决定的签收层按 §7.12 签收 | REQ + EDITOR（+ 需要的 REVIEW/USER） |
| 旧决定 | 对 D-030、D-036、D-039 只追加 `## 追加注记`：`superseded-by: D-<n>`、`date`、`what-changed`（三字段非空，`docs/spec/ai-coding-workflow.md:1031-1043`）；不原地改 `verdict/criteria/rationale/invalidation` | REQ/EDITOR |
| 运行时 | `lib/core/Str.shim.h`：`n < 1024` 固定 `char view[1024]`（含 `'\0'` 空间边界核对）；`1024 <= n < 32768` 用 `malloc((size_t)n+1)`，`NULL`→`abort()`，`vfprintf` 后 `free`；保留 `:180` 的 `"%.*s"` 常量与 `:60` 的 cap；同步 `:11-15`、`:39` 的陈旧注释 | DEV（lib/core） |
| OOM 契约 | `docs/memory-model.md` §5 OOM 表加「`ct_str_emit` 格式视图 malloc 回退 → `abort()`」；`test/memory/sh155_oom/run.sh` 增 1 条 sink 回退注入用例（7→8），断言 NULL 路径 SIGABRT(134)、正常路径 rc=0 | DEV + VERIFY |
| 夹具（旧） | `test/ast/lang30_print.sh:83` 改写「内核内无 malloc/free」为「栈优先、仅 1 KiB..32 KiB 回退使用分配、失败 abort」；保留 `:43` 的方法体无分配断言 | DEV/VERIFY |
| 夹具（新） | 新 `test/ast/p192_vla.sh`：`cc -std=c99 -Wall -Wextra -Wvla -Werror` 编译通过；`<1024` / `1024` / `32767` / `32768` 边界；注入 OOM 时 SIGABRT；`grep -c 'char view\[' == 0` | VERIFY（或 DEV 出红证） |
| golden | **必须**重钉 `test/goldens/ast/38_error_try.c`（内核体在 `:982-991`）；`test/goldens/codegen/match_adt.c`、`greeter.c` 只含 `#define CT_STR_EMIT_STACK_CAP`（cap 未变则不重钉）；`test/probes/p85_corpus_sha.tsv` 重钉受影响行（含 38 行） | DEV |
| 文档 | 中文 §4.78 加一句 sink 分配/失败委托 `memory-model` §5（数据通道零分配句不动）；`docs/language-spec.en.md` 同步并清掉已删除 `printf` 成员的陈旧段落；`docs/glossary.md` / `stable-subset.md` / `idioms.md` 若只指数据通道则不改 | DOC/REQ |
| 门禁 | `bash selfhost/check-seed.sh` 两轮逐字节；`bash tools/check-all.sh`；`CT_C_BOUNDARY=allow bash selfhost/check-goldens-ast.sh`；`bash selfhost/check-warnings.sh`；`python3 test/docs/check-docs.py`；`python3 tools/check-battle.py` | DEV/VERIFY |
| 回退 | 单提交 revert 运行时与夹具**不足以**回到旧契约：新 D-<n> 仍生效，回退还必须再出一份取代决定（或追加注记 `superseded-by`），把失败面/golden/p85 一并恢复；顺序为先回退运行时再撤回决定，或同一签收批次一起做 | REQ/EDITOR/DEV |

- **绝不接受的做法**：只把 `malloc` 塞进 shim 而保留 `lang30_print.sh:83` 旧断言（必红）；只改 shim 不改 `38_error_try` golden（`check-goldens-ast` 必红）；只改实现不改 OOM 表/夹具；只改旧 ADR 结论段落而不走追加注记。
- **claim 仍正确的三点**（将来直接沿用）：保留 32768 raw 边界与 `lang35` J8（`:470-496`）；数据通道零分配不动；`lang35` 的签名（`:96-100`）不需要改。

## 5 证据复核与双方事实修正

- **本席独立核对**：`lib/core/Str.shim.h:180` 的 `sizeof("%.*s") - 1 == 4`；`test/goldens/ast/38_error_try.c:982-991` 确实内嵌完整内核体；`selfhost/check-goldens-ast.sh:106` 用 `cmp -s` 比较；`-Wall -Wextra -std=c99` 不触发 `-Wvla`；`issues/selfhost/sh192-codegen-hygiene-backlog.md:26/:38/:42-43/:92` 存在；`docs/planning/requirements-pool.md:731` 的范围外声明存在。
- **反对席（counter）事实错误**：多处写生成调用 `n=3`、`char view[4]`；正确是 `n=4`、`char view[5]`（`Str.shim.h:180`）。其 J2/J4 的「大 VLA 在生成路径不可达」结论不变（常量 n=4 仍远小于 1024）；但矩阵数字应以 4 为准。
- **反对席过度要求**：counter E4 说 `lang35_print.sh:96-99/:470-479` 需跟着改；在 A 保留签名与 cap/raw 的前提下不需要改（claim 正确）。
- **主张席（claim）事实错误**：E4 说 golden 不含 shim 函数体、预期不变；实测 `38_error_try.c` 含完整内核体，必须重钉。这是 A 的 J-3/E4 未闭合的实质证据。
- **主张席的程序问题**：把「追加 errata」当作改旧 ADR 的形式，与 §7.12.1 A-1…A-3 不符；正确形式是新 accepted D-<n> + 追加注记 `superseded-by`。
- **证据边界**：`verify.json` 的 `environment` 写明 `binary` 为 `/tmp/sh192-ct-ast`、`generated_at` 2026-12-27；本席未重跑全部夹具，已用源码/金样与命令做交叉核对。MSVC 不可在本机实测（范围外）；`-Wvla -Werror` 的失败只在自选开关下成立，非当前 CI 门禁。
- **未验证且不冒充**：A 落地后的实际行数、p85 受影响行数、golden 重钉后的 diff；这些须在新 ADR 施工时以红/绿灯证据给出。

## 6 生效范围、失效/重开条件

**生效范围**：仅 `battle/sh192-vla-policy` 所争的 SH-192 VLA 切片，以及它在 SH-192 卡上的登记。范围外不得引用本判决；不得据本判决改 `lib/core/Str.shim.h`、`test/**`、`docs/**`、`issues/**` 的现有文本（登记动作按 §3 由 owner 执行）。本判决不改变数据通道零分配、签名、`CT_STR_EMIT_STACK_CAP=32768`、`>=cap` raw 路径、版本号、导出符号、ABI 或 seed。

**重开/失效条件**（任一成立即须重开一场或由 EDITOR 新裁）：

1. 出现新的 accepted D-<n>（含 `superseded-by` 追加注记），明确允许 `ct_str_emit` 的 heap fallback，并给出失败面/夹具/golden/回退；此后 J-1/J-2 失分，应按 §4 转 A。
2. 支持目标新增要求无 VLA，或 CI 加入 `-Wvla`/MSVC/`__STDC_NO_VLA__` 门禁并导致当前生成 C 变红；此后 J-4 的「登记即可」不再成立。
3. 观测到生成 C 以运行时 `n >= 1024` 调用 `ct_str_emit`（而非只有 `ct_str_emit_raw` 的常量 4），或用户路径重新出现运行时格式串/长格式串；J-4 紧迫性上升。
4. SH-192 窗口到期且平台范围/目标发生变化，仍无新决策；不得继续以「等新决策」无限拖延而不更新登记。
5. 用户或所有者明确指示改变零堆契约；按其新裁，不沿用本判决。

在上述任一条出现前，B 有效：SH-192 VLA 项保持 `open`、状态「需新决策」，`Str.shim.h:159` 不动。

## 7 归档前置（非实体判决）

- 按 `docs/spec/ai-coding-workflow.md:954-958`，T4 的 `verify.json` 需在 `verdict.md` 存在时包含非空 `checks` 矩阵（`tools/check-battle.py` 明确校验）；当前 `verify.json` 只有 `criteria`、没有 `checks`。本席按边界未改 `verify.json`（会越权改动证据席产物），需证据席/调度方补 `checks` 后再跑 `bash tools/battle.sh check sh192-vla-policy` / `close`。
- 本判决不新造 D-<n>，也不改任何既有 D-030/D-036/D-039；若归档需要记录本轮处置，由 REQ/EDITOR 按 §7 决定是否新开一份 accepted 决策（引用本判决），开与不开都不得删除 SH-192 的 VLA 登记。
- 本席未 commit / push；未改 `claim.md`、`counter.md`、`verify.json`、源码、卡、主规范。
