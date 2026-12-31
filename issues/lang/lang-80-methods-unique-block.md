---
id: LANG-80
title: "methods 唯一定义处：任意重复硬错（规则收紧）+ 全语料归一（77 类型）"
status: open
area: lang
severity: P2
opened: 2027-01-01
confirmed-by: USER（2027-01-01："methods 只能有一个定义处"；跨文件口径 A=并入类型宿主文件；[D-133](../../docs/decisions/D-133.md)）
window: 01-02～01-13（D-133 暂锚，插 LANG-76 后）
---

# LANG-80 · methods 唯一定义处（规则收紧 + 语料归一）

## 背景

USER 设计裁定（[D-133](../../docs/decisions/D-133.md)）：**`methods X {` 是类型方法表的
唯一定义处**——一个类型恰一块，如同类体。LANG-74 A7 的"跨声明分段的存量块
（REF-3c 分节结构）保持可解析"是迁移期妥协条款，随本卡**作废**；`impl T for X`
按不同 trait 各一块的机制与本裁定无关，不得互证。

实测差距（2026-12-31 盘点）：**79 个类型多块** = 76 个同文件多块（约 260 块可归并，
如 `SourceScanNs` 12 块/1 文件、`EmitBoundaryCfg` 2 块）+ 3 个跨文件多块
（`LowerSession` 19 块/5 文件、`Str` 4 块/2 文件、`String` 3 块/2 文件）。

## 范围

- **A1 规则收紧**（high）：同类型第二 `methods` 块**任意位置**硬错
  `duplicate methods block`（现口径仅相邻）；夹具 `test/ast/lang74_methods.sh`
  扩非相邻重复红→绿；spec `docs/language-spec.md`（及 `.en.md`）§4.3 唯一性
  口径修订；A7"分节保留"条款作废记录。
- **A2 语料归一·同文件**（low）：76 类型约 260 块合并——方法体零改动，仅消块
  边界（分节注释保留在合并块内）；**D-119 分片（≤5 条/片）逐片红→绿独立
  commit，禁 sweep（D-131）**。
- **A3 语料归一·跨文件（口径 A）**（low）：`LowerSession` 19 块 → 并入
  [LowerSession.type.ct](../../selfhost/ct-ast/lir/LowerSession.type.ct)；
  `Str`/`String` → lib/core 各自宿主文件（= struct 声明所在文件）。
- **A4 锁形与逐字节**：生成 C 零变化（块边界是语法糖）→ seed 两轮逐字节；
  **fmt-lock 重 pin 1 次（硬边界，逐次等 CI，不进轮次制）**——FMT-LOCK2 窗
  的复核素材随之变轻。

## 验收

- [ ] 非相邻重复块红证 → 规则收紧绿（夹具覆盖）；
- [ ] 全库 `methods X {` 每类型恰 1 块（79 个多块类型清零）；
- [ ] check-all 绿 + seed 两轮逐字节 + fmt-lock 重 pin run 锚点；
- [ ] spec §4.3（含 .en）修订。

## 备注

- 判档：A1 = 分析型（诊断/语法级）走 **high**；A2/A3 = 普通任务 **low**
  （队列拆 `LANG-80` / `LANG-80-MERGE` 两行，2026-12-31 判档标准）；
- REF-3c 分节结构随块归一消失：功能分节以注释保留，组织信息不丢。
