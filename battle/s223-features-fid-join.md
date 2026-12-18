# battle: `features`（F-ID 计数）由谁产出

- 日期：2026-12-18
- 触发：S1b 交付 `nodes` 后，`coverage.missing` 只剩 `features`（[SH-223](../issues/selfhost/sh223-features-fid-join.md)）
- 参与：DEV（本会话）、REV/REQ（待裁）
- 状态：**已裁定（D-46，2026-12-18）：采路线 C，B 为回退，A 不在本 phase；三验收门见 [SH-223](../issues/selfhost/sh223-features-fid-join.md) REV 段**

## 分歧

D-070 §2 要求 json 里有 `features: {"F-15":{"count":12,"units":5}}`；
D-070 §5 又要求「不把 `ct-free` 判断写进编译器」。现行源码没有任何 F-ID
注解，F-ID 只存在于外部 TSV 表。三条路线互斥（见 SH-223 表 A/B/C）。

## 关键事实

1. `nodes[]` 已交付（12 类、全树 73572 个节点），外部规则匹配的材料齐备；
2. 编译器若内建计数，就要引入注解语法 —— 属语言变更，非本 phase 范围；
3. 若 `features` 由 `tools/ct_audit_all.py` 补齐，JSON 仍是同一份
   `ct-audit/v1` 文档，只是产出者多一层，不违反 §5。

## 待 REV 裁定

- S1 验收口径里「`features` 由编译器产出」是否为硬要求；
- 若允许外部产出，`coverage.missing` 是否清空、`features` 语义如何重述。

## DEV 立场

倾向 C（外部规则匹配）并已在 SH-223 写明理由；在裁定前**不实现**，
不擅自改 D-070 的口径。
