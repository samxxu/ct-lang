判决：条件通过（A′）——采 A 的站点级 `ct-d2` 标签方向，但必须按本判决修正；A 现文本、B、C 均不通过。D2 在 §6 的关闭前置全部落盘前不得关闭。

# battle/sh195-d2-tags 裁判判决（EDITOR）

- HEAD：`784bda1ad`；依据：`question.md`、`claim.md`（DEV）、`counter.md`（REV）、`verify.json`（E-1…E-13；本席复核见 §7）。
- 三席：proposer=DEV、opposition=REV、judge=EDITOR。本席只写 `verdict.md`；未改源码、卡、主规范、claim、counter、verify，未 commit/push。
- 结论：`A′` 是 A 的修正版：**站点标签 + 明确 hybrid 的 `libc-ratchet` 门禁 + B/C 第二 pin 的同步不变量 + census 更新 + REQ/EDITOR 的 D-109 正式勘误 + SH-230 五信号重跑裁定 + 可实施的站点扫描器/负例契约**。它保留 D-83 的站点级方向，不新增顶层硬门禁；但不接受 A 的现文本，也不采 B、C。

## 1 J-1…J-5 逐条判定

| ID | 现 A 文本 | A′ 修正后 | 判定依据 / 必要条件 |
| --- | --- | --- | --- |
| J-1 | **不成立** | **成立**（以 D-109 勘误生效为条件） | 当前 18 处实测 **B=7、C=11**、A14 已清且不重叠（E-2/E-3；本席复核为 `total=18 B=7 C=11 other=0`）。D-83 原文写 B 7/C 10、A14+B7+C10=31，却称“32 处”：B 显式只列 6 个，漏 `Module.h.ct`（D-83 时点 `2802`，现 `2792`）；C 显式列 10 个，漏 `PkgIndex.type.ct:44`。勘误后 `A14+B7+C11=32`，J-1 才成立。 |
| J-2 | **成立（方向）** | **成立** | 标签是 `/* ct-d2: B\|C -- <≥8 字理由> */` 的注释；`strip_comments_and_literals` 会剥掉，故不改变 libc/charstr/SH-230 计数（E-9/E-11）。但现有 `free_fn_check.labels_for` 是函数头语义，**不得复用为站点解析器**；必须新增调用位点扫描器（见 §5）。 |
| J-3 | **不成立（HEAD 未实施）** | **成立**（以实施并交付红/绿夹具为条件） | verify E-12/E-13 明确：HEAD 无 `ct-d2` 标签、无站点门禁；J-3 在本轮未被演示。A′ 必须实现 §5 的门禁、负例/正例、B/C pin、`--selftest` 与 `tools/check.sh` 既有接线；这些落盘前不能把新方案记为绿。 |
| J-4 | **成立（按本判决解释）** | **成立** | SH-230 五信号当前为 `63/32/2156/0/0`（E-9/E-10）。本判决把 D-83 的“SH-230 度量同步”解释为：标签/注释改动后重跑五信号并保持该 pin；**不新增 D2 指标**，也不得用 `--write-baseline` 重钉来掩盖变化。若任一信号变化，方案不成立（§3.4）。 |
| J-5 | **不成立（现文本缺项）** | **成立**（按 §3—§6 的 A′ 合同） | 现 A 漏 census、第二 pin 无同步不变量、D-83 勘误无正式授权、hybrid 门禁语义未声明。A′ 将其全部列为实施/关闭前置；成本增加一个 census 文件与一个同步写路径，但源码行为仍为零变更（§6）。 |

**总体：A′ 条件通过。** J-2 成立的是标签方向和语法；J-1/J-3/J-5 对 A 现文本不成立，是因为其缺项必须由 A′ 补齐，而不是方向错误。J-4 的解释是本判决的明文裁定。

## 2 A/B/C 明确裁定

- **A 现文本：不通过。** 不能按 claim.md 当前文本直接实施并宣称通过，理由就是 J-1/J-3/J-5 的缺项 **census 遗漏、第二 pin 无同步不变量、D-83 勘误无授权、SH-230 解释未裁定、hybrid 门禁未声明**。
- **A′（修正版）：条件通过。** 站点标签 + 站点扫描器 + 明确的 hybrid `libc-ratchet` + 每单元同步 pin + census 更新 + D-109 勘误。实施合同见 §4—§6；D2 关闭前置见 §6。
- **B（函数级 `ct-free`）：不通过。** `free_fn_check.labels_for` 只扫函数头/上方；D-83 要的是 18 个调用位点。B 既不能逐位点表达，也不能给出 B/C 分类计数。
- **C（纯文书）：不通过。** 没有“新增未标记 `realloc`”的站点红证；`libc-ratchet` 的现有 total 只降 pin（E-1）无法代替 D-83 的 tagged-exception。
- **D-83 勘误：事实同意，但必须另出正式勘误。** 本判决不是修改 USER 已批 D-83 的授权本身；正式修订由 **REQ + EDITOR 的 D-109** 共同签收（§3.3）。DEV 不得单方改写 D-83；本判决只提供事实/建议文本。

## 3 counter 五缺口的逐项裁决

### 3.1 census：必须更新，由现有 g1 检查

**结论：必须随标签行更新。** `lang73_census.py:133` 的 `lines` 是原始行数 `raw.count("\n") + 1`，`:175` 只收 `.h.ct`；`tools/check.sh:92` 在 g1 内执行 `--check-expected`，`selfhost/check-all.sh` 调 g1。因此 claim 的“g1 不变/check-all 仍绿”在未更新 census 时是**事实错误**（counter 正确）。

A′ 要求：采用 §4 的上方单行标签时，必须更新 `tools/gates/lang73-census.tsv` 的 4 行：

| 文件 | 当前 lines | 标签行数 | A′ 后应为 |
| --- | ---: | ---: | ---: |
| `build/AmalgamWriter.h.ct` | 3053 | 1 | 3054 |
| `pkg/PkgText.h.ct` | 413 | 1 | 414 |
| `source/Sh.h.ct` | 489 | 3 | 492 |
| `grammar/ParseSupport.h.ct` | 2452 | 1 | 2453 |

（当前行数经本席查询 `tools/gates/lang73-census.tsv` 复核；其余 12 个站点在 `.type.ct`，不入 census。）census 的更新是现有 g1 的硬要求，不新建门禁；实施时必须把 `bash tools/check.sh g1` 纳入验收。当前 claim 的 E4 未列这份成本，A′ 在 E4/实施清单中必须列入。

### 3.2 第二 pin 与 libc pin：允许第二 pin，但必须有同步不变量；不另立顶层门禁

**结论：保留 `d2-tags-baseline.tsv`，但 A′ 采纳且强制以下契约；不采“第二 pin 可独立编辑”的现 A 行为。**

1. `d2-tags-baseline.tsv` 按单元记 `path<TAB>B<TAB>C`，当前 pin 合计 **B=7、C=11**；`libc-ratchet-baseline.tsv` 的 `realloc` 列仍为总量 pin，合计 **18**。
2. 门禁对每个被扫描单元强制：
   - `B_unit + C_unit == rows[rel]["realloc"]`（实际 clean `realloc` 数）；合计 `7+11 == 18`；
   - 每个 clean `realloc` 位点恰好一个合法标签；每个标签恰好附着一个位点；
   - `d2` pin 的每单元 `B+C` 与 **libc pin 的 realloc 列**一致；两 pin 的总额一致；
   - 任一单元的回涨、标签缺失/重复/非法/游离、pin 与实测不一致均红。
3. **写路径单一同步**：不得保留“只写 `d2` pin”或“只写 libc pin”的正常路径。A′ 要求一个原子同步写命令（建议把现有 `--write-baseline` 扩展为同时写 libc 列与 d2 pin；若保留 `--write-d2-baseline` 名称，它也必须同时重写 libc 的 realloc 列和 d2 pin）。该命令拒绝任一 pin 回涨；B/C→Vec/D3 转换后一次收缩两个 pin，禁止漂移。
4. **批准的回涨路径**：`--write-baseline`/`--write-d2-baseline` 永远拒绝自动回涨。确需 B↔C 重分类或增加挂账时，必须由 REQ+EDITOR 的新决定（D-xxx）批准，随后由维护者手动改 pin 并在同一提交引用决定；不存在“无出口的硬墙”，但也不能用写命令绕过。
5. gate 归属：**并入 `libc-ratchet`，但显式声明 hybrid**。A′ 的 `libc_ratchet_check.py` docstring/help/输出必须写明它同时检查：①原有 libc 调用棘轮；②D-2 站点例外账（`ct-d2` + B/C pin）。输出追加 `d2-tags: OK (B=7 C=11)`；`--report` 显示每单元 B/C。`tools/check.sh` 的 `libc_ratchet()` 继续同时执行 selftest 与真实树；`check-all` 仍为 **19 hard gates**。不得把这个第二政策藏在现有脚本里而不声明。若维护者拒绝 hybrid，才退到 A′ 的独立 `tools/gates/d2_tags_check.py` + 第 20 个 hard gate；B/C 仍不采。本判决选择 hybrid，因为它复用同一 Mode 3 扫描并避免新增运行链。

### 3.3 D-83 名单勘误：事实成立，但必须 REQ + EDITOR 的正式 D-109

事实（E-3/E-4/E-5/E-6；本席复核）：

- A 档 14 处已清；当前 18 个 clean `realloc` 恰为 **B7/C11**，与 A 档不重叠。
- D-83 的 B 档写“7 处”却只显式列 6 个（`Arena`、`LModule`、`TModule`、`TBuilder`、`Symbols`、`AmalgamWriter`）；漏列的第七个是 **`Module.h.ct` 的 Unit.dep 行池**（D-83 时点 `2802`，当前 `2792`）。
- D-83 的 C 档写“10 处”并显式列 10 个；实际还有 **`PkgIndex.type.ct:44`**（包索引错误字节缓冲）。因此 C 的计数应为 **11**。
- 勘误后：`A14 + B7 + C11 = 32`，与 D-83 自己写的“32 处”一致；原文 `A14+B7+C10=31` 与“32”矛盾。

授权与闭环：

1. 由 **REQ + EDITOR 共同签收 `docs/decisions/D-109.md`**（D-108 为当前最后一号；若号被占则顺延）。内容至少载明：B7/C11 的正确计数、补列 Module/PkgIndex、A14 已清与不重叠、32 总数、历史/当前行号双列、对 SH-230 同步的解释（§3.4）、对 hybrid 门禁的确认。**EDITOR 以本判决签收事实与建议文本；REQ 必须共同签收；DEV 不单方改 D-83。** D-83 原行是 USER 批的决定，正式勘误走 D-109，不用 battle 判决的一声附注替代。
2. 行号必须双列，避免审计失真的：
   - `Module.h.ct`：D-83 时点 `2802`，HEAD `2792`；
   - `PkgInstall.type.ct`：D-83 时点 `1942`，HEAD `1934`；
   - `PkgIndex.type.ct:44`：D-83 时点与 HEAD 均为 `44`。
3. 闭环文本：在 `docs/planning/task-dispatch-2026-12-13.md:41` 的 D-83 行加**勘误指针/注记**（保留历史原文，指向 D-109；或按 D-109 的正式文本改数并注明原值），并同步 `issues/selfhost/sh195-dogfooding-d2d3d4-remainder.md`、`docs/planning/master-schedule.md:133` 与（如涉及射程说明）`docs/planning/dogfooding.md:40`。D-109 未签前 D-83 文本维持原文，D2 不关闭。若 REQ/EDITOR 认为这项修正超出事实勘误、改变了 USER 批准的范围，则退回 USER 裁定；本席按“仅协调 D-83 自己的 32 枚举”处理，不扩大射程。

### 3.4 SH-230“度量同步”：五信号重跑并保持 pin，不新增 D2 指标

**裁定：** D-83 的“SH-230 度量同步”在本 D2 收口中解释为：

- 标签/注释提交后重跑 `python3 tools/gates/dogfood_adt_check.py .`（或 `bash tools/check.sh adt-signals`）与 `python3 tools/dogfood_metrics.py --print`；
- 五信号保持当前 pin：`synthetic_match_cast=63`、`tag_elseif_chains=32`、`tag_define_copies=2156`、`payload_adt_enums=0`、`payload_match_arms=0`；`tools/gates/dogfood-adt-baseline.json` 不因本次改动重钉；
- 若任一信号变化，视为注释剥离/度量回归，停止提交并修复，**不得**用 `--write-baseline` 或别的方式掩盖；
- **不要求**在 SH-230 五信号中新增 D2 指标。D2 的机器度量就是 §3.2 的 B/C 站点 pin；SH-230 仍只度量 ADT/match 五信号。SH-230 卡已在板（`issues/selfhost/sh230-dogfood-metrics-adt-signals.md`；pin 见 `tools/gates/dogfood-adt-baseline.json`），本判决不重开其设计。

本席认可 verify E-11 的抽样：`/* ct-d2: ... */` 注释不改变五个 ADT 信号；但“抽样不改变”不等于全量通过，实施时仍必须按上述命令重跑并留原文输出。上述解释由 D-109 记录，避免 DEV 单方窄读；若 REQ 主张需要新增 D2 指标，那将是对 D-83 射程的扩展，应另开决定，不能借“SH-230 同步”之名偷偷加入。

### 3.5 标签机制与门禁归属：hybrid 合并，必须显式；扫描器是新实现

**结论：A′ 采 hybrid（并入 `libc-ratchet`），不新增顶层门禁；但必须**：

- 在 `libc_ratchet_check.py` 的 docstring、`--help`、输出、`tools/check.sh` 注释/接线，以及 `test/gates/sh194_libc_ratchet_wiring.sh` 中明确：这是“libc 计数 + D2 站点例外”的**混合门禁**，不再是单一 libc 策略；
- 用**新的站点扫描器**（基于 Mode 3 的 clean `realloc` 站点 + 原文注释块），不得直接调用 `free_fn_check.labels_for`（函数头语义）；
- 保留 `check-all` 19 hard gates 和 `tools/check.sh libc-ratchet` 现有入口；selftest 继续由该入口先跑；不新建 `run_gate`；
- 若审查要求把第二政策独立，A′ 的备选是独立 `d2-tags` 门禁（check-all 20），但会新增接线成本；B/C 仍不通过。本判决选 hybrid，前提是 §5 的显式契约和负例全部落地。

## 4 A′ 实施契约（DEV 可直接执行）

### 4.1 标签语法、放置、检测

- 语法：`/* ct-d2: B -- <reason> */` 或 `/* ct-d2: C -- <reason> */`。类别精确大写 `B` 或 `C`；reason trim 后 **≥8 个 Unicode 字符**，不得为 `TBD`/`TODO`，不得含 `<`/`>` 占位；`--` 后必须存在理由。
- 放置：站点**紧邻上方**的连续注释块中，标签自身为一行；归一句话：**调用行上一行的连续注释块必须包含唯一标签**。本判决收紧 claim 的“跳过空行”规则：标签与 `realloc` 调用之间**不得有空行**；空行使标签成为游离标签。多行块注释可用（每行按 `/*`、`*`、`//` 规范化）；标签必须在注释中，不得出现在字符串/字符字面量；行尾跟在代码后的注释、标签行之外的普通 prose 不识别为标签；标签后不再识别第二个标签。
- 一个 clean `realloc` 位点（Mode 3 后）**恰好一个**标签；零个、两个、非法类别、理由过短/占位、标签未附着任何位点、标签在非 `realloc` 代码上方、标签块跨越到另一站点、标签在 `.m.ct` 以外的方式不附着等全部红。当前树每行至多一个 clean `realloc`；若未来出现一行多个，报错要求拆行。
- 扫描域与 `libc_ratchet_check.py` 完全一致：`selfhost/ct-ast/**/*.ct`，跳过 `.m.ct`。标签必须不包含第二个 `ct-d2:` 或 `realloc(` 子串（防止自指/噪声；理由中的普通英文可以）。
- 站点分类保持当前事实：B=7（Arena:217、LModule:493、TModule:559、TBuilder:506、Symbols:95、AmalgamWriter.h.ct:88、Module.h.ct:2792）；C=11（PkgText.h.ct:169、Cache.type.ct:127、LowerExpr.type.ct:214、PkgInstall.type.ct:1934、ModuleBoundary.type.ct:493、TypeInitRewrite.type.ct:377、Sh.h.ct:72/444/478、ParseSupport.h.ct:1810、PkgIndex.type.ct:44）。A14 不再出现；不得移动其他类别。
- 与 `ct-free` 的关系：`ct-free` 是自由函数例外，`ct-d2` 是 realloc 站点例外；两者标签语法相似但解析器独立，**不**给 `free_fn_check` 增加 `ct-d2` 类别，也不改变 134 个 `ct-free` 例外的计数（E-7）。

### 4.2 门禁、pin、写路径与自检（必须交付）

1. 扩展 `tools/gates/libc_ratchet_check.py`：保持现有 libc 扫描/拒绝/输出；新增站点标签扫描、B/C 计数、`tools/gates/d2-tags-baseline.tsv`（每单元 `path<TAB>B<TAB>C`，合计 7/11），并在默认检查中强制 §3.2 的 per-unit/总量不变量。失败信息需含 `file:line` 与具体原因（0/2 标签、类别、理由、游离、pin 回涨、census 不需要由本脚本检查）。
2. 同步写：将现有 `--write-baseline` 扩展为同时写 libc 与 d2 两个 pin（或提供等价的唯一原子命令）；拒绝任一 pin 回涨；不得存在只写一个 pin 的正常路径。若保留 `--write-d2-baseline` 名称，必须同时重写 libc realloc 列。新增 B/C 重分类回涨路径见 §3.2.4（先审批、手动改 pin；自动写仍拒绝）。
3. `--selftest` 至少增加：无标签红；非法类别红；短理由/`TBD`/`TODO`/含 `<` 红；重复标签红；游离标签红；字符串内 `ct-d2:` 不算标签；多行块注释中合法标签识别；标签与调用之间空行导致红；合法 B/C 绿并报告 `B=7 C=11`；pin 回涨拒绝、同步收缩写入；B/C pin 与 libc pin 不一致红；原有 libc 6 个用例不回归。所有负例在临时树构建，selftest 必须由 `tools/check.sh libc-ratchet` 执行。
4. 接线：更新 `test/gates/sh194_libc_ratchet_wiring.sh`，断言 `--selftest` 仍被 `tools/check.sh libc_ratchet()` 调用且包含 `ct-d2` 用例；保留“删掉 check-all 接线会红”的真实 negative。不得新增 `run_gate`/第 20 个 hard gate；`check-all` 仍 19。
5. 源码标签：只在 §4.1 的 18 个位点上方各加 1 行；不改可执行代码。另按 §3.1 更新 4 个 `.h.ct` 的 census 行（总量 +6 行）；`CheckDocs`/`lang73_census` 的验收在 check-all 的 g1 中。
6. 文档与证据：更新 `issues/selfhost/sh195-dogfooding-d2d3d4-remainder.md`（B7/C11、pin、D-109 链接、SH-230 重跑输出）、`docs/planning/master-schedule.md:133`（删除 tags/SH-230 待落，写清 B7/C11 挂账 pin）；D-83 勘误按 §3.3；如需要，`docs/planning/dogfooding.md:40` 仅加链接。不得在未授权前改 D-83 的原始数字。

## 5 后续维护与 owner

| 对象 | owner | 维护/变更规则 |
| --- | --- | --- |
| 18 个 `ct-d2` 站点标签、B/C pin、census 行 | **DEV（SH-195/D2 owner）** | B/C 位点转换成 `Vec`/D3 时删除标签，并用 §4.2 的同步写一次收缩两个 pin；只降不升。 |
| `libc_ratchet_check.py` 的 hybrid 逻辑与 `--selftest` | **tools 线 DEV（SH-194 维护者）** | 任何改门禁语义的提交必须同步更新本判决要求的输出/docstring/负例；check-all 仍 19。 |
| B/C 分类、D-83/D-109 勘误、任何 pin 回涨 | **REQ + EDITOR 共同批准**；DEV 落盘 | 新决定/ADR（编号顺延）引用本判决；自动写命令永远拒绝回涨；DEV 不自行改 D-83。 |
| `test/gates/sh194_libc_ratchet_wiring.sh` 接线 | **DEV/tools**；EDITOR/REV 复核 | 保留 selftest 与真实树入口；删接线必须红。 |
| 后续 D2 关闭文书 | **DEV 提交证据；REQ/EDITOR 签收；REV 复核** | 见 §6；D3/D4 仍归 SH-195 余下窗口。 |

## 6 D2 关闭条件（是否阻塞）

**是，以下全部落盘前 D2 不关闭**（当前 HEAD 尚未落盘任何本文的 A′ 项）：

1. 18 个站点标签与 `d2-tags-baseline.tsv` 合计 **B=7/C=11**，并通过 §3.2 的 per-unit/总量不变量与负例/正例自检；
2. `tools/gates/lang73-census.tsv` 的 4 个 `.h.ct` 行更新，`bash tools/check.sh g1` 通过；
3. `libc-ratchet` hybrid 的 docstring/输出/接线声明与 §4.2 同步写路径落地；
4. SH-230 五信号全量重跑，保持 `63/32/2156/0/0` 且 pin 不重钉（D-109 记录本解释）；
5. **D-109** 由 **REQ + EDITOR** 签收，包含 §3.3 的 B7/C11、两处补列、双行号、32 总数与 SH-230 解释；D-83 行/卡/排期同步；
6. 完整 `bash tools/check-all.sh` 为 **19 hard gates green**（含 g1/census、libc-ratchet、SH-230 接线与种子门禁），源码行为无变化。

这些条件满足后，D2 的 **A14 已清 + B7/C11 挂账**即可按 D-83 口径收口；不必等 B/C→Vec 的后续转换（它们是挂账，不是 D2 关闭障碍）。SH-195 **整卡**仍因 D3/D4 保持 open。若 D-109 未签或上述任一条件不满足，D2 保持 open，不得以“check-all 绿”或“标签已加”单独宣称关闭。

## 7 本席复核与证据边界

- 本席独立复核：当前 clean `realloc` 扫描 `total=18 B=7 C=11 other=0`、B/C 候选无缺失（18=7+11）；census 四行当前值 3053/413/489/2452；`tools/check.sh:92` 的 g1 census 调用、`:160-166` 的 libc-ratchet 入口、`selfhost/check-all.sh:171-172` 的接线、`free_fn_check.py:51-74` 的函数头标签语义、`lang73_census.py:133/171-179` 的 lines 计量均已读取核对。
- verify 的边界（不伪造为已通过）：E-12/E-13 证明 HEAD **没有** `ct-d2` 标签/站点门禁，J-3 红/绿在该 seat 未演示；verify 未跑完整 check-all。本判决是对 A′ 的**条件设计裁定**，不是对尚未实现的标签/门禁的绿灯证明。实现后须按 §4.2/§6 重新出红/绿证据。
- 证据 seat 的 E-1…E-13、claim/counter 的 E1…E5 与本席复核共同支持上述事实；本席未修改 `verify.json`、claim、counter、源码、卡或主规范。
