# TEST-34 · TSan 与线程契约负例扩展

| 项 | 值 |
| --- | --- |
| 模块 | testing（并发/线程） |
| 定性 | 测试覆盖缺口：TSan 覆盖有限 |
| 严重度 | P2 |
| 锚点 | `v1.7.0`，2026-12-11 |
| 状态 | **open** |
| 窗口 | **12-17～12-19（test-only 并行线，2026-12-16 USER 批准提前；原 backlog 与 02-03～05 并行排法作废）** |
| 来源 | [Antigravity 处置](../../docs/reviews/2026-12-11-antigravity-disposition.md) |

## 1 目标

- 增加 TSan 夹具；
- 覆盖 `atomic`/线程入口/context；
- 增加非原子 RC 跨线程误用负例；
- 验证线程契约文档。

## 2 验收

- TSan 夹具至少覆盖：
  - atomic 计数；
  - 函数指针 + context；
  - 共享句柄误用；
- 负例可复现；
- 不把线程运行时引入语言；
- 不改变 C ABI。
