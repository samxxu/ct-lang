# DOC-103 · language-spec 代际纠偏与 v1.2 覆盖总账

| 项 | 值 |
| --- | --- |
| 模块 | docs（规范） |
| 定性 | 规范纠偏 + 覆盖对账 |
| 严重度 | **High** |
| 锚点 | `40bd04df`（2026-11-28） |
| 依据 | 所有者 2026-11-28 裁定 **方案 A**；扫描见本文“现象” |
| 状态 | verified |
| 负责人 | DEV（写作）；REQ（口径与验收）；REV（复核）；EDITOR（签收） |
| 处置证据 | 修复提交 `2fad3e47`（spec 去代际化 + 覆盖总账）、`aa38e91d`（`AGENTS.md` 4 处 + `tools/check-doc-coverage.py` + coverage 行 `薄`）；复核报告 [2026-11-28-doc-103-105-rev.md](../../docs/reviews/2026-11-28-doc-103-105-rev.md)（REV 第二轮，§1.3 判 `verified`）；门禁末行 `doc-coverage: 35 row(s), 0 warning(s)`、`check-docs`/`g1`/`g6` 均 OK（原始行见文末「处置」）；EDITOR 签收 2026-11-28（非作者，只落状态与证据） |
| tag 前置 | **是**（所有者 2026-11-28 选 C：DOC-103 与 DOC-101 阻塞 v1.2.0 tag） |
| 覆盖检查器 | 所有者 2026-11-28 选 **B（warn 级）**：DEV 交付 `tools/check-doc-coverage.py`，缺项打印但不阻塞；格式稳定后再转硬 |
| 同批附带 | 所有者 2026-11-28 选 **A**：同批修 `AGENTS.md` 的 4 处代际纠错（见要求 6） |
| 总账范围 | 所有者 2026-11-28 选 **A**：用户可见语言面 + CLI/工具 + C 互操作；spec 的内部章节（§4.74/§4.75 等）不进总账，由各自链接检查兜底 |
| blocked-by | 无（不改代码；与 D1 出包可并行） |

## 现象（已核实）

- `selfhost/l0|l1|l2` 已退役：`git ls-files 'selfhost/l0/*'` 为 0，`test/run.sh` 明写 L0 retired；
- 但 `docs/language-spec.md` 仍把 L0 当种子、L2 当回归 oracle：L9–10、§1.1（L160）、§1.2（L195）、
  §4.8（L554）、§4.10.1（L573）、L880 等处仍是现行叙述；
- v1.2 新特性本身已覆盖（§4.77 函子、§4.78 `print`/`println`、§4.79 常量键折叠、§4.80 接口值下标、
  §4.66 D-032 包根、§4.72 `leaks`），但缺少“冻结特性 → spec §”的覆盖对账，无法证明无遗漏；
- `stable-subset` 的 v1.2 行（35 行）与 spec 章节没有逐条映射。

## 要求（方案 A）

1. **现行章节去代际化**：正文只保留 **ct-ast 安装入口 + `bootstrap/ct-ast` 冻结 seed** 两层模型；
   L0/L1/L2 统一移入文末“历史编译器代际（已退役，仅追溯）”附录，正文不再以其作为当前差异模型。
2. **章节号与锚点保持不动**：只替换内容，避免全仓 `language-spec.md#...` 链接失效；
   若确需新增节，追加在尾部并更新 TOC。
3. **建立覆盖总账** `docs/planning/v12-doc-coverage.md`（范围按方案 A：用户语言面 + CLI/工具 + C 互操作）：
   - 列：特性｜spec §｜tutorial §｜example｜matrix 行｜stable-subset 档｜结论（有/薄/缺）；
   - 来源固定：`stable-subset` v1.2 行、`feature-examples-matrix` 27 行、`<!-- cap: -->` 标记、
     `diagnostics/codes.md` 47 码、D-028…D-034、卡 §6 判据；
   - 门槛：每条冻结特性必须有 spec § 与至少一个 example；缺项就地补或降档说明；
   - 同批交付只读检查器 `tools/check-doc-coverage.py`（**warn 级**，不进门禁硬判）；
     输出缺项清单与退出码 0，供 CI/本地打印；格式稳定后另立 issue 转硬。
4. **对齐 stable-subset 35 行**：逐行能在 spec 找到落点；找不到的补章节或写明“文档化降档”。
5. **清理过期数字**：旧门禁数、旧行数、旧 corpus 数字改为当前实测或引用卡。
6. **同批附带 `AGENTS.md` 的 4 处代际纠错**（只改这 4 处，其余等规范拆分）：
   - §1「实现语言」：`ctc.c` 位于 `selfhost/l0/` → 现行为 `selfhost/ct-ast/**` + `bootstrap/ct-ast`；
   - §1「构建」：`gcc selfhost/l0/ctc.c` → 现行 seed 构建入口；
   - §2 文件职责：删去把 `selfhost/l0/ctc.c` 当“唯一需要改的实现文件”的表述；
   - §2 `selfhost/**` 行：删去 `l1/ctc.ct` 与 `l2/**` 的现行描述，改为 ct-ast + 冻结 seed。

## 验收

- 正文不再出现“当前 L0/L2”类表述（历史附录除外）；`grep -n 'selfhost/l0\|selfhost/l1\|selfhost/l2' docs/language-spec.md`
  只命中历史附录；
- `AGENTS.md` 的 4 处代际描述改为 `selfhost/ct-ast` + `bootstrap/ct-ast`，不再出现 `selfhost/l0` 构建指令；
- `docs/planning/v12-doc-coverage.md` 存在且无“缺”（或缺项均有降档说明）；
- `python3 test/docs/check-docs.py` + `--selftest` OK；所有 spec 锚点链接零死链；
- `stable-subset` 行与 spec 章节映射齐全；REV 只读复核通过。

## 不做

- 不改 `AGENTS.md` 的其它部分（仅要求 6 列出的 4 处代际纠错）；不改代码、测试、seed、版本号；
  不新增语言特性；
- 不删历史事实，只把它移入附录；不 push、不打 tag。

## 关联

- [language-spec](../../docs/language-spec.md)、[stable-subset](../../docs/stable-subset.md)
- [feature-examples-matrix](../../docs/planning/feature-examples-matrix.md)
- [DOC-101](doc-101-readme-first-impression.md)、[DOC-102](doc-102-tutorial-entry-structure.md)

## 处置（EDITOR 签收，2026-11-28，非作者）

> 状态 `verified` 依 REV 第二轮复核报告（§1.3）。EDITOR 只落状态与证据，不改正文判据、
> 不改 `tag 前置` / `总账范围` / `同批附带` 等范围字段。

| 项 | 落点 |
| --- | --- |
| 修复提交 | `2fad3e47`：spec 去代际化 + `docs/planning/v12-doc-coverage.md` 覆盖总账；`aa38e91d`：`AGENTS.md` 4 处代际、`tools/check-doc-coverage.py`、coverage `接口值下标` 行 `有`→`薄` |
| 复核报告 | [docs/reviews/2026-11-28-doc-103-105-rev.md](../../docs/reviews/2026-11-28-doc-103-105-rev.md)（REV，非作者，第二轮） |
| 覆盖检查器 | `tools/check-doc-coverage.py`（warn 级，不进门禁）：`doc-coverage: 35 row(s), 0 warning(s)`，exit 0 |
| 门禁末行 | 见下（本工作树 `issue/docedit` 上签收实跑） |
| 签收 | EDITOR（2026-11-28，非作者）：只改 `状态` 与 `处置证据`；结论归 REV |

**门禁末行（签收实跑）**

```console
$ python3 tools/check-doc-coverage.py
doc-coverage: 35 row(s), 0 warning(s)
[exit=0]
$ python3 test/docs/check-docs.py | grep '^check-docs:'
check-docs: OK (3797 relative links in 479 files, 1902 fragment(s) in 851 Markdown files, v1.2.0, 8 hard gates, 73 phase status, 8 适用版本 header(s), 2 superseded link(s), 23 signoff(s), 12 briefing item(s), 34 J-6 row(s), 35 stability row(s), 3 compat marker(s), 20 capability row(s), 0 bare CT + 0 bare ct in 97 active file(s), 12 README snippet source(s), 46/46 outline entr(ies), 3 spec line anchor(s) in 3 ledger entr(ies), 47 diagnostic code(s))
$ bash tools/check.sh g1 | tail -1
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
$ bash tools/check.sh g6 | tail -1
g6: OK (326 issues; open=4 verified=305 rejected=13 deferred=2 superseded=2)
```

**范围注记（不改判据）**：REV §1.2 第 2 条保留——`AGENTS.md:726`/`:744` 仍有旧 L0 构建命令，
按要求 6「只改这 4 处」判过；验收句按全文读仍不成立，§6 旧 DoD 的全文清理由 REQ 另立条目，
不在本 issue 处置。检查器只覆盖 §2 的 35 行（§3 matrix、ADR、47 码由 REV 独立计数），
且未接入门禁/CI，属 issue 明示的 warn 级设计选择。
