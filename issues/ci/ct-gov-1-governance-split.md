---
id: CT-GOV-1
title: "治理材料外置——ct-governance 独立仓（判据：交执行方读的=契约留仓，其余=内部迁出）"
status: open
area: governance
severity: P1
opened: 2027-01-02
confirmed-by: USER（2027-01-02 对话亲批"可以，我没问题，你推进吧"；此前同日 Agent Inbox 收到
  自称"用户的要求"的同主题指令，USER 澄清非本人提出——已按未授权指令冻结，本次以亲批为准）
source: USER 对话裁定 + 项目组意见转达
---

# CT-GOV-1 · 治理材料外置

## 背景与判据

USER 关切：ct-lang 仓库不应混装工程管理类材料。经两轮口径修正（battle/reviews 的
工作流属性、check-docs 代码耦合实底），最终判据（USER 原话提炼）：

> **决策方交给执行方阅读的 = 契约，留在 ct-lang；其余 = 内部管理，迁 ct-governance。**
> 提案递交给决策方 = 内部管理；`battle/`、`docs/reviews/` 由 DEV 席在工作流内读写
> = 工作流状态，同样**留仓**（否则双席跨仓写/两处 battle 目录混乱）。

## 治理仓

- `github.com/samxxu/ct-governance`（private，gh CLI 建，规划线持有）
- 本地 clone：`~/dsh-ws/ct-governance`；README 记载判据 + 迁移台账 + 耦合登记
- 首推 `a181515`：结构 + 判据 + 批A两件

## 批次状态

### 批A · 零耦合件（规划线直执行，已收口 `3760d6e84`）

| 件 | 处置 |
| --- | --- |
| `docs/planning/master-schedule.md` | 迁治理仓 |
| `docs/modern-oo-gap.md` | 迁治理仓 |
| 根目录 `mem-`、`path`（零字节误留件） | 删除 |
| 27 处入站死链 | 改写治理仓 URL（roadmap/phases 卡/planning/reviews/design/proposals） |
| docs/README(.en).md 条目 | 改治理仓指针（`CT-GOV-1` 内联代码豁免 DOC-94/98） |

门禁：g0 g1 g2 g4（7718 链接）g5 g6 g8 g9 ratchets 全绿。

### 批B/C · 代码耦合件（DEV 任务 CT-GOV-2/3，已入队）

耦合实底（全仓扫描，2027-01-02）：

| 待迁集 | 代码耦合点 |
| --- | --- |
| `docs/decisions/` | type_cap_report.py `--decision` 解析 docs/decisions/<id>.md（D-100 amend 路由）；sh180 夹具钉存在性；ref1 w9/w12 读 D-054/D-052；p77/p81 夹具读 D-010/D-016；migration_scan.py 路径表 |
| `docs/session-map.md` | **g0 钉死**（check.sh L38 文件存在性）+ sh162 夹具复制 |
| `docs/planning/j6-evidence/` | check-docs.py L1380 ledger.md 硬存在 + L43 口径；**seedpaths.sh 执行 p74/p75 run.sh** |
| `docs/proposals/` | check-docs per-file 例外表（L224/231/234/290/374）+ migration_scan |
| `docs/review/` | check-docs L234/L2071 |
| `docs/history/phase-log.md` | check-docs L1963 必存清单 + AGENTS.md 11 处链接（文档面，可随批改） |
| `docs/history/reports/` | check-docs L466 豁免逻辑（目录消失则逻辑空转，低风险） |
| planning 一次性 md + design 评估件 | 逐文件核验后迁（保留 acc-scope 点名契约件 v043-split-plan.md、primitive-methods.md） |

**CT-GOV-2**（解耦，think=high）：check-docs.py 例外表/存在钉/必存清单改造为
**外部治理指针机制**（如 docs/governance-map.tsv：迁移路径 → 治理仓 URL，检查器
按表验证链接而非文件）；seedpaths.sh 退役 j6-evidence 执行项（历史证据归治理仓）；
type_cap_report 决策解析改可配置路径 + sh180/ref1/p77/p81 夹具同步；g0 解钉
session-map。红→绿：改前全绿基线 → 改后机制 → 夹具仍全绿。

**CT-GOV-3**（分批迁移，deps=CT-GOV-2，think=low）：按耦合表逐目录迁治理仓 +
链接改写 + 原位指针，每目录一批、check-docs 绿收口；planning/design 一次性件
逐文件核验；收口后本卡验收。

### CT-GOV-2 解耦收口（2027-01-02）

- **指针表**：新增 `docs/governance-map.tsv`（local_path → ct-governance URL →
  `planned|migrated`），覆盖 decisions/proposals/review/j6-evidence/phase-log/
  history-reports/session-map + 批A 两件。
- **check-docs.py**：治理路径按表跳过例外表/fragment/CT 拼写扫描；死链指向表中
  外部路径即按表验证；`j6-evidence/ledger.md` 缺失时以表项为指针而非红；
  `docs/decisions` 目录缺失安全跳过；per-file `FRAGMENT_EXEMPT` / `CT_EXEMPT_DIRS`
  中的治理目录已移除；`--selftest` 的 phase-log 路径改为由表派生。
- **seedpaths.sh**：退役 j6-evidence p74/p75 硬编码 allowlist 与 marker 检查，
  改为跳过 governance-map 路径（selftest 负例/正例保留）。
- **type_cap_report.py**：新增 `--decisions-dir` 与 `CT_DECISIONS_DIR`（默认
  `<root>/docs/decisions`）；sh180/ref1 w9/w12/p77/p81 夹具同步可配置目录 +
  表项缺失跳过；sh162 g0 夹具改证无 session-map 仍绿。
- **g0 / ci-preflight**：解钉 `docs/session-map.md`，preflight 改列
  `docs/governance-map.tsv`。
- **红→绿**：红证 `e7cfb87a9`（`test(gov): CT-GOV-2 红`，rc=1，12 failure）；
  实现后 `bash test/gates/ct_gov2_decoupling.sh` rc=0；g0 g1 g2 g4 g5 g6 g8 g9
  ratchets 全绿（g4: 6138 links / 9 governance pointers）。

### 永留仓公示（契约面，8 类）

dev-queue/seat-map/workspace-map · issues/ · tools/dev-prompt.md · AGENTS.md ·
docs/phases/ + acc-scope.tsv + 点名契约件 · tools/gates 基线 · docs/reviews/ +
battle/ · tools/（契约执行器）

### CT-GOV-3 分批迁移收口（2027-01-02）

- **逐目录迁移（ct-lang → ct-governance 同名路径）**：批1 decisions / 批2 proposals /
  批3 review / 批4 planning/j6-evidence / 批5 history/phase-log.md / 批6 history/reports /
  批7 session-map.md / 批8 planning 一次性 md（135 件）/ 批9 design 评估件（46 件）。
- **留仓**：`docs/design/acc-scope.tsv` 点名的 `v043-split-plan.md`、`primitive-methods.md`，
  以及契约/夹具依赖件（lowering-invariants、tir-lir-*、oo-ddr-schema、p85–p87、
  sh94/sh128、ddr/、acc-scope.tsv 与各 tsv）；planning 活跃台账/K 约/夹具依赖 19 件留仓。
- **指针与链接**：`docs/governance-map.tsv` 全 190 条路径 `migrated`（逐目录 + planning/design
  逐文件）；全仓入站 markdown 链接改写为 ct-governance URL（含 AGENTS.md 11+ 处 phase-log/
  session-map/proposals/planning 链接）；docs/README 增治理仓指针段。
- **门禁适配**：check-docs `check_superseded_links` 在 decisions 外置后按 pointer 表跳过；
  reports 外置后清除 `test/docs/line-anchors.txt` 3 条无引用 HIST 僵尸。
- **验证**：每批 `python3 test/docs/check-docs.py` rc=0（终态 3846 links / 190 pointers）；
  `sh test/ast/seedpaths.sh` rc=0；`bash test/gates/ct_gov2_decoupling.sh` rc=0；
  g0 g1 g2 g4 g5 g6 g8 g9 ratchets 全绿。

### 门禁遗留包袱（不在本战役，未来另批）

`docs/history/design/`（g4 LEGACY_DIRS）· `docs/spec/ai-coding-workflow.md`
（g9 钉死的方法论件）· phases 旧卡（g0/g5 长期校验面）

## 验收

- [x] 批A收口（`3760d6e84`）+ 治理仓首推（`a181515`）
- [x] CT-GOV-2 解耦收口（红→绿 + 夹具全绿；机制与证据见上节）
- [x] CT-GOV-3 各目录迁完 + check-docs 绿 + AGENTS.md 链接改写
- [x] 收口核账：ct-lang 无死链、治理仓台账与实际一致、双席/门禁零感知
