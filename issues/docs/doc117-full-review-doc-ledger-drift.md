# DOC-117 · 全项目评审：文档/台账/码表漂移收口

| 项 | 值 |
| --- | --- |
| 模块 | docs（文档、码表、issue 台账；不改产品行为） |
| 定性 | 文档一致性 / 单一真相源 |
| 严重度 | Medium（P2；部分为 P3） |
| 锚点 | `a00c8037`；[全项目评审](../../docs/reviews/2026-12-01-full-project-review.md) FR-06/07/10/14/16/20/21/23/24；[评估](../../docs/reviews/2026-12-01-full-project-review-assessment.md) |
| 状态 | **open** |
| 窗口 | **v1.2.4**（质量门禁与文档批） |
| 负责人 | EDITOR（文档）；DEV（码表/代码注释）；REV（抽查） |
| 依据 | 码表正文 57/48 vs 实测 60 行；`E-PARSE-020` 一码两义；`E-LOWER-002` retired 仍引用；`lang-21/24/37` 正文旧状态；英文 patterns 缺借用视图警告；`check-all.sh` 注释 13 道 vs 实际 8 道；CQ-14 错误策略无跨层说明 |
| 关联 | [DOC-116](doc-116-english-full-retranslation.md)、`docs/diagnostics/codes.md`、`docs/patterns.en.md`、[生成 C 质量评审](../../docs/reviews/2026-12-02-generated-c-quality-review.md) |

## 1 范围

1. **FR-06 码表**：`E-PARSE-020`（整型字面量溢出 vs range bound 越界）拆成两个码；`E-LOWER-002` 标 retired 但源码仍引用，删引用或恢复；码表计数与分域计数由门禁校验，不只靠人工。
2. **FR-07 状态源**：`lang-21`、`lang-24`、`lang-37` 正文旧 `open/reopened` 改为“历史记录”，以顶部表格为唯一状态源。
3. **FR-10 英文镜像**：已补 `patterns.en.md` 借用视图警告；继续修 README 导航锚点与 “tour 18 簇 35 样” 计数（实际 80 条）。
4. **FR-14/16/20/21/23/24**：`999` 措辞已改；7 处 `MAX_FUNCS 512` 注释更新；`check-all.sh` “thirteen gates” 注释与 `test/README.md` 数字订正；`docs/README.md` 评审索引补当前入口；tutorial/spec/guide 5 个重复代码块收敛到单一来源。
5. **CQ-14 错误策略地图**（2026-12-02 所有者拍板 A）：不统一 `Result`；在 [guide-for-c-programmers §7.2](../../docs/guide-for-c-programmers.md) 及英文镜像写明四类策略（fatal / `Result`·`Option` / 诊断+退出码 / shim 错误码）与 C 读者阅读顺序。

## 2 处置

- 文档计数以脚本实测为准，改完跑 `python3 test/docs/check-docs.py`。
- 状态清理只改正文旧表述，不改表格、不重写历史评审结论。
- 重复代码块优先保留 normative 版本（spec），tutorial/guide 改为链接或带出处摘录。

## 3 验收

- `codes.md`/`codes.en.md` 与 `Diag.h.ct` 码集合相等；计数与分域计数由门禁断言。
- `E-PARSE-020` 不再一码两义；retired 码无源码引用。
- `lang-21/24/37` 全文不再出现与表格冲突的当前状态表述。
- `check-docs.py` OK；英文 patterns 警告与中文对应；README 计数/导航与实测一致。
- guide §7.2 四类错误策略、C 读者阅读顺序与 shim 链接齐全；中文与英文镜像对齐。

## 4 依赖与风险

- 拆 `E-PARSE-020` 会改诊断输出，需同步测试与文档；不能只改文档。
- FR-24 重复代码块涉及 normative 文案，需 EDITOR/REV 确认唯一来源后再删。
