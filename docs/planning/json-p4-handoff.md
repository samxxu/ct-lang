# JSON P-4 判据交接（Jason 组）

| 项 | 值 |
| --- | --- |
| 状态 | **外部交接；待 Jason 组复跑结果（2026-12-10 复核）** |
| 日期 | 2026-12-08 |
| 基线 | `ct v1.6.0` |
| 归属 | JSON 包仓库（Jason 组），不在 `ct-lang` 编译器仓库 |
| 目的 | 复跑 P-4 存储判据，决定 A（arena）/ B（递归 ADT） |

## 理由

JSON 的存储方案是**包设计决策**，不是 Ct 语言/编译器能力。
Ct 侧 B1（递归 ADT 布局）和 B3（retain/release 胶水）已满足；
剩余判据应在 JSON 包仓库用真实 API/生命周期验证，不能由 Ct 语言仓库代做。

## 给 Jason 组的提示词

```text
请在 JSON 包仓库（不在 ct-lang 编译器仓库）复跑 P-4 存储方案判据。

背景：Ct 侧 B1（递归 ADT 布局）和 B3（retain/release 胶水）已满足；
需要判断 JSON 最终用 A（arena）还是 B（递归 ADT + 普通容器）。

请用现有 P-4 探针复跑：
- p_lang27_cascade；
- 递归 ADT、工厂返回、嵌套 Vec/Map 的构造/释放；
- 对比 A/B 的内存、生命周期、错误路径、API 差异。

输出：命令、原始结果、A/B 结论、对 JSON API/释放语义的影响。
判据未出结论前，不要进入 parse/emit 实现；不要改 Ct 语言或编译器。
```

## Ct 侧修复排期

- v1.4.1：R1/R2/R3/R5，已完成；
- v1.6.0：当前基线；Ct 侧前置已齐；
- JSON 组在 12-21～12-23 复跑 P-4（尚未开始）；
- B 整树零泄漏前不进入 parse/emit。

## Ct 侧只做什么

- 提供已完成的语言前置（递归 ADT、retain/release）；
- 接收 JSON 包的判据结果；
- 若 B 需要语言侧修复，另立 issue，不在本交接中预设。

## 验收

- JSON 包给出 A/B 结论与原始输出；
- Ct 不因该判据排期、不占 version、不占 phase。
