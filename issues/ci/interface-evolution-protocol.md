---
id: IFACE-EVOL-1
title: "接口演进协议（RFC-CT-001 修正版）：deprecation 双语义 + 轮次计数收缩 + 签名冻结"
status: open
area: lang
severity: P2
opened: 2027-01-01
confirmed-by: USER（2027-01-01 RFC-CT-001 提交 + REV 评估修正 + USER 确认多工作区并行前提；从属 D-134）
depends: [MULTIWS-1](multi-workspace-parallelism.md)
---

# IFACE-EVOL-1 · 接口演进协议（RFC-CT-001 修正版）

## 背景

USER 提交 RFC-CT-001 草案（接口演进协议：接口只加不减、新旧并存、系统触发收缩）。
REV 评估：方向与仓库既有理念同源（编译器强制/棘轮/债务可数），采纳其目标，按
四处硬伤修正后作为 D-134 并行治理的从属件实施。前提 = 多工作区并行（模块分工
制下跨域"不得越界改"，接口演进是唯一合法的跨域变更通道）。

## 相对原案的修正（REV 评估结论，USER 认可框架）

1. **Agent/人识别 → 构建开关**：编译器无法识别调用方身份；改为
   `--strict-superseded` 构建开关（Agent/CI 构建升级为错误，人的本地构建宽松）
   ——沿 `--line`/`--types` opt-in 先例；
2. **日历定时器 → 轮次计数**：14 天/7 天与 P2"不以日历时间为终点"自相矛盾，
   且本仓库日历窗屡被顺延链打穿（D-57/72/77/132）；改为"连续 N 个轮次调用点
   未降 → 自动升 frozen"；
3. **全实现体冻结 → 签名/契约冻结**：P3 冻结实现体会禁绝 bugfix（SH-183 型）；
   冻结 = 签名+语义契约，哈希比对走 **canonical/AST 层**（文本哈希会被 fmt
   churn 打碎；fmt-lock 已有 canonical 机制）；实现体修复走 D-84 式显式豁免标签；
4. **deprecation 映射**：spec §4.3 既有 deprecation（W-TRAIT-003）重载为双语义
   ——`@superseded`（限期迁移，replacedBy 必填）+ `@legacy`（长期保留不推荐）；
   语法形态（attribute vs 现有标注方式）由设计窗 battle 裁定。

## 范围

- **E1 标记与状态机**：active/superseded/frozen/removed 四态 + 流转（含
  replacedBy 完整性检查：目标存在且 active）；
- **E2 调用检查**：frozen 硬错；superseded 白名单外硬错（开关控制白名单语义）；
- **E3 冻结哈希**：canonical 形态结构哈希基线比对（复用 fmt-lock 基础设施）；
- **E4 自动收缩**：调用点数入 SH-230 口径统计；归零自动生成清理队列行；
  轮次计数超期自动升级；
- **E5 存量盘点**：跨模块接口全量盘点 + 高频变更接口优先纳管（滚动，随
  MULTIWS-1 P2 试点）。

## 验收

- [ ] 语法形态 battle 裁定 + spec §4.3/§4.x 修订；
- [ ] E1–E3 编译期检查红→绿夹具；
- [ ] E4 清理卡自动生成端到端（归零 → 队列行 → 删除 → 门禁绿）；
- [ ] 试点：W7（lib/core）对外接口首个 superseded 周期全流程跑通。

## 备注

原案 §6.1–6.2 工作流（主张/执行/审查三权 + Face 卡字段）沿用 D-087 DDR 模式
映射到 issues 卡 + dev-queue 行；迁移白名单以 issues 卡编号为单位。
