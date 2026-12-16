# SH-208 · 度量与门禁口径卫生包（dogfood_metrics / global-owners / SH-194 剥离器）

| 项 | 值 |
| --- | --- |
| 模块 | tools（`dogfood_metrics.py`、`test/check-global-owners.sh`、SH-194 剥离器） |
| 严重度 | P2（度量工具失真 + 门禁盲区；`tools/` 线，不占 OO 单写者） |
| 状态 | **open** |
| 窗口 | **12-17～12-19（提前，USER 2026-12-16 批准；原 01-22～01-24 作废）**（与 SH-177/SH-194 同 `tools/` 线窗） |
| 锚点 | `68c345c71`，2026-12-14 |
| 来源 | 2026-12-14 狗粮化评审 DG-05/DG-06（[评审报告](../../docs/reviews/2026-12-14-selfhost-dogfooding-review.md) §C/§E） |

## 内容

1. **`tools/dogfood_metrics.py`**（DG-06）：`count_text()` 先剥离 C 注释与字符串/字符字面量再匹配；实测虚报 `errdefer` 43→**1**（43×）、`Vec<` 118→**35**（3.4×）、`match(` 43→**29**（1.5×）；刷新 `tools/dogfood_baseline.json`；
2. **`test/check-global-owners.sh`**（DG-05）：正则 `^static [^;]*\bg_` 盲区 15 个真实可变全局（`pub g_pkg`、`pub g_body_hook`、6 个 `mem2_*` 非 `g_` 前缀文件级 static、6 个函数内 static 缓冲/计数器）——加宽为覆盖 `pub` 全局、非 `g_` 文件级可变 static、函数内 static；`mem2_*` 归 session struct、`sassert_n` 挂 Emitter 重置属源码改动，**不在本卡**（源码线另行）；
3. **SH-194 剥离器**：Mode 3 计数器（剥注释/字符串 + `\b<sym>\s*\(`）供 [SH-194](sh194-libc-ratchet-gate.md) 门禁与 dogfood_metrics 共用。

## 验收

- 负例：注释里写 `strcmp(x,y)` 不计数；`pub g_x` 被 global-owners 点名；
- `dogfood_metrics.py --print` 与 Mode 3 手工计数一致；
- SH-194 基线以剥离器输出重测 pin。

## 证据

评审报告 §C（三口径对照表）、§E（15 盲区逐行清单）。
