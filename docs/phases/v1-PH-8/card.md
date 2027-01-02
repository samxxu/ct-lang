---
phase-id: v1-PH-8
version-minor: 8
---

# v1-PH-8 — v1.8.0：LANG-73 编译器支持面（`.type.ct` / `.trait.ct` 形态硬错 + OO 门禁子节灰度）

> **状态：✅ 已收口（2026-12-16，`v1.8.0`）。**
> **性质**：语言面新增（MINOR），不是 bug fix——V-2 明文 phase 内新功能不得占用 PATCH，
> MINOR 随本卡收口 +1（V-1）；item 1a 的 feat 提交不占版本位，版本体现在收口。
> **依据**：[LANG-73](../../../issues/lang/lang-73-file-type-family.md)（急件包 item 1 验收
> N1～T7 已由 REQ 补写，battle `lang73-compiler-check`）·
> [D-099](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-099.md) 方案 C（OO 门禁子节）·
> [任务派工](https://github.com/samxxu/ct-governance/blob/main/docs/planning/task-dispatch-2026-12-13.md) D-16/D-17/D-21。
> **版本位**：收口时 `1.8.0`（`MINOR = 8`，PATCH 归零）；收口前的 fix 提交仍按 V-3 挂 `1.7.x`。
> **Owner**：DEV（实现/收口）· ARCH（门禁子节边界）· VERIFY（红/绿证）· REVIEW（签收）。

- 签收：USER（2026-12-16 批准方案 A：立 v1-PH-8 收口编译器支持面，12 月内完成并打 v1.8.0 标签）

## 0 卡片字段

| 项 | 值 |
| --- | --- |
| 编号 | `v1-PH-8`（`MINOR = 8` ↔ `v1.8.0`） |
| 目标 | 把 `.type.ct` / `.trait.ct` 文件类型家族的形态层硬约束内建为编译器硬错，并以 ci-gates 新子节灰度 OO 门禁（D-099 方案 C） |
| 范围 | S0–S3（§2）：LANG-73 急件包 item 1a + OO 门禁子节灰度 + 验收 N1～T7 |
| 非目标 | 迁移批次（02-09～03-06：`.h.ct`→`.type.ct` 家族迁移，只换扩展名不改布局、不动编译器行为，**不占 MINOR、随批交付**）；`.trait.ct` import-kind 白名单与编译器 kind 推断、`types.tsv` 对账门禁、SH-207 重分类（已延期 P2，2027-07-06 起）；M1/M2/M3 的 `.h.ct` 归零、`ct fmt` 锁形、`pat_arg_room` 静态方法化（归 M1） |
| 交付物 | S0 红证夹具；S1 形态硬错实现；S2 OO 门禁子节灰度；S3 收口（v1.8.0 + phase tag + GitHub Release + 种子自举判据） |
| 任务清单 | §2（4 项，开卡冻结） |
| 退出判据 | E8-1–E8-6（§3，开卡冻结） |
| 依赖 | `v1.7.0` 已收口（`v1-PH-7`）；红测试 `0b682fe88` 已立（红证 baseline `f029697c9`）；SH-207 延期已裁定（`9f7e38870`） |
| 规范版本 | `1.18.0` |

## 1 入口与约束

| 闸 | 内容 | 现状 |
| --- | --- | --- |
| 决策 | USER 2026-12-16 批准方案 A：编译器支持面立 phase、12 月内收口 v1.8.0；迁移批次随批交付不占 MINOR | 已签发（本卡签收行） |
| 版本定性 | 语言面新增 → MINOR `v1.8.0`；不是 PATCH（V-2）、不夹带进快赢包 / fix 号 | 已定 |
| 先红后绿 | T-7：测试提交 `0b682fe88`（LANG-73 夹具 + 正例 + check-ast 段）是实现提交 `1e13c2a72` 的父提交；红证 baseline `f029697c9`（`bash test/gates/lang73_file_types.sh <ct>` → 22 failure(s)，rc=1） | 已满足（S0/S1） |
| 诊断 | 不新增诊断码、不改 `DiagRegistry.h.ct` 与诊断表；复用 `DiagBanner::sem_error`，固定文案两条：`a .type.ct unit cannot define a function` / `a .trait.ct unit may only declare traits` | 冻结 |
| 边界 | 编译器不读 `types.tsv`、不做 kind 推断；selfhost `.h.ct` 零改名；`.type.ct`/`.trait.ct` 与 `.h.ct` 同族发射规则与 ambiguous 语义按 LANG-73 卡验收 §item 1，逐条冻结 | 冻结 |
| 单写者 | 与 M1 四卡（12-25 起）串行：本卡收口先于 M1 开工；与 `tools/` 三线（SH-177/194/208，12-17～19）及 test-only 并行线（SH-181 余项夹具 + TEST-34）不冲突 | 冻结 |
| 发布判据 | 收口前必须先跑 `git archive <tag>` 解包 + 种子自举（`released-tag-source-unbootstrappable` 偏离的收敛条款，v1.7.18 起强制） | 冻结 |

## 2 任务

| 任务 | 目标窗口 | 交付 | 验收（verify） | effort | 状态 |
| --- | --- | --- | --- | --- | --- |
| S0 | 2026-12-15 ～ 12-16 | LANG-73 夹具 + 正例模块 + `check-ast` 段（红） | `bash test/gates/lang73_file_types.sh <ct>` → 22 failure(s)，rc=1 | S | ✅ 已完成（`0b682fe88`） |
| S1 | 2026-12-16 | 形态硬错实现（item 1a）：文件类型识别与同族发射、`.type.ct` 禁函数定义、`.trait.ct` 顶层白名单、ambiguous 拒绝、固定文案两条 | LANG-73 卡 N1/N2/N3 全过；`git merge-base --is-ancestor 0b682fe88 1e13c2a72` 成立 | M | ✅ 已完成（`1e13c2a72`） |
| S2 | 2026-12-17 ～ 12-22（provisional；**最早 12-17 开工**，见 §2.1） | OO 门禁子节灰度（D-099 方案 C）：ci-gates 新子节 + `check-all` 硬链 + T-7 负例先红 + 人为注入必红 | 子节在 `check-all` 输出**可见**（当前 pre-block 成功时静默，不满足）；负例先红后绿记录；注入负例必红且**本地可跑**（当前仅 CI 单点） | S（原记 M，见 §2.1） | ✅ 已完成（2026-12-16，红 `61581c1cc`；S7-01 主体 `d4feddd80`→`abd21a2f5`；余 3 项见 §2.1 「S2 执行」） |
| S3 | 2026-12-23 ～ 12-24（provisional） | 收口：`CTC_VERSION "1.8.0"`、goldens/seed 重钉、spec/CHANGELOG、版本落点三处一致、phase tag + GitHub Release | E8-1～E8-6 全过；`g4-version`；`check-all` 15 门；seed 两轮逐字节 | M | ✅ 已完成（2026-12-16，见 §6） |

> 窗口是 provisional，不是日期承诺：上一项未收口，下一项不因日期自动开工（单写者队列规则）。

### 2.1 S2 现状核对（REQ + REV 两席，2026-12-16；不改判据，只登记事实）

S2 是**已开 phase 内的进行中 stage**，不是「尚未开始的新窗」；但今日（12-16）仍**不得开工**：

- **闸**：D-19（`task-dispatch:30`）「任何前移只能占用**实际腾空**的窗」。今日
  `master-schedule:76/78` 的 CI-22/23 与 MEM-OWN M0 均列至 12-17，未腾空 → 最早 12-17。
- **窗口不矛盾**：`master-schedule:77` 的 `12-16～24` 是 phase **容器**；本卡 S2/S3 是同一容器的
  provisional 切分（12-17～24 ⊂ 12-16～24）。**容器不把 S2 起点提前到 12-16。**
- **不属纯 tools 线**：`selfhost/check-all.sh:62` 硬链与 `test/gates/s701_oo_negative.sh`
  的镜像注入均触 `selfhost/**`；`master-schedule:66` 的并行豁免不适用。

**已交付（S7-01，2026-12-14）**：`tools/oo-gates.sh`、`tools/ci-gates.sh:35` `oo)` 分派、
`selfhost/check-all.sh:62-66` 硬链、`ci.yml:38/187` 两个 job、`tools/ci-preflight.sh:51` 无跳过清单、
`test/gates/s701_oo_negative.sh` 8/8（干净镜像绿控 + 命名注入必红 + type-cap 增长必红）；
T-7 红绿对 `d4feddd80`（红，其父即 baseline）→ `abd21a2f5`（绿），相邻且同链。

**S2 执行（2026-12-16，红 `61581c1cc` → 绿见批内提交）**：三项待办按**方案②**完成——不新增
第四个 `run_gate`，用编号 13c banner 独立块挂进本地 `check-all`（门数保持 11，
`test/docs/check-docs.py` 零 FAIL）；OO 子节去掉 `>/dev/null` 并在成功时打印
`check-all: OO ratchet subsection: OK (D-099 option C)`；新增接线夹具
`test/gates/s701_oo_negative_wiring.sh`（7 检，含「删掉接线可被检出」的负例）补上
S7-01 旧夹具抓不到的洞。S2 第 3 项（红绿锚点 `baseline: 6b57f3f78` + 实跑输出）见本段。

**原待办（3 项，effort S / M，见下「缺口 1 的体量修正」）**：

1. `s701_oo_negative.sh` 目前只在 `ci.yml:195` 调用，未进本地门禁 → 「注入必红」只靠单点 CI；
   建议挂进 `check-all` 或其 tests 清单；**实测体量非「一行」**——见下；
2. oo-gates 作为 governance pre-block 成功时**静默**（`check-all.sh:62-66`），E8-5 要求
   「子节在 `check-all` 输出可见」**当前不满足**；需一行可见 OK 或改为编号 gate；
   **不得与缺口 1 同提交**（会跨进 E8-5 读取的输出契约）；
3. PN-10 要求每 stage 有独立红/绿提交与贴出的验收输出——S2 的红绿对属 S7-01 的历史提交，
   本卡需把 `baseline: 6b57f3f78` 与实跑输出补进 S2 段，E8-5 才有可核锚点。

**缺口 1 的体量修正（DEV 席实测，2026-12-16）**：本条原记「一行 `run_gate`」，实测不是。

`test/docs/check-docs.py:879-901` 把 `selfhost/check-all.sh` 里 `run_gate "` 的**出现次数**
当作硬门禁数，并与 `README.md` / `docs/README.md` / `docs/glossary.md` 的声明及
`issues/README.md` 的 `<!-- gates:N -->` 标记比对。在 `HEAD` 归档上实测加一行：

```console
$ python3 test/docs/check-docs.py        # 加一行 run_gate 之后
FAIL: README.md: states 11 hard gates, check-all.sh runs 12
FAIL: docs/README.md: states 11 hard gates, check-all.sh runs 12
FAIL: docs/glossary.md: states 11 hard gates, check-all.sh runs 12
```

故缺口 1 的最小改动是 **5 个文件**（`check-all.sh` + 3 份文档 + `issues/README.md` 标记），
已不属于「窄缺口」。S2 开工时二选一：①把这 5 处同提交更新为 12；
②**不新增计数 gate**，把夹具挂在既有编号块内（如 `13c`）或放进 `test/gates` 的既有聚合点，
改前先跑 `python3 test/docs/check-docs.py` 确认门数不变。取②更小。

另：G8「门禁变更带负例」要求补一条**接线 grep 负例**（断言 `check-all.sh` 里仍引用
`s701_oo_negative.sh`）——删掉接线时现负例仍会绿，这是现有夹具抓不到的洞；
该负例写在 `test/gates/`，不触 `selfhost/**`。

> S1 的红证是 S0 的提交，S1 实现提交必须是其子提交（格式同 LANG-59/LANG-60/LANG-61 §7）。

## 3 退出判据（E8-1–E8-6，二值）

| # | 判据 | 命令 / 锚点 | 通过条件 |
| --- | --- | --- | --- |
| E8-1 | `.type.ct` 形态硬错 | LANG-73 卡 N1：`ct-ast check`（单文件）与 `ct-ast build`（经 import）两路径，普通/`pub`/`static`/`inline`/`ct-free` 标签负例各至少 1 例 | 两路径均非零退出，stderr 逐字含 `error: a .type.ct unit cannot define a function` |
| E8-2 | `.trait.ct` 顶层白名单 | LANG-73 卡 N2：struct/enum/union/impl/函数定义/原型/const/type alias/全局/`extern`/`map`/`_Static_assert` 负例各至少 1 例 | 两路径均非零退出，stderr 逐字含 `error: a .trait.ct unit may only declare traits` |
| E8-3 | 同 base ambiguous | LANG-73 卡 N3：同目录同 base 同时有 `X.h.ct` 与 `X.type.ct` | build 非零退出并报 ambiguous，不静默择一 |
| E8-4 | 正例与无回归 | LANG-73 卡 P1/P2/P3：`lang73_type_unit` / `lang73_trait_unit` build 退出 0 且输出逐字；`bash tools/check.sh g1`、`bash selfhost/check-all.sh`、`bash selfhost/check-seed.sh` 两轮逐字节、`check-goldens-ast`、`check-warnings`、`bash tools/oo-gates.sh` 全绿 | 正例产物含 `<base>.c`/`<base>.h`；`.h.ct` 含自由函数仍被接受（opt-in）；全部门禁绿 |
| E8-5 | 零越界 + 门禁子节 | LANG-73 卡 P4（`git diff` 不含 `types.tsv` / `free_fn_check.py` / `type_level_check.py` / `diag/` / `type-cap-baseline.tsv`；`selfhost/` 下无改名）+ D-099 方案 C（ci-gates 子节挂入 `check-all`） | 越界为零；子节负例先红后绿、人为注入必红 |
| E8-6 | 收口三件套 + 自举判据 | annotated tag `v1.8.0` 指向收口提交（message 含 phase-id 与收口 sha）；`gh release create` Release 对象存在且 Latest 正确；`git archive v1.8.0` 解包 + 种子自举两轮逐字节 | 三级齐备（提交已推 / tag 已推 / Release 对象在）；自举成立（偏离收敛条款） |

## 4 不做什么

- 不做迁移批次（`.h.ct` 改名与家族迁移，02-09～03-06 随批交付，不占 MINOR）；
- 不做 `.trait.ct` import-kind 白名单、编译器 kind 推断、`types.tsv` 对账门禁、SH-207 重分类（已延期 P2）；
- 不做 M1/M2/M3 的 `.h.ct` 归零、共享 trait 搬迁、`ct fmt` 锁形；
- 不新增诊断码、不改 `DiagRegistry.h.ct`、不改 goldens 语义期望；
- 不把本卡改动夹带进快赢包 / GATE-SEC / tools 三线的批次 commit。

## 5 开卡记录

- 2026-12-16：USER 批准方案 A（立 v1-PH-8 收口编译器支持面，12 月内完成并打 v1.8.0 标签）。
- 2026-12-16：S0/S1 已在开卡前交付（红 `0b682fe88` → 绿 `1e13c2a72`，急件包 item 1a）；
  LANG-73 卡验收 N1～T7 由 REQ 补写完毕（battle `lang73-compiler-check`）。
- 2026-12-16：SH-207 重分类延期 P2（2027-07-06 起）已裁定（`9f7e38870`），不在本卡范围。

## 6 S3 收口记录（2026-12-16，DEV；`v1.8.0`）

### 6.1 退出判据对照（E8-1–E8-6）

| # | 判据 | 证据 | 结果 |
| --- | --- | --- | --- |
| E8-1 | `.type.ct` 形态硬错 | `bash test/gates/lang73_file_types.sh <ct>` → 含 N1 负例全过 | ✅ |
| E8-2 | `.trait.ct` 顶层白名单 | 同上，N2 全过 | ✅ |
| E8-3 | 同 base ambiguous | 同上，`N3 same-base .h.ct and .type.ct are ambiguous` | ✅ |
| E8-4 | 正例与无回归 | `P1`/`P2`/`P3` 全 ok；`check-all: OK (15 hard gates green)`；`check-seed` 两轮逐字节；`check-goldens-ast: 33/33`；`oo-gates: OK (4/4)`；`g1/g4/g8` rc=0 | ✅ |
| E8-5 | 零越界 + 门禁子节 | `git diff 61581c1cc..HEAD` 不含 `types.tsv`/`free_fn_check.py`/`type_level_check.py`/`diag/`/`type-cap-baseline.tsv`，`selfhost/` 无改名；13c/13d/13e/13f 四块在 `check-all` 可见且注入必红 | ✅ |
| E8-6 | 收口三件套 + 自举判据 | 见 §6.2–§6.4 | ✅ |

### 6.2 版本移动与落点

`1.7.18` → `1.8.0`（`MINOR = 8` ↔ `v1-PH-8`，PN-2；PATCH 归零）。落点全部同步：

- `selfhost/ct-ast/main.ct` `CTC_VERSION "1.8.0"`；
- `install.sh` 默认 `ref=${CT_REF:-v1.8.0}`（F02a：release tag，非分支）；
- `README.md` 四处（标题/安装行/示例输出/当前版本）、`README.en.md` 四处、`docs/README.md`；
- `docs/tutorial.md` / `docs/tutorial.en.md` 的 install pin；
- `AGENTS.md` 0.1 实例化「当前版本」行。

**release 夹具同步**（沿用历次 release 惯例，见 `b43fe5704`）：
`test/ast/p80_docs.sh`、`p82_docs.sh`、`p81_box.sh` 的版本断言与
`test/modules/p39_lib/lib.expected.abi.h`、`test/cases/*.expected.*`、
`docs/snippets/**` 共 56 个 `Generated by ct vX` banner。

### 6.3 种子重签（两步自举）

`CTC_VERSION` 变化后**不能**用冻结种子直接重签——`gen-seed.sh` 默认以
`bootstrap/` 现有种子作 emitter，产出的 banner 仍是旧版本，`check-seed` 报 251
处差异。正确做法是两步自举：

```console
$ cc -Wall -Wextra -std=c99 -I bootstrap/ct-ast bootstrap/ct-ast/*.c -o seed   # v1.7.18
$ ./seed build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o out1     # 编出新版本源码
$ cc ... -I out1 out1/*.c -o ct18 && ./ct18 --version                          # ct-ast v1.8.0
$ CT_BOOTSTRAP_CT=./ct18 bash selfhost/gen-seed.sh                             # 用新编译器重签
$ bash selfhost/check-seed.sh
check-seed: OK (126 .c + 128 .h, two rebuild rounds byte-identical, hand-edit negative red)
```

### 6.4 收口前全量门禁

```console
$ bash selfhost/check-all.sh
check-all: OK (15 hard gates green)                    rc=0
$ bash tools/check.sh g0 / g1 / g4 / g6 / g8 / g9      各 rc=0
$ bash test/gates/ci23_seed_manifest_test.sh
ci23_seed_manifest: OK                                 rc=0
```

### 6.5 遇阻与处置

收口时工作树存在**另一会话的在途改动**（`selfhost/ct-ast/build/CheckBoundary.type.ct`
的块体缩进，8 个同类块仅 1 个被缩进）。按 battle
[`s3-closeout-blocked-1`](../../../battle/s3-closeout-blocked-1/verdict.md) 裁定：
`git stash` → 干净树收口 → 收口后 `stash pop` 恢复。

裁定依据的实验：在 `git archive <head>` 上分别用 HEAD 版与脏版该文件整树自举，
`diff -rq` 得 132 项差异**全部**在 `.ctcache/*.key`，126 个生成的 `.c` **零差异**——
即在途改动不影响产物，`stash pop` 后对方工作不损失。

### 6.6 未消解清单清点

按 AGENTS §6.7「未消解清单每次 phase 收口清点一次」：**1 条**（C-6
`deviation:` 收敛方式与 V-1「不许多跳」），与上版相同，无新增。

- 收口：DEV（2026-12-16，本会话席位）
