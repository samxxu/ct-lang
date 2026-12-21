---
id: lang64-line-default
head: cca47608c
trigger: B-5
proposer: DEV
opposition: REQ
judge: EDITOR
forbidden: selfhost/**, test/**, docs/**
---

# battle/lang64-line-default — `#line` 函数锚点是否进入默认输出

## 争点

LANG-64 要求生成 C 能把调试器与 cc 诊断映射回 `.ct`。实测在函数定义前插一条 `#line <源行>` 可把漂移归零（`twice`→1、`main`→7），但会改变每一份生成 C 的文本：全语料 manifest、i2/range 归一化、codegen goldens 全部失效，且**lang53 S2 的单文件行数上限（≤170）被打破（实测 938 行）**。DEV 需要决定：A 锚点只在 `--line` 显式开启时发射（默认不变）；B 锚点进默认输出并一次性重 pin 全部基线与 lang53 阈值；C 不实现 LANG-64，仅保留红证待后。

## 判据（J-1…J-5）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 满足 LANG-64 目标（p95 漂移 0）且不改运行语义 | 夹具 + check-all |
| J-2 | 不无故破坏既有逐字节基线与体积阈值 | 复跑 |
| J-3 | 默认输出对既有用户代码保持稳定 | 文档/基线 |
| J-4 | 可在单一任务内收口，不夹带其它语义变更 | 提交范围 |
| J-5 | 与 D-098/BOOT-C B3 的口径一致 | 卡片对照 |

- 证据按 E1–E5；最多 3 轮。
