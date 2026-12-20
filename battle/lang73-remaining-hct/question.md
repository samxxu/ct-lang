---
id: lang73-remaining-hct
head: 94e648ba7
trigger: B-5
proposer: DEV
opposition: REQ
judge: EDITOR
forbidden: selfhost/**, test/**, docs/**
---

# battle/lang73-remaining-hct — 剩余 24 个 callback/ffi `.h.ct` 与 LANG-73 收口

## 争点

LANG-73 已完成 104/128 单元迁移；剩余 24 个单元都含 Q1 签收的 callback/ffi 顶层函数。旧验收写“128 归零”，但 Q1 已签收“111 条 callback/ffi 定义留在 `.h.ct`（行为 host）”，且旧 `.h.ct` 归零措辞待迁移设计重写。DEV 需要决定：A 迁移暂不宣称收口，24 个单元留 `.h.ct` 待 M1/B6 或后续决策；B 现在方法化/搬走 24 个单元的顶层函数；C 宣告迁移完成并重写验收为“104 个类型单元迁移，24 个 callback/ffi 单元保留”。

## 判据（J-1…J-5）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 遵守 Q1：callback/ffi 顶层函数留 `.h.ct` | Q1 签收/卡面 |
| J-2 | 不扩大 SH-209/SH-195 范围、不改 C ABI | 范围核对 |
| J-3 | LANG-73 状态/验收与事实一致，不伪造“128 归零” | 卡面/census |
| J-4 | 可由 census/门禁机械核对 | census/g1 |
| J-5 | 后续 M1/B6 有明确交接 | 报告 |

- 证据按 E1–E5；最多 3 轮。
