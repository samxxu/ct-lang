# 包生态边界（2026-12-08）

> 目的：把「语言能力」与「包生态」分开，避免把 JSON/std/io/fs/线程实现排进 Ct 语言仓库。

| 事项 | 归属 | Ct 语言仓库是否排期 |
| --- | --- | --- |
| JSON 存储 A/B、parse/emit、JSON API | JSON 包（Jason 组） | **否**；只提供语言前置 |
| std io/fs/os/process、Deque/Set、time | 标准库/包生态 | **否** |
| 多线程 API、线程池、mutex、channel | 线程包 | **否**；语言只提供 THREAD-1 基础支撑 |
| 自定义类型 foreach 迭代协议 | 语言能力 | 仅当确认为语言缺口时立 REQ |
| LSP / formatter / playground | 工具生态 | 暂不排；待工具链稳定 |
| 生成 C 品位项/软门禁 | Ct 语言仓库（CQ-1） | **是** |

## 规则

- 包生态工作由对应包仓库立项、验收、发版；
- Ct 仓库只记录交接与语言前置缺口；
- 不把包 API/存储方案写进 `v1-PH-*`；
- 语言侧若发现真实缺口，另立 issue，不借生态工作扩语言范围。
