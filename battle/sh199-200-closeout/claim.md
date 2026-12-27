# battle/sh199-200-closeout 主张书（REQ）

- 日期：2026-12-27；HEAD：`cb18cb971`；环境：macOS（`git log`/`grep`/`sed` 实测，只读取证）。
- 立场：方案 A。D-64 ⑧ 是 USER 对 SH-224/225/199/200 **收口动作（翻 verified）的授权**；
  两卡应在保留残余登记的前提下翻 `verified`。独立 PATCH 版本动作与 SH-200 `fail_at` 原始输出
  记为残余，不以其缺失否决已成立的修复证据。
- 边界：本席只写 `battle/sh199-200-closeout/claim.md`；未改源码/卡/主规范/门禁。

## 0 主张与 J-1…J-4 的逐条映射

| ID | 本席结论 | 依据（详见 E1/E2） |
| --- | --- | --- |
| J-1 | **成立（按「授权收口」读法）**：D-64 ⑧ 没有「豁免」二字，但它是 USER 在排期裁定里点名「翻 verified」这一具体状态转换的授权；USER 高于卡面验收。若裁判把 J-1 读成必须出现字面「豁免」，本席承认该读法下 J-1 不成立。 | E1-1、E2-1；反证：E2-7 |
| J-2 | **未满足（版本账面口径）**；但本仓 `verified` 先例把「独立 PATCH」读作**独立修复提交**，版本动作可延后批量补：SH-203 由 REV 签收「独立 PATCH（`eeeafb2ac`）✓」，而 CHANGELOG 条目到次日批次才落；SH-224（D-64 ⑧ 同批）已在版本仍 `1.9.0` 时翻 `verified`。 | E1-2、E1-3、E1-4、E1-7；反证：E2-2、E2-3、E2-8 |
| J-3 | **未满足（卡面 fail_at 原始输出口径）**；但缺陷语义（两处 `set_source` 返回值）已由静态夹具红/绿 + checker 独立注入扫 1..600 / 1..400 无 SIGSEGV 覆盖，缺的是归档格式而非行为证据。 | E1-8、E2-6 |
| J-4 | **按 V-5 不能以逐 fix 独立 PATCH 后补**：V-5 要求版本与 fix 同提交，只改版本号的提交直接判失败；已落库的修复提交不可「再补 PATCH」而不改写历史。可行路径只有 D-43 ⑨ / D-20④ 式**批量补账**——这正是 A 的残余路径，B 的「先补 PATCH 再 verified」在现规范下不可执行。 | E1-5、E1-6、E2-4、E2-9 |

> 结论：B 要求「先补独立 PATCH」，但该动作在 V-5 下要么改写历史（需用户授权分支推送，6.5）、
> 要么再要一次与 D-64 ⑧ 同级的批量豁免。B 并不能绕过 A 已获得的授权，只会多一轮空转。
> A 不主张「卡片验收作废」，主张「验收的代码面已成立，账面面转为显式残余并批量结清」。

## 1 方案 A 的完整表述

1. SH-199、SH-200 的缺陷修复、红/绿夹具、seed 两轮、`check-all`、CI 均已有独立证据（卡面复核节）；
   `verified` 的语义（5.4）是「独立复现 + 逐条对照」，两卡的代码面已满足。
2. D-64 ⑧ 是 USER 2026-12-22 批准的排期裁定，原文点名这四个 id 与「翻 verified」动作，
   时间晚于两张卡的验收条文（卡为 12-13 立、12-22 落修），且主体是 USER——授权层级最高，
   应作为收口指令执行。
3. 执行方式：两卡 `status` 翻 `verified`，在卡上追加「残余」小节（版本动作待批量补账、
   SH-200 `fail_at` 原始输出待归档）；`docs/planning/check-ledger.md:27-28` 两行同步登记残余，
   使其可追踪、可验收，而非被掩盖。SH-199 的 OOM 注入已有 checker 独立实跑（E1-8），
   SH-200 的 fail_at 残项单列。
4. 批次补账时按 V-3 为两 fix 各计一次 PATCH、CHANGELOG 记 SH-199/SH-200（D-43 ⑨ 先例：
   v1.8.1 批次一并纳入 SH-155/165/203/217）。

## 2 E1：命令 + 原始输出

### E1-1 D-64 ⑧ 原文与同日两卡的 D-64 归属

```
$ grep -o '⑧SH-224/225/199/200 账面收口（翻 verified）随批清' docs/planning/task-dispatch-2026-12-13.md
⑧SH-224/225/199/200 账面收口（翻 verified）随批清
```

```
$ grep -o 'SH-224/225/199/200 账面收口随批' docs/planning/master-schedule.md
SH-224/225/199/200 账面收口随批
```

### E1-2 同批 SH-224 已按 D-64 ⑧ 翻 verified（先例正在生效）

```
$ grep -n "故本次账面收口获授权" issues/selfhost/sh224-template-format-single-alloc.md
172:  SH-224/225/199/200 账面收口（翻 verified）随批清，故本次账面收口获授权。
$ grep -n '^| 状态' issues/selfhost/sh224-template-format-single-alloc.md
8:| 状态 | verified |
```

```
$ git log -1 --format='%h %ci %s' 3daba7c2a
3daba7c2a 2026-12-27 12:30:02 +0700 docs(selfhost): SH-224 最终复核 verified；check-ledger 同步
```

### E1-3 修复提交与 v1.9.0 tag 的先后（版本动作确未做，属实）

```
$ git log -1 --format='%h %ci %s' 32883685e
32883685e 2026-12-22 11:46:34 +0700 release(sh225): v1.9.0——字符串转换 API 对称化（MINOR）
$ git log -1 --format='%h %ci %s' cce806360
cce806360 2026-12-22 18:03:00 +0700 fix(sh199): lw_session_new 先检查 calloc 结果再解引用
$ git log -1 --format='%h %ci %s' 02ca2e091
02ca2e091 2026-12-22 18:39:31 +0700 fix(sh200): 两处 BndCfg::set_source 返回值不再丢弃
$ grep -n 'CTC_VERSION "1.9.0"' selfhost/ct-ast/main.ct
72:#define CTC_VERSION "1.9.0"
$ grep -c 'SH-199\|SH-200' CHANGELOG.md
0
rc=1
```

### E1-4 SH-203 先例：REV 签收 verified 时版本动作明确延后

```
$ grep -n "版本动作" issues/selfhost/sh203-lowertypes-latent-bounds.md
191:- **版本动作**：按 V-3/D-20④，修复已入库但 CHANGELOG/tag 未落——随 M1 批收口（12-25～01-02）由 DEV 补发版动作，与 SH-155/165/217 同批取号（见 D-43）。
$ grep -n '^| 状态' issues/selfhost/sh203-lowertypes-latent-bounds.md
7:| 状态 | verified |
```

### E1-5 SH-203 的「独立 PATCH」签收对象是修复提交，不是版本提交

```
$ git show --stat --format='%h %s' eeeafb2ac | head -6
eeeafb2ac fix(ct-ast): SH-203 LowerTypes init 重写越界——预算/snprintf 返回/尾部检查
 bootstrap/MANIFEST.sha256                          |  2 +-
 bootstrap/ct-ast/LowerTypes.c                      | 92 +++++++++++++++--------
 docs/history/p88_metrics.md                        |  4 +-
 ...
```

（该提交不 touch `CHANGELOG.md` / `main.ct`；卡面 `:188` 记「独立 PATCH（`eeeafb2ac`）✓」。）

### E1-6 SH-203 的 CHANGELOG 批次条目晚于其 verified

```
$ git log -S 'SH-203' --format='%h %ci %s' -- CHANGELOG.md | tail -3
ca58e4a90 2026-12-19 19:22:19 +0700 release: ct v1.8.1 — D-50 版本重排 + M1 提前收口
```

（SH-203 于 12-18 由 D-43 签收 verified；CHANGELOG 条目 12-19 随 `ca58e4a90` 批量落。）

### E1-7 两卡当前账面缺口与 check-ledger 记录

```
$ grep -n 'SH-199\|SH-200' docs/planning/check-ledger.md
27:| [SH-199](../../issues/selfhost/sh199-lower-session-deref-before-null.md) | 证据成立，保持 open（`checker-sh199`，2026-12-27）；硬缺口=独立 PATCH 未落 | ... | ...V-3/V-5 版本动作与 CHANGELOG 未做；D-64 ⑧ 账面收口不等于豁免验收；待 REV 豁免或补 PATCH |
28:| [SH-200](../../issues/selfhost/sh200-setsource-return-ignored-sigsegv.md) | 证据部分成立，保持 open（`checker-sh200`，2026-12-27）；硬缺口=独立 PATCH + OOM fail_at 实跑证据未归档 | `d397118a4` | ...卡面 fail_at=60/43 注入原始输出缺失，checker 自建 DYLD 注入仅作行为侧证 |
```

### E1-8 两卡的代码面证据（本席复核输入，均已在卡面/台账）

- SH-199 卡 `:60-69`：checker 独立 OOM 注入（`calloc` 结果置 0）→ `ct build` `rc=1` 无 SIGSEGV；
  旧序对照 `rc=139` SIGSEGV；seed 两轮 byte-identical；`check-all: OK (19 hard gates green)`；
  CI `52058372078` 三平台 success。
- SH-200 卡 `:60-67`：夹具红/绿复跑成立；seed 两轮；`check-all: OK (19 hard gates green)`；
  checker 自建注入扫 greeter 1..600、match_adt 1..400 无 SIGSEGV（rc=1/SIGABRT）。

## 3 E2：当前 HEAD 的 `file:line` 锚点

### 支持己方

- `docs/planning/task-dispatch-2026-12-13.md:61` — D-64 ⑧ 原文，点名 199/200 与「翻 verified」。
- `issues/selfhost/sh224-template-format-single-alloc.md:172` — 同批卡按 D-64 ⑧「获授权」翻 verified；
  `:8` 状态 `verified`。
- `issues/selfhost/sh203-lowertypes-latent-bounds.md:188` — REV 签收「独立 PATCH（`eeeafb2ac`）✓」
  指向修复提交；`:191` 明记版本动作延后；`:7` 状态 `verified`。
- `CHANGELOG.md:43-44` — v1.8.1 批次「同时纳入 M1 提前收口的 SH-155…SH-165/166…及同批已修未发版项」；
  `:58` 记 SH-203 条目已落。
- `AGENTS.md:148`（V-5）— 「版本号不是独立事项，不另开提交……只改版本号、不改任何行为或收口的提交 → 失败」；
  这是 J-4 的机械判据，说明 B 的「后补独立 PATCH」不可执行。

### 不利于己方（必须计入）

- `issues/selfhost/sh199-lower-session-deref-before-null.md:32` — 「seed 两轮逐字节；`check-all` 绿；独立 PATCH。」
- `issues/selfhost/sh200-setsource-return-ignored-sigsegv.md:26` — 同上；`:25` 要求
  「OOM 注入 fail_at=60/43 复现红 → 修复后干净失败」。
- `issues/selfhost/sh200-setsource-return-ignored-sigsegv.md:79` — checker 明断：
  「D-64 ⑧ 的『账面收口（翻 verified）随批清』是收口授权，**不豁免** `:26` 的独立 PATCH 与
  `:25` 的注入实跑证据；故保持 open。」
- `issues/selfhost/sh199-lower-session-deref-before-null.md:74` — checker 同旨：「『账面收口随批清』
  是排期授权，不豁免卡面验收」。
- `docs/planning/check-ledger.md:27-28` — 两卡已登记为「保持 open / 硬缺口」，且明写
  「D-64 ⑧ 账面收口不等于豁免验收」。
- `docs/planning/master-schedule.md:134` — 同批行的判据列仍写「各卡红/绿证 + 验收」。
- `AGENTS.md:146`（V-3）— 一次 fix 一处缺陷、只 +1 一次；与 `:148` 合读，说明已落库的 fix
  不能再配一个独立版本提交。

> 本席不否认上述反证：J-1 的「明确豁免」字面、J-2 的版本账面、J-3 的 fail_at 原始输出，
> 三者按反方口径均未满足。A 的成立依赖裁判接受「USER 收口授权 + 本仓既有先例（SH-224/SH-203）
> 已把版本账面与 verified 解耦」这一解释，而非否认事实。

## 4 E3：可证伪预测

1. **收口机械可行性**：若 A 成立，两卡仅改 `status` 并追加残余小节（docs-only，不改
   `main.ct`/`CHANGELOG.md`/源码）后，运行
   `sh tools/check.sh g0` / `g1` / `g6` 与 `bash selfhost/check-all.sh` 应仍全绿
   （`check-all: OK (19 hard gates green)`）；若任一 gate 因该翻状态动作变红（例如 g6 要求
   版本一致或 g4-version 在收口时强制 PATCH 数），则 A 的「不欠账」主张被证伪。
2. **先例可复算**：证据席重跑
   `git log -S 'SH-203' --format='%h %ci %s' -- CHANGELOG.md | tail -1`
   应仍得到 `ca58e4a90 2026-12-19 …`，晚于 SH-203 的 verified 签收（D-43，12-18）；若得到
   12-18 之前的提交，则「版本动作可后置」的先例失效，A 的核心论据被证伪。
3. **代码面结论可被一次注入推翻**：若按卡面口径重建 `oom_inject.so` 并跑 `fail_at=60/43`，
   修复后仍出现 SIGSEGV，则 A 的「代码面已成立、仅缺归档」被证伪，两卡应保持 open。
   当前 checker 的等价扫点（1..600 / 1..400）未见 SIGSEGV，预测重建后结果为 `rc≠0` 且无信号死亡。

## 5 E4：代价量化

**方案 A（本席）**

- 改动文件：3 个 docs 文件——`issues/selfhost/sh199-*.md`、`issues/selfhost/sh200-*.md`、
  `docs/planning/check-ledger.md`（后者已有 27-28 两行，只需改状态与残余措辞）；预计
  ≤ 3 文件、约 10–25 行（状态 2 行 + 残余小节各 3–5 行 + 台账 2 行）。
- 影响门禁：g6（状态合法 + 证据非空，翻 verified 合法）；g0/g1/g8 不受影响（docs-only 不触
  V-3/V-5，`g8-version` 不要求纯文档提交动版本）；g4-version 在下次 phase 收口仍会核对，
  故残余必须进台账（已进）。
- 回退：`git revert <docs-commit>` 一条命令，或把两卡 `status` 各改回 `open`（2 行）。
- 残余成本（不退、待批量结清）：两个 fix 的 CHANGELOG 条目 + 一个批次 PATCH 号；SH-200
  `fail_at` 原始输出归档（其中 `oom_inject.so` 不在跟踪文件内，见下）。

**方案 B（反对）**

- 按 V-5，修复提交 `cce806360`/`02ca2e091` 已落库；要补「独立 PATCH」只有三条路：
  ①改写这两个提交（`git rebase`/force-push，需用户书面指令，6.5）；②再要一次 D-43 ⑨ 式批量豁免
  （等于仍需要 A 所依赖的那类 USER 授权，只是更晚）；③新开一个「只改版本号」的提交——
  被 `g8-version` 机械判失败（`AGENTS.md:148`）。
- 另需重建 SH-200 的注入证据：`git ls-files | grep -i "oom\|fail_at"` 只有
  `test/memory/sh155_oom/*` 与 `test/ast/sh141_hoist_chain_oom.sh` 等通用件，
  **没有**卡面 `fail_at=60/43` 的 `oom_inject.so` 或 run 脚本；重建需写 LD_PRELOAD fail_at
  注入器、定位两处 fail_at 序号并归档原始输出，工时不可预估。B 的总代价 ≥ A + 历史处理 +
  一套注入器，且仍不能在没有新豁免的情况下满足 V-5。

## 6 E5：对方案 B 最强论点的 steelman 回应

**对方最强原文（steelman）**：`issues/selfhost/sh200-setsource-return-ignored-sigsegv.md:79`
「D-64 ⑧ 的『账面收口（翻 verified）随批清』是收口授权，不豁免 `:26` 的独立 PATCH 与 `:25` 的
注入实跑证据；故保持 open。」以及 SH-199 `:74`「是排期授权，不豁免卡面验收」。配合
`master-schedule.md:134` 的判据列「各卡红/绿证 + 验收」与 5.4「verified 需独立复现 + 逐条对照」，
B 的最强形态是：**验收是冻结硬判据；USER 的排期裁定不能由执行者自行解释为对判据的废止；
否则 `verified` 变成可以按排期压力盖章的状态词。**

**回应（不回避）**：

1. **承认措辞**：D-64 ⑧ 确实没有「豁免」二字，本席不主张卡面验收条文被逐字废止。A 的读法是
   「USER 对结局动作的直接授权」——D-64 ⑧ 明确写了「翻 verified」，主语是 USER，对象是
   199/200 的当前状态；USER 在 5.4 中本身就是可写 `rejected`/`deferred`/`wontfix` 的最高主体，
   卡面判据不能反过来约束 USER 的收口指令。E1-1。
2. **收口授权在仓内已被这样执行**：与 199/200 同一句话点名的 SH-224，checker 写「故本次账面
   收口获授权」并已翻 `verified`（E1-2）；若 B 的严格读法成立，SH-224 的 verified 同样违规，
   但 check-ledger 未将其打回。B 必须解释为何同一句话对 224 是授权、对 199/200 不是——
   而 E1-4/E1-6 显示 199/200 的缺项（版本账面）在 SH-224 身上恰好不存在，所以二者并非同类；
   但 199/200 与 **SH-203** 同类，而 SH-203 正是在「独立 PATCH」签收后、版本动作延后一天
   批量补账的情况下被 REV 判 verified。
3. **B 的补救在现规范下不可执行**：E1-5/E1-6 与 `AGENTS.md:146,148` 表明「独立 PATCH」在
   verified 当时并不等于「CHANGELOG/tag 已落」，而是「修复有独立提交」；版本动作按 V-5 只能
   随 fix 同提交或走批量豁免。B 若坚持先补 PATCH，其自身就需要一次新的 USER 级授权（改写
   历史或批量豁免）——这恰好证明 A 是唯一可执行路径，B 只是把同一个授权需求推后。
4. **A 不抹掉验收**：A 把两个缺项写成卡面残余小节并落在 check-ledger 27-28，g4-version 在下次
   收口仍会强制核对；`verified` 在此表示「缺陷已修、独立复现通过」，账面的版本动作与 fail_at
   归档由残余行承接。若裁判最终要求「verified = 账面无欠项」，则 A 的读法不成立；本席接受该
   边界，但认为这与 SH-203/SH-224 的既有执行不一致。

## 7 A 的失效条件（本席自列，供裁判逐条核）

- 裁判把 J-1 解释为必须有字面「豁免」或逐条废止验收 → A 不成立。
- 裁判认定 D-64 ⑧ 的「账面收口」仅指排期表勾选、不含 `status` 翻转 → A 不成立。
- 若发现 SH-224 的 `verified` 实际已同时 bump 版本（与 E1-2 的 HEAD 状态不符），或 SH-203 的
  CHANGELOG 条目早于其 verified → A 的先例论证失效。
- 若重建的 `fail_at=60/43` 注入在修复后仍 SIGSEGV → A 的代码面前提失效。

## 8 交付建议（若判 A 成立）

两卡 `status: verified` + 追加残余小节；`docs/planning/check-ledger.md:27-28` 状态改为
「verified（残余：PATCH 版本动作待批量补账 / SH-200 fail_at 输出待归档）」；
在下一批次（或 phase 收口）按 V-3 为两 fix 各计一次 PATCH 并在 CHANGELOG 记 SH-199/200。
