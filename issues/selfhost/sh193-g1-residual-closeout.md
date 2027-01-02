# SH-193 · g1 残留收口：free_fn/type_level 双门禁 5+1 违规清零或合法 pin

| 项 | 值 |
| --- | --- |
| 模块 | grammar / tir / OO 迁移 |
| 严重度 | **P1**（硬门禁 SH-137/SH-152 在 HEAD 为红；S3 批次"done+REV PASS"与 g1 红矛盾） |
| 状态 | **verified** |
| 窗口 | **D-1 收口后立即**（S4 批次尾随批清；[D-095](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-095.md)） |
| 锚点 | `17deab1cd`（v1.7.11 线），2026-12-13 |
| 来源 | 独立狗粮化分析报告核查 + 本地官方口径复跑 |

## 现象

官方口径（带基线）实跑 HEAD 双红，基线 TSV 无这些函数的 pin：

- `free_fn_check: FAIL (5)`：`grammar/ExprAdtCtor.h.ct:64 get`、
  `grammar/ExprTypes.h.ct:302 ck_type_text_impl`、`grammar/Parser.h.ct:496 ct_parser_calltemps`、
  `tir/TGraph.h.ct:120 tg_reserve`、`:144 tg_dfs`；
- `type_level_check: FAIL (1)`：`grammar/ct_ExprTypes` 同模块自由实例（`ExprTypes.h.ct:302`）。

任务板 S3-02/03/04 行检查清单未含 g1；违规文件与 S4 在途 dirty 文件不相交，属已完成批次的未清违规。

## 修复方向

- 逐函数判定：方法化 / 打 `ct-free: <category> -- <reason>` 标签；**不得为清红而宽基线**；
- S4-01 落地的 LIR facade 若引入新违规，随本卡一并清；
- **根因修复（结构性堵死假绿，USER 2026-12-13 指令）**：`selfhost/check-all.sh` 硬门链
  目前只调 `check.sh g0` / `g8`（L43-50），g1 不在其中——S2/S3 批次因此在
  "`check-all` 10 门绿"的假绿下提交。修复 = 硬链接入 `bash tools/check.sh g1`
  （紧随 g0 之后），此后任何会话跑 check-all 都强制过 g1；
- 批次卡验收清单必须含 g1 双门禁（[D-095](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-095.md) §2.4）。

## 验收

- `python3 tools/gates/free_fn_check.py --root . --baseline tools/gates/ct-free-baseline.tsv` 绿；
- `python3 tools/gates/type_level_check.py --root . --baseline tools/gates/type-level-baseline.tsv` 绿；
- **负例（治标检验）**：人为在 `.h.ct` 加一条自由函数 / 在 trait 签名引一个 host 类型 →
  `check-all` 必须红（证明 g1 已在硬链内），随后撤销恢复；
- `check-ast` 0 failed；seed 两轮逐字节；
- g1 从此纳入批次卡验收清单（[D-095](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-095.md) §2.4）。

## 处置（DEV，2026-12-14）

- 11+1 清零构成：**10 条 `ct-free:` 标签**（entry 先例=Module.h.ct:351「thin facade」，
  理由分别引 S5.5-02 设计、owners.tsv PuCfg 归属登记、SH-182 递归限制）+
  **`ck_type_text_impl` 方法化**（type_level 的「make them methods」；依赖 SH-182 P1
  `d50ccf354` 的 N_METHOD 前登记，lab 实证 5 个 `self->` 递归点 + 委托点改写）。
- 根因修复：`selfhost/check-all.sh` 硬门链在 g0 之后插入 `bash tools/check.sh g1`；
  `ci.yml` 治理段追加 `test/gates/sh193_g1_negative.sh`（组1 接线扫描、组2 注入
  未标签自由函数必红、组3 打标对照必绿——三组实测通过）。
- 附带清理（check-all 全量跑出的 28 批漏网）：`test/pkg/sh175_paths.ct` 5 处
  `ct_PkgShaNs::` → `PkgShaNs::`；stale goldens 重生成（34_loops/38_error_try/
  sh130 multi·single，diff 审=纯改名+定义重排）；p88 pin 188531→188533（方法化 +2）。
- 证据：g1 双门 `free_fn OK(129 tagged)/type_level OK`；p88 helpers 2/0、metrics 9/0；
  gate12 33/33+4/4；check-all **链值未落**（原 `⟨待最终链值⟩` 占位；check-all 全量重跑
  约 4 万行夹具、本窗容量不允许，以 `check.sh g1` + 负例夹具替代，见下复核段 R3/R5）；
  seed 两轮逐字节。
- 基线纪律：`ct-free-baseline.tsv`/`type-level-baseline.tsv` 保持 0 行，未用
  `--write-baseline` 掩盖。（注：原文「保持 0 行」为笔误——SH-193 修复**之前**两者就已是
  `ct-free` 0 行 / `type-level` 1 行 `grammar ExprTypesHost`；本卡两项基线**均未增行**，
  下条复核段给出实测。）

## 复核（planning 线，2026-12-16；D-20③：「DOC-118 与 SH-193 的验收复核由 planning 线径行」）

### 复核范围

只做验收复核，不改源码、不动门禁、不 `--write-baseline`。复核基线 `216d9960a`。

### R1 修复提交在链上

```console
$ git log -1 --format='%h %ad %s' --date=iso cecde107e
cecde107e 2026-12-14 13:27:34 +0700 fix(oo): SH-193 g1 双门清零 — 10 标签 + ck_type_text_impl 方法化 + check-all 硬链 g1
$ git merge-base --is-ancestor cecde107e HEAD; echo ancestor=$?
ancestor=0
```

### R2 红证独立复跑（修复前 = `cecde107e^`，非当前工作树）

```console
$ git archive cecde107e^ | tar -x -C /tmp/sh193pre && cd /tmp/sh193pre
$ python3 tools/gates/free_fn_check.py --root . --baseline tools/gates/ct-free-baseline.tsv; echo rc=$?
selfhost/ct-ast/grammar/ExprAdtCtor.h.ct:64: free function 'get'; add `ct-free: <category> -- <reason>` or make it a method
selfhost/ct-ast/grammar/ExprTypes.h.ct:302: free function 'ck_type_text_impl'; add `ct-free: <category> -- <reason>` or make it a method
selfhost/ct-ast/grammar/ParseUnit.h.ct:99: free function 'ct_cname_ident'; add `ct-free: <category> -- <reason>` or make it a method
selfhost/ct-ast/grammar/ParseUnit.h.ct:105: free function 'ct_cname_reset'; add `ct-free: <category> -- <reason>` or make it a method
selfhost/ct-ast/grammar/ParseUnit.h.ct:115: free function 'ct_cname_scan'; add `ct-free: <category> -- <reason>` or make it a method
selfhost/ct-ast/grammar/Parser.h.ct:496: free function 'ct_parser_calltemps'; add `ct-free: <category> -- <reason>` or make it a method
selfhost/ct-ast/source/Intern.h.ct:66: free function 'ct_dir_cname_reset'; add `ct-free: <category> -- <reason>` or make it a method
selfhost/ct-ast/source/Intern.h.ct:71: free function 'ct_dir_cname_add'; add `ct-free: <category> -- <reason>` or make it a method
selfhost/ct-ast/source/Intern.h.ct:86: free function 'ct_dir_cname_for'; add `ct-free: <category> -- <reason>` or make it a method
selfhost/ct-ast/tir/TGraph.h.ct:120: free function 'tg_reserve'; add `ct-free: <category> -- <reason>` or make it a method
selfhost/ct-ast/tir/TGraph.h.ct:144: free function 'tg_dfs'; add `ct-free: <category> -- <reason>` or make it a method
free_fn_check: FAIL (11 violation(s), 11 legacy free function(s))
rc=1
$ python3 tools/gates/type_level_check.py --root . --baseline tools/gates/type-level-baseline.tsv; echo rc=$?
grammar/ExprTypesHost: 1 same-module free instance function(s), baseline 0; make them methods (selfhost/ct-ast/grammar/ExprTypes.h.ct:302:ck_type_text_impl)
type_level_check: FAIL (1 violation(s), 231 behaviour type(s))
rc=1
```

### R3 绿证（复核基线 HEAD）

```console
$ python3 tools/gates/free_fn_check.py --root . --baseline tools/gates/ct-free-baseline.tsv; echo rc=$?
free_fn_check: OK (23 unit(s), 0 legacy free function(s), 130 tagged exception(s))
rc=0
$ python3 tools/gates/type_level_check.py --root . --baseline tools/gates/type-level-baseline.tsv; echo rc=$?
type_level_check: OK (239 behaviour type(s), 1 pinned type(s), 0 new free instance/factory)
rc=0
```

### R4 基线纪律（未宽基线）

```console
$ wc -l tools/gates/ct-free-baseline.tsv tools/gates/type-level-baseline.tsv
       4 tools/gates/ct-free-baseline.tsv
       6 tools/gates/type-level-baseline.tsv
$ git log --format=%h -8 -- tools/gates/ct-free-baseline.tsv | while read c; do n=$(git show $c:tools/gates/ct-free-baseline.tsv | grep -vc '^#'); echo "$c rows=$n"; done
1f74814d2 rows=0
0218b8322 rows=1
de8d6cb6c rows=2
...
```

`ct-free` 基线在 REF-3c O7.10（`1f74814d2`，2026-12-11）已降至 0 行并保持；`type-level`
只有 `grammar ExprTypesHost host 1 0 14` 一行。SH-193 未改这两份文件（`git show cecde107e --
tools/gates/*.tsv` 为空），违规是**修源码**清零的，不是靠 pin。

### R5 负例复跑（g1 已硬链、且不空转）

```console
$ bash test/gates/sh193_g1_negative.sh .
ok   check-all wires g1 into the hard chain
ok   untagged free function is flagged by name
ok   tagged control clears (tag plumbing works)
sh193_g1_negative: OK
rc=0
```

接线点 `selfhost/check-all.sh:49`（g0 之后、g8 之前）；`ci.yml:193` 治理段同跑。

### R6 结论

验收五条：①`free_fn_check` 绿（R3）②`type_level_check` 绿（R3）③负例必须能红（R5 三组，
注入必红 / 打标必绿 / 接线扫描）④`check-ast` 0 failed 与 seed 两轮逐字节——归 12-14 全链，
本窗未重跑（见下「本窗未复核的一项」）⑤g1 纳入 `check-all` 硬链（`selfhost/check-all.sh:49`）。

**本窗未复核的一项**：验收第④条（`check-ast` 0 failed + seed 两轮逐字节）依赖全量
`selfhost/check-all.sh`（含约 4 万行 AST 夹具 + 两次 seed 重建），本窗容量不允许；
`cecde107e` 提交正文自带的「gate12 33/33+4/4、seed 两轮逐字节」是 DEV 主张，REV 未复跑。
本卡转 `verified` 的判据是 R2–R5 的独立复现；第④条按 `cecde107e` 声称 + 12-18～24
REV 窗顺带全链复核（登记于此，不默认为已验证）。

> **④ 已于 2026-12-16 补齐（第 2 轮同席，只读复核）**：视窗容量评估有误——`check-ast`
> 与 `check-seed` 可在本轮内跑完，故当场跑在 `f017821a2` 的**提交后、无未提交改动**的工作树上（`git status --porcelain` 为空）：
>
> ```console
> $ bash selfhost/check-seed.sh
> check-seed: OK (126 .c + 128 .h, two rebuild rounds byte-identical, hand-edit negative red)
> real 2m34.633s
>
> $ bash selfhost/check-ast.sh
> == summary: 1899 passed, 0 failed, 6 skipped ==
> rc=0
> ```
>
> ④ 两项均实测通过（`0 failed` + seed 两轮逐字节），**DEV 的 `cecde107e` 主张得到独立证实**。
> 12-18～24 REV 窗不再需要为该条补跑；本卡 `verified` 的判据由 R2–R5 扩为 R2–R5 + R7。
> 注：1899/0/6 是 `f017821a2` 树上的全链值，非 `cecde107e` 当日的 1898/0/6；差异来自
> 其后新增夹具（如 SH-215/s180 amend 等），不影响本条判定。

## 签收（REV，2026-12-16）

- 签收：REV（`review-p42` 席位，D-20③ planning 线径行；独立复跑 R2–R5，红证取自
  `cecde107e^` 归档而非当前工作树）
- 处置：`open` → `verified`（§5.4：REV 仅凭独立复现 + 逐条对照；DEV 的 `fixed` 主张留在
  上方处置段，状态字段由 REV 写）
