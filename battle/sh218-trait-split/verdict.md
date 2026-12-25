判决：B —— 关闭 SH-218 为「已由 LANG-73 形态 + D-39 裁定解决」；但须按 §3 改写卡面验收（旧「15 个拆分件/PkgStore 完整拆开」字面未做，不得宣称已满足），并按 §4 补一条 `trait` 签名引用宿主类型的专用环夹具与触发/owner 后，再由 REQ/EDITOR 落盘关闭。不采 A（不拆 PkgStore、不改源码/seed），不采 C（不保持 open 等第二实现）。

# battle/sh218-trait-split 裁判判决（EDITOR）

- HEAD：`7cac64fe8`；依据：`question.md`、`claim.md`（DEV，方案 B）、`counter.md`（ARCH，推荐 C / B'）、`verify.json`（E-01…E-13）。
- 三席：proposer=DEV、opposition=ARCH、judge=EDITOR。
- 本席只读源码/卡/规范与临时夹具；只写本目录 `verdict.md` 与 `verdict.matrix.md`；未改源码/卡/规范，未 commit/push。

## 1 逐条判据判定

| ID | 判据 | 判定 | 主要依据 |
| --- | --- | --- | --- |
| J-1 | FieldRowOps/Field 破环方案确已落并自举 | **成立** | E-01（`Field.type.ct`、`FieldRow.trait.ct` 存在；2 个 impl 在 `Symbols.type.ct:573/979`）、E-02（本席在 HEAD 复核的两轮 `check-seed` 逐字节，exit 0） |
| J-2 | PkgStore 及其他单实现 trait 按 D-39 内联，不再需要拆分 | **成立**（限定生产口径） | E-03（PkgStore 两个 trait 各恰 1 个 impl）、E-05（selfhost 180 个 trait 声明中仅 `FieldRowOps` 有 2 个 impl）、E-08（D-39 原文）。`git ls-files '*.trait.ct'` = 3：生产 1 个（FieldRow）+ 测试夹具 2 个（Named、ReadsBase），见 E-04 |
| J-3 | 「一文件一 trait」与循环 import 硬错都仍在 | **成立** | E-06（两 trait 的 `.trait.ct` 在 build/check 均 exit 1 且报 `exactly one trait`）、E-07（最小互 import 报 `circular import`，无环对照 exit 0）、E-10（`Parser.h.ct:6146-6160`、`Module.h.ct:707-716`）；另有 N6 与 `check-ast` 环回归锁定（§2.2） |
| J-4 | 选 B/C 后不丢失未来多实现 trait 的破环保护 | **成立**（关闭前须按 §4 补专用夹具） | E-11（仅 `test/` 的扫描，不能作为「无回归」的结论）、E-13（Field 破环模式与文档）；本席复核 `selfhost/check-ast.sh:5328-5419` 已有 4 条循环 import 负例 + 1 条 diamond 正例，`selfhost/check-all.sh:134` 接线。缺的是 `.trait.ct` 签名→宿主 `.type.ct` 这一形的专用夹具，按 §4 补 |
| J-5 | 旧验收口径（PkgStore 完整拆分/15 拆分件）如何处理，卡状态走哪条 | **成立（采 B 的处置路径）** | E-09：卡仍 `status: open`、验收段 :71-73 仍是旧字面；claim 已承认未字面完成，本判决不记载为已完成。旧前提已被 `docs/reviews/2026-12-17-trait-usage-survey.md:56` 与 `docs/planning/lang73-symbols-split.md:329` 撤回（正解 1）。关闭路径见 §3、§7 |
| J-6 | 若 A：剩余成本与是否违背 D-39/D-37 | **成立（A 被排除）** | E-12（`PkgStore.type.ct` 890 行、4 个 selfhost 文件 import、selfhost 180 个 trait）；E-03/E-08（两个 trait 均单实现，A 直接违背 D-39「单实现=固有 impl」；D-37 折叠还会再删）。A 至少 3 个新文件 + 1 个改动文件 + seed 重签重跑 |

**整体结论：B 成立（upheld）**。J-1…J-6 均成立；J-4 的剩余缺口与 J-5 的旧字面改写按本判决 §3/§4 作为关闭前置条件落盘。B 不是「旧验收字面已达成」，而是「旧前提被撤回、旧口径改写为已落事实 + 未来触发」。

## 2 理由

### 2.1 B 的事实基础成立，A 的事实前提已被撤回

- `Field.type.ct` 与 `FieldRow.trait.ct` 是把 `Field` 从 `Symbols` 外提后解开 `FieldRowOps` 环的既成事实；`FieldRowOps` 是排除注释后全仓唯一有 2 个真实 impl 的 trait（E-01、E-05），两轮 `check-seed` 在 HEAD `7cac64fe8` 逐字节通过（E-02）。
- PkgStore 的两个 trait 各恰 1 个 impl 且内联在 `PkgStore.type.ct`（E-03）；按 D-39 与规范 §5「trait 随第二实现诞生」，它们本就不该外置（E-08）。旧验收点名的「15 个拆分件/PkgStore」是旧计数口径（把文件内 impl 数当成每个 trait 的实现数）；普查结论是「唯一应拆的 trait = FieldRowOps，正确数 = 1」（`docs/reviews/2026-12-17-trait-usage-survey.md:56`、`docs/planning/lang73-symbols-split.md:329`）。因此 A 不是「补做」，而是复活一个已被撤回的错误前提，并与 D-39/D-37 直接冲突。
- 旧验收第一条字面确实未做：`issues/selfhost/sh218-trait-split-circular-import.md:71-73` 仍要求 PkgStore 完整拆开并通过两轮自举 + `check-seed`（E-09）。claim 已诚实承认；本判决同样不把它记为已完成，而是按 §3 改写。

### 2.2 对反对席 J-4 关键事实的纠正（本席独立核实）

反对席把 J-4 的核心证据写成「循环 import 无回归测试」：

- counter E1-6 的命令只扫了 `test` 与 `tools`；verify E-11 更只扫了 `test/*.sh`（E-11 注记也写明「仅扫描 .sh」）。两者都没有扫 `selfhost/check-ast.sh`。
- 实际 HEAD 上 `selfhost/check-ast.sh:5328-5419` 已包含 4 条循环 import 负例（`circular_import_2`、`circular_import_3`、`circular_import_m_h`、`circular_import_self`）和 1 条 diamond 正例；负例都断言非零退出、非 139 崩溃、且 stderr 含 `circular import: '...' imports '...'`。`selfhost/check-all.sh:134` 运行 `check-ast.sh`，CI 也运行 `check-all.sh`（`.github/workflows/ci.yml:78/203`）与 `check-ast.sh`（`:253`）。
- 因此「删掉或放宽循环检查，现有硬门不会变红」不成立：上述 4 条负例会变红。claim E4 也明确引用了 `selfhost/check-ast.sh:5328-5405`；这是 counter/verify 的扫描范围漏项，不是 claim 的事实错误。

本席同时采纳反对席的**较窄**成立部分：

1. 现有环回归是 `.h.ct`/`.m.ct` 通用环，没有把「`.trait.ct` 签名引用宿主 `.type.ct` 类型」这一形做成专用夹具；`Field`/`FieldRow` 是生产活正例，不是负例回归。
2. 现有 `.trait.ct` 不是「全仓唯一」：`git ls-files '*.trait.ct'` 为 3 个（生产 1 + 测试夹具 `Named.trait.ct`、`ReadsBase.trait.ct` 2 个，E-04）。「唯一」只在“生产代码、真多实现 trait”口径下成立；`Named`/`ReadsBase` 不是环夹具，不能拿来充当 J-4 保护。
3. B 的触发与 owner 目前只在 claim 的「生效范围与关闭文本（拟写入）」里，卡面尚未落盘（E-09、D-105:71）。所以本判决把「写入卡面」列为关闭前置，而不是把现状记成已完成。

结论：反对席的「无任何回归测试」被证伪；其「缺专用夹具、卡面未落触发/owner」的残余风险成立，吸收为 §4 的关闭前置条件（即 counter 所说的 B'），不再据此无限期保留 open。

### 2.3 为什么不采 A

- 为 PkgStore 的两个单实现 trait 各建 `.trait.ct`，等于违反 D-39「禁止为单实现立 trait」；D-37 折叠批次随后还要删掉它们（D-105:46 附近「折叠仍是 D-37/D-39 终态」），制造待删资产。
- 成本至少：新建 3 个文件（`ShaPaths` 等被引用类型外提 + 2 个 `.trait.ct`）+ 改 `PkgStore.type.ct` 与相关 import，共 ≥4 个源码文件，再重签 seed 并跑两轮 `check-seed`；若按旧「15 件」全拆，会波及 174/175 个单实现 trait（E-12、E-05）。A 还继续保留旧计数口径，不能解决任何当前已存在的问题。

### 2.4 为什么不采 C

- C 与新摄入的「关闭前置条件」相比，只多一个「保持 open」的状态位；B 通过 §3 卡面触发/owner 与 §4 专用夹具已把 C 的实质保护全部吸收。
- 循环硬错已有 4 条负例 + diamond 正例锁定，Field 模式是每次 `check-seed` 都编译的活正例，未来环会在首次构建硬错暴露，不会静默退化；不需要为此永久挂一张 P2 open 卡。
- C 的「等第二实现」并不产生新的信息：D-39 已规定晋升规则，D-41 已把 `DiagnosticSink`/`PkgFetcher` 的晋升排进 LANG-69/SH-209 窗；这些是 §4 的触发点，而不是关闭的障碍。
- 注意：C 的「补保护」不是被丢弃——本判决把它作为 B 的关闭前置（§4），因此这不等于反对席的 J-4 论点被无视。

## 3 SH-218 验收改写（B 落盘文本）

将 `issues/selfhost/sh218-trait-split-circular-import.md` 的「验收」段三条（现 :71-73）替换为以下内容（另将 `status: open` 回写为 `closed`，resolved-by 指向 LANG-73 形态 + D-39/D-37 + 本判决 ADR）：

> ## 验收（B：已落事实 + 未来触发，2026-12-25 EDITOR 裁定）
>
> - **[已落] Field/FieldRow 破环**：`symbols/Field.type.ct` + `symbols/FieldRow.trait.ct`
>   完成全仓唯一真多实现 trait `FieldRowOps`（2 个 impl）的拆分；HEAD `7cac64fe8` 上
>   `check-seed` 两轮逐字节通过（128 `.c` + 130 `.h`）；现有单元行为由两轮固定点固定。
> - **[已裁定] D-39**：单实现 trait 留在宿主 `.type.ct`；`PkgStore` 的两个 trait 各只有
>   1 个 impl，**不拆**。旧验收「15 个拆分件中至少一例（`PkgStore`）完整拆开」的前提
>   已被普查撤回（唯一应拆 trait = `FieldRowOps`，正解 1）；**不得再按旧字面宣称已满足**。
> - **[门禁保留]** 一文件一 trait：`test/gates/lang73_file_types.sh` N6；
>   循环 import 硬错：`selfhost/check-ast.sh` 的 `circular_import_2/_3/_m_h/_self` +
>   `diamond_import` 对照。二者均保留，不放宽 loader 检查。
> - **[未来触发]** 任一 trait 出现第二实现（D-39），或任何 trait 签名引用宿主定义类型时：
>   先按 Field 模式把被引用类型外提到独立 `.type.ct`（如 `XTypes.type.ct`），再拆
>   `.trait.ct`；若外提后仍成环，保持硬错、停止拆分并重新立项。owner=DEV；
>   ARCH 负责变盘点登记与类型外提裁定；复核挂在 SH-209/D-37 折叠窗与 LANG-73 收口。
> - **[专用夹具]** 新增一条 `trait` 签名引用宿主类型的最小环负例 + Field 式破环正例，
>   接入 N6 所在门禁或 `check-ast` 环用例（见本判决 §4）；未落盘前不得宣称 J-4 已闭合。

验收段之外的「现象/根因/可选方向/段 0 实测」保留作历史证据，不删除；若与「15 个」旧计数有关的表述，加一行“已撤回”注记即可，不重写历史。

## 4 保护/夹具、触发与 owner

### 4.1 关闭前必须落盘（B' 前置）

1. **卡面**：按 §3 改写验收三条、写清触发与 owner；`status` 与本判决一致（关闭由 T6/T7 执行，不由本 battle 直接改卡）。
2. **专用夹具（新增 1 组）**：
   - 负例：`Host.type.ct` 定义 `struct H` 并 `use T`，`Host` 同文件 import `T.trait.ct`；`T.trait.ct` 为取 `struct H *` 而 import `Host`。`ct build --emit-c` 必须 exit 1、stderr 报 `circular import: '…T.trait.ct' imports '…Host.type.ct'`（与 claim E1-5 同形）。
   - 正例：把 `H` 外提到独立 `.type.ct` 后，`Host` import 该类型与 `T.trait.ct`，`T.trait.ct` 只 import 该类型；`ct build` 必须 exit 0，且无环。
   - 落点：优先 `test/gates/lang73_file_types.sh`（现 N6 之后），或 `selfhost/check-ast.sh` 环用例旁；必须被 `check-all`/CI 执行。owner=DEV；ARCH 复核形态；EDITOR 核对接线。
3. **文档**：`Field.type.ct` 头部注释与 `docs/planning/lang73-symbols-split.md` §2.7.1 已记录 Field 模式；卡面触发条目必须与之互链（不再只靠隐式注释）。

> 本 battle 的禁止触碰路径含 `test/**`、`selfhost/**`，所以上述夹具与卡面由 DEV/REQ 在独立改动中落盘；本判决只落文本。**它们未落盘前，SH-218 不得 close。**

### 4.2 保留（不得删/弱化）

- `selfhost/check-ast.sh:5328-5419`：4 条循环 import 负例 + diamond 正例。
- `test/gates/lang73_file_types.sh` N6：一文件一 trait（build/check 双路径）。
- `selfhost/ct-ast/symbols/Field.type.ct` 与 `FieldRow.trait.ct`：常驻正例。
- `selfhost/ct-ast/build/Module.h.ct:707-716` 与 `Parser.h.ct:6146-6160`：硬错实现。
- `docs/language-spec.md:2279-2280`（D-39）与 D-37 折叠方向。

### 4.3 触发与 owner

| 项 | 内容 |
| --- | --- |
| 触发 1 | 任一现有 trait 真实出现第二实现（D-39 晋升） |
| 触发 2 | 新建多实现 trait，且其签名引用宿主定义类型 |
| 触发 3 | D-41 已排期的 `DiagnosticSink` / `PkgFetcher` 晋升落地 |
| 触发 4 | 24 个按 Q1 保留的 `.h.ct` 中任一后续需要拆 trait |
| 动作 | 先外提被引用类型到独立 `.type.ct`（Field 模式），再拆 `.trait.ct`；若仍成环，保持硬错并重新立项（新 battle），不得放宽 `Module.h.ct` 检查、不得改 `void *` 降级签名、不得在 `.trait.ct` 内放 `impl` |
| owner | **DEV 实施**；**ARCH** 登记触发对象与类型外提裁定；**EDITOR** 核对卡面/门禁/ADR |
| 复核点 | SH-209/D-37 折叠窗与 LANG-73 收口（claim 原路径）；D-41 晋升窗 |
| 禁则 | 不得把「唯一 `.trait.ct`」写成全仓唯一（生产 1、tracked 3）；不得把 `Named`/`ReadsBase` 当作环保护；不得把旧验收字面写成已达成 |

## 5 实施边界（生效范围）

- **唯一判决 = B**：关闭 SH-218；A/C 均不采。C 的实质保护已吸收为 §4 的关闭前置。
- **本判决生效范围**：仅 SH-218 的验收口径、J-1…J-6 判据、上述两条门禁与 HEAD `7cac64fe8`。SH-220（`Ops` 改名）、SH-209/D-37 折叠、D-105、LANG-73 形态与 D-39 规则均不被本判决改动；范围外不得引用本判决。
- **不得**：改 `selfhost/**`、`lib/**`、`bootstrap/**`、`test/**` 源码/种子/夹具（本 battle 期间）；拆 PkgStore；新增任何生产 `.trait.ct`；修改规范/D-39/D-37；把 `FieldRowOps` 改名（属 SH-220）。
- **T6/T7 落盘**：REQ/EDITOR 按 §7.12 写 `docs/decisions/D-<n>.md`（verdict=upheld，记 B、证据、失效条件、范围），写卡面 §3 文本与 §4.1 夹具后，执行 `bash tools/battle.sh close sh218-trait-split --adr docs/decisions/D-<n>.md` 归档；未完成 §4.1 前不得归档为 closed。
- **回退**：本判决只动文本；删除 ADR/卡面改写并恢复 `issue` 到 `7cac64fe8` 版本即可回退；源码/seed/`.trait.ct` 零改动，回退后 `check-seed` 结果不变。

## 6 失效条件（任一命中即重开，不得继续引用本判决）

1. 未来任一 trait 按 D-39 晋升后，即使按 Field 模式外提类型仍成环（说明 Field 模式不是一般解）。
2. `selfhost/check-ast.sh:5328-5419` 的循环 import 负例或 diamond 正例被删/弱化，或 `check-all.sh:134` 不再运行 `check-ast.sh`，或 N6 不再被运行。
3. 专用 trait-host 环夹具未落盘就关闭 SH-218，或落盘后未接入任何硬门。
4. `Field.type.ct`/`FieldRow.trait.ct` 被回退/绕过，或新代码引入 `.trait.ct` 环而未触发硬错。
5. 把旧验收「15 个拆分件/PkgStore 完整拆分」引用为已满足。
6. 真多实现 trait 的集合不再只有 `FieldRowOps`（第二真多实现出现）而本判决的触发条目未被复核。
7. 24 个按 Q1 保留的 `.h.ct` 开始拆 trait，或 D-37 折叠删掉 PkgStore 的两个 trait 使「内联不拆」的对象集合变化。
8. 全仓 `.trait.ct` 口径被再次误报为「生产 1 = 全仓 1」并据此跳过夹具/触发。

## 7 后续（按序）

1. EDITOR/REQ 落 `docs/decisions/D-<n>.md`（§7.12 字段：争点、判据、claim/counter/verify 索引、判决 B、生效范围、理由、失效条件、影响面）。
2. DEV/REQ 按 §3 改写 SH-218 卡面；按 §4.1 新增专用夹具并接线（独立改动，不在本 battle）。
3. EDITOR 核对后执行 `bash tools/battle.sh close sh218-trait-split`；归档前再跑一次 `bash selfhost/check-seed.sh` 与 `bash selfhost/check-ast.sh`（至少确认环用例/N6 绿）。
4. 触发监控：在 SH-209/D-37 折叠窗、D-41 晋升窗复核 §4.3；若触发，按 Field 模式处理，成环即重新立项。
5. `FieldRowOps` 的 D-37 改名继续归 SH-220，不在本判决内。
