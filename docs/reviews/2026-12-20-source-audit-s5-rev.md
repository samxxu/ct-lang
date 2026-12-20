# SOURCE-AUDIT S5 REV 复核（2026-12-20）

| 项 | 值 |
| --- | --- |
| 复核对象 | S5 `g1-source-audit` gate 接线：`089d80057`（`tools/gates/source_audit_gate.py`、`tools/check.sh`、`selfhost/check-ast.sh`）；裁决 `battle/s5-audit-gate-placement` |
| 复核基线 | `HEAD = 0a9e18d51`（工作区干净）；S5 提交 `089d80057` 为其父提交；battle 固化为 `d8c3d0cc9` |
| 环境 | Darwin 27.2.0 arm64；`.temp/m2/ct-c8`（`ct-ast v1.8.1`）；Python 3.15.3 |
| 判定 | **首轮 S5 FAIL**：P1-1（`--diff` 口径未接）、P1-2（baseline 抬高无机械保护）、P1-3（新门禁缺负例），见 §2；DEV 修复 `2c4f153d5` 后**修复复核 PASS**（§11），S5 状态已同步 rollout / master-schedule / S2/S3 报告 |

本报告只读复核；未修改 `tools/**`、`selfhost/**`、`test/**`，未改 baseline。裁决要求的 CI governance 覆盖缺口声明见 §4.1。

## 1 复跑命令与原始输出

```console
$ python3 tools/gates/source_audit_gate.py --ct "$PWD/.temp/m2/ct-c8"
source_audit: 571 H finding(s), 0 over baseline
source_audit: 3842 W finding(s)
# rc=0；real 2.56s（热缓存）

$ bash tools/check.sh g1
g1: OK (phase IDs all v<M>-PH-<n>, window W2; 82 card(s), 82 ledger row(s))
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
free_fn_check: OK (23 unit(s), 0 legacy free function(s), 132 tagged exception(s))
type_level_check: OK (239 behaviour type(s), 1 pinned type(s), 0 new free instance/factory)
census: matches the recorded table (128 rows)
feature_audit_check: OK (spec sections, F-IDs, capabilities and coverage consistent)
# rc=0；未设 CT_AST/CT_AUDIT_FACTS，source-audit 段落按裁决为可选、未执行

$ CT_AST="$PWD/.temp/m2/ct-c8" bash tools/check.sh g1
（同上六行）
source_audit: 571 H finding(s), 0 over baseline
source_audit: 3842 W finding(s)
# rc=0；W 明细在 stderr

$ grep -n 'SOURCE-AUDIT S5\|summary:' .temp/m2/check-ast-s5b.log | tail -5
2192:== SOURCE-AUDIT S5: g1-source-audit (H ratchet + W report) ==
2193:  ok    SOURCE-AUDIT S5: H over baseline 0
2195:== summary: 1907 passed, 0 failed, 6 skipped ==
# 引用 DEV 2026-12-20 全量日志；本轮未整跑 check-ast

$ sh test/audit/source_audit.sh
...
source_audit: 14 passed, 0 failed
# rc=0

$ python3 test/docs/check-docs.py
spec pin: skipped (spec not found)
check-docs: OK (7288 relative links in 1033 files, ... v1.8.1, 11 hard gates, ...)
design window: ok (73/12)
# rc=0；门禁数仍为 11，未新增门禁编号
```

针对性负例（均使用 `/tmp` 下的临时 facts / baseline，不入库）：

```console
$ # 合成一条 H7，baseline 为空
$ python3 tools/gates/source_audit_gate.py --facts "$work/facts.json" --baseline "$work/empty.tsv"
source_audit: selfhost/ct-ast/rev_s5_fixture.h.ct/H7 1 > baseline 0
source_audit: 1 H finding(s), 1 over baseline
# rc=1；H ratchet 对“计数增加”真实阻断

$ python3 tools/gates/source_audit_gate.py --ct "$work/no-such-ct"
source_audit_gate: compiler not executable: .../no-such-ct
# rc=2

$ python3 tools/gates/source_audit_gate.py --facts "$work/no-such-facts.json"
source_audit: [Errno 2] No such file or directory: '.../no-such-facts.json'
# rc=2
```

结论：缺编译器、缺 facts 均显式失败，未静默绿；`tools/check.sh g1` 在
`CT_AST`/`CT_AUDIT_FACTS` 可用时调用同一检查、不可用时按 battle 裁决跳过，属于
裁决 A 的可选入口，不作为失败项。门禁编号未新增，check-docs 仍报 11 道硬门禁。

## 2 P1（阻断）

### P1-1（阻断）`--diff` 口径没有接入 G1 / check-all

- 规范：
  - D-074 的 G1 顺序第 5 步是 `source_audit.py --diff`（`docs/decisions/D-074.md:27`），
    且“`git diff <merge-base>` 只判新增/修改行”（`:47`）；
  - D-071 明确“新代码只审 diff……新代码新增债务即红，**即使全树总数没变**”
    （`docs/decisions/D-071.md:21-25`）；
  - D-075 的 S5 交付含 `diff`（`docs/decisions/D-075.md:63`）；
  - battle 裁决的后续第 1 项是“接线 source-audit gate（facts/cache/**diff** + baseline）”
    （`battle/s5-audit-gate-placement/verdict.md:13`）。
- 实现：包装器本身有 `--diff` 参数并会透传（`tools/gates/source_audit_gate.py:27,51-52`），
  但两个调用点都没有传：
  - `selfhost/check-ast.sh:10273` 只传 `--ct`；
  - `tools/check.sh:95` 只传 `--facts`/`--ct`。
  因而 G1/check-all 只跑 baseline 计数模式，新增债务与旧债同 unit/规则抵消时
  （总数不变）会放行，无法满足 D-071 “即使全树总数没变”的硬要求。

复现：

```console
$ grep -n 'source_audit_gate.py' selfhost/check-ast.sh tools/check.sh
selfhost/check-ast.sh:10273:if python3 tools/gates/source_audit_gate.py --ct "$work/ct-ast" >...
tools/check.sh:95:    python3 "$root/tools/gates/source_audit_gate.py"       --facts "${CT_AUDIT_FACTS:-}" --ct "${CT_AST:-ct}"
$ grep -n 'diff' tools/gates/source_audit_gate.py
27:    ap.add_argument("--diff", default="")
51:        if args.diff:
52:            cmd += ["--diff", args.diff]
```

```console
$ # facts 只有 selfhost/ct-ast/rev_s5_fixture.h.ct:2 的一条新 H7；
$ # baseline 把同一 path/H7 钉为 1（模拟“旧债退一条、新债进一条”）
$ python3 tools/gates/source_audit_gate.py --facts "$work/facts.json" --baseline "$work/pinned.tsv"
source_audit: 1 H finding(s), 0 over baseline
# rc=0
```

- 影响：新 H 债务可在同 unit/规则内以“旧债抵消”方式绕过门禁；D-074 要求的
  changed-line 判据在 G1/check-all 路径上实际不存在。
- 修复方向：按 D-074 接 `--diff <merge-base>`（或由 REQ/ARCH 出 decision 明确改写
  D-071/D-074 该口径），并补“旧行不红、新行红、总数不变仍红”的负例。

### P1-2（阻断）baseline 抬高仍无机械保护

- 规范：S2 报告已写明“基线只允许下降；抬高需 decision/用户签字（**S5 接线时加机械保护**）”
  （`docs/planning/s2-source-audit-report.md:24`）；D-071 规定抬高只能走 decision + 用户签字、
  “CI 禁止 `--write-baseline` 抬高”（`docs/decisions/D-071.md:55-59`）；D-076 同
  （`docs/decisions/D-076.md:64,96`）。
- 实现：`tools/gates/source_audit.py:467-471` 的 `--write-baseline` 无条件重写；
  `tools/gates/source_audit_gate.py` 也没有收缩校验。与 `free_fn_check` /
  `type_level_check` 的 shrink-only 行为不一致。

复现（临时 baseline，0 → 1）：

```console
$ printf '...H7\t0\n' > "$work/base.tsv"
$ python3 tools/gates/source_audit.py --facts "$work/facts.json" --baseline "$work/base.tsv" --write-baseline
source_audit: wrote .../base.tsv (1 finding(s))
# rc=0
$ cat "$work/base.tsv"
...H7	1
$ python3 tools/gates/source_audit_gate.py --facts "$work/facts.json" --baseline "$work/base.tsv"
source_audit: 1 H finding(s), 0 over baseline
# rc=0
```

- 影响：任何人改 baseline 抬高计数即可让门禁转绿，无需 decision / 用户签字；
  这使 P1-1 的计数模式缺口进一步扩大。

### P1-3（阻断）新门禁没有可失败的负例 fixture

- 规范：G8“门禁变更带负例”（`AGENTS.md:85`、`docs/spec/ai-coding-workflow.md:1109`）；
  battle 判据 J-3 要求 facts 生成/缓存/失败面清晰、缺编译器或缺 facts 不得静默绿（负例/报告）。
- 实现：S5 提交只改三份产品/门禁文件，没有测试提交或夹具：

```console
$ git show --name-only --format='' 089d80057
selfhost/check-ast.sh
tools/check.sh
tools/gates/source_audit_gate.py
$ grep -rn 'source_audit_gate' test/
（无输出）
```

  现有 `test/audit/source_audit.sh` 14/14 只覆盖 `source_audit.py` 的 H/W 规则，不覆盖
  包装器的缺编译器/缺 facts、baseline 通过/失败、`--diff` 或 check-ast 挂钩。P1-1 /
  P1-2 没有对应负例正是这一缺口的直接后果。本轮手工负例（§1）证明行为存在，但不入账、
  不可回归。

## 3 已确认通过项

| 项 | 证据 | 结果 |
| --- | --- | --- |
| check-all gate 8 后硬执行，复用刚构建的 `$work/ct-ast` | `selfhost/check-ast.sh:10272-10277`；`selfhost/check-all.sh:113,134`；日志 `2192-2195` | 通过 |
| H 计数增加会阻断 | §1 合成 H7，`1 > baseline 0`，rc=1 | 通过（仅计数模式） |
| W 只报告、不阻断 | `source_audit.py:438-445` `--warn` 恒 0；包装器忽略 W 退出 | 通过 |
| 缺编译器 / 缺 facts 显式失败 | §1 rc=2 两条 | 通过 |
| G1 可选入口按 battle 裁决 | `tools/check.sh:94-95` 条件调用；`CT_AST` 路径实测 rc=0 | 通过 |
| 不新增门禁编号 | `tools/check.sh:164-178` 仍无 `g1-source-audit` 分支；check-docs 报 11 hard gates | 通过 |
| 规则仍在 `source_audit.py` 读 JSON，不重实现 parser | 包装器只调用 `ct_audit_all.py` / `source_audit.py` | 通过 |
| 性能目标（G1 新增 <6s） | 热缓存整条 gate 2.56s | 通过（单次观测） |

## 4 P2

### 4.1 CI governance 覆盖缺口（裁决要求的显式声明）

原 S5 交付没有报告文档；在 `docs/planning/s3-source-audit-report.md`、
`docs/planning/feature-audit-rollout.md`、`docs/planning/master-schedule.md`
中检索不到 governance 覆盖缺口的声明。按 `battle/s5-audit-gate-placement/closed.md:8`
与 `verdict.md:9`，本报告显式声明：

- `.github/workflows/ci.yml:37` 的 governance job 调用
  `tools/ci-gates.sh g1 g2 g4 g5 g6 g7 g9 oo`；`tools/ci-gates.sh` 直接执行
  `bash tools/check.sh g1`，没有设置 `CT_AST`/`CT_AUDIT_FACTS`；
- `tools/check.sh:94-95` 在两者皆空时不调用 source-audit，因此 **governance job 的 G1
  不覆盖 g1-source-audit**；
- g1-source-audit 的硬阻断实际由 `selfhost/check-all.sh` gate 8（`check-ast`）
  承担；governance job 仍只做无编译器门禁。不得把该 job 的 G1 绿写成 source-audit
  全覆盖。

本声明不改变 S5 FAIL 的判定；修复后的 S5 报告/规划行应保留此边界（或改由
CI 提供 facts 后收紧，需另立 decision）。

### 4.2 check-all 成功输出隐藏 W 报告

`selfhost/check-ast.sh:10273-10277` 把包装器的 stdout/stderr 重定向到临时文件，
成功时只打印 `ok SOURCE-AUDIT S5: H over baseline 0`；W 的 3842 条汇总只在
`source_audit_gate.py --ct`/`CT_AST g1` 直接运行时可见。D-074 §5 要求 W 报告；
建议成功行一并打印 W 计数（W 明细可保留在 stderr 文件），避免 hard gate 输出只见 H。

### 4.3 文档时效

- `docs/planning/s3-source-audit-report.md:4,26` 仍写“S5 G1 接线仍未做”；实际已有
  gate 接线但本轮复核未过，待修复后更新措辞。
- `docs/planning/s2-source-audit-report.md:4,23-24` 同样写 S5 未做 / 待加机械保护。
- `docs/planning/feature-audit-rollout.md:127` 的 S5 行仍只有“G1 集成”；
  `docs/planning/master-schedule.md:41` 的 S5 G1 行仍是“待 S4”（S4 已复核通过）。
  本轮失败，不更新这些状态；修复后应连同 S5 报告一并同步。

## 5 覆盖范围

- 规范/决策：`AGENTS.md` §5.4/§6.4/§8.3、`docs/spec/ai-coding-workflow.md` §8.2；
  D-069～D-076（重点 D-071/D-074/D-075/D-076）；`battle/s5-audit-gate-placement`
  全套（question/claim/counter/verdict/closed/verify.json）。
- 代码/脚本：`tools/gates/source_audit_gate.py`、`tools/gates/source_audit.py`
  （`findings` / `baseline_failures` / `main`）、`tools/ct_audit_all.py`（facts 与
  缓存键）、`tools/check.sh` 的 `g1`、`selfhost/check-ast.sh` 末尾 S5 段、
  `selfhost/check-all.sh` 的 G1/gate 8/`CT_AST_KEEP`、`test/audit/source_audit.sh`、
  `tools/gates/source-audit-baseline.tsv`、`tools/ci-gates.sh`、`.github/workflows/ci.yml`。
- 提交：`089d80057`（对象）；`d8c3d0cc9`（battle 夹具）；`0a9e18d51`（当前 HEAD，
  非 S5 对象）。
- 复跑：§1 全部命令；另做合成 H7 阻断、缺编译器/缺 facts、baseline 抬高三组临时负例。

## 6 未覆盖声明

- 未完整重跑 `selfhost/check-ast.sh` / `selfhost/check-all.sh`；check-ast 全量结果
  引用 DEV 日志 `.temp/m2/check-ast-s5b.log`（1907 passed, 0 failed, 6 skipped），
  独立复跑为 gate 直跑、两次 G1、`source_audit.sh`、check-docs 与三组临时负例。
- 未运行 `check-seed`、goldens、sanitizers、G7、`lint`、完整 G8；未执行 CI
  governance job（仅静态核对 `ci.yml`/`ci-gates.sh`/`check.sh`）。
- `--diff` 在真实 merge-base 上的行为未运行（P1-1 已由调用点缺失与代码路径静态确认）；
  未对 571 条 H finding 逐条人工判定。
- 性能只有一次热缓存观测（2.56s），未做冷路径分层测量；未评估 `--files` 缓存失效的
  并发场景。

## 7 主张一致性

| 主张 | 复核方式 | 结果 |
| --- | --- | --- |
| gate 直跑 H 571 / 0 over baseline、W 3842 | §1 | 已验证 |
| H ratchet 阻断新增计数 | §1 合成 H7 rc=1 | 已验证（仅 baseline 计数模式） |
| D-074/D-071 的新增行 diff 判定 | 调用点无 `--diff`；§2 P1-1 | **未满足** |
| baseline 只降不抬 | `--write-baseline` 0→1 rc=0；§2 P1-2 | **未满足** |
| 缺编译器/缺 facts 不静默绿 | §1 rc=2 两条 | 已验证 |
| G1 可选入口 | `tools/check.sh:94-95`；无 compiler 时 g1 rc=0、有 `CT_AST` 时 rc=0 | 已验证，符合 battle A |
| 不新增门禁编号 | check-docs 11 hard gates；`tools/check.sh` case 分支 | 已验证 |
| check-all 输出有 SOURCE-AUDIT S5 行 | 日志 `2192-2195` | 已验证（引用 DEV 日志） |
| 新门禁带负例 | 提交无 test/夹具；§2 P1-3 | **未满足** |
| CI governance 覆盖缺口显式声明 | 原交付文档无；§4.1 本报告声明 | 原交付未满足；本报告已声明 |

## 8 文档时效

- `stale_docs`：4 处——`docs/planning/s3-source-audit-report.md:4,26`；
  `docs/planning/s2-source-audit-report.md:4,24`；
  `docs/planning/feature-audit-rollout.md:127`；
  `docs/planning/master-schedule.md:41`。本轮失败不改其状态，另见 §4.3。
- `unverified_claims`：0（本报告复核过的主张均有 §1 命令或静态锚点；P1 为已证伪的
  规范符合性，不是“未验证”）。
- `docs_without_gate`：1——S5 交付没有报告/文档门禁来承载 battle 要求的 CI
  governance 覆盖缺口声明；本次由复核报告承担（§4.1）。

## 9 安全

- 机械项：本轮只读复核并新增 `docs/reviews/**` 一份；未新增依赖、锁文件、网络调用、
  二进制或 C/unsafe 代码；未发现凭据/令牌操作。包装器等 S5 实现运行本地
  `ct_audit_all.py`/`source_audit.py` 子进程，临时目录落在 `TMPDIR` 或项目根并在
  finally 清理，读取的 `CT_AST`/`CT_AUDIT_FACTS` 为本地路径；未运行 G7（见 §6）。
- 深度项：未审；不在本次 REV 的验收范围。S5 没有新增网络/外部系统输入面。

## 10 首轮状态同步与后续（历史）

- 首轮 S5 保留“待 REV 复核”，未更新 rollout / master-schedule。
- 首轮要求 DEV 修复的 P1-1/P1-2/P1-3 与 P2 项，均由 `2c4f153d5` 修复后再复核，结果见 §11。

## 11 修复复核（DEV `2c4f153d5`）

判定：**修复复核 PASS**——P1-1/P1-2/P1-3 全部关闭；复核时 `HEAD = origin/main = 2c4f153d5`，工作区干净。

- P1-1 关闭：`tools/gates/source_audit_gate.py:23-35` 的 `default_diff_base()` 先取 `CT_AUDIT_DIFF`，否则 `git merge-base HEAD origin/main`；`:64-76` 在基线 ratchet 后用该 base 真实调用 `source_audit.py --diff <base>`。独立合成 facts（`selfhost/ct-ast/grammar/Expr.h.ct:2031`，位于 `103cff853..HEAD` 的改动行）：`--diff 103cff853` rc=1、`1 H finding(s), 1 over baseline`；baseline 把该 `path/H7` 钉为 1 时全树 `0 over baseline`、diff 仍 rc=1（总数不变仍红）；finding 改到旧行 `:1` 时 diff rc=0（旧行不追溯）；不传 `--diff` 而设 `CT_AUDIT_DIFF=103cff853` 同样 rc=1，默认 base 为 `HEAD` 时该合成 facts 的 diff 为 0 条。
- P1-2 关闭：`--write-baseline` 对任一 `path/rule` 上升（0→1、1→2）一律 rc=1、打印 `refusing baseline raise`、原文件字节不变；降低（1→0）仍 rc=0；无 `--force`，仓库内唯一写 baseline 的代码路径仍是 `source_audit.write_baseline`（本提交未改 baseline 文件）。
- P1-3 关闭：新增 `test/audit/source_audit_gate.sh`（H 超基线红、缺编译器 rc=2、缺 facts 拒绝、baseline 抬高拒绝，4/4），由 `selfhost/check-ast.sh:10273-10277` 调用；`check-all` gate 8 经 `check-ast` 覆盖该夹具。
- 复跑：`source_audit_gate.py --ct "$PWD/.temp/m2/ct-c8"` → H 571/0、W 3842、rc=0；`source_audit_gate.sh` 4/4；`source_audit.sh` 14/14；`bash tools/check.sh g1` 与 `CT_AST=… bash tools/check.sh g1` 均 rc=0。修复前完整 check-ast 日志 `.temp/m2/check-ast-s5b.log:2192-2195` 为 1907 passed / 0 failed / 6 skipped，含 `ok SOURCE-AUDIT S5`。
- 保留 P2（非阻断）：
  1. **CI governance 覆盖缺口不变**：governance job 不设 `CT_AST`/`CT_AUDIT_FACTS`，其 G1 不含 `g1-source-audit`，硬阻断由 `check-all` gate 8 承担（`.github/workflows/ci.yml:37`、`tools/check.sh:94-95`）；§4.1 的显式声明保留，不写成 G1 全覆盖。
  2. `default_diff_base()` 在 `merge-base` 取不到时返回空串，diff 被静默跳过、只跑全树 ratchet；CI `fetch-depth: 0` 下 `origin/main` 存在，但该降级无提示。
  3. 已提交夹具未含 diff 的“新行红/旧行不红/总数不变仍红”用例；`source_audit_gate.sh` 只覆盖 H 超基线/缺输入/抬高拒绝，本轮 diff 结论靠上述手工合成 facts 复现（建议后续入夹具）。
  4. 修复后未整跑 `selfhost/check-ast.sh` / `check-all`；S5 两段已独立跑通。check-ast 成功行已改带 `tail -n 1`（实测为 `source_audit: 3842 W finding(s)`），§4.2 已缓和，W 明细仍在 stderr 文件。
