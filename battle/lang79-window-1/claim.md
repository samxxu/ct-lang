# battle/lang79-window-1 主张席（REQ）— 采 A：Wave 0 插 M3 前

## E1（命令 + 原始输出）

```console
$ grep -n 'M3 `Lstmt.body`\|旗舰' docs/decisions/D-104.md
41:M2 `Lblock.term` → M3 `Lstmt.body`（旗舰：248 B → 136 B，侧池化 96 B，−45~61%）
$ grep -n 'M3 / LANG-77' docs/planning/master-schedule.md
112:| **02-20～03-16** | **M3 / LANG-77**：显式 `unsafe` 边界实施（LANG-71 设计落地；D-77 顺延）…
```

M3 窗内承担 D-104 阶梯旗舰收缩：Lstmt.body 载荷 ADT + 消费者按指针 `match (&row->body)` 改写（LIR 84 分配点 + 下游消费面）。若 Wave 0 在 M3 后，这批新写 match 全部以旧啰嗦语法落地，Wave 0 的 E3a `.Variant` 简写 / A3 臂类型统一落地时须对 M3 新增代码**二次迁移**。

## E2（file:line，含不利于己方）

- `docs/decisions/D-104.md:40`：**不利于己方**——"现编译器已支持"（`StmtMatch.type.ct:1957` is_ptr + `EmitWriters.h.ct:7609` 发射），M3 收缩**不被 Wave 0 硬阻塞**，A 的论点是"一次成型"而非"不做不可"。
- `issues/lang/lang-79-adt-match-ergonomics-wave0.md:9`：**不利于己方**——卡面窗口两候选并列，本可延后决策。
- `battle` 对应试行报告 §3 行 8（`docs/reviews/2026-12-31-d123-trial-report.md:35`）：sweep/返工教训支持插独立窗而非随批。

## E3（可证伪预测）

采 A 后：M3 窗新增 match 代码 100% 以 E2/E3a/A3 终态形态写入；Wave 0 收口的迁移 sweep 范围**不含** M3 窗新增行（可由 Wave 0 收口报告核对迁移清单验证）。

## E4（代价量化）

M3 及下游（fmt 锁形/M4/M5）顺延 ≈2–3 周（暂锚：M3 03-11～04-07）；对照 D-64 事实（`master-schedule.md:96`：DEV 实速穿越原排期约 6 周），实际交付日风险 ≈0。B 的代价 = M3 窗 Lstmt.body 消费者改写（估算新写 match 占改写面 ~10–15%）的二次迁移人力 + 风格混杂期。

## E5（对对方最强论点的 steelman）

DEV 最强论点：unsafe 边界是内存安全 P1 主线，每晚一周多一周风险窗口。回应：unsafe 边界的主体（边界标注/检查器/逃逸口径）不依赖 Wave 0，只有 D-104 旗舰收缩的**代码形态**受益于先做 Wave 0；采 B 则收缩要么延后（P1 收益同样晚）要么用旧语法做（二次迁移）。A 把 P1 的全部收益保序，只付出 2–3 周日历差——在超前 6 周的现实下是零风险交换。
