# DOC-117 · 全项目评审：文档/台账/码表漂移收口

| 项 | 值 |
| --- | --- |
| 模块 | docs（文档、码表、issue 台账；不改产品行为） |
| 定性 | 文档一致性 / 单一真相源 |
| 严重度 | Medium（P2；部分为 P3） |
| 锚点 | `a00c8037`；[全项目评审](../../docs/reviews/2026-12-01-full-project-review.md) FR-06/07/10/14/16/20/21/23/24；[评估](../../docs/reviews/2026-12-01-full-project-review-assessment.md) |
| 状态 | **verified** |
| 窗口 | **v1.2.4**（质量门禁与文档批） |
| 负责人 | EDITOR（文档）；DEV（码表/代码注释）；REV（抽查） |
| 依据 | 码表正文 57/48 vs 实测 60 行；`E-PARSE-020` 一码两义；`E-LOWER-002` retired 仍引用；`lang-21/24/37` 正文旧状态；英文 patterns 缺借用视图警告；`check-all.sh` 注释 13 道 vs 实际 8 道；CQ-14 错误策略无跨层说明 |
| 处置证据 | **verified**（2026-12-04，REV，基线 `d4e7b5990` / v1.2.6）：`python3 test/docs/check-docs.py` → `OK (... v1.2.6, 9 hard gates, ..., 62 diagnostic code(s) ...)`；§6 逐条判据对照。见 [收口审计](../../docs/reviews/2026-12-04-v124-leftover-open-audit.md) §4 |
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

## 5 执行记录（2026-12-02，v1.2.4）

- **FR-06 码表**：`E-PARSE-020` 只保留“整型字面量溢出”；range bound 越界拆到新码
  `E-PARSE-023`（`Diag.h.ct` 的映射同步）。退役码 `E-LOWER-002` 的源码映射删除；
  `check-docs.py` 新增：退役码不得被源码引用、非退役码必须有源码引用、中英文码集合相等、
  正文总数/`E`+`W`/9 个分域计数与解析出的表一致。当前 `61` 码（E 46 + W 15）。
- **FR-07 状态源**：`lang-21` 的 `reopened` 与 `lang-24` 的“放开为 open”改为“历史记录”
  并指向顶部表格；`lang-37` 正文加声明：§6/§8 的 `open`/`reopened` 均为当时签收记录，
  当前状态以顶部表格与处置证据为准。历史评审结论未改写。
- **FR-10 英文镜像/导航/计数**：`docs/patterns.en.md` 的借用视图警告已与中文对应；
  `examples/README.md` / `README.en.md` 的 tour 计数由“18 簇 35 样”订正为“18 簇 80 样”。
- **FR-14/16/20/21/23**：`check-all.sh` 的 “thirteen gates” 注释改为按实际条数描述的
  “product gates”；`docs/glossary.md`、`docs/README.md`、`issues/README.md` 的硬门禁计数
  由 8 升到 9（含 `test/security/run.sh`）；`docs/README.md` 仍指向当前评审入口。
- **FR-24 重复代码块**：tutorial 与 guide 中 4 组与 `language-spec` 相同的 C 代码块改为
  指向 spec 的链接（§4.45、§4.46、§4.73、布局与 ABI），normative 版本只在 spec 保留；
  中英文镜像同步。
- **CQ-14**：`guide-for-c-programmers` §7.2 的四类错误策略（fatal / `Result`·`Option` /
  诊断+退出码 / shim 错误码）与 C 读者阅读顺序已在先前批次落地，中英文镜像一致，本批复核。
- **验证**：`python3 test/docs/check-docs.py` → `OK (... 9 hard gates, 61 diagnostic code(s) ...)`。

## 6 收口复核（REV/EDITOR，2026-12-04，基线 `d4e7b5990` / v1.2.6）

> 结论：**verified**。本次只改状态与证据，不改 §1–§5 的范围与判据，不改代码/版本/tag。
> 完整报告见 [2026-12-04-v124-leftover-open-audit.md](../../docs/reviews/2026-12-04-v124-leftover-open-audit.md) §4。

| # | 判据 | 结果 | 复核证据 |
| --- | --- | --- | --- |
| J1 | 码表与源码集合相等、计数由门禁断言 | 通过 | `test/docs/check-docs.py` 的 `check_diag_registry`：源码字面量 ⊆ 表、`表 − 源码 − 退役 = 0`、英文集相等、总数 / `E`+`W` / 9 域计数按表实算；实跑 `62 diagnostic code(s)` |
| J2 | `E-PARSE-020` 不再一码两义 | 通过 | `docs/diagnostics/codes.md:67,70` 为「整数溢出」与 `E-PARSE-023`「range bound」；`DiagRegistry.h.ct:48-49` 同步 |
| J3 | retired 码无源码引用 | 通过 | `E-LOWER-002` 标退役；门禁对 `source ∩ retired` 报错，实跑 0 |
| J4 | `lang-21/24/37` 正文不再与表格冲突 | 通过 | `lang-21` 结论标「历史记录；当前状态见顶部表格」；`lang-24:150` 标「历史记录…当前状态见顶部表格 verified」；`lang-37:20` 声明 §6/§8 为当时记录 |
| J5 | 英文 patterns 警告、README 计数/导航 | 通过 | `docs/patterns.en.md:224` 有 interface-value 借用视图段；`examples/README.md:189` 为「18 簇 80 个样例」；`check-docs` 0 dead link、outline 125/125 |
| J6 | `check-all.sh` 注释计数、重复代码块 | 通过 | 全文无 `thirteen gates`；抽取 tutorial/guide/spec 全部 ≥4 行代码块逐字比对，跨文件重复 0（只余中英镜像成对相同） |
| J7 | CQ-14 四类错误策略 | 通过 | `docs/guide-for-c-programmers.md:554-566` §7.2：fatal / `Result`·`Option` / 诊断+退出码 / shim 错误码 + 阅读顺序 + c-shim 链接 |

门禁原行（本次实跑）：

```console
$ python3 test/docs/check-docs.py | tail -2
check-docs: OK (4850 relative links in 554 files, 2378 fragment(s) in 1021 Markdown files, v1.2.6, 9 hard gates, 73 phase status, 8 适用版本 header(s), 2 superseded link(s), 27 signoff(s), 12 briefing item(s), 34 J-6 row(s), 41 stability row(s), 2 compat marker(s), 20 capability row(s), 0 bare CT + 0 bare ct in 99 active file(s), 4 README snippet source(s), 125/125 outline entr(ies), 3 spec line anchor(s) in 3 ledger entr(ies), 62 diagnostic code(s), 678 EN link(s) in 24 English mirror(s))
design window: ok (73/12)
```

计数说明：§5 记的 61 码是 v1.2.4 当时值，v1.2.6 后新增一枚码，门禁按表实算；判据不受影响。
