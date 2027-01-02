# OO S0 冻结复核（第三轮，REV，2026-12-12）

> 复核人：`review-p42`（REV，独立于 DEV/ARCH）
> 复核对象：S0-01…S0-07（[任务板](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-task-board.md) §2）；上轮报告：[rev2](2026-12-12-oo-s0-freeze-rev2.md)
> 取样：HEAD `5310ba6ca`（2026-12-12 08:08，`docs(oo): S0-06 raw 口径可复现，同步 6 红/37 名`）；工作树干净。
> 边界：只读源码与命令输出；只写本报告、D-087 §10 签收段与任务板 S0-08；未改 selfhost/tools；未 bump/tag/push。
> 结论：**S0 冻结通过（REV 复核）**。rev2 的唯一阻断项（S0-06 §6 计数不可复现）已解除；S0-01…S0-07 逐项通过。残留 2 项记录性更正（任务板 S5.5-02 的 90、D-087/oo-pre-reds 的 5/6 未补全），不阻断 S0.5，见 §3。

## 1 逐项结论

| ID | 判定 | 证据摘要 |
| --- | --- | --- |
| S0-01 | **通过** | HEAD/TSV sha/556 行/21 列/6 条 type-cap/check 输出齐；粘贴仍略去 `type_cap_report:` 前缀与 rc（§3.2-c） |
| S0-02 | **通过** | 8 行、0 空项；第 2/7 行仍为描述性命令（§3.2-d） |
| S0-03 | **通过** | 21 列含 `ddr`/`ddr_signed`；38 排除 `-`、517 空；schema/checker 入库；selftest 10 例 |
| S0-04 | **通过** | 两个 checker 入库；view `--check` rc1（141 写穿为 S1 前预期红）；naming `--check` rc0；selftest 8/9 例 |
| S0-05 | **通过** | 7 卡均有冻结日期/签字/锚点/验收/回滚；B5.5 已改为 37 名/464 次 |
| S0-06 | **通过** | §6 计数命令复跑 `464 37`（8 对 marker 文本配对）；§7 baseline 510 数据行 + 1 表头；§8 四条负例；§9 normative |
| S0-07 | **通过** | SH-178/179/180 已入库，`status: open`，file:line/复现/验收命令齐 |

## 2 修复验证

### 2.1 S0-06 §6 计数命令（rev2 阻断项）

`docs/design/oo-naming-abi.md:88` 新增命令，本席原样复跑并加 `pairs` 计数：

```console
$ python3 - <<'PY'
import re, glob, collections
names = collections.Counter(); pairs = 0
for p in glob.glob('selfhost/ct-ast/**/*.ct', recursive=True) + glob.glob('lib/core/**/*.ct', recursive=True):
    s = open(p, encoding='utf-8').read()
    for m in re.finditer(r'#ct-raw(.*?)#ct-endraw', s, re.S):
        pairs += 1
        for n in re.findall(r'\bct_[A-Za-z0-9_]+', m.group(1)):
            names[n] += 1
print(sum(names.values()), len(names), pairs)
PY
464 37 8
```

- 输出与文档“源内配对块 8 个、37 个 C 名、464 次出现”一致；rev2 的“计数不可复现”阻断解除。
- **口径说明（非阻断）**：该命令的 8 对是 `#ct-raw`/`#ct-endraw` **marker 文本配对**，其中 5 对在 `Parser.h.ct`（含 `:725`→`:4848` 的 176022 字符跨度），不是 8 个实际 `#ct-raw` 代码块；`grep -n '^#ct-raw'` 仍为 0。464/37 是可复现的“marker 文本间 C 名清单”，37 个名字在源码中均存在，表与规则可用于 S5.5；建议 §6 把“配对块”改为“marker 文本配对”，并在 S5.5 前补一次实际 raw 区域扫描。

### 2.2 S0-06 §7 baseline 计数

```console
$ wc -l docs/design/oo-cname-abi-baseline.tsv
511
$ awk 'NR>1' docs/design/oo-cname-abi-baseline.tsv | wc -l
510
$ diff <(awk -F'\t' 'NR>1 {print $1"\t"$2}' docs/design/oo-cname-abi-baseline.tsv | LC_ALL=C sort) \
       <(awk -F'\t' 'NR>1 && $6!="-" {print $5"\t"$6}' docs/design/oo-type-spec.tsv | LC_ALL=C sort); echo diff_rc=$?
diff_rc=0
```

`oo-naming-abi.md:150` 已改为“510 行数据 + 1 行表头（517 存活类型中 `c_name` 非 `-` 的 510 行）”，与实测一致；ABI 逐行 diff 为空。

### 2.3 S0-05 B5.5 与任务板

```console
$ grep -n "raw C 名\|90 处" docs/planning/oo-batches/B5.5-cname.md
13:- 范围：`#c-name` parser/emitter、37 个 raw C 名 / 464 次映射、ABI baseline
$ grep -n "S5.5-02" docs/planning/oo-task-board.md
120:| S5.5-02 | emitter/90 raw 映射 | DEV | C 名对照 |
```

B5.5 卡已改为 37 名/464 次；任务板 S5.5-02 **仍为 90**（见 §3.1）。

### 2.4 其余项复跑（新 HEAD 未改这些路径）

```console
$ git rev-parse HEAD
5310ba6ca9ac39daace1aede87a272543d6c4c4e
$ shasum -a 256 docs/design/oo-type-spec.tsv
2aa8a31e187163c49b58811e3768d4a7ca934d9e5dc3cbacd852688bda9f32c7  docs/design/oo-type-spec.tsv
$ wc -l docs/design/oo-type-spec.tsv ; head -1 … | tr '\t' '\n' | wc -l
556
21
$ python3 tools/type_cap_report.py --check ; echo rc=$?
… 6 条（AmalgamTrim / Parser / LowerSession / PkgInstall / ct_OwnDecl / ct_OwnType）
type_cap_report: FAIL (6 violation(s), 71 pinned type(s))
rc=1
$ python3 tools/check-oo-view.py --check ; echo rc=$?
oo-view: FAIL const_views=0 mutable_views=0 legacy_accessors=6 view_writes=141 host_writes=84 view_method_calls=0
rc=1
$ python3 tools/check-naming.py --check ; echo rc=$?
naming: OK ct_lower=48 ct_upper=337 non_ct_snake=0 ct_unique=323 target_non_pascal=0 target_ct=0 ns_behavior=0 directive_bad=0 directive_duplicate=0 directive_orphan=0 directive_mismatch=0 c_name_directives=0
rc=0
$ python3 tools/check-oo-ddr.py --report ; echo rc=$?
oo-ddr: covered=0 excluded=38 deleted=34 phantom=4 signed=0 missing_ddr=517 missing_file=0 missing_signed=0 bad_section=0 bad_class=0 bad_cname=0 owner_dash=335 c_name_dash=7 excluded_with_ddr=0
rc=0
$ python3 tools/check-oo-ddr.py --selftest | tail -1
check-oo-ddr selftest: ok (10 cases)
$ python3 tools/check-oo-view.py --selftest | tail -1
check-oo-view selftest: ok (8 cases)
$ python3 tools/check-naming.py --selftest | tail -1
check-naming selftest: ok (9 cases)
$ python3 test/docs/check-docs.py | tail -2
check-docs: OK (…)
design window: ok (73/12)
$ python3 tools/check-battle.py oo-refactor-1 | tail -2
  rounds: 1/3
  PASS (0 errors, 0 warnings)
```

- S0-02：`rows=8 empty=0`；S0-05：7 卡六个冻结字段各 1 次命中；S0-07：三 issue 均 `status: open`。
- S0-03 的 `ddr`/`ddr_signed`：`excluded=38 dash=38 live=517 empty=517`。
- 6 条 type-cap 红与 S0-01 冻结记录一致；view 141/84 为 S1 前预期红；naming 48/337/323 与附录口径一致。

## 3 残留更正（不阻断 S0.5，须在 S0.5-01 前完成）

### 3.1 任务板 S5.5-02 仍为 90

`docs/planning/oo-task-board.md:120`：`emitter/90 raw 映射`。lead 的修复说明称“任务板 90→37 名”，但本提交未改该行；B5.5 卡已改 37。建议改为 `emitter/37 raw 名映射（见 S0-06 §6）`。

### 3.2 D-087/oo-pre-reds 的 5→6 未补全

```console
$ grep -n "5 条\|6 条\|5 violations\|6 violations" docs/decisions/D-087.md
33:| B6 前置红 | 6 条 type-cap 红先修；…
100:### 9.2 B6：6 条 type-cap 红先修
102:- 以 …oo-pre-reds.md 的 5 条为准：…（仅列 5 项，无 ct_OwnType）
103:- …当前为 6 violations；…按 5 条执行。
105:- 5 条不混入 OO 语义批…
124:1. **S0-01**：…含 …5 条 type-cap 原文…
$ awk '/^\| [0-9]+ \|/{n++} END{print "rows="n}' docs/planning/oo-pre-reds.md
rows=5
```

`oo-pre-reds.md` 头部已是“当前 6 条”，但表仍 5 行、正文仍“五条容量/拆分”；D-087 §9.2 标题已是 6，正文仍“5 条/按 5 条执行/5 条不混入”，`:124` 仍“5 条 type-cap 原文”。需补 `ct_OwnType` 行（或注明其归 REF-3c companion）并统一为 6。

### 3.3 其他非阻断项

| # | 位置 | 问题 | 建议 |
| --- | --- | --- | --- |
| a | `docs/planning/oo-s0-freeze.md:16-22` | 标“原始输出”，略去 `type_cap_report:` 前缀与 `rc=1`；6 条内容正确 | 按原文补回前缀与退出码 |
| b | `docs/design/oo-audit-appendix.md` 第 2/7 行 | 命令/阈值为“批卡 verify”“批路径集合” | S1 前补成具体命令 |
| c | `docs/design/oo-naming-abi.md:88` | “配对块”实为 marker 文本配对（含注释跨度） | §6 注明口径，S5.5 前补实际 raw 扫描 |

## 4 结论

**S0 冻结通过（REV 复核）。**

- rev2 的唯一阻断项 S0-06 §6 已解除：计数命令复跑为 `464 37`，8 对配对可复现，37 名清单与 §2.1/§7/§8/§9 一并可复核；
- S0-01/02/03/04/05/07 在新 HEAD 复跑通过；S0-05 的 B5.5 已同步 37 名；
- §3.1/§3.2 是**记录性更正**，不阻断 S0.5；D-087 §10 与任务板 S0-08 按本轮结论更新（EDITOR 复签按 D-087 §10 原约定执行）；
- 本席未改 selfhost/tools，未 bump/tag/push。
