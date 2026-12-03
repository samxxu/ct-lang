# 全项目评审遗留复核报告：SH-128 P0 / TEST-28/29/30 / SEC-27 / SH-129（2026-12-04）

| 项 | 值 |
| --- | --- |
| 对象 | SH-128 P0（v1.2.6 大输入回归）、TEST-28（门禁/conformance/golden）、TEST-29（`perf-sec08` 2.2×）、TEST-30（生成 C 质量门禁）、SEC-27（8 项安全残余）、SH-129（arena 首次容量） |
| 依据 | [SH-128](../../issues/selfhost/sh128-full-review-layering-capacity.md)、[TEST-28](../../issues/testing/test28-full-review-gates-conformance-goldens.md)、[TEST-29](../../issues/testing/test29-perf-sec08-threshold.md)、[TEST-30](../../issues/testing/test30-codegen-quality-gates.md)、[SEC-27](../../issues/security/sec27-security-residuals.md)、[SH-129](../../issues/selfhost/sh129-arena-initial-capacity.md) |
| 工作树 | `/Users/samxx/dsh-ws/ct-lang/.temp/wt-fullrevrev`，分支 `issue/fullrevrev`，HEAD `6bf0682bc` |
| 基线 | `bc9b62c69`（v1.2.6 发布后、本批处置前）；50k 计时另用 `1db2ea75d`（SH-128 已修、SH-129 未改） |
| 席位 | REV（只读复核；未改源码 / issue / 版本；未 push / tag；只新增本报告） |
| 环境 | macOS 27.2.1 / arm64；Apple clang 21.0.0；Python 3.15.2；`ct-ast v1.2.6`（seed 构建） |
| 结论 | **SH-128 P0 通过；SEC-27 通过；SH-129 通过；TEST-28/29/30 部分通过、保持 `open`；`check-all` 9 门全绿、版本 1.2.6；证据链 1 项未过（§9，P3）+ 2 项既有观察（§10）** |

> 只读复核：临时产物只写 `.temp/rev/`（`.temp/` 已 gitignore）；复核结束 `git status --porcelain` 只有本报告。

## 1 结论速览

| # | 条目 / 判据 | 结论 | 证据 |
| --- | --- | --- | --- |
| 1 | SH-128 P0：>256 struct 跑通、环不漏、三档 2.2× | **通过** | §2；p128 9/9；1,000/5,000 行；1.99×/1.99× |
| 2 | TEST-28：35 active + 26 retired + selftest；FR-09/19 边界 | **部分通过** | §3；驱动实跑；FR-09/19 未做 |
| 3 | TEST-29：2.2× 阈值、本地多轮、CI 样本 | **部分通过** | §4；50k 0.204s；CI 样本 pending |
| 4 | TEST-30：cross-os tsv、GCC 缺口、soft/hard | **部分通过** | §5；clang 侧 OK；GCC/跨机未完成、记录如实 |
| 5 | SEC-27：8 项结论、威胁模型、无伪造 | **通过** | §6；8 行表 + 威胁模型 + 复跑 |
| 6 | SH-129：RSS 三档、首次 4096、50k 不回归 | **通过** | §7；3184/3264–3280/3440 KiB；0.207s vs 0.207s |
| 7 | 红/绿证据链 sha 可追溯 | **未通过（P3）** | §9；6 个引用 sha 在旁支 |

**建议状态**（REV 只读）：SH-128 保持 `verified`；SEC-27、SH-129 可转 `verified`；TEST-28/29/30 保持 `open`，收口条件分别为 FR-09/19 落地、nightly 首跑样本、GCC 基线 + 跨机记录。
## 2 SH-128 P0：大输入回归与环覆盖

### 2.1 代码核对
[Module.h.ct:5334](../../selfhost/ct-ast/frontend/module/Module.h.ct#L5334) 起，`cycle_check` 已删除
`g_cycle_adj[256][64]` / `g_cycle_nout[256]`：

- `start[]` / `len[]` 按 `nstructs` `calloc`（[5347–5358](../../selfhost/ct-ast/frontend/module/Module.h.ct#L5347-L5358)），行数无窗口；
- 边池按首个边惰性分配、`realloc` 倍增（256 起），每 struct 仍最多 64 条不同 `Box<X>` 边；
- 行表 / 边池分配失败均走 `ct_cycle_limit_warn` 并返回非零，不静默；
- 三行环检测只读合法下标：`cycle_Box_target` 对 `ti` 做 `defined` / 非模板 / 非实例过滤
  （[1819–1852](../../selfhost/ct-ast/frontend/module/Module.h.ct#L1819-L1852)），跳过行给 `len=0`。

### 2.2 独立边界矩阵（HEAD 编译器，`CT_C_BOUNDARY=allow`）

| 输入 | 结果 |
| --- | --- |
| 300 / 1,000 行无 `Box` 边 | `ct check` rc=0；1,000 行默认编译也 rc=0，无 cycle 窗口诊断 |
| 5,000 行、S4998↔S4999 环 | 编译 rc=0 并报 `potential reference cycle: S4998 -> S4999 -> S4998` |
| 1,000 行、S500↔S501 环（旧窗口外） | 编译报环；`ct check` rc=1 且报环，不报窗口错误 |
| 1,000 行、S800→S900→S950→S800 | 编译逐字报 `S800 -> S900 -> S950 -> S800` |
| 单 struct 65 条 `Box<X>` 边（仅第 65 条成环） | 编译报 W-MEM-007 点名 struct；`ct check` 升 `error:`，JSON `cycle_analysis_limit` |

`sh test/ast/p128_capacity.sh .temp/rev/ct-ast` 9/9 ok、`p128_capacity: OK`；
`p82_cycle` / `p82_errors` / `p82_allow` / `p128_layering` 独立复跑均 rc=0；
25 个 `test/cases/*.ct` 的生成 C 与基线 `bc9b62c69` 逐字节一致（`diffs=0`）。

### 2.3 `perf-sec08` 三档

```console
$ sh test/security/perf-sec08.sh .temp/rev/ct-ast
sec08 check 12500: median 0.051s ['0.058', '0.051', '0.051']
sec08 check 25000: median 0.102s ['0.101', '0.108', '0.102']
sec08 check 50000: median 0.204s ['0.202', '0.204', '0.205']
sec08 ratios: t25/t12.5 = 1.99x, t50/t25 = 1.99x
sec08 tail: .../tail.ct:50002:1: error: unexpected token
security/sec08: OK            # exit 0
```

阈值仍 2.2× / 5s，tail 仍在 50002 行；12.5k 档不再被 cycle 窗口拦下。

### 2.4 边界（不阻断）

每 struct 64 条出边窗口保留（卡片 §1.2 的固定预算），超限有 W-MEM-007、`ct check` / `leaks = error`
升 error；行表 / 边池的真实 OOM 分支无法在本机安全触发，只核对代码路径（有诊断、不静默）；
`p128_capacity` 的 `ct check` 只覆盖 300 行，本轮另补 1,000 / 5,000 行，结论一致。

## 3 TEST-28：errors 驱动与 FR-09/19

```console
$ sh test/errors/run.sh .temp/rev/ct-ast
test/errors: 35 active, 26 retired (of 61 pairs)
test/errors: OK
$ sh test/errors/selftest.sh .temp/rev/ct-ast
ok   control / accepted / wrongpin
test/errors selftest: OK
```

`ls test/errors/*.ct | wc -l` = 61；`retired.tsv` 26 行；35 + 26 = 61。驱动已挂 gate 8
（[check-ast.sh:516–537](../../selfhost/check-ast.sh#L516-L537)），gate 8 的 1838 passed 含
`negative corpus: 35 active, 26 retired`。26 个 retired 中 3 个仍被拒但诊断与原规则无关，
逐条实跑与 `retired.tsv` 理由一致：`method_chain_result` 是返回类型不匹配，
`nested_field_path_too_long` 与 `use_clause_overflow` 是 trait 方法未实现；它们是计数而非静默跳过，README 已订正。

FR-03 其余两项：安全套件是第 14 道硬门禁（[check-all.sh:135–145](../../selfhost/check-all.sh#L135-L145)），
缺失套件也失败，本轮 10 PASS；nightly 有 `perf-sec08` 调用点（[nightly.yml:72–85](../../.github/workflows/nightly.yml#L72-L85)）。

### 3.1 FR-09/19 边界（未过，按卡移交 v1.2.11）

| 项 | 现状 | 判据 |
| --- | --- | --- |
| 静态 golden | `test/goldens/ast` 仍 25 个 golden；gate 12 `25/25` | 要求“扩大”，未做 |
| `test/gates` 进 CI | 6 个 `*_test.sh`，`ci.yml` 只跑 `version_coherence_test.sh` | 要求“5 个至少全进 CI”，仍 1 个 |
| 语言 conformance | 无语言子层；`test/package-conformance/` 是包合同 | 卡片 §5 已移交 v1.2.11 |

**结论**：FR-03 通过；FR-09/19 未做，TEST-28 整体不能收口，保持 `open`。

## 4 TEST-29：2.2× 阈值

[perf-sec08.sh:84–92](../../test/security/perf-sec08.sh#L84-L92) 断言 50k ≤ 5s、
`t25/t12.5` 与 `t50/t25` ≤ 2.2×；三档各 3 次取中位、tail 在 50002 行。本轮实测
**1.99× / 1.99×、50k 0.204s**（§2.3），与卡片 §8 的 1.96× / 2.02×、0.203s 同量级；本轮 + gate 8 两轮均绿。

根因是 v1.2.6 的 `CYCLE_ROWS=256` 让 `ct check` 在 12.5k 行输入直接退出 1；SH-128 P0
修复后三档 exit 0，倍率断言才真正被执行；脚本与阈值未改。

**未覆盖**：沙箱无 Actions runner，nightly 尚未成功跑过；卡片 §8 自己写“CI 样本 pending，
不因此提前标 verified”。本地判据通过，TEST-29 保持 `open`。

## 5 TEST-30：生成 C 质量门禁

```console
$ bash selfhost/check-codegen-quality.sh .temp/rev/ct-ast      # 不带 --soft，硬跑
PASS G1-T1 (0 warnings on 15 corpora)
PASS G1-T2 (every count <= baseline)
PASS G2 greeter/T: 56 <= baseline 56
PASS G3 (two directories, byte-identical after path normalisation)
G4: counts recorded (soft in v1.2.4)
PASS golden greeter / match_adt / functor
sh131-portability: 26 passed, 0 failed
check-codegen-quality: OK (15 corpus, clang 21.0.0)
```

与卡片 §5 的 T1=0、G2=56、goldens 3/3 一致。

**跨机记录：形式存在、实质未完成。** `test/codegen-cross-os.tsv` 表头
`tag/os/compiler/compiler_version/sample/sha256/diff/date`，3 行均为
`v1.2.6 / macos-arm64 / clang 21.0.0`；`sha256` 逐行等于 `shasum -a 256 test/goldens/codegen/*.c`
（已独立核对），不是占位；`diff` 栏自写“reference row ... Linux row pending”。
没有第二个 OS 的对比行，卡片 §3 的“发布 tag 附一条跨机记录”实质未兑现（卡片允许缺失只提示）。

**GCC 基线：缺口如实、未伪造。** `wc -l test/codegen-baseline.tsv` = 92；`cut -f3` = 91 `clang`
+ 1 表头；`grep -c gcc` = 0。[ci.yml:69–76](../../.github/workflows/ci.yml#L69-L76) 的
`ubuntu-gcc` 只跑 `--baseline | tee`（打印、不写文件、不提交），维护者人工签收后才追加。
宿主无 GNU GCC（`/usr/bin/gcc` 是 Apple clang），卡片 §7.2 明确记录；按卡片 §1.4，
Linux/GCC 硬跑会因 `NO-BASELINE` 失败，因此 GCC 的 G1–G4 仍未被门禁覆盖。

**soft / hard：** `check-all` 以 `--soft` 调（[check-all.sh:128–133](../../selfhost/check-all.sh#L128-L133)）；
macOS CI 另跑不带 `--soft` 的硬门禁（[ci.yml:147–150](../../.github/workflows/ci.yml#L147-L150)）；
Linux 在拿到 `compiler=gcc` 基线前不能转硬，卡片 §7.3 已写明顺序。

**结论**：clang 侧通过；GCC 基线与跨机 Linux 行未完成（记录如实）。TEST-30 保持 `open`。

## 6 SEC-27：8 项安全残余

### 6.1 逐项结论（与卡片 §7.1、威胁模型 §2 一致）

| # | 残余 | 状态 | 本轮核对 |
| --- | --- | --- | --- |
| 1 | 安装器 TOCTOU | accepted | `install.sh` 的 `cd -P` 逐层固定（约 [279–320](../../install.sh#L279-L320)）；`check-install.sh` 28 项全绿；POSIX 不可原子化的两段明确接受 |
| 2 | `$top` 链接 | fixed | [install.sh:244–247](../../install.sh#L244-L247) 一次 `pwd -P`；G10 symlink `$top` rc=0 |
| 3 | 跨进程/预编译库 common symbol | accepted | SEC-22 §残余仍在；`test/ast/p_sec22.sh`、`p_sec19a.sh` 入库且在 gate 8 中 |
| 4 | `PATH` 继承 | accepted | `install.sh` 按调用者 `PATH`；`Module.h.ct:4602/4649/4678/5136` 的 `system()` 在位 |
| 5 | post-link 注入 | accepted | `install.sh` 临时名 + `mv -f`、拒绝预置链接；`br_ar_objects`（约 [5196](../../selfhost/ct-ast/frontend/module/Module.h.ct#L5196)）只收本次显式对象名 |
| 6 | `build.sh` 回退 | accepted | `ar rcsD` → `ZERO_AR_DATE=1 ar rcs` 回退（[4610–4687](../../selfhost/ct-ast/frontend/module/Module.h.ct#L4610-L4687)）；只影响时间戳 |
| 7 | `ld -r` 前缀 | closed | `grep -rn '"ld\|ld -r' selfhost/ct-ast/` 只命中 `ldiv_t` / `ldflags`；`ct build` 停在 `.o` + `ar` |
| 8 | root 安装写穿 | accepted | 前缀校验（约 [212–235](../../install.sh#L212-L235)）+ `$top` 解析 + 预置链接拒绝 + `cd -P`；SEC-14 严重度 S2 在位 |

状态词只用 `fixed` / `accepted` / `closed`；`fixed` 未写入 front-matter `status`（仍 `open`，等 REV），符合 5.4。

### 6.2 威胁模型与安装器文档

[`docs/security/threat-model.md`](../../docs/security/threat-model.md) 有信任边界 5 条、假设 4 条、
§2 的 8 行表 + 逐项说明、§4 “不声称覆盖” 5 条；[`docs/dist.md` §6](../../docs/dist.md#L182)
登记安装器相关 5 项并回链威胁模型；`check-docs`（gate 11）通过，链接与锚点有效。

### 6.3 无伪造：证据复跑

```console
$ bash test/security/run.sh | tail -2
security probes: 10 PASS, 0 EXPECTED-FAIL
security probes: OK
$ bash selfhost/check-install.sh | tail -1
check-install: OK (seed-built ct, clean copy, version 1.2.6)   # 28 ok, 0 FAIL
```

逐项 `file:line` 抽查（§6.1）均指向真实代码；`ld` / common-symbol / `ar` 回退三类可由命令直接复核，
未见“把未观测面写成已修复”。第 3–8 项是接受/关闭结论而非新 PoC，与卡片 §1.3 一致。
**结论**：SEC-27 通过，可转 `verified`；TOCTOU 与 root 写穿仍是接受项，未声称消除。

## 7 SH-129：arena 首次容量

### 7.1 三档 RSS（改前 / 改后）

`/usr/bin/time -l` 单次测量（同机、同 `CC`、seed 构建）：

| 输入 | 改前 `1db2ea75d` | 改后 HEAD | 比值 |
| --- | --- | --- | --- |
| 1 行 | 26.8 MiB（28,065,792 B） | 3.1 MiB（3,276,800 B） | 8.56× |
| 10 行 | 26.9 MiB（28,164,096 B） | 3.2 MiB（3,391,488 B） | 8.30× |
| 100 行 | 27.0 MiB（28,344,320 B） | 3.4 MiB（3,538,944 B） | 8.01× |

`p129_arena` 3 次中位：**3184 / 3264–3280 / 3440 KiB**，与任务给出的 3.18 / 3.26 / 3.44
（十进制 MB，即 3184 / 3264 / 3440 KiB 量级）一致；二进制 MiB 为 3.11 / 3.19–3.20 / 3.36。
卡片 §7.3 写 3,200 / 3,296 / 3,456 KiB，差异 0.5–1.0%，在波动内。
`CT_ARENA_INIT=262144` 仍分配旧容量（27,392 KiB ≥ 20,480 KiB），覆盖口未被移除。

### 7.2 首次容量 4096 与增长

对 `bootstrap/ct-ast` 的临时副本（只加一行测量 `fprintf`，不入库）实测：

```text
1 行:  grow_nodes: nodecap=0 cap=4096
50k :  grow_nodes: nodecap=0 cap=4096
       nodecap=4096 cap=8192 ... nodecap=65536 cap=131072
```

首次 `cap=4096`（`MAX_NODES/64`，[Arena.h.ct:251](../../selfhost/ct-ast/runtime/arena/Arena.h.ct#L251)），
50k 共 6 次 `grow_nodes`（4096→8192→16384→32768→65536→131072），与卡片 §7.2/§7.3 一致。

### 7.3 50k 不回归

同一 50k 输入、两棵编译器（`1db2ea75d` / HEAD）交错 10 轮、每轮各 3 次取中位：
`pre 0.207s`（min 0.201 / max 0.217） vs `new 0.207s`（min 0.201 / max 0.216），
`ratio new/pre 0.999`；`perf-sec08` 的 50k 0.204s、1.99×/1.99× 同口径（§2.3）。
`tools/limits_sync.py --check` → `52 caps, 121 mirrors, 0 drift`；`check-seed.sh` → 95 .c + 97 .h
两轮逐字节一致；`check-ast` 语料无回归。**结论**：SH-129 通过，可转 `verified`。

## 8 门禁与版本

### 8.1 硬门禁（`bash selfhost/check-all.sh`，exit 0）

| 门 | 结果 |
| --- | --- |
| 1 L0 / 7 pkg | 165 passed, 0 failed；pkg17/18/25/31/32/33 全 ok |
| 8 AST compiler | **1838 passed, 0 failed, 6 skipped** |
| 9 warnings / 10 semantics | **710 ok, 0 failed**；OK (24 assertions) |
| 11 docs | OK（v1.2.6、9 hard gates、62 diagnostic code(s)、4,858 相对链接） |
| 12 goldens / 13 seed | check-emit-goldens **4/4**、check-goldens-ast **25/25**；**95 .c + 97 .h** 两轮逐字节一致，手改负例红 |
| codegen（soft） | G1-T1/T2、G2 56、G3、G4、goldens 3/3、sh131 26/26 |
| 14 security | **10 PASS, 0 EXPECTED-FAIL** |
| 末行 | **`check-all: OK (9 hard gates green)`** |

### 8.2 治理门禁

g0 OK（block 1.18.0；`sync-agents.sh` 不在场，块体比对 skip，见 §11）；g1 OK（77 卡/77 账本行）；
g2 OK（25 ACC 行）；g4 OK；g5 OK（91 criteria）；g6 OK（400 issues）；**g7 FAIL**
（`docs/release-signing.md:34: private-key`，既有，见 §10.1）；g8 OK（9 legacy offsets）；g9 OK（spec 1.18.0）。

### 8.3 版本

`CTC_VERSION "1.2.6"`（[main.ct:57](../../selfhost/ct-ast/main.ct#L57)）、`README.md`、
`docs/README.md`、`AGENTS.md`、`CHANGELOG.md` 的 v1.2.6 段、`docs/dist.md` 均为 1.2.6；
`check-docs` 报 v1.2.6，0 处不一致；`g8`/`g1` 版本门绿。注意 `v1.2.6` tag 指 `d4e7b5990`，
本批 15 个提交在其后、版本未 bump；若进入已发布 tag 需重打或发 PATCH（发版裁定，不影响本报告结论）。

## 9 未过项：红/绿证据链的 sha 不是 HEAD 祖先

**本轮唯一实质“判据未过”项（P3，不影响代码正确性）。** issue 与 HEAD 提交正文引用的
红/绿 sha 来自旁支 `issue/fullrev`；本分支同名内容被重写为新 sha（树逐字节相同，
`git diff --stat` 为空）。`git merge-base --is-ancestor <sha> HEAD` 全部为否：

| 位置 | 文中引用 | HEAD 实际 | 关系 |
| --- | --- | --- | --- |
| SH-128 §6.2 红 / 实现 | `148947ea2` / `69f488aa8` | `3496ba5de` / `1db2ea75d` | 树相同，非祖先 |
| SH-129 §7.2 / §7.5 | `63a87df93` / `acc377f2b` | `fc630e4d0` / `cde52394b` | 树相同，非祖先 |
| TEST-28 §7.1 红 / 绿 | `74c63fdd0` / `4cef7f6c7` | `313ee4b57` / `ee646e2f3` | 树相同，非祖先 |

`1db2ea75d` / `fc630e4d0` 的提交正文还写“红证：父提交 148947ea2 / acc377f2b”，
实际父提交是 `3496ba5de` / `cde52394b`。按 6.6 T-7 与 G5 的机械口径，引用 sha 会让
“baseline 是 HEAD 祖先、红提交是修复父提交”失败。

**实际链本身合格**：HEAD 上 `3496ba5de`→`1db2ea75d`、`cde52394b`→`fc630e4d0`、
`313ee4b57`→`ee646e2f3` 均相邻，baseline `bc9b62c69` 是 HEAD 祖先，红证内容与 cited 版本逐字节相同。
建议把 issue §6/§7 与提交正文的引用改为 HEAD 链 sha，或登记两台分支的等价映射（不改历史提交也可，
但需在 issue 注明）。与 [2026-12-04-v126-fix-rev.md](2026-12-04-v126-fix-rev.md) §7.1 同类，本批再次出现。

## 10 非阻断观察

### 10.1 G7 密钥扫描既有红

`bash tools/check.sh g7` 在本轮 HEAD 失败：`g7: FAIL: docs/release-signing.md:34: private-key`。
命中行是文档正文里对私钥文件头的说明（`-----BEGIN OPENSSH PRIVATE KEY-----` 整段示例），
不是真实密钥；文件由 `e6e630365`（2026-12-01）引入，早于基线 `bc9b62c69`，不是本批造成。
按 AGENTS §6.4 G7“密钥扫描 0 命中”，它仍是当前治理门禁红；建议改成占位写法或给扫描器加
文档级豁免并立案。**不在本轮判据内，未阻断 `check-all`。**

### 10.2 文档小疵与 tag 位置

[SH-128](../../issues/selfhost/sh128-full-review-layering-capacity.md) 有两个 `## 6` 标题
（[135](../../issues/selfhost/sh128-full-review-layering-capacity.md#L135) /
[152](../../issues/selfhost/sh128-full-review-layering-capacity.md#L152)），第二个应为 `## 7`；
`docs/reviews/2026-12-01-*` 仍保留 37 MiB / 148 B 历史推算，属历史快照，未回改；tag 位置见 §8.3 末句。

## 11 未覆盖声明

- 未在 Linux/GCC 上运行：GCC 基线缺行、跨机 Linux 行未采集；宿主限制，非通过。
- 未运行 GitHub Actions / nightly：TEST-29 的 CI 样本、TEST-30 的 Linux runner 结果均 pending。
- 未触发 `grow_nodes` / `calloc` / `realloc` 的真实 OOM：只核对失败分支代码形状（有诊断、返回非零、不静默）。
- 未做全 CLI 选项组合逐字节对比：沿用 check-ast 的 1,838 项行为门禁 + 25 个 `test/cases` 生成 C 逐字节。
- `g0` 块体比对因 `~/trae-ws/.ai-engineering/bin/sync-agents.sh` 不在场而 skip（只报 warn）；
  `g7` 的 sanitizer 分支未跑（`G7_SANITIZERS` 未置 1），且 `g7` 因 §10.1 既有红未过。
- SEC-27 第 3–8 项按卡片 §1.3 是接受/关闭结论，不是新 PoC；本轮复核证据引用与文档落点，
  不重新证明“不可利用”。未评价 SH-126/SH-127 等范围外条目，也未回改任何 issue 状态。
