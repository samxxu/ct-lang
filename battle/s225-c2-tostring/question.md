---
id: s225-c2-tostring
head: 0de2cf677
trigger: B-5
proposer: DEV
opposition: REQ
judge: EDITOR
forbidden: selfhost/**, test/**, docs/**
---

# battle/s225-c2-tostring — C2 的 `String::to_string` 是恒等还是深拷贝

## 争点

SH-225 卡 C2 写「删 `String::to_string()`（恒等）」。但当前实现 `String::to_string()` 是**深拷贝**（`ct_str_alloc(self->ptr, self->len)`），不是恒等；p81_box 等夹具依赖深拷贝语义（`to_string` 后 refs/tag_refs 期望值），直接改成 `copy()` 会变成共享引用并破坏期望。DEV 需要决定：C2 是否仍要求删除？若删除，深拷贝调用点如何迁移（如绑定临时 `s.as_str().to_string()`，但会受 LANG-45 aggregate initializer 限制）？还是 C2 的“恒等”前提有误、需要修订卡片？

## 背景与触发

- 触发：B-5（用户要求遇阻塞即 battle；SH-225 C2 迁移与语义冲突）。
- 当前 HEAD：`0de2cf677`。
- 相关：D-59、SH-225 卡、`lib/core/String.h.ct`、`test/ast/p81_box/record.ct`、`test/ast/lang45_agginit_call.sh`。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 明确 `String::to_string()` 当前语义（深拷贝/共享）与 C2 文本是否一致 | 源码/夹具证据 |
| J-2 | 不破坏现有 C2 调用点的所有权/引用计数语义；迁移方案有正负例 | p81_box、lang45、lang22、p80_methods 等 |
| J-3 | 不违背 LANG-45 aggregate initializer 限制；若迁移需临时绑定，给出可接受写法 | 编译/测试 |
| J-4 | C2 的最终处置与 SH-225 验收口径可被 REV 机械核对 | 报告/卡面更新 |

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | DEV |
| opposition | REQ |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, test/**, docs/** |

- 证据按 §7.7 E1–E5 提交；每轮至少新增 1 条 E1/E2（§7.11）。
- 最多 3 轮；三轮无结论按 §7.10 出 C 或 open-question。
