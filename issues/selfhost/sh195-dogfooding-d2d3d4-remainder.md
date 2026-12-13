# SH-195 · 狗粮化 D2/D3/D4 剩余（方法体 C 形态降级）

| 项 | 值 |
| --- | --- |
| 模块 | selfhost 语义层（Symbols 大表 / 命名构建 / 判别式） |
| 严重度 | P2（AI 语料 C 味最大存量；以 SH-194 棘轮冻结防恶化） |
| 状态 | **open** |
| 触发 | **S7 后队列（2027-07-06 起与 LANG-62 实施并列定序）**；M0 签收 / C0 复核时排窗（[D-095](../../docs/decisions/D-095.md)） |
| 锚点 | `17deab1cd`，2026-12-13 |
| 来源 | [dogfooding.md](../../docs/planning/dogfooding.md) §3.6 剩余 + 独立分析报告建议一 |

## 范围（登记项，非新发现）

- **D2 大表容器化剩余**：Symbols `funcs`/`vars`/`structs` 等裸指针+容量、约 34 处 realloc；
- **D3 命名构建剩余**：`snprintf` → `String`（实测 294 处；需行字段改 pool 文本）；
- **D4 判别式剩余**：parser NodeKind `else if` 链（实测 758）、`EmitExpr`/`TypeCheck` match 扩展（match 83）。

## 排期裁定（USER 2026-12-13）

不挤占已批准窗口（源码线至 06-26 已满；D2 与 M2 容器语义 / OO B5 accessor 邻接但不同批）：
**S7 后队列**，与 [SH-194](sh194-libc-ratchet-gate.md) 棘轮配合——存量冻结、增量有序清。

## 验收

- D2：大表全部走 core 容器，`realloc` 直调归零（SH-194 口径）；
- D3：`snprintf` 归零（SH-194 口径），命名输出逐字节不变；
- D4：判定核心改 `match`，行为不变；seed 两轮逐字节；`check-all` 绿。
