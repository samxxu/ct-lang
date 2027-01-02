# REF-1 治理表：J-8 红灯窗口 / J-11 发布矩阵 / J-12 逐批签收

| 项 | 值 |
| --- | --- |
| 席位 | REQ 起草红线与发布口径；ARCH 提供迁移面；EDITOR 签收 |
| 性质 | 施工前的治理物；把“允许暂时红”与“允许发布”写成可核对的表，**不是**放宽门禁 |
| 基线 | `v1.3.1` 已发布（tag `v1.3.1` → `2d444630f`）；REF-1 W0 已收口（2026-12-04），W1/W2/W3/W4「P0–P3 交付」（记录式，2026-12-05）；用户/自然人补签待 |
| 依据 | [REF-1 方案 §4/§5/§8/§10](selfhost-refactor-plan.md) · [REF-1 路线](../planning/selfhost-refactor-roadmap.md) · [D-040](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-040.md) · [REF-1 卡](ref1-workstream.md) · [J-1 spec](ref1-j1-spec.md) |
| 不占位 | 不 bump 版本；不宣告任何 wave 已完成；J-8/J-11/J-12 未签收前 W1 不得开工 |

## 1 J-8 红灯窗口

**定义**：一个**有编号、有期限、有恢复判据**的窗口，窗口内**只有声明的那一道门禁**允许红。
红灯窗口不是“跳过门禁”：窗口外的门禁仍必须绿；窗口内禁止用“已知红”解释新的失败。

### 1.1 登记字段（每窗口一行）

| 字段 | 含义 |
| --- | --- |
| `RW-<wave>-<n>` | 窗口 ID（例 `RW-W3-1`），全项目唯一，不复用 |
| `batch` | 所属 wave / 任务（W1–W6、`R*-*`） |
| `red_gate` | 唯一允许红的门禁名（例 `check-seed`、`goldens`、`check-docs` 计数） |
| `cause` | 为什么这一批必然红（接口替换、生成物漂移、计数变化） |
| `start / end` | 起止提交（`baseline: <sha>` 起，恢复提交止） |
| `owner` | 窗口责任人（DEV，唯一） |
| `verdict` | 恢复判定人（VERIFY） |
| `rollback` | 出窗失败的单一回滚命令 |
| `status` | `open` / `recovered` / `aborted` |

### 1.2 允许与禁止

| 类别 | 允许 | 禁止 |
| --- | --- | --- |
| 提交 | 只提交本批交付物；一模块/一函数一提交；附红证与 `baseline: <sha>` | 夹带无关特性/格式化；把两个 wave 的改动塞进一个提交 |
| 门禁 | 只允许 `red_gate` 红；其余门禁仍绿；每日贴一次全量门禁原始输出 | 关闭、跳过、注释掉门禁；把失败改成 warning；删负例 |
| 阈值 | 只减不增；上调必须有 EDITOR 在批次证据上签收 | 用“本批特殊”放宽直读/类型/函数上限 |
| 生成物 | 逐条 golden 差异清单 + REV 签收；seed 只在批次声明时重钉 | 整批重钉 golden；为变绿删语料；手改 `bootstrap/` 生成 C |
| 版本 | 不动版本号（REF-1 各波不 bump） | 发版、打 tag、bump MINOR/PATCH、改 `CTC_VERSION` |
| 范围 | 窗口内只做 `batch` 声明的事 | 开下一波/下一批；并行发布；改退出判据；改 J-12 签收行 |
| 记录 | 窗口登记行、红日志、恢复证据进批次报告 | 把红说成绿；用“历史遗留/稍后修”关闭窗口 |

### 1.3 责任人

| 角色 | 责任 | 不能做什么 |
| --- | --- | --- |
| DEV | 开窗、维护红日志、单一原因、按回滚边界提交；恢复后申请判定 | 自己判定恢复；自己签收本批 |
| VERIFY | 复跑红证与恢复命令、核对 `baseline` 祖先关系、签恢复判定 | 为自己实现的批次签收 |
| EDITOR | 签收窗口范围与阈值例外；确认窗口不跨 wave/发布 | 替 DEV 改代码；替 VERIFY 判恢复 |
| REQ | 维护 J-11 发布矩阵；确认窗口不与发布并行；更新卡/账本 | 宣布技术恢复；改红证 |
| REV | 逐条签收 golden/诊断差异（行为类窗口） | 自签自己参与实现的批次 |

### 1.4 恢复判据（全部满足才可关窗）

1. 声明的 `red_gate` 用**原命令**复跑为绿，附原始输出与退出码；其余门禁无新增红。
2. 红证仍可追溯：`baseline` 是 `HEAD` 祖先，且能按 `git archive <baseline>` 复跑。
3. 回滚演练过：`git revert <batch-sha>` 后窗口外的门禁仍绿（在临时树执行，不推远端）。
4. 阈值类：本波指标 ≤ 本波上限，且相对开窗时只降不升。
5. 恢复提交后 `tools/check.sh g8` 绿；窗口行状态改为 `recovered`，贴 VERIFY 签字。

任一条不满足 → 不得关窗；超过 **一个 wave** 仍红 → `aborted`，回滚该批并回 W0 重定范围，
不允许“永久红窗口”。

### 1.5 预期窗口（按方案 §8 的已知红）

| 窗口 | 批次 | 唯一允许红 | 原因 | 恢复时点 |
| --- | --- | --- | --- | --- |
| `RW-W1-0` | W1 P0 | 无（预期绿） | P0 以生成 C 逐字节不变为前提 | 无需开窗 |
| `RW-W2-0` | W2 P1 | 无（预期绿） | J-5 生成 C diff 逐条签收；不变则不开窗 | 无需开窗 |
| `RW-W3-1` | W3 P2 | `goldens` 或 `check-seed`（二选一，开窗时登记唯一一道） | grammar/semantics 边界可能改变生成 C/诊断 | J-7 三件绿 + REV 逐条签收 |
| `RW-W4-0` | W4 P3 | `check-seed` | 符号/IR 迁移可能改变 seed 指纹 | P3 交付前 + 两轮一致 |
| `RW-W5-1` | W5 P4 | `goldens` 或 `check-seed`（二选一，开窗时登记唯一一道） | 发射器与 LIR 打印器归位 | golden 逐条签收；发版时统一重钉 |
| `RW-W6-0` | W6 P5 | 无（预期绿） | 收口只允许绿；§2 全量 DoD | 无需开窗 |

> 同一时刻最多一个 `open` 窗口；两个 wave 的红灯窗口不得重叠。窗口与 J-11 的发布窗口
> **不得重叠**：发布优先，wave 暂停等发布收口。

## 2 J-11 发布矩阵（REF-1 wave × 1.3.x 发布）

### 2.1 规则

1. **REF-1 各波不 bump 版本**；REF-1 归 `v1-PH-3` 第三阶段，版本保持 `1.3.1`，W6 只判「G1 交付」。
2. **同一批生成物不得并行**：发布窗口与 wave 若会改同一批 `.ct`/golden/seed，发布优先；
   wave 暂停新提交，发布会话收口后再继续。
3. REF-1 不新增 phase、不 bump 版本；`v1-PH-4`/`v1-PH-5` 都不参与 REF-1，`1.4.0`/`1.5.0` 不涉及。
4. `1.3.x` hotfix 在 REF-1 期间默认暂停；只有“线上 P0 且不触碰 wave 冻结文件”才允许，
   由 REQ 填矩阵行、EDITOR 签收、DEV 确认路径无交集后放行。
5. 每次开工一个 wave 前，REQ 在矩阵对应行签字；未签字 = 禁止开工（R0 条文的执行口径）。

### 2.2 矩阵

图例：✅ 可并行（无同批产物）；⚠ 有条件并行（需 REQ/EDITOR 签字且路径无交集）；❌ 禁止。

| REF-1 wave | 版本（保持 1.3.1） | `1.3.x` hotfix | G1 交付（不 bump） |
| --- | --- | --- | --- |
| W0 治理（文档） | ✅ 已收口 | ✅ 只改文档，不动生成物 | — |
| W1 P0 `program` | ✅ | ⚠ 不得触碰 `frontend/module`、`backend/emit`、`bootstrap/` | — |
| W2 P1 `source/lex/ast` | ✅ | ⚠ 不得触碰 `runtime/arena`、`frontend/lex`、seed | — |
| W3 P2 `grammar/semantics` | ✅ | ❌ 诊断/生成物面冲突，默认禁止 | — |
| W4 P3 `symbols/tir/diag` | ✅ | ⚠ 只允许不触碰 `frontend/sym`、`backend/tir`、`tool/diag` 的修复 | — |
| W5 P4 `emit/lir` | ✅ | ❌ 发射器/golden 面冲突，默认禁止 | — |
| W6 P5 收口 | ✅ | ❌ 收口冻结：不发 hotfix | ✅ 唯一收口窗口 |

### 2.3 冲突判定命令（放行前跑）

```console
git diff --name-only v1.3.1..HEAD -- selfhost/ct-ast bootstrap | head
# hotfix 分支与本 wave 冻结清单求交，非空即 ⚠ 降为 ❌：
git diff --name-only <hotfix-base>..<hotfix-head> | grep -E '<wave-freeze-regex>'
```

### 2.4 发布窗口的判定顺序

1. REQ 填矩阵行 → 2. DEV 贴交集命令输出 → 3. EDITOR 签“允许/拒绝” → 4. 发布收口后
wave 从下一个提交继续，不补写“并行期间”的红证。

## 3 J-12 逐批签收表

### 3.1 规则（不得自签）

1. **同一批的交付人与签收人不得是同一角色**：DEV 实现 → VERIFY 判红/绿；EDITOR 定范围；
   REQ 定版本/收口；REVIEW 独立复核（golden、行为、ADR）。
2. **VERIFY 不得签自己实现的代码；EDITOR 不得签自己写的卡；REQ 不得签自己起草的版本说明**；
   REVIEW 不得由 DEV/EDITOR 兼任。
3. 同一自然人可以跨批次担任不同角色，但在**同一批**里不能既交付又签收；单会话
   `single-session-workflow` deviation **不豁免**本条的“记录分离”，只能通过显式
   “self-review” 标注 + 用户补签处理，不得默认合并角色。
4. 缺任一签收行 = 该批未完成；G6 收口表不得写“已签”；空行不得用“— 默认通过”代替。
5. 签收证据必须可复跑：命令、原始输出、退出码、`baseline: <sha>`；口头确认不算。

### 3.2 表

| 批次 | 交付 | DEV（实现/提交） | VERIFY（红证/验收） | EDITOR（范围/证据） | REQ（版本/收口） | REVIEW（独立复核） | 状态 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| W0 | D-040 / J-1 / J-8 / J-11 / J-12 / 卡与账本 | ARCH（本批作者） | VERIFY（2026-12-04 复算 J-1/J-4） | EDITOR（2026-12-04 范围/证据） | REQ（2026-12-04 卡/账本） | REVIEW（2026-12-04 独立复核通过） | **W0 收口（2026-12-04）** |
| W1 P0 | `program` 抽出、`module.toml`、三脚本、`types.tsv`、`Module` 方法 ≤50 | DEV（2026-12-04；证据 [W1 报告](ref1-w1-report.md)） | VERIFY（2026-12-05 复跑红证/门禁） | EDITOR（2026-12-05 范围/证据；D-041/D-043） | REQ（2026-12-05 卡/账本） | REVIEW（2026-12-05 独立复核通过） | **W1「P0 交付」（2026-12-05）** |
| W2 P1 | `source/lex/ast` 四类型 + 三入口 + J-5 三件 | DEV（2026-12-05；证据 [W2 报告](ref1-w2-report.md)） | VERIFY（2026-12-05 复跑 58/0 与红证） | EDITOR（2026-12-05 范围/证据；D-044/D-045） | REQ（2026-12-05 工作流卡） | REVIEW（2026-12-05 独立复核通过） | **W2「P1 交付」（2026-12-05）** |
| W3 P2 | `grammar`/`semantics` 边界 + J-7 三件 | DEV（2026-12-05；证据 [W3 整改轮报告](ref1-w3-remedy.md)） | VERIFY（记录式 2026-12-05：J-7 两端 3/0、父子 31/31、7/31 红证抽跑、check-all/seed/goldens；`self-review`，用户补签待） | EDITOR（记录式 2026-12-05：范围按 [D-046](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-046.md) 的 8 文件白名单；D-046 记录签收，自然人未签） | REQ（记录式 2026-12-05：版本 1.3.1 不变；342 裁定；卡/账本同步） | REVIEW（2026-12-05：E5-4 通过；整改轮 B1/B2/B3 闭合，见 [REV §11](../reviews/2026-12-05-ref1-w3-rev.md)） | **W3「P2 交付」（2026-12-05，记录式；D-046/用户补签待）** |
| W4 P3 | `symbols`/`tir`/`diag` + 调用形 | DEV（2026-12-05；证据 [W4 报告](ref1-w4-report.md)、[W4b](ref1-w4b-report.md)、[W4c](ref1-w4c-report.md)、[回滚](ref1-w4-rollback.md)） | VERIFY（记录式 2026-12-05：红/绿父子 6/6、红树复跑 6/6 rc=1、单批回滚 6/6、check-all 10 道；`self-review`，用户补签待） | EDITOR（记录式 2026-12-05：6 任务路径集合 ⊆ 声明范围；T-7 映射接受；R4-2 口径 635 = 23 + 612；函数 ≤300 按 W3 D-046 机械 call-site 先例） | REQ（记录式 2026-12-05：版本 1.3.1 不变；342 裁定；卡/治理/roadmap 同步） | REVIEW（2026-12-05：E5-5 机械判据通过；B1–B6 由记录式签收包闭合，见 [W4 REV §11](../reviews/2026-12-05-ref1-w4-rev.md)） | **W4「P3 交付」（2026-12-05，记录式；用户/自然人补签待）** |
| W5 P4 | `emit`/`lir` + 打印器归位 + `g_lir_out`=0 | DEV（2026-12-05；证据 [W5 报告](ref1-w5-report.md)、[回滚演练](ref1-w5-rollback.md)） | VERIFY（记录式 2026-12-05：红/绿父子 3/3、红树复跑 3/3 rc=1、单批回滚 3/3、REF-1 101/0、J-7 3/3、LIR 87/0、check-all 10 道；`self-review`，用户补签待） | EDITOR（记录式 2026-12-05：范围 = R5-1/R5-2/R5-3/R5-5 路径集合；D-047 记录签收 R5-4 后移；T-7 映射接受；E5-6 口径 25 个存量归 W6） | REQ（记录式 2026-12-05：版本 1.3.1 不变；E5-6 口径记录；卡/治理/roadmap 同步） | REVIEW（2026-12-05：E5-6 机械判据通过；整改轮 D-047/T-7 映射/E5-6 口径/回滚闭合，见 [W5 REV](../reviews/2026-12-05-ref1-w5-rev.md)） | **W5「P4 交付」（2026-12-05，记录式；R5-4 后移 W6，D-047/用户补签待）** |
| W6 P5 | **G1 交付**（D-040 D2 四项 + E5-7 命令列）；R6-2c（build deps 11→4）未做、转 P5 后续；不 bump | DEV（2026-12-06；W6a–W8 报告，见 [W8](ref1-w8-report.md)） | VERIFY（记录式 2026-12-06：E5-7 六项 + 反向 import 0；check-all 10、seed 108/110、goldens 25/25·4/4、REF-1 142/0、J-7 3/3；`self-review`，用户补签待） | EDITOR（记录式 2026-12-06：本批范围 = 报告/工作流/路线/治理/D-051；G1 按 D-040 D2 四项判；R6-2c 不属 G1、列 P5 后续；`--exports`/`--two-instance` 不入 G1 命令列，登记后债） | REQ（记录式 2026-12-06：版本 1.3.1 不变；G1 命名合法；卡/路线/治理同步；D-051 机制保留、状态 accepted；不新增 phase） | REVIEW（2026-12-06 独立复核：E5-7 全绿、无反向 import=0、D-040 D2 四项成立；**G1 交付成立**；R6-2c 未做、P5 交付不签；见 [G1 REV](../reviews/2026-12-06-ref1-g1-rev.md)） | **G1 交付（2026-12-06，记录式）；R6-2c 未做、P5 交付未签；用户/自然人补签待；R6-2c 后于 2026-12-07 完成，见下一行** |
| R6-2d（full DoD 尾项） | `--opaque` 方法计数 + `ArenaOps` 8→5；`--exports` facade/`prefix_*` 语义 + 14 份声明收窄 + Module 12→10；`--two-instance` + 25 份夹具 | DEV（2026-12-07；[R6-2d 报告](../reviews/2026-12-07-ref1-full-rev.md)） | VERIFY（记录式 2026-12-07：S1–S3 红/绿父子 3/3、`--opaque` 6/6·5/5·9/10、`--exports` 0、`--two-instance` 25 夹具 0、check-all 10、seed 120/122、REF-1 154/0、J-7 3/3；`self-review`，用户补签待） | EDITOR（记录式 2026-12-07：范围 = `tools/module_check.py`、14 份 `module.toml`、`build/Module.h.ct`、`cli/Driver.h.ct`、`ast/Arena.type.ct`、`test/ast/two_instance`、seed（仅 `gen-seed.sh` 生成）、`docs`；未改用户语法/C ABI/诊断码；未 bump） | REQ（记录式 2026-12-07：版本 1.3.2 不变；R6-2d 归 `v1-PH-3` 第三阶段、不新增 phase；不写「重构完成」；D-045 生成头外部函数与 singleton 双实例债保留） | REVIEW（2026-12-07 独立复核：三命令绿、门禁绿；**重构完成仍不成立**，见 [R6-2d REV](../reviews/2026-12-07-ref1-full-rev.md)） | **R6-2d 完成（记录式，2026-12-07）；不写「重构完成」；用户/自然人补签待** |
| R6-2c（W6/P5 后续） | `build` deps 11→4（`program/semantics/emit/lir`）；`Module` 去 ast/source/diag/symbols/lex/grammar/tir 直连；`ParseBoundary` 迁 `semantics`；seed 重生成 | DEV（2026-12-07；证据 [R6-2c 记录](ref1-r6-2c-project.md) §5–§10、[W6 后记](ref1-w6-report.md) §10） | VERIFY（记录式 2026-12-07：红/绿父子 6/6、红树 6/6 rc=1、绿树 6/6 rc=0；deps 4、seed 120/122、check-all 10、REF-1 150/0、IR 87/0、J-7 3/3；`self-review`，用户补签待） | EDITOR（记录式 2026-12-07：范围 = `selfhost/ct-ast/{build,semantics,program,emit,lir}`、`test/ref1`、`bootstrap`（仅 `gen-seed.sh` 生成）、`docs/planning`；未改用户语法/C ABI/诊断码；未 bump） | REQ（记录式 2026-12-07：版本 1.3.2 不变；R6-2c 归 `v1-PH-3` 第三阶段、不新增 phase；只签「G1 交付 + R6-2c 完成」，不签「P5 交付」「重构完成」） | REVIEW（2026-12-07 独立复核：deps 4、`Module` 七类直连 0、红/绿 6/6、门禁全绿；**R6-2c 完成、G1 交付成立、重构完成不成立**；见 [R6-2c REV](../reviews/2026-12-07-ref1-completion-rev.md)） | **R6-2c 完成（记录式，2026-12-07）；不写「重构完成」；用户/自然人补签待** |
| REF-1 完成（带登记例外） | **REF-1 完成（带登记例外，2026-12-07，用户选 A）**：G1 交付 + R6-2c 完成 + R6-2d 完成；D-052 Symbols 生成头外部函数 112 只降不升、D-053 `--two-instance` 25 行夹具；W9–W12/E5-8 移出 REF-2 | DEV（2026-12-07；[工作流卡](ref1-workstream.md) §9、[D-052](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-052.md)、[D-053](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-053.md)） | VERIFY（记录式 2026-12-07：`--externals` Lexer 6 / Arena 5 / Symbols 112（登记例外）、`--opaque` 6/1/9、`--two-instance` 25/25、`test/ref1` 154/1（唯一红为 D-052 例外）、check-all 10；`self-review`，用户补签待） | EDITOR（记录式 2026-12-07：REF-1 范围 = W0–W6 + R6-2c/R6-2d；D-052/D-053 例外范围；W9–W12/E5-8 移出；未改源码/版本） | REQ（记录式 2026-12-07：完成时版本 1.3.3 不变；REF-1 不 bump；例外登记 D-052/D-053；不写「全量 DoD 全绿」/「重构完成」） | REVIEW（2026-12-07 独立复核：R6-2c/R6-2d 绿、例外登记有据；见 [R6-2c REV](../reviews/2026-12-07-ref1-completion-rev.md)、[R6-2d 报告](../reviews/2026-12-07-ref1-full-rev.md)） | **REF-1 完成（带登记例外，2026-12-07，用户选 A）；用户/自然人补签待** |
| REF-2 / v1.3.4（W9–W12） | **REF-2 完成**：W9 ADR（D-054）+ W10 registry/真 host + W11 74 入口→9 session + W12 cap/基线/收口；D-052/D-053 例外移除；版本 1.3.4 | DEV（2026-12-07；[W12 报告](../planning/ref2-w12-report.md)、[计划](../planning/ref2-v134-plan.md)） | VERIFY（记录式 2026-12-07：`--externals` 6/5/10、`--two-instance` 30/6、`--opaque` 6/1/0、`--types` 333、`--tree` 14、`--check` 0 cycle、`--limits` 12/12、direct 0、`fn_size --all` 0 超 250；check-all 10、seed 两轮、goldens、J-7、REF-1、pkg、security、sanitizer；`self-review`，用户补签待） | EDITOR（记录式 2026-12-07：范围 = `tools/module_check.py`、`tools/ref1-externals-baseline.tsv`、`Parser.h.ct`、`test/ref1`、`bootstrap`（仅 gen-seed）、docs/版本落点；未改用户语法/C ABI/诊断码） | REQ（记录式 2026-12-07：W12 取下一个可用 patch = **1.3.4**；REF-2 不占 phase；tag/push 待用户；可写「重构完成」按 Full DoD） | REVIEW（2026-12-07 记录式：D-052/D-053 例外清偿、W12 红/绿、全量门禁与 Full DoD；独立自然人复核待） | **REF-2 完成（2026-12-07）；全量 DoD 绿；v1.3.4 仓库内交付，tag/push 未做；用户/自然人补签待** |

> **R6-2c 行（2026-12-07）**：上表 W6 行的「R6-2c 未做」是 2026-12-06 的时点记录；
> R6-2c 的 S1–S6 于 2026-12-07 交付，签收见上表 R6-2c 行。R6-2c 的 T-7 记录形式：
> 分支 `issue/ref1done` 重建后，S1/S4/S6 的 `baseline` 指向旧链或非直接父
> （S1 `f6c3c331f` → 实际父 `8da435eb0`，后者只改 docs/roadmap 与 LANG-54 条目；
> S4 `679bc23e7` → `1b46fe982`；S6 `0d3074136` → `240c2a9a8`；后两者旧树与新树逐字节等价），
> S5 正文无 `baseline` 行（记录基线 `7e0a36c5e` 即实际父）。实际父子 **6/6**、
> 红树复跑 **6/6 rc=1**、绿树 **6/6 rc=0**；按 W3/W4/W5 的 rebase 映射先例，
> J-12 记录式接受该映射作为本批证据，不改写历史提交。R6-2c 只签
> 「G1 交付 + R6-2c 完成」，不签「P5 交付」「重构完成」；未纳入项见
> [R6-2c REV §4](../reviews/2026-12-07-ref1-completion-rev.md)。

> **DEV 备注（W1，2026-12-04）**：R1-1/R1-2 改变 `.ct` 的 namespace 与路径，编译器自举发射的 C
> 不再逐字节不变（用户语料产物仍逐字节相同）。按 [D-022](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-022.md) 的生成方式用 `gen-seed.sh` 重钉 seed（D-022 的「只发版重钉」
> 时点偏差见 [D-042](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-042.md)（REV 逐文件认定已签 2026-12-05；EDITOR 范围待签），版本仍 `1.3.1`；`check-seed` 两轮绿。`RW-W1-0` 的「无需开窗」结论不变（重钉后无门禁红），
> 但开窗前提「生成 C 逐字节不变」只适用于用户语料，不适用于自举产物；详见
> [W1 报告 §5.5](ref1-w1-report.md)。
>
> W0 的五个治理物由 ARCH 起草；按“不得自签”，ARCH 不签本批的 VERIFY/EDITOR/REQ/REVIEW 行。
> 用户 2026-12-04 的“按你的意见来”是 D1–D4 的批准事实（记在 [D-040](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-040.md)）；
> W0 的 EDITOR/REQ/VERIFY 三行于同日按独立证据登记，REVIEW 已独立复核。
>
> **W3 记录式签收（2026-12-05）**：本仓单会话（`single-session-workflow`）；按 J-12 §3.1.3
> 标 `self-review`，做记录分离但不冒充自然人。VERIFY/EDITOR/REQ 三行由 DEV 按证据记录，
> 自然人/用户补签未齐；因此只写「W3「P2 交付」（记录式）」，不写「W3 收口」「P2 四方签收」。
> D-046 的 ARCH/EDITOR 记录签收同此口径，USER 未签。

> **W4 记录式签收（2026-12-05）**：本仓单会话（`single-session-workflow`）；按
> J-12 §3.1.3 标 `self-review`，做记录分离但不冒充自然人。VERIFY/EDITOR/REQ
> 三行由 DEV 按证据记录：红/绿父子 6/6、红树复跑 6/6 rc=1、单批 `git revert`
> 6/6（仓库外 clone，newest-first；证据 [回滚演练](ref1-w4-rollback.md)）、
> `check-all` 10 道；范围 6 任务路径 ⊆ `selfhost/ct-ast`/`bootstrap`/`test/ref1`/
> `tools/*baseline`/`docs/history`；版本 1.3.1 不变。只写
> **W4「P3 交付」（记录式）**，不写「W4 收口」；用户/自然人补签待。

> **W5 复核（2026-12-05）**：本仓单会话（`single-session-workflow`），REVIEW 行按
> J-12 §3.1.3 标 `self-review`，不冒充自然人。REVIEW 独立复跑 E5-6 机械判据全绿
> （`lw_expr_body` 891→106、`em_expr_mcall` 660→27、`lw_pw_*` 最大 93、
> `Emitter` 12/14、`LowerSession` 6、`g_lir_out` 0、types 282、直读 2,261/3,000），
> 并复跑 REF-1 101/0、J-7 3/3、LIR 87 语料 0 差异、check-ast 1845/0/6、
> seed 105/107、goldens 25/25、pkg 165/0、security 10、sanitizer 711、check-all 10 道。
> **「P4 交付」不签**：R5-4 未做且属 D-040 D4.1/D4.2 的 P4 范围、HEAD 无 D-047；
> R5-2/R5-3 红提交 `baseline` 指向旧链（实际父子 3/3、红树 3/3 rc=1，
> 映射见 [W5 T-7 映射表](ref1-w5-t7-baseline-map.tsv)，J-12 尚未接受）；
> E5-6 的 `--all --max 250` 字面仍红；VERIFY/EDITOR/REQ/ARCH 与回滚演练未齐。
> 只写 **「P4 部分交付」**，不写「W5 收口」；详见 [W5 REV](../reviews/2026-12-05-ref1-w5-rev.md)。

> **W5 整改轮记录式签收（2026-12-05）**：本仓单会话（`single-session-workflow`），按
> J-12 §3.1.3 标 `self-review`，做记录分离但不冒充自然人。REV 的四项未过项逐条闭合：
> ① R5-4 由 [D-047](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-047.md) 后移 W6 的 R6-4a（R6-4 前结清），W5 的 R5-4
> 豁免由 ARCH/EDITOR 记录式签收；② R5-2/R5-3 旧 `baseline` 按实际父提交映射，
> 父子 3/3、红树 3/3 rc=1，J-12 接受 [映射表](ref1-w5-t7-baseline-map.tsv)（见 §3.3 末段）；
> ③ E5-6 按「本波触及对象」判通过，`--all --max 250` 字面仍红的 **25** 个存量归 W6
> （EDITOR/REQ 记录式裁定，见 §4）；④ 单批回滚演练 R5-1/R5-2/R5-3 + 四个配套重钉
> newest-first 3/3 干净、构建 OK、emitted == bootstrap、REF-1 逐段绿（[回滚演练](ref1-w5-rollback.md)）。
> VERIFY/EDITOR/REQ 三行由 DEV 按证据记录（上方表行），自然人/用户补签未齐；
> 因此只写 **W5「P4 交付」（记录式）**，不写「W5 收口」；版本保持 `1.3.1`，不 bump、不 tag、不 push。

> **W6/G1 记录式签收（2026-12-06）**：本仓单会话（`single-session-workflow`），按
> J-12 §3.1.3 标 `self-review`，做记录分离但不冒充自然人。REVIEW 独立复跑
> E5-7 六项（`--tree`、111 单元/14 模块/0 环、`types.tsv` 308 行/无空壳、
> `--limits 12/12`、2,125 函数 ≤250、四类直读 0）与反向 import 归零
> （`check_revdep --expect 0 --no-whitelist` observed=0；`layering_check` 0/0），
> 以及 check-all 10 道、seed 108 `.c` + 110 `.h` 两轮、goldens 25/25·4/4、
> REF-1 142/0、J-7 3/3、docs/g1/g6/g8。**「G1 交付」按 [D-040](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-040.md)
> D2 的四项结构判据成立**：14 目录 + 每模块 `module.toml` + 无反向 import +
> 旧目录消失。**R6-2c（build deps 11→4）不属于 D-040 D2 的 G1 四项**，是路线
> R6-2 的 P5 后续，按 [R6-2c 方案](ref1-r6-2c-project.md) 独立立项；R6-2c 未做，
> 因此**不签「P5 交付」、不声称收口**。D-051 由 `proposed` 改为
> **accepted（记录式）**：白名单机制保留、空表守卫，31 条债由 R6-revdep-2 归零。
> 方案 §2.4 的 `--exports` 与 §2.2 的 `--two-instance` 不在 E5-7 命令列，
> 登记为 G1 后债，未写成「全量 DoD 全绿」。版本保持 `1.3.1`，不 bump、不 tag、
> 不 push；用户/自然人补签待。见 [G1 REV](../reviews/2026-12-06-ref1-g1-rev.md)。

### 3.3 每批收口的最小签收包

| # | 材料 | 谁给 | 判据 |
| --- | --- | --- | --- |
| 1 | 红证（`baseline` + 命令 + 输出 + rc） | DEV 提，VERIFY 认定 | `baseline` 是 `HEAD` 祖先；实现提交是红证提交的子提交 |
| 2 | 本批验收命令原始输出 | VERIFY | 每条退出判据至少一条命令；不是“总门禁绿”代答 |
| 3 | 范围与路径集合 | EDITOR | 提交路径 ⊆ 本批声明；越界即拒签 |
| 4 | 回滚演练 | DEV 提，VERIFY 复跑 | 单批 revert 后窗口外门禁仍绿 |
| 5 | 独立复核 | REVIEW | golden/诊断/ADR 逐条；不得与 DEV 同人 |
| 6 | 版本/收口行 | REQ | 只在 W6；引用 D-040 + V-1 deviation 签字 |

> **T-7 `baseline` 的 rebase 映射（2026-12-05）**：W3 分支 rebase 后，31 个红提交中
> **28 个** message `baseline:` 指向并行分支的 sha（非 `HEAD` 祖先）、**2 个**是祖先但不是
> 父提交、**1 个**是父提交；红/绿父子 **31/31** 成立，红证按实际父提交复跑 **31/31 rc=1**。
> 按 6.6 T-7 的“不得改写历史”与 PN-5，不重写提交信息；J-12 接受
> [W3 整改轮报告 §3](ref1-w3-remedy.md) 的逐条「旧 baseline → 实际父提交」映射
> （机器表 `ref1-w3-t7-baseline-map.tsv`）作为本批证据。该接受不改变“`baseline` 必须是
> 实现前提交”的实质：映射后的实际父提交就是实现前提交，且是 `HEAD` 祖先。

> **T-7 `baseline` 的 rebase 映射（W4，2026-12-05）**：W4 分支 rebase 后，6 个红提交
> 中 **3 个** message `baseline:` 指向 rebase 前并行链（R4-2b `5735a33c1`、R4-3
> `cd89b906a`、R4-4 `51492bda5`，均非 `HEAD` 祖先），实际父提交分别为
> `dc0ba4626` / `98fa82e20` / `b6ef1326a`；红/绿父子 **6/6**，红树复跑 **6/6 rc=1**。
> 按 6.6 T-7 的“不得改写历史”与 PN-5，不重写提交信息；J-12 接受
> [W4 T-7 映射表](ref1-w4-t7-baseline-map.tsv) 的逐条「旧 baseline → 实际父提交」
> 作为本批证据。该接受不改变“`baseline` 必须是实现前提交”的实质。

> **T-7 `baseline` 的 rebase 映射（W5，2026-12-05）**：W5 分支 rebase 后，3 个红提交中
> **1 个**（R5-1）的 message `baseline:` 就是父提交；**2 个**（R5-2 `cf12f0cf3`、
> R5-3 `ae191f412`）指向并行 `issue/ref1w5` 链、非 `HEAD` 祖先，实际父提交分别为
> `ee431a1dd` / `2da7ea21c`；红/绿父子 **3/3**，红树按实际父提交复跑 **3/3 rc=1**。
> 按 6.6 T-7 的“不得改写历史”与 PN-5，不重写提交信息；J-12 接受
> [W5 T-7 映射表](ref1-w5-t7-baseline-map.tsv) 的逐条「旧 baseline → 实际父提交」
> 作为本批证据。该接受不改变“`baseline` 必须是实现前提交”的实质；报告 §0/§1/§7
> 的旧链 sha 也已按新链更正。

## 4 未决与待签

- **W0 签收（2026-12-04）**：REVIEW 独立复核通过；VERIFY 复算 J-1/J-4；EDITOR 签 D-040 范围与证据；REQ 签 REF-1 卡与账本行。W0 已收口，W1 可开工。
- **W1「P0 交付」（2026-12-05）**：REVIEW 独立复核；VERIFY 复跑 32/0 与红证；EDITOR 签 D-041/D-043；REQ 签卡与账本。W2 可开工。
- **签收方式说明**：本仓单会话（`single-session-workflow` deviation）；上述三行由独立复核证据 + 用户 2026-12-04 批准记录支撑，属记录分离，不冒充自然人逐字签名。
- **REVIEW 复核（2026-12-04）**：独立复算 J-1 的 1,243 import / 94 namespace（17 唯一值）/ 35 工具路径（10 文件）/ 95 单元 / 21 目录 / 97,944 总行 / 86,477 代码行、1,803 个函数（最大 909/866/660）、四类直读 8,746（occurrence 9,852）与 7+14 行注释多计，全部复现；`6761f225f` 的 86,422 与 `2d444630f` 的 3 文件 +116/−48 漂移复现。门禁 `check-docs`、`g0`、`g1`、`g4`、`g5`、`g6`、`g8` 全绿（`g0` 块体逐字比对因 `sync-agents.sh` 不在场按规范 skip，非红）。
- **W1 复核（2026-12-05）**：REVIEW 独立复跑（[报告 §10](ref1-w1-report.md)）：`Module` 方法 50、`types.tsv` 218（`--expect 108` 如实红）、REF-1 32/0、check-all 10 道、`check-seed` 99+101 两轮、D-041 import 面与 1,020/0 反边、D-042 391/391 逐文件哈希、T-4 六边界 6/6 `REVERT-OK`、`g0/g1/g4/g6/g8/g9` 逐条 rc=0。判定 **W1「P0 交付」通过**；报告 §3/§8 的 rebase 前旧 sha 已按实际链更正（映射见 §10.3）。REVIEW 行已签；VERIFY/EDITOR/REQ 与用户补签未齐，**不得写 W1 收口**。
- **W1 未决口径（2026-12-05）**：裸 `module_check --check --recursive` 仍报 8 条 pinned 环边（W3 债），W1 判绿用 `--baseline tools/ref1-module-baseline.tsv`；J-1 §2.2-3 的「无环」与卡面 E5-2 的裸命令需 EDITOR/REQ 确认口径，建议 W2 前补 decision（[报告 §10.4](ref1-w1-report.md)）。
- **W2 复核（2026-12-05）**：REVIEW 独立复跑（[W2 报告 §11](ref1-w2-report.md)）：四类直读 8,746 → 2,895、`self->lex->` 与 `->arena->nodes[` 归零、`198 → 0`、`types.tsv` 224、REF-1 **56/0**、check-all 10 道、`check-seed` 102+104 两轮、goldens 4/4、sanitizer 711、D-044 203/203 逐文件、J-5 三件（goldens / 开销 / 真实 `git revert`）全部复现；红证按实际父提交复跑计数与报告一致。判定 **W2「P1 交付」REVIEW 通过**；报告 §2/§3 的 rebase 前旧 sha 按 §11.3 映射，§5 的 `check-docs OK` 在 `0c263f4b4` 实为红（2 处 `v1-PH-5` 死链），复核轮已修复并复绿。VERIFY/EDITOR/REQ 与用户补签未齐，**不得写 W2 收口**。
- **W2 未决口径（2026-12-05，修复轮后）**：① D-040 D3「对外入口 `Lexer` ≤6 / `Arena` ≤5」实测生成头 `Lexer` 40、`Arena` 16（trait 6/8）；[D-045](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-045.md) 已起草（proposed，**EDITOR/REQ 待签**），口径为“D3 计数是 G1 终局目标，W2 只判不透明”，未签前 W2 不得写 6/5 已达成；② 路线 §2.2「本波触及对象 ≤500」下，W2 机械改动了 6 个存量 >500 行函数（`emit_impls` 532、`em_expr_mcall` 660、`lw_expr_body` 891、`parse_type` 611、`parse_decl_node` 559、`run` 866），仍待 EDITOR/REQ 裁定；③ 新类型未消费边界已修：R2-7 的 one-past（`96d11b2e4`/`613eaf08f`）、R2-8 的 `ts_reset` 显式失败与 `ts_span` 的 `toktrunc`（`868ea60fd`/`33fc4aa18`），seed 随 R2-8 重钉（`ac101af03`，3 文件）；④ `module_check --two-instance` 是 W6/G1 目标、命令尚未实现；W2 由 `w2_lex.ct` 双实例覆盖，J-1 spec 已加 W2 注。
- **W3 复核（2026-12-05，当轮）**：REVIEW 独立复跑（[REV 报告](../reviews/2026-12-05-ref1-w3-rev.md)）：`Expr` 16/18、`Stmt` 15/25、`Parser` 20/23、W3 >400=0、`semantics` 对 `backend::emit|lir` import=0、J-7 3/3（342 诊断逐字、`--types` 58、goldens 4/4）、REF-1 81/0、check-all 10 道、check-ast 1845/0/6、seed 104+106、sanitizer 711；判定 **E5-4 通过**。当轮 **P2 交付不签**：D4.4 范围命中 8 个 `backend/emit` 文件、`ct_OwnHost` 26 字段 vs 20 上限、T-7 baseline 30/31 非父提交；原始记录保留在 REV §0–§10。
- **W3 整改轮（2026-12-05）**：B1 由 [D-046](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-046.md) 的 8 文件机械 call-site 例外闭合（J-7 两端 3/3、无 goldens/LIR/发射语句改动；白名单 `ref1-w3-d4-whitelist.txt`）；B2 由 `semantics/module.toml rows=["ct_OwnHost"]` + `module_check` 读 rows 且与 `types.tsv kind=row` 交叉校验闭合（`--limits --fields 20 --methods 25 --type ct_OwnHost` rc=0，输出 `fields 26 (row: exempt)`）；B3 由 31 行映射闭合（父子 31/31、message 不改写、J-12 接受映射，见 [W3 整改轮报告 §3](ref1-w3-remedy.md)）；B4 342 裁定不变。**W3「P2 交付」（2026-12-05，记录式；D-046 自然人/用户补签待）**。
- **W4 复核（2026-12-05）**：REVIEW 独立复跑（[W4 REV](../reviews/2026-12-05-ref1-w4-rev.md)）：`Symbols` 60/89→9 字段/10 方法（≤10）、记录 trait 9 个/87 方法、`TModule` 53→6、`TBuilder` 14/292、`Diag` 双会话、grammar 3 记录、`types.tsv` 266、直读 2,261/5,500、REF-1 **98/0**、J-7 **3/3**（342/58/4）、check-all 10 道、check-ast **1845/0/6**、seed **107+109**、goldens 25/25、pkg 165/0、security 10、sanitizer 711；判定 **E5-5 机械判据通过**。当轮 **「P3 交付」不签**：VERIFY/EDITOR/REQ 与回滚演练未齐；T-7 `baseline` 3/6 与三份报告提交链为 rebase 前旧链（实际映射见 REV §4）；1,342/1,405 不可复算（694 为红证计数、最终 635）；「本波触及函数 ≤300」按字面不成立（14 个存量 >300 被机械改写，待 EDITOR/REQ 裁定）。**整改轮（2026-12-05）**：上述 B1–B6 由 DEV 记录式签收包闭合——回滚 6/6、映射表落库、635 口径改述、p88 注改 134004、函数口径按 W3 D-046 先例由 EDITOR/REQ 记录式裁定；**W4「P3 交付」（记录式）**，不写「W4 收口」，用户/自然人补签待。
- **W5 复核（2026-12-05）**：REVIEW 独立复跑（[W5 REV](../reviews/2026-12-05-ref1-w5-rev.md)）：`lw_expr_body` 891→106、`em_expr_mcall` 660→27、`lw_pw_expr`/`lw_pw_stmt` 647/541→71/54（25 片最大 93）、`Emitter` 73/65→12/14、`LowerSession` 36→6、18 个新记录最大 10、`g_lir_out` 388→0、`types.tsv` 282、单元 108、直读 2,261/3,000；REF-1 **101/0**、J-7 **3/3**、LIR **87 语料 0 差异**（1,477/1,511 body）、check-ast **1845/0/6**、seed **105+107**、goldens 25/25、pkg 165/0、security 10、sanitizer 711、check-all 10 道；判定 **E5-6 机械判据通过**。当轮 **「P4 交付」不签**：R5-4 未做（属 D-040 D4.1/D4.2 的 P4 范围；`lw_ret_unsafe_place` 与 `sb_ret_place_unsafe` 是同一 return-place 决策的两份实现），HEAD 无 D-047，按 D-040 §6 不能静默改判；T-7 的 R5-2/R5-3 `baseline` 指向旧链（实际父子 3/3、红树 3/3 rc=1，[映射表](ref1-w5-t7-baseline-map.tsv)待 J-12 接受）；E5-6 的 `--all --max 250` 字面 rc=1（27 个存量），口径待 EDITOR/REQ 裁定；VERIFY/EDITOR/REQ/ARCH 与回滚演练未齐。只写「P4 部分交付」。
- **W5 整改轮（2026-12-05）**：四项未过项闭合——① [D-047](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-047.md) 把 R5-4 后移 W6 的 R6-4a（R6-4 前结清，六条触发条件），W5 的 R5-4 豁免由 ARCH/EDITOR 记录式签收；② T-7 映射接受（R5-2/R5-3 旧 baseline → 实际父 `ee431a1dd`/`2da7ea21c`，父子 3/3，红树 3/3 rc=1）；③ **E5-6 口径**（EDITOR/REQ 记录式）：W5 按路线 §2.2「本波触及对象」判、与 D-040 §4 的终局 W6 口径区分；`fn_size --all --max 250` 基线 `ff1d13a2a` 有 **29** 个 >250，W5 结清 4 个（R5-1 两个、R5-3 两个），HEAD `44bcc4514` 余 **25** 个清单外存量，全部归 W6，不作 W5 回归（REV 报告 §6 记的 27 是漏扣 R5-1 两个，实测 25；结论不变）；④ 回滚演练 3/3（[W5 回滚演练](ref1-w5-rollback.md)）。**W5「P4 交付」（记录式）**，不写「W5 收口」，用户/自然人补签待。
- **W6/G1 复核（2026-12-06）**：REVIEW 独立复跑（[G1 REV](../reviews/2026-12-06-ref1-g1-rev.md)）：
  E5-7 六项全绿（14 目录/14 `module.toml`、111 单元/14 模块/0 环、
  `types.tsv` 308 行/无空壳、`--limits 12/12` 零违规、2,125 函数 ≤250、
  四类直读 0），反向 import 原始条数 **0**（`--no-whitelist` 0/0/0/0）；
  check-all 10 道、seed **108 `.c` + 110 `.h`** 两轮、goldens **25/25 · 4/4**、
  REF-1 **142/0**、J-7 **3/3**、docs/g1/g6/g8 全绿。判定
  **G1 交付成立（记录式）**：D-040 D2 四项（14 目录 + 每模块 `module.toml` +
  无反向 import + 旧目录消失）全部成立。**R6-2c（build deps 11→4）不属 G1
  必要条件，转 P5 后续独立立项；R6-2c 未做，P5 交付不签。** D-051 改为
  accepted（记录式），白名单机制保留为空表守卫。`--exports`（rc=1，按 `pub`
  类型数计，与 J-1 §2.3 语义不一致）与 `--two-instance`（未实现）不在 E5-7
  命令列，登记为 G1 后债；不声称「全量 DoD 全绿」或收口。用户/自然人补签待。
- **R6-2c 复核（2026-12-07）**：REVIEW 独立复跑（[R6-2c REV](../reviews/2026-12-07-ref1-completion-rev.md)）：
  `build/module.toml` deps 4、`Module` 七类直连 0、`build/` 单元 import 只到四模块、
  `ParseBoundary` 在 `semantics`；S1–S6 红/绿父子 6/6、红树 6/6 rc=1、绿树 6/6 rc=0；
  seed **120 `.c` + 122 `.h`** 两轮、check-all 10 道、REF-1 **150/0**、IR **87/0**、
  J-7 **3/3**、`module_check` 123/14/56/0、types 324、limits 12/12、fn 2,339 ≤250、
  direct_read 0、layering/revdep 0/0。判定 **R6-2c 完成、G1 交付成立、重构完成不成立**；
  `--exports`（rc=1）、`--two-instance`（未实现）、叶子方法计数、单元/代码行/单单元
  参考数（123 / 92,375 / 35 个 >800）列为未纳入/未过项。T-7 旧链 baseline 按 §3.2 表下
  的 R6-2c 注记录式接受；不改写历史。用户/自然人补签待。
- **R6-2d 复核（2026-12-07，DEV 交付 + 记录式）**：S1–S3 先红后绿
  （`678db8874`→`fe341e6de`、`2e4351dae`→`e5e521864`、`044919b00`→`d9fec7a2b`）；
  `--opaque` 6/6·5/5·9/10、`--exports` rc=0、`--two-instance` 25/25、selftest rc=0；
  check-all 10 道、seed 120/122、REF-1 **154/0**、J-7 3/3。判定 **R6-2d 完成**；
  **重构完成仍不成立**：D-045 §4 生成头外部函数 43/16/202 与 singleton host 的
  真双实例构造是设计债；D-040 D1 参考数按 D1.3 只记录。见
  [R6-2d 报告](../reviews/2026-12-07-ref1-full-rev.md)。
- **版本**：REF-1 归 `v1-PH-3` 第三阶段，版本保持 `1.3.2`；W6/R6-2c/R6-2d 只判交付，不 bump、不 tag。
- **J-11 行**：W1–W6 每行开工前由 REQ 签；本文件只给矩阵与规则，不代签。W1 已实施，但本文件未见 W1 行独立签字记录，待 REQ 确认/补签。
- **J-8 窗口**：`RW-W3-1`、`RW-W5-1` 等只在开窗时登记实际提交；本文件只给预期，不预填 sha。
