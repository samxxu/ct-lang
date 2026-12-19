# SOURCE-AUDIT S1 facts 收口报告

- 日期：2026-12-20
- 状态：**S1a + S1b 实现已交付，REV 复核通过（2026-12-20，见[复核报告](../reviews/2026-12-20-source-audit-s1-s2-s4-rev.md)）**；性能缺口如实保留
- 依据：`battle/s1-facts-scope`、`s1a-early-start`、`s1b-early-start`、D-069/D-070/D-075

## 1 交付对象

- 入口：`tools/ct_audit_all.py --json`（S1a/S1b 包装器）
- 编译器底层：`ct build --emit-c --emit-model-all ...`
- 最终包装层文档：`schema: ct-audit/v1`、`schema_version: 1`、`draft: false`、`coverage.missing: []`
- 覆盖：131/131 个 `selfhost/ct-ast` 源单元；`types`（struct/union/enum/trait/ADT 与泛型实例）、`functions`、`fields` 可见性、`globals`、`imports`、`calls`、`locals`、D-070 选中 `nodes` 与 span、`features`（D-46 路线 C，57 F-ID 规则表）均产出。

## 2 验收证据

```console
$ sh test/audit/ct_audit_all.sh <ct-ast>
ct_audit_all: 11 passed, 0 failed
```

- 全量当前：131 units、3131 functions、73765 nodes、12244 locals、1019 calls；
- 负例：缺失输入无半截 JSON；空源根 → rc=1、stdout 空；S1b 不完整文档被拒绝；
- 单测固定项：draft raw 探针仍保留（S0/S1a 行为不变），S1 包装器输出最终 v1；
- `check-seed`/goldens 不受本次纯工具/文档改动影响（S1b 代码批次已各自验证）。

## 3 性能口径与缺口

- 实测（当前树，同机）：冷路径（全量构建 + C 发射 + 审计）约 **53s**；审计结果缓存命中约 **1.8s**；
- D-069 目标 `<5s`；**缓存命中路径达到目标，冷路径未达到**；
- 原因：`--emit-c` 完整构建 + 发射占绝大多数；要缩短冷路径需独立 audit 路径（加载/检查后直接取事实，不进入 C 发射与链接）；
- 优化项：在 S2 前评估 `ct check` 路径（约 17s）继续削减、或新增无 emit 的 audit 模式；优化前不得宣称冷路径达标。

## 4 不做 / 边界

- 不改编译器语义；不新增语言语法；不 bump 产品版本；
- `features` 由审计层规则产出（D-46），编译器原始 facts 仍可独立输出；
- 性能缺口不阻塞 S1a/S1b 字段交付，但按 `s1-facts-scope` 留在 S1 报告中。
