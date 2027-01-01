# 总排期（2026-12-10）

| 项 | 值 |
| --- | --- |
| 当前版本 | `v1.8.1`（2026-12-19 tag + Release；D-50 重排：原 CHANGELOG-only v1.8.1/v1.8.2 并入本版，M1 提前收口）；下一发版点由后续 phase 排期决定 |
| 当前阶段 | REF-3c O7.0–O7.11 全部完成（2026-12-11，0 legacy / pure 0）；SH-153 已交付（`v1.7.2`）、SH-168 已交付（`v1.7.3`）、SH-164 已交付（`v1.7.4`）、SH-157 已交付（`v1.7.5`）、SH-175 已交付（`v1.7.6`）、SH-158 已交付（`v1.7.7`）、SH-169 已交付（`v1.7.8`）、CI-20 已交付（`v1.7.9`）、SH-176 已交付（`v1.7.10`）、TEST-35 已交付（`v1.7.11`，局部释放不对称）；OO 线超前：S2-01～04、S3-01～04 已于 2026-12-13 完成（REV 复核 PASS，D-093 立案）；LANG-72 已立项并排入 M2 首项 |
| 原则 | 上一项未收口，下一项不因日期自动开工 |
| 空窗处理 | O7.0 收口后 12-18～24 做证据复核，不留无主窗口 |

## 1 REF-3c：自由函数 → 方法

| 批次 | 日期 | 内容 | 产出 |
| --- | --- | --- | --- |
| **O7.0** | **12-10 ～ 12-17** | 计数口径、companion 壳、baseline、A9/A2 | `type_cap_report.py`、`type-cap-baseline.tsv` |
| O7.0 复核 | 12-18 ～ 12-24 | REQ/REV 复核 O7.0 证据；准备 O7.1 | 复核记录；O7.1 开工许可 |
| **O7.1** | **已交付 2026-12-10**（原 12-25 ～ 2027-01-05） | 解析支撑与边界 | 178 条归零；1,247 |
| **O7.2** | **已交付 2026-12-10**（原 01-06 ～ 01-15） | 所有权与类型推断 | 137 条归零；1,110 |
| **O7.3** | **已交付 2026-12-10**（原 01-18 ～ 01-29） | LIR 降级 | 236 条归零；874 |
| **O7.4** | **已交付 2026-12-10**（提前；原 02-01 ～ 02-09） | 模块与 TIR | 116 条归零；758 |
| **O7.5** | **已交付 2026-12-10**（提前；原 02-10 ～ 02-23） | 发射与边界 | 150 条归零；608 |
| O7.6 | 已交付 2026-12-11 | 诊断/符号/源 | 134 条归零；`Symbols` 方法化 |
| O7.7 | 已交付 2026-12-11 | grammar 其余 | 27 unit 归零 |
| O7.8 | 已交付 2026-12-11 | semantics/program | 9 unit 归零 |
| O7.9 | 已交付 2026-12-11 | pkg | 7 unit 归零 |
| O7.10 | 已交付 2026-12-11 | build/ast/cli/lex/main | 13 unit 归零 |
| O7.11 | 已交付 2026-12-11 | tagged-only `pure` | 23 条 `pure` → 0 |

**出口：2026-12-11 已达成，`untagged=0` 且 `pure=0`。**

## 2 SOURCE-AUDIT

| 项 | 日期 | 状态 |
| --- | --- | --- |
| 数据补齐 | 12-10 ～ 12-12 | ✅ F-01～F-57 映射完成 |
| F-44 | 12-12 ～ 12-14 | ✅ 映射到 `p73_export.sh`；DEV 交付 + REV 复核通过（2026-12-20，[S6 报告](s6-f44-report.md) / [复核报告](../reviews/2026-12-20-source-audit-s6-rev.md)） |
| S0 spike | 12-22 ～ 12-23 | ✅ 已提前完成（2026-12-17，[S0 报告](s0-audit-spike-report.md) + `tools/ct_audit.py`；D-42） |
| S1 facts | 12-29 ～ 12-31 | ✅ DEV 提前交付 + REV 复核通过（2026-12-20，[S1 报告](s1-facts-report.md) / [复核报告](../reviews/2026-12-20-source-audit-s1-s2-s4-rev.md)）；冷路径性能缺口已记录 |
| S2 H 规则 | 2027-01-05 ～ 01-09 | ✅ DEV 提前交付 + REV 复核通过（2026-12-20，[S2 报告](s2-source-audit-report.md) / [追加复核报告](../reviews/2026-12-20-source-audit-s2-rev2.md)） |
| S3 W 规则 | 01-12 ～ 01-16 | ✅ DEV 提前交付 + REV 复核通过（2026-12-20，[S3 报告](s3-source-audit-report.md) / [复核报告](../reviews/2026-12-20-source-audit-s3-rev.md)） |
| S4 R 报告 | 01-19 ～ 01-21 | ✅ DEV 提前交付 + REV 复核通过（2026-12-20，[S4 报告](s4-feature-usage-report.md) / [复核报告](../reviews/2026-12-20-source-audit-s1-s2-s4-rev.md)） |
| S5 G1 | 01-26 ～ 01-28 | ✅ DEV 提前交付 + REV 修复复核通过（2026-12-20，[S5 复核报告](../reviews/2026-12-20-source-audit-s5-rev.md)）；硬阻断在 `check-all` gate 8，governance job G1 无编译器不覆盖 `g1-source-audit`（显式缺口） |
| core 第二阶段 | S5 后 | 未开 |

## 3 已完成 / 外部 / backlog

| 项 | 状态 |
| --- | --- |
| THREAD-1 | ✅ 完成 |
| TEST-33 FR-09 | ✅ verified |
| CQ-1 | ⏸ backlog |
| JSON-P4 | 外部 Jason 组 |
| HW-1/HW-2 | 外部硬件 |
| REQ-CAP-CONV-1 | provisional 2027-07-06 起（S7 收口 ~06-26 后；C0 去重复核 02-20 前） |

## 4 冲突检查

- O7.1–O7.11 写 `selfhost/`；SOURCE-AUDIT S0–S5 写 `tools/`，路径不冲突，可并行；
- TEST-33 已收口，不再占窗口；
- O7.0 写 `tools/`/`test/ref1`，与 SOURCE-AUDIT S0 不重叠（S0 12-22，O7.0 12-17 前收口）；
- 12-18～24 由 O7.0 复核填充，不再空窗；
- 任何一项延期，后续整体顺延，不顺延开工。

## 5 剩余 backlog 归位（2026-12-12，USER 指令"未排项全部排期"）

对 [ledger](../../tools/gates/issue_ledger.py) 30 个 `open` 逐条归位后的补充窗口。
规则：**编译器源码（`selfhost/**`）单写者串行**；`tools/`、`test/` 夹具、文档可与源码线并行；
每个 SEC fix 按 [D-005](../decisions/D-005.md) V-3 各自落 `1.7.x` PATCH；
上一项未收口，下一项不因日期自动开工。

### 5.1 已占窗口（不变）

> 全景派工（已排期/未排期/DEV 立即指令）汇总见 [task-dispatch-2026-12-13](task-dispatch-2026-12-13.md)。

| 窗口 | 内容 | Owner |
| --- | --- | --- |
| ~~12-15～17~~ | ~~CI-22/23 修复 + 负例~~ ✅ 已交付（`de60e32cf`，v1.7.15 Release 实证 + 负例注册） | DEV |
| ~~12-15～17~~ | ~~MEM-OWN M0 规范~~ ✅ 定标落地（`02c03e5d3`，REQ-1/REQ-2 并入 + REQ-5 test/memory 放置表） | REQ/AN |
| 12-16 | ~~v1-PH-8 LANG-73 编译器支持面~~ ✅ **已收口**（commit `25584831b`，tag `v1.8.0` + Release 对象 + 资产五件套；S0/S1/S2/S3 四阶段全过，比原定 12-24 提前 8 天，DEV 守纪律） | DEV |
| 12-17～19 | ~~tools 三线~~ ✅ **全部交付**：~~SH-177~~ ✅ `a8b802b87` / ~~SH-208~~ ✅ `216d9960a` / ~~SH-194~~ ✅ 修红 `0f8502219` + 接线 `efb814bab`；棘轮基线重 pin 191151（D-23）；窗口空出让硬件线 | DEV（`tools/` 线并行） |
| 12-17～19 | ~~test-only 并行线~~ ✅ **全部闭环**：~~SH-181~~ ✅ REV rejected（`a9132751c`）+ ~~TEST-34~~ ✅ 接线 `fb871448f`；status 归 REV/REQ，同批签收 | DEV（test 线并行） |
| 12-17～24 | **selfhost 源码线空窗利用**（PH-8 收口 → M1 启动前）：~~pass-3 P2 缺陷包 SH-202/203/205/206 随批清~~（~~SH-202~~ ✅ v1.8.1、~~SH-205~~ ✅ v1.8.2；SH-203/206 红证门槛待 REV 裁 → **源码线实际腾空，改排迁移段 0**：loader 双扩展名 + 1a 白名单收紧 + FieldRow.trait.ct 示范（[D-38](task-dispatch-2026-12-13.md) 2026-12-17 USER 指令；REV 裁决后 203/206 插队回收）+ 硬件线并行 REQ-HW-020 P0 ✅；SH-190/191/192 维持原窗不动 | DEV（源码 + 硬件双线） |
| 12-18～24 | REV 复核窗：~~O7.0 证据~~ ✅、~~CI-22/23 复核~~ ✅、~~**SH-203/206 运行时红证取证门槛裁定**~~ ✅（12-18 九项裁定全部落定，[D-43](task-dispatch-2026-12-13.md)：SH-203 ✅ verified、SH-206 门槛按 T-7 受控红证口径、M0 ✅ 签收 + M3–M5 转正式、D-23 p88 ✅ 签收、O7.0 ✅；版本缺口 SH-155/165/203/217 打回 DEV 随 M1 批收口补发版）；执行记录见 [REV 窗卡](rev-review-window-2026-12.md) 12-18 段；~~SH-181~~ ✅ rejected `a9132751c`、~~SH-194~~ ✅ **verified**、~~TEST-34~~ ✅ **verified**；~~DOC-118~~ ✅ `067a9fe97` / ~~SH-193~~ ✅ verified `afafee2ef` | REV/REQ/EDITOR |
| **12-16（今晚）** | **REQ-HW-020 P0 工具链侧打通**（硬件线立即启动，D-27 加速）：DEV clone pico-sdk → submodule → blinky 编译 → 烧录验证亮灯（**板子用户已整晚插着**，不需等待）；USER 仅在出 uf2 后按 BOOTSEL 拖文件一次 | DEV（硬件线，不占 selfhost 单写者） |
| **12-17** | **REQ-HW-020 P0 正式验收**：`ct` `--emit-c` 产物 + Pico SDK CMake 构建 → UART/GPIO/状态机固件 uf2 → USER 按 BOOTSEL 烧录 → DEV 从 `/dev/cu.usbmodem*` 抓串口原始字节 → 证据落 `test/hardware/p0/uart.raw`（`od -c` 口径，同 T22-S） | DEV（硬件线） + USER（1 次 BOOTSEL 拖文件） |
| ~~12-18 起（插队，优先于 S1b 续批）~~ | ~~**CI 红灯归零**（D-44，USER 2026-12-18 指令）：**CI-25** ubuntu-gcc check-warnings 2 条 GCC 警告归零 + **CI-26** c-boundary-wrap.sh dash 兼容（`exec -a`）——tools/test 线，本地 Podman 复现证据贴卡；ci 最后一次绿 = 12-11，两红点自 12-11 持续~~ ✅ 已交付（CI-25/26 状态 verified，2026-12-19；最新 run `50435288881` 三 job 全绿） | DEV（tools/test） |
| ~~12-18～24~~ | ~~**SH-190 定性复现实验提前**~~ ✅ **已提前完成 2026-12-17**：受控 Linux/GCC12 容器 `--memory=1g` 实测峰值 RSS≈789 MiB、被 OOM-kill（`rc=137`），量级复现；证据入 [SH-190 卡](../../issues/selfhost/sh190-scratch-unbounded-growth.md)；结论处置窗仍留 02-03～05（复现→P1 插队；不复现→并入 M2 OOM 评估） | DEV（test 线） |
| ~~12-22～01-08~~ | ~~**REQ-HW-020 P1 模拟器侧**（D-32 新排，USER 批）：ISR + DMA 通道 + RTOS 候选经 Renode STM32 模型承载（TEST-21/22-S 同款载体），`test/hardware/` 线不占源码单写者；真板侧按 D-31 一次性口径届时提出~~ ✅ **2026-12-19 提前交付（模拟器侧）**：见 [2026-12-19 P1 Renode 证据](../reviews/2026-12-19-req-hw-020-p1-renode.md)；A7 ISR 延迟按 USER 2026-12-17 裁定延后（该项 2026-12-25 取消，D-75），A4 close-race/alignment/cache 受 Renode 模型范围限制，真板 P1 按 D-31/D-51 未跑不伪造 |
| **12-26～12-31** | **ESP32 pilot 支持面**（REQ-HW-027，D-54 立卡，USER 2026-12-19 批）：可行性实测已闭环（[实测记录](../reviews/2026-12-19-ct-esp32-feasibility.md)），本窗做三缺口——UART 通道 / 启动层规范化（`test/hardware/esp32/` 模板）/ MMIO 层约定；真机按 D-51 一次性口径（证据口径开工前定死）；[esp32-pilot 卡](../../issues/testing/esp32-pilot.md)；硬件线不占 selfhost 单写者 | DEV（硬件线） | DEV（test 线） |
| 12-18 | ~~REQ-HW-020 P0 verified~~ ✅ **已通过**（2026-12-17 `afd1a7d30`，`p0: board verified` 逐字节 55B，七缺陷复盘入 README）；REQ-HW-021 构建集成随批（provenance 已落 `0ddca9695`）。真板/模拟器分工已按 D-31 re-baseline（原 Renode 复刻路线否决） | REV/DEV |
| 12-22～01-28 | SOURCE-AUDIT S0–S5（`tools/` 线，与源码线并行）：~~S0 spike~~ ✅ **已提前完成 2026-12-17**（[S0 报告](s0-audit-spike-report.md)，D-42）；**S1–S5 按原窗**（S1 12-29～31 → S5 01-26～28） | DEV/AN |
| 12-25～01-02 | **MEM-OWN M1 四卡**（SH-165/166 + SH-155 残留；PH-8 已收口，与 [SH-165](../../issues/selfhost/sh165-runtime-format-string.md)/[SH-166](../../issues/selfhost/sh166-charstr-capacity-oob.md) 卡窗口一致）— ✅ **2026-12-19 提前收口**：SH-155 OOM 行为表 + 注入夹具、SH-165/166 边界修复随 v1.8.1 发布；SH-155/165/166 ✅ verified（2026-12-19） | DEV |
| ~~12-26～01-02~~ | ~~**LANG-73 分类普查扫描器**~~ ✅ **已提前完成 2026-12-17**（`c08a2bcd7`，[普查报告](lang73-census-report.md)；128/128 归类、已接 g1 漂移门禁，[D-42](task-dispatch-2026-12-13.md)）——**原窗释放，不再排工**（不另派新任务） | DEV（tools 线） |

### 5.2 新排窗口（2027-01-01 起；**2026-12-13 压缩版**——M2 前移，链条整体前移约 2 周，OO S2 提前至 02-23）

> **2026-12-22 D-64 重锚（USER 批准"同意，日期再调整"）**：DEV 实际速度穿越原排期约 6 周（M2/迁移/快赢包/GATE-SEC/审计批全部 12-20～22 完成，`v1.9.0` 已发）。1 月源码线大面积腾空，重锚：**SH-195 提前至 12-23 开工（01-16 目标收口）**、**SH-209 提前至 01-19～23**、审计面小卡（SH-223 实施 / 226 / 216 / 218 / 219 / 220）随批穿插、SH-167/154/191 改随批清不占独立窗；**fmt MVP（01-22～28）与首次全量锁形（01-28～02-03）维持**（LANG-73 全闭环 = 02-03）；LANG-62 设计、P4 链（M3 05-11 起）维持；2.0 待 USER 亲启。原窗完成项逐行标注 ✅。
>
> **2026-12-24 D-72 修订（USER 批"确认"）**：LANG-74 `methods` 实施与全库迁移定窗——**02-09～02-11 = LANG-74 实施（解析器双形态 + deprecation 警告）+ 全库 966 块固有 `impl X {` → methods 机械迁移**（同窗完成，deprecation 警告零滞留：check-warnings 0 警告口径约束迁移不得拖至 2.0；185 个 `impl T for X` trait 实现不迁移）。连锁顺延：LANG-76 → 02-12～02-14；M3/LANG-77 → 02-17～03-13；fmt 最终复核锁形 → 03-16～03-27；M4/LANG-62 → 03-30～05-06；M5/LANG-78 → 05-11～05-22。主排期清空 05-15 → **05-22**（+1 周）。红利：3 月最终锁形直接锁纯 methods 形态，golden 只重 pin 一次。memory-model-roadmap / post-oo-queue-ordering / 各卡窗口字段已同步。
>
> **2026-12-24 D-68 补排（USER 批“其他的是不是可以先安排”）**：02-03 锁形后至 05-11 源码线空窗，把未开卡/未定窗项整体前移补卡：**LANG-75 实施 02-04～02-06**（CharStr 常态化，锁形后随批清）→ **LANG-76 泛型类型应用语法缺口 02-09～02-11**（新卡）→ **M3/LANG-77 02-12～03-06**（LANG-71 实施新卡）→ **fmt 最终复核锁形 03-09～03-20** → **M4/LANG-62 03-23～04-30**（前移）→ **M5/LANG-78 05-04～05-15**（新卡）。**SH-161 余项契约提案** → REQ/ARCH 01-19～01-24 清账窗裁决。**不排**：2.0 班车（待 USER 亲启）、硬件项（板未到，暂不排）、REQ 触发式项（等触发）、REQ-CAP-CONV-1 维持 07-06～24。
>
> **2026-12-30/31 执行机制换代 + 1 月线提前入账（D-128/D-129/D-130；D-123 试行报告通过）**：①**dev-loop 轮次制队列消费**（[D-128](../decisions/D-128.md)）：`tools/dev-loop.sh` + [dev-queue.tsv](dev-queue.tsv)（计划线单写、DEV 只读，deps 前置链，done=1 唯一完成判据）+ launchd `com.ctlang.dev-loop` 常驻；pi 互斥只认自派进程（[D-130](../decisions/D-130.md)）；**队列不空窗裁定**——1 月线提前补录，FMT-MVP 原窗 01-22～28 提前至 DG-09 收口后即启；**自动推理档位**——队列第 7 列 `think`（默认 low，复杂任务 high）。试行报告（[2026-12-31](../reviews/2026-12-31-d123-trial-report.md)）四指标判定**通过**（红轮 1/7、返工 2/7、漏检 1 起已闸、加速 ≈5–8×）。②**DG-09 阶段 II 收口**（[D-129](../decisions/D-129.md)）：`b=1` 终态 + `g_pkg` 明示例外（pub/跨单元/触 ABI；将来 `b=0` 须另立 ABI D）。③**1 月线提前事实**（12-30～31 实跑，逐行已回写下表）：FMT-MVP——**REV 核对完成：验收全绿、锁形真固化；实质违规 = done 置位先于交付落库**（详见 [LANG-69 卡 REV 核对节](../../issues/lang/lang-69-dx-tooling.md)）；首次锁形 LOCK-SHAPE1 完成（`fmt_lock_check.py` 固化）；`FMT-CT`（`ct fmt` Ct 版子命令）12-31 提前完成；LANG-75 主体已随 `0461d8e01` 落地、语料随 `f4230030b` 重钉（原记「仅语料前置」有误，`LANG-75-BODY` 派发行已于 HEAD 复核证据闭环）；LANG-74 methods 全库迁移**单提交 sweep**（`94bf84394`）落地即引 HEAD 三平台红 → CI-HEAD-FIX 打回重开（`a93a40c0b` 修复在途，done 判据 = HEAD ci 三平台绿 + run 锚点）——单提交 sweep 已定性为机制问题（试行报告机制账）。**2026-12-31 USER 逐项批准四项治理裁定（[D-131](../decisions/D-131.md)）：轮次制转永久常态（D-123 翻 migrated）、迁移级禁单提交 sweep + 禁跨任务捆绑（已入任务书）、done 判据顺序硬化（交付推送后方可置 1）、验证线运行环境自适应（Mac 期五线 / pi 上云 Debian 12 后四线，macos-clang 不可降级；迁移卡 [DEVLOOP-DEBIAN12](../../issues/ci/devloop-debian12-migration.md)）。**
> **2027-01-01 D-136 重锚（USER 批"除 2.0 班车外都可安排"）**：DEV 速度穿越排期约 3 个月（LANG-79/SH-227-FIX/MULTIWS-ROTATE/M3 均于 01-01 完成，FMT-LOCK2 实跑 01-01 起）；M4→01-02～02-06、M5→02-07～02-20、SH-182→02-21～02-27、OO-S4→02-28 起；SH-195 D 域批清（D4a 737 处→D3 snprintf 269+strcmp 1,442→D2 realloc 94）提前插满 1 月空窗按域分片，小卡穿插（SH-190/167/154/226/220/223）+ LANG-80-D4B + DOC-86 + DEVLOOP-DEBIAN12；规划/复核线并行（M3 试点复盘、合并窗端到端演练、SH-161 契约裁决、TEST-28）；**2.0 班车维持待 USER 亲启**；穿插期派发优先级=队列行序。全文见 [D-136](../decisions/D-136.md)。

| 窗口 | 项 | 线 | Owner | 产出 / 验收 |
| --- | --- | --- | --- | --- |
| **~~02-04～02-08~~ ✅ 2026-12-31 提前完成** | **`ct fmt` 子命令：Ct 版语法感知 formatter 实施**（D-77 插队，USER 批"尽快提前"——复用 selfhost lexer/parser；MVP 规则（01-22～28 定形）的 Ct 落地：`cli/Fmt.type.ct` + `ct fmt [--write|--check]` + 夹具 `test/ast/lang69_fmt_ct.sh`；交付后 LANG-74 迁移直接自归一化） | selfhost 源码 | DEV | [LANG-69 卡](../../issues/lang/lang-69-dx-tooling.md)：`ct fmt` 子命令可用 + 幂等 + 语义不变（seed 两轮逐字节）✅ |
| **02-25～03-10（D-132 定窗：Wave 0 插 M3 前，battle `lang79-window-1` 采 A）** | **LANG-79 ADT/match 工效 Wave 0**（D-78 立卡 + D-79 合并 Claude proposal + **D-80 修订**：E1 Option/Result×match×`?` Option A 桥 + E2 tag-match 发射 C switch（含指针 ADT 主语 + A6 度量门 ≥3%）+ E3 `.Variant` 简写/主语推断 + 追加 A1 `from_tag` 越界 trap/A3 臂类型统一/A5 通配 lint；**D-104 Path 2 正式化**：M2–M5 TIR/LIR 内嵌载荷 ADT 提前（M3 旗舰 Lstmt 248B→136/96B）、单体 NodeView 撤备选换三件套；**02-03 锁形复核定窗**（Wave 0 + Wave 1 + M2–M5 衔接一并），候选 LANG-76 后 / M3 后；M7 挂 v2.0 班车；E6a 走 LANG-15 延伸联动） | selfhost 源码 | DEV | [LANG-79 卡](../../issues/lang/lang-79-adt-match-ergonomics-wave0.md) A1～A5 + [D-104](../../docs/decisions/D-104.md) 判据 A1～A6 |
| **（随批）** | ~~**SH-230 dogfood_metrics 五信号升级**~~ ✅ **已交付 2026-12-25**（D-78：注释剥离 + synthetic_match_cast/tag_elseif_chains/tag_define_copies 只降、payload_adt_enums/payload_match_arms 只升；pin 63/32/2,156/0/0；门禁 `tools/check.sh adt-signals` + check-all 13i + gate 8；`d844ae0b0`） | tools | 随批 | [SH-230 卡](../../issues/selfhost/sh230-dogfood-metrics-adt-signals.md) A1～A3 ✅ |
| **~~02-09～02-11~~ ✅ 2026-12-31 提前完成** | **LANG-75 实施**：CharStr 常态化（const 宿主 + MutableCharStr 拆分 + 字段位物化；D-77 顺延，原 02-04～06）——主体 `0461d8e01`（红 `246105ee3`）+ 语料重钉 `f4230030b`；队列 `LANG-75-BODY` 复核闭环（卡面 LANG-75-BODY 复核节） | selfhost 源码 | DEV | [LANG-75 卡](../../issues/lang/lang-75-charstr-mutable-split.md) A1～A7 ✅ |
| **~~02-12～02-14~~ ⚠ 2026-12-31 sweep 落地、回归修复在途** | **LANG-74 实施 + 全库迁移**：解析器双形态 + selfhost 966 块固有 impl → methods 机械迁移同窗（D-77 顺延，原 02-09～02-11；迁移重命名后 `ct fmt` 自归一化；`impl T for X` 不迁移）——**单提交 sweep（`94bf84394`）引 HEAD 三平台红，CI-HEAD-FIX 打回重开（`a93a40c0b` 修复在途；done 判据 = HEAD ci 三平台绿 + run 锚点）** | selfhost 源码 | DEV | [LANG-74 卡](../../issues/lang/lang-74-methods-impl-split.md) A1～A5 + A7 唯一性负例 + 迁移后 g6/g1/check-warnings 绿（A6 留 2.0）——**验收暂缓至 CI-HEAD-FIX 收口** |
| **02-17～02-19** | **LANG-76**：泛型类型应用语法缺口（`Node<T>*`、`Vec<Tree<T>>` 解析；D-77 顺延） | selfhost 源码 | DEV | [LANG-76 卡](../../issues/lang/lang-76-generic-type-application.md) A1～A6 |
| **~~02-20～03-16~~ → 03-11～04-07（D-132 暂锚，Wave 0 插前）** | **M3 / LANG-77**：显式 `unsafe` 边界实施（LANG-71 设计落地；D-77 顺延） | selfhost 源码 | DEV | [LANG-77 卡](../../issues/lang/lang-77-m3-unsafe-boundary-impl.md) A1～A6 |
| **~~03-19～03-30~~ → 04-08～04-21（D-132 暂锚）** | **`ct fmt` 最终复核锁形**（D-77 顺延；M3 + methods 新语法面之后，复核 Ct 版 formatter 对新语法面覆盖，锁纯 methods 形态） | selfhost 源码 | DEV | 全量 fmt 后 check-all 绿 + seed 两轮逐字节 + 棘轮重 pin |
| **~~04-02～05-09~~ → 04-22～05-29（D-132 暂锚；LANG-62 与 S7 收口解耦正式化）** | **M4 / LANG-62**：逃逸/生命周期局部诊断实施（D-77 顺延） | selfhost 源码 | DEV | [LANG-62 卡](../../issues/lang/lang-62-lifetime-diagnostics.md) 验收 |
| **~~05-14～05-25~~ → 06-01～06-12（D-132 暂锚）** | **M5 / LANG-78**：线程文档 + TSan 夹具（D-77 顺延；新卡） | selfhost 源码 | DEV | [LANG-78 卡](../../issues/lang/lang-78-m5-thread-docs-tsan.md) A1～A4 |
| **01-19～01-24** | **SH-161 余项契约提案裁决**（REQ/ARCH 清账窗；D-68） | 设计 | REQ/ARCH | decision 落档 → SH-161 翻账 |
| **12-25～01-12** | **MEM-OWN M2**（✅ REV PASS 2026-12-20（第四轮；[M2 收口报告](m2-closeout-report.md)、[最终复核报告](../reviews/2026-12-20-m2-rev4.md)）：LANG-72、Rc 别名、RC 分类口径、SH-155 OOM 均已复跑；`Arc`/`Weak` 留 2.0；默认生效前移；首项 LANG-72，其后 Rc 布局别名 / OOM 语义；SH-155 未清部分并入本窗，已清则取消）**（D-57 提前启动：M1 已提前收口 `ca58e4a90` 腾出 12-25 段；RC 分类 01-12 收口 = LANG-73 迁移硬前置不变）** | selfhost 源码 | DEV | LANG-72 红转绿；Rc 语义定稿 |
| 01-12～01-16 | **DOC-86** README 0.8.8 重写（文档线并行） | docs | DOC/REQ | 文档门禁绿 |
| 01-12～01-16 | **TEST-28** 全评审门禁一致性复核（复核线并行） | 复核 | REV | 一致性报告回链 issue |
| **~~02-04～02-07~~ ✅ 提前完成（12-21～22，D-64）** | **审计快赢包（扩容）**（[D-094](../decisions/D-094.md) + D-10 pass-2 审计）：SH-183（Cache `" A0"` 截断）、SH-188（Vec::push 上限）、SH-184（realpath）、SH-185（LICENSE banner）、SH-186（rtag 初始化）、SH-187（ferror）、SH-196（TypeInitRewrite 下溢）、SH-197（包管理加固）、SH-198（SEC-09 harness）；**+ SH-201**（Map int 溢出，2026-12-16 撞车修正并入，硬前置 SH-188 同包先清）**（D-57 右移，原 01-13～16，让位 LANG-73 迁移）** | selfhost 源码 / lib-core，逐条独立 PATCH（1.7.13 起） | DEV | 各卡验收；check-all 绿 |
| **~~02-08～02-12~~ ✅ 提前完成（12-22，D-64；SH-161 余项挂 REQ/ARCH M0）** | **GATE-SEC**：SH-159（baseline 写入完整性）、SH-160（扫描器盲区）、SH-161（`--lib` ABI 面泄漏）、SH-162（门禁 fail-open）、SH-163（C 边界 env 覆盖）、CI-21（secret scan 全文本）**（D-57 右移，原 01-17～21；仍在 B3/A3（02-17 起）之前，前置满足）** | selfhost 源码，逐条独立 PATCH（1.7.13 起） | DEV | 各 issue 红证→绿证；check-all 绿 |
| **02-13～02-14** | **SH-167** `.m.ct` 宏 ABI hash **（D-57 右移，原 01-21～22）** | selfhost 源码 | DEV | 红/绿证 + PATCH |
| **02-16** | **SH-154** shell 命令注入 **（D-57 右移，原 01-23）** | selfhost 源码 | DEV | 红/绿证 + PATCH |
| 01-22～01-28 | ~~SH-177 / SH-194 / SH-208（tools 三线）~~ → 已提前至 **12-17～19**（D-20，见 §5.1）；~~SH-181 余项夹具 + TEST-34~~ → 同移 test-only 并行线 **12-17～19**；腾空后改排 **LANG-69 DX 工具链起步 + `ct fmt` MVP 定形**（tools 线，[D-34](task-dispatch-2026-12-13.md) + [D-35](task-dispatch-2026-12-13.md) 修正：**仅定形，不含首次锁形**——锁形为源码线独占动作，**独立窗 01-28～02-03（D-57），紧随 MVP 定形**；06-01～06-19 留 M3 后最终复核锁形） | tools | DEV | 起步范围见 [卡](../../issues/lang/lang-69-dx-tooling.md)——**12-31 REV 核对完成：验收全绿、锁形真固化（fmt-lock 于 HEAD 1959 .ct canonical）；"主体未做"不成立，实质违规 = done 置位先于交付落库（详见 LANG-69 卡 REV 核对节）** |
| D-1 收口后、S4 尾 | ~~**SH-193** g1 残留收口~~ ✅ **verified（2026-12-16，`afafee2ef`；free_fn/type_level 双门禁绿 + check-all 硬链）** | selfhost 源码 | DEV | 双门禁官方口径绿；check-ast 0 failed |
| **01-02～01-13（D-133 插窗）** | **LANG-80**：methods 唯一定义处——同类型任意位置第二块硬错（A7 分节保留条款作废）+ 语料归一 79 类型（76 同文件分片 + 跨文件 3 类型并入宿主文件，口径 A）+ spec §4.3；规则 high / 归一 low 队列两行 | selfhost 源码 | DEV | [LANG-80 卡](../../issues/lang/lang-80-methods-unique-block.md) A1～A4 |
| **~~02-20～02-24~~ → 顺延 ≈1 周（D-133：LANG-80 插前，暂锚 02-25～03-01）** | **BOOT-C B3 + ABI-AUDIT A3**（含 LANG-64 `#line` ✅ 2026-12-21 `08b48c734`，battle `lang64-line-default` 采 A：锚点仅随显式 `--line`；GATE-SEC 已于 02-12 清零，前置满足）**（D-57 右移，原 02-09～11）** | selfhost 源码 | DEV | 既有计划 |
| **02-20～02-26** | **SH-170/171/172**（TIR 递归深度、TypeInfer 链 DoS、pointer-star 内存）✅ **全部收口（2026-12-21：`917ac1b17` / `87e5aa780` / `0f8241352`）** **（D-57 右移，原 02-12～18）** | selfhost 源码 | DEV | 各自红/绿证 + PATCH |
| **02-27～03-01** | **SH-173/174**（leak 声明二次方、非常规文件读取）✅ **收口（`97c77187e` / `e2158bcd0`）** + **SH-190** scratch 无界增长 ✅ **收口（`10a300b1d`：峰值 1725→325MB，battle `sh190-scratch-scope` 采 A）**（复现实验已提前 12-18～24，D-32；本窗处置结论：复现→P1 插队修复，不复现→并入 M2 OOM 评估，[D-094](../decisions/D-094.md) 条款不变）**（D-57 右移，原 02-19～21）** | selfhost 源码 | DEV | 红/绿证 + PATCH |
| **03-02** | **LANG-65** `$` 标识符可移植性 ✅ **收口（`bf691ecd9`：重载名改 `__`；前置门禁修正 `39996525f`）** **（D-57 右移，原 02-22）** | selfhost 源码 | DEV | 红/绿证 + PATCH |
| **03-03～03-04** | **SH-189** ✅ **收口（`ef31139f2`：严格警告 6610→160）** C99 严格符合性发射器改造（空结构体 pad + `(void)` 原型 + GNU 语句表达式；[D-094](../decisions/D-094.md)）+ **SH-191** StmtMatch `-Wformat-truncation` GCC-12 复核（D-24；确认警告→修复 / 不存在→记录关闭）**（D-57 右移，原 02-23～24；03-04 收口，先于 SH-195 03-09，下游零级联）** | selfhost 源码 | DEV | 严格警告 98.6% 清零；seed 两轮逐字节 |
| 01-27～02-06 | **SH-178/179/180** type-cap 拆分 **ARCH 设计**（D-090 轨道；设计不改源码，与源码线并行，提前为 02-09 实施铺路） | 设计 | ARCH | 六状态域对象边界 ADR |
| 01-27～02-06 | **LANG-62** lifetime 诊断设计（REQ/AN，不改源码，同步前移） | 设计 | REQ/AN | 诊断口径 + 负例清单 |
| **~~01-13～01-27~~ ✅ 提前完成（12-20，104/128 + 24 豁免 battle `lang73-remaining-hct`；收口文书随批）** | **LANG-73 迁移批次**（**D-57 前移至 M2 之后**，取代 D-56 窗 01-24～02-06 与 D-19/D-55 窗 02-09 起；.h.ct→.type.ct 家族迁移 + 编译器特性同窗；迁移全程不做格式化；硬前置 = M2 RC 分类（01-12 收口）+ SH-155 OOM 契约（✅ verified）+ 段 0（✅ 已交付，段 1 核对 13/13）；棘轮基线重 pin + seed 两轮逐字节；**回退条款**：段 0/fmt MVP 出红则回退 01-24 口径，不追加占窗） | selfhost 源码 | DEV | `type_cap_report --check` 0 违规 ✅；迁移批次：g6 全绿 + seed 两轮逐字节 |
| **01-28～02-03** | **首次全量 `ct fmt` 锁形** ✅ **2026-12-31 LOCK-SHAPE1 完成**（D-35 独立窗形态恢复，D-57：需 fmt MVP 定形 01-22～28 先行；源码线独占；LANG-73 全部完成 = 02-03） | selfhost 源码 | DEV | 全量 fmt 后 check-all 绿 + seed 两轮逐字节 + 棘轮基线重 pin（锁形检查器 `fmt_lock_check.py` 已落；**与 fmt MVP 产物一致性 REV 核对通过（2026-12-31）**） |
| **12-23～01-16** | **SH-195** 狗粮化 D4→D3→D2（build_pkg 域优先；**D-64 提前开工（USER 批 12-22），原窗 03-09～04-24 腾空**；前置 SH-188/201 ✅ 已清） | selfhost 源码 | DEV | D2 按 D-83/D-84 A 档元素数组清零（A14 清 + 18 处 B7/C11 挂账；A′ ct-d2 标签 + hybrid libc-ratchet 已落；D-84 台账核定）；D3 snprintf 归零 + 命名输出逐字节夹具已补；D4 拆 D4a/D4b（battle C′ / D-109 已由 REQ+EDITOR 签收；D4a 已收口（当前 HEAD CI 52042930985 三平台 success）；D4b 单一 carrier LANG-80）；seed 两轮逐字节；**D2 已收口（A14 清 + 18 挂账；切片⑭–㊺：含 `PatGroup.binds`/`PatCtx` 三列/`TypeSpelling.qseg`/`ucalls`/`arg_line`+`arg_col`/`RecBuffer`/`MapBind` 三参数列/`MapTable.b`/`lrows`/`LockRow`/roots+notes+cqueue/`LockBuffer`/shared map table/`PatGroup` 文本/`PatGroup` 组数组/direct-cycle adj/`OwnTable.own_base`/`labels`+`gotos`/`ShaPaths.row`/`Diag.warns`/`DepList.spec`/index-verify `seen`/import 段表/index-refresh rows/pend_fields/调用边表/incdirs/depu/text rows/rows_reserve 行池/UnitTable.units 表 → Vec，56→18；D-83 A 14 中已清 14（StmtSwitch/PkgStore/Diag/PkgMeta/Pkg seen/Parser seg/Pkg rows/pend_fields/ExprCallCheck/incdirs/depu/text rows/rows_reserve 行池/UnitTable.units 表），A 余 0；B/C 站点标签与 hybrid 门禁已落（B7/C11；D-84 六组台账：豁免 4/随行 14；判决 census 表漏计的 Module.h.ct → 实际 5 个 `.h.ct`）；SH-230 重跑 63/32/2156/0/0 未重钉）；D2/D3/D4a 收口（当前代码 HEAD CI 52042930985 三平台 success；D4b 由 LANG-80 承接）；SH-195 **verified**（2026-12-27）** |
| 12-23～01-16 批间 | **审计面小卡随批穿插**：SH-223 实施（features F-ID，路线 C 已裁 REV D-46 + USER 核可 12-22）、SH-226（ct-str stdout 边界）、SH-216（memory 测试矩阵）、SH-218/219（battle `sh218-trait-split` / `sh219-trait-names` 已收口：D-106 / D-105）、SH-220（本窗只交付 13j Ops 冻结 + 卡/排期改写；改名触发 D-37，见 D-107）、SH-223-sh165 回归补全；**SH-167 / SH-154 / SH-191 / SH-207 改随批清不占独立窗**（原 02-13～16 / 03-03～04 腾空）；SH-224/225/199/200 账面收口随批（SH-224/225 verified 2026-12-27；SH-199/200 按 battle `sh199-200-closeout` / [D-110](../decisions/D-110.md) 保持 open，待 R1 fail_at 注入证据与 R2 批次 PATCH 或书面豁免） | selfhost 源码 | DEV | 各卡红/绿证 + 验收 |
| **01-19～01-23** | **SH-209** 架构卫生 backlog（**D-64 提前，原 04-27～05-08 腾空**；DG-14 随迁移段 ✅；**DG-10 提前落 2026-12-27：lir 去 grammar import，CallTemps 经 LowerConfig/Entry，`test/ast/p209_lir_deps.sh` 接 check-ast；余 DG-09/DG-11；**DG-11 首切片已落：9 个 Module 辅助宿主 back-pointer 类型化，void* pin 39→20；第二切片已落：19 个 emit 辅助宿主 back-pointer 类型化，EmitWriters void* pin 52→14；DG-10/11 + SH-192 CT_ROR 代码 HEAD `41f8b0ec1` CI `52080489068` 三平台 success；SH-192 重复 attribute 切片随后合入；代码 HEAD `81844e138` CI `52092129616` 三平台 success；**SH-192 前置声明 A 已落（D-112）：前置 142,290→3,965 行（50.46%→2.75%），p88 199941→130930；VLA 判 B/D-111 待新 ADR；battle `sh192-reserved-ids` 判 C′/D-113（生成 C 词首 `__ct_` 标识符为 0，卡面 1,834 为旧子串计数；真正残留 181 个 `__*_vptr`/`__attribute__` 登记）；battle `sh192-attributes` 判 B/D-114（非 GNU 平台范围外/P3，保留原属性，README/验收收窄）；battle `sh192-vptr-reserved` 判 A 路线/D-115（181 个 `__*_vptr` 拟改 `ct_*_vptr`，待 USER 联签/另窗，零实施）；当前代码 HEAD `ce8215aa2`（DG-09 阶段 I 收口 a=0；阶段 II 已按 D-119 捆绑推进至 b=89、types 26→15、register diff=0、p88 131272；验证按 D-122 轮次制，CI 由另一线持续改造 D-126/D-127 → **阶段 II 收口（2026-12-30，[D-129](../decisions/D-129.md)）：`b=1` 唯一 `g_pkg` 例外、`ns_stateful_types=5`、register rows=1 diff=0**）**）+ **SH-192** 生成 C hygiene backlog 随批清（D-24） | selfhost 源码 | DEV | 各 DG 红/绿证 |
| S3 收口后、S4 开工前（D-132 暂锚 06-15～06-19） | **SH-182** 方法解析限制修复（trait impl 自递归 + static-call 接收者；相对窗口，USER 裁定方案 A 2026-12-13，绝对日期随排期再锚定落定） | selfhost 源码 | DEV | 卡上验收：两片段可编译；check-ast 0 failed；seed 两轮逐字节 |
| ~~02-23 起~~ → 06-22 起（D-132：M5 后串行，battle `oo-s4-reanchor-1` 采 A；S1 清账/2.0 亲启触发重锚复核） | **OO S4–S7 恢复**（USER 方案 1，2026-12-13：S2 全部 + S3-01～04 已于 12-13 完成并 REV PASS，S3 收口后先插 SH-182 修复小窗，随后 OO 线暂停转 M1/M2/GATE-SEC，S4 于 02-23 恢复；**全部已批准日期不变**，S7 收口相应早于 ~06-26） | selfhost 源码 | DEV | 详见 [oo-refactor-schedule](oo-refactor-schedule.md) 批次卡 |
| ~~07-06～07-24~~ **superseded（D-132：由 M4 窗承接，LANG-62 与 S7 收口解耦）** | ~~**LANG-62 实施**（provisional；S7 收口 ~06-26 后）~~ | selfhost 源码 | DEV | 按 01-27～02-06 设计 |

> **2026-12-14 对账（实际超越排期）**：OO 线 S4～S6-02 已于 12-13～12-14 全部收口
> （naming 六指标归零，`0c7d98a02`）；S6-03 两条 B6a 中 AmalgamTrim 死字段已删、
> OwnDecl→OwnHost 在 `oo-s603-ownhost` 分支全链验绿；SH-182 批① 已入库、批② 复验
> 不存在、批③ 四钩方案在 `sh182-p3` 分支终链验中——上表「02-23 起恢复」与
> 「SH-178/179/180 于 02-09～20 实施」的锚定前提（SH-182 阻塞）已被拆除。
> 新关键路径：③ 入库 → 27 static-on-host 转实例（偏离收敛）→ S7-01/02；
> S7 收口预计远早于 06-26，LANG-62 窗口随之重排（另行锚定）。

### 5.3 明确不排（触发/外部，维持现状）

- LANG-66 / LANG-69：[D-088](../decisions/D-088.md) / [D-089](../decisions/D-089.md) 触发条件；
- SH-190 scratch 无界增长：**复现实验已提前 12-18～24**（D-32，受控容器 ≤1 GiB GCC 12，tools/test 线并行）——复现→P1 插队（处置窗 02-03～05）；不复现→P2 并入 M2 OOM 语义评估（[D-094](../decisions/D-094.md)）；
- SH-191 GCC12 `-Wformat-truncation`：CI GCC 12 job 或容器复核——确认→修复（快赢包节奏）；否→关闭并记录环境差异；
- SH-192 hygiene backlog：SH-189 顺手项优先，余量随 SH-209 窗（04-27～05-08）随批清（D-24）；
- SH-195 狗粮化 D2/D3/D4 剩余：S7 后队列（2027-07-06 起与 LANG-62 并列定序）；SH-194 棘轮先行冻结存量（[D-095](../decisions/D-095.md)）；
- SH-207（types.tsv 重分类，P1，LANG-73 Q3 硬前置）与 SH-209（架构卫生 backlog）：S7 后队列（[2026-12-14 评审](../reviews/2026-12-14-selfhost-dogfooding-review.md) §4，USER 批）；
- TEST-35 `?` owning payload：待 REQ 立项（立项后并入 MEM-OWN M2）；
- TEST-22 真板 T22-H：~~解冻~~ ~~回冻结~~（2026-12-19 D-52 冻结）~~解冻（2026-12-24 D-71）~~ **→ 收口 verified（2026-12-25 D-74）**：接线取证三次上板红→绿，发现并修复轮询→DMA 交接丢字节竞态（uart_puts 补 TC 等待；Renode 不暴露——真板价值兑现），终态 **32/32 逐字节 MATCH**；A1～A5 全绿，D-51 封存不再烧板，硬件线余量清零；执行记录与证据见 [test22 卡](../../issues/testing/test22-dma-real-transfer-hardware-gated.md) 收口节；ESP32 **Ct 可行性已闭环并立卡 pilot**（12-19 D-53 连通性 + D-54 可行性实测 + REQ-HW-027，窗 12-26～12-31，[esp32-pilot 卡](../../issues/testing/esp32-pilot.md)；LA 验证伙伴用途可用，USER 提出即做）；STM32F401 USB 硬件缺陷实锤（12-19 对照实验），SWD 通道已补齐；
- REQ-CAP-CONV-1：provisional 2027-07-06（S7 收口 ~06-26 后；C0 去重复核 02-20 前；原 04-20 与 S2–S7 撞车已撤销）；
- MEM-OWN M2：**01-01～12（默认生效，前移）**；M3–M6：M0 签收时定 / 2.0；
- CQ-1：并入 BOOT-C B3；
- REQ-PKG-CSTD-1 C 路 / REQ-PKG-1 / REQ-STD-COVER-1 / REQ-ABI-2 / REQ-MEM-1：外部或触发式。

### 5.4 归位核对

- ledger 45 open 中：CI-22/23、SH-181（D-091 条件式）、SH-178/179/180（D-090 轨道）、DOC-118（12-18～19 处置）、DOC-86、TEST-28、LANG-62/64/65/66/69/72、TEST-34、SH-154/155/159/160/161/162/163/165/166/167/170/171/172/173/174/177/182/183/184/185/186/187/188/189/190/191/192/193/194/195、CI-21、TEST-22（deferred）——全部有归属（窗口 / 触发 / 外部），无遗漏。
- 归位补充（2026-12-13）：SH-165/166 归 M1 窗（§5.1）；LANG-72 归 M2 窗首项（§5.2）；SH-182 归"S3 收口后、S4 开工前"相对窗（§5.2，USER 裁定方案 A）；SH-183/184/185/186/187/188 归快赢包、SH-189 归 02-07～08（§5.2，[D-094](../decisions/D-094.md)）；SH-190/191/192 触发式（§5.3）；SH-193 归"D-1 后、S4 尾"、SH-194 归 01-22～24（[D-095](../decisions/D-095.md)）；SH-195 触发式（§5.3）；SH-196/197/198 归快赢包扩容 01-13～15（§5.2，pass-2 审计，USER 批准）；快赢窗 01-13～14 顺延至 01-13～15，GATE-SEC 01-15～20 起点不变（顺延后与 GATE-SEC 端点重排待 REV 12-18～24 窗确认）。
- 归位补充（2026-12-13，pass-3 审计）：SH-199/200/201/202/203/205/206 + SH-190（定性收口）归 **S7 后队列**（OO 化改造完成后定序，USER 裁定 [D-098](../decisions/D-098.md)）；SH-204 归 OO 会话 S5.5 批次尾（唯一例外，D-11）；SH-197.2 升 P1（窗不变）；**1 月窗全部不动**。

### 5.5 ARCH 设计/签收线（2026-12-13 补，USER 指令"不管产能，直接排期"）

ARCH 的工作（ADR、批次 DDR 签收、对象边界设计）全部是文档/设计，不占源码单写者线，
可与 DEV 源码线并行。产能不再靠提醒，靠下面的硬闸管理：

| 窗口 | 内容 | 产出 |
| --- | --- | --- |
| 随到随签 | S 批次 DDR ARCH 签收（S2-01 已签 ✅，S2 剩余 / S3 / S4 / S5 / S5.5 / S6 / S7 事件驱动） | 各批次卡签收行 |
| 01-19 ～ 01-24 | **ARCH 在途 ADR 清账窗**：所有未结 ADR / 设计债集中清零 | 签收记录回链各 D 文档 |
| **01-24 硬闸** | 在途 ADR 未清零的部分**顺延到 S7 后队列**，不得挤占 01-27 设计窗 | 清账清单 |
| 01-27 ～ 02-06 | **SH-178/179/180 六状态域对象边界设计**（D-090 轨道，**不滑动**；前移为 02-09 实施铺路） | 六状态域 ADR |
| 01-27 ～ 02-06 | LANG-62 lifetime 诊断设计（REQ/AN 线，与上并行） | 诊断口径 + 负例清单 |
| 01-27 ～ 02-06 | **变盘点登记表 + ADT/match 采用基线**（[D-39](task-dispatch-2026-12-13.md) 第四项，ARCH）：四个真 trait 候选评审（DiagnosticSink / PkgFetcher 晋升 → SH-209 窗；EmitterBackend 暂不立；Visitor 统一不做）+ int-handle 判定链 → ADT+match 候选热区清单（SH-195 D4 靶子） | 登记表 + 基线报告 |

规则：01-24 硬闸是 ARCH 线唯一的纪律点——闸门只管"01-27 设计窗不被挤占"，
被顺延的 ADR 一律排进 S7 后队列（与 LANG-62 实施、REQ-CAP-CONV-1、M3–M5 同队定序）。
