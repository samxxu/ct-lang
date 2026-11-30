# LANG-37 · 模板字面量：缺值出口与流出口（`.format()` / `.fprint`）

| 项 | 值 |
| --- | --- |
| 模块 | lang / selfhost（模板展开与消歧）+ `lib/core`（`Str` / `String` / `Str.shim.h` 出口） |
| 定性 | 缺陷（旗舰能力缺值出口与流出口；`String` 无“值+文本”拼装手段） |
| 严重度 | **High**（模板在 selfhost / examples 使用数 0；发射侧 1,421 处写 `FILE*` 无法替换） |
| 锚点 | 2026-11-30，HEAD `d93b1c21`；所有者裁定“这个明显是 Template 的实现的 bug 呀，不能拖到 1.3，1.2 就要完成它”，并定“模板不得污染字符串语义、增加 `format()` 是对的”（§1.6 / S0） |
| 依据 | spec §4.82（[language-spec](../../docs/language-spec.md)）模板消歧表与 D-035 §2；[dogfooding 分析](../../docs/design/2026-11-30-selfhost-dogfooding-analysis.md) §4.2；REQ 实测探针（§1.3） |
| 状态 | open |
| 卡审阅 | EDITOR 2026-11-30：一 / 二 / 三审打回，**四审批准**（见 §6） |
| 卡批准 | EDITOR 2026-11-30 四审（非作者，见 §6.4） |
| 负责人 | ARCH（出口语义与 ABI）→ DEV（实现）→ REV（复核） |
| 交付窗口 | **v1.2.0（tag 前）**——所有者 2026-11-30 裁定。落地代价：`lib/core` 改动 → `p85`/`p88` 重钉、seed 两轮、goldens 25/25、**D1 dist 重出**（`95f7acfb…` 作废） |
| 关联 | [LANG-32](lang-32-variadic-methods-and-print-template.md)（模板字面量 T + 方法变参 V，`verified`）、[LANG-35](lang-35-unified-variadic-print.md)（`print`/`println` 统一内核，`verified`）、[REQ-FMT-1](../../docs/planning/requirements-pool.md)；`D-035` 扩展条件 |

## 1 问题

### 1.1 能力缺口：模板只有一个出口

spec §4.82 的触发位置是**字面量接收者**上的 `.print` / `.println`，展开目标是
`ct_str_emit_raw(...)` → 内核 `ct_str_emit` → `vfprintf(stdout, …)`。因此：

- **不能产值**：模板调用是语句，`String s = "n={n}";` 不会展开（D035-3b 的收窄）；
- **不能定向**：没有任何接受 `FILE *` 的出口。

后果：selfhost 发射侧写生成 C 用的是 `fprintf(out, …)` / `fputs(…, out)` / `fputc(…, out)`，
按 `grep -rho '<name>('` 计 `selfhost/ct-ast/backend/**` 合计 **1,421 处**（`fputs` 843 / `fprintf` 519 /
`fputc` 59；其中 1 处在注释里，词法去注释后为 1,420），
其中发射器目录 `backend/emit/` 占 **1,017 处**（`fputs` 602 / `fprintf` 358 / `fputc` 57）。
目的地是调用方传入的 `FILE *out`，模板一处都替换不了。
selfhost 与 examples 的 `.ct` 源码中模板字面量使用数为 **0**。

> 计数口径更正（EDITOR 签收 U2）：初稿把 1,421 记在 `backend/emit/`，实际 1,421 是
> `backend/**` 全域、`emit/` 是 1,017；两处均已按实测改写。

### 1.2 缺失出口：模板“有输出、无产物”

`"…{…}"` 出现在**非** `print` / `println` 方法上时，spec §4.82 消歧表规定“花括号按普通字符”，
配合字面量接收者的 `Str` 兜底（R2）得到普通字符串。**这是正确行为**（模板不污染字符串，§1.6）；
问题在于**没有任何方法能把模板变成值或写进别的流**——`.to_string()` 只做拷贝、`.len()` 只量长度、
`fprint` 不存在。于是“格式化出一个字符串”或“格式化写文件”这两种最基本的用法无解。

### 1.3 实测（REQ 2026-11-30，安装版 `ct v1.2.0`）

```ct
int main(void) {
    int n = 3;
    String s = "n={n}".to_string();
    s.println();          /* 输出:n={n} —— 按数据拷贝（正确行为，§1.6），但此处没有“格式化”出口 */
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
owner 裁定的口径是：**模板不污染字符串**，因此缺陷不是“字符串没被格式化”，而是
**模板根本没有值出口与流出口**——`.format()` / `.fprint(out)` 不存在，用户只能退到
`str_concat` + `snprintf`；而 `String` 上没有任何 `int` / `long` / `bool` 的转换入口，
“值 + 文本”这一最常用形态无解（§1.5）。`.to_string()` 上的花括号保持数据语义是**正确行为**，
不是缺陷（§1.6）。

### 1.5 消费端证据（REQ 2026-11-30 实测，安装版 `ct v1.2.0`）

| # | 消费端写法 | 实测结果 | 归类 |
| --- | --- | --- | --- |
| A | `String greet(char *name) { return "hello, {name}!"; }` | rc=0；输出 `hello, {name}!`（生成 C 直接搬字面量，无展开） | **裸字面量在值位置**：不可诊断（见 §1.6），只能靠文档 + 正确写法 |
| B | `String line = "user={u.name} age={u.age}"; line.println();` | rc=0；输出 `user={u.name} age={u.age}` | 同 A |
| A′ | `String greet(char *name) { return "hello, {name}!".format(); }` | **当前**：`no method 'format' on a string literal` | **本卡新增**：`.format()` 展开 → `String` |
| C | `"n={n}".fprintln(f);`（写 `FILE*`） | `error: no method 'fprintln' on a string literal` | 能力缺口 |
| D | `String t = s + "Tom";`（运算符拼串） | `error: invalid operands to binary expression ('struct String' and 'char[4]')` | 能力缺口（非缺陷） |

实测片段：

```console
$ ct build a_return.ct -o a_return && ./a_return
hello, {name}!
$ grep -n 'greet' .ctbuild/a_return.c
struct String greet(char * name) { ... }
$ ct check --types a_return.ct ; echo rc=$?
rc=0
```

补充事实（EDITOR 签收 U1 更正后）：`String` 的公开方法为 `len` / `char_len` / `byte_at` /
`codepoint_at` / `get` / `as_str` / `cstr` / `print` / `println` / `to_string` / `slice` /
`copy` / `refs` / `retain` / `release` / `drop`，**没有 `concat` / `append` / `format` 方法**；
但**有一个自由函数 `pub String str_concat(Str a, Str b)`**（`lib/core/String.h.ct`）。
所以“无任何拼串手段”的说法不成立——准确的表述是：

- 运算符 `+` 不支持（D）；
- `str_concat` 是**二元**的，N 个占位要 N−1 次调用、N−1 次新分配与中间 `String` 的
  `retain`/`release`；
- 混入 `int` / `long` / `bool` 时没有任何转换入口（`String` 无 `from_int` 一类方法，
  `.to_string()` 只存在于 `Str` / `String` 自身），仍要 `snprintf`（需 `#include <stdio.h>`，
  strict 边界还要 allow）或内部 `ct_str_alloc` + 手写转换。

即：**拼纯字符串有兜底（`str_concat`），拼“值 + 文本”没有**——这正是模板该补的位。

### 1.6 根本约束：模板**不得污染**字符串既有语义

所有者 2026-11-30 裁定（原话）：“**JSON 并不是 CT 语言的内置能力**，因此字符串根本不需要考虑
JSON 的问题。那是在 JSON 包中需要去考虑的。不过 template 不应该对 string 进行污染，这是对的。
所以增加 `format()` 也是对的。”

由此成立的边界：

- **字符串字面量的既有语义一律不动**：`"a{b}"` 在值位置仍是普通字符串；`.to_string()` /
  `.len()` / `.cstr()` / `.slice()` 仍按“数据”处理，**不新增任何诊断**；
- **模板的扩展只通过新的方法名 opt-in**：`.format()`（→ `String`）、`.fprint(out)` /
  `.fprintln(out)`（→ `FILE*`）。谁想要模板谁调用，字符串本身不被改变；
- **JSON（或任何下游格式）不是语言级约束**，只是“既有字符串语义不能动”这条规则的一个用例；
  ct-json 需要用 `{{` / `}}` 或绑定 `char *` / `Str` 自行处理，归该包自己的文档。

> 口径更正记录：初稿（`8b9fa8f6`）把 A / B 当作“可修缺陷”，并计划把非出口方法上的模板语法
> 改为硬错；EDITOR 二审（`5bb6c2c5`）实测 `"{\"a\":1}".len()` = 7、`"{{\"a\":1}}".len()` = 9
> （迁移不等价），证明硬错会破坏既有合法写法。已按所有者裁定改为“新方法名 opt-in + 零诊断”。

## 2 要求

### S0 已裁定：D1 方法名 opt-in（所有者 2026-11-30）

EDITOR 二审（`5bb6c2c5`）实测揭出的冲突：

```console
$ String s = "{\"a\":1}".to_string(); s.println();   -> {"a":1}   # 今天正常
$ "{\"a\":1}".len()                                   -> 7         # 今天正常
$ "{\"a\":1}".println()  -> error: malformed template placeholder …
$ "{{\"a\":1}}".len()                                 -> 9   （≠ 7，迁移不等价）
```

**裁定：D1。** 只有**新方法名**才带模板语义；`.to_string()` / `.len()` / `.cstr()` / `.slice()`
等既有方法一律保持数据语义，且**不新增诊断**。理由（所有者原话）：模板不得污染字符串既有语义；
下游格式（JSON 等）不是语言级约束。**DEV 可按 S1 命名开工。**

### S1 出口（所有者裁定：c 的结构 + D1 的命名）

| 方案 | 最终形态 | 状态 |
| --- | --- | --- |
| a 值语义 | **`"…{x}…".format()`** → `String`（**不用 `to_string`**，见 S0） | 采纳，建在 b 之上 |
| b 流定向 | `"…{x}…".fprint(out)` / `.fprintln(out)` → `FILE*` | 采纳为内核，零分配，展开结构与现状同构 |
| c 两者 | b 为内核，a 以 `String` 为 sink 建在 b 上 | 所有者裁定（2026-11-30） |

**b 的落位（REQ 建议，已获认可）**：入口放 `lib/core`，`FILE*` 由内置层映射（与
`Str.shim.h` 里已有的 `vfprintf` 同处）。理由：仓外项目是 strict 边界（实测 `#include <stdio.h>`
被拒），若要求消费端自己拿 `FILE*`，该 API 实际只有 `selfhost` 这类 allow 目录能用，本末倒置。

硬约束（任一方案都必须满足）：

- **只新增方法名，不改任何既有语义**：`.print` / `.println` / `.to_string` / `.len` / `.cstr` /
  `.slice` 的行为、`ct_str_emit*` 内核、D035-1…6 标签全部不变（§1.6）；
- `%` / `%s` / `%n` 永不作格式串（沿用 LANG-35 的 `"%.*s"` 常量格式口径）；
- **不新增任何诊断**：`"a{b}"` 在值位置仍是普通字符串；字面量接收者的 `.to_string()` / `.len()`
  继续按数据处理，**不得**报错、不得在不同 `--check-level` 下产生新输出；
- A′（`return "hello, {name}!".format();`）必须展开；A / B 保持字面语义，文档说明“要格式化请用
  `.format()`”；
- 语料侧不改变既有程序的生成 C（goldens 25/25 逐字节）——**本卡不收紧任何既有写法，因此不存在
  需迁移的用例**。

### S2 文档与消歧（与 S1 同批）

- spec §4.82 消歧表补两行：字面量接收者 + `.format()` / `.fprint(out)` / `.fprintln(out)` → 模板模式；
  其余方法名维持“花括号按普通字符”（**不变**）；
- `tutorial` §22、`glossary`（模板字面量词条）与中英镜像同批：给出“什么时候用 `.println()`、
  什么时候用 `.format()`、什么时候用 `.fprint(out)`”的三行对照；
- 不新增 D035 标签（本卡无误报面）；`codes.md` / `codes.en.md` 不需改动。

### S3 测试

- 正例：新出口在 `Vec`/`Map`/嵌套字段路径/`int`/`long`/`bool`/`char *`/`Str`/`String` 全类型白名单上
  逐字节正确；
- 负例：`{}`、未闭合、`{1+}`、`\{` 等既有 D035-4 在新出口上同样触发；
- 新出口正例：`"hello, {name}!".format()` → `hello, Tom!`；`"n={n}".fprintln(out)` 写文件内容正确；
- **反向夹具（防污染）**：`String s = "{\"a\":1}";`、`"{\"a\":1}".to_string()`、`"{\"a\":1}".len()`
  的输出/返回值与本卡落地**前逐字节一致**（7 字节、`{"a":1}`），且 `--check-level=error` 下不报错；
- `"n={n}".to_string()` 仍按数据拷贝（输出 `n={n}`），作为“既有语义不变”的显式用例，**不视为缺陷**；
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
| J2 | 全类型白名单（`Str` / `String` / `char *` / `int` / `long` / `bool`）逐字节正确；在**模板语境**（`.print` / `.println` / 新出口）中 `{{` / `}}` 仍为字面花括号，模板语境之外花括号仍是普通字符 |
| J3 | `%` / `%n` / 内嵌 `\0` 行为与 LANG-35 一致（不作格式串、首 `\0` 截断） |
| J4 | **零污染**：A′ 的 `.format()` 正确展开；`"{\"a\":1}".to_string()` / `.len()` / 裸字面量行为与落地前逐字节一致；全仓不新增任何诊断（`--check-level=warn/error` 输出与基线相同） |
| J5 | 既有模板程序（`test/ast/lang32_t.sh` / `lang32_v.sh` / `lang33_charstr.sh` / `lang35_print.sh`）全绿且输出不变 |
| J6 | 文档：spec §4.82（中英）、`tutorial` §22（中英）、`glossary` 同批；**不新增诊断标签，`codes.md` / `codes.en.md` 不动**（与 S2 一致） |
| J7 | 门禁：`check-all` 8 门、`check-ast` 0 failed + fixpoint、`check-seed` 两轮逐字节、goldens 25/25、`check-warnings` 0、`check-docs` + `--selftest`、`g1`/`g6`/`g8` |
| J8 | `p85` / `p88` 语料与 `emitted_after` live pin 同批重钉；`bootstrap/` 与 `MANIFEST.sha256` 同批；**D1 重出 dist 并复跑 podman 冒烟** |

## 5 顺序（v1.2.0 tag 前）

**S1 形态已由所有者裁定为 c**（2026-11-30 “可以按你的建议来”）：b 为零分配内核并落 `lib/core`
（`FILE*` 由内置层映射），a 命名为 **`.format()`**（不用 `to_string`）建在 b 上；
**不新增任何诊断**（D1 裁定，§1.6 / S2）。

ARCH 定 `.format()` / `.fprint` / `.fprintln` 的签名与 ABI 细节 → DEV 红证（**A′ 与 C 先红**：
`no method 'format'` / `no method 'fprintln'`；A / B 与既有 `.to_string()` / `.len()` 作为
不得破坏的反向夹具先绿）→ 实现 b → 实现 a → S2 文档与消歧 → S3 夹具 →
全门禁 + pin 重钉 + seed 两轮 → **D1 重出 dist** → 所有者手工 tag（D3）。

> 本卡落地后，`s10-closeout` 的 C21 转 ✅、D1 重开后再次 ✅，D3 才具备条件。

## 6 签收（EDITOR，2026-11-30，非作者）

> 独立复核：在 `/tmp/lang37ed` 用安装版 `ct v1.2.0` 自建探针复跑 A–F，并读生成的 `.ctbuild/*.c`；
> 不改实现，不改源码 / `lib/core` / `bootstrap/` / 版本号，不 push、不打 tag。
> 本段只审「任务与判据」：不代笔实现、不代 ARCH 定 ABI / 方法签名、不代 REV 复核。

### 6.1 一审（2026-11-30，非作者）—— 打回

| 项 | 值 |
| --- | --- |
| 签收人 | EDITOR（非作者，2026-11-30） |
| 结论 | **打回** |
| 复核环境 | `~/.local/bin/ct`（`ct v1.2.0`）；工作目录 `/tmp/lang37ed`；仓 HEAD `8b9fa8f6`（与卡锚点 `d93b1c21` 的 `selfhost/**` 同树） |
| 通过 | 缺陷方向成立：A–F 六条探针全部按卡复现（§6.1.1）；方案 c 的 b 落位与「仓外 strict 边界」自洽；落地代价登记完整；J1–J3、J5–J8 可验证 |
| 未过项 | U1–U3（§6.1.2）：两处事实与实测不符、J4 与 S2 自相矛盾 |

#### 6.1.1 一审 A–F 实跑清单

| # | 卡中声称 | 本次实测（`ct v1.2.0`） | 一致 |
| --- | --- | --- | --- |
| A | `rc=0`；输出 `hello, {name}!`；生成 C 搬字面量、无 retain / 展开 | `build rc=0`；`./a_return` → `hello, {name}!`；生成 C 为 `return ((struct String){ (char *)ct_str_lit_8238.d, … })`（静态字面量头，无展开） | ✅ |
| B | `rc=0`；输出 `user={u.name} age={u.age}` | `build rc=0`；`./b_struct` → `user={u.name} age={u.age}`；生成 C 同样指向静态字面量 | ✅ |
| C | `error: no method 'fprintln' on a string literal` | 同左，完整文案 `…: not a 'Str' method and no visible 'char *' binding; bind the literal to 'char *' or 'Str' first`（`rc=1`；实跑用 `"n={n}".fprintln(0)`，因 strict 边界下无 `#include` 不能引入 `FILE*`，报错点是方法解析、与实参无关） | ✅ |
| D | `error: invalid operands to binary expression ('struct String' and 'char[4]')` | 同左，原文逐字一致（`cc` 在生成 C 上报错；`ct build` 退出非零） | ✅ |
| E | `ct check --types a_return.ct` → `rc=0` | `rc=0`（门禁抓不住 A） | ✅ |
| F | `"n={n}".println()` → `n=3` | 输出 `n=3`，`rc=0` | ✅ |

补充复现（非 A–F，但支撑 §1.3 / §2 论证）：`String s = "n={n}".to_string()` 生成
`Str_to_string(&((struct Str){ (char *)"n={n}", … }))`、运行时输出 `n={n}`；仓外
`#include <stdio.h>` 被拒（`error: a strict C boundary forbids '#include'; use .m.ct or <base>.shim.h`），
说明 b 由 `lib/core` 的 shim 映射 `FILE*` 是必要且自洽的。

#### 6.1.2 一审未过项（U1–U3）

**U1 · §1.5 补充事实与实测不符。** 卡称 `String` 公开方法“只有 len / … / drop——没有 concat / append /
format”，并据此断言“今天消费端要拼一个字符串，只能 `snprintf` 进定长 buffer … 或用 `ct_str_alloc` +
手写 `memcpy`”。实测：

- 成员清单漏列公开 `cstr()`（`lib/core/String.h.ct`）；
- 更关键：公开自由函数 `pub String str_concat(Str a, Str b)` 存在（spec §4.70 与
  `guide-for-c-programmers`「字符串拼接用 `str_concat`」均已记录），消费端可直接使用——

  ```ct
  String t = str_concat(s.as_str(), "Tom".as_str());   /* 实测 rc=0，输出 xTom */
  ```

故“只能 snprintf / ct_str_alloc + memcpy”不成立。缺口本身仍成立（`str_concat` 会分配、不展开模板、
不提供 `FILE*` 出口），但该证据句必须改写为可复现的事实。

**U2 · §1.1 计数归属错误。** 卡称 `selfhost/ct-ast/backend/emit/` 去注释实测 1,421 处
（`fputs` 843 / `fprintf` 519 / `fputc` 59）。本次去注释实测（词法去注释后按 `\bname\s*\(` 计）：

- `backend/emit/` = **1,016**（`fprintf` 358 / `fputs` 601 / `fputc` 57）；
- `backend/**` = **1,420**（`fprintf` 519 / `fputs` **842** / `fputc` 59）——即卡中数字实际对应
  `backend/**`（另含 `lir/` 389、`tir/` 10、`verify/` 5），不是 `emit/`；`fputs` 为 842 非 843。

缺口结论不变（发射器确实写 `FILE *out`、模板无一处可替换），但路径与数字须按实测更正，
否则后续复核会拿错口径。注：同一归属也出现在 `requirements-pool.md` 的 `REQ-FMT-1` 与
`s10-closeout` C21 行，应由 REQ 一并更正（本段不改其结论性文字）。

**U3 · J4 与 S2 自相矛盾，判据不可机械验证。** J4 要求 `"n={n}".<非出口方法>` 硬错为
“`E-LANG-001` + 可执行文案”；但 S2 明写“新增标签沿用 D035 本地标签族（**不新增 `E-` registry 码**）”，
且 `docs/diagnostics/codes.md` 的 `E-LANG-001` 已被 LANG-36 的整结构浅拷贝**独占**。J4 既无法按
S2 验证，又会造成诊断码语义串扰。J4 应改为 D035 新本地标签（如 `D035-8`）并给出稳定、可执行的文案。

#### 6.1.3 一审修正后重签条件

- U1：把 §1.5 的“只能 snprintf / ct_str_alloc”改为事实（承认公开 `str_concat(Str, Str)`），并补 `cstr()`；
- U2：把 1,421 的归属改为 `selfhost/ct-ast/backend/**`（或明确“emit/ + lir/”），并按实测重写分项；
- U3：J4 的诊断码与 S2 统一为 D035 本地标签，不占用 `E-LANG-001`；
- 三处修好后，A–F 复跑保持 §6.1.1 的结论即可重签；**状态在实现落地前仍为 `open`**。

### 6.2 二审（2026-11-30，非作者）

> 依据 REQ 修正提交 `999812b3`（U1 / U2 / U3 + 新增 §1.6）。独立复跑：工作目录 `/tmp/lang37v2`，
> 安装版 `ct v1.2.0`；不改实现、不改源码 / `lib/core` / `bootstrap/` / 版本，不 push / 不打 tag。
> 仍只审「任务与判据」：不代笔实现、不代 ARCH 定 ABI / 方法签名、不代 REV 复核。

#### 6.2.1 结论

| 项 | 值 |
| --- | --- |
| 签收人 | EDITOR（非作者，2026-11-30，二审） |
| 结论 | **打回** |
| U1 | **关闭**：§1.5 已承认 `pub String str_concat(Str a, Str b)` 并补 `cstr()`；实测见 §6.2.2 A |
| U2 | **关闭（附标签 nit）**：`backend/**` 1,421（843/519/59）、`emit/` 1,017（602/358/57）按指令的 `grep -rho 'name('` 全部复现；但“去注释”与数字不符（见 U7） |
| U3 | **关闭**：S2 改用 D035 本地标签并注明 `E-LANG-001` 归 LANG-36；但示例号 `D035-7` 已被占用（见 U6） |
| §1.6 | **不成立（打回主因）**：见 U4 / U5 |
| 剩余未过项 | U4、U5（阻断）；U6、U7（同批修） |

#### 6.2.2 A–E 实测

| 项 | 要求 | 实测（`ct v1.2.0`） | 判定 |
| --- | --- | --- | --- |
| A | `str_concat` 存在且行为一致；`Str` / `String` 有 `cstr()` | `str_concat(s.as_str(), "Tom".as_str())` → `rc=0`，输出 `xTom`；`t.as_str()` / `t.cstr()` 均可用；`lib/core/Str.h.ct:124`、`lib/core/String.h.ct:119` 各有 `pub char *cstr()` | ✅ U1 关闭 |
| B | `backend/**` 843/519/59、`emit/` 602/358/57 | 按 `grep -rho 'name('` 逐项复现：backend 843 / 519 / 59（合计 1,421），emit 602 / 358 / 57（合计 1,017）；去注释版少 1（1,420 / fputs 842，差在 `Emitter.h.ct:1252` 注释） | ✅ U2 关闭（标签 nit 见 U7） |
| C | JSON 事实与转义写法 | `String s = "{\"a\":1}"; s.println()` → `{"a":1}`；`"{\"a\":1}".len()` = **7**；`"{{\"a\":1}}".len()` = **9**；`"{{\"a\":1}}".println()` → `{"a":1}`（内容 7 字节，含换行共 8 字节） | ⚠️ §1.6 的“8 字节 / 迁移等价”不实（U4） |
| D | §1.6 收窄是否自洽 / J4 是否可验证 | **不自洽**：`"{\"a\":1}".len()` 与 `"n={n}".<非出口方法>` 同属“字面量接收者 + 方法调用 + 花括号”，S2 无判据区分；且按 S1 a 把 `.to_string()` 设为模板出口后，`"{\"a\":1}".to_string()`（今天 `rc=0` → `{"a":1}`）会像今天的 `"{\"a\":1}".println()` 一样报 `malformed template placeholder …`（该文案已实测） | ❌ U5 |
| E | 新增事实 / 前后一致 | 发现 U4（`.len()` 迁移不等价）、U5（JSON 与 `to_string` 冲突）、U6（`D035-7` 已占用；D035 标签不在 `codes.md`）、U7（引用不存在的“U4”；“去注释”标签与数字不符） | ❌ |

`"{\"a\":1}".println()` 的实测原文（支撑 D 的预测）：

```console
$ ct build j3.ct -o j3
j3.ct:2:5: error: malformed template placeholder: a placeholder takes a name or
  a field path (escape literal braces as '{{' and '}}')
ctc: 1 error(s) generated
```

#### 6.2.3 剩余未过项

**U4 · §1.6 / S2 的迁移写法不成立。** 卡称 `"{{\"a\":1}}"` “仍输出 8 字节内容 `{"a":1}`”、
迁移写法 `"{{\"a\":1}}".len()` “内容不变（8 字节）”。实测：

| 写法 | 结果 |
| --- | --- |
| `"{\"a\":1}".len()` | `7` |
| `"{{\"a\":1}}".len()` | **`9`**（`.len()` 不是模板方法，`{{` / `}}` 按普通字符计） |
| `"{{\"a\":1}}".println()` | 输出 `{"a":1}`（内容 7 字节；含 `println` 换行共 8 字节） |

即 `.println()` 侧可把 8 字节理解为含换行，但 **`.len()` 侧不等价（9 ≠ 7）**——`{{` 转义在非模板
方法上不生效。真正可行的迁移是先把字面量绑到变量（`String t = "{\"a\":1}"; t.len()`），或规定
“只有能解析成**合法占位**（`{ident}` / `{a.b}`）才进入模板 / 硬错”；后者还能让
`"{\"a\":1}".len()` 根本不需要迁移。§1.6、S2 的兼容性段、S3 的“迁移前后逐字节”夹具须按其一改写。

**U5 · §1.6 的收窄与 a 出口冲突，J4 不可机械验证。** §1.6 要求“裸字面量保持字面”，但 S1 a 把
`.to_string()` 定为模板值出口后，`"{\"a\":1}".to_string()`（当前 `rc=0` → `{"a":1}`）会进入模板
解析并撞上非法占位——与今天的 `"{\"a\":1}".println()` 同一失败路径（§6.2.2 已录原文）。卡未登记
该回归，也未给 `to_string` 的迁移写法。

更根本：J4 同时要求 `"n={n}".<非出口方法>` 硬错、又要求“JSON 写法保持原语义”，而
`"{\"a\":1}".len()` 与 `"n={n}".len()` 同属“字面量接收者 + 方法调用 + 花括号”，卡未给出区分判据。
必须由 ARCH 定死触发条件（建议：**只有能解析成合法占位时才进入模板 / 硬错，否则按普通字符**），
并据此同步改写 §1.6、S2、S3、§5 与 J4；否则 J4 无法判定，A′ 的“缺陷”定性也无法与 JSON 安全共存。

**U6 · `D035-7` 已被占用；D035 标签的登记处不是 `codes.md`。** spec §4.82 的本地标签表为
D035-1 / 2 / 3 / 3b / 4 / 5 / 6；`D035-7` 已在 §4.23 用于“变参 trait 方法签名不一致”（spec 行 1403）。
S2 的示例“如 `D035-7`”是重复占用，应改为 `D035-8` 或交由 ARCH 在 D-035 errata 分配。
另：S2 要求“码表 `codes.md` / `codes.en.md` 同批”，但 D035-1…6 并不登记在 `codes.md`（那里只有
`E-` 码，check-docs 的 48 codes 即此），D035 标签的登记处是 spec §4.82 表；应改为“spec §4.82
本地标签表同批”。

**U7 · 引用与措辞（非阻断，同批修）。**

- §1.6 结论段“EDITOR 签收 U4 记录此区分”：本席 §6 一审未过项只有 U1–U3，无 U4；应改为
  “本卡 §1.6 记录此区分”或另立编号。
- §1.1 称“去注释实测 1,421”：该数按 `grep -rho 'fputs('`（**未**去注释）复现；去注释后为
  1,420（`fputs` 842），差 1 处是 `selfhost/ct-ast/backend/emit/Emitter.h.ct:1252` 的注释。
  建议改为“按 `grep -rho '<name>('` 计”或去掉“去注释”。

#### 6.2.4 二审修正后重签条件

- U4：把迁移写法改为“先绑变量”或“合法占位才触发”，并删掉 `.len()` 侧“8 字节等价”的表述；
- U5：由 ARCH 在 §1.6 / S1 定死触发判据，登记 `"{\"a\":1}".to_string()` 的回归与迁移，并据此统一
  J4 / S2 / S3 / §5；
- U6：新标签号避开 `D035-7`，登记处改为 spec §4.82 本地标签表；
- U7：修正 U4 引用与“去注释”措辞；
- 以上修好后，A–E 复跑保持 §6.2.2 结论即可重签；**状态在实现落地前仍为 `open`**。

### 6.3 三审（2026-11-30，非作者）

> 依据 REQ 提交 `876b5392`（所有者 2026-11-30 裁定 D1：新方法名 opt-in、模板不污染字符串、
> JSON 非语言级约束、值出口命名 `.format()`）。独立复跑：工作目录 `/tmp/lang37v3`，安装版
> `ct v1.2.0`；不改实现，不改源码 / `lib/core` / `bootstrap/` / 版本，不 push、不打 tag。
> 只审「任务与判据」：不代笔实现、不代 ARCH 定 ABI / 方法签名、不代 REV 复核。

#### 6.3.1 结论

| 项 | 值 |
| --- | --- |
| 签收人 | EDITOR（非作者，2026-11-30，三审） |
| 结论 | **打回**（方向已对，遗留为文档 / 判据一致性，见 U7′–U10） |
| U4 | **关闭**：D1 下 `.len()` 不再被诊断，`"{\"a\":1}".len()` 保持 7；§1.6 的 7 / 9 只作误区记录，S3 反向夹具按原值 |
| U5 | **关闭**：值出口改名 `.format()`，`"{\"a\":1}".to_string()` 不受影响（实测 `{"a":1}`，`rc=0`） |
| U6 | **关闭**：S2 明写“不新增 D035 标签、`codes.md` 不改”，`D035-7` 不再被占用 |
| U7 | **部分关闭**：§1.6 已只引用真实提交 `8b9fa8f6` / `5bb6c2c5`；但“去注释 1,421”仍在（U7′） |
| 剩余未过项 | U7′、U8、U9（阻断）；U10（nit） |

#### 6.3.2 A–E 实测

| 项 | 要求 | 实测（`ct v1.2.0`） | 判定 |
| --- | --- | --- | --- |
| A | `.format()` / `.fprintln()` 报 `no method`；名字未被占用 | `"n={n}".format()` → `error: no method 'format' on a string literal: …`；`"n={n}".fprintln(0)` → `error: no method 'fprintln' on a string literal: …`；`lib/core/` 中 `fprint` / `fprintln` 标识符为 0，`format(` 调用为 0（仅注释 / 散文出现 “format”，另有 C 的 `fprintf(` 调用） | ✅ |
| B | 零污染基线（J4 反向） | `String s = "{\"a\":1}".to_string(); s.println()` → `{"a":1}`；`"{\"a\":1}".len()` = **7**；`"n={n}".to_string()` → `n={n}`；默认 / `--check-level=error` / `--check-level=warn` 三档均 `rc=0`、无诊断 | ✅ |
| C | 默认 `--check-level` 与“零新增诊断”自洽 | `Driver.h.ct:815-820`：`ct build` 默认 `types_level = 2`（error）；映射 `off=0 / warn=1 / error=2`（`:871-873`）。本卡不加诊断，故默认 error 下无新增阻断，无“warning 变阻断”隐患 | ✅ 自洽 |
| D | U4–U7 关闭判断 | U4 ✅（D1 无迁移，`.len()` 保持 7）；U5 ✅（`.format()` 不碰 `to_string`）；U6 ✅（无新标签）；U7 部分（引用已修，“去注释”仍在） | U4–U6 关闭；U7 部分 |
| E | 新不一致 | 发现 U7′（“去注释 1,421”，实测去注释 1,420）、U8（标题仍“静默假成功”）、U9（J6 与 S2 对 `codes.md` 相反）、U10（J2 的 `{{` / `}}` 表述缺语境） | ❌ |

关键实测原文：

```console
$ ct build a1.ct -o a1
a1.ct:3:16: error: no method 'format' on a string literal: not a 'Str' method and
  no visible 'char *' binding; bind the literal to 'char *' or 'Str' first
$ ct build a2.ct -o a2
a2.ct:3:5: error: no method 'fprintln' on a string literal: not a 'Str' method and
  no visible 'char *' binding; bind the literal to 'char *' or 'Str' first
$ ./b1        # String s = "{\"a\":1}".to_string(); s.println(); "{\"a\":1}".len()
{"a":1}
len=7
$ ./b2        # "n={n}".to_string() 后 println
n={n}
```

#### 6.3.3 剩余未过项

**U7′ · “去注释”措辞仍与数字不符。** §1.1 仍写“**去注释实测** `backend/**` 合计 1,421 处”。
实测：按 `grep -rho '<name>('`（未去注释）恰为 843 / 519 / 59；去注释后为 **1,420**（`fputs` 842），
差 1 处是 `selfhost/ct-ast/backend/emit/Emitter.h.ct:1252` 的注释。数字可用，但“去注释”标签与
1,421 不符；`requirements-pool.md` 的 `REQ-FMT-1` `why` 同此（`s10` C21 未写“去注释”，无此问题）。
建议改为“按 `grep -rho '<name>('` 计”或去掉“去注释”。

**U8 · 标题仍写“静默假成功”，与本卡结论相反（阻断）。** 卡标题（第 1 行）、
`requirements-pool.md` 的 `REQ-FMT-1` 标题、`s10-closeout` C21 行及 §13 仍为“模板字面量静默假成功…”，
而本卡 §1.4 / §1.6 已明确“`.to_string()` 输出 `n={n}` 是**正确行为**、不是缺陷”，缺陷改为
“缺值出口与流出口”。标题与结论相反会让 DEV / REV 误以为要“修掉静默路径”。建议标题改为
“模板字面量：缺值 / 流出口（`.format()` / `.fprint`）”或加“（已重新定性为缺出口）”，三处同批。

**U9 · J6 与 S2 对 `codes.md` 的口径相反（阻断）。** J6 写“文档：…、`codes.md` / `codes.en.md`、
`glossary` 同批”，S2 写“不新增 D035 标签（本卡无误报面）；`codes.md` / `codes.en.md` **不需改动**”。
“同批”意味着要改，二者相反，DEV 无法同时满足。J6 应删去 `codes.md` / `codes.en.md`，或改为
“核对无改动”。

**U10 · J2 的 `{{` / `}}` 表述缺语境（nit）。** D1 下 `{{` / `}}` 只在模板语境（`print` / `println` /
`.format()` / `.fprint`）生效：实测 `"{{\"a\":1}}".println()` → `{"a":1}`，而 `"{{\"a\":1}}".len()` = **9**
（非模板方法按普通字符）。J2 的“`{{` / `}}` 仍为字面花括号”应补“（模板语境下）”，否则易被读成
全局规则。

#### 6.3.4 三审修正后重签条件

- U7′：把“去注释 1,421”改为可复现口径（或去掉“去注释”），卡与 `REQ-FMT-1` 同批；
- U8：卡 / `REQ-FMT-1` / `s10` C21 三处标题与本卡“缺出口”定性对齐；
- U9：J6 与 S2 统一 `codes.md` 口径；
- U10：J2 补“模板语境下”限定；
- 以上为文档 / 判据一致性修订，**不改 D1 方向与 §1–§5 的实质内容**；修好后 A–E 复跑保持
  §6.3.2 结论即可重签，**状态在实现落地前仍为 `open`**。

### 6.4 四审（2026-11-30，非作者）—— 批准

> 依据 REQ 提交 `9aa54dce`（U7′ / U8 / U9 / U10 修订）。独立复跑：工作目录 `/tmp/lang37v3`（沿用
> 三审探针），安装版 `ct v1.2.0`；不改实现，不改源码 / `lib/core` / `bootstrap/` / 版本，不 push、
> 不打 tag。只审「任务与判据」：不代笔实现、不代 ARCH 定 ABI / 方法签名、不代 REV 复核。

#### 6.4.1 结论

| 项 | 值 |
| --- | --- |
| 签收人 | EDITOR（非作者，2026-11-30，四审） |
| 结论 | **批准**（只批准任务与判据；实现未开始，`状态` 保持 `open`） |
| U7′ | **关闭**：§1.1 改为“按 `grep -rho '<name>('` 计 1,421（1 处在注释，词法去注释后 1,420）”，与实测一致 |
| U8 | **关闭**：卡 / `REQ-FMT-1` / `s10`（Q-28、C21、§13）/ dogfooding §4.2 标题均改为“缺值出口与流出口”；`静默假成功` 仅剩 §6 评审史 |
| U9 | **关闭**：J6 改为“不新增诊断标签，`codes.md` / `codes.en.md` 不动（与 S2 一致）” |
| U10 | **关闭**：J2 已限定“在**模板语境**（`.print` / `.println` / 新出口）中 `{{` / `}}` 仍为字面花括号，模板语境之外花括号仍是普通字符” |
| 剩余未过项 | 无（仅 1 条非阻断观察，见 §6.4.3） |

#### 6.4.2 A–E 实测 / 核对

| 项 | 要求 | 实测 / 核对 | 判定 |
| --- | --- | --- | --- |
| A | 两种计数口径与卡中措辞一致 | `grep -rho '<name>('`：`fputs` 843 / `fprintf` 519 / `fputc` 59，合计 **1,421**；词法去注释：`fputs` 842 / `fprintf` 519 / `fputc` 59，合计 **1,420**（差 1 处为 `Emitter.h.ct:1252` 注释）。卡 §1.1 逐字一致 | ✅ |
| B | 四份文档正文 / 标题无“静默假成功” | `grep -rn '静默假成功'` 仅命中 `lang-37` 的 §6 内 3 行（§6.3 评审史），四份文档的标题与正文均为 0；`Q-28` / `C21` / §13 / `REQ-FMT-1` 标题、dogfooding §4.2 均改口径 | ✅ |
| C | J6 与 S2 一致；J2 带语境 | J6“……`codes.md` / `codes.en.md` 不动（与 S2 一致）”；S2“……`codes.md` / `codes.en.md` 不需改动”；J2 已含“模板语境 / 之外”两种情形 | ✅ |
| D | 全卡口径终检 | §1.2 / §1.4 / §1.5（A、B、A′、C、D 五行）/ §1.6 / S0 / S1（五条）/ S2 / S3 / §3 / J1–J8 / §5：统一为“缺值 / 流出口、既有字符串语义不动、零新增诊断”；正文无“硬错 / 新增诊断”残留（仅 §1.6 的“口径更正记录”叙述已废弃的硬错方案，属历史） | ✅ |
| E | 可批准性 | 范围 = 只加 `.format()` / `.fprint` / `.fprintln` 三个方法名；J1–J8 可机械验证；代价已登记（`lib/core` → p85/p88 重钉、seed 两轮、goldens 25/25、D1 dist 重出 `95f7acfb…` 作废）；设计边界（D1、不污染、JSON 归下游）由所有者裁定 | ✅ |

#### 6.4.3 非阻断观察（不改判据，供 REQ 择机处理）

`docs/design/2026-11-30-selfhost-dogfooding-analysis.md` §6.3 的立卡行仍写
“`"…{x}…".to_string()` 或 `fprint(out, …)` 类入口”，与 D1（`.format()` 取代 `to_string`）不一致。
该行属“立卡时的方案候选”历史描述，且指向“见卡 §2”，不影响本卡判据与实现；建议下次顺手改为
`.format()`。本段不代改该文件。

#### 6.4.4 批准范围与后续

- 本批准只覆盖**任务与判据**（S1 的三个方法名、S2 文档、S3 夹具、J1–J8、§5 顺序）；不代笔实现、
  不代 ARCH 定 `.format()` / `.fprint` / `.fprintln` 的签名与 ABI、不代 REV 复核。
- `状态` 保持 `open`，实现落地并经 DEV 红绿 + REV 复核后才可转 `verified`。
- 落地后按 J8 重钉 `p85` / `p88`、`bootstrap/` / `MANIFEST.sha256`，并重出 D1 dist 复跑 podman 冒烟。
