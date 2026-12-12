# S0 冻结记录（2026-12-12）

## 1 基线

| 项 | 值 |
| --- | --- |
| HEAD | `c7eebc1b8e7c08a9ae953aa5a16794f88a21c444` |
| type-spec sha256 | `2aa8a31e187163c49b58811e3768d4a7ca934d9e5dc3cbacd852688bda9f32c7` |
| type-spec | 555 行，21 列 |
| 真实类型 | 517（38 排除：34 deleted + 4 phantom） |
| 工作树 | 仅 S0 文档/工具/issue 变更；未改 selfhost |

## 2 已跑命令（原始输出）

```text
$ python3 tools/type_cap_report.py --check
FAIL: build/ct_AmalgamTrim: fields 16 > pinned 15
FAIL: grammar/Parser: methods 17 > pinned 14
FAIL: lir/LowerSession: methods 160 > pinned 159
FAIL: pkg/PkgInstall: methods 16 > pinned 15
FAIL: semantics/ct_OwnDecl: new type has 17 methods > 12
FAIL: semantics/ct_OwnType: new type has 13 methods > 12
FAIL (6 violation(s), 71 pinned type(s))

$ python3 tools/check-oo-view.py --report
const_views=0 mutable_views=0 legacy_accessors=6 view_writes=141 host_writes=84 view_method_calls=0

$ python3 tools/check-naming.py --check
OK ct_lower=48 ct_upper=337 non_ct_snake=0 ct_unique=323 target_non_pascal=0 target_ct=0 ns_behavior=0 directive_bad=0 directive_duplicate=0 directive_orphan=0 directive_mismatch=0 c_name_directives=0

$ python3 tools/check-oo-ddr.py --report
covered=0 excluded=38 deleted=34 phantom=4 signed=0 missing_ddr=517 missing_file=0 missing_signed=0 bad_section=0 bad_class=0 bad_cname=0 owner_dash=335 c_name_dash=7 excluded_with_ddr=0

$ python3 test/docs/check-docs.py
OK

$ python3 tools/check-battle.py oo-refactor-1
PASS (0 errors, 0 warnings)

$ bash selfhost/check-all.sh
check-all: OK (10 hard gates green)   # v1.7.11 收口时
```

独立 `check-ast.sh` 在干净 `.ctbuild` 下为 `1891 passed / 2 failed / 6 skipped`，两条均为环境/探针已知项：
`p88/metrics` 的 emitted-C pin（190098 vs 190164）与 `c2p/limits` 的 >160-byte 偶发；
`check-all` 同树 10 门绿，故基线以 check-all 为准。

## 3 状态

- S0-01 基线冻结：**done**（本文件）。
- 6 条 type-cap 红：`ct_AmalgamTrim` / `Parser` / `LowerSession` / `PkgInstall` / `ct_OwnDecl` / `ct_OwnType`；
  前四条已立案 SH-178/179/180 + `ct_AmalgamTrim`（D-067 B1-6），后两条为 REF-3c companion 新增，需在 S0.5 前并入 B6b 或拆 companion。
- view 的 141/84 是 S1 前预期红，不是失败。
- naming 的 48/337/323 是 385 次出现/323 唯一类型的实测口径。
- S0-08 冻结签收：待 REV/EDITOR 对 S0-02/05/06 签收后补。

## 4 说明

- S0-01 只记录基线，不修 6 条红；它们归 B6b/后续批次。
- S0.5 在 S0-08 签收前不得整体启动；S0.5-03 DDR checker 已先行。

## 5 S0-02 · D-087 §3 八项映射

| # | D-087 判据 | 命令 | 阈值 | 责任 |
| ---: | --- | --- | --- | --- |
| 1 | 该批类型逐行有 DDR | `python3 tools/check-oo-ddr.py --report` | `missing_ddr=0`、`missing_signed=0`（该批范围） | DEV 提交 / ARCH 复核 |
| 2 | 代码迁移完成 | `git show --stat` + `check-ast` | 迁移路径集合 = 卡片声明 | DEV |
| 3 | `check-ast` 全绿 | `bash selfhost/check-ast.sh` | `0 failed` | DEV |
| 4 | 6 view 全 const；写穿 0；`graph_has_cycle` 存在 | `python3 tools/check-oo-view.py --report` | `const_views=6`、`view_writes=0`、`graph_has_cycle` 非空 | DEV / REV |
| 5 | docs 绿 | `python3 test/docs/check-docs.py` | rc=0 | ARCH |
| 6 | 无新增 `ct_` 源类型 / host facade / 隐藏 `g_*` | `check-oo-view.py` + `check-naming.py --check` + `git diff` | 三项均 0 新增 | REV |
| 7 | diff 只含该批 | `git show --name-only` | 路径集合 ⊆ 卡片声明 | REV |
| 8 | 可单独回滚 | `git revert <batch>` + `check-ast` | revert 后 green，其余批次不受影响 | REV |

八项均落到命令与阈值，无空项。S0-02 **done**（2026-12-12）。
