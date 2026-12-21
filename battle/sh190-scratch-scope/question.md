---
id: sh190-scratch-scope
head: 598297d20
trigger: B-5
proposer: DEV
opposition: ARCH
judge: EDITOR
forbidden: selfhost/**, test/**, docs/**
---

# battle/sh190-scratch-scope — scratch 无界增长的改造范围

## 争点

自举 emit 峰值 **1.72 GB**（红证门槛 512 MB）。诊断证据：

- `scratch_alloc` 在一轮自举中分配 **1,729,375** 次，其中 **4 KiB 桶 1,338,000 次**、256 B 桶 335,336 次；
- 返回地址归因到 `AmalgamWriterMergeOps::merge_source_to`（`AmalgamWriter.h.ct:1254/1255` 的 `prog_alloc(4096)` + `prog_alloc(1024)`）；
- 把这两处改成栈数组后峰值为 1753 MB（基线 1881 MB），**单点修补无效**。

两种改造范围：
- **A（调用点改栈/精确分配）**：逐处替换 `prog_alloc(4096/1024/256)`；
- **B（scratch 阶段检查点）**：给 scratch 池加 mark/reset，在 emit 各阶段之间回收，并配合少量热点改栈。

## 判据（J-1…J-5）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 峰值 ≤ 512 MB | `sh190_emit_rss.sh` |
| J-2 | 自举与 check-seed 仍绿 | `check-seed.sh` |
| J-3 | 生成 C 逐字节不变 | `check-all` / corpus |
| J-4 | 不引入 use-after-reset 风险 | 评审 + 夹具 |
| J-5 | 可在 1 个任务内收口 | 提交范围 |

- 证据按 E1–E5；最多 3 轮。
