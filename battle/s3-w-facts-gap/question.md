---
id: s3-w-facts-gap
head: 4864762ef
trigger: B-5
proposer: DEV
opposition: REQ
judge: EDITOR
forbidden: selfhost/**, test/**, docs/**
---

# battle/s3-w-facts-gap — S3 W 规则所需的节点事实缺口如何处置

## 争点

S3 W1（ADT tag + switch/if）、W3（手写错误码）、W5（手写下标循环）、W6（手写判空链）需要条件/循环/`switch` 判别式等节点事实；当前 `ct-audit/v1` 的 selected `nodes` 只稳定给出 `kind`/span，`fields` 尚未携带这些判别事实。DEV 提议以 **schema additive** 的方式扩事实（或扩展 S1 facts 导出），使 S3 规则继续读 facts、不用正则替代 AST；REQ 需要决定是否允许在 S3 前做这个事实补丁，还是缩小 S3 范围/延后。W2/W4 等可由现有字段先行。

## 背景与触发

- 触发：B-5（用户要求遇阻塞转下一项；S2 H 规则已交付但 S3 因事实缺口无法完整实施）。
- 当前 HEAD：`4864762ef`。
- 相关：D-069（编译器事实、规则在外部）、D-070（selected nodes/fields）、D-074（rules read JSON）、`battle/s1-facts-scope`（S1 字段对象不缩小）。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 不违反 D-070 §5：规则不写进编译器，不用源码正则替代 AST facts | 规则/harness 代码 + review 报告 |
| J-2 | S1 `ct-audit/v1` 既有字段/语义不被破坏；新增字段走 additive/schema minor | sh test/audit/ct_audit_all.sh + schema diff |
| J-3 | 若允许补 facts，S3 至少能把 W1/W3/W5/W6 的判别条件落到 facts 字段，并有正/负例 | S3 规则夹具与 selftest |
| J-4 | 若不允许补 facts，S3 明确缩小范围并记录剩余 W 规则的阻塞/重排，不得假装完成 | 报告/排期边界记录 |

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | DEV |
| opposition | REQ |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, test/**, docs/** |

- 证据按 §7.7 E1–E5 提交；每轮至少新增 1 条 E1/E2（§7.11）。
- 最多 3 轮；三轮无结论按 §7.10 出 C 或 open-question。
