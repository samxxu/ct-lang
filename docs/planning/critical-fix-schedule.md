# P1 修复排期（2026-12-11）

| 项 | 值 |
| --- | --- |
| 触发 | Antigravity/Claude 源码审计 |
| 原则 | P1 插队；一次 fix 一个 PATCH；先红后绿 |
| 版本 | `v1.7.0` 之后按 fix 递增 PATCH；不占 MINOR |
| 单写者 | 修 `selfhost/**` 时独占；O7.0 只写 `tools/`，可并行 |
| 复核 | REV 独立复跑 |

## 1 顺序

| 序 | Issue | 目标 | 窗口 | 目标版本 | Owner |
| --- | --- | --- | --- | --- | --- |
| F1 | [SH-156](../../issues/selfhost/sh156-struct-drop-not-called.md) | 局部 struct owning 字段 Drop 不调用/空 Drop | **12-11 ～ 12-13** | `v1.7.1` | DEV |
| F2 | [SH-153](../../issues/selfhost/sh153-str-live-data-race.md) | `ct_str_live` 非原子竞争 | **12-13 ～ 12-14** | `v1.7.2` | DEV |
| F3 | [TEST-35](../../issues/testing/test35-result-release-asymmetry.md) | Result release 不对称，heap payload 复现 | **12-14 ～ 12-15** | 复现卡 | VERIFY |
| F3a | 若 F3 确认泄漏 | Ownership/CleanupPlanner 修复 | **12-15 ～ 12-17** | `v1.7.3` | DEV |
| F4 | [SH-154](../../issues/selfhost/sh154-shell-command-injection-audit.md) | shell 注入面审计 | **12-15 ～ 12-17** | 审计 | SEC/DEV |
| F5 | [LANG-65](../../issues/lang/lang-65-dollar-identifiers-portability.md) | `$`/C99 口径 | **12-18 ～ 12-24** | P2 | LANG/DEV |
| F6 | [SH-155](../../issues/selfhost/sh155-oom-policy.md) | OOM 策略 | **12-18 ～ 12-24** | P2 | DEV |

## 2 每项验收

### SH-156

- 红证：heap String 字段 `leaks`/ASan 非 0；
- 修复：Drop body 释放字段，局部自动 drop；
- 正例：String/Vec/嵌套 struct/Result；
- 负例：提前 return/错误路径不 double-free；
- check-all/seed/goldens 绿。

### SH-153

- TSan 两线程独立 String 无 race；
- `ct_str_live_count` 单线程语义不变；
- String 布局/ABI 不变。

### TEST-35 / F3a

- heap payload 夹具；
- 红证 leaks；
- 若确认，修 release；否则关闭为“literal no-op，不是缺陷”。

### SH-154

- `system/popen` 调用点清单；
- 恶意路径/参数负例；
- 不可注入证据或改 fork/exec。

### LANG-65 / SH-155

- 方言声明/`-pedantic-errors` 结果；
- OOM 行为表 + 注入夹具。

## 3 插队规则

- F1/F2 优先于 B0/A0 的 P2 项；
- F1/F2 与 O7.0 可并行，但不得同时改 `selfhost/**`；
- F3a 若确认泄漏，优先于 B1/A1；
- F5/F6 不阻塞 12-15 的 B0/A0；
- 任何一项延期，后续 P1 顺延，不用“历史遗留”跳过。

## 4 版本与 tag

- 每个 fix 一个 PATCH；
- SH-156 → `v1.7.1`；
- SH-153 → `v1.7.2`；
- TEST-35 若需修 → `v1.7.3`；
- 是否打 tag/push 按 fix-tags 偏离执行；
- 不把多个 P1 合成一个 PATCH。

## 5 不做什么

- 不塞进 O7.0；
- 不开 PH-8；
- 不只改 bootstrap；
- 不靠 leak 检查器“没报”就当修好；
- 不把设计取舍当 P1。
