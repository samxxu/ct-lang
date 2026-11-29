---
id: readme-tagline-1
head: 5d32431b
trigger: B-5
proposer: REQ
opposition: REVIEW
judge: EDITOR
forbidden: README.md, README.en.md, docs/**, selfhost/**, test/**
---

# battle: README 一句话口号

- 日期：2026-11-30
- 状态：**open（battle 立题；待主张/反证/裁判）**
- 关联：[README](../../README.md)、[README 重新评审](../../docs/reviews/2026-11-30-readme-review.md)、[DOC-101](../../issues/docs/doc-101-readme-first-impression.md)

## 争点

README 标题已经是 `# Ct — C with Traits 编译器`。现在要为标题下一行选一句**一句话口号**；
它只负责吸引读者，不承担完整定义；完整定义放 §1，兼容性/不超集/非内存安全放 §1.2 或 §8。

## 候选

| # | 口号 | 备注 |
| --- | --- | --- |
| A | `Modern C, still C.` | 原方案；短、对仗；有 “Modern C” 歧义与 “still C” 被读成 C 超集的风险 |
| B | `A modern way to write C.` | 用户偏好；自然、无 “better” 比较；可能偏泛，缺少 trait/Ct 信息 |
| C | `Modern abstractions, plain C.` | 最精确；不如 A/B 有节奏 |
| D | 不放口号，只保留标题 + 定义段 | 最保守；少一个记忆点 |

## 硬约束

- 不暗示 C 超集、C 源码全兼容或内存安全；
- 不写 “better C” 一类主观比较；
- 英文口号要能同时服务中文 README（中文正文解释，不强行逐字翻译）；
- 一句内可读；可与下一行定义配合，不要求口号本身讲完所有卖点；
- 必须保留 C ABI、普通 C 生成物、渐进接入的定位，不能让读者以为是新的 C 标准。

## 逐条判据（J-1…J-5）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 口号单独出现或与下一行定义成对出现时，都不暗示 C 超集、C 源码全兼容或内存安全，也不让人误以为是新的 C 标准 | 逐条读候选；对照 `README.md:9`、`README.md:242` 的“不超集”口径 |
| J-2 | 不写主观比较（`better` / “比 C 更好”），不把 Ct 定位成替代 C | 词面检查 + 语义检查；见 `claim.md` C-2 与 `counter.md` H-2 |
| J-3 | 标题下这一行只做钩子，不抢定义句的活；下一行仍能写清“trait / 普通 C / C ABI / 渐进接入” | 用最终两行文案做可读性检查；见 `claim.md` C-4、`counter.md` CB-2 |
| J-4 | 中文 README 能自然解释，不产生“写法/风格指南”漂移；英文与中文语义顺序一致 | 中英两行对照；直译检查 |
| J-5 | 记忆点/节奏可复述，且代价（行数、门禁、回退）可接受 | 词数/音节/停顿量 + `check-docs` 基线；见双方 E1/E4 |

## 待判

1. B 是否优于 A/C/D，适合作为标题下的第一行口号？
2. 如果 B 胜出，下一行定义应如何写，避免它显得空泛？
3. 如果不选 B，A/C/D 哪个更合适？
