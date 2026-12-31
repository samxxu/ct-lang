# battle/oo-s4-reanchor-1 主张席（REQ）— 采 A：OO S4–S7 串行后移至 M5 后

## E1（命令 + 原始输出）

```console
$ grep -n 'M3 / LANG-77' docs/planning/master-schedule.md
112:| **02-20～03-16** | **M3 / LANG-77**：显式 `unsafe` 边界实施…
$ grep -n '02-23 起' docs/planning/master-schedule.md
139:| 02-23 起 | **OO S4–S7 恢复**（USER 方案 1，2026-12-13：…S4 于 02-23 恢复…）
```

02-23（OO S4 起）落在 M3 窗 02-20～03-16 **内部**——重叠是 D-72 顺延链的直接产物，未逐行核对过的窗口冲突。

## E2（file:line，含不利于己方）

- `docs/planning/oo-refactor-schedule.md:6-9`：**不利于己方**——OO 线前提是 S1 收口（S1-05/06 仍 open）+ 每批 DDR + type-spec.tsv 入口清完；OO 本来就到不了 02-23，重锚是承认现实而非牺牲。
- `docs/planning/master-schedule.md:140`：LANG-62 实施"provisional 07-06~24、S7 收口 ~06-26 后"与 L114 M4 窗 04-02～05-09 **两行冲突**——旧账未清正是本次重锚必要性证据。

## E3（可证伪预测）

采 A 后：M4/LANG-62 实施窗（04-22～05-29 暂锚）独立收口，全程不出现"等待 S7 收口"的阻塞红证；OO 任务板 S4 批次的 DDR 产出晚于 M4 收口日（可由 oo-task-board 时间戳核对）。

## E4（代价量化）

S7 收口从 ~06-26 顺延至 ≈Q4（S4–S7 原长 ~4 个月，M5 后 06-22 起算）。OO 无外部下游：LANG-62 已解耦（E2/E6）、2.0 班车待 USER 亲启、S7 后仅 LANG-62 旧 provisional 行（本次一并清）。收益 = 消除一次高概率同面双大改冲突（M3 与 S4–S7 同动方法解析/类型系统/发射面）。

## E5（对对方最强论点的 steelman）

DEV 最强论点：轮次制五线并行是常态，为何 OO 不能与 M3 并行？回应：五线并行指**证据线**并行（CI×3 + 本地×2 对同一 HEAD），不是**同源码面两个大改流**并行——试行报告的红轮教训（LANG-74 单 sweep 三平台红）说明同面大改串行化是红率的直接保险；OO 与 M3 恰恰同面（方法解析/类型系统 vs unsafe 边界同触 grammar/emit）。
