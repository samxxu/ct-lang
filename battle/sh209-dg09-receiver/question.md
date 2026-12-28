---
id: sh209-dg09-receiver
head: febff7b2a
trigger: B-5
proposer: DEV
opposition: REV
judge: EDITOR
forbidden: selfhost/**, test/**, docs/**
---

# battle/sh209-dg09-receiver — 实例方法在实参位置的多余接收者（DG-09 ScratchNs 卡点）

## 争点

DG-09 第二片把 `source/Sh.h.ct` 的 `ScratchNs`（`static Vec<char *> g_scratch`）迁移为 `impl Scratch` 实例方法后，
当方法调用出现在**实参/返回值位置**时，emitter 生成的静态原型是单参 `int ct_source_Scratch_x(int)`（接收者不进签名），
调用点却展开为 `ct_source_Scratch_x(_ct_tmpN, ...)`（带接收者），实测报 `too many arguments to function call`。
需要判定这是 ctc 的实例接收者发射缺陷（另开 issue 修 emitter），还是本片改用 `static` + 显式 `struct Scratch *self` 首参可接受，
或撤回第二片另选候选。

- 方案 A：修 emitter 实例接收者原型路径（把接收者纳入原型或调用点统一形态），DG-09 等修复后继续。
- 方案 B：本片把 `Scratch` 方法写成 `static` + 显式 `self` 首参（与 `StrPool`/`OwnText` 同形），重写调用点。
- 方案 C：撤回第二片，记入 DG-09 余项，另选更小候选。

## 背景与触发

- 触发：B-5（用户指令或 §7.2 的 B-1…B-5）。
- 当前 HEAD：`febff7b2a`。
- 相关 Issue/CR：[SH-209](../../issues/selfhost/sh209-arch-hygiene-backlog.md)、battle `sh192-fwddecl`/D-112 先例、DG-09 首切片 `a3c87b5ac`。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 缺陷可复现且边界可测：哪些调用形态（实参/返回/条件/静态体内部）生成带接收者的调用而原型无接收者 | 最小 .ct 夹具 + `--emit-c` 对照；覆盖 16 个调用点单元 |
| J-2 | 该行为是已文档化的契约还是缺陷；与 D-11/D-064/语言规范实例方法规则是否一致 | 引规范/决策/现有夹具（`p64_const_vtable`、`cond_receiver_check` 等） |
| J-3 | 方案 A/B/C 的可行性、影响面（seed 重签、调用点数量、ABI/产物集）与风险 | 量化原型/调用点改动、两段自举、p88/census/charstr，比较方案 |
| J-4 | 授权与顺序：谁修（ctc owner/DEV）、是否需要新 issue 或 battle、DG-09 第二片如何继续 | 对照 D-112 路线型判决先例、窗口与 owner；给执行/登记建议 |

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
