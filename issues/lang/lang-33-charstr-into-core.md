# LANG-33 · `CharStr` 迁入 `lib/core`（内置层支持宿主映射单元）

| 项 | 值 |
| --- | --- |
| 模块 | lang / selfhost（module 加载器、import 解析）+ lib/core |
| 定性 | 能力增量（核心 trait 归位）+ 分层修正 |
| 严重度 | **High**（决定 `char *` 能否零 import 使用核心方法；影响 std 的下一次发布） |
| 锚点 | `89a2948c`（2026-11-29） |
| 依据 | 所有者 2026-11-29 裁定：**就在 1.2 中实现，不排后**；先把 `CharStr` 移到 core，std 侧的删除随后单独做 |
| 状态 | verified |
| 负责人 | ARCH（ADR `D-036` 起草，不得缺位）；EDITOR（ADR 签收）；DEV（实施）；REVIEW（复核）；REQ（排期与验收） |
| 交付窗口 | **v1.2.0（tag 前）**——所有者 2026-11-29 明确纳入本窗口；本项落地后 tag 才可打 |
| 处置证据 | ADR [`D-036`](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-036.md) **已无条件签收**（`2cc89385`；起草 `c048cd43`，补待修 `6aa0d11f`）；两条待修已关闭：D3.5 层头跳过 `is_map`、`--emit-map` 取 (b) 只输出 core 一条 |

## 1 问题

`std::str::CharStr` 是 `char *` 的宿主映射（**31 个方法**，API 入口 `length()` 而非 `len()`；
`.m.ct` + `.shim.h`，全部 `static inline`、零分配），与 `lib/core` 的 `Str` / `String` 是同一类核心能力，却分成两层：

- 概念上 `char *` 原语是基座，`Str` / `String` 应站在它之上；
- 现状是两份并行实现（`lib/core` 自带 `ct_str_*`，std 自带 `std_str_*`），且基座在外部包里——**分层顺序反了**；
- 用户要背两套名字：`find` vs `byte_index_of`、`concat` vs `str_concat`。

结论（所有者）：`CharStr` 是核心 trait，应当与 `Str` / `String` 同处 `lib/core`，零 import 可用。

## 2 前置阻碍（已实测，必须先修）

| # | 事实 | 实测 |
| --- | --- | --- |
| B1 | 内置层的 `.m.ct` **不会自动加载** | 在 `lib/core` 放 `CharOps.m.ct` 后，`"abc".clen()` → `no method 'clen' for type 'char *'` |
| B2 | `import core::X` **解析不到内置层映射单元** | `import core::CharOps;` → `ctc: cannot resolve import 'core/CharOps'` |

即：把 `CharStr` 拷进 `lib/core` 只会得到一个死文件。**本 issue 的主要工作量在 B1/B2 的编译器修复**，搬迁本身很小。

## 3 范围

### T1 编译器（DEV，`frontend/module`）

1. 扫描内置层时一并加载 `.m.ct` 映射单元，注册宿主映射与同名 `.shim.h`（与包内 `.m.ct` 同机制）；
2. `core::<Unit>` 的 import 候选路径补 `.m.ct`，使 B2 可解析；
3. **同名宿主 trait 的优先级**（迁移期必需）：core 的定义为唯一权威；包内同名 trait 映射同一宿主类型与同名方法时，
   不报歧义，**core 优先**并给一条 warn（「`std::str::CharStr` 已并入 `lib/core`，下一次 std 发布将删除」）；
4. `--freestanding`：内置层不加载，`"x".len()` 不可用——写明为预期，并加负例测试。

### T2 搬迁（DEV）

`std/str/CharStr.m.ct` 迁入 `lib/core/`，C 基座并入 `lib/core/Str.shim.h`；
`namespace std::str` 改 `core`；**31 个方法**签名与语义不变（零分配、缓冲区不足返回 -1、缺失返回 -1、布尔 0/1）；
recipe 前缀按 `D-036` **在 S2 搬迁时即机械改名为 `ct_str_*`**（只换前缀，不改其余拼写与函数体），
`std_str_len` → `ct_str_len` 等 31 个；S3 只做共享实现与文档，不再改名。

### T3 一份实现（DEV，P1，可与 T2 同批）

`Str` / `String` 的字节原语与 `CharStr` 的映射指向**同一批**核心函数；
`print` / `println` **不是** `CharStr` 现有方法（现有 31 个方法里没有输出入口），若两者要共用写字节实现，
需先在 core 抽出 `ct_str_write`，再给 `CharStr` 新增 `print` / `println`（属可选增量，由 `D-036` 决定是否本批）；行为不变由 goldens 兜底。

### T4 判据

1. 零 import：`"abc".length()` / `"abc".find("b")` 直接可用，生成 C 与显式调用等价；
2. `import core::CharStr;` 可解析（B2 修复）；
3. 迁移期：同时存在 `std::str::CharStr` 时**不歧义**，core 优先 + 一条 warn；
4. `--freestanding` 下 `"x".len()` 报明确诊断，不是崩溃或静默；
5. `CT_C_BOUNDARY=allow` goldens 25/25、`check-ast` fixpoint 两轮、`check-seed` 两轮、`check-warnings` 0、
   `check-docs` + `--selftest` 全绿；
6. 新增夹具：宿主映射自动加载、`core::` import、同名 trait 优先级、freestanding 负例。

### T5 文档（REQ/DEV）

spec 新增一节（内置层宿主映射 + `CharStr`）、`glossary` 加「宿主映射 trait」「CharStr」、
`lib/core/README` 加「字符串家族」表（`char *` / `Str` / `String` / `U16Str` / `U16String` 定位与互转）、
`stable-subset` 加冻结行；std 侧 README 标注「0.21.0 删除」。

## 4 不做

- 不改 CharStr **31 个方法**的语义，不做隐式 `char * → Str` 转换；
- 不在本 issue 删除 std 的 `CharStr`（跨仓，另发 std 0.21.0，删除必须与本项**同批发版**，否则中间态有歧义风险）；
- 不改 `print` / `println` 的零参语义；不引入 `fmt` 前缀或模板（那是 [LANG-32](lang-32-variadic-methods-and-print-template.md)，不进 1.2）。

## 5 排期

| 步 | 内容 | 责任 | 前置 |
| --- | --- | --- | --- |
| S0 | ADR `D-036`：B1/B2 修法、同名优先级、T3 共享边界、freestanding 行为、shim 去留 | ARCH 起草 → EDITOR 签收 | 无 |
| S1 | 编译器 B1/B2 + 优先级规则 + 夹具 | DEV | S0 |
| S2 | 搬迁 `CharStr.m.ct` / `.shim.h` 进 `lib/core` | DEV | S1 |
| S3 | T3 一份实现 + 文档 | DEV / REQ | S2 |
| S4 | REV 复核 → EDITOR 落状态 | REV / EDITOR | S3 |
| S5 | std 0.21.0 删除 `CharStr` + 迁移说明 | STD（跨仓） | S2 已发版 |

**tag 约束**：S0–S4 完成前不打 `v1.2.0`；S5 与本项同批发布，不允许中间态久留。

## 6 关联

- [language-spec §4.22 / §4.31](../../docs/language-spec.md)（变参与函数指针）
- [D-032](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-032.md)（内部层 C 边界 allow——`lib/core` 允许直接 `#include`）
- [D-030](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-030.md)（`print` / `println`）
- [requirements-pool REQ-CHARSTR-1](../../docs/planning/requirements-pool.md)

## 7 处置（DEV，2026-11-29）

**状态字段不动**（仍 `open`）：本条按 DEV 口径写处置证据，`fixed`/`verified` 由 REV 复核后落。
D-036 已由 EDITOR 签收；S1–S3 均已落地，S4 复核待 REV，S5（std 0.21.0 删除）属跨仓。

### 7.1 提交

| 片 | 提交 | 内容 |
| --- | --- | --- |
| S1 红 | `01b480df` | `test/ast/lang33_charstr.sh`（合成层）+ sh120 槽位断言 |
| S1 | `95bd4977` | 九槽加载、`core::` provenance 兜底、按使用激活、同名优先 + warn、freestanding；seed 同批 |
| S2 红 | `08e8e52a` | 真实层断言（34 binding / 无 CharStr.shim.h / 零 import） |
| S2 | `e07261e8` | `lib/core/Str.shim.h` + `lib/core/CharStr.m.ct`；`Str.h.ct` 不改 |
| S3 红 | `2d42d0e9` | Str 接基座的机械判据 + 两族字节语义 |
| S3 | `03b39a89` | `Str.h.ct` 接 `ct_str_*`；基座补 compile-mode 适配 |
| S3 文档 | `57397f17` | spec §4.81 / glossary / `lib/core/README` / stable-subset / std catalog / 教程示例 |
| 探针 pin | `4ebfb8fa` | p65 允许有定义的 shim；p85 语料摘要与 p88 metrics 随 S3 重算 |

### 7.2 验收（原始输出摘要）

```console
$ bash test/ast/lang33_charstr.sh <ct-ast>
ok   B1: zero-import char* method auto-loads slot 8 (len 3)
ok   B2: import core::CharStr resolves and changes no generated C
ok   D036-2: core:: import names the searched layer root
ok   D4: core wins the same host/method and warns exactly once
ok   D3: an unused mapping leaves C + cc byte-identical
ok   D3: --emit-map lists the mapping only after activation
ok   U4: compile mode keeps eight slots (no method for char *)
ok   D036-6: freestanding char* method names the missing layer
ok   D036-3: freestanding core:: import is refused at the import line
ok   S2: CharStr lives in core with 34 bindings over ct_str_*
ok   S2: lib/core names no std_str_
ok   S2: zero import length/len/find resolve to ct_str_*
ok   S2: import core::CharStr is an idempotent spelling
ok   S3: Str includes and calls the shared ct_str_* base
ok   S3: one base; char* is NUL-terminated, Str is by len; unsigned compare
lang33_charstr: OK

$ bash test/ast/lang30_print.sh <ct-ast>
ok   Str_print: ct_str_write, no fwrite / allocator
ok   Str_println: ct_str_println, no fputc / allocator
ok   shared base: ct_str_write defines fwrite, ct_str_println defines fputc
lang30_print: OK
```

- 未使用映射的零回归：同一个 `int main(void){return 0;}` 在「真实 `lib/core`（含
  `CharStr.m.ct`）」与「删掉 `CharStr.m.ct` 的副本」上生成的 C、`--emit-map`、cc 行逐字节相同
  （cc 行 `cc -std=c99 -I out out/main.c -o a.out`）。
- `check-seed` 两轮逐字节；`check-goldens-ast` 25/25；`check-warnings` 630 ok / 0 failed；
  `check-docs` + `--selftest` 全绿；`tools/check.sh g1/g6/g8` 全绿。
- U4 口径：`ct compile` 仍 8 槽，零 import 的 `"abc".len()` 在 compile 模式维持
  `no method 'len' for type 'char *'`（由 probe 钉住）；只有 `ct build` / 含 import 的
  `ct check` 走九槽。

### 7.3 与 D-036 的偏差 / 补充（不改技术裁定，供 REV 对照）

1. **`Str.shim.h` 的两个 C 串适配器。** `.m.ct` 的 recipe 只能转发绑定参数，不能嵌套调用；
   `print()` / `println()` 的 NUL 终止语义由 `ct_str_print_cstr` / `ct_str_println_cstr`
   承接（内部就是 `ct_str_write(s, ct_str_len(s))`）。它们不是新的共享原语；§4.1 的五个
   冻结签名未改。
2. **compile 模式的两处 C 兼容。** D5.6 要求 `Str.h.ct` include 自己的 shim，而 compile 模式
   会把 shim 展开进单 TU：`errno` 用平台化全大写宏（`CT_STR_ERRNO` /
   `CT_STR_ERRNO_CLEAR`），39 个 `static inline` 各有一条 `__attribute__((unused))` 原型，
   否则 clang 会报 `-Wunused-function`。两者都不改 recipe 语义。
3. **既有探针不只 `lang30_print.sh`。** `p65_regression` 的 D-032 空 shim 断言需按 D8 改为
   “有定义即允许”；`p85_corpus_sha.tsv` 与 `p88_metrics` 是生成 C 的 live pin，Str/String
   语料的文本随基座替换而变，已同批重算。行为仍由 check-ast 的 corpus-equivalence 逐程序运行。

### 7.4 B1 补丁（D-036 D4.6，2026-11-29）

**现象。** D-036 §6.1 夹具（`import std::str::CharStr;` + `"abc".length()`）在修复前
`--emit-map` 出现两条 `char *` type-host 行：core `CharStr`（34 binding）与包
`std_str_CharStr`（31 binding）；产物还复制了 `CharStr.shim.h` 并给 cc 行加了 std 的
`-I`。D4.6 的“恰好 1 条 core 行”不成立。

**修法。** `MapTable` 增 `shadowed`（有任一 binding 重叠）/ `used`（限定拼写选到），
`MapBind` 增 `shadowed`（该 host key + method 被内置层覆盖）。加载包映射单元时置位：

- 未限定派发只跳过被 shadowed 的 **binding**（解析预检、`EmitExpr` 选择、`TypeCheck`
  返回类型、`ExprBinding` 转换）；包的独有方法仍可未限定调用（D4.5）。
- `ct_map_plan_build` 跳过 shadowed binding；一行的 binding 全被 shadowed 时整行不出现
  在 `--emit-map`。
- `-I` / shim 复制 / prologue 在“该单元所有行都没有 live binding 且没有限定使用”时跳过。
- 限定拼写 `std::str::CharStr::length(recv, ...)` 仍选到该行，并标 `used`，因此
  prologue / `-I` / shim 全部保留（D4.4 逃生口，两份 shim 可同 TU）。

**为什么不整行跳过未限定派发。** D4.3 的字面“跳过 shadowed 行”会连带废掉包映射的独有
方法；既有 `examples/48_string_steps`（`text::text` 的 `split_once` 与 `len` 同行）
会变成 unresolved。按 binding 跳过既保住 D4.5，又使同名的 `len` 仍走 core；该样例的
生成 C 与修复前逐字节相同，只有 map JSON 少掉被 shadowed 的 `len` binding。

**证据（原始输出）。**

```console
$ # 修复前（baseline e445405e 构建的 ct-ast）
$ ct build --emit-c -I <std 0.20.0> --emit-map m.json ...   # §6.1 夹具
rows=2  files=CharStr.shim.h,Str.shim.h,main.c
FAIL lang33: D4.6 --emit-map: 2 'char *' type-host row(s), want exactly 1 (shadowed std row leaked)
FAIL lang33: D4.6 qualified map JSON: 2 core row(s); the shadowed std row must stay out

$ # 修复后
rows=1  trait=CharStr  files=Str.shim.h,main.c
ok   D4.6: --emit-map has exactly one core char* row; no std row, shim or root
ok   D4.4/D4.6: qualified std spelling still selects the shadowed row
lang33_charstr: OK
```

- 未使用映射零回归（同一 ct-ast 分别编 baseline 归档与 HEAD）：`plain` / `Vec` / `Str` /
  零 import `char*` / 非重叠包映射五组夹具的生成 C、`--emit-map`、cc 行逐字节相同。
- 门禁：`check-all` 8 道全绿（gate 8 `1796 passed, 0 failed, 7 skipped`）；
  `check-warnings` 630 ok / 0 failed；`check-goldens-ast` 25/25；`check-seed` 两轮
  逐字节；`check-docs` + `--selftest`、`tools/check.sh g1/g6/g8` 全绿。
- 提交：`97f2ad45`（红，`test/ast/lang33_charstr.sh`）、`b77c52de`（编译器 + seed 同批）、
  `7d4d14e1`（p88 live pin `99729→99868`）。
- 未改 `lib/core` / std 包文件；未改版本号、未打 tag（D-036 D8：tag 前切片，不占 PATCH）。
  本节的 DEV 证据保留；REV 复核见 §7.5。

### 7.5 REV 复核（2026-11-29，非作者席位）

复核报告：[2026-11-29-lang33-rev.md](../../docs/reviews/2026-11-29-lang33-rev.md)。

```console
$ bash test/ast/lang33_charstr.sh /tmp/ct-latest
...
lang33_charstr: OK
```

- `lang33_charstr.sh`：19/19 ok，覆盖 B1/B2、D3/D4、D4.6、U4、S2、S3；
- `lang30_print.sh`：OK；`Str` / `CharStr` 共用 `ct_str_write` / `ct_str_println`；
- `check-goldens-ast` 25/25、`check-seed` 73 `.c` + 75 `.h` 两轮、`check-warnings` 630/0、
  `check-docs` + `--selftest` 全绿；
- DEV 证据中的 `check-all` 8 门、`check-ast 1796/0` 与本轮探针同基线，无 P0/P1 偏差。

**结论：REV 复核通过；S1–S3 收口。** S5（std 0.21.0 删除）是跨仓发布项，留待 std 同批发版，
不影响本 issue 的 `verified`。
