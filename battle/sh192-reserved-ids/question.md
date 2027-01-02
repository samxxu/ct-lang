---
id: sh192-reserved-ids
head: bdf4a8db0
trigger: B-5
proposer: DEV
opposition: REV
judge: EDITOR
forbidden: selfhost/**, test/**, docs/**
---

# battle/sh192-reserved-ids — 生成 C 的 `__ct_*` 保留标识符是否及如何迁移

## 争点

SH-192 卡指出生成 C 仍含约 1,834 处 `__ct_*` 双下划线标识符（ISO C99 §7.1.3 保留给实现）；卡面方向是 `__ct_* → _ct_/ct_int_`。需要决定是否迁移、目标拼写、范围（所有种子/ABI/导出符号 vs 仅内部生成符号）、以及是否需要新的契约/版本决策。

- 方案 A：全量迁移，目标为 `ct_int_*`（或 `_ct_*`）；同步 source/emitter/seed/goldens/ABI/测试与决策引用。
- 方案 B：只迁移内部非 ABI/非导出生成名，保留少量 ABI 可见/既有决策指定的 `__ct_*` 并登记例外。
- 方案 C：本轮不改，登记为 P3 余项并说明理由。

## 背景与触发

- 触发：B-5（用户指令或 §7.2 的 B-1…B-5）。
- 当前 HEAD：`bdf4a8db0`。
- 相关 Issue/CR：[SH-192](../../issues/selfhost/sh192-codegen-hygiene-backlog.md)、[D-002](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-002.md)、[D-031](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-031.md)、[D-064](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-064.md)、[D-112](D-112.md)（前置声明 A，独立）。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 当前 `__ct_*` 的真实数量与分布（source/seed/.abi.h/导出符号/测试）可复现 | 用静态扫描/生成器对当前 HEAD 计量，区分内部与 ABI 可见 |
| J-2 | A/B 是否真正消除 C99 保留标识符、还剩哪些 `__` 名字 | 扫描 source/seed/头文件与生成符号；必要时对照 C99 §7.1.3 |
| J-3 | 迁移对 ABI、`.abi.h`、导出符号、既有决策 D-002/D-031/D-064 与用户代码兼容性的影响 | 检查 ABI_HASH/p39/expected.nm、D 记录、生成契约 |
| J-4 | 成本/窗口/owner 与是否需要新 accepted 决策；测试/seed/goldens 更新范围 | 给文件数/行数/门禁与迁移/回退成本；对照 SH-192 窗口与 D-112 先例 |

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
