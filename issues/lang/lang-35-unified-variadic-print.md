# LANG-35 · 三种字符串类型的 `print()` / `println()` 统一为变参透传

| 项 | 值 |
| --- | --- |
| 模块 | lib/core（`Str` / `String` / `CharStr`） |
| 定性 | 能力增量（打印签名统一）+ 行为对齐 |
| 严重度 | **High**（决定 C 风格格式化能否写；影响三个核心类型的打印契约） |
| 锚点 | 2026-11-29（所有者两次更正后的最终口径） |
| 依据 | 所有者 2026-11-29：`String` / `Str` / `CharStr` **都要有** `print()` / `println()`，**行为完全一致**，**同样都是可变参数**，是**系统 IO 默认 print 的透传** |
| 状态 | verified |
| 处置证据 | S1–S4 / F1 / F9 红绿提交（当前分支 `issue/lang35edit`：`5f4ac10f`…`a8182cc6`，逐片见 §7.9）；三份 REV 报告 [`rev`](../../docs/reviews/2026-11-29-lang35-rev.md)（`451f5fdc`）/ [`rev2`](../../docs/reviews/2026-11-29-lang35-rev2.md)（`21d46e49`）/ [`rev3`](../../docs/reviews/2026-11-29-lang35-rev3.md)（`75b489e2`，判 **S1–S4 verified、LANG-35 可 closed**）；门禁 `check-all: OK (8 hard gates green)`、`lang35_print` 16 checks、p88 `emitted_after=101379`、g1/g6/g8 全 OK（§7.9 门禁末行）；**S1a 长串阈值 32 KB**（所有者 2026-11-30 裁定方案 B，`CT_STR_EMIT_STACK_CAP=32768`，J8 四条、`lang35_print` 20 checks、spec/tutorial 已写明，见 §7.12）；**闭环签收**（EDITOR 2026-11-29，见 §7.11） |
| 负责人 | DEV（实施）；REVIEW（复核）；REQ（验收） |
| 交付窗口 | **v1.2.0（tag 前）**——所有者 2026-11-29 明确纳入本窗口 |

## 1 最终口径（所有者原话，不得改写）

1. `String`、`Str`、`CharStr` 三者的 `print()` / `println()` **全部存在**；
2. 三者签名**都是可变参数**：`void print(...)` / `void println(...)`；
3. 三者**行为完全一致**：同一格式串 + 同一组实参 → 输出逐字节相同；
4. 实现是**系统 IO 默认 print 的透传**：不在三种类型里各写一套输出逻辑，统一落到
   `vfprintf(stdout, …)` / `vprintf(…)`，`printf` 语义原样透传；
5. 实参数量与类型的检查责任在调用方（与 `V` 的变参段一致，只保留一条 warn）。

## 2 现状（实测，2026-11-29）

| 类型 | 声明 | 实参 | 结果 |
| --- | --- | --- | --- |
| `CharStr`（`char *`） | `lib/core/CharStr.m.ct:56-57` `void print(); void println();` | 零参 | `"…%s…".println("Tom", 31)` → `arity mismatch: 'println' takes 0 argument(s), 3 given` |
| `Str` | `lib/core/Str.h.ct:140/146` `pub void print() / println()` | 零参 | 同上 |
| `String` | `lib/core/String.h.ct:131/136` 同上 | 零参 | 同上 |

即：三种类型**都不接受额外实参**，`%s` / `%d` 写法全部不可用。

## 3 实施要求

### S1 · 统一底层（一份实现）

在 `lib/core/Str.shim.h` 增加**唯一一个**输出内核，三者都走它：

```c
static inline void ct_str_emit(const char *fmt, int n, va_list ap, int newline);
```

- `fmt` / `n` 是**格式串**（长度前缀类型直接给指针 + 长度；`char *` 走 `strlen`）；
- 内部先构造以 `\0` 终止的格式串视图（长度前缀类型需要，`char *` 不需要），再 `vfprintf(stdout, fmt, ap)`；
- `newline` 只决定是否追加 `'\n'`；**缓冲、`stdout`、错误处理只有这一处**。

**硬规则（所有者 2026-11-29）**：三类型行为完全一致，因此**底层只有这一套实现**。

- 允许存在 `ct_str_vprint` / `ct_str_vprintln` 这样的**薄转发**（函数体 ≤ 1 行，只调 `ct_str_emit`），也可以不要；
- **禁止**为某个类型另起实现：不得有 `*_cstr_*`、`*_str_*`、`*_string_*` 之类的分类型写函数；
- **删除**旧的四个 plain 变体 `ct_str_print` / `ct_str_println` / `ct_str_print_cstr` / `ct_str_println_cstr`，
  不保留兼容壳（它们就是"第二套实现"）；
- 三个类型的 Ct 方法体里**不得出现任何直接写 stdout 的调用**，只能转进 `ct_str_emit`。

### S1a · 长串阈值（所有者 2026-11-30 选 B，阈值 32 KB）

内核当前把格式串拷到**栈上 VLA**（`char view[n + 1]`），打印多长就占多少栈。为防栈溢出：

| 长度 `n` | 路径 |
| --- | --- |
| `n < 32768` | 现状：栈上 NUL 视图 + `vfprintf(stdout, view, ap)`，**格式解释保留** |
| `n >= 32768` | **不走格式解释**：按原始字节写出（`fwrite(fmt, 1, n, stdout)`），再按 `newline` 补 `'\n'` |

- 阈值常量命名 `CT_STR_EMIT_STACK_CAP`，值 **32768**，写进 `Str.shim.h` 并在 spec 里公开；
- 语义断层必须写进 spec 与 tutorial：**≥ 32 KB 的字符串按数据写出，`%` 不再解析**；
- 阈值以下行为不变（J1–J4 仍成立）；
- 备选未采用：≥ 阈值时堆拷贝后仍 `vfprintf`（保留语义，但引入分配）；如将来要求"无断层"，改这一条即可，不影响其它判据。

### S2 · 三个类型改为变参

| 类型 | 改法 |
| --- | --- |
| `CharStr` | `void print(...)` / `void println(...)`；recipe 原样转发到 `ct_str_emit`（`strlen` 取长度，`newline` 取 0/1） |
| `Str` | `pub void print(...)` / `pub void println(...)`；方法体内 `va_start(ap, self)`，转 `ct_str_emit(self.ptr, self.len, ap, 0/1)` |
| `String` | 同上，转发到 `self.as_str()` 的 `ptr` / `len` |

- 零实参调用必须仍然输出自身（等价 `printf("%s\n", self)`）；
- 不得新增 vtable 槽，不得改 `Str` / `String` 的布局或 `ct_str_*` 既有签名。

### S3 · 一致性与错误面

- 三个类型对同一输入逐字节相同：`%s`、`%d`、`%ld`、`%%`、零实参、含 UTF-8 的串；
- 字符串里的 `%` 会被解释：`"100%".println()` 需写 `"100%%".println()`，三者一致，**必须写进文档**；
- 长度前缀类型含 `\0` 时，作为格式串在 `\0` 处截断（与 `char *` 一致）——这是"行为完全一致"的必然结果，文档要写明。

### S4 · 测试与文档

- 夹具：三类型 × {零参, `%s`, `%d`, `%%`, 多个混合}，逐行比对输出；再加一条"三者输出相同"的对照断言；
- `docs/language-spec.md`：`print` / `println` 章节改写为变参 + 透传语义；`CharStr` 章节同步；
- `docs/glossary.md` 视需要加「格式透传」条目；`docs/tutorial.md` 给一段 C 风格示例；
- `stable-subset.md` 记录该契约；`docs/diagnostics/codes.md` 若新增诊断码需同批登记。

## 4 不做

- 不改 `print` / `println` 以外的方法；
- 不在三种类型里各写一套输出/缓冲逻辑；
- 不做编译期格式串类型检查（这是 C 透传语义的一部分，检查责任在调用方）；
- 不新增 ABI、不改命名契约、不改 `Str` / `String` 的既有布局。

## 5 判据

| # | 判据 |
| --- | --- |
| J1 | `"Hello %s, I am %s, and %d years old".println("Tom", "Jason", 31);` 在 `char *` 上编译并输出 `Hello Tom, I am Jason, and 31 years old` |
| J2 | 同样的格式串与实参，`Str` / `String` 变量调用输出**逐字节相同** |
| J3 | 零实参 `"abc".println()` 三类型均输出 `abc` + 换行 |
| J4 | `"100%%".println()` 输出 `100%`；`"100%".println()` 的行为与 C `printf` 一致（文档写明需转义） |
| J5 | 变参段不检查，只保留一条 warn（每方法一次） |
| J6 | **单一实现**：`grep -c 'vfprintf' lib/core/Str.shim.h` == 1；`grep -nE 'ct_str_print(_cstr)?\b\|ct_str_println(_cstr)?\b' lib/core/*.h.ct lib/core/*.m.ct` 为 0（旧 plain 变体已删）；三类型方法体内无直接 `fwrite`/`fputs`/`putchar`/`printf` 调用 |
| J7 | `check-goldens-ast`（`CT_C_BOUNDARY=allow`）25/25、`check-ast` fixpoint 两轮、`check-seed` 两轮、`check-warnings` 0、`check-docs` + `--selftest` |
| J8 | **长串阈值**：`n < 32768` 时格式解释生效（`"%s"` 被替换）；`n >= 32768` 时按原始字节写出、`%s`/`%d` **不解析**；两条用例实跑，报告贴输出长度与首尾字节 |

## 6 关联

- 前置：[LANG-33](lang-33-charstr-into-core.md)（`CharStr` 已在 `lib/core`，零 import 可用）；
- 前置：[LANG-32](lang-32-variadic-methods-and-print-template.md)（方法变参 `V` 已 `verified`，`self` 可作 `va_start` 锚点）；
- ADR：[`D-035`](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-035.md)、[`D-036`](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-036.md)；
- 收口表：C16 / 队列 Q-23（v1.2.0 tag 前）。

## 7 处置（DEV，2026-11-29；S1 → S2 → S3 → S4，tag 前置）

按所有者 2026-11-29 的两次更正（三类型都要、行为完全一致、都是变参、系统 IO 默认 print 的
透传）实施；每片「`test(...) 红` → 实现绿」，S4 纯文档。**status 仍为 `open`**，等 REV 复核
（AGENTS §5.4；DEV 不写 `fixed`）。

### 7.1 提交表（本分支 `issue/lang35`）

| 片 | 红 | 实现 / 绿 | 备注 |
| --- | --- | --- | --- |
| S1 内核 | `5da4e457` | `38655701` | `ct_str_emit(fmt, n, ap, newline)`；`vfprintf` 只一处 |
| S2a 前置（handle 锚点） | `995cb422` | `81ded9ee` | SH-117 放行 `va_start(ap, self)`；seed 重生成；p88 live pin 101271→101276 |
| S2b 三类型 | `442f6d49` | `10129a8f` | 删除四个旧 plain 导出；新增 `ct_str_emit_cstr`；p85 语料 pin 同批 |
| S3 矩阵 / 错误面 | `926003b1` | 同左（验证片，无实现改动） | 红证在 S2 实现前基线 `81ded9ee` 上取得 |
| S4 文档 | —（纯文档） | 本提交 | spec / tutorial / glossary / stable-subset / D-030 / D-036 / lib README |
| **F1 修复** | `2a1abb55` | `61da8274` | REV F1：模板展开改 `ct_str_emit_raw`（原始字节）；seed / p85 / p88 pin 同批 |

### 7.2 S1 · 唯一内核

`lib/core/Str.shim.h` 新增：

```c
static inline void ct_str_emit(const char *fmt, int n, va_list ap, int newline);
```

- 长度前缀 receiver 的 `fmt[0..n)` 先复制成 NUL 终止的 C99 VLA 视图（栈、零堆分配），
  内嵌 `\0` 在首个 `\0` 截断；`char *` 走同一路径（`strlen` 后进内核）。
- `vfprintf(stdout, view, ap)` 只出现一次；`newline` 为真时 `fputc('\n', stdout)`；
  缓冲、stdout、被忽略的错误结果只此一处。
- 红证（baseline `5b174b9d`）：`ct_str_emit` 未声明（C 编译失败）、签名缺失、
  `vfprintf(stdout` 0 处。

### 7.3 S2 · 三类型变参 + 删除旧导出

- `Str` / `String`：`pub void print(...)` / `println(...)`，方法体
  `va_start(ap, self)` → `ct_str_emit(self->ptr, self->len, ap, 0/1)`；`String` 经
  `self->as_str()` 的 `ptr` / `len`，不复制缓冲区。零实参输出自身。
- `CharStr`：trait 方法 `void print(...)` / `println(...)`；recipe
  `print(s, ...) -> ct_str_emit_cstr(s, 0, ...)` / `println(s, ...) -> ... (s, 1, ...)`。
  新增唯一变参适配器
  `ct_str_emit_cstr(const char *s, int newline, ...)`，内部 `va_start` →
  `ct_str_emit(s, ct_str_len(s), ap, newline)`。
- **删除清单（无兼容壳）**：`ct_str_write`、`ct_str_println`、`ct_str_print_cstr`、
  `ct_str_println_cstr`（定义与 `unused` 原型都删）。
- **调用点迁移**：`lib/core/Str.h.ct`、`lib/core/String.h.ct`、`lib/core/CharStr.m.ct`
  三类方法；探针 `test/ast/lang30_print.sh`（body 断言 + 内嵌 NUL 预期）、
  `test/ast/lang32_r2.sh`、`test/ast/lang33_charstr.sh`（`ct_str_print_cstr(` →
  `ct_str_emit_cstr(`、共享内核断言）；`test/probes/p85_corpus_sha.tsv` 按 lib 单元
  合法变化重钉；文档引用见 S4。
- **S2a 前置（LANG-32 V 的空白）**：`va_start(ap, self)` 在 handle 类型（`Str` /
  `String`）接收者上被 SH-117 的「handle 不能按值传给 C 函数」误拒；同时零具名变参方法
  的 `_self` 仅在 `va_start` 出现时没有 `(void)_self;`（`-Wunused-variable`）。修法：
  SH-117 只放行 `va_start` 的第二个实参且节点是 `self`，其它 handle 实参照旧；
  `EmitDecl` / `EmitShell` 的空参数链判据由 `a < 0` 改为 `a <= 0`。编译器改动已重生成
  `bootstrap/`（`Expr.c` / `EmitDecl.c` / `EmitShell.c`）并校准 p88 live pin。
- 不新增 vtable 槽、不改 `Str` / `String` 布局、不改其它方法。

### 7.4 S3 · 一致性与错误面（逐字节）

`.temp` 外的实跑输出（`ct build`，三类型同一格式串 + 实参）：

```console
$ ./lang35-matrix
Tom|31|1234567890|%|héllo→
Tom|31|1234567890|%|héllo→
Tom|31|1234567890|%|héllo→
```

- 零参：`Str` / `String` / 字面量各输出 `zero` + 换行（三行 `zero`）。
- `%`：`"100%%".println()` → `100%`；`"100%"` 与同平台 C `printf("100%")` 的字节相同
  （夹具现场编译 C oracle，不写死平台行为）。
- NUL：`Str` / `String` / `char *` 的 `"a\0b".println()` 都是 `a` + 换行；
  `Str.len()` 仍是 3。
- warn（原始 stderr，每 callee 一条；`.m.ct` recipe 静默）：

```console
ctc: warning: the '...' arguments of 'print' are passed through unchecked; types and count are the caller's responsibility
ctc: warning: the '...' arguments of 'println' are passed through unchecked; types and count are the caller's responsibility
```

`test/ast/lang35_print.sh` 断言 `print` 1 条、`println` 1 条、总计 2 条；不新增诊断码，
`docs/diagnostics/codes.md` 无需登记。

### 7.5 不做（与 issue §4 一致）

编译期格式串检查、宽度/精度/进制、非变参方法的放宽、`Str` / `String` 布局或 vtable 变更、
`print` / `println` 以外的方法改动；三种类型不各写一套输出/缓冲逻辑。

### 7.6 门禁与证据（最终树，2026-11-29）

```console
$ bash selfhost/check-all.sh
test/run: 4 passed, 0 failed
  ok    lang30/str-print
  ok    lang35/unified variadic print
== summary: 1801 passed, 0 failed, 6 skipped ==
check-warnings: 630 ok, 0 failed
check-semantics: OK (24 assertions)
check-docs: OK (4132 relative links in 502 files, ... 125/125 outline entr(ies),
  47 diagnostic code(s), 638 EN link(s) in 24 English mirror(s))
check-goldens-ast: 25/25
check-seed: OK (73 .c + 75 .h, two rebuild rounds byte-identical,
  hand-edit negative red)
== summary: 20 pass, 0 new, 0 pending, 0 regression ==
check-all: OK (8 hard gates green)
```

> 数字口径（EDITOR 收口补记，2026-11-29；REV F8）：本节原摘录的 `4126 links / 499 files`、
> `lang35_print` 9 checks、`emitted_after=101276` 是 S4 前的旧数字，已按最终树改为本块的
> `4132 links / 502 files`、16 checks、101379（docs 行由 EDITOR 收口重跑；其余行是代码树上
> 的实跑，本 issue 只改文档，不受影响）。§7.7 / §7.8 的 `4130 / 501`、12 checks 与
> `101276 → 101378` 是 F1 / F9 当时的数字，保留为历史，不回填。

- `check-ast` 的 fixpoint：`ok self-compile (fixpoint: 2 rounds byte-identical)`；
  `p88/fixpoint` 同轮通过；`CT_C_BOUNDARY=allow` 下 goldens `25/25`。
- `python3 test/docs/check-docs.py --selftest` → `OK (16 cases)`。
- `tools/check.sh g1 / g6 / g8` → 全部 OK（g8 末行
  `OK (PN-2 version coherence; 9 legacy offsets)`）。
- LANG-32 不回归：`lang32_r2` 20、`lang32_t` 40、`lang32_v` 22；LANG-30/33 的
  `lang30_print` / `lang33_charstr` OK；本项 `lang35_print` 16 checks。
- `p88_emit`：85 corpus files byte-identical；`p88_metrics`：9 passed, 0 failed，
  live pin `emitted_after=101379`。
- **用户语料逐字节**：`p88_emit` 的 85 文件 pin 更新只因 `lib/core` 的 `Str` / `String`
  单元 body 变化（26 个包含核心字符串单元的 example 生成 C 随之变化）；用户程序语义、
  诊断、vtable、布局与 ABI 均未变，example 运行输出不变。
- `bootstrap/` 已同批重生成（`Expr.c` / `EmitDecl.c` / `EmitShell.c` + MANIFEST），
  `check-seed` 两轮 byte-identical。

**交接**：请 REV 独立复核 S1–S4（重点：S2a 的 SH-117 锚点放行是否只影响 `va_start` 的
`self`、三类型逐字节、`%`/NUL 文档与探针、四个旧导出确已无引用）。DEV 不签状态，
`status` 保持 `open`。

### 7.7 REV F1 修复处置（DEV，2026-11-29）

REV 报告 [2026-11-29-lang35-rev.md](../../docs/reviews/2026-11-29-lang35-rev.md) 判 F1（P1）
阻断：LANG-32 模板字面量仍由编译器发 `.print()`，LANG-35 把 `Str.print` / `String.print`
改成 printf 解析后，模板文本与占位值里的 `%` 成为无对应实参的格式指令。

**复现（HEAD `451f5fdc`，seed 构建的 ct-ast）：**

```console
$ ./ct-ast compile f1.ct && cc -std=c99 f1.c -o f1.bin && ./f1.bin
Segmentation fault: 11   (rc 139)
```

`"100% {x}".println()` 期望 `100% 1`，实测 `1001`；`Str name="50%"; "Hi {name}"` 期望
`Hi 50%`，实测 `Hi 50`；`Str f="%s"; "{f}"` 输出随机字节；`%n` 形态可写指针。

**修复（`61da8274`）：**

- 模板展开不再调 `.print()`，改发 `ct_str_emit_raw(newline, len, ptr)`：字面段用
  `(int)((sizeof("…") - 1))` + 字面量指针，`Str` / `String` 占位取 `.len` / `.ptr`，
  `println` 用内核 newline 位。`ct_str_emit_raw` 是 `ct_str_emit` 的薄适配器，内核只解析
  其常量 `"%.*s"`，数据从不进入格式串；`vfprintf` 仍只 1 处、旧 plain 导出仍为 0、三类型
  `print` / `println` 的 C 格式透传不变。
- 语义：模板按 `len` 写字节、不解析 `%` / `%s` / `%n`；内嵌 `\0` 在首个 `\0` 截断
  （与 LANG-35 三类型 `print` 一致）。零分配、每占位求值一次、无 `String` / `malloc` /
  `str_concat` 不变。

**红 / 绿（T-7）：** 红提交 `2a1abb55`（只含夹具与断言；baseline `451f5fdc` 上
`lang35_print` rc=2、两处 `exit 139`；`lang32_t` / `lang32_r2` 的发射形态断言各 1 红）。
实现提交 `61da8274` 转绿：

```console
lang35_print: OK (12 checks)      # 9 + F1 compile / build / 发射形态
lang32_t: OK (40 checks)
lang32_r2: OK (20 checks)
lang32_v: OK (22 checks)
lang30_print / lang33_charstr OK  # J1–J5 不回归
check-seed: OK (two rebuild rounds byte-identical)
check-all: OK (8 hard gates green)  # check-ast 1801 passed, 0 failed, 6 skipped
```

**同批 pin：** `bootstrap/` 重生成（仅 `Expr.c` + MANIFEST）；`p85_corpus_sha.tsv` 26 个
含核心字符串单元的 example 重钉（shim 新增适配器，生成 C 文本变化）；`p88_metrics`
`emitted_after` 101276 → 101378。

**文档（S4 订正）：** spec §4.82 占位表 / 求值与展开 / 补头改为原始字节写出；§4.78 换行
`'\n'` 行内代码修正、模板关系段补 `ct_str_emit_raw`；§4.67 的 `fwrite` / `fputc` 旧举例改为
`vfprintf` + `fputc` 的当前内核；D-035 §12 errata（四处 `ct_str_print_cstr` 引用与 §4.2
生成 C 契约）；D-030 §8、D-036 §4.1 追补 `ct_str_emit_raw`。EN 镜像同步仍为非阻断遗留
（REV F4）。

### 7.8 REV F9 修复处置（DEV，2026-11-29）

REV 第二轮复核（[2026-11-29-lang35-rev2.md](../../docs/reviews/2026-11-29-lang35-rev2.md) §3）判
F9（P1）阻断：F1 的模板原始字节通路让**无 `Str` / `String` 占位**的模板（纯字面段 / `int` /
`char *`）不再引用任何 core 单元；发射 C 直接调 `ct_str_emit_raw`，但既没有
`#include "Str.shim.h"` 也没有 core `-I`，真正 `ct build` 的 cc 报
`call to undeclared function 'ct_str_emit_raw'`、rc=1；同一源在基线 `451f5fdc` 上 rc=0。
`ct check` 与 `build --emit-c` 仍 rc=0，只有跑 cc 才暴露。

**复现（`21d46e49`，seed 构建的 ct-ast）：**

```console
$ cat s.ct
int main(void) {
    int n = 1;
    "x {n}".println();
    return 0;
}
$ CT_CORE_DIR=<repo>/lib/core ./ct-ast build s.ct -o ./s.bin
'cc' -std=c99 -I '.ctbuild' '.ctbuild/s.c' '-o' './s.bin'
s.ct:15:9: error: call to undeclared function 'ct_str_emit_raw'; ISO C99 and later
do not support implicit function declarations [-Wimplicit-function-declaration]
rc=1
```

纯字面 `"{{}}".println()`、`char *who = "Ct"; "hi {who}".println()` 同样失败。含
`Str` / `String` 的模板（`f1b.ct`）因 `Str` 单元本身存活、`Str.h` 顺带带入 shim，所以
REV 的 compile / 含 `Str` build 探针全绿，F9 只在 build 面暴露。

**根因。** `frontend/parse/Expr.h.ct:907` 的 `tmpl_raw_call` 合成裸 C 调用，未像
`tmpl_printf`（`record_io_call("printf")`，补 `<stdio.h>`）或映射调用（置
`builtin_map_used`，保留 prologue / `-I` / shim copy）那样登记依赖。`ct_str_emit_raw`
是 `lib/core/Str.shim.h` 的 `static inline`；该 shim 只能随内置字符串映射单元
（`CharStr.m.ct`，其 C base 即 `Str.shim.h`）的 prologue 与 core `-I` 进入产物。语义图按
AST 名称判定 `Str` / `String` 是否存活，纯标量 / 纯字面模板看不到这条依赖。

**修复（`d1a62212`）。** `tmpl_raw_call` 合成 `ct_str_emit_raw` 时置
`builtin_map_used`（与映射调用的登记同一路口）：

- build 产物因此带 `#include "Str.shim.h"` 与 `-I <core>`；`build --emit-c` 打印的 cc 行同，
  且 shim 已复制到输出目录，产物自包含；
- compile 路径不变（单 TU 仍拼接 shim；int / char* / Str 模板的 compile 生成 C 与修复前
  逐字节相同）；F1 的原始字节语义、三类型 `print` / `println` 签名与布局均未改，
  未恢复旧 plain 导出。

**红 / 绿（T-7）。** 红提交 `041bf54e`（只含夹具；baseline `21d46e49`）：

```console
$ bash test/ast/lang35_print.sh .temp/dev/ct-ast       # rc=4
FAIL lang35: F9 f9_lit build: ... call to undeclared function 'ct_str_emit_raw' ...
FAIL lang35: F9 f9_int build: ... (同)
FAIL lang35: F9 f9_cptr build: ... (同)
FAIL lang35: F9 emit: no Str.shim.h include in .ctbuild/f9_int.c
$ bash test/ast/lang32_r2.sh .temp/dev/ct-ast          # rc=1
FAIL lang32r2: F1 paren_t build module cc: ... call to undeclared function
'ct_str_emit_raw' ...
```

夹具：`lang35_print.sh` 新增 F9 段，用**真 `ct build`（会跑 cc）**覆盖纯字面
`"{{}}"`、`int` 占位、`char *` 占位三类，并断言产物含 `#include "Str.shim.h"`；
`lang32_r2.sh` 的 `modes_agree` 现在对每个 receiver 形态额外用 cc 编译 build 模块、运行并
逐字节比对（`paren_t` 在 `21d46e49` 上因此转红）。

**绿证（`d1a62212`，独立 TMPDIR `/tmp/dev-lang35f9/tmp`）：**

```console
$ bash test/ast/lang35_print.sh .temp/dev/ct-ast-f9
lang35_print: OK (16 checks)          # 12 + F9 三条真 build + 发射形态
$ bash test/ast/lang32_r2.sh .temp/dev/ct-ast-f9
lang32_r2: OK (20 checks)             # modes_agree 已 cc 编译并运行 build 模块
$ bash test/ast/lang32_t.sh .temp/dev/ct-ast-f9
lang32_t: OK (40 checks)
$ bash test/ast/lang32_v.sh .temp/dev/ct-ast-f9
lang32_v: OK (22 checks)
lang30_print / lang33_charstr 均 OK
$ bash selfhost/check-all.sh
1) L0 suite                 == summary: 165 passed, 0 failed ==
7) package manager          == summary: 20 pass, 0 new, 0 pending, 0 regression ==
8) AST compiler             == summary: 1801 passed, 0 failed, 6 skipped ==
   self-compile (fixpoint: 2 rounds byte-identical)
9) warnings                 check-warnings: 630 ok, 0 failed
10) semantics               check-semantics: OK (24 assertions)
11) docs                    check-docs: OK (4130 relative links in 501 files, ... 125/125
                            outline entr(ies), 47 diagnostic code(s), 638 EN link(s) in 24
                            English mirror(s))
12) goldens                 check-goldens-ast: 25/25
13) seed                    check-seed: OK (73 .c + 75 .h, two rebuild rounds byte-identical,
                            hand-edit negative red)
check-all: OK (8 hard gates green)
$ bash tools/check.sh g1 / g6 / g8
g1: OK (phase IDs all v<M>-PH-<n>, window W2; 77 card(s), 77 ledger row(s))
g6: OK (336 issues; open=2 verified=317 rejected=13 deferred=2 superseded=2)
g8: OK (PN-2 version coherence; 9 legacy offsets)
$ bash test/ast/p88_metrics.sh .temp/dev/ct-ast-f9
p88metrics: 9 passed, 0 failed       # emitted_after 101378 -> 101379
```

**同批 pin。** `bootstrap/` 重生成（仅 `Expr.c` + MANIFEST；seed 两轮逐字节）；
`docs/history/p88_metrics.md` live pin `emitted_after` 101378 → 101379（+1 行登记语句，
注释不发射）并追加 F9 校准段。82 语料没有模板字面量，`p85_corpus_sha.tsv`（diff 为空）与
`p88_emit`（3/0）不变。

**文档。** spec §4.82 的「补头」段扩为「补头与 shim 依赖」，写明模板展开登记内置映射
（`#include "Str.shim.h"` + core `-I`），纯字面 / 纯标量 / 纯 `char *` 模板因此可 build；
§4.67 的 libc 表与 «shim 定义» 口径不变。

**未改。** 版本号 / tag / 远端（按本轮任务与 6.5）；`status` 仍 `open`，等 REV 复核。

### 7.9 最终分支提交与复核登记（EDITOR，2026-11-29）

§7.1 / §7.7 / §7.8 表里的红/绿 sha 属早先的 `issue/lang35`、`issue/lang35fix`、
`issue/lang35f9` 重放分支（REV F7）；本 issue 落 `verified` 所在的 `issue/lang35edit`
有一一对应的提交。已逐对核对：S1–S3 的 7 对提交 `git diff <parent>..<commit>` **逐字节相同**；
S4 的 11 个 spec / ADR / README 文档文件补丁**逐文件相同**（该片在 `issue/lang35` 上不含
DOC-109 的两个文件，树差只来自 DOC-109 在本分支提前落地；issue 文件在 S4 后仍经 F1 / F9 /
本轮收口编辑，不纳入逐对比较）；F1 / F9 的 6 对提交**树对象相同**。
下表 sha 是本分支的权威 shas，`git merge-base --is-ancestor` 与回滚演练应按它们取。

| 片 | 红（test） | 实现 / 绿 | 与 §7.1 / §7.8 原记录的对应 |
| --- | --- | --- | --- |
| S1 内核 | `5f4ac10f` | `4cb5d3db` | `5da4e457` / `38655701` |
| S2a 前置（handle 锚点） | `8915501b` | `77e29f37` | `995cb422` / `81ded9ee` |
| S2b 三类型 | `8cba9e50` | `65772202` | `442f6d49` / `10129a8f` |
| S3 矩阵 / 错误面 | `1e62c3a8` | 同左（验证片） | `4b61df1b` |
| S4 文档 | —（纯文档） | `e9703b08` | `c173f3b3` |
| F1 修复 | `794c5a16` | `a8e7f1d9` | `2a1abb55` / `61da8274`；S4 订正 `39c8a22f` ↔ `8e79dc96` |
| F9 修复 | `aecd22a2` | `35eb03a2` | `041bf54e` / `d1a62212`；处置 `a8182cc6` ↔ `8cbcb6a6` |

F1 / F9 的红证由 REV 在修复前基线上独立复现（F1：`451f5fdc` rc 139；F9：`21d46e49`
清空 `.ctbuild` 后三类模板 cc `rc=1`），红绿内容等价、T-7 判定不受重放影响（rev3 §1）。

**三份 REV 报告（均在本分支历史内）**

| 报告 | 提交 | 判定 |
| --- | --- | --- |
| [rev](../../docs/reviews/2026-11-29-lang35-rev.md) 初评 | `451f5fdc` | S1–S3 verified；S4 未过；F1 P1 阻断 |
| [rev2](../../docs/reviews/2026-11-29-lang35-rev2.md) 二评 | `21d46e49` | F1 部分通过；F9 P1 阻断 |
| [rev3](../../docs/reviews/2026-11-29-lang35-rev3.md) 三评 | `75b489e2` | **S1–S4 verified；F1 / F9 verified；LANG-35 可 closed**（无阻断项，附非阻断遗留） |

**门禁末行（EDITOR 收口实跑，2026-11-29；本文件增补后的最终树）**

```console
$ python3 test/docs/check-docs.py | grep '^check-docs:'
check-docs: OK (4132 relative links in 502 files, 2121 fragment(s) in 888 Markdown files, ...,
  47 diagnostic code(s), 638 EN link(s) in 24 English mirror(s))
$ python3 test/docs/check-docs.py --selftest | tail -1
english-mirror selftest: OK (16 cases)
$ bash tools/check.sh g1
g1: OK (phase IDs all v<M>-PH-<n>, window W2; 77 card(s), 77 ledger row(s))
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
$ bash tools/check.sh g6
g6: OK (336 issues; open=1 verified=318 rejected=13 deferred=2 superseded=2)
$ bash tools/check.sh g8
g8: OK (PN-2 version coherence; 9 legacy offsets)
```

- 代码 / 审计硬门禁由 REV 在 `75b489e2` 实跑：`check-all: OK (8 hard gates green)`（165/0 L0、
  1801/0/6 AST + fixpoint 两轮逐字节、630/0 warnings、goldens 25/25、
  seed 两轮逐字节、package manager 20 pass / 0 regression）。本次只改本 issue 的文档与状态，
  未触源码，这些数字不变（rev3 §6）。
- 语言 / 审计夹具：`lang35_print` 16 checks、`lang32_r2` 20、`lang32_t` 40、`lang32_v` 22、
  `lang30_print` / `lang33_charstr` OK；`p88_metrics` 9 passed / 0 failed，
  `emitted_after=101379`（`docs/history/p88_metrics.md` live pin 一致）。
- 版本 `CTC_VERSION` 仍 `1.2.0`；HEAD 无 tag；本 issue 只改状态与证据，不改源码 / 版本。

### 7.10 非阻断残留（EDITOR 收口登记）

REV rev3 判定无阻断项；以下条目均**不阻断** `verified`，在此登记去向，不代所有者裁定：

| # | 级别 | 项 | 处置 / 去向 |
| --- | --- | --- | --- |
| F2 | P2 | `ct_str_emit` 用栈 VLA 复制整段格式串，超大 receiver 会打爆栈（`lib/core/Str.shim.h:128`；7 MB OK / 16 MB rc 139 为前评数据，本轮未重跑） | **已由所有者 2026-11-30 裁定并落地**：方案 B、阈值 `CT_STR_EMIT_STACK_CAP` = 32768，见 §7.12 / J8；`n >= cap` 走原始 `fwrite`，栈不再承载整串 |
| F4 | P3 | `docs/language-spec.en.md` 仍是 LANG-30 口径（`:4984` 零参 `print`、`:5274` `ct_str_write`、`:5332` `Str_print(&e)`） | 按 AGENTS §0.4 英文镜像为 informative，**不阻断**；建议另立 DOC 同步 §4.78 / §4.82 |
| F7 | P3 | §7.1 / §7.8 原 sha 属重放分支 | 已在 §7.9 登记最终分支 sha 与等价关系；追溯 / 回滚以 §7.9 的 shas 为准 |
| F8 | P3 | §7.6 旧门禁数字（4126/499、9 checks、p88 101276） | 已按最终树修正为 4132/502、16 checks、101379；§7.7 / §7.8 的当时数字保留为历史 |

另记 rev3 §7 的三条观察项，均非本项阻断：O1（J6 命令文字 `grep -c 'vfprintf'` 实为 3，
应写 `grep -c 'vfprintf(stdout' == 1`；旧名正则漏 `ct_str_write`）、O2（`.ctbuild` 跨编译器
缓存会掩盖 F9，复现红证须清缓存）、O3（g0 因规范来源的 `sync-agents.sh` 不在预期路径跳过
块体逐字校验，属环境）。

### 7.11 签收（EDITOR，2026-11-29，非作者）

> 状态 `verified` 依 REV 独立复核（[rev3](../../docs/reviews/2026-11-29-lang35-rev3.md)，
> `75b489e2`）：F9 在 `21d46e49` 上三类模板 `ct build` cc `rc=1`、`a8182cc6` 上 `rc=0`
> 且产物带 `#include "Str.shim.h"` 与 core `-I`；F1 在 `451f5fdc` 上 rc 139、修复后模板
> 字面量与 `Str` / `String` 占位按原始字节输出、ASan+UBSan 干净；S1–S4 逐条 verified；
> 门禁 `check-all` 8/8、`check-ast` 1801/0/6 + fixpoint、warnings 630/0、goldens 25/25、
> seed 两轮逐字节、g1/g6/g8 OK、p88 `emitted_after=101379`。
> EDITOR 只落状态与证据：不改正文判据、不改源码 / 版本，不动 §6 的 C16 / Q-23 / tag 前置，
> 不 push / tag；本段不替代复核。

| 项 | 落点 |
| --- | --- |
| 红 / 绿 | S1 `5f4ac10f` / `4cb5d3db`；S2a `8915501b` / `77e29f37`；S2b `8cba9e50` / `65772202`；S3 `1e62c3a8`；S4 `e9703b08`；F1 `794c5a16` / `a8e7f1d9`；F9 `aecd22a2` / `35eb03a2`（§7.9） |
| 复核报告 | [rev](../../docs/reviews/2026-11-29-lang35-rev.md)（`451f5fdc`）/ [rev2](../../docs/reviews/2026-11-29-lang35-rev2.md)（`21d46e49`）/ [rev3](../../docs/reviews/2026-11-29-lang35-rev3.md)（`75b489e2`） |
| 台账动作 | front-matter `状态` `open` → `verified`，新增 `处置证据` 行；§7.6 数字修正；追加 §7.9–§7.11 |
| 未转办 | F2（所有者裁定 VLA 上限 / 改堆分块 / 另立条目）、F4（EN 镜像另立 DOC）；均非阻断（§7.10） |
| 未改 | 源码、版本、tag、远端、C16 / Q-23 前置；不 push / tag |

### 7.12 S1a · 长串阈值 32 KB（所有者 2026-11-30 选 B；F2 收口）

所有者 2026-11-30 就 §7.10 的 F2 裁定：采用**方案 B**（超阈值不走格式解释、按原始字节写出），
阈值取 **32 KB**（先问 4 KB 是否过小，答：4 KB 会误伤正常长消息，32 KB 仅为 macOS 512 KB
线程栈的 6%、Linux 8 MB 的 0.4%）。本条把 F2 从“所有者裁定”落到实现与判据 J8。

| 项 | 值 |
| --- | --- |
| 常量 | `CT_STR_EMIT_STACK_CAP` = `32768`，`lib/core/Str.shim.h` |
| `n < 32768` | 现状：栈上 NUL 视图 + `vfprintf(stdout, view, ap)`，`%` 按 C 解释 |
| `n >= 32768` | `fwrite(fmt, 1, (size_t)n, stdout)`，`%` 不解析；`newline` 仍补一个 `'\n'` |
| 语义断层 | 已写进 [spec §4.78](../../docs/language-spec.md)（含边界表与理由）与 [tutorial §22.1](../../docs/tutorial.md) |
| 未采用 | 超阈值堆拷贝后仍 `vfprintf`（保留语义但引入分配）；将来要求“无断层”只改这一条 |

**J8 实跑（2026-11-30，`ct build`，receiver = `(n-2)` 个 `x` + `"%s"`，调用 `.println("Z")`）**

| 用例 | receiver 长度 | 输出字节 | 末尾 3 字节 | 判定 |
| --- | ---: | ---: | --- | --- |
| 低于阈值 | 47 | 48 | `...ARG\|7 TTT\n` | `%s` 被替换（格式解释生效） |
| 低于阈值（边界内） | 32767 | 32767 | `x x Z \n` | `%s` → `Z` |
| 达到阈值 | 32768 | 32769 | `x x % s \n` | `"%s"` 原样，长度多 1（无替换） |
| 远高于阈值 | 40007 | 40008 | 偏移 20000 处为 `% s \| % d` | 原样写出 |
| `Str` / `String` 各 40007 | 40007 ×2 | 80016 | 两处 `%s\|%d` | `as_str()` / `to_string()` 路径同一内核，等价 |

**夹具**：`test/ast/lang35_print.sh` 新增 J8 四条（常量值、`fwrite` 原始路径、32767、32768），
现为 **20 checks**（原 16）。J1–J7 结论不变；J6 的“唯一 `vfprintf(stdout`”仍为 1。

**门禁与 REV 复核（`1a68a6cb` 修复后复审，2026-11-30）**

S1a 首轮落地（`be074d6a`）只改源码 / 夹具 / 文档，漏了两处随 shim 变化而失效的既有资产，
REV 初评判“J8 语义过、S1a 未 verified”；修复提交 `1a68a6cb` 补齐后复审转 **verified**：

| 项 | 结果 |
| --- | --- |
| p85 / p88 语料 pin（F1） | `test/probes/p85_corpus_sha.tsv` 26 个 example 重钉；`p85/spike` 14/0、`p85/m0` 4/0、`p88/emit` 3/0 |
| `lang30_print` 断言（F2） | `:94-96` 允许长串 `fwrite`（仍禁止 `malloc` / `free`，`vfprintf(stdout` 恰 1 处）；`lang30_print: OK` |
| `check-ast` | `1800 passed, 0 failed, 7 skipped`（`lang35/unified variadic print` 含 J8 四条） |
| `check-all` | `OK (8 hard gates green)` |
| 其余 | `lang35_print` 20 checks、`check-warnings` 630/0、`check-docs` OK + `--selftest` 16、goldens 25/25、seed 两轮逐字节、`p88_metrics` 9/0（`emitted_after=101379`）、`g1`/`g6`/`g8` OK |
| 复核报告 | [2026-11-30-lang35-s1a-rev.md](../../docs/reviews/2026-11-30-lang35-s1a-rev.md)（REV，独立 seed 构建 + 16 MB 栈探针；初评判未过、复审 verified） |

**非阻断观察（O1–O3，REV §6 登记，未改）**：O1 `docs/language-spec.md:3124`、`:3991` 的摘要句
仍只列 `vfprintf` / `fputc`，未提 `fwrite` 原始路径（§4.78 正表已写）；O2 J8 夹具只跑 `char *`，
`Str` / `String` 的 40007 由独立探针覆盖；O3 本条即对 O3 的记账（pin 重钉、`lang30` 断言与实跑门禁）。

**对 dist 的影响**：`lib/core/Str.shim.h` 属内置层，随 dist 打包；C16 收口后 D1 必须从最终
源码重出 dist 并更新 sha（清单 D1 行）。

**未改**：J1–J7 的语义、三种类型的一致性与零分配、vtable / 布局 / ABI；不新增诊断码。
