---
id: sh192-vla-policy
head: 83f4cd57d
trigger: B-5
proposer: DEV
opposition: REV
judge: EDITOR
forbidden: selfhost/**, test/**, docs/**
---

# battle/sh192-vla-policy — SH-192 的 `ct_str_emit` VLA 是否应改为栈+malloc 回退（与 D-030/D-036 零堆决定冲突）

## 争点

SH-192 卡（pass-3 审计）把 `lib/core/Str.shim.h` 的 `ct_str_emit`（`char view[n + 1]`，n < 32768）列为待改：方向是 1 KiB 栈 + `malloc` 回退，避免 C99 VLA；但 D-030/D-036（accepted）明确以「零堆分配 / 栈上 C99 VLA」为设计判据，current `docs/language-spec.en.md` 仍记载 stack VLA。需要判定哪一方优先、以及是否允许以 heap fallback 改变运行时零分配契约。

- 方案 A（DEV/主张）：按 SH-192 卡改 stack(1KiB)+malloc fallback；同步约定、D-030/D-036 的修订/勘误与 specs/goldens。
- 方案 B（REV/反对）：D-030/D-036 仍是有效契约，维持零堆 VLA；SH-192 的 VLA 改成不实施项或需新决策，不在本轮强行改。
- 方案 C（备选）：不引入 heap，固定栈缓冲 + 长串 raw 回退（会改变 1KiB..32KiB 格式串语义）；或其它无堆方案。

## 背景与触发

- 触发：B-5（用户指令或 §7.2 的 B-1…B-5）。
- 当前 HEAD：`83f4cd57d`。
- 相关 Issue/CR：[SH-192](../../issues/selfhost/sh192-codegen-hygiene-backlog.md)、D-030、D-036、SH-155 OOM 决定；`lib/core/Str.shim.h`。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | D-030/D-036 的「零堆分配 / 栈上 C99 VLA」是否仍是有效硬契约 | 引 D-030/D-036 原文、以及是否有后继决策/豁免；检查 git 历史 |
| J-2 | SH-192 的 VLA 条目/验收是否构成修改旧契约的授权 | 引 SH-192 卡与排期；区分「待改建议」与「决策」 |
| J-3 | 若采 A，heap fallback 的失败行为、契约与测试是否能闭合 | 检查 SH-155/运行时 OOM 协议、相关 `lang30/lang33/lang35` 断言与 golden |
| J-4 | 若不采 A，VLA 对非 GNU/小栈目标的可移植性风险如何登记/关闭 | 检查 CI/编译器开关、目标路径与残余登记 |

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
