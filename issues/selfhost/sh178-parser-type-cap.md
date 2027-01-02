---
id: SH-178
title: "B6b-1：Parser 方法 17 > pinned 14（type-cap 红）"
status: verified
area: selfhost
severity: P1
opened: 2026-12-12
confirmed-by: REV `review-p42`（S0-07）
---

# SH-178 · `Parser` 方法数超出 pin

## 来源

B6b 三条容量红之一：[oo-pre-reds.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-pre-reds.md) #2、[D-087](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-087.md) §9.2、[任务板](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-task-board.md) S0-07。
决定口径：采用结构拆分 / companion，不接受 baseline 放宽（[pre-reds](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-pre-reds.md)）。

## 复现（HEAD `c38f415f7`）

```console
$ python3 tools/type_cap_report.py --type Parser
Parser fields=6 methods=17 baseline=14 delta=+3

$ python3 tools/type_cap_report.py --check; echo rc=$?
type_cap_report: FAIL: grammar/Parser: methods 17 > pinned 14 (only-down)
...
type_cap_report: FAIL (5 violation(s), 71 pinned type(s))
rc=1
```

## 计数与位置

| 项 | 值 |
| --- | --- |
| 定义 | `selfhost/ct-ast/grammar/Parser.h.ct:452` `pub struct Parser` |
| 当前 / pinned | methods **17** / **14**；fields 6（无变化） |
| baseline 行 | `tools/gates/type-cap-baseline.tsv:24`：`grammar	Parser	host	6	14` |
| baseline 锚 | 同文件头 `# baseline: e44dbb24a`（不是最后一次改该 TSV 的提交） |

方法面 17 个，分布在 7 个 impl（行号取 `p85_inventory`）：

| impl（起始行） | 方法数 |
| --- | ---: |
| `impl Parser`（486） | 1（`get`:487） |
| `impl ParseOps for Parser`（4687） | 6（`parse_pat_arg`:4696、`pp_line_check`:4803、`strict_call_check`:4894、`strict_proto_check`:4921、`parse_program`:4941、`parse_func`:5056） |
| `impl ParseParamsOps for Parser`（5288） | 3（`parse_params`:5301、`parse_record_body`:5512、`record_line_allows_cycle`:5551） |
| `impl ParseRecordDeclOps for Parser`（5582） | 2（`parse_record_def`:5589、`parse_enum_def`:5826） |
| `impl ParseTypedefOps for Parser`（6034） | 2（`parse_typedef`:6037、`parse_trait`:6254） |
| `impl ParseImplDeclOps for Parser`（6414） | 2（`parse_impl`:6417、`parse_impl_inherent`:6698） |
| `impl ParseImplInstOps for Parser`（6920） | 1（`parse_impl_inst`:6928） |

## 增长来源（pin 之后、合法 fix）

`pp_line_check`、`strict_call_check`、`strict_proto_check` 由 `0ce3280a4`（SH-158，2026-12-11，strict C 边界）加入，
晚于 pin `e44dbb24a`：

```console
$ git diff e44dbb24a..HEAD -- selfhost/ct-ast/grammar/Parser.h.ct | grep '^+.*check('
+    int  pp_line_check(void);
+    int  strict_call_check(void);
+    int  strict_proto_check(void);
```

即 14 + 3 = 17。**这不是 OO 重构新增的方法**，而是 fix 扩大方法面的样本；`only-down` 对任何后续 fix 都不设出口，本条按 pre-reds 决定走拆分，而不是 `--write-baseline`。

## 拆分建议（推荐）

把三个 strict 边界检查整体提取为 companion `ParseStrict`（3 方法 ≤ CAP 12）：

- `ParseStrict`：value，1 字段 `struct Parser *p`（与 `ct_ParseDecl`（`Parser.h.ct:464`）同款回指 host，沿用 R3-2 先例）；
- 迁入：`pp_line_check`:4803、`strict_call_check`:4894、`strict_proto_check`:4921；
- 结果：`Parser` 17 − 3 = **14 = pinned**；`ParseStrict` 3 方法 / 1 字段，均 ≤12，无需新 pin；
- 不选的两条路：
  - 并入 `ct_ParseState`：它是 `row`（`keep-row`），给 row 加方法即新红；
  - 并入 `ct_ParseDecl`：它已有 12 方法，+3 = 15 > CAP 12。

登记：新类型要同时进 `module.toml` 的 `types`、`selfhost/types.tsv`、`docs/design/oo-type-spec.tsv`；
若与 `Parser` 同文件，按 unit-name lint 在文件头注明其为 `Parser` 的附属记录。

## 验收（清零后）

```sh
python3 tools/type_cap_report.py --type Parser   # methods <= 14，delta <= 0
python3 tools/type_cap_report.py --check         # 输出中不再有 grammar/Parser 行
bash selfhost/check-ast.sh                       # 0 failed
```

## 依赖与风险

- `Parser` 是 `host`，无 kind 变更，不需要 baseline amend；新 companion 低于 CAP 也不触发新 pin。
- 提取只搬函数、不改 strict 语义；SH-158 的夹具（`check-ast` 内）是回归判据，行为必须不变。
- 一次提交只含 `Parser.h.ct` + 新类型登记 + 文档；可单独 `git revert`。

## 关联

- 同族：[SH-152](sh152-type-level-oo-gate.md)（类型级对象边界）、[SH-126](sh126-selfhost-large-unit-split-backlog.md)（大单元拆分）。
- 上游：[D-087](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-087.md) §9.2、[pre-reds](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-pre-reds.md)、[任务板](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-task-board.md)。
- 来源修复：`0ce3280a4`（SH-158）。

## 盘点（2026-12-14，S7-02 前置输入）

- 现状：`grammar Parser host` 计数 6/38 = pinned（S3-03 并入 21 static 后重钉的现状位）。
- 收缩路径已解锁：SH-182③（static-call 接收者物化，`sh182-p3` 分支全链验中）落地后，
  按 `deviation: s3-static-on-host` 收敛条款把 Parser 系 21 个 static-on-host 转实例
  （跨单元调用 `grammar::Parser::ct_parse_*()` → 局部绑定 `p->ct_parse_*()`，r3 形态），
  再走本卡结构收缩；SH-179/180 同路径。
- 纪律：转实例批先于本卡；pin 只随实际计数下调，禁止先删后补。

## 处置（DEV，2026-12-14/15，批 1 完成；卡保持 open——批 2/3 待做）

- **批 1（v1.7.16，`b2c6dd422` 红 → `84854663e` 绿）**：5 个零 `self->` 依赖
  `pub static` 整迁新单元 `grammar/ParseUtilOps.h.ct`（0 字段 host，SH-207
  初裁归 host），方法面 38→33 = pin。备料 §1 两处误测随批更正
  （edges 实测 24 行非 4053；out/check 家族 owner 为 ParseBody/ParseGeneric），
  详见 [DDR ParseUtilOpsRows1](../../docs/design/ddr/ParseUtilOpsRows1.md)。
- **批 2/3（后续占 PATCH）**：6 个 parse trait 块（ParseOps/Params/Record/
  Typedef/ImplDecl/ImplInst）重宿主——真实 OO 手术（每块 87–242 个 `self->`，
  companion 持 `struct Parser *` 改写），按 M0 裁定 §5 方向推进至 ≤20。
- 验证（批 1）：不动点逐字节、ir 17/17、check-seed 两轮、oo-gates 4/4、
  全量 check-ast 1897/0/6、终链 check-all 见随批记录。

## 处置（DEV，2026-12-15/16）—— Parser 容量已收口

**批 1**（`84854663e`）：5 个零 `self->` 的 `pub static` 迁 `grammar/ParseUtilOps.h.ct`，
Parser 38 → 33。

**批 2**（`236b1fd4b`，红 `4dd04a463`）：battle `s702-parser-batch2` 裁定 B ——
`impl Parser` 块（`Parser.h.ct:516-603`，88 行）全是 16 个 `ct_parse_*` 透传包装，
55 个调用点（`cli/Driver.h.ct` 23、`grammar/ParseUnit.h.ct` 32）的接收者都是
`struct Parser *p = Parser::get()` 局部变量，整块删除、调用点直达目标：
**Parser 33 → 17**。

```console
$ python3 tools/type_cap_report.py --type Parser
Parser fields=6 methods=17 baseline=33 delta=-16
$ bash test/gates/s702_parser_wrappers.sh
4/4 ok, rc=0
$ bash selfhost/check-ast.sh
== summary: 1898 passed, 0 failed, 6 skipped ==
```

pin 33 未动（D-090 只降不升，禁 `--write-baseline`），实测 17 **≤ 20 达标**。
DDR：`docs/design/ddr/ParserWrappersRows1.md`。

**未做**：批 2/3 原计划的 6 个 parse trait 块重宿主。在 17 ≤ 20 已达标的前提下，
这些属于「更彻底但非必要」的重构，登记为后续可选工作。编译器侧
「固有 impl 无方法前向声明」的限制见 SH-213/SH-214。

## REV 复核（2026-12-16）

```console
$ python3 tools/type_cap_report.py --type Parser
Parser fields=6 methods=17 baseline=33 delta=-16
$ bash test/gates/s702_parser_wrappers.sh
ok   no ct_parse_* wrapper left on Parser
ok   no ->ct_parse_* call site left
ok   Parser methods 17 <= 20
ok   type-cap --check green
rc=0
$ python3 tools/type_cap_report.py --check
type_cap_report: OK (84 pinned type(s), 40 over-cap behaviour type(s), 36 row-with-methods type(s), 0 removed)
rc=0
```

`git merge-base --is-ancestor 4dd04a463 236b1fd4b` → 真（夹具 37 行先入库）；
`84854663e` 触 `grammar/ParseUtilOps.h.ct` / `Parser.h.ct`，`236b1fd4b` 删
`grammar/Parser.h.ct` 88 行并改 `cli/Driver.h.ct`、`grammar/ParseUnit.h.ct` 调用点。

判定：`verified`。17 ≤ 20 达标；`baseline=33` 是批 1 下调后的 pin（only-down，
未放宽）。全量 `check-ast` 未由 REV 重跑（DEV-recorded）。
