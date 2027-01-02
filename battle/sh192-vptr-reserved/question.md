---
id: sh192-vptr-reserved
head: ac60af198
trigger: B-5
proposer: DEV
opposition: REV
judge: EDITOR
forbidden: selfhost/**, test/**, docs/**
---

# battle/sh192-vptr-reserved — 181 个 `__*_vptr` 保留标识符是否迁移

## 争点

D-113 与 battle `sh192-reserved-ids` 查明：当前生成 C 中以 `__ct_` 开头的 C 标识符为 0，但仍有
181 个 `__<unit>_<trait>ops_vptr` 成员名、7,495 次出现（C99 §7.1.3 下 `__` 保留），以及
`__attribute__` 等。需要决定是否把 vptr 命名族迁到非保留拼写，或登记/推迟。

- 方案 A：把 `__*_vptr` 全量改名（例如 `ct_vptr_*` 或 `ct_*_vptr`），同步发射器/源/seed/测试/goldens/调试符号；不改 ABI/导出面（D-055 禁止 vtable 符号进 .abi.h）。
- 方案 B：保留当前 vptr 名，按当前 GCC/Clang 平台与 P3 登记，不投入大规模改名。
- 方案 C：只改新生成/部分路径，或拆到未来 portability 决策。

## 背景与触发

- 触发：B-5（用户指令或 §7.2 的 B-1…B-5）。
- 当前 HEAD：`ac60af198`。
- 相关 Issue/CR：[D-113](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-113.md)、[SH-192](../../issues/selfhost/sh192-codegen-hygiene-backlog.md)、[D-055](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-055.md)、[D-064](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-064.md)、battle `sh192-reserved-ids`。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 181 个 `__*_vptr`/7,495 次的真实分布、是否 ABI/导出、与 C99 保留冲突可复现 | 扫描当前 seed/source/生成物与 .abi.h；区分 vtable 内部成员与其他 `__` 名字 |
| J-2 | 全量改名的目标拼写、发射器/源/seed/调试符号/测试一致性是否可行；是否改 ABI/契约 | 检查 EmitWriters/DeclWriter/ABI/D-055/已 accepted 决策；给出目标名与影响面 |
| J-3 | 成本/回归面（seed 两段自举、p88/census/goldens/测试）与收益（消除多少保留名、剩余多少） | 量化 7,495/181 及改动文件/测试；核对 B/C 的残余 |
| J-4 | 是否需新 accepted D、owner/窗口；与 VLA/attribute/non-GNU 的决定如何不混杂 | 对照 D-111/D-112/D-113/D-114、SH-192 窗口与优先级；给登记/重开条件 |

> 缺逐条判据即不立案（§7.1）；占位符未替换时 `battle.sh check` 会拒绝。

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | DEV |
| opposition | REV |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, test/**, docs/** |

- 证据按 §7.7 E1–E5 提交；每轮至少新增 1 条 E1/E2（§7.11）。
- 最多 3 轮；三轮无结论按 §7.10 出 C 或 open-question。
