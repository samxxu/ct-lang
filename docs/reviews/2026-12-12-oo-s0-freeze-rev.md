# OO S0 冻结复核（REV，2026-12-12）

> 复核对象：S0-01…S0-06（[任务板](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-task-board.md) §2）与 B6b 立案（S0-07）。
> 取样锚点：`HEAD f2df1e6c2`（2026-12-12 05:49；期间 `a91d99ef3` 刚落 S0-02/03 文档，S0-04 两个 checker 与 naming baseline 只存在于工作树）。
> 方式：只读仓库、只写 issue 与本复核；不改源码，不代签。
> 结论：**S0 不签收；S0.5 不得整体启动**（可先开 S0.5-03，见 §3）。

## 1 逐项核对（按取样时点）

| ID | 应有产物 | 判定 | 证据 / 缺口 |
| --- | --- | --- | --- |
| S0-01 | `docs/planning/oo-s0-freeze.md`（HEAD、TSV sha、5 红原文、check 输出） | **缺** | 文件不存在；无冻结锚。S0.5-01 会改同一 TSV，锚必须先落 |
| S0-02 | D-087 §3 八项 → 判据/命令/阈值/责任 | **通过（映射）** | `docs/design/oo-audit-appendix.md` 8 行无空项；但第 1/6 行命令依赖未落地的 checker，第 2/7 行阈值仍是“批卡 verify”“批路径集合”这类非命令 |
| S0-03 | `ddr`/`ddr_signed` 两列 + `tools/check-oo-ddr.py` + 3 负例 | **不通过** | 列已加（21 列）、`docs/design/oo-ddr-schema.md` 已写、38 排除行已填 `-`；但 `tools/check-oo-ddr.py` 不存在，517 join / 3 负例不可执行；且该 checker 同时被 S0.5-03 列为交付（单交付物两 owner，见 §2.2） |
| S0-04 | `tools/check-oo-view.py`、`tools/check-naming.py` | **部分通过** | 两个工具与 `tools/gates/naming-baseline.tsv` 均在**工作树**（`git status` 为 `??`，未入库）。`check-oo-view.py --check`：`const_views=0 … view_writes=141 host_writes=84`、exit 1（S1 前预期红，141 与 verdict 一致）；`check-naming.py --check`：`OK ct_lower=48 ct_upper=337 ct_unique=323`、exit 0。缺口只剩“入库/冻结”与 view 门禁在 S1 后转 6/0/0/0/0 的验收 |
| S0-05 | 6 张批次卡，每卡 verify/回滚 | **条件通过** | `docs/planning/oo-batches/` 6 张，均有起止/Owner/范围/验收/回滚；缺 S5.5（`#c-name` 机制）卡，且无冻结标记（日期/签字/锚点） |
| S0-06 | `#c-name` 语法、raw 映射、ABI 对照、负例 | **不通过** | 只有 `oo-naming-abi.md:24` §2.1 语法；缺 raw 映射、ABI 对照、负例；normative 冲突未消解（§2.3） |

## 2 关键缺口

### 2.1 S0-01 是 S0.5 的硬前置

`f2df1e6c2` 的 D-087 §10 已按本复核记“未签收”，但冻结锚仍无。S0.5-01 要改 `oo-type-spec.tsv`，
改前必须有 HEAD + TSV sha 的冻结记录，否则改完无对照。§4 的实测值可直接采用，但 `check-ast` 必须由 ARCH 现场跑。

### 2.2 S0-03 的交付物有两个 owner

- 任务板 S0-03（ARCH）交付 `tools/check-oo-ddr.py`，验收“负例 3 条变红”；
- 任务板 S0.5-03（DEV，12-21～01-08）交付“DDR checker”，验收“517 覆盖/38 排除/负例”；
- 排期 §10 又把 `check-oo-ddr.py --check` 写成 S0.5 退出条件第 3 条。

同一交付物出现在 S0 与 S0.5 两处，且 owner 不同（ARCH/DEV）。这违反单一交付物判据：S0-03 现在**无法判定完成**。
两种消解，需 EDITOR/ARCH 定一处：

- A（推荐）：checker 整体归 S0.5-03；S0-03 只交 schema + 列，验收改为“列/排除/负例设计可核对”，去掉 checker；
- B：checker 归 S0-03，S0.5-03 改为“checker 接 CI 与 517 全量跑”，不重复实现。

另：D-087 §10 写“两列当前全空”不准确——38 个排除行已填 `-`，517 个存活行为空（见 §4）。

### 2.3 S0-06 的 normative 冲突仍未消解

`oo-naming-abi.md:24` 写源码级 `#c-name` 指令；同一文件 `:53` 仍写“`c_name` 只出现在 `type-spec.tsv` 的 `c_name` 列”；
`D-087.md:96` 同句仍在。三处不能同时为真。建议定“源码 `#c-name` 权威、TSV `c_name` 为登记副本，join 以源码为准”，
并同步改 D-087 §9.1 与 `oo-naming-abi` §3；此前 S5.5 不得开工。

S0-06 还缺：

- **raw 映射**：raw 块内有 90 行 C 拼写直接写 `struct ct_*`（例：`selfhost/ct-ast/grammar/ParseSupport.h.ct:517`
  `struct ct_PsSem *sem`），`#c-name` 后这些拼写如何跟随，未写；
- **ABI 对照**：无 baseline 文件、无命令；
- **负例**：只有“重复即红”一句。

### 2.4 S0-04 的产物尚未入库

两个 checker 与 `tools/gates/naming-baseline.tsv` 都只存在于工作树（`git status`：`??`）。命名基线输出
`ct_lower=48 ct_upper=337 ct_unique=323` 与审计附录的 385 次/323 唯一一致（本席实测：`grep -rh` 385 行、`sort -u` 323 个），
且工具已带 `directive_*` 断言，为 S5.5 的 `#c-name` 预留了检查。缺口：入库 + 冻结（S0-01 记录 baseline 的生成命令与 sha）。

### 2.5 S0-05 的缺项

- 6 张卡覆盖 B1–B6，但**没有 S5.5（`#c-name` 机制）卡**；排期把它列为 05-17～06-04 的 10–15 dev-day 独立阶段；
- 卡片没有冻结标记（冻结日期/签字/锚点）；
- B1 验收引用 `check-oo-view`，该工具尚未入库——依赖成立，但要记为 S1-03 硬前置。

## 3 S0.5 启动判定

**不允许整体启动。** 依据任务板 §7“S0.5 等 S0-02/03/05”与排期 §10：

- S0-02 已过（映射无空项）；
- S0-05 条件通过；
- S0-03 的 checker 未落且 owner 二义 → 不满足；
- S0-01 未落 → S0.5-01 改 TSV 前无冻结锚。

**允许先行**（不碰 TSV、不需要冻结锚）：

- **S0.5-03**（DDR checker）立即开工——它正是 S0-03 缺的那件；先按 §2.2 的 A 案把 owner 归一；
- S0.5-01（TSV 数据修复）、S0.5-02（W1 DDR）在 S0-01 冻结锚 + §2.2 归一后开工。

## 4 本复核实测值（供 S0-01 采用，ARCH 须自行复跑）

```console
$ git rev-parse --short HEAD
f2df1e6c2

$ shasum -a 256 docs/design/oo-type-spec.tsv
2aa8a31e187163c49b58811e3768d4a7ca934d9e5dc3cbacd852688bda9f32c7

$ wc -l docs/design/oo-type-spec.tsv          # 555 数据行 + 表头
556
$ head -1 docs/design/oo-type-spec.tsv | tr '\t' '\n' | wc -l
21                                             # 含 ddr / ddr_signed

$ python3 tools/type_cap_report.py --check; echo rc=$?
type_cap_report: FAIL: build/ct_AmalgamTrim: fields 16 > pinned 15 (only-down)
type_cap_report: FAIL: grammar/Parser: methods 17 > pinned 14 (only-down)
type_cap_report: FAIL: lir/LowerSession: methods 160 > pinned 159 (only-down)
type_cap_report: FAIL: pkg/PkgInstall: methods 16 > pinned 15 (only-down)
type_cap_report: FAIL: semantics/ct_OwnDecl: new type has 17 methods > 12; split it or use a companion/namespace (D-067 B1-6)
type_cap_report: FAIL (5 violation(s), 71 pinned type(s))
rc=1

$ python3 tools/check-oo-view.py --check; echo rc=$?
oo-view: FAIL const_views=0 mutable_views=0 legacy_accessors=6 view_writes=141 host_writes=84 view_method_calls=0
rc=1            # S1 前预期红；141 与 battle verdict 一致

$ python3 tools/check-naming.py --check; echo rc=$?
naming: OK ct_lower=48 ct_upper=337 non_ct_snake=0 ct_unique=323 target_non_pascal=0 target_ct=0 ns_behavior=0 directive_bad=0 directive_duplicate=0 directive_orphan=0 directive_mismatch=0 c_name_directives=0
rc=0

$ grep -rhE '^pub struct ct_' selfhost/ct-ast lib/core --include=*.ct | wc -l        # 385
$ grep -rhoE '^pub struct ct_[A-Za-z0-9_]+' selfhost/ct-ast lib/core --include=*.ct | sort -u | wc -l   # 323
```

本复核**未**重跑完整 `bash selfhost/check-ast.sh`（耗时门禁），S0-01 的 check 输出必须由 ARCH 现场跑并原样贴出；
不能以上表代替。

## 5 S0-07 结果（本席已完成）

三条 B6b 容量红已分别立案，均含 `file:line`、当前/pinned、增长来源（pin `e44dbb24a` 之后的合法 fix）、
companion 建议与验收命令：

| Issue | 对象 | 当前 / pinned | 建议 | 增长来源 |
| --- | --- | --- | --- | --- |
| [SH-178](../../issues/selfhost/sh178-parser-type-cap.md) | `Parser` | 17 / 14 | 3 个 strict 检查 → `ParseStrict`（3 方法） | `0ce3280a4`（SH-158） |
| [SH-179](../../issues/selfhost/sh179-lowersession-type-cap.md) | `LowerSession` | 160 / 159 | hoist 三表 9 方法 → `HoistTables` | `35b53d06a`（SH-156） |
| [SH-180](../../issues/selfhost/sh180-pkginstall-type-cap.md) | `PkgInstall` | 16 / 15 | 2 个迁移方法 → `PkgMigration` | `d77a0e401`（SH-175） |

共同依赖：`LowerSession` / `PkgInstall` 的 baseline kind 是 `row`、type-spec 目标是 `session`；
重分类会触发 `pinned kind changed`（`tools/type_cap_report.py:188`），而 `--write-baseline` 拒绝 kind 变更（`:234`）。
清零需“结构拆分 + 签字 kind amend”两步，`--amend --decision` 机制尚未实现（排期 §11）。

## 6 签收意见

本席**不签收 S0**；与 D-087 §10 的 EDITOR 记录一致。解除条件按 §3 与 D-087 §10 的 1–5 条执行；
其中 §2.2 的 checker owner 归一与 §2.3 的 normative 裁决需要 REQ/ARCH 先出决定，不能由 DEV 在实现里自定。
未签期间 S0.5 不整体启动；S0.5-03 可在 owner 归一后先行。
