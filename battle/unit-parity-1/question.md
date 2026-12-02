---
id: unit-parity-1
head: 71a47656
trigger: 用户指令 2026-12-02
proposer: REQ
opposition: REVIEW
judge: EDITOR
forbidden: selfhost/**, test/**
---

# battle/unit-parity-1 — 单元边界是否允许让语言能力退化

## 争点

同一语言能力是否必须跨单元等价：

- **A（REQ）**：不允许退化。单单元可表达的形态（按值递归节点、异构 ADT 含 owning payload、容器嵌套实例、导出给其他单元使用），跨单元必须同样可表达；做不到即缺陷，不得以「已知限制」「arena 绕法」「不透明句柄」声明为等价能力。
- **B（REVIEW）**：句柄 / 不透明布局是合法设计选择；值语义跨单元本不必承诺，应写成文档化的能力边界，而不是硬需求。

两者都承认当前跨单元确有失败；争的是**这是缺陷还是可接受的设计边界**，以及若定为缺陷，五个子辩题如何裁定。

## 五个辩题

| ID | 辩题 | A（REQ） | B（REVIEW） |
| --- | --- | --- | --- |
| B-1 | 单单元 / 跨单元能力一致性是否应作为硬需求 | 是，不一致即缺陷 | 否，句柄语义就是设计选择 |
| B-2 | 不透明句柄能否作为长期等价方案 | 不能；无端到端跨单元证据不得算解 | 可以，`Vec` / `Map` 已是句柄 |
| B-3 | 「生成 C 逐字节不变」是否可以放弃 | 可以，为正确性让路 | 不可以，seed 自举可复现依赖它 |
| B-4 | LANG-28「维持 A（arena + 索引）」是否重议 | 应重议；B1/B3 已 `verified`，原阻塞已失效 | 不必；A 是存储决定，与本次缺陷无关 |
| B-5 | 导出 ABI 方向：同 tag 同尺寸 vs 私有布局一律不透明句柄 | 私有布局不透明句柄（或同 tag 同尺寸） | 产品决定，先列后果再裁 |

> 本场只准备材料。`verdict.md` 由 EDITOR 以裁判身份填写；主张方不给最终结论，也不替实现方选择 B-5。

## 背景与触发

- 触发：用户 2026-12-02 拍板「单单元能做的事，跨单元做不了，这就是有问题的，不应该存在这种限制」，并要求组织对抗评审。
- 当前 HEAD：`71a47656`。
- 相关：[评审报告](../../docs/reviews/2026-12-02-generic-tree-support-review.md)、[REQ-UNITPARITY-1](../../docs/planning/requirements-pool.md)、[LANG-51](../../issues/lang/lang-51-exported-header-generic-layout.md)、[LANG-50](../../issues/lang/lang-50-exported-header-incomplete-instance-diagnostic.md)、[LANG-28](../../issues/lang/lang-28-json-tree-b.md)、[LANG-29](../../issues/lang/lang-29-adt-match-complete.md)。

## 逐条判据（J-1…J-10）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | B-1 表面一致：同一源码的单单元组织与多单元组织，`ct check` 退出码是否一致 | 两套夹具各跑一次，比较退出码 |
| J-2 | B-1 行为一致：两套组织的 stdout / 退出码 / ASan 报告是否逐项相同 | 运行并 `diff`，ASan 零报告 |
| J-3 | B-2 证据：句柄方案是否已有端到端跨单元证据（导出、容器元素、嵌套、owning payload） | 逐形态列出通过的夹具或实测命令 |
| J-4 | B-2 语义：句柄方案与值语义的可观察差异是否被明确列为语义差异，而非宣称等价 | 文档 / 规范 / 卡面逐条对照 |
| J-5 | B-3 代价：放弃逐字节不变对 seed 自举与可复现性的影响，是否有量化证据与回滚路径 | `check-seed` 两轮 + golden 差异清单 |
| J-6 | B-3 替代：保留逐字节不变时，跨单元实例布局修复是否被迫依赖外部后处理 | 给出命令 / 夹具，确认是否可在 `ct` 内完成 |
| J-7 | B-4 前提：LANG-28 维持 A 的结论是否建立在 B1/B3 未实现上；B1/B3 已 `verified` 后是否需复跑判据 1/2 | 卡面状态 + 复跑命令 |
| J-8 | B-4 能力：arena + 索引方案能否满足 REQ-UNITPARITY-1 的跨单元判据（端到端） | A1–A6 夹具在 A 方案下的结果 |
| J-9 | B-5 后果：两个 ABI 方向的布局可见性、ABI 哈希、破坏面、消费方成本、C 宿主互操作各自后果 | 两列对照表 + 可执行探针 |
| J-10 | B-5 授权：ABI 方向是否可默认由实现方自选；裁定权、撤销条件是否写明 | 卡面 / roadmap / ADR 的授权链 |

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | REQ |
| opposition | REVIEW |
| judge | EDITOR |
| 禁止触碰 | `selfhost/**`、`test/**` |

- 证据按 E1–E5 提交；每轮至少新增 1 条 E1/E2。
- 最多 3 轮；三轮无结论按 §7.10 出 C 或 open-question。
- 只写 `battle/unit-parity-1/`；不改源码、测试、卡与规范。
