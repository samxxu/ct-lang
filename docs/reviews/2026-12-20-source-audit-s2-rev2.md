# SOURCE-AUDIT S2 二次 REV 复核（2026-12-20）

| 项 | 值 |
| --- | --- |
| 复核对象 | S2 H 规则修正（`6646b17de`）与 S1 P2 docstring |
| 复核基线 | `HEAD = 6646b17de`；工作区另有未跟踪的 `battle/s3-w-facts-gap/`，不属于本次对象 |
| 上一轮 | [2026-12-20-source-audit-s1-s2-s4-rev.md](2026-12-20-source-audit-s1-s2-s4-rev.md)（S1 PASS / S2 FAIL / S4 PASS） |
| 环境 | Darwin 27.2.0 arm64；`.temp/m2/ct-rc8`（`ct-ast v1.8.1`）；Python 3.15.3 |
| 判定 | **S2 PASS（P1-1…P1-4 全部关闭）；S1 P2 已修；S1/S4 维持 PASS** |

本轮只读复核并同步状态文档；未修改 `tools/**`、`test/**`、`selfhost/**`。

## 1 复跑命令与原始输出

```console
$ sh test/audit/source_audit.sh
ok   selftest H2/H3/H4/H5/H7
ok   H2/H3/H4/H5/H7 findings
ok   clean fixture
ok   diff filters unchanged fixture paths
ok   feature_usage report table
ok   missing facts rejected
ok   H4 negative: alloc p + free other variable is silent
ok   H4 negative: ffi exception is silent
ok   H2/H3 negative: opaque/allow annotations are silent
ok   H5 negative: reason text does not exempt
source_audit: 10 passed, 0 failed
# rc=0

$ CT_AST="$PWD/.temp/m2/ct-rc8" CT_AUDIT_CACHE_DIR="$PWD/.temp/rev-audit-cache" \
    python3 tools/ct_audit_all.py --json > .temp/rev2-facts.json
# rc=0，1.81s（热缓存）；schema ct-audit/v1、schema_version 1、draft false、
# 131 units / 3131 functions / 73765 nodes / 57 features

$ python3 tools/gates/source_audit.py --facts .temp/rev2-facts.json
source_audit: 571 H finding(s), 0 over baseline
# rc=0；stderr 571 行，按规则 H2 57 / H3 167 / H4 63 / H5 279 / H7 5

$ python3 tools/gates/source_audit.py --facts .temp/rev2-facts.json 2>&1 >/dev/null | \
    grep -E 'H4/(row_set|ct_internf)'
# 无输出（上一轮两条 H4 误报均消失）

$ python3 test/docs/check-docs.py
spec pin: skipped (spec not found)
check-docs: OK (7270 relative links in 1026 files, 2545 fragment(s) in 1795 Markdown files, v1.8.1, 11 hard gates, 73 phase status, 8 适用版本 header(s), 2 superseded link(s), 89 signoff(s), 12 briefing item(s), 34 J-6 row(s), 41 stability row(s), 2 compat marker(s), 20 capability row(s), 0 bare CT + 0 bare ct in 257 active file(s), 4 README snippet source(s), 128/128 outline entr(ies), 3 spec line anchor(s) in 3 ledger entr(ies), 66 diagnostic code(s), 694 EN link(s) in 25 English mirror(s))
design window: ok (73/12)
# rc=0
```

- 独立生成的 `.temp/rev2-facts.json` 与上一轮 `.temp/rev-facts.json` 的 sha256 相同（`8b60f4ee…`），输入一致，行为差异只来自本轮代码修正。
- baseline `tools/gates/source-audit-baseline.tsv`：174 行 = 表头 1 + 数据 173；数据行合计 571。相对上一轮 590，`git diff 299a42b98 6646b17de` 只出现下降/删除（H4 82→63），无抬高。
- `source_audit.py --facts` 实测约 0.345s（满足 D-074 `<1s`）。

## 2 P1 逐条关闭判定

### P1-1 H4「同一变量」—— 关闭

- `_h4_vars()` 现在只在“函数声明的局部变量名同时出现在 alloc 赋值行与 free 调用行”时计入交集；`findings()` 只在交集非空且 free 行命中该名字时报一条 H4（`tools/gates/source_audit.py:98-121`、`:144-161`）。
- 上一轮的 `H4/row_set selfhost/ct-ast/symbols/SymbolsTypeText.type.ct:564` 已消失，baseline 中该文件的 H4 行已删除。
- 对当前 facts 的全部 63 条 H4 做独立脚本核查：每条都能在函数 locals 中找到同名 alloc/free；未出现 `->`/`.` 字段赋值或 `free(p->field)` 形态。当前树无残留的“不同变量”误报。

### P1-2 H4 例外 —— 关闭

- `_categories()` 解析 `ct-free:` 后的类别字段（不再对整段注解/ reason 做子串匹配），`H4_EXEMPT = allocator/ffi/generated/test`（`tools/gates/source_audit.py:34-35`、`:55-61`、`:145`）。
- facts 中 `selfhost/ct-ast/source/Intern.h.ct` 的 `ct_internf` 注解为 `['ct-free: ffi']`；`H4/ct_internf` 已消失，baseline 中 `Intern.h.ct` 的 H4 由 3 降到 2。

### P1-3 H2/H3 例外 —— 关闭

- H2 支持 `ct-audit: opaque` 与 `ct-audit: allow H2`（`_allowed`，`tools/gates/source_audit.py:79-88`）；H3 支持 `ct-audit: allow H3` 与 generated/abi/entry 路径例外（`:91-95`、`:138-143`）。
- `test/audit/source_audit.sh` 的 `H2/H3 negative` 用例通过；独立合成路径检查：generated 路径的 mutable global 不报 H3，普通路径仍报。
- 非阻断残留（P2）：`docs/decisions/D-076.md:50` 的 H3 例外还列了 `test`，而 `docs/planning/feature-audit-rules.md:28` 与当前 `_path_exempt` 只写 generated/abi/entry。S2 审计范围 `selfhost/ct-ast/**` 不含 test 路径（131 个单元中 generated/abi/entry/test 路径组件均为 0），当前无误报；建议 REQ/ARCH 对齐两份文档，或在范围扩大前把 `test` 补进 `_path_exempt`。`(path,name)` 登记与 5 字段豁免校验仍留待 S5，与 S2 报告的边界声明一致。

### P1-4 合法代码负例 —— 关闭

- 本轮 10 项测试全绿；负例覆盖 H4 不同变量、H4 ffi 例外、H2 opaque/H3 allow 注解、H5 reason 文本不豁免；`--selftest` 另含 `state_machine` goto 与正常 struct 负例。

## 3 S1 P2 docstring

- `tools/ct_audit_all.py:2` 已改为 `S1: ... final wrapper`；`:18` 已改为引用 S1 报告的冷约 52s / 热约 1.8s，并保留“冷路径仍高于 D-069 <5s”。与复核实测一致，S1 P2 关闭。

## 4 其他非阻断观察（P2）

1. H4 仍采用“call 行文本匹配”的保守近似（报告已披露）：理论上若函数存在同名局部 `p`，`s->p = malloc(...)` 会被当成给 `p` 赋值；当前 63 条中 0 例。建议 S5 接线时随 diff 口径一起收紧。
2. `test/audit/source_audit.sh:16-33` 的 `H2/H3/H4/H5/H7 findings` 夹具函数未带 `locals`，该 CLI 用例实际不会触发 H4；H4 正例由 `--selftest` 覆盖。建议补一个带 `locals` 的 CLI H4 正例。

## 5 状态同步

- `docs/planning/s2-source-audit-report.md` 状态改为 REV 复核通过；
- `docs/planning/feature-audit-rollout.md` 的 S2 行同步为 REV 复核通过；
- `docs/planning/master-schedule.md` 的 S2 行同步；
- 首轮报告 [2026-12-20-source-audit-s1-s2-s4-rev.md](2026-12-20-source-audit-s1-s2-s4-rev.md) 不改写。

## 6 覆盖范围与未覆盖声明

- 已读上一轮复核报告、S2 报告、D-071/D-072/D-076、`feature-audit-rules.md`、两份 battle verdict、`source_audit.py` 全文、baseline、测试脚本与两份 fixture、`tools/ct_audit_all.py` docstring；
- 已复跑 §1 全部命令，并独立生成 facts、以独立脚本核查全部 63 条 H4；
- 未跑 `selfhost/check-all.sh`、`test/audit/ct_audit_all.sh`、`test/audit/ct_audit.sh`、G7、sanitizers、goldens；未逐条人工判定除 H4 外的 508 条 finding；S5 的 `tools/check.sh g1` 接线不在本轮对象。
