# REF-4 · `pub` 声明去重维护工作流

| 项 | 值 |
| --- | --- |
| 编号 | `REF-4`（无 phase 号、不占 MINOR、不 bump） |
| 状态 | **R4-0 → R4-5 完成（2026-12-08）** |
| 性质 | 源文件卫生重构；不改语言语义、C ABI、生成 `.h`/`.c` 分离模型 |
| 依据 | [提案](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-pub-declaration-elision.md) |
| 前置 | `v1.3.8` 资源路径修复合集收口后，才允许 R4-2 之后的源码修改 |
| 完成判据 | 样板清理 + 分批清理 + `pub` 导出/ABI/属性验证；全量门禁绿 |

## 1 原则

- `pub` 定义本身就是导出契约；
- 同文件、同签名、后面对应 `pub` 定义的声明可删；
- 只有声明、没有定义的 ABI/extern 符号**保留**；
- `pub trait` 方法声明**保留**；
- 声明上的属性/文档未搬运前**不删**；
- `static` 按调用图逐文件处理，不自动全仓清理。

## 2 任务

| 任务 | 交付 | 负责 | 验收 |
| --- | --- | --- | --- |
| R4-0 | `pub` 声明清单：文件、签名、是否有同文件定义、是否带属性/文档、是否 ABI-only | REQ/EDITOR | 清单逐行有分类；不改代码 |
| R4-1 | S2 验证：multi-file `.h` 导出来源、跨 unit 符号表、属性/文档、`.abi.h`/ABI hash/声明顺序 | ARCH/VERIFY | 验证报告；S2 不过则 R4-2 停工 |
| R4-2 | `CallTemps.h.ct` 样板：删 7 个重复 `pub` 声明，保留定义 | DEV | 生成 `.h` 仍有 7 个原型；跨 unit 调用绿 |
| R4-3 | `TBuilder` static 样板：按调用图判断 `tb_type_of` / `tb_expr` / `tb_stmt` / `tb_block` | DEV | 只删冗余 forward；互递归/前向引用保留 |
| R4-4 | 按 unit 分批清理 `pub` 声明 | DEV | 每批独立提交/回退；goldens/ABI 不变；**完成**（535 删 / 254 留） |
| R4-5 | 收口：seed、全量门禁、文档 | DEV/REV | check-seed/check-ast/goldens 绿；无 ABI 变化；**完成** |

> 源码队列见 [selfhost 单写者队列](selfhost-writer-queue.md)。

## 3 排期

| 日期 | 任务 | 说明 |
| --- | --- | --- |
| 2026-12-09 ～ 12-10 | R4-0 | 只读清单，可与 REF-3 O0 并行 |
| 2026-12-10 | R4-1 | S2 验证；硬闸门 |
| 2026-12-30 起 | R4-2 | 第一个源码样板；等 REF-3 O1 收口 |
| R4-2 后 | R4-3 | static 样板 |
| R4-3 后 5 个工作日 | R4-4 | 分批清理（2027-01-04 ～ 01-09） |
| R4-4 后 | R4-5 | 收口 |

> R4-2 之前不改源码。若 R4-1 发现声明仍是导出来源，先改 emitter/符号登记，不删源码。

## 4 障碍

| # | 障碍 | 处理 |
| --- | --- | --- |
| B1 | multi-file `.h` 可能从声明生成 | R4-1 先验证；不过不改源码 |
| B2 | 声明上的属性/文档可能丢失 | R4-0 标记；未搬运不删 |
| B3 | ABI hash/声明顺序变化 | R4-1 对比 `.abi.h`；只接受源级声明消失 |
| B4 | 与 `v1.3.8`/REF-3 改同一批文件 | REF-4 源码修改排在 v1.3.8 后；R4-0 只读 |
| B5 | `static` 误删 | 按调用图逐文件；互递归保留 |

## 5 不做什么

- 不直接改 `bootstrap/**`；
- 不删除 ABI-only/外部声明；
- 不删除 `pub trait` 方法；
- 不把“删声明”和“改函数体”放在同一提交；
- 不 bump、不打 tag、不占 phase。

## 6 首次提交边界

R4-0/R4-1 只产生清单/验证报告，不改源码。
R4-2 起每个 unit 一批，独立提交、独立回退。

## 7 执行记录（2026-12-08）

| 任务 | 状态 | 提交 | 验收 |
| --- | --- | --- | --- |
| R4-0 | 完成 | `94d221f50` | 1,471 条清单；`tools/ref4_pub_inventory.py` 可重跑 |
| R4-1 | 完成（S2 通过） | `1f4492d6c` | `test/ref4/s2_probe.sh` 20 项绿 |
| R4-2 | 完成 | 红 `8b04d0c9d` / 绿 `ea96bf4c4` | `.h` 仍 7 原型；跨 unit 消费 8 项绿 |
| R4-3 | 完成 | 红 `23f04b47f` / 绿 `de9066d03` | 4 个 static forward 按调用图最小 |
| R4-4 | 完成 | 40 批红/绿（80 提交） | 删 535 条（532 `dup_pub` + 3 `dup_pub_sigdiff`）；254 条按调用图/门面保留；40 个 unit 有删除 |
| R4-5 | 完成 | 收口文档提交 | check-seed 两轮、check-all 10、sanitizer、REF-4 探针全绿；无 ABI/语义变化，版本仍 `1.4.0` |

报告：[R4-0 清单](ref4-r0-inventory.md) · [R4-1 S2 验证](ref4-r1-s2-verification.md) ·
[R4-2/R4-3 执行](ref4-r2-r3-execution.md) · [R4-4/R4-5 执行](ref4-r4-r5-execution.md)。
