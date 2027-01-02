# 六项 Issue 队列 REV 复核记录（2026-12-16）

> 中文 · REV 席位复核。单会话偏离下为席位记录。判定凭**独立复现**，不沿用 DEV
> 处置段的自述结论；每项都重跑其引用的夹具或计数命令，并交叉核对 fix/红提交的
> 存在性、路径集合与先红后绿顺序。

## 1 复现基线

- 仓库：`/Users/samxx/dsh-ws/ct-lang`，工作树 tip `dad5ac3f2`（`docs(board): SH-180 done`）；
- 种子编译器：`/tmp/ct-seed-s202`（仓库外固定种子，未重签），用于自举与 T-7 基线口径；
- 被测编译器：由 tip 源码现编

  ```console
  $ mkdir -p /tmp/rev-o && TMPDIR=/tmp/rev-o /tmp/ct-seed-s202 build --emit-c \
        -I selfhost/ct-ast selfhost/ct-ast/main.ct -o /tmp/rev-o
  rc=0
  $ cc -Wall -Wextra -std=c99 -D_DEFAULT_SOURCE -I /tmp/rev-o /tmp/rev-o/*.c -o /tmp/rev-ct
  cc_rc=0   # 零 warning、零 error
  ```

  即 `/tmp/rev-ct` 是**当前工作树源码**的产物，不是仓库内 `bootstrap/` 预编译件；
- 计数工具：`tools/type_cap_report.py`（`--type` 读 `methods=`/`baseline=`，`--check` 读全局判定）；
- 夹具：`test/gates/s702_*`、`test/gates/sh180_pkginstall_kind.sh`、`test/gates/sh213_bootstrap.sh`、
  `test/ast/lang72_try_owning.sh`、`tools/oo-gates.sh`、`test/pkg/run.sh`；
- 提交核对：`git show --stat <sha>` + `git merge-base --is-ancestor <红> <绿>`。

## 2 逐条结论

| 项 | 复现命令 | 结果 | 判定 |
| --- | --- | --- | --- |
| LANG-72 | `bash test/ast/lang72_try_owning.sh /tmp/rev-ct` | `g ok=0 refs=1 live=1` / `g after release live=0` / `ok error payload held once (refs=1)` / `ok nothing leaks after release (live=0)`，rc=0 | `verified` |
| SH-178 | `python3 tools/type_cap_report.py --type Parser` + `bash test/gates/s702_parser_wrappers.sh` | `Parser fields=6 methods=17 baseline=33 delta=-16`；4/4 ok，rc=0 | `verified` |
| SH-179 | `python3 tools/type_cap_report.py --type LowerSession` + `s702_lower_session_batch1..4.sh` | `LowerSession fields=7 methods=86 baseline=160 delta=-74`；1→6/6、2→7/7、3→6/6、4→6/6，均 rc=0 | `verified` |
| SH-180 | `python3 tools/type_cap_report.py --type PkgInstall` + `bash test/gates/sh180_pkginstall_kind.sh` + `bash test/pkg/run.sh` | `PkgInstall fields=10 methods=15 baseline=15 delta=+0`；4/4 ok rc=0；`170 passed, 0 failed` | `verified` |
| SH-213 | `bash test/gates/sh213_bootstrap.sh` + tip 源码自举 | `ok one impl ExprTypesHost block` / `ok get() returns once`，rc=0；`--emit-c` 自举 rc=0 | `verified` |
| SH-214 | `bash test/gates/s702_lower_session_batch4.sh` + `cc -Wall -Wextra` + `--type LowerSession` | 6/6 ok rc=0（含 `LwStmtRec impl left LowerSession`、`impl LwStmtRec for LwStmtStep present`）；cc 零 warning；methods=86 | `verified` |

### 2.1 全局计数与其它门禁

```console
$ python3 tools/type_cap_report.py --check
type_cap_report: OK (84 pinned type(s), 40 over-cap behaviour type(s), 36 row-with-methods type(s), 0 removed)
rc=0

$ bash tools/oo-gates.sh
oo-gates: OK (4/4 OO ratchet checks green)
rc=0

$ python3 tools/check-naming.py            # 无参数时只打印帮助
```

### 2.2 提交层核对（六项共同的 T-7 / 路径判据）

| 项 | 红提交 | 实现提交 | `git show --stat` 路径命中 | 红为绿的祖先 |
| --- | --- | --- | --- | --- |
| LANG-72 | `e268547ee`（只加夹具 42 行） | `b43fe5704`（父=`e268547ee`） | `selfhost/ct-ast/emit/EmitWriters.h.ct` 49 行、`EmitterTry.h.ct` 10 行 | 是 |
| SH-178 | `4dd04a463`（只加夹具 37 行） | `236b1fd4b`（父=`4dd04a463`）、`84854663e` | `grammar/Parser.h.ct`、`grammar/ParseUtilOps.type.ct`、`cli/Driver.h.ct`、`grammar/ParseUnit.h.ct` | 是（批 2） |
| SH-179 | 批 1 `78142bfbe`（DEV 记） | `7c1ae4859`、`57c157362`、`39618cbd4`、`d5a88d2ca` | 四批均触 `lir/Lower*.h.ct` + `selfhost/types.tsv` + `lir/module.toml` | 四份 batch 夹具均随批入库 |
| SH-180 | `7aa8d5932`（只加夹具 30 行） | `0bf40b323`（父=`7aa8d5932`） | `selfhost/types.tsv`、`tools/gates/type-cap-baseline.tsv`、issue 本身 | 是 |
| SH-213 | `090ae0663`（只加夹具 36 行） | `cd1791753` | `selfhost/ct-ast/grammar/ExprTypes.h.ct` 在列 | 是 |
| SH-214 | —（随批 4 夹具 `s702_lower_session_batch4.sh` 42 行入库） | `d5a88d2ca` | `lir/LowerStmt.type.ct` 699 行、`lir/LowerSession.type.ct`、`issues/selfhost/sh214-*.md` | 夹具与实现同提交（见 §4.2） |

## 3 与 DEV 自述的具体对照

1. **LANG-72**：DEV 证据与实测逐字相同（refs=1 / live=0）。实现侧核对到
   `try_release_payload(ety, "_ct_e", "x")` 与 `try_release_payload(ety, eq, "")`
   两处（修正版与修正点状版），与 DEV「两处 `ety[0]` 分支」一致。**A2（值上下文
   host Drop）与字段宿主 `h.slot?` 仍标未做**，本复核只确认 A1/A3 口径。
2. **SH-178**：DEV 记 `methods 17 baseline=33`，实测一致；`baseline=33` 而非原文
   的 14，是因为批 1 已把 pin 从 14 下调到 33——与「only-down、pin 只随实际计数下调」
   一致，不构成放宽。
3. **SH-179**：DEV 记四批 160→139→113→105→86，实测末端 86（`baseline=160` 未动）。
   四份 batch 夹具的 `<=` 阈值（139/113/105/86）与 DEV 表格的数字一一对上。
4. **SH-180**：`PkgInstall` 在 `selfhost/types.tsv:521` 与
   `tools/gates/type-cap-baseline.tsv:67` 两处都是 `session`，pin 数值 15 未变；
   `--check` 未再报 `pinned kind changed`。DEV「等价于一次有据的 kind amend」的
   说法在机械判据上成立，但**机制层面 `--amend --decision` 仍未实现**（见 §4.1）。
5. **SH-213**：`ExprTypes.h.ct` 现只剩**一个** `impl ExprTypesHost`（:280），
   `ck_type_text` 递归体回到文件级 static（:1027），host 方法委托（:298-300），
   重复 `return &g_expr_types;` 已删。tip 源码用种子自举 rc=0。
6. **SH-214**：DEV 的根因「`use Trait` 要求实现全部 19 条 proto」与批 4 实测一致
   （`LwStmtStep` 宿主在位、`LowerSession` 到 86）；`cc -Wall -Wextra` 零 warning，
   与 DEV「零 warning 零 error」吻合。

**未发现与复现相冲突的 DEV 主张**；下文 §4 列出的是**证据链缺口**，不改变六项的
复现结论。

## 4 未覆盖声明（诚实边界）

1. **全量 `selfhost/check-ast.sh` 未由 REV 重跑**（单跑约 40 分钟）。六项涉及的
   `1897/0/6` 或 `1898/0/6` 一律视为 **DEV-recorded, not re-run by REV**；REV 只跑到
   「tip 源码自举 rc=0 + `cc -Wall -Wextra` 零告警 + 相关夹具全绿 + `type-cap --check`
   绿 + `oo-gates` 4/4」这一层，不据此宣称全量门禁绿。
2. **`selfhost/check-seed.sh` / `gen-seed.sh` 未由 REV 重跑**（两轮重签耗时长且会改写
   `bootstrap/`）。seed 逐字节不动点、`126 .c / 128 .h` 这类数字均为 DEV 记录。
3. **LANG-72 的 A2 / A4 / A5 未覆盖**：夹具只断言 A1（refs=1）+ 释放后 live=0；
   值上下文 `T v = inner()?;` 的 host Drop、≥3 层 `?` 深链负例、ASan/UBSan/LSan
   组合均未在本次复现，与 DEV 自己标注的「未做 A2」一致，故本项按**部分**收口
   （A1/A3 已验，A2 仍 open 在正文中）。
4. **`cd1791753` 是 327 文件的 release 提交**（含 `CTC_VERSION`、README、CHANGELOG、
   seed 重签与源码修复）。SH-213 的源码修复确实在其中，但**一提交一事**（§8.3）
   在形式上不满足；REV 只核对了「源码修复在列、自举 rc=0」，未拆分评估该提交的
   其余 300+ 文件，也未判断其版本落点是否一次改全（属 `g4-version` 时点检查）。
5. **SH-180 的 kind amend 机制缺口（已由 battle 裁定 + D-100 收口）**：
   `--amend --decision` 未实现，本批直接改了 `types.tsv` + baseline TSV 两处标签。
   battle `sh180-kind-amend` 裁定：**目的上不违规**（`row → session` 是收紧方向，
   fields pin 只在 `kind != row` 时生效；两 pin 数值未动；且 `oo-type-spec.tsv:147`
   已于 2026-12-12 由 ARCH 预先签署 `kind_after=session`），**程序上有偏离**
   （绕过了尚不存在的可复现 amend 动作）。已补签
   [D-100](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-100.md)，它**认受内容、不认受方法**；`--amend --decision`
   的实现登记为后续项。
6. **SH-179 批 2 红证 sha（已补正）**：复核时 DEV 表格写作 `4fa...`（截断），
   未能定位。**后续定位到实际提交为 `b4fa68f15`**（`test(gates): s702 lower_session
   batch2 红`，只加夹具、5 条断言），且 `git merge-base --is-ancestor b4fa68f15
   57c157362` 为真 —— 红/绿顺序成立。DEV 表格已改回完整 sha。
7. **SH-214 缺口**：批 4 夹具与实现同提交入库（`d5a88d2ca`），不存在独立「只含测试与
   红证」的 T-7 提交；DEV 正文里 39×E-IR-103 的红态输出**未留原始日志**（只有转述）。

## 5 状态变更

以下六条由 REV 将 front-matter `status: open` → `status: verified`，并在正文末尾
追加 `## REV 复核（2026-12-16）` 段（命令 + 关键原始输出行 + 判定）：

- [LANG-72](../../issues/lang/lang-72-question-owning-payload-overretain.md)（部分验证：A1/A3；A2 仍 in-body 未做）
- [SH-178](../../issues/selfhost/sh178-parser-type-cap.md)
- [SH-179](../../issues/selfhost/sh179-lowersession-type-cap.md)
- [SH-180](../../issues/selfhost/sh180-pkginstall-type-cap.md)
- [SH-213](../../issues/selfhost/sh213-multi-impl-method-registration.md)
- [SH-214](../../issues/selfhost/sh214-lwstmt-trait-host-lir.md)

无 `reopened`，无 `不可判定`。

- 复核：REV（2026-12-16，本会话席位）
- 签收：EDITOR（2026-12-16，本会话席位，单会话偏离）
## 6 补证：S7-04 复核提出的 T-7 缺口（2026-12-16）

REV `s704-closeout` 在 S7-04 追加项复核中指出两项 T-7 缺口，现补证：

**缺口 A：`cb2b8fe01`（`--amend --decision`）无独立红提交。**
在父提交 `2d5b91254` 上跑该夹具，红态完整可复现（`baseline: 2d5b91254`）：

```console
$ git archive 2d5b91254 | tar -x -C /tmp/t7v && cp test/gates/sh180_amend_decision.sh /tmp/t7v/test/gates/
$ cd /tmp/t7v && bash test/gates/sh180_amend_decision.sh; echo rc=$?
ok   --amend without --decision is refused
FAIL sh180a: refusal does not mention --decision: usage: type_cap_report.py [-h] [--root ROOT] [--baseline BASELINE] [--check]
                          [--write-baseline] [--type TYPES] [--selftest]
                          [--json]
type_cap_report.py: error: unrecognized arguments: --amend
ok   --amend with an unknown decision id is refused
FAIL sh180a: docs/decisions/D-100.md missing
grep: docs/decisions/D-100.md: No such file or directory
FAIL sh180a: D-100 does not name kind_before
grep: docs/decisions/D-100.md: No such file or directory
FAIL sh180a: D-100 does not name row
grep: docs/decisions/D-100.md: No such file or directory
FAIL sh180a: D-100 does not name kind_after
grep: docs/decisions/D-100.md: No such file or directory
FAIL sh180a: D-100 does not name session
grep: docs/decisions/D-100.md: No such file or directory
FAIL sh180a: D-100 does not name signer
ok   type-cap --check green
rc=7
```

**7 条 FAIL**，其中 `unrecognized arguments: --amend` 与 `refusal does not mention
--decision` 是功能缺失的核心红。夹具与实现同提交，但红态可独立复现。

**缺口 B：批 4 的夹具在最终形态下未跑过红。**
先前写作「以 SH-214 的 39 × E-IR-103 转述补位」——该表述不合格（SH-214 自述
「红态原始日志未随批留档」）。**实测更正**：把最终版夹具放到实现前的提交
`15a3c3b1e`（= `d5a88d2ca^`）上跑，红态可复现（`baseline: 15a3c3b1e`）：

```console
$ git archive 15a3c3b1e | tar -x -C /tmp/t7b && cp test/gates/s702_lower_session_batch4.sh /tmp/t7b/test/gates/
$ cd /tmp/t7b && bash test/gates/s702_lower_session_batch4.sh; echo rc=$?
FAIL s702b4: impl LwStmtRec for LowerSession still in LowerStmt.h.ct
FAIL s702b4: impl for LwStmtStep missing
FAIL s702b4: pub trait LwStmtRec still declared in LowerSession.h.ct
FAIL s702b4: LwStmtStep host missing
FAIL s702b4: LowerSession methods 105 > 86 (LowerSession fields=7 methods=105 baseline=160 delta=-55)
ok   type-cap --check green
rc=5
```

**5 条 FAIL**，含核心的 `methods 105 > 86`。夹具阈值从初版（8 方法 / ≤97）
收紧到最终版（19 方法 / ≤86），方向正确且**确实会红**。

形式上仍缺一个 `test(…) 红` 独立父提交（夹具与实现在 `d5a88d2ca` 同提交），
但红态可独立复现，T-7 的实质（证明断言会红）已满足。
