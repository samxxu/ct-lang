# S7 后队列定序草案（九族四波次）

| 项 | 值 |
| --- | --- |
| 状态 | **approved 草案**（USER 2026-12-14 批准；OO 收口时按此直接开工，不再逐项裁决） |
| 范围 | OO 收口后队列九族：SH-199~206、SH-207、SH-209、SH-195、SH-190、LANG-62、LANG-73 全线、M3–M5、REQ-CAP-CONV-1 |
| 依据 | [2026-12-14 狗粮化评审](../reviews/2026-12-14-selfhost-dogfooding-review.md)、pass-3 审计（[D-098](../decisions/D-098.md)）、[LANG-73](../../issues/lang/lang-73-file-type-family.md) 四问结论 |

## 排序原则

1. selfhost 单写者串行，一次一族；
2. 小 P1 先清（收益即时、零依赖）；
3. **SH-207 必须先于 LANG-73 Q3 对账门禁**；
4. SH-195 D2 放最后（依赖最多：Vec/Map 修复 + OOM 契约 + S6/S7 收口）；
5. M3–M5 等 M0 签收定序。

## 四波次

| 波次 | 内容 | 依赖 |
| --- | --- | --- |
| **P0 已在途**（不在本草案内） | SH-193/204（D-12）、D-13 四项、SH-194+SH-208（01-22～24）、GATE-SEC 全部（1 月窗）、记忆模型 M2（01-01～12，LANG-72） | — |
| **P1 小 P1 清账**（OO 收口当日开工，约一周） | [SH-199](../../issues/selfhost/sh199-lower-session-deref-before-null.md)（TypeInitRewrite 越界）→ [SH-200](../../issues/selfhost/sh200-setsource-return-ignored-sigsegv.md)（set_source 丢弃返回值）→ [SH-190](../../issues/selfhost/sh190-scratch-unbounded-growth.md)（AmalgamWriter/ShellWriter scratch→String，OOM P1）→ SH-203/205/206（小 P2） | 仅 S6/S7 收口（防改名冲突） |
| **P2 结构准备**（约两周） | [SH-201](../../issues/selfhost/sh201-map-int-overflow-silent-truncation.md)（Map int 溢出）∥ [SH-207](../../issues/selfhost/sh207-types-ledger-reclass.md)（types.tsv 重分类 + `*Ns` kind 规则，ARCH 裁）→ LANG-73 编译器检查实现（2–3 天）→ Q3 对账门禁灰度 | SH-207 先于 Q3；SH-201 先于 D2 |
| **P3 大块实施**（主体期） | LANG-73 M1（需 ARCH/EDITOR 签 Q1）→ M2/M3 迁移；[SH-195](../../issues/selfhost/sh195-dogfooding-d2d3d4-remainder.md) **D4→D3→D2**（语料评分最差的 build_pkg 域优先）；[SH-209](../../issues/selfhost/sh209-arch-hygiene-backlog.md)（DG-09/10/11；DG-14 随 M1） | Q1 签收；SH-188/201；M2 OOM 契约（SH-155） |
| **P4 远期** | **`ct fmt` 定形步**（[D-089](../decisions/D-089.md) **T4** 触发：SH-195 收口 + LANG-73 迁移完成即立项，最小起步验收——两次 fmt 逐字节一致、goldens 不变）、M3–M5（M0 定序）、REQ-CAP-CONV-1（C0 复核 2027-02-20 后重估）、LANG-62 实施 | T4 两个前置；M0；各自设计窗 |

## 设计要点

1. **SH-190 提到 P1**——pass-3 定性收口的 OOM P1 元凶，改动小（scratch→String），越早修自举内存峰值越早回落；
2. **SH-201 卡在 D2 前面**——大表容器化跑在 Map 溢出修复之前等于在坏地基上盖楼；
3. **D4→D3→D2 而非 2→3→4**——D4（判别式）最独立，D3 可按模块切片，D2 动 Symbols 大表风险最高，压轴。

## 执行纪律

- 每波次开工前 `git status -sb` + 逐卡核对窗口/前置（防台账陈旧，历史教训 #6）；
- 波次内出现新发现按既有流程处理（抽验→对账→落卡→插入当前波次或顺延）；
- 本草案不改变 1 月已批准窗口（P0）；P1 起点以 OO 线（S6/S7）实际收口为准。
