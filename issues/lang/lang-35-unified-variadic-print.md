# LANG-35 · 三种字符串类型的 `print()` / `println()` 统一为变参透传

| 项 | 值 |
| --- | --- |
| 模块 | lib/core（`Str` / `String` / `CharStr`） |
| 定性 | 能力增量（打印签名统一）+ 行为对齐 |
| 严重度 | **High**（决定 C 风格格式化能否写；影响三个核心类型的打印契约） |
| 锚点 | 2026-11-29（所有者两次更正后的最终口径） |
| 依据 | 所有者 2026-11-29：`String` / `Str` / `CharStr` **都要有** `print()` / `println()`，**行为完全一致**，**同样都是可变参数**，是**系统 IO 默认 print 的透传** |
| 状态 | open |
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

## 6 关联

- 前置：[LANG-33](lang-33-charstr-into-core.md)（`CharStr` 已在 `lib/core`，零 import 可用）；
- 前置：[LANG-32](lang-32-variadic-methods-and-print-template.md)（方法变参 `V` 已 `verified`，`self` 可作 `va_start` 锚点）；
- ADR：[`D-035`](../../docs/decisions/D-035.md)、[`D-036`](../../docs/decisions/D-036.md)；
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
check-docs: OK (4126 relative links in 499 files, ... 125/125 outline entr(ies),
  47 diagnostic code(s), 638 EN link(s) in 24 English mirror(s))
check-goldens-ast: 25/25
check-seed: OK (73 .c + 75 .h, two rebuild rounds byte-identical,
  hand-edit negative red)
== summary: 20 pass, 0 new, 0 pending, 0 regression ==
check-all: OK (8 hard gates green)
```

- `check-ast` 的 fixpoint：`ok self-compile (fixpoint: 2 rounds byte-identical)`；
  `p88/fixpoint` 同轮通过；`CT_C_BOUNDARY=allow` 下 goldens `25/25`。
- `python3 test/docs/check-docs.py --selftest` → `OK (16 cases)`。
- `tools/check.sh g1 / g6 / g8` → 全部 OK（g8 末行
  `OK (PN-2 version coherence; 9 legacy offsets)`）。
- LANG-32 不回归：`lang32_r2` 20、`lang32_t` 40、`lang32_v` 22；LANG-30/33 的
  `lang30_print` / `lang33_charstr` OK；本项 `lang35_print` 9 checks。
- `p88_emit`：85 corpus files byte-identical；`p88_metrics`：9 passed, 0 failed，
  live pin `emitted_after=101276`。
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
