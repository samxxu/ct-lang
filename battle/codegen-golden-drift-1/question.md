---
id: codegen-golden-drift-1
head: da2a598ed
trigger: B-5
proposer: REQ
opposition: REVIEW
judge: EDITOR
forbidden: selfhost/**, test/**, docs/**
---

# battle/codegen-golden-drift-1 — codegen golden 陈旧：重生成即时对齐，还是先立发射形态语义裁定

## 争点

`test/goldens/codegen/{greeter,match_adt}.c` 与当前实测产物相差 **1187 行**（golden 227 行
vs 实测 1414 行），差异集中在**内建层（`ct_Str_*` / `ct_String_*` / `ct_str_*`）的发射形态**：
golden 把这些声明与实现直接内联进单文件产物，实测产物将其移后，并多了 `ct_str_len` 等
helper 的定义。`check-codegen-quality.sh` 的 golden 比对处于 `--soft` 模式，因此
`check-all` 全绿的同时，这两份 golden **已两个月无人看 diff**。

两个方案：

- **A（即时对齐）**：按 TEST-30 §1 第 7 条「人工看 diff」后立即
  `--update-goldens` 重生成两份 golden，把当前发射形态钉为基线。理由：G1–G4 已全 PASS，
  产物编译、运行、确定性、符号数（7 ≤ 58）都对；golden 的职责是「防未审的回退」，
  持续陈旧等于该职责失效（SH-193「接到空处的检查器只会报告空」同型）。
- **B（先定语义）**：暂不重生成。先由 REV/REQ 裁定「内建层由内联改为外置」是否为
  **预期**发射形态；若不是，重生成会把一个缺陷钉成基线；若先把 golden 改硬，则更糟。
  理由：变更不是某一次显式设计决策，而是 27 个 S6-01 去前缀提交的**副作用**，
  没有 ADR/decision 记录说过「内建层应当外置」。

分歧点：**在发射形态语义未经裁定前，golden 能否先与实测对齐。**

## 背景与触发

- 触发：B-5（用户指令：排期提醒要求「碰到确定不了的问题，就 battle 解决」）。
- 当前 HEAD：`da2a598ed`。
- 相关 Issue：[TEST-30](../issues/testing/test30-codegen-quality-gates.md)
  （§复核记录 + §复核补充）。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 当前产物是否为**可用**产物（语法/运行/确定性/符号面） | `cc -std=c11 <out> -o app && ./app` 输出正确；`check-codegen-quality` G1-T1/G1-T2/G2/G3 全 PASS |
| J-2 | 差异是否**可归因于明确的代码变更**，而非编译器随机性 | `git log` 定位到 S6-01 去前缀批（`b7f2ff49a` 等）触及 `emit/EmitterCore.h.ct`；同编译器两次运行逐字节一致（G3 PASS） |
| J-3 | 内建层内联 → 外置是否**有**设计记录（decision/ADR/phase 卡判据） | `grep -rn` 于 `docs/decisions/`、`docs/phases/`、`docs/design/` 检索「内建层」「外置」「内联」相关判据，有则列出处，无则写明「无」 |
| J-4 | 若选 A，重生成是否**只**动两份 golden、不夹带其他语义 | `--update-goldens` 后 `git status` 路径集合 ⊆ `test/goldens/codegen/` |
| J-5 | 若选 B，「未裁定期」的 golden 不得继续以软失败形态静默 | 给出把该比对置为**可见失败**（不以 `--soft` 吞掉）的最小改法，或说明为何不可行 |

> 缺逐条判据即不立案（§7.1）；占位符未替换时 `battle.sh check` 会拒绝。

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | REQ |
| opposition | REVIEW |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, test/**, docs/** |

- 证据按 §7.7 E1–E5 提交；每轮至少新增 1 条 E1/E2（§7.11）。
- 最多 3 轮；三轮无结论按 §7.10 出 C 或 open-question。
- **单会话偏离**：本项目 `deviation: single-session-workflow`，三席由同一会话按席位分别落笔，
  并须在 verdict 中显式声明「三席同源，非独立三方」，不得据此宣称独立性成立（H-1/H-2）。
