# battle/sh209-dg09-gpkg 反对席（REV）counter

- 席位：REV（只证伪，不提替代方案；未修改任何源码/卡/主规范，全部实验在 `/tmp/dg09sim` 副本内完成）。
- 结论先行：**部分成立**——claim 的全部机械事实与 E1 输出我逐条复现，B 也确实不越过 D-117 的授权边界；
  但 **J-3「完成态可机械验证」不成立（门禁对收口前后不可区分）**，**「把 g_pkg 登记为明示例外」没有机器槽位**，
  且 **E4 对 B 的签字成本与 A 的门禁面各有一处错算**。

## 逐条核验与失效条件

| # | claim 主张 | 我的重跑结果 | 失效条件（可判伪） |
| --- | --- | --- | --- |
| A1 | `--class b` rc=0、b=1、ratchet ok | 复现 | 输出非 `b_mutable_defs=1` 或 rc≠0 |
| A2 | `--register` rows=1 scan=1 diff=0 rc=0 | 复现 | diff≠0 或 rc≠0 |
| A3 | `--class a` a=0 rc=0 | 复现 | a≠0 |
| A4 | `dg09_tozero_state_check.py --selftest` rc=0 | 复现 | 任一负例不红 |
| A5 | seed `pkg_g_pkg` 128 处 / 6 个 C 文件 | 复现 | 计数或文件集不符 |
| A6 | `.ct` 侧 g_pkg 引用 7 文件 135 处 | 复现（60+46+16+9+2+1+1=135） | 计数不符 |
| A7 | `extern struct pkg_Pkg pkg_g_pkg;` 在 seed 头文件 1 处 | 复现（`grep -c` = 1） | 计数不为 1 |
| A8 | D-117:63-64「不授权迁移 g_pkg…动它须另立 D」/ D-117:49 硬门禁 / 阶段 II 卡:71 验收只要求只降不增 | 全部复现（行号与文本一致） | 任一引文不实 |
| A9 | B「不改 --emit-c、不改导出符号」 | 成立（B 是零源码改动，trivially 真） | 不适用（恒真） |
| A10 | **B 的完成态可机械验证（J-3）** | **不成立，见 E1-6 / E2-1** | 若存在任一机检能在「收口提交前后」输出不同，则该反驳失效 |
| A11 | **把 g_pkg 登记为明示例外、可审计、不会静默扩散** | **部分不成立，见 E2-2** | 若存在一个读取该例外的机检槽位，则该反驳失效 |

## E1：我自己跑的 E1（原始输出，均在本次实跑）

```console
$ cd /Users/samxx/dsh-ws/ct-lang
$ python3 tools/check-dg09-scope.py --class b; echo rc=$?
dg09(b): b_mutable_defs=1  baseline=130  ns_stateful_types=5  baseline=26  files=1 [info]
dg09(b): ratchet ok
rc=0
$ python3 tools/check-dg09-scope.py --register; echo rc=$?
dg09(b-register): rows=1  scan=1  diff=0
rc=0
$ python3 tools/check-dg09-scope.py --class a; echo rc=$?
dg09(a): a_mutable_defs=0  (target 0)  files=0 [info]
dg09(a): ratchet ok (a=0 <= baseline=13, remaining=0)
rc=0
$ python3 tools/dg09_tozero_state_check.py --selftest; echo rc=$?
dg09_tozero selftest: ok (positive + one retired-name negative per 53 migration point + g_pkg negative)
rc=0
$ grep -rn "pkg_g_pkg" bootstrap/ct-ast | wc -l
128
$ grep -c 'extern struct pkg_Pkg pkg_g_pkg;' bootstrap/ct-ast/PkgText.h
1
$ grep -rc "g_pkg" selfhost/ct-ast --include='*.ct' | grep -v ':0$' | sort -t: -k2 -nr
selfhost/ct-ast/pkg/Pkg.h.ct:60
selfhost/ct-ast/pkg/PkgMeta.type.ct:46
selfhost/ct-ast/pkg/PkgLock.type.ct:16
selfhost/ct-ast/pkg/PkgStore.type.ct:9
selfhost/ct-ast/pkg/PkgInstall.type.ct:2
selfhost/ct-ast/pkg/PkgText.h.ct:1
selfhost/ct-ast/build/Module.h.ct:1
```

**反例实验（在 `/tmp/dg09sim` 副本上做，仓库 src 未动）：把唯一的 (b) 定义删掉，看门禁是否对"收口/进展"敏感。**

```console
$ cp -R selfhost tools/gates tools/check-dg09-scope.py tools/pkg_layout_check.py /tmp/dg09sim/...
$ python3 tools/check-dg09-scope.py --root /tmp/dg09sim --class b; echo rc=$?
dg09(b): b_mutable_defs=1  baseline=130  ns_stateful_types=5  baseline=26  files=1 [info]
dg09(b): ratchet ok
rc=0
$ python3 tools/check-dg09-scope.py --root /tmp/dg09sim --register; echo rc=$?
dg09(b-register): rows=1  scan=1  diff=0
rc=0
$ # 删掉 PkgText.h.ct 的 `pub struct Pkg g_pkg;` 之后：
$ python3 tools/check-dg09-scope.py --root /tmp/dg09sim --class b; echo rc=$?
dg09(b): b_mutable_defs=0  baseline=130  ns_stateful_types=5  baseline=26  files=0 [info]
dg09(b): ratchet ok
rc=0
$ python3 tools/check-dg09-scope.py --root /tmp/dg09sim --register; echo rc=$?
dg09(b-register): rows=1  scan=0  diff=1
  stale (registered, not in scan): selfhost/ct-ast/pkg/PkgText.h.ct:101 g_pkg
rc=1
$ python3 tools/pkg_layout_check.py --check --root /tmp/dg09sim; echo rc=$?
pkg_layout: FAIL g_pkg must be defined once in PkgText.h.ct, found none
rc=1
$ python3 tools/dg09_tozero_state_check.py --selftest; echo rc=$?
dg09_tozero selftest: positive failed: ['pkg/PkgText.h.ct: out-of-scope g_pkg definition is missing']
rc=1
$ python3 tools/dg09_tozero_state_check.py --check; echo rc=$?
dg09_tozero_state_check: FAIL: pkg/PkgText.h.ct: out-of-scope g_pkg definition is missing
rc=1
```

读数：
- claim 的 E3-2 三条预测**全部复现**（`--register` rc=1、`pkg_layout` 报 `g_pkg must be defined once in PkgText.h.ct, found none`、`tozero` 正例断）；
- 但 `--class b` **在 b=1 与 b=0 两种状态都 rc=0**（ratchet 只降不增，降下去不红）。因此 claim 的 J-3/E3-1「B 的完成态 = 当前 HEAD 的机检态」是**退化判据**：
  收口前后 `--class b` / `--register` / `tozero --check` / `pkg_layout --check` 四条输出逐字节相同，
  机检无法区分「阶段 II 已收口」与「阶段 II 未开工」。

## E2：file:line 证据（含不利于己方）

**支持 claim / 不利于 REV（必须承认）：**

- `test/ast/p209_tozero_state.sh:35`：`*b_mutable_defs=1*baseline=130*ns_stateful_types=5*\ baseline=26*) ok ...`；
  `:50`：`*rows=1*scan=1*diff=0*) ok ...`；且该夹具由 `selfhost/check-ast.sh:2834` 实跑。
  → **既有的在役门禁夹具已经把 `b=1 / rows=1 scan=1 diff=0` 钉成期望态**。这一点直接支持 claim 的
  「B 的完成态就是当前机检态」，是 REV 必须承认的最强反证。
- `tools/gates/dg09-b-register.tsv:9`：`selfhost/ct-ast/pkg/PkgText.h.ct	101	g_pkg	3e6d11b8b`（唯一行，与扫描精确相等，复现）。
- `docs/design/oo-global-owners.tsv:9`：`g_pkg	selfhost/ct-ast/pkg/PkgText.h.ct	101	1	GpkgNs	wide-set (SH-208 DG-05)`（复现）。
- `tools/pkg_layout_check.py:261-268` 与 `tools/dg09_tozero_state_check.py:156-157`、`:197-200`：正/负例把 `g_pkg` 的存在钉死（复现）。
- `docs/decisions/D-117.md:1`、`:49`、`issues/selfhost/sh209-dg09-stage2.md:71`：`(b)` 是冻结登记 + 只降不增，无 `b=0` 验收条款（复现）。
- 我核了 `tools/*.py` 里 18 个提到 `g_pkg` 的文件，其中 16+ 仅在 docstring 写「`g_pkg` 未动」（如
  `tools/lexer_state_check.py:29`、`tools/tirentry_state_check.py:18`、`tools/cache_state_check.py:26`），
  **不构成额外机检面** —— 所以 claim 说「A 须改 3 处机检」在**逻辑面**上基本准确，这点也对 REV 不利。

**不利于 claim（B 的失效面）：**

- `tools/check-dg09-scope.py:20` 的 `One exception` 指的是 `struct/union` 尾声明符的扫描例外，**与"登记例外"无关**；
  全仓对「(b) 例外」没有机器槽位：`tools/gates/` 下的例外机制只有 `tools/gates/type-level-exceptions.tsv:1-5`
  （REF-3b 的 `path/function/category/reason`，另一域）。`dg09-b-register.tsv:1-8` 的列是
  `file/line/name/snapshot`，**没有 exception 列**。→ claim 的 A11「把 g_pkg 登记为明示例外、有行号、可审计」
  只能落在自然语言文档里，**没有任何机检会读它**；E5-2「不会静默扩散」因此只能由 register/ratchet 担保，
  而登记本身不产生新的可检状态。
- `docs/decisions/D-117.md:63-64`：明写「不授权迁移 … `g_pkg`（后者非 `static`、跨单元可见，**动它须另立 D**）」——
  claim 把它读成「迁移的前置条件、不是义务」，这是合理解读，但 **D-117 里没有任何一句把 `b=1` 写成合法终态**；
- `docs/decisions/D-117.md:2072-2073`：「**待裁决**：…故 `b=0` 不可在本卡达成；本批停在 `b=1` 并登记待裁决」——
  现行规则给 `b=1` 的定性是**待裁决**，不是「终态」。claim 的 J-1 因此只证明了「B 不违反 D-117 的禁止」，
  没证明「B 是 D-117 认可的完成态」；它自己把落点推给「受理方定」也说明这一点尚未闭合。
- `docs/decisions/D-117.md:3-4`：`签收：EDITOR（battle sh209-dg09-scope 裁判，2026-12-28）` + `状态：accepted`。
  改一份已签收 decision 的收口口径（把「待裁决」改成「明示例外」）**本身需要一份新的带签字记录**
  （AGENTS.md §0.7 把 decision 列为须签收产物），不是 claim E4 表里「1 次文档级裁定即可放行」的零成本项。
- `test/ast/p209_tozero_state.sh:32-54` 写死 `b_mutable_defs=1` / `rows=1 scan=1 diff=0` 并挂在
  `selfhost/check-ast.sh:2834` → **A 还必须同批改第 4 处机检**（claim E4 的 A 行只列了
  `pkg_layout_check.py`、`dg09_tozero_state_check.py`、register/owners 三处，**漏了这处门禁夹具**）。

## E3：可证伪的预测

1. **B 的收口提交是机检不可见的**：若 B 以「不改源码/机检/基线、只写文本」收口，则收口提交前后
   `check-dg09-scope.py --class b|--register`、`dg09_tozero_state_check.py --selftest|--check`、
   `pkg_layout_check.py --check` 的 stdout 与 rc **逐字节相同**。
   判伪：出现任一条输出变化即推翻。
2. **例外不可扩面（这条对 claim 有利）**：若后续在 `selfhost/ct-ast/**` 新增任何一条 (b) 定义，或往
   `tools/gates/dg09-b-register.tsv` 加第二行，则 `--class b` 或 `--register` 必红（rc=1）。
   判伪：新增 (b) 后两条仍 rc=0。
3. **若 B 不落成带签字的 decision/修订记录**：仅把例外写进阶段 II 卡正文，则 D-117:63-64 与
   `issues/selfhost/sh209-dg09-stage2.md:17`（「须另立触及 ABI 的 D，本卡不动」）在案卷上仍并存，
   J-1 不可闭合。
   判伪：案卷里出现一份带 `signer`/`date` 且把 `g_pkg` 写成明示例外的入库记录即推翻。

## E4：代价量化（我对 claim 表格的核算与修正）

| 项 | B（我实测/核） | A（我实测/核） |
| --- | --- | --- |
| 源码 | 0 文件 | 135 处 `g_pkg` 引用 / 7 个 `.ct`（实测）；seed 6 个 C 文件 128 处 `pkg_g_pkg`（实测） |
| 机检面 | 0 处改动（**这也是缺陷**：收口不可机检，见 E1-6） | 我实测删定义后同时红 4 条：`--register` rc=1、`pkg_layout --check` rc=1、`tozero --selftest` rc=1、`tozero --check` rc=1；另须改 `test/ast/p209_tozero_state.sh:32-54`（claim 漏算的第 4 处）+ 删 register/owners 各 1 行 |
| 签字/流程 | **1 份带签字记录**（新 D 或 D-117 修订；D-117:3-4 已 accepted/EDITOR 签收），非「0 文档成本」 | 1 份新 D（D-117:63-64 已明定「动它须另立 D」）+ 迁移片 + seed 两轮重签 + 逐次 CI |
| 回归面 | 0（`b=1` 是 `test/ast/p209_tozero_state.sh:35` 的当前期望，实测门禁全绿） | `pkg_g_pkg` 导出符号消失（`bootstrap/ct-ast/PkgText.h:63`），6 个 seed C 文件 128 处改访问器 |
| 风险 | 例外无机器槽位；「b=1 合法终态」需靠文本裁定确立 | 4 条机检翻面 + 1 处门禁夹具翻面，按 §8.3 需带负例 |

结论：claim 的「B 明显更便宜」成立；但「B 的流程成本≈1 次文档裁定、落点可后定」被低估（需带签字记录），
且「A 只改 3 处机检」少算 1 处（`test/ast/p209_tozero_state.sh`）。

## E5：对 claim 最强论点的 steelman

**claim 最强论点（我按最强形式重述）**：`b=1` 不是 B 新造的例外，而是**既有门禁的当前期望态**——
`test/ast/p209_tozero_state.sh:35,50` 已把 `b_mutable_defs=1` / `rows=1 scan=1 diff=0` 钉死并由
`check-ast.sh:2834` 实跑，`--class b`/`--register`/`--selftest` 全绿（我实测复现），D-117 的契约只在
`(a)` 上设 0 目标（D-117:1、:49；阶段 II 卡:71）；而 B 零 ABI 变化（我实测 `grep -c` = 1），
A 却要删跨单元导出符号 `pkg_g_pkg`（`bootstrap/ct-ast/PkgText.h:63`，128 处）+ 翻 4 处正/负例 + 逐次 CI，
属独立 ABI 立项（D-117:63-64 自己就这么定性）。

**我承认它对的部分**：机械事实我一条都反不掉；A 的成本与风险量级我实测确认（删定义同时红 4 条），
「A 是独立 ABI 工作、不该塞进阶段 II 收口」这一点，我作为 REV 无法证伪。

**但它只举证了一半**：「B 风险低」不等于「B 是现行规则认可的终态」。现行规则里 `b=1` 的定性是
**待裁决**（D-117:2072-2073），而把「待裁决」改成「明示例外」需要一份带签字记录（D-117:3-4 已 accepted），
且这份例外**没有机检槽位**（register 四列无 exception 列、`check-dg09-scope.py:20` 的唯一 exception 是扫描
语法例外）。所以 B 的合法性不是「机械事实的自然承认」，而是「一次尚未发生的规则变更」——claim 的
J-1/J-3 把这两件事混同了。

---

**REV 结论（一句话）**：claim 的东证（E1 全部复现、B 不违 D-117 的授权边界、ABI 零变化、A 风险确实更高）
成立，但 **J-3「完成态可机械验证」与「例外可机械登记且不会扩散」不成立**（门禁对收口前后不可区分，
例外无机器槽位），且 E4 少算 1 处门禁夹具、低估 B 的签字成本 —— 故 **部分成立**。
