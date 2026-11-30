# LANG-37 · 模板字面量：静默假成功 + 无非 stdout 出口

| 项 | 值 |
| --- | --- |
| 模块 | lang / selfhost（模板展开与消歧）+ `lib/core`（`Str` / `String` / `Str.shim.h` 出口） |
| 定性 | 缺陷（静默不处理占位 = 假成功）+ 能力缺口（不能产值、不能定向输出） |
| 严重度 | **High**（旗舰能力在旗舰代码里用不了；静默假成功无诊断） |
| 锚点 | 2026-11-30，HEAD `d93b1c21`；所有者裁定“这个明显是 Template 的实现的 bug 呀，不能拖到 1.3，1.2 就要完成它” |
| 依据 | spec §4.82（[language-spec](../../docs/language-spec.md)）模板消歧表与 D-035 §2；[dogfooding 分析](../../docs/design/2026-11-30-selfhost-dogfooding-analysis.md) §4.2；REQ 实测探针（§1.3） |
| 状态 | open |
| 负责人 | ARCH（出口语义与 ABI）→ DEV（实现）→ REV（复核） |
| 交付窗口 | **v1.2.0（tag 前）**——所有者 2026-11-30 裁定。落地代价：`lib/core` 改动 → `p85`/`p88` 重钉、seed 两轮、goldens 25/25、**D1 dist 重出**（`95f7acfb…` 作废） |
| 关联 | [LANG-32](lang-32-variadic-methods-and-print-template.md)（模板字面量 T + 方法变参 V，`verified`）、[LANG-35](lang-35-unified-variadic-print.md)（`print`/`println` 统一内核，`verified`）、[REQ-FMT-1](../../docs/planning/requirements-pool.md)；`D-035` 扩展条件 |

## 1 问题

### 1.1 能力缺口：模板只有一个出口

spec §4.82 的触发位置是**字面量接收者**上的 `.print` / `.println`，展开目标是
`ct_str_emit_raw(...)` → 内核 `ct_str_emit` → `vfprintf(stdout, …)`。因此：

- **不能产值**：模板调用是语句，`String s = "n={n}";` 不会展开（D035-3b 的收窄）；
- **不能定向**：没有任何接受 `FILE *` 的出口。

后果：selfhost 发射器（`selfhost/ct-ast/backend/emit/`）写生成 C 用的是
`fprintf(out, …)` / `fputs(…, out)` / `fputc(…, out)`，**去注释实测 1,421 处**
（`fputs` 843、`fprintf` 519、`fputc` 59），目的地是调用方传入的 `FILE *out`，
模板一处都替换不了。selfhost 与 examples 的 `.ct` 源码中模板字面量使用数为 **0**。

### 1.2 静默假成功：编得过、不处理

`"…{…}"` 出现在**非** `print` / `println` 方法上时，spec §4.82 消歧表规定“花括号按普通字符”。
配合字面量接收者的 `Str` 兜底（R2），结果是**用户以为在做模板、实际拿到原始花括号且无任何诊断**。

### 1.3 实测（REQ 2026-11-30，安装版 `ct v1.2.0`）

```ct
int main(void) {
    int n = 3;
    String s = "n={n}".to_string();
    s.println();          /* 输出:n={n}  —— 未展开,静默 */
    s.release();
    return 0;
}
```

```console
$ ct build t1.ct -o t1 && ./t1
n={n}
$ grep -n 'to_string' .ctbuild/t1.c
struct String s = Str_to_string(&((struct Str){ (char *)"n={n}", (int)(sizeof("n={n}") - 1) }));
```

定向出口同样不存在：

```console
$ ct build t3.ct -o t3        # "n={n}".print_to(stdout);
t3.ct:4:5: error: no method 'print_to' on a string literal:
  not a 'Str' method and no visible 'char *' binding; bind the literal to 'char *' or 'Str' first
```

对照：`"n={n}".println()` 正常输出 `n=3`。

### 1.4 为什么算缺陷而不是“既定收窄”

收窄本身（只支持名字与字段路径、不做完整 `{expr}`）是 D-035 §2 的有意决定，本卡**不推翻**。
但“**能编译通过却静默不处理**”不是收窄，是**假承诺**：语法看起来是模板，语义是普通字符串，
且无诊断。用户（含 ct-json 等下游）会按模板理解并写出错误程序。这一半按缺陷处理。

### 1.5 消费端证据（REQ 2026-11-30 实测，安装版 `ct v1.2.0`）

四段**都编译通过（rc=0）**，其中三段结果是错的、一段不存在：

| # | 消费端写法 | 实测结果 |
| --- | --- | --- |
| A | `String greet(char *name) { return "hello, {name}!"; }` | rc=0；`./a_return` 输出 `hello, {name}!`（生成 C 直接搬字面量，无 retain、无展开） |
| B | `String line = "user={u.name} age={u.age}"; line.println();` | rc=0；输出 `user={u.name} age={u.age}` |
| C | `"n={n}".fprintln(f);`（写 `FILE*`） | `error: no method 'fprintln' on a string literal` |
| D | `String t = s + "Tom";`（手工拼串兜底） | `error: invalid operands to binary expression ('struct String' and 'char[4]')` |

实测片段：

```console
$ ct build a_return.ct -o a_return && ./a_return
hello, {name}!
$ grep -n 'greet' .ctbuild/a_return.c
struct String greet(char * name) { ... }
$ ct check --types a_return.ct ; echo rc=$?
rc=0
```

补充事实：`String` 公开方法只有 `len` / `char_len` / `byte_at` / `codepoint_at` / `get` /
`as_str` / `print` / `println` / `to_string` / `slice` / `copy` / `refs` / `retain` /
`release` / `drop`——**没有 `concat` / `append` / `format`**。所以今天消费端要拼一个字符串，
只能 `snprintf` 进定长 buffer（需 `#include <stdio.h>`，strict 边界还要 allow）或用内部
`ct_str_alloc` + 手写 `memcpy`。

**结论：`ct build` 与 `ct check --types` 都不报，任何门禁都抓不住 A / B**——这是本卡按缺陷定性的直接依据。

## 2 要求

### S1 出口（所有者 2026-11-30 裁定：方案 c）

| 方案 | 形态 | 状态 |
| --- | --- | --- |
| a 值语义 | `"…{x}…".to_string()` 真正展开 → `String` | **采纳**，建在 b 之上 |
| b 流定向 | `"…{x}…".fprint(out)` / `.fprintln(out)` | **采纳为内核**，零分配，展开结构与现状同构 |
| c 两者 | b 为内核，a 以 `String` 为 sink 建在 b 上 | **所有者裁定走 c**（“可以按你的建议来”，2026-11-30） |

**b 的落位（REQ 建议，已获认可）**：入口放 `lib/core`，`FILE*` 由内置层映射（与
`Str.shim.h` 里已有的 `vfprintf` 同处）。理由：仓外项目是 strict 边界（实测 `#include <stdio.h>`
被拒），若要求消费端自己拿 `FILE*`，该 API 实际只有 `selfhost` 这类 allow 目录能用，本末倒置。

硬约束（任一方案都必须满足）：

- 只**新增**出口；`.print` / `.println` 的既有语义、`ct_str_emit*` 内核、D035-1…6 标签全部不变；
- `%` / `%s` / `%n` 永不作格式串（沿用 LANG-35 的 `"%.*s"` 常量格式口径）；
- **静默路径清零（所有者已批准收紧）**：非 `print` / `println` / 新出口方法上的模板语法**一律硬错**
  （新标签，文案指向“改用 `.fprint(out)` / `.to_string()`，或用 `{{` / `}}` 转义字面花括号”），
  不再“按普通字符放行”；
- 1.5 的 A / B 两例必须从“静默错”变为“展开或报错”；

- 语料侧不改变既有程序的生成 C（goldens 25/25 逐字节），除非该程序正落在被修复的假成功路径上
  （此类必须在卡内逐例列出）。

### S2 静默路径处置（与 S1 同批；所有者已批准收紧为硬错）

- `"…{…}".<非出口方法>` → **硬错**。诊断文案必须可执行，例如：
  `template placeholders have no effect here; use '.fprint(out)' / '.to_string()', or write '{{' / '}}' for literal braces`；
  位置指向字面量 `"`；
- 新增标签沿用 D035 本地标签族（不新增 `E-` registry 码），码表 `codes.md` / `codes.en.md` 同批；
- spec §4.82 消歧表（“含模板语法 + 不是出口方法”一行改为硬错）、`tutorial` §22 与中英镜像同批更新；
- **兼容性说明**：这是语义收紧（原“按普通字符放行”变为报错）。仓内 `test/ast/lang32*.sh` 与
  `examples/` 已核查无此写法；若外部有依赖该放行行为的代码，迁移方式是 `{{` / `}}` 转义，
  须写入 tutorial 的迁移段。

### S3 测试

- 正例：新出口在 `Vec`/`Map`/嵌套字段路径/`int`/`long`/`bool`/`char *`/`Str`/`String` 全类型白名单上
  逐字节正确；
- 负例：`{}`、未闭合、`{1+}`、`\{` 等既有 D035-4 在新出口上同样触发；
- 假成功回归（1.5 的 A / B 原样入夹具）：`String greet(){ return "hello, {name}!"; }` 与
  `String line = "user={u.name} age={u.age}";` 必须得到正确展开；`"n={n}".<其它方法>` 必须硬错；
  不允许“输出原始花括号且 `rc=0`”；
- 发射器侧冒烟（非本卡强制，但建议）：用新出口改写 `emit/*` 的 3–5 个 `fprintf` 点，验证生成 C 可读。

## 3 不做

- 不做完整 `{expr}`（调用、运算符、下标）——仍是 D-035 §2 的收窄，扩展另行立卡；
- 不改 `print` / `println` 的零参语义与 LANG-35 的变参内核；
- 不在同一提交内做发射器大规模改写（狗粮化归 [SH-126](../selfhost/sh126-selfhost-large-unit-split-backlog.md) S10）；
- 不改所有权口径（`D-013` / `D-015`）。

## 4 判据

| # | 判据 |
| --- | --- |
| J1 | S1 选定的出口在 `ct build` / `ct compile` / `CT_LIR=0` 三入口行为一致 |
| J2 | 全类型白名单（`Str` / `String` / `char *` / `int` / `long` / `bool`）逐字节正确；`{{` / `}}` 仍为字面花括号 |
| J3 | `%` / `%n` / 内嵌 `\0` 行为与 LANG-35 一致（不作格式串、首 `\0` 截断） |
| J4 | 假成功路径清零：1.5 的 A / B 正确展开；`"n={n}".<非出口方法>` 硬错（`E-LANG-001` + 可执行文案），不允许“原始花括号且 rc=0” |
| J5 | 既有模板程序（`test/ast/lang32_t.sh` / `lang32_v.sh` / `lang33_charstr.sh` / `lang35_print.sh`）全绿且输出不变 |
| J6 | 文档：spec §4.82（中英）、`tutorial` §22（中英）、`codes.md` / `codes.en.md`、`glossary` 同批 |
| J7 | 门禁：`check-all` 8 门、`check-ast` 0 failed + fixpoint、`check-seed` 两轮逐字节、goldens 25/25、`check-warnings` 0、`check-docs` + `--selftest`、`g1`/`g6`/`g8` |
| J8 | `p85` / `p88` 语料与 `emitted_after` live pin 同批重钉；`bootstrap/` 与 `MANIFEST.sha256` 同批；**D1 重出 dist 并复跑 podman 冒烟** |

## 5 顺序（v1.2.0 tag 前）

**S1 形态已由所有者裁定为 c**（2026-11-30 “可以按你的建议来”）：b 为零分配内核并落 `lib/core`
（`FILE*` 由内置层映射），a 以 `String` 为 sink 建在 b 上；S2 静默路径**硬错**。

ARCH 定 b/a 的方法签名与 ABI 细节 → DEV 红证（1.5 的 A / B 先红）→ 实现 b → 实现 a →
S2 硬错 + 新标签 → S3 夹具 → 全门禁 + pin 重钉 + seed 两轮 → **D1 重出 dist** →
所有者手工 tag（D3）。

> 本卡落地后，`s10-closeout` 的 C21 转 ✅、D1 重开后再次 ✅，D3 才具备条件。
