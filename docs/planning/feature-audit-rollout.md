# 特性审计落地计划（F-ID 驱动）

| 项 | 值 |
| --- | --- |
| 状态 | **已排期（2026-12-10）**；S0–S5 窗口见 §3 |
| 清单 | [ct-feature-audit-register](ct-feature-audit-register.md)（F-01…F-53） |
| 目标 | 每个 F-ID 都有正向夹具、审计项、H/W 负例、R 计数；缺口可机械发现 |
| 规则 | [H/W/R 规则规格](feature-audit-rules.md) |
| 完整性 | [spec-feature-map](spec-feature-map.tsv)：§4 93 节 → F-ID |
| 实施顺序 | [D-075](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-075.md)：S0 spike 先行 |
| 挂靠 | G1（`g1-source-audit`），不新增门禁编号 |

## 1 每个 F-ID 的完成定义

一个 F-ID 只有同时满足才算 `done`：

1. register 行存在；
2. 正向夹具存在且可执行；
3. 审计项有实现：
   - H/W：规则 + 负例；
   - R：`feature_usage` 计数；
   - B：C boundary 判据；
   - N/A：书面理由 + 正向夹具；
4. 报告能输出该 F-ID；
5. 文档/诊断文案可引用。

缺任一项 → `partial` 或 `missing`，不能写 `done`。

## 1.1 A1 结果（2026-12-10）

- 映射表：[feature-audit-coverage.tsv](../../test/planning/feature-audit-coverage.tsv)；
- 57 个 F-ID：56 个 `candidate`（路径存在、尚未执行）、1 个 `n/a`（F-51 内部切片）；F-44 已映射到 `p73_export.sh`；
- 下一步进入 A2 H 规则；F-44 数据项已补齐。

## 2 分批实施

### A1：夹具映射（先不写规则）

- 逐 F-ID 找现有夹具/示例；
- 输出 `test/planning/feature-audit-coverage.tsv`：
  - `fid` / `feature` / `fixture` / `negative` / `status`；
- 只有实际运行通过的夹具才标 `mapped`；
- 找不到就标 `missing`，不猜。

### A2：H 规则（高置信硬红）

优先做已有基础：

- F-02 类型所有权（已有 `type_level`）；
- F-03/F-14/F-19/F-36 的 manual-free/goto；
- F-07/F-08/F-45/F-52 C boundary；
- F-46 leaks（已有）；
- 新增：空壳、`g_*`、`pure/factory`。

### A3：W 规则（先警告）

- F-15 ADT tag + switch/if；
- F-13/F-20 手动错误码；
- F-05 `char* + len`；
- F-11/F-30 手写下标循环；
- F-25 `void* + 函数指针`；
- F-26 手写判空链。

### A4：R 报告

- 按 F-ID 统计 `feature_usage`；
- 输出 Markdown/TSV；
- 不阻断；phase 收口看趋势。

### A5：N/A/B 收口

- C 兼容项必须有正向夹具；
- N/A 必须有“为什么不强制”；
- B 项复用 c-boundary，不重复实现。

## 3 批次排期

| 批次 | 日期 | 交付 | 验收 |
| --- | --- | --- | --- |
| A1 | 12-15 ～ 12-17 | F-ID 夹具映射 TSV | 每个 F-ID 有 `mapped/missing` |
| A2 | 12-22 ～ 12-24 | H 规则 + 负例 | 新代码样例红；旧债绿 |
| A3 | 12-29 ～ 12-31 | W 规则 | 告警可复现；误报采样 |
| A4 | 2027-01-05 ～ 01-07 | R 报告 + CI | 按 F-ID 输出计数 |
| A5 | 2027-01-12 ～ 01-14 | N/A/B 夹具/理由 | 无空 F-ID |

> 与 TEST-33（12-15～19）部分重叠：A1 只读/映射，不改产品；A2 起才动 tools。

## 4 机械缺口检查

`tools/feature_audit_check.py`（已实现 2026-12-17，`--selftest` + G1 `--strict`）：

- 读 register F-ID 集合；
- 读 coverage TSV；
- 读规则表；
- 输出：
  - 无夹具的 F-ID；
  - 无规则的 H/W；
  - 无计数的 R；
  - 无理由的 N/A；
- `--strict` 时任一缺口红。

## 5 人工边界

- 人工只处理：
  - H/W 的豁免申请；
  - R 的异常（某 F-ID 长期 0 使用）；
  - N/A 的理由复核。
- 不再逐 unit 人工抽样；A1 的 `missing` 和 A4 的零计数会自动暴露。

## 6 结论

> **register 是清单，A1–A5 是落地；每个 F-ID 必须“夹具 + 规则/计数 + 负例/理由”齐全。**
>
> 这样漏掉某个特性时，是机械缺口，不是靠人记得。

## 7 SOURCE-AUDIT 排期

| 项 | 窗口 | 交付 |
| --- | --- | --- |
| 数据补齐 | **12-10 ～ 12-12（立即）** | F-54～F-57 coverage 行；capability-fid-map.tsv |
| S0 spike | 12-22 ～ 12-23 | ✅ 已提前完成 2026-12-17（[S0 报告](s0-audit-spike-report.md) / `tools/ct_audit.py`；D-42） |
| F-44 夹具 | 12-12 ～ 12-14 | 字段可见性正/负例；coverage 转 candidate |
| S1 | 12-29 ～ 12-31 | schema v1 全量 facts ✅ DEV 提前交付（2026-12-20，[S1 报告](s1-facts-report.md)；REV 复核通过（2026-12-20，见[复核报告](../reviews/2026-12-20-source-audit-s1-s2-s4-rev.md)）） |
| S2 | 2027-01-05 ～ 01-09 | H 规则 ✅ DEV 提前交付（2026-12-20，[S2 报告](s2-source-audit-report.md)；REV 复核通过（2026-12-20，见[追加复核报告](../reviews/2026-12-20-source-audit-s2-rev2.md)）） |
| S3 | 01-12 ～ 01-16 | W 规则 ✅ W1–W6 已实现（additive facts；[S3 报告](s3-source-audit-report.md)；REV 复核通过（2026-12-20，见[复核报告](../reviews/2026-12-20-source-audit-s3-rev.md)）） |
| S4 | 01-19 ～ 01-21 | R feature_usage ✅ DEV 提前交付（2026-12-20，[S4 报告](s4-feature-usage-report.md)；REV 复核通过（2026-12-20，见[复核报告](../reviews/2026-12-20-source-audit-s1-s2-s4-rev.md)）） |
| S5 | 01-26 ～ 01-28 | ✅ DEV 交付 + REV 修复复核通过（2026-12-20，[S5 复核报告](../reviews/2026-12-20-source-audit-s5-rev.md)；`089d80057` + `2c4f153d5`）；硬阻断在 `check-all` gate 8，CI governance job 的 G1 不设 `CT_AST`/`CT_AUDIT_FACTS`（覆盖缺口显式声明） |
| S6 | 01-05 ～ 01-06 | F-44 夹具 ✅ 既有 p73/lang51 夹具复核通过（[S6 报告](s6-f44-report.md) / [REV 复核报告](../reviews/2026-12-20-source-audit-s6-rev.md)） |

> S0 不过，S1 不开工；S1 不过，S2 不开工。
