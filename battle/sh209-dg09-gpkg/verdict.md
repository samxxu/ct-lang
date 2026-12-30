# battle/sh209-dg09-gpkg 裁决（EDITOR）

- 争点：DG-09 阶段 II 收口时，唯一残留 `(b)` 定义 `selfhost/ct-ast/pkg/PkgText.h.ct:101` 的
  `pub struct Pkg g_pkg;` 是**另立 ABI D 迁走（A）**，还是**接受 `b=1` 收口并登记明示例外（B）**。
- 裁决日：2026-12-30；裁决席：EDITOR；被裁 HEAD：`0a09fd9b5`。
- 证据复核：本席未采信转述，独立重跑 claim/counter 全部命令，并在 `/tmp/dg09v` 副本上复做
  「删除 `g_pkg` 定义」反例。仓库源码/卡/主规范未改，仅写本文件。

## 0. 判据可证伪性与复核口径

| 判据 | 可证伪？ | 本席采用的判据口径（可机检点） |
| --- | --- | --- |
| J-1 与 D-117 既有口径相容 | 可——文本对照 `docs/decisions/D-117.md` 原文行 | 是否存在既存条款把该方案定性为「不得」；以及其定性是「终态」还是「待裁决」 |
| J-2 ABI/导出符号变化 | 可——`bootstrap/ct-ast/PkgText.h` 的 `extern struct pkg_Pkg pkg_g_pkg;` 出现次数 + `grep -rn pkg_g_pkg bootstrap/ct-ast \| wc -l` | 通过 = 不变（0 导出符号差异） |
| J-3 完成态可机械验证 | 可——四条命令的 `rc`/输出是否能把目标终态与其它状态区分开 | **单条 `--class b` 的 rc 不足以证成**（对 b=1 与 b=0 均 rc=0，已实测），须同时看 `--register diff`、`dg09_tozero_state_check.py` 正例、`test/ast/p209_tozero_state.sh:35,50` 的精确串断言 |
| J-4 代价与风险量化 | 可——文件数、引用数、门禁翻面处数、签字/流程项可逐条点数 | 通过 = 量化数字经实测复核且量级可接受 |

### 本席独立复核（原始输出摘要）

- `python3 tools/check-dg09-scope.py --class b` → `b_mutable_defs=1 baseline=130 ns_stateful_types=5 baseline=26 files=1` / `ratchet ok`，**rc=0**；
- `--register` → `rows=1 scan=1 diff=0`，**rc=0**；`--class a` → `a_mutable_defs=0`，**rc=0**；
- `python3 tools/dg09_tozero_state_check.py --selftest` → `ok (... + g_pkg negative)`，**rc=0**；
- `grep -rn pkg_g_pkg bootstrap/ct-ast | wc -l` → **128**；`grep -c 'extern struct pkg_Pkg pkg_g_pkg;' bootstrap/ct-ast/PkgText.h` → **1**；
- `tools/gates/dg09-b-register.tsv` 唯一数据行 = `selfhost/ct-ast/pkg/PkgText.h.ct	101	g_pkg	3e6d11b8b`；列头为 `file/line/name/snapshot`，**无 exception 列**；
- `docs/design/oo-global-owners.tsv` 第 9 行 `g_pkg ... PkgText.h.ct 101 1 GpkgNs`；
- `tools/pkg_layout_check.py:261-268` 硬要求 `g_pkg` 在 `PkgText.h.ct` 定义一次、且禁 `static struct Pkg g_pkg;`；
- `tools/dg09_tozero_state_check.py:156-157` 正例要求 `pub struct Pkg g_pkg;` 存在，`:197-200` 设负例「删掉即红」；
- `docs/decisions/D-117.md:1` 标题「(a) 清零、(b) 冻结登记」；`:62-64`「**不授权**…seed、`test/**`…不授权迁移 `g_emit`/`g_parse`/`g_pkg`（后者非 `static`、跨单元可见，动它须另立 D）」；`:49` 列出三条硬门禁；
- `docs/decisions/D-117.md:2072-2073`「**待裁决**：…故 `b=0` 不可在本卡达成；本批停在 `b=1` 并登记待裁决」；`:3-4`「签收：EDITOR（2026-12-28）／状态：accepted」；
- `issues/selfhost/sh209-dg09-stage2.md:17`「`g_pkg`…须另立触及 ABI 的 D，本卡不动」；`:71` 验收原文只要求 `(b)` 只降不增、`--register` diff=0、`(a)=0`；
- `test/ast/p209_tozero_state.sh:35` 模式 `*b_mutable_defs=1*baseline=130*ns_stateful_types=5*\ baseline=26*) ok`；`:50` 模式 `*rows=1*scan=1*diff=0*) ok`，由 `selfhost/check-ast.sh:2834` 实跑；
- `/tmp/dg09v` 反例（删 `PkgText.h.ct:101`）：
  - `--class b` → `b_mutable_defs=0 ... ratchet ok`，**rc=0**（**与 b=1 状态不可区分**——counter 指控成立）；
  - `--register` → `rows=1 scan=0 diff=1` + `stale ... PkgText.h.ct:101 g_pkg`，**rc=1**；
  - `pkg_layout_check.py --check --root /tmp/dg09v` → `FAIL g_pkg must be defined once in PkgText.h.ct, found none`，**rc=1**；
  - `dg09_tozero_state_check.py --check` 正例断 `pkg/PkgText.h.ct: out-of-scope g_pkg definition is missing`（`:156-157` 断言；该脚本无 `--root`，按源码路径判，counter 的 `--root` 用法不适用但结论成立）。

复核结论：claim 全部机械事实复现；counter 的三点指控——**J-3 中 `--class b` 单独不可区分收口前后、例外无机器槽位、E4 少算 `test/ast/p209_tozero_state.sh` 与 B 的签字成本——全部成立**。

## 1. 选项 × 判据 矩阵

> 记号：满足 / 不满足 / 无法判定。「（条件）」= 现状不满足，须按第 3 节补强条件落地后才满足。

| 判据 | A：另立 ABI D 迁 `g_pkg` 至 `b=0` | B：接受 `b=1` 收口 + `g_pkg` 明示例外 | 事实依据 |
| --- | --- | --- | --- |
| **J-1 与 D-117 口径相容** | **满足**（须新 D 覆盖被 D-117:62 不授权的 ABI/seed 面） | **（条件）不满足 → 补强后满足**：不违反 D-117:63-64 的授权边界（该句是迁移前置条件，非「禁止保留」），但 D-117:2072-2073 把 `b=1` 定性为「**待裁决**」而非终态，且 D-117:3-4 已 accepted/EDITOR 签收，改口径**必须**一份带 `signer`/`date` 的新 decision 或 D-117 修订记录（AGENTS.md §0.7）；仅写阶段 II 卡正文不足（counter E3-3） | D-117:1、:49、:62-64、:2072-2073；stage2.md:17、:71；p209 夹具 :35、:50 已把 `b=1` 钉为在役期望 |
| **J-2 无 ABI/导出符号变化** | **不满足**：删 `pkg_g_pkg` 导出（`PkgText.h:63` 1 处），6 个 seed C 文件 128 处引用改访问器；`.ct` 侧 7 文件 135 处 `g_pkg` 引用（60+46+16+9+2+1+1）；且 Ct 禁 `T::get()->m()` 链式静态调用（SH-182/SH-210），多为逐点局部绑定。属 D-117:62 明列的「不授权」面，须新 D 才能碰 | **满足**：零源码改动；`grep -c 'extern struct pkg_Pkg pkg_g_pkg;' bootstrap/ct-ast/PkgText.h` = 1；`grep -rn pkg_g_pkg bootstrap/ct-ast \| wc -l` = 128，收口前后逐字节不变 | claim E1/E2；counter A5–A9 复现 |
| **J-3 完成态可机械验证** | **（条件）不满足**：半迁移态被抓（`--register` rc=1、`pkg_layout --check` rc=1、`tozero --selftest` rc=1），但**终态 `b=0` 目前无通过断言**：`--class b` 在 b=1/b=0 都 rc=0（降下去不红），且须同批翻面 **4 处**机检正/负例（`pkg_layout_check.py:261-268`、`dg09_tozero_state_check.py:156-157,197-200`、`p209_tozero_state.sh:35,50`、`dg09-b-register.tsv` 删行 + `oo-global-owners.tsv` 删行），并按 §8.3 每条门禁变更带负例 | **（条件）满足**：**单靠 `--class b` 不成立**（b=1 与 b=0 均 rc=0，已实测），但 `b=1` 终态已被 `p209_tozero_state.sh:35` 的精确串断言（`*b_mutable_defs=1*…`，b=0 会落 `bad "dg09 (b) numbers"`）+ `:50` 的 `*rows=1*scan=1*diff=0*` + `tozero` 正例（`g_pkg` 存在）钉死，由 `check-ast.sh:2834` 实跑。**须保持这组断言不退化为只判 rc**；收口动作本身（纯文档）无门禁可见，须在收口对照表贴命令证据 | 本席 `/tmp/dg09v` 反例；`p209_tozero_state.sh:35,50`；`check-ast.sh:2834` |
| **J-4 代价与风险** | **不满足**：新 D（触 ABI）+ 迁移片（135 处）+ seed 两轮重签（128 处/6 文件 + `p88_metrics`/`.abi.h`/cname 基线重校）+ 4 处门禁/夹具翻面带负例 + ABI 触碰类逐次等 CI（D-120/D-123）；阻塞 `DG09-CLOSE` 与后续队列 | **满足**：源码/门禁 0 改动；代价 = **1 份带签字记录**（新 D 或 D-117 修订，含 `signer`/`date`）+ 阶段 II 卡与 D-117 文本各一处例外登记 + 收口台账；回归面 0（`b=1` 是 `p209_tozero_state.sh` 当前期望，门禁全绿）。counter 指出的两点补正计入：**B 非零文档成本（须签字）**；**A 的机检面是 4 处不是 3 处（漏 `test/ast/p209_tozero_state.sh`）** | counter E4；本席复核 |

## 2. counter 三点指控的逐条处置

1. **J-3 退化（`--class b` 在 b=1/b=0 都 rc=0）**：成立。本席不把 `--class b` rc 当作 B 的完成态证明，改以
   `p209_tozero_state.sh:35,50` 的**精确值断言** + `tozero` 正例 + `--register diff=0` 三条联合作为 `b=1` 终态的
   机检锚点。**补强条件**：B 收口时不得放宽或删除这三条断言（尤其不得把 `:35` 的模式改成只判 rc 或放宽为 `b_mutable_defs=*`）。
2. **「例外登记位」没有机器槽位**：成立。`dg09-b-register.tsv` 只有 `file/line/name/snapshot` 四列，
   `tools/gates/type-level-exceptions.tsv` 属 REF-3b 另一域，`check-dg09-scope.py:20` 的 "One exception" 是扫描语法例外。
   **处置**：B 的例外是**纯文本裁定**，其防扩散不靠专用槽位而靠既有两条硬红——`--register` 集合精确相等（加第二行即红）与
   `--class b` ratchet（b 只降不增）。**补强条件**：例外必须以带 `signer`/`date` 的入库 decision 记录（新 D 或 D-117 修订）
   明确写出 `valid end state = b==1 with g_pkg exception`、行号 `pkg/PkgText.h.ct:101`、register 行与**可逆路径**
   （将来如按 ABI D 迁走 `g_pkg`，在同一提交删 register 行与 `oo-global-owners.tsv` 行）；仅写进阶段 II 卡或
   本 verdict 正文不构成闭合（verdict 需 REQ 或 REVIEW 签收，见 §0.7）。
3. **E4 错算**：成立。A 的机检/夹具面为 **4 处**（含 `test/ast/p209_tozero_state.sh:32-54`，且该夹具目前把
   `b_mutable_defs=1`/`rows=1 scan=1 diff=0` 钉死，迁 `g_pkg` 必须同批翻面并按 §8.3 附红证/负例）；B 的流程成本非零
   （1 份带签字记录，非「1 次零成本文档裁定」）。两者均计入矩阵与结论。

## 3. 唯一结论：**选 B**

**结论**：DG-09 阶段 II 以 `b_mutable_defs = 1`（唯一登记 `selfhost/ct-ast/pkg/PkgText.h.ct:101` 的 `g_pkg`）收口，
`g_pkg` 登记为**明示例外**（跨单元、非 `static`、触 ABI，阶段 II 不迁）。此裁定 **不得**被读作「`b=0` 目标作废」，
仅为本阶段的收口口径。

### 前置与补强条件（B 成立的必要条件，缺一不可）

- **P-1**：新增一份带 `signer` 与 `date` 的入库 decision 记录（建议 `docs/decisions/D-<n>.md`，由 EDITOR 签收，
  或对 D-117 增补一份带签字的修订记录；D-117:3-4 已 accepted），正文写明：`valid end state = b==1 with g_pkg exception`、
  `pkg/PkgText.h.ct:101 pub struct Pkg g_pkg;` 不迁、跨单元且触 ABI 故另立 ABI D 的前置路径仍保留、以及可逆路径
  （将来 ABI D 落地后同提交删 register 行与 `oo-global-owners.tsv` 行）。
- **P-2**：`issues/selfhost/sh209-dg09-stage2.md:17`（「须另立触及 ABI 的 D，本卡不动」）与 D-117:2072-2073
  （「待裁决」）必须在该 decision 中被显式指向并闭合，否则案卷自相矛盾、J-1 不闭合（counter E3-3）。
- **P-3**：收口对照表须贴命令原始输出（本席复核过的四条 + `grep -c 'extern struct pkg_Pkg pkg_g_pkg;' bootstrap/ct-ast/PkgText.h` = 1），
  因单个 `--class b` rc=0 不可区分收口前后（J-3 退化），且收口动作是纯文档、无门禁可见。
- **P-4**：`test/ast/p209_tozero_state.sh:35,50` 的精确值断言必须保持原样（`b_mutable_defs=1` / `rows=1 scan=1 diff=0`），
  不得放宽为只判 rc；`tools/gates/dg09-b-register.tsv` 保持唯一一行 `g_pkg`；不得新增第二条例外——任何新 `(b)`
  定义或 register 加行仍必须由 `--class b`/`--register` 拦红，新例外须另开 battle/decision。
- **P-5**：本 verdict 属 EDITOR 判决，依 §0.7 battle 判决须由 REQ 或 REVIEW 签收（不得自签）；签收记录随 P-1 的 decision 一并入库。

### 选 B 的已知代价

- 架构不变式「零文件作用域可变数据」留有一处带名字的破口（`b=1`），未来作者可能援引；由 P-4 的 ratchet + register
  精确相等 + 「新例外须另开裁定」三重约束限制其扩面。
- 例外本身**无机器槽位**，只能靠文本记录 + 既有硬红间接担保；审计需人工核对文本与 register 一致。
- 需 1 份新的带签字记录与 1 次 D-117/阶段 II 卡口径修订（非零流程成本），且 `DG09-CLOSE` 必须等 P-1/P-2/P-5 落库后才可执行。

### 残余风险

- 若 P-1/P-2 未落库就执行 `DG09-CLOSE`：J-1 不闭合（D-117:2072-2073 的「待裁决」仍在案），等价于「无结论关闭」，
  G6 应按此打回。
- 若后续有人以 `--class b` rc=0 作为「b=0 已达成」的证据：J-3 退化（b=1/b=0 均 rc=0），须以 `tozero` 正例 +
  `p209` 精确串断言 + `--register` 行数/scan 数联合判定，单条 rc 不得作证。
- B 是可逆的：若后续 ABI 线仍要 `b=0`，须按 D-117:63-64 另立 ABI D 后再做 A，届时需同时翻面 4 处机检/夹具并附负例，
  本 verdict 不禁止该路径，但要求其走独立 decision，不得塞进阶段 II 收口。

### 不选 A 的理由（一句话）

A 满足 J-1 的前置路径，但 J-2 明确带来导出符号删除（`pkg_g_pkg`，128 处 seed 引用/6 个 C 文件，`g_pkg` 135 处/7 个 `.ct`），
J-4 的代价（新 D + 迁移 + seed 两轮重签 + 4 处机检/夹具翻面带负例 + ABI 类逐次 CI）与「独立 ABI 工作」定性（D-117:63-64）
使其不应作为阶段 II 的尾部清理，且会无限期阻塞 `DG09-CLOSE`；属独立立项，不在本争点内完成。

## 签收（§0.7）

- REV 复核签收：2026-12-30，P-1…P-5 逐条核对通过；判决 B accepted。
- 复核依据（HEAD `0a09fd9b5` + 工作树 D-129/D-117/阶段 II 卡改动，2026-12-30 本席只读实跑）：
  - P-1/P-2：`docs/decisions/D-129.md` 已入库（`日期: 2026-12-30`、`签收: EDITOR`、状态 accepted），
    写明 `valid end state = b==1 with g_pkg exception`、`pkg/PkgText.h.ct:101 pub struct Pkg g_pkg;` 不迁、
    ABI D 前置路径保留与可逆路径（同提交删 register 行 + `oo-global-owners.tsv` 行）；
    `docs/decisions/D-117.md:2072-2075`「已裁定（D-129/判 B）…本处『待裁决』由 D-129 闭合」；
    `issues/selfhost/sh209-dg09-stage2.md:17` 范围节已指向 D-129 闭合。
  - P-3：`D-129.md`「收口命令证据」四条 + `grep -c 'extern struct pkg_Pkg pkg_g_pkg;' bootstrap/ct-ast/PkgText.h` = 1；
    本席复跑一致：`--class b` → `b_mutable_defs=1 baseline=130 ns_stateful_types=5 baseline=26 files=1` + `ratchet ok`（rc=0）；
    `--register` → `rows=1 scan=1 diff=0`（rc=0）；`--class a` → `a_mutable_defs=0 (target 0) files=0`（rc=0）；
    `dg09_tozero_state_check.py --check` → `ok (no retired (b) file-scope store remains; only g_pkg stays out of scope)`（rc=0）；
    `grep -c 'extern struct pkg_Pkg pkg_g_pkg;' bootstrap/ct-ast/PkgText.h` = `1`。
  - P-4：`test/ast/p209_tozero_state.sh:35` 精确值断言在（`*b_mutable_defs=1*baseline=130*ns_stateful_types=5*\ baseline=26*) ok`），
    `:50` 在（`*rows=1*scan=1*diff=0*) ok`）；`tools/gates/dg09-b-register.tsv` 仅 1 数据行
    `selfhost/ct-ast/pkg/PkgText.h.ct 101 g_pkg 3e6d11b8b`，无第二条例外。
  - P-5：本段即 REV 复核签收（非 EDITOR 自签）；`python3 test/docs/check-docs.py` rc=0（含 115 signoff 校验）。
- 说明（事实陈述）：D-129.md / D-117.md / 阶段 II 卡改动当前仍在工作树未提交（`?? docs/decisions/D-129.md`、
  ` M docs/decisions/D-117.md`、` M issues/selfhost/sh209-dg09-stage2.md`），随 P-1 记录一并入库由提交方完成。
