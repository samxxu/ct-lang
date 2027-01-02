# M0 双签材料包 · 内存模型规范（12-15～12-17）

> 用途：REQ（需求口径/验收范围）+ ARCH（技术语义/设计）到场即签，不空转。
> 本包只备料，不代替双签——两人各签各的段，同一文档两个签收行。
> 十项对答备料（现规范覆盖、缺口三格、七要素映射草表）见
> [m0-prep-answers](m0-prep-answers.md)。

| 项 | 值 |
| --- | --- |
| 产出 | `docs/memory-model.md`（规范文档；**M0 不写源码**） |
| 窗口 | 12-15～12-17（[master-schedule](https://github.com/samxxu/ct-governance/blob/main/docs/planning/master-schedule.md) §5.1；[memory-model-roadmap](memory-model-roadmap.md) §1） |
| 双签 | REQ + ARCH（2026-12-12 USER 指派）；签收格式按台账惯例 `- 签收：<角色>（<日期>）` |
| 下游解锁 | 记忆模型 M1（SH-156/153/155/165-166）；M3–M5 定序（M0 签收时定，[S7 后队列](post-oo-queue-ordering.md) P4）；M6 挂 2.0 |

## 红线（既定原则，不重开）

- 不做完整 borrow checker；不牺牲 C ABI / 零 runtime；
- 不承诺 Rust 级安全；每阶段要有正/负例；
- `Rc<T>` 是同布局别名，`Box` 在 1.x 仍是规范名（`Box`→`Rc` 硬切挂 2.0）；
- `Arc`/`Weak` 语义在 M0 定稿，实现挂 2.0；OOM 语义细节挂记忆模型 M2（SH-155 契约）。

## 覆盖七要素（规范必须逐节给出）

值（value）/ own / Rc / Arc / Weak / Str / 裸指针与 unsafe 边界。

## REQ 段 · 需求口径清单（签收前逐条回答）

1. **own**：转移是移动还是拷贝？函数返回 own 值的所有权归属？参数传递默认 own 还是借用？
2. **Rc/Arc**：共享计数的可见性要求？循环引用由 Weak 解——需求侧是否强制"Rc 环必须有 Weak 断路"作为验收项？
3. **Str**：与 `char *`/字面量的关系（借视图 vs owning）？跨边界（C ABI）传什么？
4. **裸指针/unsafe**：哪些操作必须标 unsafe（C 调用、FFI、`#ct-raw`）？Ct 自有 `T *` 保持 safe 的口径边界在哪？
5. **验收范围**：每要素的正/负例数量与放置位置（`test/` 何处）；规范文档的"可判定性"标准（AI 语料视角：规则能否被机械检查）。

## ARCH 段 · 技术语义清单（签收前逐条回答）

1. 各要素的**运行时表示**：own=零成本标记？Rc=头字段布局（与现 Box 布局别名）？Weak=第二计数？
2. **Drop 触发点**：作用域退出/转移/显式 drop 的语义序（对齐 SH-156 修复口径）；
3. **失败语义**：分配失败时 own/Rc 构造的行为（对齐 SH-155 静默 rc=0 税目与 M2 OOM 契约）；
4. **诊断钩子**：M4（LANG-62 逃逸诊断）需要 M0 预留什么标注位；
5. **与现状的迁移映射**：selfhost 现存 249 个手堆函数 / 307 内部 `void *`（[2026-12-14 评审](../reviews/2026-12-14-selfhost-dogfooding-review.md) §B）最终落在七要素的哪些格子里（只映射，不在 M0 改代码）。

## 输入文献（备料索引）

- [memory-model-roadmap](memory-model-roadmap.md)（阶段/依赖/验收总则）；
- SH-156（Drop）/ SH-153（race）/ SH-155（OOM 税目 128/258）/ SH-165/166；
- pass-3 OOM 注入分类（[SH-155](../../issues/selfhost/sh155-oom-policy.md) 已并入）；dogfooding §B 记忆审计。

## 签收流程

REQ/ARCH 各自完成清单 → 写入 `docs/memory-model.md` 草案 → 双签行齐全 → REV 顺带复核（12-18～24 窗裁决 1 连带确认 M1 新窗）→ 12-17 收口，`0 dirty / 0 ahead`。
