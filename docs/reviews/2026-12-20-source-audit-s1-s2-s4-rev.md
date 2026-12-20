# SOURCE-AUDIT S1 / S2 / S4 REV 复核（2026-12-20）

- 复核对象：SOURCE-AUDIT S1 facts、S2 H 规则、S4 R feature_usage 的 DEV 提前交付
- 提交范围：`07580a20b`、`cf01f2a55`、`518ec3172`（S1）；`299a42b98`、`182651872`（S2）；`4864762ef`（S4）
- 复核基线：`HEAD = 4864762ef`（工作区另有未跟踪的 `battle/s3-w-facts-gap/`，不属于本次对象）
- 环境：Darwin arm64；`.temp/m2/ct-rc8`（`ct-ast v1.8.1`）；Python 3.15.3
- 结论：**S1 PASS、S2 FAIL、S4 PASS**。S2 保留“待 REV 复核”，不更新其报告/rollout 状态。

本次改动只涉及本报告与通过项状态同步；未修改 `selfhost/**`、`tools/**`、`test/**`。

## 1 复跑命令与原始输出摘要

```console
$ sh test/audit/ct_audit_all.sh "$PWD/.temp/m2/ct-rc8"
ok   draft envelope, coverage, units, field visibility
ok   a missing input: rc=1, no document
ok   wrapper: all source units in one document
ok   audit cache: warm output is identical
ok   an empty source root: rc=1, empty stdout
ok   negative: an incomplete S1b fact document is rejected
ok   feature rule table: audit-feature-rules: OK (57 F-IDs, 13 inferred facts, 44 manual)
ok   feature anchors: >=10 inferred F-IDs reconcile with their fixture anchors
ok   the full tree emits the D-070 node kinds
ok   generic instance type exported: Opt_int
ok   generic instance type exported: Iter_int
ct_audit_all: 11 passed, 0 failed
# rc=0

$ sh test/audit/ct_audit.sh "$PWD/.temp/m2/ct-rc8"
ok   Field.type.ct: 7 fields, private, F-44 linked
ok   Parser.h.ct: a document with structs and functions
ok   a missing unit: rc=1, empty stdout
ct_audit: 3 passed, 0 failed
# rc=0

$ sh test/audit/source_audit.sh
ok   selftest H2/H3/H4/H5/H7
ok   H2/H3/H4/H5/H7 findings
ok   clean fixture
ok   diff filters unchanged fixture paths
ok   feature_usage report table
ok   missing facts rejected
source_audit: 6 passed, 0 failed
# rc=0

$ python3 test/docs/check-docs.py
spec pin: skipped (spec not found)
check-docs: OK (7270 relative links in 1026 files, 2545 fragment(s) in 1795 Markdown files, v1.8.1, 11 hard gates, 73 phase status, 8 适用版本 header(s), 2 superseded link(s), 89 signoff(s), 12 briefing item(s), 34 J-6 row(s), 41 stability row(s), 2 compat marker(s), 20 capability row(s), 0 bare CT + 0 bare ct in 257 active file(s), 4 README snippet source(s), 128/128 outline entr(ies), 3 spec line anchor(s) in 3 ledger entr(ies), 66 diagnostic code(s), 694 EN link(s) in 25 English mirror(s))
design window: ok (73/12)
# rc=0
```

独立生成 facts 并复核 S1 计数、S2 baseline、S4 报告：

```console
$ CT_AST="$PWD/.temp/m2/ct-rc8" CT_AUDIT_CACHE_DIR="$PWD/.temp/rev-audit-cache" \
    tools/ct_audit_all.py --json > .temp/rev-facts.json
# rc=0

$ python3 - <<'PY'
import json
d = json.load(open('.temp/rev-facts.json'))
print("schema", d.get("schema"), "schema_version", d.get("schema_version"), "draft", d.get("draft"))
print("coverage", {k: v for k, v in d.get("coverage", {}).items() if k != "note"})
print("units", len(d["units"]))
print("functions", sum(len(u["functions"]) for u in d["units"]))
print("nodes", sum(len(u["nodes"]) for u in d["units"]))
print("locals", sum(len(u["locals"]) for u in d["units"]))
print("calls", sum(len(u["calls"]) for u in d["units"]))
print("features", len(d["features"]))
PY
schema ct-audit/v1 schema_version 1 draft False
coverage {'missing': []}
units 131
functions 3131
nodes 73765
locals 12244
calls 1019
features 57

$ python3 tools/gates/source_audit.py --facts .temp/rev-facts.json
source_audit: 590 H finding(s), 0 over baseline
# rc=0

$ python3 tools/gates/source_audit.py --facts .temp/rev-facts.json --report
...
source_audit: 57 feature row(s)
# rc=0；输出共 59 行 = 表头 1 + F-ID 57 + 汇总 1
```

- `tools/gates/source-audit-baseline.tsv`：文件 179 行 = 表头 1 + 数据 178；数据行合计 590 findings（H2 57、H3 167、H4 82、H5 279、H7 5），当前扫描结果与 baseline 完全一致、`0 over baseline`。
- 计时（同机、当前树）：S1 冷路径 `52.19s`（`--no-cache`），热缓存 `1.84s`；`source_audit.py --facts` 约 `0.30s`。S1 报告的“冷约 53s / 热约 1.8s”成立。
- `docs/planning/s4-feature-usage-report.md` 共 57 条 `F-*` 行；逐行与本次 `--report` 输出的 feature/count/units 比对，无缺失、无多余、无计数差异。

## 2 S1 facts：PASS

- 包装器输出为最终 `ct-audit/v1`：`schema_version: 1`、`draft: false`、`coverage.missing: []`；
- 131 个源单元全覆盖（`.m.ct` 与 `.h.ct` 口径按测试断言）；当前计数与 S1 报告一致（3131 functions / 73765 nodes / 12244 locals / 1019 calls / 57 features）；
- S1 报告列出的负例（缺失输入、空源根、不完整 S1b 文档、feature 规则表与锚点一致性）均有实际失败/拒绝用例，11/11 通过；
- 性能缺口在报告中如实保留，未宣称冷路径达标。复核通过。

非阻塞（P2）：

- `tools/ct_audit_all.py:2` 与 `:18` 的模块 docstring 仍写“S1a … (draft)”和“~48s … not the D-069 target”，与当前最终 schema/实测值不一致，属注释漂移。

## 3 S2 H 规则：FAIL

已核实且不构成扣分的内容：

- baseline 的文件形态（`path<TAB>rule<TAB>count`）、规则集合与总数自洽，重跑 `590 findings / 0 over baseline`；
- `test/audit/source_audit.sh` 的 6 项检查全绿；H1/H6 复用既有 type_level/c-boundary、S5 未接线属于报告已声明的阶段边界，不作为本次失败理由。

**P1-1（阻断）H4 未实现 D-076 的“同一变量”信号，baseline 含可证实的误报。**

- 规范：`docs/decisions/D-076.md:55` 要求“同函数内 `malloc/calloc/realloc` 赋给局部变量，随后 `free` 同一变量”；`docs/planning/feature-audit-rules.md:33` 同样写“指向同一变量”。
- 实现：`tools/gates/source_audit.py:75-87` 只取函数 `body_span` 内的 call 节点，判断“出现过任一分配调用”且“出现过任一 `free` 调用”即报 H4，未比较参数/变量。S2 报告 `docs/planning/s2-source-audit-report.md:12` 已披露“函数体区间保守匹配”，但未把该近似列为未完成项，也没有 decision 豁免 D-076:55。
- 复现：

```console
$ python3 tools/gates/source_audit.py --facts .temp/rev-facts.json 2>&1 >/dev/null | grep 'H4/row_set'
H4/row_set selfhost/ct-ast/symbols/SymbolsTypeText.type.ct:564: manual malloc/calloc/realloc + free in one function; use own/Arena (row_set)
```

对应源码：`selfhost/ct-ast/symbols/SymbolsTypeText.type.ct:561` 为 `p = (char *)malloc(n + 1);`，`:564` 为 `free(rows[i]);`，二者不是同一变量。该条已进入基线 `tools/gates/source-audit-baseline.tsv:171`。按当前实现，S5 接线后的新代码同样会把“分配新块并释放旧行”判成手动 malloc/free 硬红。

**P1-2（阻断）H4 的例外类别未实现。**

- 规范：`docs/decisions/D-076.md:58` 明确例外为 `allocator|ffi|generated|test`。
- 实现：`tools/gates/source_audit.py:75-87` 完全不读取函数注解；H7/H5 的注解解析也没有被 H4 使用。
- 复现：`selfhost/ct-ast/source/Intern.h.ct:248` 的函数带 `ct-free: ffi -- …`，仍被扫描器报出：

```console
$ python3 tools/gates/source_audit.py --facts .temp/rev-facts.json 2>&1 >/dev/null | grep 'H4/ct_internf'
H4/ct_internf selfhost/ct-ast/source/Intern.h.ct:267: manual malloc/calloc/realloc + free in one function; use own/Arena (ct_internf)
```

**P1-3（阻断）H2/H3 的例外同样缺失。**

- 规范：`docs/decisions/D-076.md:48-50`（H3 例外 generated/abi/entry/test）、`:59`（H4 首版不自动判“shim 接管”）；`docs/planning/feature-audit-rules.md:22,28`（H2 opaque 证据、H3 `(path,name)` 登记）。
- 实现：`tools/gates/source_audit.py:61-74` 对 H2 没有 opaque 证据判断、对 H3 直接按 `mutable` 报；`:51-54` 的 `_global_annotations()` 是恒返回空列表的占位。S2 报告与提交信息均未披露这一缺口。
- 影响：在补齐事实字段（opaque/例外登记）或由 REQ/ARCH 另立 decision 接受近似之前，这些规则不能作为“规则实现完成”签收。

**P1-4（阻断）缺“合法代码不红”的规则负例。**

- `test/audit/source_audit.sh` 与 `--selftest` 的 H4 负例只验证“没有 malloc/free 时不红”；没有“同函数内 alloc 与 free 指向不同变量不红”“命中例外类别不红”的负例。D-072 §6 要求升 H 前必须有合法代码不红的负例。缺少这两个负例，正是 P1-1/P1-2 未被测试拦截的原因。

P2：

- `docs/planning/s2-source-audit-report.md:17` 的“590 findings、179 行”与文件总行数一致（含表头），但按 `path<TAB>rule<TAB>count` 计数是 **178 条数据行**，建议写清“179 行（含表头）/ 178 条”。
- `docs/planning/s2-source-audit-report.md:18` 写测试“5/5”；在 S2 提交时确实为 5 项，但 S4 新增 `--report` 用例后当前为 **6/6**，报告未随当前测试数更新。
- S2 报告没有 D-075 §6 / D-074 §4 要求的性能数字；本次实测 `source_audit.py --facts` 约 0.30s（满足 `<1s`），建议补入报告。
- `tools/gates/source_audit.py:92-93` 的 H5 例外用 `tag in ann` 对整段注解（含 reason）做子串匹配；reason 中出现 `generated`/`state_machine` 字样即可误放行真实 `goto`，建议改为解析 `ct-free:` 类别字段。

## 4 S4 R feature_usage：PASS

- `source_audit.py --report` 对本次全量 facts 输出 57 个 F-ID，表头 + 57 行 + 汇总；与 `docs/planning/s4-feature-usage-report.md` 的 57 行逐项一致（feature/count/units 均无差异）；
- `test/audit/source_audit.sh` 覆盖 `--report` 入口与表头；当前实现不因 manual 行 count=0 而省略行。复核通过。

P2：

- `--report` 只遍历 facts 中实际存在的 `features`，不检查是否确有 57 个 F-ID；测试仅用空 features 夹具断言表头（`test/audit/source_audit.sh:57-60`）。当前 S1 包装器固定输出 57 行，因此本次报告结论成立；建议补“缺少 F-ID 时明确失败/或报告完整性断言”的用例。
- S4 commit 说明 S3 W 规则尚未实现；本报告只验证 R 报告，不把 R 报告等同于 S3 完成。

## 5 覆盖范围

- 提交与文件：`git log --oneline` 确认上述 6 个提交；逐项阅读 `tools/ct_audit_all.py`、`tools/audit_feature_rules.py`、`test/audit/ct_audit_all.sh`、`test/audit/ct_audit.sh`、`tools/gates/source_audit.py`、`test/audit/source_audit.sh`、`tools/gates/source-audit-baseline.tsv`、三份 planning 报告；
- 规范/决策：`AGENTS.md` §5.4/§6.4/§8.2/§8.3（及 `docs/spec` §8.2）、D-069/D-070/D-071/D-074/D-075/D-076、三份 battle verdict、`feature-audit-rules.md`、`source-audit-automation.md`、`D-072`；
- 复跑：§1 的四条必跑命令、S1 包装器全量生成、S2 baseline 重扫、S2 `--report`、S1 冷/热计时。

## 6 未覆盖声明

- 未跑 `selfhost/check-all.sh`、`check-seed`、goldens、sanitizers、G7；本次只对交付范围内的测试与审计命令做了定向复跑；
- 未实现 S5 的 G1 接线，故不验证 `tools/check.sh g1` 的新增段落；未实现 S3 W 规则，故不验证 W 规则；
- 未逐条人工判定 590 条 H finding；只审规则算法、baseline 聚合与可复现的代表性误报（H4 `row_set`、`ct_internf`）；
- 性能为单机单次观测，不是 CI 统计；
- 安全深度项（威胁建模、权限/暴露）未做；本次提交对象是只读事实工具、判定脚本与文档，未引入新的外部依赖、网络调用或 C/unsafe 代码。

## 7 主张一致性

| 主张 | 复核方式 | 结果 |
| --- | --- | --- |
| S1 包装器最终 schema v1（`schema_version=1`、`draft=false`、`coverage.missing=[]`） | `ct_audit_all.sh` + 独立 facts 输出 | 已验证 |
| S1 131/131 单元与 3131/73765/12244/1019/57 计数 | 独立 facts 统计 | 已验证 |
| S1 负例（缺失/空根/不完整文档） | `ct_audit_all.sh` 11/11 | 已验证 |
| S1 冷约 53s / 热约 1.8s | `time` 实测 52.19s / 1.84s | 已验证 |
| S2 baseline 590 findings、规则可重扫 | 重扫 `0 over baseline`；178 数据行/179 行文件 | 已验证（行数措辞见 P2） |
| S2 H2/H3/H4/H5/H7 规则已交付 | H2/H3/H5/H7 有检出；H4 与 D-076:55/:58 不符 | **H4 未满足，S2 不通过** |
| S2 H1/H6 复用、S5 未接线 | 报告已声明、代码未重复实现 | 接受为阶段边界 |
| S2 测试 5/5 | S2 提交时为 5 项；当前 6/6 | 历史成立、当前已过期 |
| S4 57 个 F-ID 全列 | 报告 57 行 + `--report` 57 行逐项比对 | 已验证 |
| S4 `--report` 入口可用 | `source_audit.sh` 通过 + 手动运行 rc=0 | 已验证 |

## 8 文档时效

- `stale_docs`：2 份
  - `docs/planning/s2-source-audit-report.md:17-18`：baseline 行数措辞与当前测试数（5/5 → 6/6）；
  - `docs/planning/master-schedule.md:37-40`：S1 仍写“待 REV 复核”、S2 仍写“待 S1”、S4 仍写“待 S3”；本次未在授权范围内改该文件。
- `unverified_claims`：0。已检查的主张均有上述命令或测试对应；S2 H4 的主张不是“未验证”，是被 D-076 与实测源码证伪，列在 P1。
- `docs_without_gate`：1。S2 报告的 H4 规则符合性与例外行为没有负例/门禁覆盖（P1-4）；S1/S4 的核心计数均有可执行断言。

## 9 安全

- 机械项：本次变更路径仅为 `tools/` 下的 Python 审计脚本、TSV 与 `docs/**`；未新增依赖、锁文件、网络调用、二进制或 C/unsafe 代码；未发现凭据或令牌操作。未运行 G7（见未覆盖声明）。
- 深度项：未审。工具以本地 facts JSON 为输入并调用本地 `git diff`，本次未发现新的注入面；不在本次 REV 的验收范围内。

## 10 状态同步与后续

- 本报告写入后：
  - S1 报告状态更新为“REV 复核通过（2026-12-20，见复核报告）”；
  - S4 报告状态更新为“REV 复核通过（2026-12-20，见复核报告）”；
  - `feature-audit-rollout.md` 的 S1、S4 行同步为 DEV 提前交付 + REV 复核通过；
  - S2 报告与 rollout 的 S2 行保留“待 REV 复核”，不签通过；
- S2 后续需：按 D-076 实现 H4 同变量匹配与例外（或由 REQ/ARCH 立 decision 明确接受当前近似），补齐 H2/H3 例外处理、合法代码负例与报告性能数字后重新提交 REV。基线在修正 H4 后应只降不抬。
