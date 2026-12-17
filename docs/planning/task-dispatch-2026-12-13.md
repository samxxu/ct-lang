# 任务派工总清单（2026-12-13，USER 指令落库）

> 排期权威：[master-schedule](master-schedule.md)（2026-12-13 方案 1 再锚定）。
> 本文按 USER 指令汇总：**§1 DEV 立即指令**、**§2 已排期任务全景**、**§3 未排期任务全景**、**§4 排期缺口登记**。
> 单写者纪律：`selfhost/ct-ast/**` 源码线串行；上一项未收口，下一项不因日期自动开工；
> 完成以推送为准（[D-092](../decisions/D-092.md)：谁提交谁推送、当次会话内）。

## §1 DEV 立即动作（按序执行）

| # | 指令 | 验收 / 产出 |
| --- | --- | --- |
| **D-1** | **收口在途改动**：工作区现存 7 文件未提交（`selfhost/ct-ast/emit/EmitHeader.h.ct`、`EntryWriter.h.ct`、`ShellWriter.h.ct`、`lir/LModule.h.ct`、`lir/LowerEntry.h.ct`、`selfhost/types.tsv`、`tools/gates/type-cap-baseline.tsv`），判定归属批次（S3 后段 / S4 前置）→ 完成 → `check-all` 绿 → 提交 → **当次推送** | 0 dirty / 0 ahead；在此之前不开任何新源码窗 |
| **D-2** | **SH-190 复现定性**：受控容器（≤1 GiB RAM，GCC 12，Linux）跑自举构建取峰值 RSS；红/绿证回卡 | 复现 → P1 插队源码线；不复现 → P2 并入 M2 OOM 语义（[SH-190](../../issues/selfhost/sh190-scratch-unbounded-growth.md)，[D-094](../decisions/D-094.md)） |
| **D-3** | **SH-191 复核**：CI 加 GCC 12 job 或容器跑 `check-seed.sh`；确认 `-Wformat-truncation` → 修 StmtMatch 缓冲（快赢包节奏）；顺带评估 check-seed 门钉工具链 | 红/绿证回 [SH-191](../../issues/selfhost/sh191-stmtmatch-format-truncation-gcc12.md)；门禁工具链结论落文档 |
| **D-4** | **SH-182 修复小窗**：S3 收口后、S4 开工前（2–3 天）——trait impl 自递归 + static-call 接收者两条解析限制 + 正/负例 + seed 重钉 | 两片段可编译；`check-ast` 0 failed；seed 两轮逐字节（[SH-182](../../issues/selfhost/sh182-method-resolution-limits.md)） |
| **D-5** | **CI-22/23**：12-15～17 窗修复发布链 + 负例 | 红/绿证 + 负例（[CI-22](../../issues/ci/ci-22-release-pipeline.md) / [CI-23](../../issues/ci/ci-23-installer-seed-manifest.md)） |
| **D-6** | 之后按 §2 源码线队列**串行**执行；每项收口 = 红→绿证 + 独立 PATCH（V-3，`1.7.13` 起）+ 推送 | 每卡验收节 |
| **D-7** | **SH-193 g1 残留收口**：free_fn/type_level 双门禁 5+1 违规清零或合法 pin（D-1 后立即，随 S4 批次尾；不得为清红宽基线） | 双门禁官方口径绿；check-ast 0 failed（[SH-193](../../issues/selfhost/sh193-g1-residual-closeout.md)，[D-095](../decisions/D-095.md)） |
| **D-8** | **SH-194 libc 棘轮门禁**（01-22～24，`tools/` 线）：基线以官方 grep 口径上线时点实测重 pin（外部报告 `free(` 1,057 与官方 632 不符，勿用） | 注入负例红、上线全绿；selftest 5 夹具（[SH-194](../../issues/selfhost/sh194-libc-ratchet-gate.md)） |
| **D-9** | **致 OO 会话**：S4-01 任务板行"基线 D-094"编号撞车（D-094 已被审计决策占用）——基线裁定另立 **D-096** 落档并在任务板改引；此后批次卡验收清单**必须含 g1 双门禁** | D-096 落档；任务板改引（[D-095](../decisions/D-095.md) §2.4/2.5） |
| **D-10** | **快赢包扩容**（pass-2 审计，2026-12-13 USER 批）：SH-196（TypeInitRewrite 下溢溢出，P1）/ SH-197（包管理加固四项）/ SH-198（SEC-09 harness locale）并入快赢窗；SH-183/188/190/189 证据已回填 | 快赢窗 01-13～15（§2.1）；各卡验收（[SH-196](../../issues/selfhost/sh196-typeinitrewrite-underflow-overflow.md) / [SH-197](../../issues/selfhost/sh197-pkg-manager-hardening.md) / [SH-198](../../issues/selfhost/sh198-sec09-harness-locale.md)） |
| **D-11** | **致 OO 会话**：SH-204（`pend_ls`/`pend_le` 未初始化，S5.5 `#c-name` 引入的 `-Wmaybe-uninitialized` 回归）**随 S5.5 批次尾立即修**（声明处 `= -1`，1 行）；pass-3 其余发现已立案 S7 后队列（[D-098](../decisions/D-098.md)），**1 月窗不动** | `-Wmaybe-uninitialized` 0 命中；seed 两轮逐字节（[SH-204](../../issues/selfhost/sh204-parseunit-pend-uninit.md)） |
| **D-12** | **治理尾项三连清（2026-12-14 USER 批）**：①**SH-193 g1 收口**——违规已从 5+1 恶化至 **11+1**（S6 改名批次新增 6 处），逐函数判定清零或合法 pin，**不得为清红宽基线**，含 `check-all` 硬链接入 g1（根因修复，卡内验收带负例）；②**SH-204 一行修**（D-11 项，至今未执行）；③**积压 12 个提交当次推送**（D-092） | g1 双门禁绿 + 负例检验；`-Wmaybe-uninitialized` 0 命中；0 dirty / 0 ahead（[SH-193](../../issues/selfhost/sh193-g1-residual-closeout.md)） |
| **D-13** | **致 OO 会话（随批清四小项，2026-12-14 USER 批）**：①**DG-03**：S6 改名后 6 个悬挂名（`ct_closure_table`/`ct_hoist_ref_table`/`ct_hoist_slot_table`/`ct_into_table`/`ct_own_table`/`ct_param_table`）同步 `lir/module.toml`、`selfhost/types.tsv:320-349`、`docs/design/oo-accessors.tsv:20-28`；②**DG-12**：`oo-type-spec.tsv:247` target 改 `DiagCfg`；③**DG-15**：`cli/module.toml`/`grammar/module.toml` 修剪未用 `deps`；④**DG-08**：`ModuleBoundary.h.ct:451,458-462` 堆分配替代栈缓冲（钻 fixed_buf 棘轮，注释自白）→ 改 `String`/`Str` 视图并删自白注释 | 三份台账 grep 悬挂名归零；`check-naming --check` 除 S6 在途项外无新增；棘轮防 gaming 见 [SH-194](../../issues/selfhost/sh194-libc-ratchet-gate.md)（[评审报告](../reviews/2026-12-14-selfhost-dogfooding-review.md) §4） |
| **D-14** | **致 ARCH（M0 窗 12-15～17 顺带三件，免挂到 2027-07）**：①**签收** [LANG-73 Q1](../../issues/lang/lang-73-file-type-family.md) 事实结论（`.m.ct` 现状不可承载函数定义，分支 B 生效——我们已代查，只差签收）；②**初裁** [SH-207](../../issues/selfhost/sh207-types-ledger-reclass.md) 的零字段 `*Ns` 类型 kind 归类规则（host vs 新增 `ns`——LANG-73 Q3 对账门禁的前置语义）；③**S7-02 companion DDR 方向**：LowerSession 160（主战场，dogfood 评审 97 实例方法盘点为底料）与 Parser 38 的拆分归属裁定（[D-099](../decisions/D-099.md) 裁定二，OwnHost 已冻结不在其列） | **USER 2026-12-15 裁定：三件连事实备料（字段访问矩阵、依赖/调用点表）全部归 ARCH 席位执行**，计划线不代备（DEV 备料 778efe752/153cea372 已入库可作起点）；M0 双签（REQ+ARCH）同窗自理。**升级条款：12-17 窗闭仍无产出则呈 USER 亲裁或改派**。REV 12-18～24 窗顺带复核 |
| **D-15** | **复 DEV S7-01/S7-02 方向征询**：①OO 四 checker 挂 **ci-gates 新子节**（方案 C，[D-099](../decisions/D-099.md) 裁定一）——check-all 硬链 + T-7 负例先红 + 人为注入必红；②**PkgInstall 16 授权先行**（migrate_v2_legacy→PkgMigrateOps，DDR 留 ARCH 复核位）；OwnHost 冻结；LowerSession/Parser 归 M0 窗 ARCH（D-14③） | [D-099](../decisions/D-099.md)（USER 2026-12-14 批准） |
| **D-16** | **急件：LANG-73 编译器支持包，OO 收口后立即开工（USER 2026-12-15："OO 化一完成就可以着手，比较急"）**：①编译器检查实现（`.type.ct` 禁自由函数 + `.trait.ct` 白名单语义启用，2–3 天，先红后绿 T-7）②[SH-207](../../issues/selfhost/sh207-types-ledger-reclass.md) 重分类实施（37+14，kind 方向按 M0 窗裁定）③OO 门禁子节灰度（D-099 方案 C：check-all 硬链 + 负例先红 + 人为注入必红）——**插 M1 窗头部 12-18～24，M1 四卡顺延至 12-25～01-02**；P1 三小卡（SH-199/200/190）改随 M1/M2 批间空隙随批清；后续迁移批次与全局波次见 [post-oo 定序](post-oo-queue-ordering.md) 2026-12-15 修订版；**迁移批次不做格式化**（USER 2026-12-15 最终裁定：只换扩展名不改布局，全量 `ct fmt` 一次性锁形在 T4） | [D-099](../decisions/D-099.md) 方案 C + post-oo 修订（USER 批准） |
| **D-17** | **OO 收口确认（12-16）+ 前移预案执行（USER "同意，你安排吧"）+ 急件包立即开工**：①S7 收口（SH-178/179/180/213 verified）已确认；②P2+P3 正式窗回写——SH-201 **01-22～23**、LANG-73 迁移 **01-26～02-20**、SH-195 **02-23～04-10**、SH-209 **04-13～24**（P4 不变）；③**急件包立即开工**（D-16 的"OO 收口后立即"条件已触发）：LANG-73 编译器检查（T-7 先红）+ [SH-207](../../issues/selfhost/sh207-types-ledger-reclass.md) 重分类（窗口改 **12-16～12-24**）+ OO 门禁子节灰度（D-099 方案 C）→ 随后 M1 四卡（12-25～01-02，急件包插头部不变） | post-oo 前移预案（USER 批准 12-15、执行 12-16）+ D-16 |
| **D-18** | **dev 三问裁定（[D-102](../decisions/D-102.md)）**：①deviation `released-tag-source-unbootstrappable` USER 亲签（缓解充分）；②**D-100/D-101 交 EDITOR 签收**（执行级 amend，M0 已裁方向；新语义打回不代签）；③**C 不做**——急件包优先（D-17），LANG-72 A2 随 M1/M2 批间空隙随批清，P2 队列照已定排期执行 | [D-102](../decisions/D-102.md)（USER 2026-12-16 批准） |
| **D-19** | **前移撞车修正（2026-12-16，USER"那你调整一下吧"批准）——D-17② 窗口与 1 月已批准窗（B3/A3 01-24～26、SH-170～174 01-27～02-05、LANG-65 02-06、SH-189 02-07～08）双重订占 14 天，作废重排**：①SH-201 并入审计快赢包 **01-13～16**（硬前置 SH-188 同包先清）；②GATE-SEC 顺延 **01-17～21**（不越 01-24 B3/A3 边界）；③LANG-73 迁移批次 **02-09～03-06**（1 月窗 02-08 止腾空后启动；迁移不做格式化不变）；④SH-195 **03-09～04-24**（D4→D3→D2 不变，D2 压轴）；⑤SH-209 **04-27～05-08**；⑥P4 不变。**硬门禁：任何前移只能占用实际腾空的窗——"实际腾空才算腾空，预计腾空不算"，前置核对为开工硬条件非清单** | [post-oo 定序](post-oo-queue-ordering.md) 撞车修正注记 + [master-schedule](master-schedule.md) §5.2 已同步（2026-12-16） |
| **D-20** | **并行提前包（2026-12-16 USER"同意"批准，三项）**：①tools 三线 **SH-177/194/208** 提前至 **12-17～19**（tools 线不占 selfhost 单写者；D-8 基线以官方 grep 口径上线时点实测重 pin 的条款不变）；②**SH-181 余项夹具 + TEST-34** 转 test-only 并行线 **12-17～19**（SH-181 主卡 status 仍归 REV/REQ 裁定，不因夹具先行变更）；③**DOC-118 与 SH-193 的验收复核由 planning 线径行**（REV 12-18～24 窗顺带，不再挂请示）；④**收口三件套已入 AGENTS.md §8.3 提交要求表**（提交级 commit 即推 + 版本级 fix 只进 CHANGELOG/phase tag 即推 + 发布级 Release 对象；后续发现漏项**打回原会话补齐**，不再代推） | AGENTS.md §8.3 + [master-schedule](master-schedule.md) §5.2 + 五卡窗口已同步（2026-12-16） |
| **D-21** | **立 `v1-PH-8` 收口 LANG-73 编译器支持面（2026-12-16 USER 批准方案 A）**：范围 = 急件包编译器面（S0 红证 `0b682fe88` / S1 形态硬错 `1e13c2a72` 已交付）+ **S2 OO 门禁子节灰度**（D-099 方案 C：ci-gates 子节 + `check-all` 硬链 + T-7 负例先红 + 人为注入必红）+ N1～T7 验收；**S3 收口 = `v1.8.0`**（MINOR=8，PATCH 归零）：`CTC_VERSION` / 版本落点 / CHANGELOG 同步 + annotated tag `v1.8.0`（message 含 phase-id 与收口 sha）+ `gh release create` Release 对象 + **`git archive v1.8.0` 种子自举判据**（偏离收敛条款），目标 **12-24 前**；**迁移批次（02-09～03-06）不占 MINOR 随批交付**，SH-207 延期 P2 不入本卡；收口前的 fix 提交仍按 V-3 挂 `1.7.x` | [phase 卡](../phases/v1-PH-8/card.md)（E8-1～E8-6 开卡冻结）· [LANG-73](../../issues/lang/lang-73-file-type-family.md) 卡验收 · [D-099](../decisions/D-099.md) 方案 C |
| **D-22** | **发布资产事故处置（[CI-24](../../issues/ci/ci-24-release-assets-missing.md)，2026-12-16 USER 实测 install.sh 404）**：①根因 = PUBLISH_TAGS 止于 v1.7.16 + 手工空壳补建触发 release.yml:216 existing-release 护栏——planning 线已代执行：变量补 v1.7.17/18、删空壳、workflow_dispatch 原生重跑（run `49737255349` / `49737335453`），**DEV 核对两 run 全绿 + 五资产齐 + 实测 install.sh 全路径**，回填 notes 后在 CI-24 卡转 verified；②**release.yml 补防再犯红噪**：tag-only 路径在 run summary 打 `publish: skipped (tag not in PUBLISH_TAGS)` 一行（随批清，不占号）；③**main CI 现红**（run `49731792889`：governance G0/PN-2 + AST suite + G1～G9 OO subsection 三 job 红）——违反 AGENTS.md §8.3 本地先行纪律，**打回：本地全绿（Podman 复现）后再推，S2 残项修法（run_gate 连锁 5 文件）先在本地验**；④v1.7.14 不补资产（不可自举快照，deviation 已记录） | [CI-24](../../issues/ci/ci-24-release-assets-missing.md) · AGENTS.md §8.3 收口三件套（资产级修正） · run `49731792889` |
| **D-23** | **DEV 三问裁定（2026-12-16，planning 线径行，REV 复核签收）**：①**p88/metrics 191151 vs 文档 191152**——裁定以 191151 为准重 pin：DEV 对照编译器实验（baseline 与 patched 一致）证明与改动无关，初始行 191152 属早期记录口径；[p88_metrics.md](../history/p88_metrics.md) 链尾已补复测注记（D-8 实测重 pin 条款），**DEV 把棘轮基线重 pin 到 191151**（随批清，不占号），SH-194 卡红例按此消解，REV 12-18～24 窗签收；②**check-goldens-ast 直调 6 失败**——裁定非回归：直调缺 `CT_AST_KEEP` 环境契约（check-all 经 `run_gate` 注入），canonical 入口 = `check-all`（33/33 绿）；DEV 给 fail-fast 文案（缺 `CT_AST_KEEP` 时明确报"经 check-all 调用或 `export CT_AST_KEEP=<ct-ast 路径>`"，随批清）；③**SH-194/TEST-34 status 归 REV/REQ**——确认，DEV 未改是对的，REV 12-18～24 复核窗签收 | [p88_metrics.md](../history/p88_metrics.md) 链尾 · [SH-194](../../issues/selfhost/sh194-libc-ratchet-gate.md) 卡红例 · `selfhost/check-all.sh:138` |
| **D-24** | **悬空清扫 + 窗口同步（2026-12-16 USER"可以按你的建议来"批准，12 卡 1 表）**：①定序：SH-190→**SEC 批 02-03～05**（S7 已收口，原"S7 后队列"触发满足；D-094 条款不变）、SH-191→**02-07～02-08**（随 SH-189）、SH-192→**04-27～05-08**（随 SH-209 随批清）、LANG-66→**P4 队列**（D-088 触发满足即定序，M3 收口后批间空隙优先）、LANG-69→**tools 线 01-22～01-24**（SH-177/194/208 提前腾空窗，`ct fmt` 定形步仍按 T4）；②窗口同步：SH-159～163 五卡 GATE-SEC 01-15～20→**01-17～21**（D-19 漏网）、LANG-65 旧 F5→**02-06**、LANG-62 backlog→**M4 窗 06-22～07-31**；③master-schedule §5.2 四行同步。**至此 open 卡全部有窗或真实触发，无悬空** | master-schedule §5.2 + 12 卡窗口行（2026-12-16） |
| **D-25** | **悬空清扫补漏 + §3 刷新（2026-12-16 USER"可以"批准）**：①发现 D-24 盲区——状态行非加粗格式（`\| 状态 \| open \|`）的卡漏检：**SH-199/200/202/203/205/206 六卡仍挂"S7 后队列"**（S7 已 12-16 收口）；②归置：六卡→**M1/M2 批间空隙随批清，余量随 SH-195 窗（03-09～04-24）**（SH-199/200 系 D-16 归置的卡面同步；202/203/205/206 比照同先例，USER 批准）；③§3 刷新：移除已排期行（SH-190/191/192/195、LANG-66/69）与已拒绝行（SH-181 rejected），登记 tools 改进项（issue_ledger 认非加粗状态行，随批清不占号）；④M3–M6 行补注：M0 定标已落地，签收在 REV 12-18～24 窗，M6 随签收一并定。**至此含非加粗格式卡在内，台账零悬空** | §3 未排期全景（重写）+ 6 卡窗口行（2026-12-16） |
| **D-26** | **H0 板卡冻结 + 硬件到货处置（[D-103](../decisions/D-103.md)，2026-12-16）**：USER 已购 RP2040 Pico + 在库 ESP32（Xtensa 不覆盖）——**H0 冻结 = RP2040 Pico**（Pico SDK + `arm-none-eabi-gcc` + UF2），**REQ-HW-020 参考工程解除 H0 依赖、进入可执行**：P0 = UART/GPIO/状态机板上跑通，P1 = ISR + DMA 通道过 A1–A10 + 生成 C 与手写 C 体积/周期/栈对比；窗口 = **今晚 12-16 clone + 工具链侧打通 → 12-17 正式 P0 → 12-18 verified**（源码线 PH-8 刚收口、M1 未启动，空窗 8 天，硬件线全力推进；test-only 并行；烧录 USER 仅需按 BOOTSEL 拖文件一次）；随 REQ-HW-021 构建集成同批；**TEST-22 T22-H 保持 deferred**（非 STM32F4 等价板，不移植 scope；可选补购 Discovery ¥100～150 原样收口） | [D-103](../decisions/D-103.md) · [hardware-readiness](hardware-readiness-requirements.md) §在库硬件 · [TEST-22](../../issues/testing/test22-dma-real-transfer-hardware-gated.md) 处置段 |
| **D-27** | **Pico REQ-HW-020 P0 今晚启动指令（v1.8.0 刚收口 + USER 板子整晚插着 BOOTSEL）**：DEV clone pico-sdk + blinky 工具链侧打通 → 明天 12-17 正式 P0（具体 checklist + USER 配合见下方补充段） | 板卡健康已验证（BOOTSEL v3.0，INFO_UF2.TXT） · selfhost 源码线 12-17～24 空窗 |
| **D-28** | **排期再优化 + 真板夹具非常规化（2026-12-16 USER 裁定）**：①**夹具纪律**——真板夹具非常规夹具：仅一次性 bring-up 验收（累计上板 ≤3 次），P0/P1 固件逻辑验收后以 Renode 等价 Cortex-M 模型复刻进 CI 常规回归，此后一切回归容器/模拟器内跑，**无需插线插板**；分歧时真板仅仲裁抽检（[hardware-readiness](hardware-readiness-requirements.md) 执行口径段）；②**空窗利用**——SH-202/203/205/206（pass-3 P2）从 M1/M2 批间**提前至 12-17～24 源码线空窗随批清**，M1/M2 压力减小；SH-190/191/192 原窗不动 | 4 卡窗口行 + master-schedule §5.1 空窗行（12-16） |
| **D-29** | **P0 夹具 USB-CDC 缺口打回（2026-12-17 planning 线预检发现，烧录预算保护）**：`test/hardware/p0/run.sh` 的 CMakeLists heredoc 只有 `pico_enable_stdio_uart(p0 1)`——ELF 实测 **USB CDC 零符号**（仅 `stdio_uart.h` 引用 + usb_power_down 平台位），而 README 板上步骤是 `cat /dev/cu.usbmodem* > uart.raw`：照此固件烧录后串口设备不出现、字节证据抓不到、**浪费 D-28 ≤3 次上板预算中的一次**。**DEV 一行修复**：CMakeLists heredoc 加 `pico_enable_stdio_usb(p0 1)`（TinyUSB 随链，容器可编）→ 重跑 run.sh 四道检查 → 重出 p0.uf2 → **然后才烧**（那次才算上板 #1）；顺带在 README「板上一步」注明烧录后需拔插一次（无 BOOTSEL）触发固件重跑，`cat` 才能捕获开机 5 行。planning 线已用稳定路径复刻整条流水线验证（8064 字节与 DEV 值一致），产物留存 `.temp/p0-build/` | [run.sh](../../test/hardware/p0/run.sh) L57-66 · [README](../../test/hardware/p0/README.md) 板上一步 · ELF nm/strings 预检证据 |
| **D-38** | **迁移段 0 前移 + FieldRow.trait.ct（USER 2026-12-17 指令"首先将当下的 .h.ct 迁移为 .type.ct，FieldRow.trait.ct 也要完成"）**：①**段 0 前移 12-18～24**（原 02-09～13）——内容：loader 双扩展名（导入解析 `.trait.ct`→`.type.ct`→`.h.ct`→`.m.ct`，红测试先行）+ 1a 白名单收紧（一文件一 trait）+ **FieldRow.trait.ct 示范迁移**（Symbols.h.ct 的 FieldRowOps → 独立 `FieldRow.trait.ct`，全仓唯一真多态 trait：StructDef + StructTmpl 双实现，基名=trait 名）；②**前置核对硬门禁已核**：SH-203/206 因红证门槛未裁实际无法施工，12-18～24 源码线实际腾空（符合"实际腾空才算腾空"）；**REV 裁决后 203/206 随时插队回收，段 0 未完部分让位顺延**；③**段 1/2/3 维持 02-09～03-06**（01 月源码线已批准窗不占用，D-19 教训）；④04-27～05-08 SH-209 窗按 D-37 折叠 180 个单实现 trait（薄 trait 34 个优先）；⑤普查扫描器（12-26～01-02 tools 线）不变，产出校准段划分。master-schedule §5.1 与 LANG-73 卡同步 | [LANG-73](../../issues/lang/lang-73-file-type-family.md) · [普查报告](../reviews/2026-12-17-trait-usage-survey.md) · master-schedule §5.1 |
| **D-37** | **伪 trait 纠正方向（USER 2026-12-17 设计裁定，接 [普查报告](../reviews/2026-12-17-trait-usage-survey.md)）**：①**单实现接缝 trait 折叠为固有 impl**——USER 判定 `XxxOps` 打包式命名非 OO 特征表达，174 个单实现 trait 应折叠（trait 声明删除、方法并入宿主固有 `impl S { }`；语言能力已具备，规范 §3）；②**ARCH 设计先行**：折叠方案（trait→固有映射、命名清理、分域批次）入 **01-27～02-06 ARCH 设计窗**（第三设计项）；③**实施归 SH-209 窗 04-27～05-08**（架构卫生 backlog，语义正合）；④**与 LANG-73 迁移解耦**：迁移保留 trait 现状内联进 `.type.ct`，折叠在其后，文件家族语义不受影响；⑤**未来真 trait 命名原则**入规范 §5：trait 必须描述特征（Comparable 式），禁 `XxxOps` 操作打包式命名。固有 impl 语法事实：`impl S { }` 成员 + `static` 静态方法均已支持（TModule.h.ct 实例） | [语言规范 §5](../../docs/language-spec.md) · [普查报告](../reviews/2026-12-17-trait-usage-survey.md) · [SH-209](../../issues/selfhost/sh209-arch-hygiene-backlog.md) |
| **D-36** | **LANG-73 迁移执行方案定稿（USER 2026-12-17 裁定三点）**：①**导入搜索顺序**：`.trait.ct` → `.type.ct` → `.h.ct` → `.m.ct`，且**同基名互斥不变量（USER 2026-12-17 明确，含 `.m.ct`）**：`X.h.ct` / `X.type.ct` / `X.trait.ct` / `X.m.ct` **四者同一包内不得并存**（否则导入语义歧义）；门禁化：普查扫描器顺带检查同名冲突；迁移段改名一律 `git mv` **同 commit 原子改名**，杜绝过渡期同名双文件；②**单实现 trait 内联规则**：单一实现的 trait **可不建独立 `.trait.ct`**（随宿主类型留在 `.type.ct`），多实现 trait 必须独立 `.trait.ct`，且**一个 `.trait.ct` 文件只允许一个 trait**（USER 2026-12-17 裁定，OO 风格，已入 [语言规范 §1](../../docs/language-spec.md) 类型文件家族节；1a 白名单收紧"一文件一 trait"由编译器侧段 0 同批落，红测试先行）——分类判定闭合：`pure-type` 与"仅含单实现 trait"均直落 `.type.ct`，多实现 trait 按一 trait 一文件拆分；④**命名锚定**：`.trait.ct` 基名 = trait 名；`.type.ct` 基名 = 文件主类型（普查扫描器据此定改名目标基名，无主导类型/多候选并列的文件标记待拆）；③增量策略三段确认（loader 双认先行 → 叶子 → 中层 → 上层 → 03-06 收窄收口）。**执行五步**：(a)**分类普查扫描器**——tools 线 **12-26～01-02**（与 M1 源码线并行）：逐文件判定 `pure-type / has-single-impl-trait / has-multi-impl-trait / mixed`，输出拆分切线建议表，**普查结果校准段划分**（前置核对硬门禁：普查完才算数）；(b)**段 0 loader 双扩展名**——迁移批头部 **02-09～13**（selfhost 源码线，红测试先行，随 v1.8.x PATCH，硬前置不绿不开工段 1）；(c)**段 1 叶子 ~13 个**（lex/diag/ast/symbols/cli，02-16～20）→ **段 2 中层 ~41 个**（source/pkg/build/tir/lir，02-23～27）→ **段 3 上层 ~74 个**（program/semantics/emit/grammar，03-02～05），每段改名字→分类落位→拆分→check-all + seed 自举绿→PATCH；(d)**03-06 收口五连**：128 归零 → ~~删 loader `.h.ct` 运行时查找~~ **保留不删（USER 2026-12-17 追加裁定：`.h.ct` 查找可以留着，以后再裁定要不要删）** → `ct fmt` 首次全量锁形（D-35）→ 棘轮重 pin → seed 两轮逐字节；(e)**术语纪律**：迁移段 M1/M2/M3 = LANG-73 提案段，与 MEM-OWN M1/M2 无关。LANG-73 卡已同步 | [LANG-73](../../issues/lang/lang-73-file-type-family.md) · [PkgInstall.h.ct](../../selfhost/ct-ast/pkg/PkgInstall.h.ct) L1469（loader 现状） · master-schedule §5.1 |
| **D-35** | **D-34 冲突修正（planning 线复查发现，同类于 D-19 教训）**：`ct fmt` **首次全量锁形是源码线独占动作**（改 `selfhost/**` 全量 + seed 重生成），而 1 月源码线全满（快赢包→GATE-SEC→SH-167→SH-154→B3/A3→SH-170~172→SH-173/174→LANG-65→SH-189/191，02-09 迁移批无缝衔接）——D-34"01-22～28 窗内锁形"与 SH-154/B3/A3 双写者撞车。**修正**：拆两阶段——①**fmt MVP 定形留 01-22～28**（纯 `tools/` 产物 + test 夹具，与源码线并行无冲突）；②**首次全量锁形重锚 03-06 LANG-73 迁移批收口**（源码线独占半窗；SH-195 03-09 起仍全程干净基线；1 月批次 diff 噪声为接受代价；迁移批全程不格式化维持 USER 2026-12-15 原裁定）；③06-01～06-19 M3 后最终复核锁形不变。**连带**：SH-203/206 运行时红证取证门槛裁定明确补进 **REV 复核窗 12-18～24**（battle `t7-red-evidence-1` 门槛适用）。master-schedule §5.1/§5.2、post-oo 定序、LANG-69/73 卡同步 | [LANG-69](../../issues/lang/lang-69-dx-tooling.md) · [LANG-73](../../issues/lang/lang-73-file-type-family.md) · [SH-203](../../issues/selfhost/sh203-lowertypes-latent-bounds.md) · [SH-206](../../issues/selfhost/sh206-string-map-edge-cases.md) |
| **D-34** | **`ct fmt` 定形步提前 + 首次全量锁形（USER 2026-12-17 方案 A）**：原 T4（04-24 后）/P4（06-01～06-19）定形步提前至 **LANG-69 起步窗扩容 01-22～28**（tools 线 3→5 天，不撞 M2）——窗内完成 `ct fmt` MVP 定形（不追求完美，锁 MVP 形态）+ **首次全量锁形**（selfhost 源码全量格式化一次）+ SH-194 棘轮基线重 pin + seed 重生成两轮逐字节；02-09 起 LANG-73 迁移批 / SH-195 **随批 fmt**（SH-195 在锁形基线上重写，无双格式化返工）；**06-01～06-19 原 fmt 窗保留为 M3 后最终复核锁形**（M3 新语法面二次收口），M4/M5 不变。LANG-69 卡、post-oo 定序 P2+P3/P4 行、LANG-73 验收说明、master-schedule §5.2 已同步 | [LANG-69](../../issues/lang/lang-69-dx-tooling.md) · [LANG-73](../../issues/lang/lang-73-file-type-family.md) · [post-oo 定序](../../docs/planning/post-oo-queue-ordering.md) · master-schedule §5.2 |
| **D-33** | **T22-H 冻结调整（USER 2026-12-17 指令）**：D-32 ③"STM32F4 到货即排 3 天窗"改为**冻结**——补购计划继续，但**到货后由 USER 通知再排期，此前不占任何窗口、不设预定窗**；ESP32 在库备注不变（Xtensa 不在 pilot 覆盖）。master-schedule §5.3 TEST-22 行已同步 | [TEST-22](../../issues/testing/test22-dma-real-transfer-hardware-gated.md) |
| **D-32** | **三项新排期（USER 2026-12-17 批准）**：①**REQ-HW-020 P1 模拟器侧 12-22～01-08**——ISR + DMA 通道 + RTOS 候选验证经 Renode STM32 模型承载（TEST-21/22-S 同款载体），`test/hardware/` 线不占源码单写者，与 S0/M1 并行；真板侧按 D-31 一次性口径届时提出（DEV 已在产出 isr-dma-cache-matrix，排期承接现实）；②**SH-190 定性复现实验提前 12-18～24**——受控容器（≤1 GiB，GCC 12）跑复现，tools/test 线并行；结论处置窗仍留 02-03～05（复现→P1 插队，不复现→并入 M2 OOM 评估，D-094 不变）；③**TEST-22 T22-H 触发锚定**——USER 补购 STM32F4 板，到货即排 3 天窗原样夹具原样验收（硬件线）；ESP32 为 Xtensa 不在 pilot 覆盖（在库备注）。附：真板一次性补充裁定同步 [hardware-readiness](hardware-readiness-requirements.md) 口径段 | master-schedule §5.1/§5.2/§5.3 同步 · [SH-190](../../issues/selfhost/sh190-scratch-unbounded-growth.md) · [TEST-22](../../issues/testing/test22-dma-real-transfer-hardware-gated.md) |
| **D-31** | **USER 裁定：Renode 复刻路线否决 + 真板/模拟器分工 re-baseline（2026-12-17，回应 [P0 README](../../test/hardware/p0/README.md) 裁决三问）**：①**RP2040 无模拟器 → 只走真机测试**，不换 STM32 模拟板（路线 1 否决）、不做"等价逻辑"固件重写（路线 2 否决）——**不做更高要求**；②其余一切能走模拟器（QEMU/Renode，TEST-20/21/22-S 口径）的**都走模拟器**；③后期硬件支持强化后如有更高要求**届时再议**，现在不过度设计。**连带 re-baseline**：D-28"验收后不插板"前提按新口径修正——RP2040 真板回归 = **主机侧等价验证**（commit 9ba68112b，常规）+ 真板抽检（picotool 通道已通，按需插板，上板次数不再设硬上限，以"调试/仲裁必要"为准）；DEV 无需为 Renode 复刻写任何夹具，README 裁决三问可据此结卡。planning 线已同步 [hardware-readiness](hardware-readiness-requirements.md) 执行口径段 | [P0 README](../../test/hardware/p0/README.md) L180-221 · hardware-readiness 执行口径段 |
| **D-30** | **P0 真板排障收口（2026-12-17 planning 线与 USER 真机联调，硬件工作移交 DEV）**。真机实锤三个缺陷 + 一个通道结论：①**uf2.py 打包几何错误（致命）**——`PAYLOAD = 512-32-4 = 476`，UF2 规范固定 **256**（512=32头+256载荷+4尾魔数+220填充）；bootrom 对非 256 块**静默拒收** → 两次直写 MSC 从未落 flash（`picotool info` 实证 `Program Information: none`）、picotool 判 `invalid RP2 image`；其自检函数共用同一常数，**自己验证自己的坏输出**（docstring 警告过的失败模式换常数复现）。修复：PAYLOAD=256 + pack 补 220 零填充 + check 同步；**或更简**：run.sh 改用宿主机 `picotool uf2 convert <bin> <out> --family rp2040` 打包（picotool 已在 `/opt/homebrew/bin/picotool`，其自产 UF2 已验证合法）并删 PICO_NO_PICOTOOL 相关注记；②**uart.ct 初始化错位**——生成 C 的 main 只调 `stdio_uart_init()`（输出走 GPIO0/1 引脚，无桥接不可读），CDC 从未启动。修复：换 `stdio_init_all()`；③**main 返回杀 USB**——固件打完 5 行即 `return`，进程退出 → TinyUSB 停摆 → 主机来不及枚举读取（诊断对照：带 `for(;;)` 慢闪的纯 C 诊断固件 CDC 存活 [`.temp/p0-diag/`]，P0 变体全部一闪即死）。修复：uart.ct 末尾加死循环（如 `for (;;) sleep_ms(1000);` 语义，.ct 语法按现仓惯法）；④**直写 MSC 在本 Mac 不可靠**——fskit 挂载 + 缓存，cp+sync+force-detach 均未落 flash，**烧录一律走宿主机 picotool**（`picotool reboot -f -u` 进 BOOTSEL → `picotool load <uf2> -fx` → CDC 节点 `/dev/cu.usbmodem*` 出现后 `cat` 抓 10s）。**板卡结论**：硬件健康——诊断固件真机 CDC 枚举成功（`/dev/cu.usbmodem21401` 实测）；TinyUSB submodule 已由 planning 线补 init（D-29 根因闭合）；调试期实际落 flash 3 次（diag ✅ / p0-pt ✅ / p0fix ✅，均经 picotool），**正式验收烧录按"验收性上板"另计 1 次**。**DEV 动作**：修 uf2.py（或换 picotool 打包）+ uart.ct 两处 + run.sh CMakeLists heredoc → `run.sh` 本地全绿 → 通知 USER 按 BOOTSEL 插回 → planning/DEV picotool load + 抓 10s → `cmp expected.out uart.raw` 逐字节一致 = P0 真板关通过；证据入库同 README 口径。scratch 参考：`.temp/p0-build/`（原始发射）、`.temp/p0-fix/`（stdio_init_all 变体）、`.temp/p0-diag/`（诊断固件 + pack256.py 纠正版打包器） | [run.sh](../../test/hardware/p0/run.sh) picotool 段（原 `uf2.py` 已删） · [run.sh](../../test/hardware/p0/run.sh) heredoc · [README](../../test/hardware/p0/README.md) 板上一步 · picotool 实测记录 |

> **D-27 补充段（v1.8.0 收口加速版）**：v1-PH-8 已于 12-16 收口（commit `25584831b`，tag `v1.8.0` + Release 对象 + 资产五件套），selfhost 源码线自 12-17 起空窗 8 天（至 M1 四卡 12-25 启动）——硬件线**全力推进**，不占 selfhost 单写者纪律。USER 已将 RP2040 Pico 整晚插着 BOOTSEL 模式，**DEVs 立即执行**：
>
> **今晚 12-16（进行中）——前置 checklist（本地执行，不进 CI）**：
> 1. clone pico-sdk（如遇网络：`git clone --branch master https://github.com/raspberrypi/pico-sdk.git ~/pico-sdk`；代理镜像可选 `https://mirror.ghproxy.com/https://github.com/raspberrypi/pico-sdk.git`）
> 2. `cd ~/pico-sdk && git submodule update --init --recursive`
> 3. `PICO_SDK_PATH=~/pico-sdk cmake -B build -S ~/pico-sdk/examples/blinky -DPICO_BOARD=pico && cmake --build build` → 生成 `blinky.uf2`
> 4. 验证烧录到 Pico 能亮灯（板子用户已插着！按住 BOOTSEL 插 USB → 把 `blinky.uf2` 拖进 `RPI-RP2` 盘 → 自动重启 → LED 闪 ✅ = SDK/CMake/arm-gcc/烧录**全通**，工具链侧就绪）
>
> **明天 12-17——正式 P0**：
> 1. `ct` `--emit-c` 产物 + pico-sdk CMake 构建 → UART/GPIO/状态机固件 uf2
> 2. DEV 通知 USER → USER 按住 BOOTSEL 插入 USB → 把 `.uf2` 拖进 `RPI-RP2` 盘 → 板子自动重启
> 3. DEV 从 `/dev/cu.usbmodem*` 抓串口原始字节 → 证据落 `test/hardware/p0/uart.raw`（`od -c` 口径，同 T22-S）+ 板上 LED 闪照片
> 4. REQ-HW-020 P0 verified（12-18），REQ-HW-021 构建集成随批
>
> **USER 配合仅此一次**：DEV 出正式 uf2 后通知 → 按 BOOTSEL 拖文件 → 结束。ESP32/STM32 补购另行处理，到板后 D-103 冻结条款更新。
>
> **D-28 夹具纪律（USER 2026-12-16）**：真板夹具**不是常规夹具**——本次 bring-up 验收（blinky + 正式 P0 + 一次抽检，累计 ≤3 次上板）做完即封存；P0/P1 固件逻辑以 Renode 等价 Cortex-M 模型复刻为常规回归夹具进 CI（同 TEST-20/21/22-S 口径），此后一切回归都在容器/模拟器里跑，无需插线插板。

## §2 已排期任务全景

### 2.1 源码线（selfhost 单写者，DEV）

| 窗口 | 任务 | 卡 |
| --- | --- | --- |
| ~~现在~~ | ~~S3 收口（D-1）~~ ✅（12-13，OO 线） | — |
| ~~D-1 后、S4 尾~~ | ~~SH-193 g1 残留收口（D-7）~~ ✅ **verified（12-16，`afafee2ef`）** | [SH-193](../../issues/selfhost/sh193-g1-residual-closeout.md) |
| S3 收口后、S4 开工前 | SH-182 修复小窗（D-4） | [SH-182](../../issues/selfhost/sh182-method-resolution-limits.md) |
| ~~12-15～17~~ | ~~CI-22/23 修复 + 负例（D-5）~~ ✅ 已交付（`de60e32cf`，v1.7.15 Release 实证） | CI-22/CI-23 |
| ~~12-16～24~~ | ~~v1-PH-8 LANG-73 编译器支持面~~ ✅ **已收口**（commit `25584831b`，tag `v1.8.0` + Release 对象 + 资产五件套，比原定 12-24 提前 8 天；S0 红证 + S1 形态硬错 + S2 OO 门禁子节灰度 + S3 收口四阶段全过） | [phase 卡](../phases/v1-PH-8/card.md) |
| 12-17～24 | **源码线空窗利用**（PH-8 收口 → M1 启动前）：pass-3 P2 缺陷包 SH-202/203/205/206 随批清（D-28 提前）+ 硬件线并行 REQ-HW-020 P0 | SH-202/203/205/206 |
| 12-25～01-02 | **MEM-OWN M1 四卡**（PH-8 已收口，如期开工；急件包插头部顺延；SH-165/166 + SH-155 残留） | SH-165/166/155 |
| 01-01～12 | **MEM-OWN M2**：首项 [LANG-72](../../issues/lang/lang-72-question-owning-payload-overretain.md)，其后 Rc 布局别名 / OOM 语义 | LANG-72 |
| 01-13～16 | **审计快赢包（扩容，D-10 + D-19）**：SH-183（Cache `" A0"`）、SH-188（push 上限）、SH-184（realpath）、SH-185（banner）、SH-186（rtag）、SH-187（ferror）+ SH-196（TypeInitRewrite 下溢）、SH-197（包管理加固）、SH-198（SEC-09 harness）+ **SH-201**（Map int 溢出，撞车修正并入，硬前置 SH-188 同包先清） | [D-094](../decisions/D-094.md) + [D-10] |
| 01-17～21 | **GATE-SEC**（D-19 顺延 1 天让位快赢包扩容，不越 01-24 边界）：SH-159/160/161/162/163 + CI-21 | 各卡 |
| 01-21～22 | SH-167 `.m.ct` 宏 ABI hash | SH-167 |
| 01-23 | SH-154 shell 命令注入 | SH-154 |
| 01-24～26 | **BOOT-C B3 + ABI-AUDIT A3**（含 LANG-64 `#line`） | B3/A3 卡 |
| 01-27～02-02 | SH-170 / SH-171 / SH-172 | 各卡 |
| 02-03～05 | SH-173 / SH-174 | 各卡 |
| 02-06 | LANG-65 `$` 标识符可移植性 | LANG-65 |
| 02-07～08 | **SH-189** C99 严格符合性发射器改造 | [SH-189](../../issues/selfhost/sh189-c99-conformance-emit.md) |
| 02-09～03-06 | **LANG-73 迁移批次**（SH-178/179/180 已提前完成腾空，D-19；迁移不做格式化，T4 锁形） | [LANG-73](../../issues/lang/lang-73-file-type-family.md) |
| 03-09～04-24 | **SH-195** 狗粮化 D4→D3→D2（D-19 撞车修正） | [SH-195](../../issues/selfhost/sh195-dogfooding-d2d3d4-remainder.md) |
| 04-27～05-08 | **SH-209** 架构卫生 backlog（D-19 顺延） | [SH-209](../../issues/selfhost/sh209-arch-hygiene-backlog.md) |
| 02-23 起 | **OO S4–S7 恢复**（S7 收口早于 ~06-26） | [批次卡](oo-batches/) |
| 07-06～24 | LANG-62 实施（provisional） | LANG-62 |
| S7 后队列 | REQ-CAP-CONV-1（provisional 2027-07-06 起；C0 去重复核 **02-20 前**）、M3–M5（M0 签收时定序） | 各卡 |

### 2.2 并行线（不占源码单写者）

| 窗口 | 任务 | Owner |
| --- | --- | --- |
| ~~12-15～17~~ | ~~**M0** 内存模型规范~~ ✅ 定标落地（`02c03e5d3`） | REQ/ARCH |
| 12-18～24 | **REV 五裁决**：①M1 如期开工确认（原 M1/S1 顺序裁决前提已失效）；②M1→M2 交接；③SH-181 处置；④CI-22/23 复核；⑤D-090 复签 | REV |
| ~~12-18～19~~ | ~~DOC-118 AGENTS pin 漂移处置~~ ✅ 已收口（`067a9fe97`，g9 盲区消除） | EDITOR |
| 12-22～01-28 | SOURCE-AUDIT S0–S5（`tools/` 线） | DEV/AN |
| 01-12～16 | DOC-86 README 0.8.8 重写；TEST-28 全评审一致性复核 | DOC/REQ；REV |
| 01-19～23 | B2/A2（critical-fix 链；见 §4 缺口登记） | DEV |
| 01-19～24 | **ARCH ADR 清账窗**；**01-24 硬闸**（溢出顺延 S7 后） | ARCH |
| ~~01-22～24~~ → **12-17～19**（D-20 提前） | ~~SH-177~~ ✅ 已交付（`a8b802b87`）；~~SH-194~~ ✅ **修红 + 接线完成**（`0f8502219` 修棘轮红 + 种子重签；`efb814bab` 接 13d 块 + 接线负例，顺带修掉 `s701` 的空负例）；~~TEST-34~~ ✅ **夹具/runner 双绿 + 接线完成**（`fb871448f`：13e 块 + 接线负例 + 修 fail-open）；**SH-181 余项夹具**窗口未变（主卡 status 归 REV/REQ） | DEV |
| 01-27～02-06 | SH-178/179/180 六状态域设计（ARCH，不滑动）+ LANG-62 诊断设计（REQ/AN） | ARCH；REQ/AN |

## §3 未排期任务全景（触发 / 外部 / backlog）

| 项 | 唤醒 / 触发条件 | 卡 |
| --- | --- | --- |
| **pass-3 审计包**：SH-199/200/202/203/205/206（P2；状态行非加粗格式——g6 清扫盲区，已登记 tools 改进项） | **M1/M2 批间空隙随批清，余量随 SH-195 窗（03-09～04-24）**（SH-199/200 系 D-16 归置的卡面同步；SH-202/203/205/206 系 D-25 2026-12-16 USER 批准；SH-204 已随 OO 会话闭环 D-11；SH-201 已入快赢包 01-13～16 D-19） | 各卡 |
| 台账工具改进：issue_ledger / 清扫口径认非加粗状态行（`\| 状态 \| open \|`）——D-24 清扫因格式盲区漏检 6 卡 | `tools/` 线随批清，不占号 | — |
| TEST-22 真板 DMA | 硬件到位（USER 采购：Pico 套件 ≈¥170 或 nRF52840 DK ≈¥300） | TEST-22 |
| REQ-PKG-CSTD-1 C 路 | 任一包声明 `c-std` 或 CTPKG 要求锁 schema → ARCH 一周内出 ADR | REQ-PKG-CSTD-1 |
| REQ-ABI-2 | 下游 `#if` 编译期 pin 需求 | REQ-ABI-2 |
| REQ-MEM-1 | 复评触发 | REQ-MEM-1 |
| REQ-PKG-1 / REQ-STD-COVER-1 | 外部仓 | 各卡 |
| HW-2 | 外部硬件 | — |
| JSON-P4 | 外部 Jason 组 | — |
| CQ-1 | 并入 BOOT-C B3 | — |
| M3–M6 | M0 签收时定序（M0 定标已落地 12-16，签收在 REV 12-18～24 窗；M3/M4/M5 provisional 已见 [roadmap](../roadmap.md)，M6 待签收时一并定） | — |

## §4 排期缺口登记（REV 12-18～24 窗顺带裁决）

[B0/A0](critical-fix-schedule.md)（GATE-SEC 绿后，暂定 01-05～07）、B1/A1（01-12～16）、B2/A2（01-19～23）
出自 critical-fix-schedule.md（**2026-12-13 压缩排期前的旧档**，其 SEC 日期亦已过时）；
master-schedule 仅收录 B3/A3（01-24～26）。三者的压缩版日历缺口列入 REV 复核窗顺带裁决；
裁决前本文按 critical-fix 原日期列出，**不视为既定承诺**。
