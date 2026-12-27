# battle/sh192-vla-policy 反对席（REV）反证清单

- 立场：**反对 A，支持 B**。
- 一句话：D-030 / D-036 的「零堆分配 / 栈上 C99 VLA」仍是当前有效契约；SH-192 是 P3、open 的
  hygiene backlog 卡，它的 VLA 条目是「待改建议」，不是改契约的决策；在没有新的 accepted 决策
  之前，不得用 `malloc` 回退改变运行时；VLA 风险保留在 SH-192 登记、等新决策，本轮不改。
- 边界：只写本文件；未改源码 / 卡 / 主规范 / 其他文件。`claim.md` 在本轮尚未出现，A 的原文取
  自 `question.md` 的方案 A 段与 SH-192 / D-098 的源文档（E5 已注明）。

## E1 — 命令与原始输出

在 `/Users/samxx/dsh-ws/ct-lang`、HEAD `83f4cd57d` 上运行：

```console
$ cd /Users/samxx/dsh-ws/ct-lang
$ git log --oneline -1
83f4cd57d docs(sh209): 记录 DG-10 H3/type-cap 收口修正与 CI 52080489068 三平台绿
$ grep -rln "VLA" docs/decisions/ | sort
docs/decisions/D-030.md
docs/decisions/D-036.md
$ grep -rln "ct_str_emit" docs/decisions/ | sort
docs/decisions/D-030.md
docs/decisions/D-035.md
docs/decisions/D-036.md
docs/decisions/D-039.md
```

```console
$ grep -n "CT_STR_EMIT_STACK_CAP\|char view\|C99 VLA\|no heap" lib/core/Str.shim.h
54:/* LANG-35 S1a: the kernel copies the format range onto the stack (C99 VLA).
60:#define CT_STR_EMIT_STACK_CAP 32768
139:   NUL-terminated view first (C99 VLA, no heap). `vfprintf` performs the C
143:   `CT_STR_EMIT_STACK_CAP` bytes or longer is written as raw bytes instead
154:    if (n >= CT_STR_EMIT_STACK_CAP) {
159:        char view[n + 1];
$ nl -ba test/ast/lang30_print.sh | sed -n '81,86p'
    81	if sed -n '/^static .*inline void ct_str_emit(/,/^\}$/p' "$tmp/prog.c" | grep -q 'vfprintf(stdout' \
    82	   && [ "$(grep -c 'vfprintf(stdout' "$tmp/prog.c")" = "1" ] \
    83	   && ! sed -n '/^static .*inline void ct_str_emit(/,/^\}$/p' "$tmp/prog.c" | grep -Eq 'malloc[[:space:]]*\(|free[[:space:]]*\('; then
    84	    ok "shared kernel: one vfprintf, stack view, no heap allocator"
    85	else
    86	    bad "shared kernel definitions" "expected one vfprintf and no heap allocator in ct_str_emit"
```

```console
$ grep -rn "ct_str_emit(" lib selfhost --include=*.ct --include=*.h --include=*.c; echo "rc=$?"
lib/core/Str.shim.h:78:static void ct_str_emit(const char *fmt, int n, va_list ap, int newline) __attribute__((unused));
lib/core/Str.shim.h:145:static inline void ct_str_emit(const char *fmt, int n, va_list ap, int newline)
lib/core/Str.shim.h:180:    ct_str_emit("%.*s", (int)(sizeof("%.*s") - 1), ap, newline);
rc=0
$ grep -rn "ct_str_emit" selfhost --include=*.ct
selfhost/ct-ast/grammar/Expr.h.ct:897:/* LANG-32 F1: one raw segment write, `ct_str_emit_raw(newline, len, ptr)`.
selfhost/ct-ast/grammar/Expr.h.ct:1258:        (*h_expr->wire.arena->node(call)).text2 = source::InternNs::intern("ct_str_emit_raw");
```

```console
$ sed -n '445,451p' test/ast/lang35_print.sh
# ---- J8: long literal formats (C printf; no 32 KB threshold) ----------------
# Before SH-165 `Str.printf` parsed a runtime receiver and J8 pinned the 32 KB
# stack threshold in `ct_str_emit`. SH-165 refuses a runtime receiver with
# varargs and routes a compile-time literal to C printf, so there is no longer
# a "is it still a format" boundary at 32768 on a user path. Pin what still
# holds: the shim constants above, and that a long LITERAL formats at both
# lengths (the old 32768 = data claim no longer applies).
```

```console
$ grep -n "排期总原则\|并入 \[SH-192\]" docs/decisions/D-098.md
15:1. **排期总原则**：pass-3 新发现一律**在 OO 化改造（OO S4–S7）完成之后再安排排期**——
27:5. **P3 三项（F-12/F-13/F-14）并入 [SH-192](../../issues/selfhost/sh192-codegen-hygiene-backlog.md)** backlog；
$ grep -n "状态\|统一策略\|验收\|不改变正常路径\|abort" issues/selfhost/sh155-oom-policy.md | head -20
7:| 状态 | **verified** |
32:- 统一策略：可恢复返回空句柄，或明确 abort；
36:## 验收
40:- 不改变正常路径；
303:## 验收补齐（DEV，2026-12-19）
```

## E2 — 锚点

### 支持 B（当前有效契约、无新决策、风险已登记）

- **D-030 仍 accepted 且零分配是硬契约**：`docs/decisions/D-030.md:4`（accepted，REVIEW 签收）、
  `docs/decisions/D-030.md:29`–`:31`（「零分配…不 `malloc`，不复制缓冲区」）、
  `docs/decisions/D-030.md:59`（契约表：分配＝**零分配**；无 `cstr()` / `malloc` / `free` /
  临时缓冲）、`docs/decisions/D-030.md:115`（LANG-35 errata：「仍是零堆分配——格式串视图是
  栈上 C99 VLA，`cstr()` / `malloc` / `free` 不出现」）。
- **D-036 把 `ct_str_emit` 的 C99 VLA 写入冻结契约**：`docs/decisions/D-036.md:4`（accepted）、
  `docs/decisions/D-036.md:150`–`:156`（唯一基座）、`docs/decisions/D-036.md:182`
  （合并写调用方缓冲 / 分配会「改所有权/零分配契约，违反 D-013 / D-030」）、
  `docs/decisions/D-036.md:200`–`:203`（D-030 §4 判据「改写…不改其意图」，「零堆分配、只有
  一处缓冲/stdout/错误处理」判据不变）、`docs/decisions/D-036.md:250`（冻结签名表：
  「`fmt[0..n)` 构 NUL 终止栈视图（C99 VLA）」）、`docs/decisions/D-036.md:278`
  （D-030 关系：入口与字节契约不变）。
- **D-036 之后仍有 accepted 决策保持栈视图**：`docs/decisions/D-039.md:4`（accepted）、
  `docs/decisions/D-039.md:30`–`:31`（格式通道「构造栈上 NUL 视图后调用唯一内核
  `ct_str_emit`」）、`docs/decisions/D-039.md:38`（「不改契约面」）、
  `docs/decisions/D-039.md:51`（32 KB 阈值「只属于格式通道」）。
- **A 的授权来源 SH-192 只是 open/P3 backlog**：`issues/selfhost/sh192-codegen-hygiene-backlog.md:7`
  （状态 **open**）、`:6`（严重度 **P3（不急）**）、`:9`（窗口 **04-27～05-08**，未来）、
  `:26`（VLA 条目用「**宜** 1 KiB 栈 + malloc 回退」）、`:35`–`:38`（验收四条不含 VLA /
  heap 字样）、`:43`（2026-12-27 处置记录明说 VLA「不动，卡片保持 open」）。
- **D-098 只排期，不裁定 heap**：`docs/decisions/D-098.md:15`–`:16`（pass-3 新发现一律等 OO
  S4–S7 后再排；新卡窗口记 S7 后队列）、`docs/decisions/D-098.md:27`（P3 三项「并入
  SH-192 backlog」；**没有**授权改运行时）。
- **当前 `ct_str_emit` 的大 VLA 分支没有生产调用者**：`lib/core/Str.shim.h:60`（cap 32768）、
  `lib/core/Str.shim.h:139`（`C99 VLA, no heap`）、`lib/core/Str.shim.h:145`（内核）、
  `lib/core/Str.shim.h:154`–`:160`（≥cap 走 raw `fwrite`，否则 VLA）、
  `lib/core/Str.shim.h:180`（唯一调用点：`ct_str_emit("%.*s", 3, ap, newline)`，n 是常量 3）、
  `selfhost/ct-ast/grammar/Expr.h.ct:1258`（发射器只 intern `ct_str_emit_raw`）；
  另有 `test/ast/lang35_print.sh:446`–`:451`（SH-165 之后「no longer a … boundary at 32768 on a
  user path」）。
- **零堆断言在门禁里**：`test/ast/lang30_print.sh:83`（`ct_str_emit` 体不得出现
  `malloc(` / `free(`）、`test/ast/lang30_print.sh:84`（`ok "shared kernel: one vfprintf, stack
  view, no heap allocator"`）。
- **规范仍写栈 VLA / 零分配**：`docs/language-spec.md:4349`（数据通道不分配）、
  `docs/language-spec.en.md:5311`（「The format view is a stack VLA, not `malloc`」；英文为
  informative，见 `AGENTS.md:604`，但方向上与 D-030 / D-036 一致）。
- **SH-155 OOM 契约尚需表格与夹具**：`issues/selfhost/sh155-oom-policy.md:7`（verified）、
  `:32`（统一策略：可恢复返回空句柄或明确 abort）、`:36`（验收）、`:40`（不改变正常路径）、
  `:303`（core owning 句柄 OOM 统一 abort 的验收补齐）。

### 不利于己方（必须记录）

- `issues/selfhost/sh192-codegen-hygiene-backlog.md:26` 明确把 32 KiB C99 VLA 记为
  `-Wvla`/MSVC/小栈目标不兼容，并给出「宜 1 KiB 栈 + malloc 回退」；`docs/decisions/D-098.md:27`
  是 accepted 决策且把该项并入 SH-192。这是 A 最接近「授权」的来源。
- `issues/selfhost/sh192-codegen-hygiene-backlog.md:38` 验收含「非 GNU 严格编译路径可编译」。
  VLA 构造本身（即使 n=3、即使没有 32 KiB 栈）仍会被 MSVC / `__STDC_NO_VLA__` 拒绝；B 不能
  声称该风险已经闭合。
- accepted 决策可经 errata 改写有先例：`docs/decisions/D-030.md:98`–`:124`（§8 LANG-35 errata）、
  `docs/decisions/D-036.md:197`–`:204`（D6 改写 D-030 §4 判据）。所以 A「修订/勘误」在流程上
  不是不可能——B 的反对理由只能是「尚无该决策 + 违反零堆意图」，不能是「ADR 不可改」。
- `docs/decisions/D-039.md:51` 仍保留 32 KB 格式通道阈值（当时有 `Str/String.printf` 路径）；
  虽然 SH-165 已撤掉该用户路径，但规范/决策文本尚未按新事实全部收口，A 可以据此主张文档漂移
  本身需要清理——这削弱 B「现状完全干净」的说法。

## E3 — 可证伪预测

1. **J-1**：在本轮结束前，`grep -rln "VLA" docs/decisions/` 仍只有 `D-030.md`、`D-036.md`；
   不会出现任何 accepted 决策/errata 明确授权 `ct_str_emit` 用堆回退。若出现一份有签收的
   决策/errata，B 的 J-1 即失分。
2. **J-2**：SH-192 的 VLA 条目保持 open、P3，且没有被改写成「实施 D-xxx」的决策；D-036
   §4.1 的冻结签名未改。若 DEV 能引用 owner/REVIEW/EDITOR 签收的「`ct_str_emit` 改堆」决策，
   B 的 J-2 即失分。
3. **可达性**：`grep -rn "ct_str_emit(" lib selfhost --include=*.ct --include=*.h --include=*.c`
   仍只命中 `lib/core/Str.shim.h:78/145/180`；`ct_str_emit_raw` 传给内核的 n 仍是
   `sizeof("%.*s")-1 = 3`，生成用户代码里的 VLA 是 `char view[4]`。若出现任何生成路径把运行时
   n ≥ 1024 传给内核，B「32 KiB 栈风险在用户路径不可达」的断言即失分。
4. **A 落地会先红**：若 A 在 `ct_str_emit` 体内引入 `malloc`/`free` 并保留 `test/ast/lang30_print.sh:83`
   的原断言，`bash test/ast/lang30_print.sh` 必红于「shared kernel definitions」；若 A 落地后该
   断言仍绿，说明 A 没有真正改运行时。A 必须同时改该断言与 `test/goldens/ast/38_error_try.c`
   的嵌入体（`:973`–`:1000`）。
5. **J-3**：若 A 只写「malloc 回退」而不写 malloc 返回 NULL 时的行为、不新增 OOM 行为表行、
   不新增注入夹具，则与 SH-155 的 verified 验收（`issues/selfhost/sh155-oom-policy.md:32`、
   `:36`、`:303`）对不上；对 `ct_str_emit` 注入 OOM 时会出现 SIGABRT 或未检查的空指针。
   A 若给出上述闭合材料，本预测反转。
6. **动机可证伪**：A 若以「用户可触发 32 KiB 栈溢出」为由，必须给出一个 `ct build` 夹具，
   产出的 C 直接以运行时 n ≥ 1024 调用 `ct_str_emit`；给不出则该动机在 HEAD 不成立（SH-165
   已删运行时格式化 receiver）。

## E4 — 代价量化

### A（改 heap fallback）最小代价

- **源码**：1 个运行时文件 `lib/core/Str.shim.h`；改动内核 `:145`–`:165` 与伴随注释
  `:54`–`:60`、`:136`–`:144`（约 20–30 行）。这是唯一被 `lang30` 断言为「no heap allocator」的
  函数。
- **决策**：2 份 accepted ADR 必须修订/勘误：`docs/decisions/D-030.md`（REVIEW 签收）与
  `docs/decisions/D-036.md`（EDITOR 签收）；A 自己的方案 A 也写了「D-030/D-036 的修订/勘误」。
  需要新的签收与回滚记录，不能由实现提交自签。
- **金样**：`test/goldens/ast/38_error_try.c` 是唯一嵌入完整内核体的 golden（`:973`–`:1000`）；
  `CT_STR_EMIT_STACK_CAP` 出现在 3 个 golden 中（`test/goldens/ast/38_error_try.c`、
  `test/goldens/codegen/match_adt.c`、`test/goldens/codegen/greeter.c`），需重钉。
- **门禁脚本**：`test/ast/lang30_print.sh:83` 的「ct_str_emit 无 malloc/free」断言必须放宽；
  `test/ast/lang35_print.sh:96`–`:99`（签名）与 `:470`–`:479`（cap / raw 路径）需要跟着改。
- **文档**：zh spec §4.78（`docs/language-spec.md:4349` 一带）与 en（`:5311`）；`git grep -l
  "VLA" -- docs` 有 13 个文件提到 VLA，至少需逐个判定是否受影响。
- **OOM 面**：按 SH-155 需加：行为表行（malloc NULL 时 abort / 降级 / 返回什么）+ 至少一个
  OOM 注入夹具；A 的方案文本没有这些，等于 J-3 未闭合。
- **影响门禁**：`lang30_print`、`lang35_print`、`check-goldens-ast`、`check-ast`、`check-docs`；
  seed 不受影响（`docs/decisions/D-030.md:88`–`:89`：`lib/core` 不进 seed 编译器闭包）。
- **回退**：运行时与 golden/test 可单提交 revert；但已改的 accepted ADR 需要第二次决策/errata
  才能还原，回退步骤因此从「1 次 revert」变成「revert 实现 + 撤销决策修订」，且签名历史
  不能简单抹掉。

### B（维持 + 登记 + 等待决策）代价

- **源码 / 测试 / golden / ADR**：0 文件改动；本文件之外只需在 SH-192 卡把 VLA 条目注明
  「需新决策（新 ADR），本轮不改」并保持 open（`issues/selfhost/sh192-codegen-hygiene-backlog.md:43`
  的既有处置记录已写 VLA 不动、卡片保持 open）。
- **影响门禁**：无；`lang30_print` / `lang35_print` / `check-ast` / `check-seed` / `check-docs`
  均不需改。回退：无。
- **残余风险（必须计入，不谎称闭合）**：VLA 构造仍在（n=3 也触发 `-Wvla` / MSVC）；用户路径
  的 32 KiB 大 VLA 已因 SH-165 不可达；cap 32768 仍在 `lib/core/Str.shim.h:60`；风险登记在
  `issues/selfhost/sh192-codegen-hygiene-backlog.md:26` 与 `:37`–`:38`。排期文本有两处口径
  （卡面 `:9` 的 04-27～05-08 与 `docs/decisions/D-098.md:15`–`:16` 的 S7 后 2027-07-06 起），
  应由 owner/EDITOR 对齐；无论哪一处，都不是当前 2026-12-27 的轮次。
- **边际**：B 把「是否牺牲零堆契约」推迟到有 OOM 契约、有签名的新决策时一起付；若新决策选择
  heap fallback，届时仍要付 A 的上述全部代价，只是多了正确授权与失败面定义，不会更便宜——
  这是 B 的代价，但比现在无授权改运行时省掉一次「改已接受契约」的程序成本。

## E5 — 对 A 最强论点的 steelman 与回应

A 的原文（`claim.md` 本轮尚未生成，以下取自 `battle/sh192-vla-policy/question.md:17` 与源文档）：

> 方案 A（DEV/主张）：按 SH-192 卡改 stack(1KiB)+malloc fallback；同步约定、D-030/D-036 的
> 修订/勘误与 specs/goldens。

> ②`Str.shim.h:159` 32 KiB C99 VLA（`-Wvla`/MSVC/小栈目标不兼容，宜 1 KiB 栈 + malloc 回退）
> —— `issues/selfhost/sh192-codegen-hygiene-backlog.md:26`

> 5. **P3 三项（F-12/F-13/F-14）并入 [SH-192] backlog** —— `docs/decisions/D-098.md:27`
> （accepted，USER 2026-12-13）

**A 的最强 steelman**：

1. D-098 是 D-036 之后被 USER 接受的新处置，它把 VLA 明确记为可移植性缺陷并排入 backlog；
   按时间线这是晚于 D-036 的书面记录，不能装作不存在。
2. D-030 自己已有 §8 errata 被 LANG-35 改写，D-036 也改写了 D-030 §4 判据；说明 accepted
   契约可以经勘误演进，零堆不是不可触碰的教条。
3. C99 的 VLA 是 C11 的可选特性（`__STDC_NO_VLA__`）；MSVC 不支持 VLA。即使 n=3，只要生成 C
   里出现 `char view[n + 1]`，严格非 GNU 路径就编译不过；SH-192 的验收正要求「非 GNU 严格
   编译路径可编译」。这是生成代码 hygiene 的真实收益。
4. SH-155 已把 core owning 句柄的 OOM 统一为 abort 并给出了注入夹具的先例；heap fallback 的
   OOM 失败面已有现成协议可套用，不是不可解。

**回应**：

1. D-098 是**排期与 backlog 处置**，不是运行时契约决策：`:27` 只写「并入 SH-192 backlog」，
   `:15`–`:16` 把所有 pass-3 新发现推迟到 OO S4–S7 之后；它没有改写 D-036 §4.1 的冻结签名，
   也没有在 D-030 §3 的「分配＝零分配」上加例外。SH-192 自身 open、P3，条目用「宜」，
   验收 `:35`–`:38` 不含 VLA/heap。按 D-030（REVIEW 签收）/ D-036（EDITOR 签收 + §10）的
   治理，改契约要同一层级的决策与签收；A 自己的文本也承认这是「修订/勘误」而非修 bug。
   A 可以主张「`-Wvla` 是 bug」，但那是新判据，不是依据 D-098 的既有授权。
2. 先前的 errata 恰恰都显式保留了零堆：`D-036:203` 写「零堆分配…判据不变」，
   `D-030:115` 写「仍是零堆分配——…栈上 C99 VLA」。它们改的是入口/字节/探针位置，不是
   「分配」这一项。若要把「分配」从零改为堆，那是新决策，不是「勘误不改意图」。
3. 把 A 的两部分拆开看：「32 KiB 栈」在 HEAD 的用户路径已经不成立——SH-165 撤掉运行时格式化
   receiver（`test/ast/lang35_print.sh:446`–`:451`），发射器只 intern `ct_str_emit_raw`
   （`selfhost/ct-ast/grammar/Expr.h.ct:1258`），内核只被 raw 以常量 n=3 调用
   （`lib/core/Str.shim.h:180`）。A 剩下的真实论点是「VLA **构造**本身」；这一点 B 承认存在
   （`issues/selfhost/sh192-codegen-hygiene-backlog.md:38` 的验收），但 B 主张它已被登记、
   且有 cap 与 n=3 的边界，应交给新决策去权衡「MSVC/C11 可移植性 vs 零堆契约 vs OOM 失败面」，
   而不是在本轮由 hygiene 切片单方面改运行时。B 不声称风险闭合。
4. SH-155 的协议是给「core owning 容器/字符串 API」的：要求统一 OOM 行为表、注入夹具、
   不改正常路径（`issues/selfhost/sh155-oom-policy.md:32`、`:36`、`:40`、`:303`）。
   `ct_str_emit` 是 `void` stdout sink，契约是「写入结果忽略、错误出口另立」
   （`docs/decisions/D-030.md:23`、`:58`；`docs/language-spec.md:4350`–`:4351`）。加 `malloc`
   会为它新增一个失败点，而 A 没有写出 malloc 返回 NULL 时是 abort、raw 回退还是什么都不写，
   也没有对应夹具；`test/ast/lang30_print.sh:83` 还明确禁止内核出现 `malloc` / `free`。
   所以 SH-155 只能说明「将来要做，需要先定失败面」，不能说明「现在可以不改契约直接做」。

**B 的认输条件**：若 A 能给出（a）owner/REVIEW/EDITOR 签收的 accepted 新 ADR/errata，明确把
`ct_str_emit` 的分配从零堆改为「1 KiB 栈 + malloc 回退」并保留其余签名；（b）SH-155 要求的
malloc-NULL 行为表 + 注入夹具；（c）`test/ast/lang30_print.sh:83` 与 `38_error_try.c` 的配套断言/金样
更新；（d）可复跑的 `ct build` 夹具证明非 GNU 路径确实从红转绿；（e）回滚与签收记录，则 B
撤回反对。

## A 的失效条件（逐条，对应 J-1…J-4）

1. **J-1 失效（无契约变更授权）**：D-030 / D-036 仍 accepted；在 D-036 之后没有以 owner /
   REVIEW / EDITOR 签收的 accepted 决策或 errata 明确取消 `ct_str_emit` 的零堆 + 栈 VLA。
   D-039（此后 accepted）仍写栈视图。A 若拿不出这一条，直接违反 D-030:59 / D-036:250。
2. **J-2 失效（把 backlog 当决策）**：SH-192 是 open/P3 卡，VLA 条目是「宜」的修复建议，
   验收不含 heap；D-098:27 只是「并入 backlog」，D-098:15–16 还把它推迟到 OO S4–S7 之后，
   卡面窗口是 2027-04-27～05-08。A 不能把「排期」写成「授权」。
3. **J-3 失效（失败面/测试不闭合）**：A 的 heap fallback 没有定义 malloc 返回 NULL 时的行为，
   没有 SH-155 要求的统一 OOM 行为表与注入夹具，也没有同步 `test/ast/lang30_print.sh:83`
   的「内核不得 `malloc` / `free`」断言与 `test/goldens/ast/38_error_try.c:973`–`:1000`
   的嵌入体；若 A 落地而上述任一仍按旧口径，J-3 不成立。
4. **J-4 失效（风险可在不改运行时前登记）**：VLA 风险已在 SH-192:26 / :37–:38 登记；
   `CT_STR_EMIT_STACK_CAP` 已在 `lib/core/Str.shim.h:60`；生产调用只剩 raw 的常量 n=3
   （`lib/core/Str.shim.h:180`）；用户路径 32 KiB 边界已由 SH-165 移除
   （`test/ast/lang35_print.sh:446`–`:451`）。A 若提不出「不引入 heap 就无法登记/隔离」的
   证据，J-4 的可移植性理由不足以支撑本轮改运行时。
5. **治理失效**：A 若在未获新签收的情况下改 `docs/decisions/D-030.md` / `D-036.md` 或同步
   spec / golden，属于改已接受契约；A 的文本自己写了「修订/勘误」，那就必须先有决策，不是
   先改再补。
6. **证据失效**：A 若不能给出改动文件数/行数、影响门禁、回退步骤三项（§7.7 E4），或不能用
   §7.7 E1 的命令复现「32 KiB 用户路径」风险，则其主张不满足举证规格。

## B 自身的失分条件（对称，便于 EDITOR 判）

1. 出现任何 accepted、带签收的决策/errata 明确允许 `ct_str_emit` heap fallback → B 的 J-1/J-2
   同时失分（此时 B 应让位于 A）。
2. 观测到生成用户代码以运行时 n ≥ 1024 调用 `ct_str_emit`（而不是只有 raw 的常量 3）→ B
   「大 VLA 不可达」的断言失分，J-4 的紧迫性上升。
3. MSVC / `__STDC_NO_VLA__` / 小栈目标被升级为当前支持目标，且 SH-192 的窗口到期时仍无任何
   决策 → B 的「登记并等待」会变成拖延，不能继续用「等新决策」挡。
4. `claim.md` 若在后续轮次提出更强的「不引入 heap 就无法通过验收」的证据（例如某个非 GNU
   严格编译门禁本轮就要求绿），B 必须重开 J-4，不能只重复「风险已登记」。

## 结论

- 对 A：J-1 无新决策、J-2 把 backlog 当授权、J-3 OOM/测试未闭合、J-4 风险已可登记；本轮
  不应以 heap fallback 改运行时。A 需要新 ADR（不是勘误）与完整失败面，才有资格改 D-030 /
  D-036。
- 对 B：D-030 / D-036 仍是有效契约；维持零堆 C99 VLA，SH-192 的 VLA 条目登记为「需新决策」、
  保持 open，等 owner/EDITOR 决策。B 同时承认 VLA **构造**的 `-Wvla`/MSVC 残余风险未闭合，
  不把它谎报成绿。
- 建议 EDITOR：本轮判 A 的「按 SH-192 改 heap fallback」不成立；D-030 / D-036 不作修订；
  SH-192 的 VLA 项按「新决策」重新入队（不删除、不假装完成）。
