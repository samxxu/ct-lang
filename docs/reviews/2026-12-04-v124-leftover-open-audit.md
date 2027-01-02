# v1.2.4 遗留 open 收口审计（2026-12-04，v1.2.6）

| 项 | 值 |
| --- | --- |
| 对象 | v1.2.4 质量/文档批遗留的 open 条目：[SEC-27](../../issues/security/sec27-security-residuals.md)、[DOC-117](../../issues/docs/doc117-full-review-doc-ledger-drift.md)、[TEST-28](../../issues/testing/test28-full-review-gates-conformance-goldens.md)、[TEST-29](../../issues/testing/test29-perf-sec08-threshold.md)、[TEST-30](../../issues/testing/test30-codegen-quality-gates.md)、[PKG-17](../../issues/packages/pkg17-full-review-release-chain.md)；另确认 [SH-129](../../issues/selfhost/sh129-arena-initial-capacity.md) 状态 |
| 席位 | EDITOR / REV（只改文档与 issue 台账；不改代码、版本、tag；未 push） |
| 工作树 | `/Users/samxx/dsh-ws/ct-lang/.temp/wt-finishl12`，分支 `issue/finishl12` |
| 基线 | `d4e7b5990778fe529f7a7e899bc1f4dfd25d5a7c`（v1.2.6，`git tag --points-at HEAD` = `v1.2.6`） |
| 环境 | macOS 26 / arm64；Apple clang 21.0.0；Python 3；`CC=cc`；zig `/opt/homebrew/bin/zig` |
| 结论 | **2 项 verified（DOC-117、PKG-17）；5 项保持 open 并写明缺口（SEC-27、TEST-28/29/30、SH-129）** |

> 本报告只陈述复核证据与结论。所有命令在基线 `d4e7b5990` 上实跑；原始输出不入库，关键行逐字贴在下方。未跑全量 `check-all.sh`（按任务要求），构建物只落在 `.temp/`，dist 落在被忽略的 `dist/`。

## 1 结论速览

| 条目 | 交付物 | 结论 | 依据 |
| --- | --- | --- | --- |
| SEC-27 | 安全残余 8 项逐项收口；安全硬门禁 | **open** | 安全套件 10 PASS、安装器 28 项断言全绿；但 8 项里只有 TOCTOU / `$top` 两项有逐项结论，其余 6 项未形成本卡结论（跨进程一项另有 SEC-22 边界说明）（§3） |
| DOC-117 | 码表拆分/门禁、状态源、英文镜像、导航计数、CQ-14 | **verified** | `check-docs` OK（62 码、9 硬门禁、4850 链接）；码表门禁代码逐条核对；lang-21/24/37 历史化（§4） |
| TEST-28 | FR-03 安全硬门禁、perf nightly、`test/errors`、conformance 更名、FR-09/19 | **open** | 安全硬门禁与更名落地；`test/errors` 仍 122 文件无驱动；perf nightly 在 HEAD 直接红；FR-09/19 已移交 v1.2.11（§5） |
| TEST-29 | `perf-sec08` 倍率 2.2× + 基线分布 | **open** | 2.2× 已写入脚本、本地 10 轮入卡；但 `perf-sec08` 在 HEAD 因 SH-128 的 256 行 cycle 窗口 `ct check` 直接退出 1，CI 样本仍 pending（§6） |
| TEST-30 | codegen G1–G4、baseline、goldens | **open** | clang 上 G1-T1/T2、G2、G3、G4、goldens 全过，CI macOS 硬跑；缺 `compiler=gcc` 基线与 `test/codegen-cross-os.tsv`（§7） |
| PKG-17 | dist LICENSE、条目数、默认 ref、workflow | **verified** | dist 实出两许可 + 13 个 `lib/core` 文件；`docs/dist.md` 13 一致；默认 ref = 1.2.6 且门禁校验（§8） |
| SH-129 | arena 首次容量基线 | **open** | 基线未到位：capacity-limits 只有取舍说明，无 1/10/100 行 RSS、首次分配量、`realloc` 次数；窗口三处不一致（§9） |

## 2 门禁结果（基线 `d4e7b5990`）

```console
$ python3 test/docs/check-docs.py | tail -2
check-docs: OK (4850 relative links in 554 files, 2378 fragment(s) in 1021 Markdown files, v1.2.6, 9 hard gates, 73 phase status, 8 适用版本 header(s), 2 superseded link(s), 27 signoff(s), 12 briefing item(s), 34 J-6 row(s), 41 stability row(s), 2 compat marker(s), 20 capability row(s), 0 bare CT + 0 bare ct in 99 active file(s), 4 README snippet source(s), 125/125 outline entr(ies), 3 spec line anchor(s) in 3 ledger entr(ies), 62 diagnostic code(s), 678 EN link(s) in 24 English mirror(s))

$ bash tools/check.sh g1 | tail -2
g1: OK (phase IDs all v<M>-PH-<n>, window W2; 77 card(s), 77 ledger row(s))
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)

$ bash tools/check.sh g6 | tail -1
g6: OK (400 issues; open=8 verified=373 rejected=13 deferred=3 superseded=3)   # 回填前
g6: OK (400 issues; open=6 verified=375 rejected=13 deferred=3 superseded=3)   # 本次回填后

$ bash tools/check.sh g8 | tail -1
g8: OK (PN-2 version coherence; 9 legacy offsets)
```

`g8` 另有两条历史偏移 warn（`v0.73.0 PH-74`、`v0.74.0 PH-75`），退出码 0。全量 `check-all.sh` 按任务要求未跑。

## 3 SEC-27：安全残余（保持 open）

### 3.1 已复核通过的部分

```console
$ bash test/security/run.sh | tail -2
security probes: 10 PASS, 0 EXPECTED-FAIL
security probes: OK                      # exit 0

$ bash selfhost/check-install.sh | tail -2
check-install: OK (seed-built ct, clean copy, version 1.2.6)   # exit 0，28 个 ok、0 FAIL
```

安装器 28 项断言覆盖卡片 §5 的两处修复：`$top/share`、`share/ct`、`share/ct/lib`、`libexec`、
`payload`、`payload/ct`、`prefix/ct`、`prefix/ctc` 八类预置链接均 `rc≠0` 且 victim 不变；
正常安装、`core` 叶子链接替换、symlink prefix、symlink `$top`（G10）、`/tmp` 前缀均 `rc=0`；
单引号 prefix 在 `rm -rf` 前失败。`test/security/run.sh` 已由
[`selfhost/check-all.sh`](../../selfhost/check-all.sh) 第 14 道 `run_gate` 硬跑（第 139–143 行）。

### 3.2 未过项：8 项残余缺逐项结论

卡片 §3 的验收要求「8 项每项都有明确状态（fixed/accepted/closed）与证据链接」，
§1 列出的 8 项只兑现了 2 项：

| # | 残余项 | 本卡现状 | 判据 |
| --- | --- | --- | --- |
| 1 | 安装器 TOCTOU | §5.2 记录「窗口压到最小、剩余接受」；G1–G10 覆盖 | 有结论 |
| 2 | `$top` 链接 | §5.1 记录「解析一次、物理路径写入」；G10 覆盖 | 有结论 |
| 3 | 跨进程同名 common symbol | §1 第 2 条写「已知边界」，但未给 `accepted` 结论行与证据链接（SEC-22 第 122 行有边界说明） | 缺结论行 |
| 4 | `PATH` 继承 | 只在 §1 列举，无结论 | 缺 |
| 5 | post-link 注入 | 只在 §1 列举，无结论 | 缺 |
| 6 | `build.sh` 回退 | 只在 §1 列举，无结论 | 缺 |
| 7 | `ld -r` 前缀 | 只在 §1 列举，无结论（`D-002` 讲的是本地化导出面，不是该残余） | 缺 |
| 8 | root 安装写穿 | SEC-14 评估有 S2/S1 定级，但 SEC-27 未写接受结论 | 缺结论行 |

同时 §3 要求「接受项写入威胁模型/安装器文档」：`docs/` 下没有威胁模型文件，安装器文档
（`docs/dist.md` 等）也没有登记这些接受项。因此验收第 1、2 条未满足，**保持 open**。

**补证要求（给 DEV/SEC）**：在卡片内补一张 8 行表，逐项写 `fixed|accepted|closed`、证据链接
（测试名或 `file:line`）、决策人；接受项落到一份威胁模型或安装器文档的「已接受残余」节；
跨进程 common symbol 若维持边界，引用 [SEC-22](../../issues/security/sec-22-codegen-robustness.md) 的边界段。

## 4 DOC-117：文档/台账/码表（verified）

### 4.1 判据逐条

| 判据 | 结果 | 证据 |
| --- | --- | --- |
| `codes.md`/`codes.en.md` 与源码码集合相等，计数由门禁断言 | **通过** | `test/docs/check-docs.py` 的 `check_diag_registry`：源码字面量 ⊆ 表、表−源码−退役 = 0、英文集相等、总数/E+W/9 域计数与表一致；实跑 62 码 |
| `E-PARSE-020` 不再一码两义 | **通过** | 020 只剩「整数溢出 long」，range bound 拆到 `E-PARSE-023`（`docs/diagnostics/codes.md:67,70`；`DiagRegistry.h.ct:48-49`） |
| retired 码无源码引用 | **通过** | `E-LOWER-002` 标退役且无 `selfhost` 引用；门禁对 `source ∩ retired` 报错 |
| `lang-21/24/37` 不再出现冲突的当前状态 | **通过** | `lang-21` §结论标「历史记录」；`lang-24` 第 150 行注「历史记录…当前状态见顶部表格 verified」；`lang-37` 第 20 行声明 §6/§8 的 `open/reopened` 为当时记录 |
| 英文 patterns 借用视图警告与中文对应 | **通过** | `docs/patterns.en.md:224` 有「An interface value is a borrow view」段 |
| README 计数/导航与实测一致 | **通过** | `examples/README.md:189` 为「18 簇 80 个样例」；`check-docs` 0 dead link、125/125 outline |
| `check-all.sh` 的 thirteen gates 注释订正 | **通过** | 全文已无 `thirteen gates` / `13 gates` |
| tutorial/spec/guide 重复代码块收敛 | **通过** | 抽取三份中文文档全部 ≥4 行代码块做逐字比对，跨文件重复 0（仅中英镜像成对相同，属预期） |
| CQ-14 四类错误策略 | **通过** | `docs/guide-for-c-programmers.md:554-566` §7.2 四类策略 + 阅读顺序 + c-shim 链接 |

### 4.2 计数说明

卡片 §5 写「当前 61 码（E 46 + W 15）」，本次实跑为 **62 码**：v1.2.6 之后新增了一枚码，门禁按表实算而非卡片数字，故不影响判据；证据以本次 `check-docs` 输出为准。

## 5 TEST-28：门禁/conformance/golden/TSan（保持 open）

| 范围 | 结果 | 证据 |
| --- | --- | --- |
| FR-03 安全硬门禁 | **通过** | `check-all.sh:135-145` 用 `run_gate` 调 `test/security/run.sh`，套件缺失也失败；实跑 10 PASS |
| FR-03 perf nightly | **接线存在，但当前必红** | `.github/workflows/nightly.yml:72-85` 有 `perf-sec08` job；该脚本在 HEAD 直接失败（§6） |
| FR-03 `test/errors` | **未处理** | `test/errors/` 仍 122 个文件（61 组），无驱动、README 未订正；卡片自己写「待所有者拍板」 |
| FR-08 conformance | **通过** | `test/conformance/` 已更名 `test/package-conformance/`，`p83_conformance.sh` 与契约自引用同步 |
| FR-09/19 golden/TSan/gates | **本批未做** | 卡片 §5 明确「按卡归 v1.2.11」 |

结论：FR-03 的「硬门禁」与 FR-08 已落地，但 `test/errors` 与 FR-09/19 未完成，且 nightly 的
`perf-sec08` 在 v1.2.6 上是红的。**保持 open**，缺口即上表三行。

## 6 TEST-29：`perf-sec08` 2.2×（保持 open）

### 6.1 已落地

- `test/security/perf-sec08.sh:14-21` 断言 `t25/t12.5 ≤ 2.2x`、`t50/t25 ≤ 2.2x`、50k 中位 ≤ 5s，
  三档 12.5k/25k/50k、各三次取中位；文件头记录了 v1.2.3 的本地 10 轮基线。
- 卡片 §6 有本地 10 轮表（`t25/t12.5` 1.85–1.91×、`t50/t25` 1.90–2.00×、50k 中位 0.196–0.203s；
  收紧后两轮 1.84–1.90× / 1.92–1.96×）。

### 6.2 未过：HEAD 上脚本跑不起来

```console
$ sh test/security/perf-sec08.sh .temp/audit/ct-ast
FAIL security/sec08: ct check s12500.ct exited 1: ...:257:1: error: the direct-cycle analysis covers only the first 256 struct rows, but this program declares 12500; a cycle in the remaining rows is not reported
# exit 1
```

最小复现（300 行 struct，`ct check` vs `ct compile`）：

```console
$ awk 'BEGIN{for(i=1;i<=300;i++)printf "struct S%d { int x; }\n",i}' > cycle300.ct
$ ct-ast check cycle300.ct ; echo rc=$?
cycle300.ct:257:1: error: the direct-cycle analysis covers only the first 256 struct rows, but this program declares 300; a cycle in the remaining rows is not reported
rc=1
$ ct-ast compile cycle300.ct -o /tmp/c300.c ; echo rc=$?
cycle300.ct:257: warning: the direct-cycle analysis covers only the first 256 struct rows, ...
rc=0
```

根因：v1.2.6 的 [SH-128](../../issues/selfhost/sh128-full-review-layering-capacity.md) 在
`Module.h.ct:5343-5356` 引入 `CYCLE_ROWS=256` 窗口诊断；`ct check` 把它升级为 error，而
`perf-sec08` 的三档输入都是 12.5k+ 个 struct，必然退出 1。**2.2× 阈值本身没被触发，脚本在
到达倍率断言前就失败**。因此不能按「本地两轮 OK」判 verified。

### 6.3 剩余缺口

1. 修 perf 夹具或 cycle 判据（例如 `perf-sec08` 改用 `ct compile`；或让 `check` 对该诊断不带
   `leaks=error` 时不升级），二者都要有红/绿证据；本审计不改代码。
2. CI 样本仍 pending（卡片 §6 自己标注；nightly 首次成功运行后回填一组中位与倍率）。

**保持 open**。

## 7 TEST-30：codegen G1–G4（保持 open）

### 7.1 通过项（Apple clang 21.0.0，连续两次）

```console
$ bash selfhost/check-codegen-quality.sh .temp/audit/ct-ast      # 第 1 次，exit 0
PASS G1-T1 (0 warnings on 15 corpora)
PASS G1-T2 (every count <= baseline)
PASS G2 greeter/T: 56 <= baseline 56
PASS G3 (two directories, byte-identical after path normalisation)
G4: counts recorded (soft in v1.2.4)
PASS golden greeter / match_adt / functor
sh131-portability: 26 passed, 0 failed
check-codegen-quality: OK (15 corpus, clang 21.0.0)

$ bash selfhost/check-codegen-quality.sh .temp/audit/ct-ast      # 第 2 次，exit 0
（G1-T1/T2、G2 56、G3 结果逐行相同）
```

接线：`check-all.sh:128-133` 以 `--soft` 调用（不阻塞）；`.github/workflows/ci.yml:139-142` 在 macOS job 不带 `--soft` 硬跑；goldens 3 个、基线 `test/codegen-baseline.tsv`。

### 7.2 未过项

| 缺口 | 证据 | 影响 |
| --- | --- | --- |
| 无 `compiler=gcc` 基线行 | `cut -f3 test/codegen-baseline.tsv \| sort \| uniq -c` → `91 clang`（外加表头）；`grep -c gcc` = 0 | Linux 硬跑按卡片 §1.4 报 `NO-BASELINE` 并失败；GCC 的 G1–G4 尚未被门禁覆盖 |
| 无 `test/codegen-cross-os.tsv` | `ls test/codegen-cross-os.tsv` → 不存在 | 卡片 §3「发布 tag 附一条跨机记录」未兑现；卡片说缺失只提示不阻断，但验收项本身未完成 |
| 基线行数与卡片不一致 | 卡片 §5 写 97 行（含 5 条 G1-T2），实测 92 行 = 表头 + 1 G2 + 90 G4 | v1.2.6 的 SH-131 把 5 条非零警告清零后删了 G1-T2 行；不算错，但卡片数字需回填 |
| `check-all` 仍 `--soft` | `check-all.sh:128-130` | 本地主线不会因 G1–G4 阻断；G3/G4「随 v1.2.6 收紧」只在 macOS CI 生效 |

**保持 open**；补 GCC 基线、跨机记录与卡片数字后再收。

## 8 PKG-17：发布链最后一公里（verified）

### 8.1 dist LICENSE 与条目数

```console
$ bash selfhost/make-dist.sh --cross /opt/homebrew/bin/zig --no-smoke
file: ELF 64-bit LSB executable, x86-64, version 1 (SYSV), statically linked, with debug_info, not stripped
artefact: .../dist/ct-linux-x64.tar.gz
sha256:   5e72182b9dade97a7489b5f8181c3e5302669b11db52ed0b2ad1de19b3f1632b

$ sh test/ast/p83_dist.sh .temp/audit/ct-ast
ok   sha256sum -c accepts the artefact
ok   sha256 matches 5e72182b9dade97a7489b5f8181c3e5302669b11db52ed0b2ad1de19b3f1632b
ok   the tarball contains ct, ctc, 2 licences and 13 lib/core files
ok   unpacked ct is executable
ok   unpacked ctc is the ct symlink
ok   ELF 64-bit x86-64 (ELF 64-bit LSB executable, x86-64, version 1 (SYSV), statically linked, with debug_info, not stripped)
skip p83/dist: artefact exists but cannot run a Linux x86-64 binary here (see docs/dist.md for the two curl commands (or run on Linux))   # 77，见 8.2

# tarball 实列 ct、ctc、LICENSE、LICENSE.EXCEPTION、lib/core/**；
# LICENSE 35149 B、LICENSE.EXCEPTION 3375 B；find lib/core -type f | wc -l = 13
```

`docs/dist.md:19-45` 的清单同样列两许可 + 13 个 `lib/core` 文件；`selfhost/make-dist.sh:153-160`
在缺任一许可时直接失败。`check-dist-install.sh` 在 Darwin 上按设计 `skip`（77）：
`skip check-dist-install: needs a Linux x86-64 host ...`，与卡片「绿或明确 skip」一致。

### 8.2 版本与 workflow

```console
$ grep -n 'ref=${CT_REF' install.sh
27:ref=${CT_REF:-v1.2.6}
$ grep -n 'CTC_VERSION' selfhost/ct-ast/main.ct | head -1
57:#define CTC_VERSION "1.2.6"
$ grep -n 'default_ref' test/docs/check-docs.py
861:    # FR-04/PKG-17: the installer's default ref must follow CTC_VERSION.
```

`check-docs` 已实跑 OK（第 2 节），其中包含默认 ref 与 `CTC_VERSION` 相等断言。`packages.yml`
只有一个 `offline` job（`timeout-minutes: 45`），只跑 `bash test/pkg/run.sh`，无
`ct-pkg/index` / `hal-posix` / `ct get` 外部 leg；ci/nightly/release/release-preflight 的
每个 job 都有 `timeout-minutes`。

### 8.3 说明

卡片 §5 末尾还留着一条「**FR-22（未做）**：dist LICENSE 与条目数统一随 v1.2.4 收口」，与同节前面「FR-22 完成」及本次实测矛盾，属执行记录未回填。本次只追加复核段，不改写历史行；以实测为准。

## 9 SH-129：arena 首次容量（保持 open，只记基线状态）

### 9.1 代码现状（未改）

- `selfhost/ct-ast/runtime/arena/Arena.h.ct:235-258`：`nodecap == 0` 时
  `cap = getenv("CT_ARENA_INIT")`（>0 时）否则 `MAX_NODES`；之后每次倍增到 `NODE_LIMIT`。
- `Arena.h.ct:19-20` 与 `Limits.h.ct:39,72`：`MAX_NODES 262144`、`NODE_LIMIT 16777216`；
  `sizeof(struct Node)` 148 B → 首次约 37 MiB。
- [capacity-limits §2](https://github.com/samxxu/ct-governance/blob/main/docs/planning/capacity-limits.md) 已写明「有意取舍：拿内存换分配次数」，
  并指向 SH-129。

### 9.2 基线是否到位：未到位

| 卡片 §4 所需 | 现状 |
| --- | --- |
| 单行 / 10 行 / 100 行 `ct check` 的峰值 RSS | 未记录（capacity-limits、SH-129、评审报告均无这三个数） |
| 首次 `grow_nodes` 的分配量 | 只有静态推算 262144 × 148 B ≈ 37 MiB，无实测 |
| `realloc` 次数 | 未记录（需要 malloc 跟踪或计数器） |
| 50k `ct check` 中位（不回归参照） | 评审报告有一次 0.21s；SH-129 未收录；且 HEAD 上 `perf-sec08` 因 §6 的 cycle 窗口跑不通 |

`grep -rn 'RSS\|小输入基线' docs issues` 只在评审报告看到一次 50k 的 176 MiB 全流程 RSS，
不是本卡要求的三档小输入基线。**基线未到位**。

### 9.3 窗口漂移

同一件事有三处不同窗口：SH-129 卡片写「待基线（…到位后搭 `v1.2.6` tag）」，
capacity-limits 写「v1.2.2」，roadmap 第 245 行写「v1.2.17 待基线」。v1.2.6 已发布但基线未到，
`v1.2.6` 这个窗口已失效。**待办**：由 REQ 统一窗口（建议改回「待基线」并去掉已过期的版本号），
评审方补 3.2 的基线后，再按卡片 §3 选增长策略。

**保持 open**；不实现容量优化，不改 `MAX_NODES` / 增长策略。

## 10 台账观察：重复 ID

`issues/**` 共 400 条，存在两组同号不同条目：

| ID | 条目 A | 条目 B |
| --- | --- | --- |
| DOC-117 | [Map.entry 文档](../../issues/docs/doc-117-map-entry-by-index-docs.md)（v1.2.0，verified） | [全项目评审文档/台账](../../issues/docs/doc117-full-review-doc-ledger-drift.md)（v1.2.4，本次 verified） |
| PKG-17 | [第三方 fixture/CI](../../issues/packages/pkg-17-third-party-fixture-ci.md)（verified） | [发布链最后一公里](../../issues/packages/pkg17-full-review-release-chain.md)（v1.2.4，本次 verified） |

`g6` 不校验 ID 唯一性（本次仍 OK），但正文引用会歧义（例如 CI 注释里的 `PKG-17` 指第三方 fixture，而发布链卡也叫 PKG-17）。本审计不改号（改号会牵动大量链接，属 REQ 决策）；**建议 REQ 给 v1.2.4 的两条分配新号并保留别名注记**，或在 `issues/README.md` 登记同号说明。

## 11 未覆盖声明

- 未跑全量 `check-all.sh`（任务要求）；第 1 节的门禁是 `check-docs` + `g1`/`g6`/`g8` 与各专项脚本。
- 未在 Linux / GCC 上复跑：`perf-sec08`、`check-codegen-quality` 的 GCC 基线、`check-dist-install`
  的 Linux 运行段均属宿主限制；本报告不把 skip 当通过。
- 未验证 GitHub Actions 实际运行（本沙箱无 runner 访问），nightly 的 CI 样本仍 pending。
- 未实现 SH-129 的基线测量（需要 malloc 跟踪/计数器），只记录缺口与待办。
- 未审计 v1.2.4 之外的其它 open 条目（LANG-51 不在本次范围）。

## 12 本次改动

| 文件 | 改动 |
| --- | --- |
| 本报告 | 新增 |
| DOC-117 / PKG-17 | `open` → `verified`，追加证据行与复核段 |
| SEC-27 / TEST-28 / TEST-29 / TEST-30 / SH-129 | 保持 `open`，追加复核或基线/状态段 |
