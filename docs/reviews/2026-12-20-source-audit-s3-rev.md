# SOURCE-AUDIT S3 W 规则 REV 复核（2026-12-20）

| 项 | 值 |
| --- | --- |
| 复核对象 | S3 W1–W6 与 additive selected-node facts：`96cbe04e4`（W2/W4）、`b4f7613b7`（W1/W3/W5/W6 + `switch.discriminant`/`if.condition`/`while.condition`/`for.header`）；裁决 `ecf38351c` |
| 复核基线 | `HEAD = 62da6a721`；S3 两提交为其祖先。`4fb56b9c5`/`62da6a721` 是并发 session 的 D-60 文档工作，不属于本次对象 |
| 环境 | Darwin 27.2.0 arm64；`.temp/m2/ct-rc8`（`ct-ast v1.8.1`）；Python 3.15.3 |
| 判定 | **S3 PASS**；W1–W6、additive facts、S1 回归与 S2 baseline 均通过；无 P0/P1，P2 见 §5 |

本轮只读复核并同步 `docs/**` 状态；未修改 `tools/**`、`test/**`、`selfhost/**`。

## 1 复跑命令与原始输出

```console
$ sh test/audit/source_audit.sh
ok   selftest H2/H3/H4/H5/H7
...
ok   W2/W4 warnings
ok   W2/W4 negative: lone void*/char* silent
ok   W1/W3/W5/W6 warnings
ok   W1/W3/W5/W6 negative: clean patterns silent
...
source_audit: 14 passed, 0 failed
# rc=0

$ CT_AST="$PWD/.temp/m2/ct-rc8" sh test/audit/ct_audit_all.sh "$PWD/.temp/m2/ct-rc8"
ok   draft envelope, coverage, units, field visibility
...
ok   generic instance type exported: Iter_int
ct_audit_all: 11 passed, 0 failed
# rc=0

$ CT_AST="$PWD/.temp/m2/ct-rc8" CT_AUDIT_CACHE_DIR="$PWD/.temp/rev-s3-cache" \
    python3 tools/ct_audit_all.py --json > .temp/rev3-facts.json
# rc=0；冷路径 real 53.23s；热缓存同 cache real 1.84s，两次 sha256 相同
# schema ct-audit/v1 / schema_version 1 / draft false / coverage.missing []
# 131 units / 3131 functions / 73765 nodes / 12244 locals / 1019 calls / 57 features

$ python3 tools/gates/source_audit.py --facts .temp/rev3-facts.json
source_audit: 571 H finding(s), 0 over baseline
# rc=0；real 0.33s

$ python3 tools/gates/source_audit.py --facts .temp/rev3-facts.json --warn
source_audit: 3842 W finding(s)
# rc=0；real 0.53s；W1 3 / W2 10 / W3 1456 / W4 167 / W5 1271 / W6 935

$ sh test/audit/ct_audit.sh "$PWD/.temp/m2/ct-rc8"
ct_audit: 3 passed, 0 failed
# rc=0

$ python3 test/docs/check-docs.py
check-docs: OK (7279 relative links in 1029 files, ...)
design window: ok (73/12)
# rc=0
```

- 首次 `check-docs` 曾因并发工作报 `docs/planning/task-dispatch-2026-12-13.md`
  的 `rev-review-queue.md` 死链；并发提交 `62da6a721` 已修正，最终全树复跑 OK。
  该文件不在 S3 两提交的路径内，本轮未代改。

## 2 additive facts 与 schema 兼容性

| 节点 | 总数 | 带新增字段 | 字段 |
| --- | ---: | ---: | --- |
| switch | 45 | 45 | `discriminant` |
| if | 16126 | 14510 | `condition` |
| while | 1097 | 971 | `condition` |
| for | 1734 | 1651 | `header` |

- 把 `.temp/rev3-facts.json` 的新增字段剥离后，与 S2 复核期间独立生成的
  `.temp/rev2-facts.json` 做整文档深度比较：**完全相等**；既有字段（call/field/spans、
  S1 计数、features）语义未变。独立生成的重跑也保持 131/3131/73765/12244/1019/57。
- `schema_version` 仍为 1；`docs/planning/s3-source-audit-report.md:27` 已记录
  “新增 selected-node fields 是 additive”。S1 包装器与
  `test/audit/ct_audit_all.sh:82` 固定断言 `schema_version == 1`；本次 REV 接受
  作为 schema-minor 记录的 additive 扩展，不要求修改数值，既有字段语义不变。
- 规则仍在 `tools/gates/source_audit.py` 只读 JSON；编译器未加规则。新增字段来自
  既有 S1b 节点行文本补充路径（`tools/audit_node_fields.py`），未新建
  parser/tokenizer 模块；`_paren_after` 是行内括号文本提取，不是第二套 parser。
  该提取的精度局限见 P2-2。

## 3 W1–W6 规则与正/负例

| 规则 | 当前实现信号 | 正例（夹具） | 负例（夹具） |
| --- | --- | --- | --- |
| W1 | `switch.discriminant`/`if.condition` 含 `.tag` 或 `->tag` | `x.tag` | `plain` |
| W2 | 同 struct/参数表同时有 `void*` 与 fnptr | `Bad`/`f2` | `w24clean` |
| W3 | `return int` 且函数体内 ≥2 if、≥2 return | `f` | `void` 的 `f` |
| W4 | 同 struct/参数表有 `char*` 与 len 命名整型 | `Bad`/`f4` | `w24clean` |
| W5 | `for` span 内出现 subscript | 9–12 内的 subscript | 9–12 外的 subscript |
| W6 | `if.condition` 同时含 `&&` 与 `->` | `p && p->x` | `ok` |

- `test/audit/source_audit.sh` 14/14：W1–W6 每条都有至少一个可失败的负例与正例；
  `--warn` 在阳性夹具上仍 exit 0，不进入 H baseline/退出码路径。
- S3 报告已明确边界：`docs/planning/s3-source-audit-report.md:25` 写明
  W1/W3/W5/W6 为保守启发式、W 只告警不阻断；`:26` 写明未接 G1（S5）、未新增
  baseline。与代码一致：`--warn` 独立分支返回 0，`tools/check.sh` 未接
  `source_audit`。

## 4 S1/S2 回归与性能

- `ct_audit_all.sh` 11/11、`ct_audit.sh` 3/3；S1 facts 计数全部与 S1 报告一致；
  新增字段未改变任何既有字段。
- S2 baseline 扫描：**571 H findings，0 over baseline**；S3 两提交路径不含
  `tools/gates/source-audit-baseline.tsv`，baseline 未抬高。
- 性能：冷路径 53.23s（与 S1 基线约 53s 一致）；热缓存 1.84s；H 扫描 0.33s、
  W 扫描 0.53s，均 <1s；`--warn` 不触发额外编译。

## 5 分级

**P0：无。P1：无。**

- **P2-1（W1 实际树误报）** 当前全树 3 条 W1 全是非 ADT tag：
  `selfhost/ct-ast/pkg/Pkg.h.ct:645`（`snprintf(r->tag, ...)`）、
  `selfhost/ct-ast/pkg/PkgGit.type.ct:408`（字符串字面量 `"%s/.ct-pkg.tags"`）、
  `selfhost/ct-ast/pkg/PkgInstall.type.ct:1294`（`strcmp(r->tag, "-")`）。
  `PkgRec.tag` 是 `const char*` 包标签，不是 ADT 变体 tag。报告已披露 W1 依赖
  tag 字段名（`:25`），且 warn-only/未接 G1，故不阻断；建议后续先按接收者类型/
  字面量去除收紧，再进入 D-072 采样。
- **P2-2（additive condition 提取在同行嵌套 if 上取错）**
  `tools/audit_node_fields.py:62-68` 用 `line.find(keyword)` 而非节点
  `span.col`。同一行多个 `if` 时，内层节点会拿到外层条件：如
  `selfhost/ct-ast/emit/EmitHeader.type.ct:180` 的内层 if（span col 29，真实条件
  `n->a > 0`）在 facts 中 `condition` 为外层 `n->b > 0`；共 10 个节点受影响，
  当前不触发任何 W1/W6 finding（已核对 0 条）。影响限于新字段精度，建议用
  `span.col` 定位或按出现序号去重。
- **P2-3（W 规则豁免未实现/未在报告列明）** 规则规格中的 W1 分支数/C 边界、
  W2 callback/ABI、W3 C ABI、W4 C 边界、W5 索引/原地修改、W6 C 边界豁免均未
  实现。当前 W2 的 10 条多为 `ParseSupport.h.ct:76` 等 hook/ABI 表，落在 W2 的
  callback/ABI 例外语义内；报告只把 W1/W3/W5/W6 标为启发式，未列豁免缺口。
  warn-only 下不阻断，建议补报告边界并按 D-072 采样后再评估收紧。
- **P2-4（新增字段覆盖口径未披露）** 多行条件未被行内提取覆盖（if 14510/16126、
  while 971/1097、for 1651/1734），属欠报而非误报；报告未给出覆盖率口径。
  建议在 S3 报告或后续 schema-minor 记录中补“覆盖率/仅单行条件”说明。
- **P2-5（流程观察）** `battle/s3-w-facts-gap/closed.md:9` 的 ADR 仍为未登记
  占位（指向不存在的 `docs/decisions/D-<n>.md`）；这是 battle 归档流程遗留，
  不在 S3 两提交路径内，建议 EDITOR 按 §7.12 补登记或注明由哪条 decision 承接。

## 6 覆盖范围

- 已读：`AGENTS.md` §5.4/§6.4/§8.2（`docs/spec/ai-coding-workflow.md`）/§8.3，
  D-069/D-070/D-071/D-072/D-074/D-075/D-076，`docs/planning/feature-audit-rules.md`，
  S1/S2/S4/S3 报告，S1/S2 复核报告，`battle/s3-w-facts-gap/{question,claim,counter,verdict,closed}.md`，
  `tools/gates/source_audit.py`、`tools/audit_node_fields.py`、`tools/ct_audit_all.py`、
  两份 audit 测试脚本、`tools/gates/source-audit-baseline.tsv`、
  `docs/planning/feature-audit-rollout.md`、`docs/planning/master-schedule.md`。
- 已复跑 §1 全部命令，并独立生成 facts、剥离新增字段做旧/新整文档比较、逐类
  统计 W finding 与 P2 样本。
- 对象提交路径：`96cbe04e4`（`source_audit.py`/测试/报告/rollout）、
  `b4f7613b7`（`audit_node_fields.py`/`source_audit.py`/测试/报告/rollout）；
  未改动 `tools/gates/source-audit-baseline.tsv`。

## 7 未覆盖声明

- 未跑 `selfhost/check-all.sh`、`check-seed`、goldens、sanitizers、G7；未验证 S5
  的 `tools/check.sh g1` 接线（不在 S3 对象）；未逐条人工判定 3842 条 W finding，
  只对 W1 全部 3 条与 W2 hook 样本做了源码核对；性能为单机单次观测。
- W 规则的 callback/ABI/C 边界等豁免当前代码未实现，因此没有对应夹具可跑
  （P2-3），不把“未报”当作“已豁免”。

## 8 主张一致性

| 主张 | 核对方式 | 结果 |
| --- | --- | --- |
| W1–W6 已实现为 warn | 14/14 夹具；W 扫描 3842 条；`--warn` rc=0 | 已验证 |
| 新增 `switch.discriminant` / `if.condition` / `while.condition` / `for.header` | facts 逐类统计 | 已验证 |
| 既有字段语义不变 | 剥离新增字段后与 `.temp/rev2-facts.json` 深度相等 | 已验证 |
| schema 与 S1 兼容 | `schema_version 1`；S1 夹具 11/11 | 已验证（P2-4 覆盖口径待补） |
| S1 计数未破坏 | 131/3131/73765/12244/1019/57 | 已验证 |
| S2 baseline 0 over | `571 H finding(s), 0 over baseline` | 已验证 |
| 性能 <1s | H 0.33s / W 0.53s；冷 53.23s、热 1.84s | 已验证 |
| S3 未接 G1（S5） | 报告 `:26`；`tools/check.sh` 未接 source_audit | 已验证 |
| 规则只在 source_audit 读 JSON、无新 parser | 代码检查；`audit_node_fields` 仅行文本补充 | 已验证（P2-2 精度局限） |
| W1 仅启发式 | 全树 3 条 W1 样本均非 ADT tag | 已验证（P2-1） |

## 9 文档时效

- `stale_docs`：1。`docs/planning/master-schedule.md:37` 的 S1 行仍写“待 REV 复核”
  （S1 已复核通过，属既有未同步；本次未越界修改）；S3 行本次同步。
- `unverified_claims`：0。上表主张均有命令或测试对应。
- `docs_without_gate`：1。W 规则豁免（P2-3）没有夹具/门禁覆盖；W1 的真实树误报
  （P2-1）也无机械门禁，只能靠 D-072 人工采样。

## 10 安全

- 机械项：变更路径仅为 `tools/` 的 Python 审计脚本、`test/` 的 shell 测试与
  `docs/**`；未新增依赖、锁文件、网络调用、二进制或 C/unsafe 代码；未发现
  凭据/令牌操作。未运行 G7（见 §7）。
- 深度项：未审。工具输入为本地 facts JSON 并调用本地 `git diff`，本次未发现新的
  注入面；不在本次 REV 验收范围。

## 11 状态同步

- `docs/planning/s3-source-audit-report.md` 状态改为 **REV 复核通过**（本报告）；
- `docs/planning/feature-audit-rollout.md` 的 S3 行同步为 REV 复核通过；
- `docs/planning/master-schedule.md` 的 S3 行同步；
- 本轮提交只含 `docs/**`；`tools/**`、`test/**`、`selfhost/**` 未改。
