---
id: lang65-audit-diff
head: f26b258de
trigger: B-5
proposer: DEV
opposition: REV
judge: EDITOR
forbidden: selfhost/**, test/**, docs/**
---

# battle/lang65-audit-diff — 同位置内容变更不得判为“新增 goto”

## 争点

LANG-65 把 4 处重载后缀拼装的 `"$"` 改成 `"__"`（`ExprSubscript`/`TraitSlot`/`EmitWriters`/`TBuilder`）。这 4 处恰好是 `if (source::TextNs::cat(...) != 0) goto fail;` 所在行。`source_audit.py --diff` 把**任何**出现在改动行上的 `goto` 判为“新增 goto”（H5），即使该 `goto` 在基线里同一行就存在。结果：纯字符串常量替换被 4 条 H5 红挡住，LANG-65 无法收口。

## 判据（J-1…J-5）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 同位置、同语句的 `goto` 不因内容变更被计为新增 | diff 模式复跑 |
| J-2 | 真正新增的 `goto` 仍被拦住 | 负例 |
| J-3 | 门禁变更带负例（8.3） | fixture |
| J-4 | 不修改全树 ratchet 的计数口径（只改 diff 模式） | 代码范围 |
| J-5 | 可在单任务内收口 | 提交范围 |

- 证据按 E1–E5；最多 3 轮。
