# SH-194 · 方法体 libc 直调棘轮门禁（ratchet，零源码改动）

| 项 | 值 |
| --- | --- |
| 模块 | tools/gates（新门禁） |
| 严重度 | P2（防回潮棘轮；纯门禁、零源码改动、不阻塞在途） |
| 状态 | **verified** |
| 证据 | REV 签收（2026-12-18 窗）：注入必红 + 接线 6 检 + T-7 祖先关系，见文末「REV 签收」 |
| 窗口 | **12-17～12-19（提前，USER 2026-12-16 批准；原 01-22～01-24 作废）**（与 SH-177 同 `tools/` 线窗；[D-095](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-095.md)） |
| 锚点 | `17deab1cd`，2026-12-13 |
| 来源 | 独立狗粮化分析报告建议二（[D-095](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-095.md) 采纳） |

## 现状（口径修正 2026-12-14：**基线采用 Mode 3 干净口径**）

verbatim `grep -F` 口径有 **206 个误报**（90 个 `*_free(` 方法名被计入 `free(`、16 个 `vsnprintf(` 计入 `snprintf`、68 处注释/字符串）——**棘轮口径定为 Mode 3**：剥离注释与字符串字面量后按 `\b<sym>\s*\(` 计数（[SH-208](sh208-gate-metric-hygiene.md) 落实剥离器）。

Mode 3 基线（`68c345c71`，2026-12-14 狗粮化评审 Direction J）：`strcmp` 1,442、`strlen` 391、`memcpy` 89、`memcmp` 21、`snprintf` 269、`malloc` 66、`realloc` 94、`free(` 541、`void *` 486；98 文件逐文件 pin 表见 [2026-12-14 狗粮化评审](../../docs/reviews/2026-12-14-selfhost-dogfooding-review.md) §J。旧 verbatim 数字（§3.8.1/2026-12-13）仅作历史对照，不作 pin。

## 门禁设计

- 口径：**Mode 3**（剥离注释/字符串 + `\b<sym>\s*\(`），`selfhost/ct-ast/**/*.ct` 逐文件 pin、只降不升（与 `free_fn_check` 同模式）；
- 防钻空：`malloc` 自身在钉面内，"堆分配替代栈缓冲"的绕行会抬高 `malloc` 计数被本门禁直接拦截；`dogfood_metrics.py` 的 fixed_buf 绕行原路（DG-08）由 SH-208 修复；
- 例外：`.m.ct` shim 层与 `ct-free: ffi` 标签段豁免；
- 落点：`tools/gates/libc_ratchet_check.py` + `tools/gates/libc-ratchet-baseline.tsv`；接 `tools/check.sh`；
- selftest 带 5 个负例夹具。

## 验收

- 门禁上线当日全绿（基线 = 上线时点实测）；人为注入一个新 `snprintf` → 红；
- `check-all` 绿；口径脚本与计数说明落 `docs/design/` 或门禁 docstring。

## 处置（DEV，2026-12-16）

**红证** `9048b1eba`（baseline `2ae50ca8a`）：夹具首条即红
`tools/gates/libc_ratchet_check.py does not exist`，rc=1。

**实现**：

| 落点 | 内容 |
| --- | --- |
| `tools/gates/libc_ratchet_check.py` | Mode 3 计数（复用 SH-208 的 `strip_comments_and_literals`）+ 逐文件 pin + `--report` / `--write-baseline` / `--selftest` |
| `tools/gates/libc-ratchet-baseline.tsv` | 129 个 `.ct` 单元逐文件 pin（`.m.ct` 豁免） |
| `tools/check.sh` | 新增 `libc-ratchet` 子命令（selftest + 真实树）；**不新增门禁编号**（挂 g1 的「不新增自由函数债」族），`run_gate` 计数仍 11 |

**Mode 3 基线（上线时点实测，129 单元）**：

```console
$ python3 tools/gates/libc_ratchet_check.py .
libc-ratchet: OK (129 units, Mode 3; strcmp=1447 strlen=394 memcpy=90 memcmp=28
snprintf=269 malloc=66 realloc=95 free=542 void *=486)
```

`void *` 486 与评审 Direction J 的 `68c345c71` 基线**逐字一致**，其余因 12-14 后的
代码演进小幅上浮（strcmp 1442→1447 等），按「基线 = 上线时点实测」口径重钉。

**绿证**：

```console
$ bash test/gates/sh194_libc_ratchet.sh; echo rc=$?
ok   libc ratchet green on the real tree: libc-ratchet: OK (129 units, Mode 3; ...)
ok   Mode 3 counts only the real call (demo/Demo.h.ct strcmp=1)
ok   an injected strcmp turns the gate red (… strcmp 3 > pinned 1 (only-down))
ok   --write-baseline refuses to raise a count
ok   wired into tools/check.sh
sh194_libc_ratchet: OK
rc=0
$ python3 tools/gates/libc_ratchet_check.py --selftest
libc_ratchet selftest: ok (6 cases)
```

**口径说明**：`--write-baseline` 允许为新单元建行（一次性 onboard / 拆单元搬代码），
但任何**已有行**的上升都被拒——新债拦截在 `check()`，所以 onboard 能力不开口子。

## REV 复核（2026-12-16，席位）——**门禁在 HEAD 为红，且未被任何门禁链调用**

本段按标准「独立复现，不沿用处置段自述」记录；**不修改** `status`（仍 `open`），
也不改处置段的任何主张。结论：**本条未达到 §验收「门禁上线当日全绿」**，
且门禁**未接线**，两条都需 DEV 处置。

### 1 红证：棘轮在 HEAD 为红（`free` 31 > pin 27）

```console
$ bash tools/check.sh libc-ratchet; echo rc=$?
libc-ratchet: selfhost/ct-ast/pkg/PkgStore.h.ct: free 31 > pinned 27 (only-down)
rc=1
```

`--selftest` 自身是绿的（`libc_ratchet selftest: ok (6 cases)`），红只出在真实树一侧。

### 2 逐提交二分：红线落在 `a8b802b87`（SH-177 的 fix），不是上线时就有

在**归档副本**上跑（`git archive <c> | tar -x`，不使用工作树产物）：

```console
$ for c in 0a006f3db 1f0ac83e5 a8b802b87; do …; done
0a006f3db -> libc-ratchet: OK (129 units, Mode 3; … free=542 …)          # 上线提交，绿
1f0ac83e5 -> libc-ratchet: OK (129 units, Mode 3; … free=542 …)          # SH-177 红提交前，绿
a8b802b87 -> libc-ratchet: selfhost/ct-ast/pkg/PkgStore.h.ct: free 31 > pinned 27   # 红
```

即：门禁上线时确实全绿（处置段主张成立），**此后被 SH-177 的 fix 弄红而无人察觉**。

### 3 根因：SH-177 的 fix 加了 `free(full); free(r)` 早退分支，pin 未随之下调

`a8b802b87` 对 `PkgStore.h.ct` 的 `sha_collect_rec` 改动逐行如下（`git show --diff-filter=M`
只取 `free(` 相关行）：

```text
-        if (stat(full, &st) != 0) { free(full); free(r); continue; }
+        if (lstat(full, &st) != 0) { free(full); free(r); rc = -1; break; }
+            free(full); free(r); continue;
+            free(full); free(r); rc = -1; break;
```

第一对是**改写**（`stat`→`lstat`，`continue`→`rc=-1; break`），调用数不变；真正新增的是
lstat 之后的两处早退——排除集命中（`S_ISDIR` 且名字属 `.git`/`vendor`/`.ctcache`）
与 symlink/特殊文件硬错。每处 2 个 `free(`，故 Mode 3 实测 27 → 31（**+4**）。
`tools/gates/libc-ratchet-baseline.tsv:99` 的 `PkgStore.h.ct` 行仍是 `… 27 0`。

**这是棘轮的正确行为**（新增免费调用必须显式登记），处置方向是二选一，由 DEV 判定：
①把这三处早退合并成单一 `out:` 出口，调用数回落到 27（棘轮不动）；
②按「新债必须可解释」原则以 `--write-baseline` 之外的**显式下调拒绝**机制登记——
注意 `--write-baseline` 本身**拒绝对既有行升高**，所以 ②需要通过口径评审而非机械重钉。
REV 不替 DEV 选，也不代改 pin。

### 4 接线缺口：门禁与夹具都没进任何门禁链

```console
$ grep -rn "libc-ratchet\|libc_ratchet" tools/ci-gates.sh selfhost/check-all.sh \
      .github/workflows/*.yml tools/ci-preflight.sh
（无输出）
$ grep -rln "sh194_libc_ratchet" --include=*.sh --include=*.yml tools/ selfhost/ .github/ test/
test/gates/sh194_libc_ratchet.sh        # 只有夹具自己，没有任何调用点
```

`test/gates/sh194_libc_ratchet.sh` 的第 5 条「wired into tools/check.sh」只 `grep`
`tools/check.sh` 里出现 `libc_ratchet_check` 字样，**不检验任何门禁链是否真的调用
`tools/check.sh libc-ratchet`**——这与 S2/E8-5 修掉的 `s701` 洞同型（SH-193 教训：
「接到空处的检查器只会报告空」）。当前该夹具单跑为红：

```console
$ bash test/gates/sh194_libc_ratchet.sh; echo rc=$?
FAIL sh194: libc ratchet red: … free 31 > pinned 27 (only-down)
ok   Mode 3 counts only the real call (demo/Demo.h.ct strcmp=1)
ok   an injected strcmp turns the gate red (… strcmp 3 > pinned 1 (only-down))
ok   --write-baseline refuses to raise a count
ok   wired into tools/check.sh
sh194_libc_ratchet: 1 failure(s)
rc=1
```

### 5 建议处置（DEV，不代议）

1. 先修红（§3 二选一），使 `bash tools/check.sh libc-ratchet` 与夹具双双 rc=0；
2. 补一条**接线负例**（同 `s701_oo_negative_wiring.sh` 的做法）：断言门禁链里存在对
   `tools/check.sh libc-ratchet`（或 `libc_ratchet_check.py`）的调用，删掉接线时必红；
   落点必须是既有编号块（`run_gate` 计数保持 11，见 phase 卡 §2.1 缺口 1 的体量修正）；
3. 本条 `status` 归 REV/REQ，DEV 不改。

- 复核：REV（2026-12-16，本会话席位）

## 处置（DEV，2026-12-16，REV 复核 `e49b9098f` 提出的棘轮红）

**红证**（baseline `77ed730b0`，归档副本实跑）：

```console
$ bash tools/check.sh libc-ratchet; echo rc=$?
libc-ratchet: selfhost/ct-ast/pkg/PkgStore.h.ct: free 31 > pinned 27 (only-down)
rc=1
```

**判定**：不是门禁过严，是 SH-177 的 fix 引入的**真实新增调用**——`sha_collect_rec`
在 `lstat` 之后新增了两处早退（排除集命中、symlink/特殊文件硬错），各 `free(full); free(r)`。
处置沿 REV 给出的**方案①（合并出口）**，不改棘轮、不抬 pin。

**修复**（`PkgStore.h.ct` 的 `sha_collect_rec`，**最小改动**）：把 `lstat` 失败、
排除集命中、symlink 硬错这三处早退统一 `goto release;`，复用循环末尾已有的
`free(full); free(r);` 出口；出口追加 `if (rc != 0) break;` 以保持「出错即退出循环」。
**未改动**其余分支（`sha_paths_add` / 递归调用失败那条仍走原来的 `break`）——
首版曾把它们一并并入出口，属越界重构，已回退。

**语义等价**：排除集路径上 `rc` 仍为 0，落到出口后 `free(full); free(r);` 再继续下一条，
与原先的 `free(full); free(r); continue;` 等价；`lstat` 失败与 symlink 路径 `rc = -1`，
出口处释放后 `break`，与原 `free(full); free(r); rc = -1; break;` 等价。

**计数**：`PkgStore.h.ct` Mode 3 `free` 27 → 25，全局 542 → 540。
`--write-baseline` 只能下调既有行（升高被拒），故 pin 同步为 25。

**绿证**：

```console
$ bash tools/check.sh libc-ratchet; echo rc=$?
libc-ratchet: OK (129 units, Mode 3; strcmp=1447 strlen=394 memcpy=90 memcmp=28
snprintf=269 malloc=66 realloc=95 free=540 void *=486)
rc=0
$ bash test/gates/sh194_libc_ratchet.sh; echo rc=$?
ok   libc ratchet green on the real tree: libc-ratchet: OK (…)
ok   Mode 3 counts only the real call (demo/Demo.h.ct strcmp=1)
ok   an injected strcmp turns the gate red (… strcmp 3 > pinned 1 (only-down))
ok   --write-baseline refuses to raise a count
ok   wired into tools/check.sh
sh194_libc_ratchet: OK
rc=0
```

**行为无回归**（改动命中 SH-177 的三条分支，逐条回归）：

```console
$ bash test/pkg/pkg31_sha_collect_store.sh      → pkg31: OK（9/9，含 lstat 失败、symlink 硬错、排除在 lstat 之后）rc=0
$ bash test/pkg/run.sh                          → == summary: 170 passed, 0 failed ==   rc=0
$ bash test/package-conformance/pkg/run.sh      → conformance: 19 passed, 0 failed (data: v2)  rc=0
      ok   digest vector2 (sha256v2:feb53f3f6762881e3973227f48816dbc0787cc09be0c0427282654cc6f03887e)
```

`feb53f3f…` 与 [SH-177](sh177-sha-collect-exclusions.md) 处置段引用的已发布向量**逐字一致**，
已发布摘要不变。

**自举不动点**（源码线改动，必证）：

```console
$ ct build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o .temp/boot8/out   rc=0（零警告）
$ ./.temp/boot8/ct2 build --emit-c … -o .temp/boot8/g2                             rc=0
$ diff -r .temp/boot8/out .temp/boot8/g2                                           rc=0（逐字节一致）
```

**接线缺口未在本批处理**：`tools/check.sh libc-ratchet` 仍不在任何门禁链上，
本批只修红、只下调 pin；**接线 + 接线负例**按 §REV 复核 §5 仍待办（窗口 12-17～19）。
本文件 `status` 不改（归 REV/REQ）。

- 处置：DEV（2026-12-16，本会话席位）

### 既有红，非本批引入：`check-goldens-ast` 6 项 strict-boundary 误红

为本批做回归时跑 gate 12，实测 **27/33 passed、6 failure(s)**。用**改动前**的源码
（`git archive 77ed730b0`）编出对照编译器跑同一套件，失败集合**逐字相同**：

```console
$ diff <(grep FAIL new.log) <(grep FAIL baseline.log) && echo IDENTICAL FAILURES
IDENTICAL FAILURES
```

失败项：`01_trait_basic` / `03_passthrough` / `04_signatures` / `17_heap` /
`25_rvalue_receiver` / `33_own_drop`，形态一律是

```text
error: a strict C boundary forbids '#include'; use .m.ct or <base>.shim.h
error: a strict C boundary forbids function-like '#define'; use an object-like macro or <base>.shim.h
```

与 [SH-181](sh181-strict-boundary-test-helpers.md) 记录的环境面同型（strict 边界把
夹具当仓内语料拒绝）。**REV/REQ 需判定**这是 SH-181 的遗留还是另立的门槛缺陷；
本批不修、不改 goldens、不放宽 strict 规则——修 gate 12 与修棘轮是两件事，不得夹带
（AGENTS §8.3「一提交一事」）。

### 既有红，非本批引入：`p88/metrics` 的 emitted-C 计数差 1

`test/ast/p88_metrics.sh` 另报一项：

```text
FAIL p88metrics: emitted C is 49115 -> 191151, doc says 49115 -> 191152
```

**对照证明与本次改动无关**——用**改动前**源码编出的编译器（`/private/tmp/ctbase/ct`）
在当前树上跑同一套件，给出**逐字相同**的失败行（两个编译器各命中 1 次）：

```console
$ bash test/ast/p88_metrics.sh <baseline-compiler> | grep -c "191151, doc says … 191152"
1
$ bash test/ast/p88_metrics.sh <patched-compiler>  | grep -c "191151, doc says … 191152"
1
```

`docs/history/p88_metrics.md:11` 记 `emitted_after=191152`，实测 191151——差 1 字节，
属文档与实测的口径漂移（历史文档的数值随代码演进漂移），应由 REV/REQ 判定是否
按 V-6 立案。本批不夹带（§8.3「一提交一事」）。

## 处置（DEV，2026-12-16，接线 + 接线负例）

承接上文「接线缺口未在本批处理」。本批只做接线，不动计数、不动 pin、不改判定逻辑。

**落点**：`selfhost/check-all.sh` 新增编号块 **13d) libc ratchet (SH-194)**，调用
`bash tools/check.sh libc-ratchet`，失败即 `fail=1` 计入 `nrun`。**不新增 `run_gate` 行**
——`test/docs/check-docs.py` 把 `run_gate "` 出现次数当硬门禁数并与 README/
`docs/README`/`docs/glossary`/`issues/README` 四处比对，新增一行会连坐 5 个文件；
块内写法与既有 13c 完全同构（`banner` → 调用 → `st=$?` → `nrun+1` → 失败置 `fail`）。
`check-all.sh` 只 `set -u`、无 `set -e`，故 `st=$?` 能正常捕获失败。

**接线负例**：新增 `test/gates/sh194_libc_ratchet_wiring.sh`（6 检）：

| # | 断言 |
| --- | --- |
| 1 | `check-all.sh` 调用 `tools/check.sh libc-ratchet` |
| 2 | 该调用由编号 banner `13d) libc ratchet` 宣告 |
| 3 | 调用**未被** `\|\| true` 掩蔽（fail-open） |
| 4 | `run_gate` 计数仍为 11（不制造计数churn） |
| 5 | **负例**：把调用从副本删掉，检测器必须非零 |
| 6 | 副本保留正文（≥50 行），确保第 5 检不是因副本为空而"通过" |

第 5 检是**真执行**检测器，不是对已改文件再 `grep` 一次——后者是空断言。

**同时修掉 `s701_oo_negative_wiring.sh` 第 5 检的空断言**：原写法 `grep -v` 过滤后仍对
副本 `grep -q` 同一字符串，且 `if` 与 `elif` 条件逐字相同（`elif` 是死代码），该负例
**永远不可能变红**，证明不了任何事。改为 `detect()` 函数执行同一检测并要求非零，另加
「副本保留正文」一条。

**红证**（baseline `0f8502219`，即接线前的 HEAD）：

```console
$ bash test/gates/sh194_libc_ratchet_wiring.sh; echo rc=$?
FAIL sh194w: check-all.sh does not invoke 'tools/check.sh libc-ratchet' (the gate runs nowhere)
FAIL sh194w: the ratchet has no numbered 13d banner in check-all.sh
FAIL sh194w: the negative copy is degenerate; assertion 1 would not be meaningful
sh194_libc_ratchet_wiring: 3 failure(s)
rc=1
```

**绿证**：

```console
$ bash test/gates/sh194_libc_ratchet_wiring.sh; echo rc=$?
ok   check-all.sh invokes the libc ratchet
ok   the ratchet is announced by a numbered 13d banner
ok   the ratchet call is not masked with '|| true'
ok   check-all.sh still declares 11 run_gate blocks (no count churn)
ok   deleting the wiring from a copy turns the detector red
ok   the negative copy keeps the file's body (assertion 1 is meaningful)
sh194_libc_ratchet_wiring: OK
rc=0
$ bash test/gates/s701_oo_negative_wiring.sh; echo rc=$?
… (8 检)
s701_oo_negative_wiring: OK
rc=0
$ python3 test/docs/check-docs.py    -> check-docs: OK (… 11 hard gates …)   rc=0
$ grep -cE '^\s*run_gate\s+"' selfhost/check-all.sh -> 11（计数未变）
```

**注入验证（负例真的会红）**：人工从 `check-all.sh` 删掉 `bash tools/check.sh libc-ratchet`
一行后复跑夹具，第 1 检与第 6 检变红、rc=1；恢复后复绿。

- 处置：DEV（2026-12-16，本会话席位）

## 处置（DEV，2026-12-16，补 13f——接线证明本身也没人跑）

**发现的洞（递归同型）**：本卡与 TEST-34 各自新增了接线负例，用来证明「夹具确实能从
`check-all` 到达」；但**这三个接线负例自己都不在任何门禁链上**：

```console
$ grep -rn "s701_oo_negative_wiring\|sh194_libc_ratchet_wiring\|test34_tsan_wiring" \
      tools/ selfhost/ test/*.sh .github/ | grep -v "^test/gates/"
（无输出）
```

即：`s701_oo_negative_wiring.sh`（E8-5 的接线证明）自 S2 交付起**本地与 CI 都没跑过**，
`sh194_libc_ratchet_wiring.sh` / `test34_tsan_wiring.sh` 同样。手工跑过 ≠ 有人守着；
这正是 SH-193 的教训在第 N 层复现。

**落点**：`selfhost/check-all.sh` 新增编号块 **13f) wiring negatives (E8-5 / SH-194 / TEST-34)**，
一次跑完全部三个接线负例；**文件缺失按失败处理，不 skip**。

**参数注意**：三个夹具的 `$1` 语义不一致——`s701_oo_negative_wiring.sh` 的 `$1` 是
**repo-root**，另两个是 **check-all.sh 路径**。13f **一律不传参数**，各自回落到按
`__file__` 推导的默认值；传同一个值会把 check-all.sh 的文件路径喂给 s701。

**绿证**：

```console
$ bash /private/tmp/sim13f.sh        # 单独模拟 13f 块
ok   …
s701_oo_negative_wiring: OK
sh194_libc_ratchet_wiring: OK
test34_tsan_wiring: OK
block_fail=0 nrun=1
```

**注入验证**：从 `check-all.sh` 删掉 13e 的调用行后复跑 13f：

```console
FAIL test34w: the negative copy is degenerate; assertion 1 would not be meaningful
test34_tsan_wiring: 3 failure(s)
FAIL: 13f) wiring negatives (exit 1)
block_fail=1 nrun=1
```

即「接线被删除」现在会被本地 `check-all` 抓到——补上了 E8-5 一直缺的那一环。
恢复后 13f 复绿。`run_gate` 计数仍 11。

- 处置：DEV（2026-12-16，本会话席位）

## 红例消解（DEV，2026-12-16，按 D-23① 重 pin 后）

本卡 §「既有红，非本批引入」登记的 `p88/metrics` 差 1 字节，已按
[D-23](https://github.com/samxxu/ct-governance/blob/main/docs/planning/task-dispatch-2026-12-13.md)（`8cb6077bb` 裁定、
`4a12186a8` 落地）以**双编译器实测 191151** 重 pin 消解。

```console
$ bash test/ast/p88_metrics.sh <ct-ast>
  p88metrics: emitted C 49115 -> 191151
  p88metrics: 9 passed, 0 failed                      # 改前 8 passed, 1 failed
$ bash selfhost/check-ast.sh
== summary: 1899 passed, 0 failed, 6 skipped ==       # 改前 1898 passed, 1 failed
rc=0
```

即本卡开工时 `check-all` 里那条 `FAIL: 8) AST compiler`（唯一失败项 = p88）**现已清零**。
本卡侧的棘轮红已于 `0f8502219` 修复、接线于 `efb814bab` 落地，**本条已无未清红例**；
`status` 仍归 REV/REQ。

另：`check-goldens-ast` 直调 6 红已按 D-23② 处置（`d706c42f2`：对裸 ct-ast fail-fast，
不再印伪红），承 §3.1 的根因结论。

- 处置：DEV（2026-12-16，本会话席位）

## REV 签收（2026-12-18 窗，`review-p42` 席位）

对应 [REV 复核窗](https://github.com/samxxu/ct-governance/blob/main/docs/planning/rev-review-window-2026-12.md) 12-18～24 窗
「SH-181/194/TEST-34 签收」。本节为 REV 侧独立复现，**不沿用 DEV 自述结论**。

### 1 独立复现（命令 + 原始输出）

```console
$ bash tools/check.sh libc-ratchet; echo rc=$?
libc-ratchet: OK (129 units, Mode 3; strcmp=1447 strlen=394 memcpy=90 memcmp=28
snprintf=269 malloc=66 realloc=95 free=540 void *=486)
rc=0

$ bash test/gates/sh194_libc_ratchet_wiring.sh; echo rc=$?
… 6 检全 ok …
sh194_libc_ratchet_wiring: OK
rc=0
```

### 2 注入必红（E8-5 / D-099 方案 C 的核心判据）

把 `PkgStore.h.ct` 的 pin 由 25 改为 20 注入违规：

```console
$ bash tools/check.sh libc-ratchet; echo rc=$?
libc-ratchet: selfhost/ct-ast/pkg/PkgStore.h.ct: free 25 > pinned 20 (only-down)
rc=1
```

恢复后复绿。**注入必红成立**。

### 3 T-7 红绿对与接线链

```console
$ git merge-base --is-ancestor 344b5e823 a8b802b87 && echo YES   # 红是绿的祖先
YES
$ git merge-base --is-ancestor 0f8502219 efb814bab && echo YES   # 修红是接线的祖先
YES
```

### 4 判定

| 判据 | 结果 |
| --- | --- |
| 门禁真实有效（非空转） | ✅ 注入必红 |
| 接线在本地硬门链 | ✅ 13d 块 + 6 检接线负例 |
| T-7 先红后绿 | ✅ 祖先关系成立 |
| 红例已清 | ✅ 棘轮 25 ≤ pin 25；gate 8 `1899/0/6` |

**`status: open` → `verified`**（REV 5.4 分权）。

- 签收：REV（本会话席位，`review-p42`；单会话偏离见 `AGENTS.md` 0.3）
