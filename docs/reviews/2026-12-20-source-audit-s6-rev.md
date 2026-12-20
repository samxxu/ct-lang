# SOURCE-AUDIT S6 F-44 字段可见性夹具 REV 复核（2026-12-20）

| 项 | 值 |
| --- | --- |
| 复核对象 | `docs/planning/s6-f44-report.md`（`a66aa5d36`）及 F-44 正/负夹具 `test/ast/p73_export.sh`、`test/ast/lang51_export_layout.sh`、`test/audit/ct_audit.sh` |
| 复核基线 | `HEAD = a66aa5d36`（工作区干净，`origin/main` 同步） |
| 环境 | Darwin 27.2.0 arm64；`.temp/m2/ct-c8`（`ct-ast v1.8.1`）；Python 3.15.3 |
| 判定 | **S6 PASS**；无 P0/P1，P2 见 §5 |

本轮只读复核并同步 `docs/**` 状态；未修改 `selfhost/**`、`tools/**`、`test/**`。

## 1 复跑命令与原始输出

```console
$ bash test/ast/p73_export.sh "$PWD/.temp/m2/ct-c8"
OK p73/export (opaque tag + pointer surface, Ct by-value refusal)
# rc=0；real 0.14s

$ bash test/ast/lang51_export_layout.sh "$PWD/.temp/m2/ct-c8"
...
ok   lang51_opaque_field: opaque by-value refused in Ct
...
lang51: 49 passed, 0 failure(s)
# rc=0；real 6.12s

$ sh test/audit/ct_audit.sh "$PWD/.temp/m2/ct-c8"
ok   Field.type.ct: 7 fields, private, F-44 linked
ok   Parser.h.ct: a document with structs and functions
ok   a missing unit: rc=1, empty stdout
ct_audit: 3 passed, 0 failed
# rc=0；real 118.21s（两次单 unit 审计各加载全树，S0/S1 既有口径）

$ python3 test/docs/check-docs.py
spec pin: skipped (spec not found)
check-docs: OK (7284 relative links in 1032 files, ... 73 phase status ...)
design window: ok (73/12)
# rc=0；real 2.98s
```

补充复跑 S1 全量 facts 夹具，用于核对报告第三行的 S1 visibility 主张：

```console
$ sh test/audit/ct_audit_all.sh "$PWD/.temp/m2/ct-c8"
ok   draft envelope, coverage, units, field visibility
...
ok   feature rule table: audit-feature-rules: OK (57 F-IDs, 13 inferred facts, 44 manual)
ok   feature anchors: >=10 inferred F-IDs reconcile with their fixture anchors
...
ct_audit_all: 11 passed, 0 failed
# rc=0

$ python3 - <<'PY'
import json, collections
d = json.load(open(".temp/s6rev-facts.json"))
c = collections.Counter(f.get("visibility")
    for u in d["units"] for t in u.get("types", [])
    for f in t.get("fields", []) or [])
print(d["schema"], d["schema_version"], d["draft"], d["coverage"]["missing"])
print(len(d["units"]), sum(c.values()), dict(c))
print(d["features"]["F-44"])
PY
ct-audit/v1 1 False []
131 2286 {'private': 2286}
{'count': 2286, 'units': 111, 'rule': 'R_FIELD_VIS',
 'fact': 'types[].fields[].visibility', 'inferred': True}
```

## 2 F-44 正/负夹具核对

| 报告主张 | 实测 | 判定 |
| --- | --- | --- |
| `p73_export.sh` 是正例：`pub struct` 混合 `pub`/私有字段 → opaque，头无布局无字段，按值拒绝 | 建 `pub struct Conn { pub int fd; int secret; }`（`p73_export.sh:19-28`），断言头有 `struct lib_Conn;`、无 `struct lib_Conn {`、无 `CT_UNIT_PRIVATE`/`#ifdef`、无字段（`:40-65`）；`.c` 有完整布局（`:67-73`）；定义单元与消费方的按值/`sizeof` 均报 Ct 硬错（`:75-99`） | 成立 |
| `lang51_export_layout.sh` 是负例：不透明布局/私有字段的导出边界 | opaque 头只发 tag、无布局、无字段泄漏（`lang51_export_layout.sh:174-215`）；field/param/local/`sizeof` 与消费方 `sizeof` 五个反射负例均要求固定 Ct 诊断且不得跌到 cc（`:217-272`）；49 项全过 | 成立 |
| coverage TSV F-44 行已映射到正/负夹具 | `test/planning/feature-audit-coverage.tsv:47`：fixture `test/ast/p73_export.sh`、negative `test/ast/lang51_export_layout.sh`、status `candidate` | 成立 |

- 两个夹具正是 F-44 所要求的导出面形态：混合 `pub`/私有字段归为 opaque（正例），
  任何按值穿越导出面与头字段泄漏必须失败（负例）；与 `docs/language-spec.md` §4.11.2 一致。
- 报告列出的输出与实跑一致（p73 的 `OK p73/export` 是实际输出前缀，其余文字完整打印）。

## 3 audit facts visibility 覆盖

- 单 unit 侧：`tools/ct_audit.py:100-133` 把源码扫描器 `tools/field_visibility.py` 的
  字段 `public` 映射为 `visibility: pub|private`；`test/audit/ct_audit.sh:18-28`
  断言 `Field.type.ct` 的 7 个字段全为 private，且 `features` 含 F-44。
  F-44 关联路径为 `Field.type.ct:18` 的 `PH-73` → coverage TSV 的 `p73_export.sh`
  → `feature_index()`（`tools/ct_audit.py:40-58`）。
- S1 全量侧：`tools/audit_feature_rules.tsv:45` 把 F-44 绑定到规则 `R_FIELD_VIS`
  与事实选择器 `types[].fields[].visibility`（实现见 `tools/audit_feature_rules.py:133-135`）。
  独立生成的全量 facts 为 131 units / 2286 字段，F-44
  `count=2286`、`units=111`、`rule=R_FIELD_VIS`、`fact=types[].fields[].visibility`。
- 编译器模型确实按字段 `is_pub` 发射 `"pub"`/`"private"`
  （`selfhost/ct-ast/emit/EntryWriter.h.ct:2057-2062`、`:2135-2140`；
  `selfhost/ct-ast/emit/EmitHeader.type.ct:697-700`）。
- 复核结论：报告第三行的两项主张都成立；其中 “包含 pub/private” 是**值域/事实选择器**
  成立，当前全树没有真实 `pub` 字段样本（2286 个字段全为 private），`pub` 分支由
  `p73_export.sh` 的混合可见性夹具覆盖。措辞精度问题列 P2-1。

## 4 S6 是否需新增编译器行为

**不需要。** F-44 的两种导出形态与 LANG-51 完整布局/opaque 规则已在既有编译器实现并由
`p73_export.sh`、`lang51_export_layout.sh` 守护；S6 的 DEV 提交 `a66aa5d36` 只改
`docs/planning/s6-f44-report.md` 与 `docs/planning/feature-audit-rollout.md`，
没有 `selfhost/**`、`tools/**`、`test/**` 改动。coverage 行的 `candidate` 与夹具映射
早在 `3e489ec74` 已落盘。S6 是既有夹具复核，不是新行为开发，因此不产生新的实现提交。

## 5 分级

**P0：无。P1：无。**

- **P2-1（报告第三行把 S0 与 S1 两层的证据混写）** `test/audit/ct_audit.sh` 是 S0 单 unit
  `ct.audit` schema 夹具；S1 全量 facts 的可见性断言在
  `test/audit/ct_audit_all.sh:48-57` 只对 NodeRef 小根检查取值域（`pub`/`private`），
  全树段并未断言 `types[].fields[].visibility` 或 F-44 计数。当前 2286 个字段全为
  `private`，`pub` 分支没有 live facts 样本。建议报告把 “S1 全量字段 visibility 检查”
  改成 “S1 facts 以 `types[].fields[].visibility` 承载 F-44，值域为 pub/private；当前
  树内 2286 字段均为 private；pub 行为由 p73 编译器夹具覆盖”。不阻断：事实选择器、
  全量数据与编译器发射均已核对。
- **P2-2（D-075 §6 的 DoD 字段不全）** S6 报告未列性能数字；本复核补测：
  p73 0.14s、lang51 6.12s、ct_audit 118.21s（3 个用例，含两次全树模型加载）、
  check-docs 2.98s。另未附红证来源说明；因 S6 无行为改动，不要求新红证，但建议在报告中
  写明沿用 `p73_export.sh`/`lang51_export_layout.sh` 既有红/绿历史。不阻断。
- **P2-3（既有 S0 单 unit 字段扫描器欠报，非 S6 改动）**
  `tools/field_visibility.py` 的 `FIELD_RE` 不识别 `struct Arena *arena;` 这类以
  `struct` 开头的字段类型。复现：
  `python3 -c "import sys;sys.path.insert(0,'tools');from field_visibility import scan;print([(f['name'],f['type']) for f in scan('selfhost/ct-ast/ast/NodeRef.type.ct')[1]['fields']])"`
  输出只有 `[('index', 'int')]`，而 S1 facts 的 NodeRef 有 `arena`、`index` 两个字段。
  全树扫描 1693 字段 vs S1 facts 2286 字段。影响 S0 单 unit `ct_audit.py` 的字段可见性
  报告完整性；S1 全量 facts 走编译器模型，不受影响。S6 报告据此引用 `ct_audit.sh` 时
  宜注明该工具边界。不阻断 S6。

## 6 覆盖范围

- 已读：`AGENTS.md` §5.4/§6.4/§8.2（`docs/spec/ai-coding-workflow.md` §8.2）/§8.3，
  `docs/planning/s6-f44-report.md`，`docs/planning/feature-audit-rollout.md`（§7 S6 行），
  `docs/decisions/D-075.md`，`test/planning/feature-audit-coverage.tsv`，
  `test/ast/p73_export.sh`，`test/ast/lang51_export_layout.sh`，
  `test/audit/ct_audit.sh`、`test/audit/ct_audit_all.sh`，
  `tools/ct_audit.py`、`tools/ct_audit_all.py`、`tools/field_visibility.py`、
  `tools/audit_feature_rules.py`、`tools/audit_feature_rules.tsv`，
  `docs/language-spec.md` §4.11.2，`docs/planning/s0-audit-spike-report.md`、
  `docs/planning/s1-facts-report.md`，`docs/planning/master-schedule.md`。
- 已复跑 §1 全部命令，并独立生成 `.temp/s6rev-facts.json` 核对 F-44 事实与计数。
- 对象提交：`a66aa5d36`（仅 `docs/planning/s6-f44-report.md` + `feature-audit-rollout.md`）；
  夹具与工具文件不在该提交路径内。

## 7 未覆盖声明

- 未跑 `selfhost/check-all.sh`、`check-seed`、goldens、sanitizers、G7；F-44 夹具已覆盖
  LANG-51 的 opaque/完整布局正负例，但本轮未审计 `selfhost/**` 的全部字段级可见性实现。
- 未逐条人工判定全树 2286 个字段的可见性；只核对事实值域与 Field/NodeRef 样本。
- 性能为单机单次观测；`ct_audit.sh` 的 118s 主要来自 S0 架构的两次全树模型加载，
  不纳入 S6 性能门禁。
- 未验证 S5 的 G1 接线（不在 S6 对象）。

## 8 主张一致性

| 主张 | 核对方式 | 结果 |
| --- | --- | --- |
| F-44 正例夹具为 p73 | 实跑 + 读脚本断言 | 已验证 |
| F-44 负例夹具为 lang51 | 实跑 49/49 + 读 opaque 负例 | 已验证 |
| F-44 已映射到 coverage TSV | 读 `feature-audit-coverage.tsv:47` | 已验证 |
| `ct_audit.sh` 输出 3/3 且含 F-44 link | 实跑原始输出 | 已验证 |
| S1 facts 承载字段 visibility 且含 pub/private 值域 | 独立生成 facts：F-44 `count=2286`、选择器 `types[].fields[].visibility`；当前全为 private | 已验证（pub 无 live 样本，P2-1） |
| S6 无需新增编译器行为 | `git show --stat a66aa5d36`；夹具早已存在且全过 | 已验证 |
| check-docs 通过 | 实跑 rc=0 | 已验证 |

## 9 文档时效

- `stale_docs`：2（均为既有、本轮未越界修改）：
  `docs/planning/master-schedule.md:37` S1 行仍写“待 REV 复核”（S1 报告已 REV 复核通过）；
  `docs/planning/master-schedule.md:40` S4 行仍写“待 S3”（S4 报告已 REV 复核通过）。
- `unverified_claims`：0。报告中可核对的夹具、F-44 关联与 S1 visibility 主张均有命令或
  代码证据（P2-1 为措辞覆盖，不是反例）。
- `docs_without_gate`：1。S6 复用既有夹具，没有新增 S6 专属门禁；“S6 已完成”只能由本
  复核报告与台账同步表达。P2-1 的空缺（全树 visibility 断言）也无机械门禁。

## 10 安全

- 机械项：本次只改 `docs/**`；未改产品代码、依赖、锁文件、网络调用、二进制或 C/unsafe
  代码；未发现凭据/令牌操作。未运行 G7（见 §7）。
- 深度项：未审。S6 对象是既有 shell/Python 夹具的复核，未新增加密、认证或外部输入面。

## 11 状态同步

- `docs/planning/s6-f44-report.md` 状态改为 **REV 复核通过**（本报告）；
- `docs/planning/feature-audit-rollout.md` 的 S6 行同步为 REV 复核通过；
- `docs/planning/master-schedule.md` 的 S6（F-44）行同步；
- 本轮提交只含 `docs/**`；`selfhost/**`、`tools/**`、`test/**` 未改。
