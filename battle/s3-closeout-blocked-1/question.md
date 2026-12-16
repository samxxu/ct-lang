---
id: s3-closeout-blocked-1
head: ede4ed3d1
trigger: B-5
proposer: REQ
opposition: REVIEW
judge: EDITOR
forbidden: selfhost/**, test/**, docs/**
---

# battle/s3-closeout-blocked-1 — v1-PH-8 S3 收口遇并发脏树：绕行收口，还是等待

## 争点

`v1-PH-8` S3 收口（`v1.8.0`：版本移动 + 种子重签 + annotated tag + GitHub Release）
的所有前置判据已核实通过（E8-1～E8-5、`check-all` 15 门全绿）。但工作树存在**一个不属于
本会话的未提交改动**：

```console
$ git status --porcelain
 M selfhost/ct-ast/build/CheckBoundary.h.ct        # mtime 19:25，静置 16 分钟未变
```

内容为 `impl CheckBoundaryNs` 块体的缩进（纯空白，`tr -d ' \t'` 后逐字节相同）。
**但该文件有 8 个 `impl CheckBoundaryNs` 块，只有 1 个被缩进**（其余 7 处 `pub static`
仍顶格）——改动**明显不完整**，强烈提示另一会话编辑中途停下。

两个方案：

- **A（绕行收口）**：`git stash` 暂存该改动，在干净 `ede4ed3d1` 上完成收口，
  收口后 `git stash pop` 恢复。理由：该改动为纯空白、语义等价，且不属本 phase 范围；
  收口不应被一个格式化遗留无限期阻塞。
- **B（等待）**：不碰它，等另一会话提交或撤回后再收口。理由：收口是不可逆发布动作
  （tag + Release 一旦推送无法撤回），不能建立在他人未声明的中间状态上；`git stash`
  在并发编辑下会与对方的后续写入冲突，风险高于收益。

分歧点：**一个纯空白、语义等价但「未完成」的第三方在途改动，能否被 stash 绕过以推进发布。**

## 背景与触发

- 触发：B-5（排期提醒要求「碰到确定不了的问题，就 battle 解决」）。
- 当前 HEAD：`ede4ed3d1`（远端一致）。
- 相关：[v1-PH-8 卡](../docs/phases/v1-PH-8/card.md) E8-6、AGENTS.md §8.3
  「收口三件套」、「GitHub CI 只作最后一道权威关」、D-092（谁提交谁推送）。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 该改动是否**语义等价**（纯空白） | `diff <(git show HEAD:f \| tr -d ' \t') <(tr -d ' \t' < f)` 为空 |
| J-2 | 该改动是否**完整/自洽** | 统计文件内同类块：`grep -c '^pub static'`（未缩进）vs `^    pub static`（已缩进） |
| J-3 | 该改动是否属 `v1-PH-8` 范围（收口可否夹带/绕过） | 对照 phase 卡 §0「范围/非目标」与 §4「不做什么」 |
| J-4 | 绕行（stash）在并发下的**实际风险** | 说明 stash pop 与对方后续写入的冲突条件；可否用不触碰工作树的方式达成同一目的 |
| J-5 | 收口动作的**可逆性** | tag/Release 推送后能否撤回；AGENTS §6.7 V-7「只有 phase tag，fix 不打 tag」；失败恢复路径 |

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | REQ |
| opposition | REVIEW |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, test/**, docs/** |

- 证据按 §7.7 E1–E5 提交；每轮至少新增 1 条 E1/E2（§7.11）。
- 最多 3 轮；三轮无结论按 §7.10 出 C 或 open-question。
- **本 battle 禁止修改 `selfhost/**`、`test/**`、`docs/**`**——它只裁定「如何收口」，
  不实施收口，也不修复那个在途改动。
- **单会话偏离**：本项目 `AGENTS.md` 0.3 登记 `deviation: single-session-workflow`；
  三席同源，不得据此宣称独立复核。
