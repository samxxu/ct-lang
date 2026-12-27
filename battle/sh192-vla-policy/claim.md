# battle/sh192-vla-policy · 主张席（DEV）claim

- 立场：**方案 A**（SH-192 卡方向：`ct_str_emit` 的格式视图改为 1 KiB 栈 + `malloc` 回退，并同步 ADR 勘误 / spec / 夹具 / re-pin）。
- 基线：`83f4cd57d`（2026-12-27）；工具：Apple clang 21.0.0（`cc`）。
- 提议 A 的**最窄形态**（先冻住，避免范围膨胀）：
  1. 保留 `CT_STR_EMIT_STACK_CAP 32768` 与“`n >= 32768` 写 raw bytes、不解析 `%`”的既有语义（`test/ast/lang35_print.sh` J8 与 EN spec 的边界继续成立）；
  2. `0 <= n < 32768`：`n < 1024` 用 `char view[1024]`；`1024 <= n < 32768` 用 `malloc((size_t)n + 1)`，`NULL` → `abort()`（SH-155 已定 core OOM 统一 abort），`vfprintf` 后 `free`；
  3. **`print` / `println` 数据通道一字不动**（仍是 `fwrite` + `fputc`、零堆分配）；不改签名、ABI、`--emit-map`、导出符号、版本号、seed；
  4. A 若获判，则 D-030 / D-036 / D-039 **追加 errata**（不是悄悄改决定），spec 中英文同步，`lang30_print.sh` 的「sink 无 malloc」判据改写，`p85_corpus_sha.tsv` 重钉。
- 一句话：**被解除的不是“数据通道零分配”，而是已被 D-039/SH-165 降为内部 sink 的格式视图在 1 KiB..32 KiB 段的栈实现；该段从生成 C 不可达（调用点恒为 `n=4`）。**

## 逐条判据

| ID | 本席回答 |
| --- | --- |
| J-1 | D-030/D-036 的**数据通道零堆**仍是有效硬契约，A 不动它。D-030 §8:115、D-036 D6:203 的“格式视图 = 栈上 C99 VLA”是当时格式内核的实现描述；D-039（accepted，2026-12-04）把通道拆开并只保留格式通道的阈值；SH-165（2026-12-17 verified）/2026-12-19 USER 决定删除 `Str.printf` / `String.printf` 成员后，当前**主规范** zh §4.78 已不再写 VLA（见 E1 的空 grep），只写“数据通道不分配 / `ct_str_emit` 是低层 sink”（`docs/language-spec.md:4335,4349`）。EN mirror 的 `:5311` 是未同步的旧文。无任何后继决定豁免 VLA；因此要改就必须走 **errata/新判决**——本 battle（B-5，EDITOR 裁判）正是该判决场，A 的交付里显式含三条 errata。 |
| J-2 | SH-192 卡本身是 `open` 的 P3 backlog，措辞是“宜 1 KiB 栈 + malloc 回退”（`issues/selfhost/sh192-codegen-hygiene-backlog.md:26`），**不单独构成改 accepted ADR 的授权**——这是 B 正确之处。授权链是：D-098（accepted 2026-12-13，USER 签收；`:6,:27` 把 pass-3 F-12/F-13/F-14 并入 SH-192 并给窗口）+ 本 battle 的 B-5 用户触发（`question.md:4,23`）；若 EDITOR 判 A，判决 + 三条 errata 才是契约变更的正式形式（先例：D-030 §8、D-036 §11 就是这么做的）。 |
| J-3 | 失败面可闭合：`docs/memory-model.md:93` 规定 core 分配失败**必须** abort；`:103` 给出 `ct_str_alloc` 等的 abort 表；`test/memory/sh155_oom/run.sh` 已有 `-Dmalloc=ct_oom_malloc` 注入框架。A 只需在 §5 OOM 表增一行（格式视图回退），并加一条“1 KiB..32 KiB 直调 `ct_str_emit` 注入失败 → SIGABRT(134)”的探针；不新增 `Result`/`Option` 变体。**必须同步改**的旧判据是 `test/ast/lang30_print.sh:83`（sink 无 malloc/free）与 D-030 §4 机械判据 2，否则必红。 |
| J-4 | 不采 A 的代价是残余风险无处登记：当前 `cc -std=c99 -Wvla -Werror` 编任何包含 shim 的 TU 都**硬失败**（E1），而 `lib/core/Str.h.ct:25` 让所有 `Str` 消费者都包含它；SH-192 验收明写“非 GNU 严格编译路径可编译”（卡 `:38`）。B 若胜，只能在 SH-192 里登记永久的 `-Wvla` 豁免/把 VLA 改成“不实施项”，并改验收口径——这比 A 的 ~15 行运行时改动更重。 |

## E1 · 可复制命令 + 原始输出

```console
$ cd /Users/samxx/dsh-ws/ct-lang
$ git rev-parse --short HEAD
83f4cd57d
$ grep -n 'CT_STR_EMIT_STACK_CAP\|char view\[n + 1\]' lib/core/Str.shim.h
60:#define CT_STR_EMIT_STACK_CAP 32768
143:   `CT_STR_EMIT_STACK_CAP` bytes or longer is written as raw bytes instead
154:    if (n >= CT_STR_EMIT_STACK_CAP) {
159:        char view[n + 1];
$ grep -rn 'ct_str_emit_raw\|ct_str_emit(' selfhost lib/core --include='*.ct' --include='*.h' | head -30
selfhost/ct-ast/grammar/Expr.h.ct:897:/* LANG-32 F1: one raw segment write, `ct_str_emit_raw(newline, len, ptr)`.
selfhost/ct-ast/grammar/Expr.h.ct:1258:        (*h_expr->wire.arena->node(call)).text2 = source::InternNs::intern("ct_str_emit_raw");
lib/core/Str.shim.h:14: * the compiler's raw template adapter `ct_str_emit_raw` (constant `"%.*s"`,
lib/core/Str.shim.h:78:static void ct_str_emit(const char *fmt, int n, va_list ap, int newline) __attribute__((unused));
lib/core/Str.shim.h:79:static void ct_str_emit_raw(int newline, ...) __attribute__((unused));
lib/core/Str.shim.h:145:static inline void ct_str_emit(const char *fmt, int n, va_list ap, int newline)
lib/core/Str.shim.h:170:   variadic tail (the call site spells `ct_str_emit_raw(newline, n, s)`), so
lib/core/Str.shim.h:175:static inline void ct_str_emit_raw(int newline, ...)
lib/core/Str.shim.h:180:    ct_str_emit("%.*s", (int)(sizeof("%.*s") - 1), ap, newline);
$ git log --format='%h %ad %s' --date=short -1 -- docs/decisions/D-039.md
994b604ef 2026-12-04 lang: split print/println data channel from printf format channel (D-039)
$ git log --format='%h %ad %s' --date=short -1 -- docs/decisions/D-098.md
7c209efdd 2026-12-13 docs(decisions): D-098 sign-off line in gate-expected format — repair commit
```

严格 C99（非 GNU 构造）复现：

```console
$ rm -rf /tmp/sh192vla && mkdir -p /tmp/sh192vla
$ printf '#include "Str.shim.h"\nint main(void){ return 0; }\n' > /tmp/sh192vla/p.c
$ cc -std=c99 -Wall -Wextra -Wvla -Werror -I"$PWD/lib/core" -c /tmp/sh192vla/p.c -o /tmp/sh192vla/p.o
rc=1
```

原始 stderr：

```text
In file included from /tmp/sh192vla/p.c:1:
/Users/samxx/dsh-ws/ct-lang/lib/core/Str.shim.h:159:19: error: variable length array used [-Werror,-Wvla]
  159 |         char view[n + 1];
      |                   ^~~~~
1 error generated.
```

（环境：`cc --version` → `Apple clang version 21.0.0 (clang-2100.4.1.1)`；同一命令去掉 `-Wvla -Werror` 时 `-Wall -Wextra` 无输出，证明失败只由 VLA 触发。）

## E2 · `file:line` 锚点

### 支持己方

| 锚点 | 内容 |
| --- | --- |
| `issues/selfhost/sh192-codegen-hygiene-backlog.md:26` | “②`Str.shim.h:159` 32 KiB C99 VLA（`-Wvla`/MSVC/小栈目标不兼容，**宜 1 KiB 栈 + malloc 回退**）” |
| `issues/selfhost/sh192-codegen-hygiene-backlog.md:38` | 验收：“非 GNU 严格编译路径可编译；seed 两轮逐字节；`check-all` 绿” |
| `docs/decisions/D-098.md:6` / `:27` | D-098 状态 **accepted**；P3 三项（F-12/F-13/F-14）并入 SH-192 backlog |
| `lib/core/Str.shim.h:159` | 实际的 VLA：`char view[n + 1];` |
| `lib/core/Str.shim.h:60` | 阈值 `#define CT_STR_EMIT_STACK_CAP 32768` |
| `lib/core/Str.h.ct:25` | `#include "Str.shim.h"`——每个 `Str` 消费者都会把该 VLA 带进编译单元 |
| `docs/language-spec.md:4335` | “`ct_str_emit_raw` 保留给模板；`ct_str_emit` 是低层 sink，不再是 `Str` / `String` 的用户方法” |
| `docs/language-spec.md:4349` | 当前零分配契约的实际范围：“数据通道不分配；`String` 经 `as_str()` 借用” |
| `docs/decisions/D-039.md:51` | “`Str` / `String.printf` 的 32 KB 阈值只属于格式通道；数据通道没有阈值” |
| `docs/memory-model.md:93` | core 分配失败“**必须** `abort()`；不得返回半初始化句柄” |
| `selfhost/ct-ast/grammar/Expr.h.ct:897` / `:1258` | 生成 C 唯一的 sink 入口是模板适配器 `ct_str_emit_raw` |
| `lib/core/Str.shim.h:180` | `ct_str_emit("%.*s", (int)(sizeof("%.*s") - 1), ap, newline)`——`n` 恒为 **4** |

### 不利于己方（必须计入）

| 锚点 | 内容 |
| --- | --- |
| `docs/decisions/D-030.md:115` | “仍是零堆分配——格式串视图是栈上 C99 VLA，`cstr()` / `malloc` / `free` 不出现” |
| `docs/decisions/D-030.md:59` | 契约表：“分配 \| **零分配**；无 `cstr()` / `malloc` / `free` / 临时缓冲” |
| `docs/decisions/D-036.md:250` | 冻结签名表：“`ct_str_emit` … `fmt[0..n)` 构 NUL 终止栈视图（C99 VLA）” |
| `docs/language-spec.en.md:5311` | “The format view is a stack VLA, not `malloc`” |
| `test/ast/lang30_print.sh:83` | 机械判据：`ct_str_emit` 体内 `! grep -Eq 'malloc\(|free\('` |
| `test/ast/lang35_print.sh:470` / `:476` | 钉死 `CT_STR_EMIT_STACK_CAP 32768` 与 `fwrite(fmt, 1, (size_t)n, stdout)`（A 保留，不受影响） |

## E3 · 可证伪预测

1. **严格 C99 转绿**：若 A 落地，运行 E1 的 `cc -std=c99 -Wall -Wextra -Wvla -Werror ...` 应得到 `rc=0` 且 `grep -c 'char view\[' lib/core/Str.shim.h` 为 `0`；若仍 `rc=1` 或仍有 VLA 声明，则 A 前提不成立。**一次命令可验证。**
2. **旧判据必红（若漏改测试）**：只改 shim 不加改 `test/ast/lang30_print.sh:83` 时，运行 `bash test/ast/lang30_print.sh <ct>` 必报 `bad "shared kernel definitions" "expected one vfprintf and no heap allocator in ct_str_emit"`；若做到“只改 shim、不改测试而 CI 全绿”，则说明该断言未被该套件执行，A 的 E4 门禁表有误。**一次运行可验证。**
3. **生成 C 的 malloc 分支不可达**：因为生成 C 只经 `ct_str_emit_raw` → 常量 `"%.*s"`（`n=4`），A 后任何纯 Ct 程序在 `-Dmalloc=ct_oom_malloc` 注入下仍应 **rc=0、不 SIGABRT**；而一个直接 `#include "Str.shim.h"`、以 `n=2048` 调 `ct_str_emit` 的 C 探针在同样注入下应 **SIGABRT(134)**。若任何纯 Ct 程序在 A 后因格式路径 OOM 而 abort，预测为假（A 扩大了可观察 OOM 面）。**一次注入运行可验证。**
4. **边界语义不动**：A 后 `test/ast/lang35_print.sh` 的 J8 应仍为 `32767` 字节按格式、`32768` 字节 raw 输出（`lang35_print.sh:480-495` 全绿）；若 32767/32768 行为变了，说明 A 越界改了语义，预测为假。

## E4 · 代价量化

**改动文件 / 行数（预计）**

| 文件 | 改动 | 量级 |
| --- | --- | --- |
| `lib/core/Str.shim.h` | `ct_str_emit` 内加 `char view[1024]` 栈路径 + `1024<=n<32768` 的 `malloc`/`abort`/`free`；注释同步 | +10 / −3，约 15 行 |
| `docs/decisions/D-030.md` | 追加 errata：零分配判据限定数据通道；sink 格式视图改为栈+malloc 回退 | +5 行 |
| `docs/decisions/D-036.md` | 追加 errata：§4.1 字段的“C99 VLA”措辞更新，签名不变 | +5 行 |
| `docs/decisions/D-039.md` | 追加 errata：格式通道阈值语义不变，只改视图分配策略 | +3 行 |
| `docs/language-spec.md` | §4.78 加一句 sink 分配/失败委托 memory-model §5（数据通道零分配句不动） | +2 行 |
| `docs/language-spec.en.md` | 同步旧 VLA 段；同时清理该节仍描述已删除 `Str.printf` / `String.printf` 的陈旧文（该镜像已 lag） | 约 15 行；若整节对齐 zh 约 +60 行（可另切） |
| `docs/memory-model.md` | §5 OOM 表加“格式 sink 回退分配失败 → abort()”一行 | +1 行 |
| `issues/selfhost/sh192-codegen-hygiene-backlog.md` | 追加 VLA 切片处置记录（红/绿证） | +20 行 |
| `test/ast/lang30_print.sh` | 改写 `:83` 的无 malloc/free 判据为“栈优先、仅回退分配、失败 abort” | 约 2–4 行 |
| `test/ast/p192_vla.sh`（新增） | 严格 `-Wvla -Werror` 编译 + 1 KiB/32 KiB 边界 + OOM 注入探针 | 约 80–120 行 |
| `test/probes/p85_corpus_sha.tsv` | shim 文本进了产物，重钉 hash 行 | 上限 95 行（SH-155 时为 64 行） |

合计：**11 个文件，约 180–260 行**，其中运行时 C **≤ 15 行**。`docs/glossary.md` / `stable-subset.md` / `idioms.md` / `guide-for-c-programmers.md` / `std-catalog.md` 的“零堆分配”都只指 `print` / `println` 数据通道，**A 不改，无需重写**（已逐条核：`docs/glossary.md:115`、`docs/stable-subset.md:51`、`docs/idioms.md:38`）。

**影响门禁**

- `test/ast/lang30_print.sh`：会红 → 必须同提交改写（E3-2）。
- `test/ast/lang35_print.sh`：J8（`:470,:476`）保留 → 预期不变绿；是“未越界”防线。
- 新 `test/ast/p192_vla.sh`：红证在基线（E1 `rc=1`），绿证在 A 提交。
- `test/probes/p85_corpus_sha.tsv`：需重钉；`test/ast/p88_metrics.sh` 预期不变（shim 不在 selfhost 发射计数）。
- `bash selfhost/check-seed.sh`：预期不变——`lib/core` 不在 seed 编译器闭包（D-030:88-89 明写），但按 D-036 §6 门禁仍要跑两轮。
- `CT_C_BOUNDARY=allow bash selfhost/check-goldens-ast.sh`：golden 只含 `#include "Str.shim.h"`/调用名，不含 shim 函数体，预期不变（`test/goldens/ast/38_error_try.c` 只出现调用引用）。
- `test/memory/sh155_oom/run.sh`：加 1 条 sink 回退注入路径（7 → 8）。
- `python3 test/docs/check-docs.py`（+`--selftest`）、`tools/check.sh g1/g6/g7`、`tools/oo-gates.sh`：文档/台账门禁，预期全绿。
- 不受影响：`--emit-map` JSON、`--lib`/`.abi.h`、vtable、版本号、`--freestanding`。

**回退步骤**

1. 首选**单提交**：`git revert <A 提交 sha>`。shim 为 `static inline`、header-only，无导出符号/ABI；seed、tag、版本号、golden、map 均未动，revert 后回到 `83f4cd57d` 的字节一致状态。
2. 若拆成多提交（运行时 / 文档+re-pin / 新探针），**按新→旧逆序** revert；顺序关键：**不要把放宽 `lang30_print.sh:83` 的测试提交先于 shim 回退**，否则断言会对着仍含 `malloc` 的 shim 变红。
3. 回退后需清构建缓存/重跑 `check-seed`，因为 shim 文本会进入生成物（缓存键随生成 C 变）；`p85_corpus_sha.tsv` 随回退恢复原钉。

## E5 · 对方案 B 最强论点的 steelman 回应

**对方原话（按 `question.md` 与本仓 accepted 文本）**：

> “D-030/D-036（accepted）明确以「零堆分配 / 栈上 C99 VLA」为设计判据……”（`question.md:15`）
>
> “方案 B（REV/反对）：D-030/D-036 仍是有效契约，维持零堆 VLA；SH-192 的 VLA 改成不实施项或需新决策，不在本轮强行改。”（`question.md:18`）
>
> 最强文本锚点：`docs/decisions/D-036.md:250` “`ct_str_emit` … `fmt[0..n)` 构 NUL 终止栈视图（C99 VLA）”；`docs/language-spec.en.md:5311` “The format view is a stack VLA, not `malloc`”。

**Steelman（对方最强形态）**：三条 accepted ADR 连续选择了“栈上 VLA、零堆”，不是笔误；一个 P3 backlog 卡的“宜”不能推翻 accepted 契约；改运行时零分配会引入新的 OOM 失败模式与堆生命周期，且 `SH-165` 之后该 VLA 只在常量 `n=4` 的 sink 上出现，风险是理论的，不值得为它动契约——真要做也应等 D-098 的窗口（S7 后）并以新 ADR 立，而不是在 P3 顺手改。

**回应（逐条，且承认对方对的部分）**：

1. **程序上对方对，结论上不冲突。** REV 对“backlog 卡不能改 accepted ADR”的坚持，我不反对：本席不主张仅凭 SH-192 就改契约。A 的交付物本身包含 D-030/D-036/D-039 三条 errata，并且把决定权交给本 battle 的 EDITOR 判决（B-5 用户触发，`question.md:4,23`）；errata 是本仓的既有先例（D-030 §8、D-036 §11），不是绕过。对方要求“需新决策”——A 就是把这个决定显式化，而不是隐含。
2. **“零堆契约”的当前实际范围已被后续决定收窄为数据通道。** D-039（accepted，2026-12-04）把 `print/println` 拆成数据通道；SH-165（2026-12-17 verified）与 2026-12-19 USER 决定删除 `Str.printf` / `String.printf`（当前主规范 `docs/language-spec.md:4288-4291`）；现在主规范只说“数据通道不分配 / `ct_str_emit` 是低层 sink”（`:4335,4349`），§4.78 已无 VLA 字样（E1 的 `grep -n VLA docs/language-spec.md` 仅剩数组语法两处）。所以 A 不碰任何用户可见的零分配承诺；要改的只是**旧 ADR 里对内部 sink 的实现描述**。对方引的 `language-spec.en.md:5311` 与 zh 主规范不同步，本身就是该清理债务的一部分；D-036:250 的“冻结签名”是签名冻结，A 不改签名，只有第三列的实现句需要 errata。
3. **可用不可达性把“引入 OOM 模式”的代价压到近零。** 生成 C 的唯一入口是 `Expr.h.ct:1258` 发射的 `ct_str_emit_raw`，它在 `Str.shim.h:180` 用**常量** `"%.*s"`（`n=4`）调用 sink；因此 `1024<=n<32768` 的 heap 分支对任何纯 Ct 程序**静态不可达**（E1 的调用链）。A 新增的 `abort()` 只作用于直调 shim 的 C 互操作/探针，不会进入普通程序；这由 E3-3 的注入预测钉住。相应地，对方说“风险只是理论的”——**是**，但 A 要消除的也是同一个理论风险：`-Wvla -Werror` 在包含 `Str.h.ct:25` 的每个 TU 上**实际失败**（E1），这是卡验收 `:38` 的硬条件，不是理论。
4. **失败语义上 A 严格优于现状。** 现状对 32 KiB 以内的 VLA 没有失败契约：线程/小栈目标上是未定义或 SIGSEGV，无诊断；A 把它换成 SH-155 已签收的 core OOM 语义——`abort()`（`docs/memory-model.md:93,103`），并可用既有 `-Dmalloc=ct_oom_malloc` 夹具一次验证（E3-3）。用一个“已定义、可测试、与全库一致”的失败替换“未定义、不可测试”的失败，是净收益；也符合卡的验收“不静默产生半初始化对象”。
5. **“等窗口”不能关闭 SH-192。** D-098 把三项并入 SH-192 并给了窗口，A 不改窗口/不追加实现面；但 SH-192 的验收含“非 GNU 严格编译路径可编译”，VLA 不除就永远满足不了；同时卡内其他 hygiene（attribute 宏化等）正在逐切片清，VLA 留着会让整卡无法关闭。若判 B，请明写“VLA 永久豁免 + 从验收删去非 GNU 严格路径”，这是 B 的显式代价；本席认为用 ~15 行运行时 + 三条 errata 换掉它更便宜。
6. **对“1 KiB 栈 + malloc 回退”本身的 steelman 让步**：我接受对方“这不是免费”的指出，故 A 设三道护栏——(a) 数据通道零改动；(b) 保留 32768 raw 边界与全部既有字节语义（`lang35_print.sh` J8）；(c) heap 只覆盖直调 sink 的 1 KiB..32 KiB 段，生成 C 不可达。若 EDITOR 判 A，这三点写进 errata 与验收，任何一条不成立即视为 A 实施偏差、按 E3 判红。

## 主张席结论

判 **A**：以本 battle 判决 + D-030/D-036/D-039 三条 errata，按 SH-192 方向把 `Str.shim.h` 的 32 KiB 栈 VLA 改为“1 KiB 栈 + `malloc` 回退（失败 `abort()`）”，保留 32768 raw 边界与数据通道零分配；同步改 spec/EN、`lang30_print.sh:83`、`p85_corpus_sha`，新增严格 C99 与 OOM 注入探针。若 EDITOR 认为改动 accepted ADR 只能走新 ADR，本席接受“判决 + errata”作为该新决定的最小形式，并请把该程序要求写入 verdict 以免下一轮再争。
