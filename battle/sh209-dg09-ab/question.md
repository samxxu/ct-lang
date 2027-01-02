---
id: sh209-dg09-ab
head: a7de49842
trigger: B-5
proposer: DEV
opposition: REV
judge: EDITOR
forbidden: selfhost/**, test/**, docs/**
---

# battle/sh209-dg09-ab — (a) 清零必然使 (b) +1：D-117 两判据在 ParseUnit 上互斥

## 争点

[D-117](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-117.md) 同时规定：(a) 值形态按定义清零（目标 0），且 (b) 单例存储
**只降不增**（ratchet，上涨即视为重开条件 #1）。DG-09 第七片（`grammar/ParseUnit.h.ct` 4 条 (a)）实测两者互斥：

- 4 个 (a) 全局（`g_pe_inited`/`g_ct_ncname`/`g_ct_cname_buf`/`g_ct_cname_len`）的读者/写者全部位于 `pub struct PuCfg` 定义之前；
  把这些状态收进 `PuCfg` 就必然新增一个 `static struct PuCfg g_pucfg;` 值定义——按 D-117 §裁定 `struct X y` = **(b)**，
  于是 `b_mutable_defs` 从 130 → 131。
- 若把 `PuCfg` 定义挪到读者之前，旧 seed 报 `incomplete definition`（15 errors）；前向声明 + 后置 body 的 `g_diag` 形态在新编译器成立、
  在旧 seed 不成立。唯一不新增 (b) 的绕法是新增承载 record（新类型），而片内硬约束禁止新增类型。

- 方案 A：接受 (a)→(b) 收敛必然 +1（实例化后状态由记录承载，记录本身属 (b)），把该收敛写成 D-117 口径，
  (b) 基线随片前/片后同值记录（130→131 记作口径内的定向 +1），register 同步。
- 方案 B：放行新增承载 record 类型（`struct CtCNameScan` 等），(a) 清零且 (b) 仅 +1（同 A 的 +1），代价是新类型 + type-cap 新增 pin。
- 方案 C：本片暂缓，(a)↔seed 自举写成卡面阻塞项并补进 D-117 重开条件，先做别的片。

## 背景与触发

- 触发：B-5（用户指令或 §7.2 的 B-1…B-5）。
- 当前 HEAD：`a7de49842`。
- 相关 Issue/CR：[SH-209](../../issues/selfhost/sh209-arch-hygiene-backlog.md)、[D-117](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-117.md)、
  battle `sh209-dg09-scope`、[D-116](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-116.md)。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 「(a) 清零必然使 (b) +1」是否可复现、是否为普遍规律（非 ParseUnit 特例） | 用 `tools/check-dg09-scope.py` 对半成品树跑 `--class a/--class b`，并按前五片轨迹核对 (a)↓ 与 (b) 变化 |
| J-2 | D-117 是否本就允许该收敛；"只降不增"的立法目的与"重开条件 #1"的正确读法 | 引 D-117 原文（§裁定/§重开条件）与 battle `sh209-dg09-scope` §1.5「实例 + get() 句柄是 (b) 合法形态」 |
| J-3 | A/B/C 的可行性与代价（seed 重签、type-cap、新类型、后续 Intern/Mem2Writes 是否同阻） | 实测旧 seed 的 `incomplete definition`；评估 Intern.h.ct 是否撞同一堵墙 |
| J-4 | 选哪条、如何修订 D-117（口径或重开条件）、登记与验收方式 | 给出 D-117 修订措辞方向与 owner/窗口；重开条件是否需要改写 |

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
