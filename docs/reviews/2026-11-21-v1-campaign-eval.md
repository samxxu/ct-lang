# 评估：外部《v1.0 收口战役》提案

| 项 | 值 |
| --- | --- |
| 评估对象 | 外部提案《v1.0 收口战役——自举去级 / 编译器现代语法重写 / 发布前清单》（2026-11-21 收，仓外文件） |
| 基线 | v0.83.x（实测 `main` = v0.83.3） |
| 评估方 | REQ |
| 结论 | **拆分受理**：v1.0 只收“去级 + 证据 + 发布前清单”；重写仍归 v1.1；提前重写、A-strict 门禁、ADT 等列为争议项继续讨论 |
| 落点 | [v1-release-plan §1.5/§1.6/§2.5/§6](https://github.com/samxxu/ct-governance/blob/main/docs/planning/v1-release-plan.md) |

## 1. 提案摘要

- §3 自举去级：J-6 后拆 L1/L2、先做 goldens 静态化、保留 L0 种子；
- §4 把 ct-ast 用新语法重写，并提前到 v1.0 之前；
- §2 发布前清单 G1–G10；
- §5 顺序：golden 静态化 → 去级 → ADT（可选）→ 四切片重写 → 三轮自举 → v1.0。

## 2. 事实核对

| 项 | 现状 | 判断 |
| --- | --- | --- |
| 基线 v0.83.x | `main` = v0.83.3，v0-PH-83 `ct index verify` 已实现 | 属实 |
| v1.0 范围 | [v1 路线 §1.3](https://github.com/samxxu/ct-governance/blob/main/docs/planning/v1-release-plan.md#L38-L48)：AST-only、seed → ct-ast、L1/L2 退役 | 提案 §3 基本重合 |
| 重写位置 | [v1 路线 §2](https://github.com/samxxu/ct-governance/blob/main/docs/planning/v1-release-plan.md)：v1.1 S1（行为保持） | 提案要提前到 v1.0，**冲突** |
| A strict | v1.1 S2 | 提案要作为 v1.0 门禁，**冲突** |
| 规模 | `selfhost/ct-ast/**` 42,773 行；L1+L2 10,864 行 | 重写是大型战役，收益无实测 |
| 自举不动点 | `check-ast` 已有“自编译 + 重建逐字节一致” | “三轮自举”与现有门禁高度重叠 |
| J-6 | P-1…P-6 正式证据包未齐 | G1 是一轮证据工程，不是勾选项 |
| 文档 | spec 已有 §4.68 ref/out、§4.69 切片、§4.70 String/Str | G8 主要是核对与补 box/new，不是从零写 |
| 版本页首 | DOC-63：spec 页首不钉版本 | G7“页首版本注入”**冲突** |

## 3. 已定项（已落计划）

见 [v1-release-plan §1.5](https://github.com/samxxu/ct-governance/blob/main/docs/planning/v1-release-plan.md#L57-L71)：

- J-6 台账与 J-3/4/5 核对（SH-104）；
- goldens 静态化（SH-105）；
- SH-73 闭环（既有 issue）；
- 冻结清单（DOC-79）、兼容承诺（DOC-76）、能力→节号断言（DOC-77）、新特性文档核对（DOC-78）；
- 包体系收尾（PKG-17）。

同时明确 **v1.0 不包含**重写、A 默认强制；ADT 由 v0-PH-84 独立完成（§1.6）。

## 4. 重写部分（v1-pre，D1/D3 已定）

见 [v1-release-plan §2.3/§2.6](https://github.com/samxxu/ct-governance/blob/main/docs/planning/v1-release-plan.md)：

- v0-PH-84 先做最小 ADT/match，为重写提供穷尽判别；
- v0-PH-85 inventory 先行 + 单切片 spike，量出行数/编译耗时/golden 逐字节/Sharp edge；
- spike 通过才排后续切片（v0-PH-86–88）；
- 自举复用现有 fixpoint；
- 不依赖未落地特性（含 S4 函子）。

## 5. 争议项裁定（D1–D9 全部已定）

| # | 状态 |
| --- | --- |
| D1 重写时序 | **已定（2026-11-21）**：独立 v1-pre（v0-PH-85 inventory+spike → v0-PH-86 词法 → v0-PH-87 解析+检查 → v0-PH-88 发射器），不进 v1.0、不推 v1.1 |
| D2 A-strict 门禁 | **已定（2026-11-21，B+）**：机制 v0-PH-85 接线；证据 FP=0 为 v1.0 硬门禁；默认值由 v1-pre 证据决定，不足则回退“可用不默认” |
| D3 ADT/match 时序 | **已定（2026-11-21，B + A 范围）**：v0-PH-84 先做最小 ADT/match（名义和类型 + 负载 + 穷尽 + 绑定）；泛型/or/嵌套留 v1.1+；验收见 [LANG-21](../../issues/lang/lang-21-minimal-adt-match.md) |
| D4 函子依赖 | **已定（2026-11-21，A）**：重写不依赖函子；检查器用既有闭包/trait/函数指针；S4 仍留 v1.1+ Wave 2 |
| D5 deadline | **已定（2026-11-21，A）**：不设 hard deadline；失败就地停，不用时间/phase 数倒逼范围 |
| D6 重写期冻结 | **已定（2026-11-21，A）**：v0-PH-85–88 主线只收 bugfix，新特性暂停；每张重写卡独占合入 |
| D7 页首版本注入 | **已定（2026-11-21，A）**：版本只注入 README/生成物，spec 页首保持 DOC-63；能力→节号断言进 check-docs |
| D8 三轮自举 | **已定（2026-11-21，A）**：扩展现有 fixpoint，轮数参数化（日常/切片 2 轮、tag 前 3 轮），不新建脚本 |
| D9 收益预估 | **已定（2026-11-21，A）**：以 v0-PH-85 spike 实测为准，不承诺 -20~30% 区间；行数/耗时报告落 history |

详见 [v1-release-plan §6](https://github.com/samxxu/ct-governance/blob/main/docs/planning/v1-release-plan.md)。

## 6. 风险提示

| 风险 | 说明 |
| --- | --- |
| 重写提前 | 把 MAJOR 收口从“删旧管线”扩大为“42.8k 行重写”，失败隔离与版本纪律变差 |
| 零拷贝词法器 | `Str` 非 NUL 结尾，现有 `strcmp`/`%s` 用法需系统性改造，不是纯语法替换 |
| 函子依赖 | S4 未落地；在重写中引入会同时改变两件事的失败归因 |
| 并发开发 | 多会话并行提交；“不冻结 + rebase”会放大冲突成本 |
| deadline | 与“不承诺时间”口径冲突，且 J-6 证据量未知 |
