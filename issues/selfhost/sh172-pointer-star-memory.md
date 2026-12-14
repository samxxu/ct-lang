# SH-172 · 指针星链 O(N²) 内存

| 项 | 值 |
| --- | --- |
| 模块 | semantics / types |
| 严重度 | **P2（DoS）** |
| 状态 | **open** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 窗口 | SEC 批 01-27～02-02（master-schedule §5.2） |
| 来源 | [稳健性审计](../../docs/reviews/2026-12-11-antigravity-robustness-audit-evaluation.md) R-5 |

## 现象

`int ***...*p` 每层构建/驻留中间类型字符串：

- N=10k：114MB；
- N=20k：354MB → OOM；
- 20KB 源码可耗尽 350MB 限制。

## 验收

- 指针层数有上限或增量构建；
- 20KB 输入不 OOM；
- 合法类型输出不变；
- 加规模基准。
