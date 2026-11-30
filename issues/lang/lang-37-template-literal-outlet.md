# LANG-37 · 模板字面量：静默假成功 + 无非 stdout 出口

| 项 | 值 |
| --- | --- |
| 模块 | lang / selfhost（模板展开与消歧）+ `lib/core`（`Str` / `String` / `Str.shim.h` 出口） |
| 定性 | 缺陷（静默不处理占位 = 假成功）+ 能力缺口（不能产值、不能定向输出） |
| 严重度 | **High**（旗舰能力在旗舰代码里用不了；静默假成功无诊断） |
| 锚点 | 2026-11-30，HEAD `d93b1c21`；所有者裁定“这个明显是 Template 的实现的 bug 呀，不能拖到 1.3，1.2 就要完成它” |
| 依据 | spec §4.82（[language-spec](../../docs/language-spec.md)）模板消歧表与 D-035 §2；[dogfooding 分析](../../docs/design/2026-11-30-selfhost-dogfooding-analysis.md) §4.2；REQ 实测探针（§1.3） |
| 状态 | open |
| 卡审阅 | EDITOR 2026-11-30 一审 / 二审均**打回**（非作者，见 §6） |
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
**去注释实测 `selfhost/ct-ast/backend/**` 合计 1,421 处**（`fputs` 843 / `fprintf` 519 / `fputc` 59），
其中发射器目录 `backend/emit/` 占 **1,017 处**（`fputs` 602 / `fprintf` 358 / `fputc` 57）。
目的地是调用方传入的 `FILE *out`，模板一处都替换不了。
selfhost 与 examples 的 `.ct` 源码中模板字面量使用数为 **0**。

> 计数口径更正（EDITOR 签收 U2）：初稿把 1,421 记在 `backend/emit/`，实际 1,421 是
> `backend/**` 全域、`emit/` 是 1,017；两处均已按实测改写。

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
缺陷在于“**有明确模板意图、却静默退化成普通字符串**”：`"…{…}".to_string()` 释放了“我在做模板”
的信号（字面量接收者 + 格式化方法），编译器却当普通字符拷贝且零诊断——这是假承诺。
而裸字面量（`return "hello, {name}!";`）**不能**按缺陷处理，因为 JSON / 代码生成依赖花括号是数据
（§1.6），只能靠正确写法与文档。两类的边界是本卡的核心设计输入。

### 1.5 消费端证据（REQ 2026-11-30 实测，安装版 `ct v1.2.0`）

| # | 消费端写法 | 实测结果 | 归类 |
| --- | --- | --- | --- |
| A | `String greet(char *name) { return "hello, {name}!"; }` | rc=0；输出 `hello, {name}!`（生成 C 直接搬字面量，无展开） | **裸字面量在值位置**：不可诊断（见 §1.6），只能靠文档 + 正确写法 |
| B | `String line = "user={u.name} age={u.age}"; line.println();` | rc=0；输出 `user={u.name} age={u.age}` | 同 A |
| A′ | `String greet(char *name) { return "hello, {name}!".to_string(); }` | **当前**：rc=0，仍输出 `hello, {name}!`（`to_string` 只做 `Str` 兜底拷贝） | **可修**：待 a 落地后应正确展开 |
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

### 1.6 关键约束：裸字面量**不能**改成报错（JSON 安全）

实测（`/tmp/lang37json/j.ct`）：

```ct
String s = "{\"a\":1}";            // rc=0，输出 {"a":1}
int n = "{\"a\":1}".len();         // rc=0，n=7
```

JSON / 代码生成里花括号是**正常数据**。若把“值位置的裸字面量含 `{}`”改成硬错，等价于禁止
`String json = "{\"k\":1}";` 这类写法，会直接打断 ct-json 等下游。因此：

- **裸字面量（值位置、无接收者方法）含花括号 → 必须保持普通字符串，不诊断**。A / B 属此类，
  本卡不改其语义；
- 可诊断、可修的是**字面量接收者 + 方法调用**：`"…{…}".to_string()` / `.fprintln(out)` 等。
  `to_string` 是模板的“值出口”，落地后 A′ 会正确展开；其余方法（如 `.len()`）上的模板语法按
  §2 S2 硬错——**这会收紧 `"{\"a\":1}".len()` 这类写法**，迁移方式是 `{{` / `}}` 转义
  （`"{{\"a\":1}}"` 仍输出 8 字节内容 `{"a":1}`，需在 §2 S2 与 tutorial 逐例写明）。

**结论（修正后）：`ct build` 与 `ct check --types` 对 A / B 不报，但这不是可诊断缺陷，而是
“裸字面量保持字面”的必然结果；真正的缺陷是 `to_string()` 这个值出口在静默假成功（A′），
以及缺失 `fprint` 出口（C）。** EDITOR 签收 U4 记录此区分（初稿把 A / B 当作可修缺陷，已更正）。

## 2 要求

### S0 设计待决（2026-11-30 EDITOR 二审阻断，待所有者裁定）

EDITOR 二审实测（`5bb6c2c5`）发现：把 `.to_string()` 设为模板出口会**打断今天合法的写法**——

```console
$ # 今天：JSON 字面量可以正常 to_string / len
$ String s = "{\"a\":1}".to_string(); s.println();   -> {"a":1}
$ "{\"a\":1}".len()                                   -> 7
$ # 若 to_string 变成模板出口，则与 println 同路：
$ "{\"a\":1}".println()  -> error: malformed template placeholder …
$ # 且“转义迁移”并不等价：
$ "{{\"a\":1}}".len()                                 -> 9   （≠ 7）
```

即：**花括号既是模板语法又是 JSON 数据**，`to_string` / `len` 目前站在“数据”一边；把它们拉进模板，
等于收紧已发布语义（违反 Z6 冻结），且没有等价的迁移写法。两个可选设计：

| 设计 | 做法 | 代价 |
| --- | --- | --- |
| **D1 方法名 opt-in（REQ 建议）** | 只有**新方法名**才带模板语义：`.format()`（→`String`）、`.fprint(out)` / `.fprintln(out)`（→`FILE*`）；`.to_string()` / `.len()` / `.cstr()` 一律保持数据语义 | `.to_string()` 上的占位仍是“拷贝”，靠 **warning**（`--check-level=warn`）提示“这里像模板，用 `.format()`”；不破坏任何既有程序 |
| **D2 扩到 to_string** | 把 `.to_string()` 也拉进模板 | 破坏 `"{\"a\":1}".to_string()`（变硬错），与 Z6 冲突；迁移不可等价 |

REQ 建议 **D1**：出口用新名字，静默陷阱用 warning 而非硬错。这样“模板可用”（出口齐）与“JSON 可用”（数据不收紧）同时成立。
**此节结论未定前，S1 的 a/b 命名、S2 的硬错范围、J4 均不可施工，DEV 不得开工。**

### S1 出口（所有者 2026-11-30 裁定：方案 c；命名与范围见 S0，待 D1/D2 裁定后锁定）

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
- **静默路径清零（所有者已批准收紧，范围以 §1.6 为界）**：**字面量接收者 + 方法调用**上的模板语法，
  若方法既不是 `print` / `println` 也不是新出口，**一律硬错**（新标签，文案指向
  “改用 `.fprint(out)` / `.to_string()`，或用 `{{` / `}}` 转义字面花括号”），不再“按普通字符放行”；
- **裸字面量（值位置、无接收者方法）不得被诊断**，保持普通字符串——这是 JSON 安全前提（§1.6）；
- A′（`return "hello, {name}!".to_string();`）必须正确展开；A / B 维持字面语义并在文档中说明正确写法；

- 语料侧不改变既有程序的生成 C（goldens 25/25 逐字节），除非该程序正落在被收紧的字面量接收者
  方法调用上（此类必须在卡内逐例列出，含 `"{\"a\":1}".len()` 这类需迁移写法）。

### S2 静默路径处置（与 S1 同批；所有者已批准收紧为硬错）

- `"…{…}".<非出口方法>` → **硬错**。诊断文案必须可执行，例如：
  `template placeholders have no effect here; use '.fprint(out)' / '.to_string()', or write '{{' / '}}' for literal braces`；
  位置指向字面量 `"`；
- 新增标签沿用 **D035 本地标签族**（如 `D035-7`，不新增 `E-` registry 码；`E-LANG-001`
  是 LANG-36 已占用的码，本卡不得复用），码表 `codes.md` / `codes.en.md` 同批；
- spec §4.82 消歧表（“含模板语法 + 不是出口方法”一行改为硬错）、`tutorial` §22 与中英镜像同批更新；
- **兼容性说明**：这是语义收紧（原“按普通字符放行”变为报错），但**只影响字面量接收者的方法调用**：
  裸字面量（含 JSON 文本）不受影响。需要 ARCH 确认的边界：`"{\"a\":1}".len()` 这类
  “拿长度/切片”的合法用法会被误伤，迁移写法 `"{{\"a\":1}}".len()` 内容不变（8 字节 `{"a":1}`），
  必须逐例写入 tutorial 迁移段；仓内 `test/ast/lang32*.sh` 与 `examples/` 已核查无此写法。

### S3 测试

- 正例：新出口在 `Vec`/`Map`/嵌套字段路径/`int`/`long`/`bool`/`char *`/`Str`/`String` 全类型白名单上
  逐字节正确；
- 负例：`{}`、未闭合、`{1+}`、`\{` 等既有 D035-4 在新出口上同样触发；
- 假成功回归：A′（`.to_string()` 出口）必须展开为 `hello, Tom!`；`"n={n}".<其它方法>` 必须硬错；
  **A / B 必须保持字面语义**（防回归：不得因本卡改动而让裸字面量开始展开，否则 JSON 立即被破坏）；
  另加 JSON 保护夹具：`String json = "{\"k\":1}";` 与 `"{\"a\":1}".len()` 的迁移前后行为逐字节记录；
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
| J4 | 假成功路径清零（范围见 §1.6）：A′ 正确展开；`"n={n}".<非出口方法>` 以**新 D035 本地标签**硬错（rc≠0 + 可执行文案，标签号由 ARCH 在 D-035 errata 分配）；**裸字面量 A / B 与 JSON 写法保持原语义**（反向夹具） |
| J5 | 既有模板程序（`test/ast/lang32_t.sh` / `lang32_v.sh` / `lang33_charstr.sh` / `lang35_print.sh`）全绿且输出不变 |
| J6 | 文档：spec §4.82（中英）、`tutorial` §22（中英）、`codes.md` / `codes.en.md`、`glossary` 同批 |
| J7 | 门禁：`check-all` 8 门、`check-ast` 0 failed + fixpoint、`check-seed` 两轮逐字节、goldens 25/25、`check-warnings` 0、`check-docs` + `--selftest`、`g1`/`g6`/`g8` |
| J8 | `p85` / `p88` 语料与 `emitted_after` live pin 同批重钉；`bootstrap/` 与 `MANIFEST.sha256` 同批；**D1 重出 dist 并复跑 podman 冒烟** |

## 5 顺序（v1.2.0 tag 前）

**S1 形态已由所有者裁定为 c**（2026-11-30 “可以按你的建议来”）：b 为零分配内核并落 `lib/core`
（`FILE*` 由内置层映射），a 以 `String` 为 sink 建在 b 上；S2 静默路径**硬错**。

ARCH 定 b/a 的方法签名与 ABI 细节 → DEV 红证（**A′ 与 C 先红**；A / B 与 JSON 两侧作为
不得破坏的反向夹具先绿）→ 实现 b → 实现 a → S2 硬错 + 新标签 → S3 夹具 →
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
