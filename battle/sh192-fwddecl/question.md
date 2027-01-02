---
id: sh192-fwddecl
head: e6be5fb23
trigger: B-5
proposer: DEV
opposition: REV
judge: EDITOR
forbidden: selfhost/**, test/**, docs/**
---

# battle/sh192-fwddecl — 生成 C 的前置声明膨胀：按单元裁剪 vs 共享 ct_fwd.h

## 争点

SH-192 卡指出：生成 C 中 248 个文件约 3.40 MB（38.1%）/ 133,770 行（50.0%）是重复的 `struct Foo;` 前置声明（每单元约 550 行），拖慢 install 构建并撑大仓体；卡面修复方向是「按单元引用裁剪，或集中共享 `ct_fwd.h`」，验收目标「前置声明 < 10% 总行数」。需要决定优先走哪条路线，或本轮不实施/登记。

- 方案 A（按单元引用裁剪）：发射器按每个单元的 include/引用裁剪它真正需要的前置声明，保持每个生成文件自足。
- 方案 B（共享 `ct_fwd.h`）：把公共前置声明集中到一个生成头，由各单元 include，减少重复文本。
- 方案 C（不实施/登记）：本轮不改发射器，保持现状并将风险/目标留给后续窗口。

## 背景与触发

- 触发：B-5（用户指令或 §7.2 的 B-1…B-5）。
- 当前 HEAD：`e6be5fb23`。
- 相关 Issue/CR：[SH-192](../../issues/selfhost/sh192-codegen-hygiene-backlog.md)、[D-098](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-098.md)、[D-111](D-111.md)（相关但不同 VLA 决策）。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 当前重复前置声明的真实规模与产生位置（文件/行/字节/占比）可复现 | 用生成器/静态计数对当前 seed 或 `--emit-c` 树计量；给出命令与基线 |
| J-2 | A 与 B 是否能保持生成单元自足且不破坏 include 顺序/类型可见性/自举 | 检查 emitter/生成头/seed 构建与 C 编译；对照 A/B 的影响面 |
| J-3 | A 或 B 能否达到「前置声明 < 10% 总行数」目标，成本/收益如何 | 估算需要改的发射点/文件/seed/golden，给出目标量化与回归门禁 |
| J-4 | 是否需要新 accepted 决策/ADR，owner 与窗口如何定 | 核对 D-055（ABI header 的前置声明）与 D-098/排期；给出执行/登记建议 |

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
