# LANG-37 · 模板字面量：缺值出口与流出口（`.format()` / `.print_to`）

| 项 | 值 |
| --- | --- |
| 模块 | lang / selfhost（模板展开与消歧）+ `lib/core`（`Str` / `String` / `Str.shim.h` 出口） |
| 定性 | 缺陷（旗舰能力缺值出口与流出口；`String` 无“值+文本”拼装手段） |
| 严重度 | **High**（模板在 selfhost / examples 使用数 0；发射侧 1,421 处写 `FILE*` 无法替换） |
| 锚点 | 2026-11-30，HEAD `d93b1c21`；所有者裁定“这个明显是 Template 的实现的 bug 呀，不能拖到 1.3，1.2 就要完成它”，并定“模板不得污染字符串语义、增加 `format()` 是对的”（§1.6 / S0） |
| 依据 | spec §4.82（[language-spec](../../docs/language-spec.md)）模板消歧表与 D-035 §2；[dogfooding 分析](https://github.com/samxxu/ct-governance/blob/main/docs/design/2026-11-30-selfhost-dogfooding-analysis.md) §4.2；REQ 实测探针（§1.3） |
| 状态 | verified |
| 进度 | 已交付并 `verified`（DEV 实现 → 两轮 REV → D1 dist 重出 → EDITOR 签收 2026-11-30）；证据见下行「处置证据」与 §9 |
| ARCH 签名 | [2026-11-30-lang37-38-arch-signatures.md](https://github.com/samxxu/ct-governance/blob/main/docs/design/2026-11-30-lang37-38-arch-signatures.md) §1：`.format()` 编译器展开（白名单渲染表 + `ct_str_append*` 内核）；`print_to` / `println_to` 参数定 **`void *`**（strict 边界下 `FILE` 名不可见，`void *` 两界通用，不新增 `.m.ct`）；开放问题 A1–A5 已裁定 |
| 卡审阅 | EDITOR 2026-11-30：一 / 二 / 三 / 五 / 六审打回，四审批准已作废，**七审批准**（见 §6） |
| 卡批准 | EDITOR 2026-11-30 七审（非作者，见 §6.7） |
| 负责人 | ARCH（出口语义与 ABI）→ DEV（实现）→ REV（复核） |
| 交付窗口 | **v1.2.0（tag 前）**——所有者 2026-11-30 裁定。落地代价：`lib/core` 改动 → `p85`/`p88` 重钉、seed 两轮、goldens 25/25、**D1 dist 重出**（`95f7acfb…` 作废） |
| 关联 | [LANG-32](lang-32-variadic-methods-and-print-template.md)（模板字面量 T + 方法变参 V，`verified`）、[LANG-35](lang-35-unified-variadic-print.md)（`print`/`println` 统一内核，`verified`）、[LANG-38](lang-38-builtin-string-helper-naming.md)（同批：`lib/core` 命名退场，共用一次 pin 重钉与一次 dist 重出）、[REQ-FMT-1](../../docs/planning/requirements-pool.md)；`D-035` 扩展条件 |
| 处置证据 | DEV 2026-11-30（基线 `04822605`）：红证 `3034d12a` → 同批实现 `b3e0eb05` → seed/pin `118af582` → 归档符号面 `869e6a9d` → README `6b0222de`（均为 HEAD `4cd575ff` 祖先；源分支等价链 `08b8a35d`/`cf69b91e`/`5be420c9`/`bf888021`/`9cd5ff13` 逐对 `git patch-id --stable` 相同）；LANG-38 红夹具补回 `f3a539a1`（`test/ast/lang38_concat.sh`，`sha256 50ad0a77…`，树与源分支 `351c19ef` 逐字相同）。两轮 REV：[第一轮](../../docs/reviews/2026-11-30-lang37-38-rev.md)（基线 `9b81891b`）判 LANG-38 `reopened`（同批夹具缺失、`check-ast 1804/1/6`）、LANG-37 J7 因同一原因红；[第二轮](../../docs/reviews/2026-11-30-lang37-38-rev2.md)（基线 `f3a539a1`）判 **LANG-38 J1–J6 verified、LANG-37 J1–J7 verified**，J8 仅差 D1 dist/podman（U1）。D1 已从最终源码重出：`de6f1b5f577d0d8c0a163e16adb1e5732cfe3d3f8df4fdcbb946710ffa65d914`（2,237,671 B），podman linux/amd64 冒烟通过（`ct v1.2.0` / `ctc v1.2.0` / `01_greeter` / `52_box_new`），记录于 `4cd575ff`。门禁（rev2 独立复跑）：`check-all: OK (8 hard gates green)`、`check-ast 1804 passed, 0 failed, 7 skipped`、fixpoint 3 轮、`check-seed` 两轮、goldens 25/25、warnings 630/0、`check-docs` OK + selftest 16、`g1`/`g6`/`g8` OK。EDITOR 签收 2026-11-30（非作者，只落状态与证据，见 §9）。 |

> 状态以顶部表格与「处置证据」为准；正文 §6/§8 中出现的 `open` / `reopened` 均为当时的评审与签收记录，不表示当前状态。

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
`print_to` 不存在。于是“格式化出一个字符串”或“格式化写文件”这两种最基本的用法无解。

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
**模板根本没有值出口**——`.format()` 不存在，`print`/`println` 又只写 stdout，用户只能退到
`str_concat` + `snprintf`；而 `String` 上没有任何 `int` / `long` / `bool` 的转换入口，
“值 + 文本”这一最常用形态无解（§1.5）。`.to_string()` 上的花括号保持数据语义是**正确行为**，
不是缺陷（§1.6）。

### 1.5 消费端证据（REQ 2026-11-30 实测，安装版 `ct v1.2.0`）

| # | 消费端写法 | 实测结果 | 归类 |
| --- | --- | --- | --- |
| A | `String greet(char *name) { return "hello, {name}!"; }` | rc=0；输出 `hello, {name}!`（生成 C 直接搬字面量，无展开） | **裸字面量在值位置**：不可诊断（见 §1.6），只能靠文档 + 正确写法 |
| B | `String line = "user={u.name} age={u.age}"; line.println();` | rc=0；输出 `user={u.name} age={u.age}` | 同 A |
| A′ | `String greet(char *name) { return "hello, {name}!".format(); }` | **当前**：`no method 'format' on a string literal` | **本卡新增**：`.format()` 展开 → `String` |
| C | `"n={n}".fprintln(f);`（写 `FILE*`） | `error: no method 'fprintln' on a string literal` | 能力缺口（S0 后改为：`format()` 之后再经 `Str`/`String.println_to(out)` 写出；探针用名 `fprintln` 系 C 风格缩写，按 spec §5.1 改为 `println_to`） |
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
- **模板只通过 `.format()` 一个方法名 opt-in**（所有者第二次裁定，见 S0）；`print` / `println`
  不解析花括号；`Str` / `String` 的 `print_to(out)` / `println_to(out)` 只做纯写出；
- **JSON（或任何下游格式）不是语言级约束**，只是“既有字符串语义不能动”这条规则的一个用例；
  ct-json 需要用 `{{` / `}}` 或绑定 `char *` / `Str` 自行处理，归该包自己的文档。

> 口径更正记录：初稿（`8b9fa8f6`）把 A / B 当作“可修缺陷”，并计划把非出口方法上的模板语法
> 改为硬错；EDITOR 二审（`5bb6c2c5`）实测 `"{\"a\":1}".len()` = 7、`"{{\"a\":1}}".len()` = 9
> （迁移不等价），证明硬错会破坏既有合法写法。已按所有者裁定改为“新方法名 opt-in + 零诊断”。

## 2 要求

### S0 最终裁定：模板**只归口 `.format()`**（所有者 2026-11-30 第二次裁定）

所有者原话：“**template 归口为 format 方法解析吧，其他的都不要去改动它，就按照 string 的字面量来。
print 一类的方法，保持透传到底层的 C 函数。行为不变除了参数变形外**。”

据此确定职责边界（**这是本卡唯一的模板入口定义**）：

| 方法 | 是否解析 `{}` | 职责 |
| --- | --- | --- |
| `"…{x}…".format()` | **是（唯一入口）** | 展开占位 → 新 `String` |
| `"…{x}…".print()` / `.println()` | **否** | 纯透传到底层 C 输出（`ct_str_emit` → `vfprintf`），花括号按普通字符 |
| `.to_string()` / `.len()` / `.cstr()` / `.slice()` | 否 | 数据语义，不变 |
| `Str` / `String` 的 `.print()` / `.println()` | 否 | 同上，透传 |

**连带效果（必须同批交付）**：

- `"{\"a\":1}".println()` 由“报 malformed template placeholder”变为**正常打印**——这是净简化；
- LANG-32 的模板模式从 `print`/`println` **迁移**到 `.format()`：spec §4.82 的消歧表、D035-1…6
  的触发位置、D035-3b（模板不能出现在值位置）都要随之改写；`test/ast/lang32_t.sh` 的
  **29 行 / 37 个 `{ident}` 字面量**（实测）改为 `.format()` 或改走 printf 语义；
  其中 `test/ast/lang32_t.sh:103-121` 的 **D2.7「零分配 + 分段写」断言随本裁定废止**——
  模板唯一入口 `.format()` 必然分配 `String`，该断言改为验证 `.format()` 的展开正确性
  （所有者 2026-11-30 第三次裁定：“**不应该搞这种组合式的方法呀，只留一个 format 就行，单一职责**”）；
- `"…{x}…".print_to(out)` / `.println_to(out)` **不存在**（模板只归口 `format`）。需要写文件时：
  `"…{x}…".format().println_to(out)`，即在 `Str` / `String` 上提供 `print_to(out)` / `println_to(out)`
  这类**纯写出**方法（不解析模板），落 `lib/core`（`FILE*` 由内置层映射；仓外 strict 边界下可用）。

### S1 交付清单（按 S0 的边界）

| # | 交付 | 说明 |
| --- | --- | --- |
| 1 | 字面量 `.format()` → `String` | **唯一模板入口**（所有者第三次裁定：单一职责，不设 `format_into` 组合变体）；展开写进 `String` sink（零 `%` 解析，沿用 LANG-35 的字节语义）。代价如实登记：模板路径必然分配 `String`，D2.7 的零分配承诺随之废止 |
| 2 | `print` / `println` 移除模板模式 | 行为回到“纯透传”；`ct_str_emit*` 内核不变 |
| 3 | `Str` / `String` 的 `.print_to(out)` / `.println_to(out)` | 纯写出到 `FILE*`，**不解析**花括号；落 `lib/core`。**命名按 spec §5.1**：`fprint`/`fprintln` 是 C 风格缩写（`f` 不是动作动词），违反 Ct 命名约定；`print_to`/`println_to` 与 `to_string`/`to_lower` 同构（动词 + 介词 + 目标） |
| 4 | 文档与测试迁移 | spec §4.82（中英）、tutorial §22（中英）、glossary、`docs/decisions/D-035.md`（触发位置 errata）、`lang32_t.sh` / `lang32_v.sh` / `lang32_r2.sh` / `lang35_print.sh`；**`codes.md` 不动**（其中无 D035 条目） |
| 5 | **发射器实测（1.2 内完成，不推 v1.3）** | 用 `.format().println_to(out)` 改写 `emit/*` 3–5 个 `fprintf` 点，实测并记录单点分配开销；若不可接受，由 ARCH 在 SH-126 S10 中裁定是否引入零分配变体（届时另立卡） |

硬约束：

- `%` / `%s` / `%n` 永不作格式串（沿用 LANG-35 的 `"%.*s"` 常量格式口径）；
- 值位置的裸字面量（`return "hello, {name}!";`）**仍是普通字符串**，不新增诊断；
- 用户语料生成 C：凡不使用模板的程序逐字节不变（goldens 25/25）；**使用模板的程序按迁移规则改写**，
  必须在卡内逐例列出并给改前/改后输出。

### S2 迁移与兼容（tag 前，需在 spec 写明）

- 迁移规则一句话：**要格式化 → `.format()`；要打印 → 直接 `print`/`println`（printf 语义）**；
- 现有写法 `"…{…}".println()` 在新语义下打印字面花括号，属**语义迁移**（tag 前允许，须在
  `docs/history/phase-log.md` 记一行）；
- 不新增 D035 标签号（沿用 D035-1…6，仅触发位置从 print/println 移到 format）。

### S3 测试

- 正例：`.format()` 在 `Vec`/`Map`/嵌套字段路径/`int`/`long`/`bool`/`char *`/`Str`/`String`
  全类型白名单上逐字节正确；
- 负例：`{}`、未闭合、`{1+}`、`\{` 等既有 D035-4 在 `.format()` 上触发（触发位置由 print 迁来）；
- **迁移夹具（print 不再解析）**：`"a {x}".println()` 输出 `a {x}`（字面）；`"a {x}".format().println()`
  输出 `a 1`；`"{\"a\":1}".println()` 输出 `{"a":1}`（此前为 malformed 错误）；
- **反向夹具（防污染）**：`String s = "{\"a\":1}";`、`"{\"a\":1}".to_string()`、`"{\"a\":1}".len()`
  的输出/返回值与本卡落地**前逐字节一致**（7 字节、`{"a":1}`），且 `--check-level=error` 下不报错；
- 文件写出：`"a {x}".format()` 结果为 `a 1`，`.println_to(out)` 写入内容与之**逐字节相同**（不二次解析）；
- 发射器侧冒烟（非本卡强制）：用 `.format().println_to(out)` 改写 `emit/*` 的 3–5 个 `fprintf` 点，记录分配次数与可读性。

## 3 不做

- 不做完整 `{expr}`（调用、运算符、下标）——仍是 D-035 §2 的收窄，扩展另行立卡；
- 不改 `print` / `println` 的零参语义与 LANG-35 的变参内核（只移除其中的模板解析）；
- 不在同一提交内做发射器大规模改写（狗粮化归 [SH-126](../selfhost/sh126-selfhost-large-unit-split-backlog.md) S10）；
- 不改所有权口径（`D-013` / `D-015`）。

## 4 判据

| # | 判据 |
| --- | --- |
| J1 | `.format()` 与 `print`/`println`（透传）在 `ct build` / `ct compile` / `CT_LIR=0` 三入口行为一致 |
| J2 | `format()` 的类型白名单（`Str` / `String` / `char *` / `int` / `long` / `bool`）逐字节正确；`{{` / `}}` 只在 `.format()` 内为字面花括号 |
| J3 | `%` / `%n` / 内嵌 `\0` / **NULL `char *`** 行为与 LANG-35 一致（不作格式串、首 `\0` 截断、NULL 不崩） |
| J4 | **零污染**：`"{\"a\":1}".println()` / `.to_string()` / `.len()` 与裸字面量行为符合 S0（println 打字面、其余逐字节同前）；不新增诊断 |
| J5 | 迁移后全绿：`lang32_t.sh`（29 行迁移；**D2.7 零分配断言废止**，改为 `.format()` 展开正确性断言）/ `lang32_v.sh` / `lang32_r2.sh` / `lang33_charstr.sh` / `lang35_print.sh`，**改前/改后输出逐条记录在卡内** |
| J6 | 文档：spec §4.82（中英）、`tutorial` §22（中英）、`glossary` 同批；**不新增诊断标签，`codes.md` / `codes.en.md` 不动**（与 S2 一致） |
| J7 | 门禁：`check-all` 8 门、`check-ast` 0 failed + fixpoint、`check-seed` 两轮逐字节、goldens 25/25、`check-warnings` 0、`check-docs` + `--selftest`、`g1`/`g6`/`g8` |
| J8 | `p85` / `p88` 语料与 `emitted_after` live pin 同批重钉；`bootstrap/` 与 `MANIFEST.sha256` 同批；**D1 重出 dist 并复跑 podman 冒烟** |

## 5 顺序（v1.2.0 tag 前）

**边界已由所有者第二次裁定锁定**（2026-11-30，S0）：模板**只归口 `.format()`**；
`print` / `println` 回归纯透传；`print_to` / `println_to` 只作为 `Str` / `String` 的纯写方法。

顺序：

1. ~~ARCH 定签名与 ABI~~ ✅ 已完成（见头部 ARCH 签名行，2026-11-30）；
2. DEV 红证：`"…".format()` → `no method 'format'`；红证同时固定“print 不再解析”的期望输出；
3. 移除 print/println 的模板模式（`ct_str_emit*` 内核与变参不动）；
4. 实现 `.format()`（展开进 `String` sink）；实现 `Str`/`String` 的 `print_to`/`println_to`（纯写出）；
5. 迁移 `lang32_t.sh`（29 行；D2.7 零分配断言废止改展开断言）+ spec/tutorial/glossary 中英 +
   `D-035.md` errata（`codes.md` 不动）；
6. 全门禁 + `p85`/`p88` 重钉 + seed 两轮 → **D1 重出 dist** → 所有者手工 tag（D3）。

> 本卡落地后，`s10-closeout` 的 C21 转 ✅、D1 重开后再次 ✅，D3 才具备条件。

## 6 签收（EDITOR，2026-11-30，非作者）

> **口径变更（两次）**：① 所有者第二次裁定（“template 归口为 format 方法解析，print 一类保持
> 透传”）；② 所有者第三次裁定（“**不应该搞这种组合式的方法呀，只留一个 format 就行，单一职责**”
> ——`format_into` 取消，D2.7 零分配承诺随之废止）。凡 §6.1–6.7 中提到“`format_into` /
> 零分配形态 / `.fprint(out)` 作为模板出口 / 既有字符串语义不变 / 范围只加三个方法名”的表述，
> **一律以 §2 S0/S1 当前文本为准**。§6 保留为评审历史。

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

### 6.5 五审（2026-11-30，非作者）

> 依据 REQ 提交 `60238aa8`（所有者第二次裁定：**模板只归口 `.format()`**、`print`/`println` 纯透传；
> 以及“这几个问题全部在 V1.2 中实现，不要推到 1.3”）。独立复核：`/tmp/lang37v5` + 静态核对；
> 不改实现，不改源码 / `lib/core` / `bootstrap/` / 版本，不 push、不打 tag。
> 只审「任务与判据」：不代笔实现、不代 ARCH 定 ABI / 方法签名、不代 REV 复核。

**范围已变更**：§6.1–6.4 针对旧范围（`.fprint` 作模板出口、`print` 仍解析、只加三个方法名）的
“四审批准”**作废**；本结论以 §2 S0 为准。

#### 6.5.1 结论

| 项 | 值 |
| --- | --- |
| 签收人 | EDITOR（非作者，2026-11-30，五审） |
| 结论 | **打回**（S0 方向成立；2 个阻断项 + 1 组计数/边界 nit 待修，见 §6.5.4） |
| 四审 | **作废**：S0 改变了 `print` 语义、出口集合与迁移面，旧批准的对象已不存在 |
| 通过 | S0 职责表自洽（`format` 唯一解析入口；`print` 透传；`fprint`/`fprintln` 纯写）；`.format()` / `Str`/`String.fprint` 当前确不存在（`grep -rn 'fprint\\|format' lib/core` 仅注释与 C 的 `fprintf`）；D 项合并排期成立（见 §6.5.3） |
| 未过项 | E1（`lang32_t.sh` D2.7 零分配 / 分段断言未处理）、E2（`codes.md` 目标与 J6 矛盾）、E3（计数与 NULL 边界，nit） |

#### 6.5.2 C 项实测：新范围的自洽漏洞

| 检查点 | 实测 | 结论 |
| --- | --- | --- |
| 32 处迁移能否等价改写 | `test/ast/lang32_t.sh:78-80` 是 `"…{…}".println()`；`:103-121` 的 D2.7 断言生成 C 的分段形状（`^        (ct_str_emit_raw\|printf)\(`）且 `grep -Eq 'malloc\|str_concat\|String_'` → `bad "zero allocation"`；期望输出在 `:92-94` | **不能等价**：`.format()` 必然分配 `String`、生成 C 不再是 `ct_str_emit_raw` 行；改 `.format().println()` 会让 D2.7 与期望输出一起变红 |
| `format()` 值语义与 `ct_str_emit` 对齐 | 卡 S1#1 说“零 `%` 解析、沿用 LANG-35 字节语义”；J3 覆盖 `%` / `%n` / 内嵌 `\0` | 可验证；但 **NULL `char *`** 占位未写（J3 缺一档） |
| D035 触发位置迁移 | `grep -n 'D035\\|D-035\\|D035-' docs/diagnostics/codes.md` → **无命中**（D035 表只在 spec §4.82） | S1#4 与 §5 写“改 `codes.md` 的 D035 触发位置”是**错目标**；J6“`codes.md` 不动”反而正确 → E2 |
| 32 处计数 | `lang32_t.sh` 实测：29 行 `print/println` 含花括号、37 个 `{ident}` 字面量 | “32”不精确（E3，nit） |

#### 6.5.3 D 判断：合并排期是否成立

成立。LANG-37（`String.h.ct` 增 `format` / `fprint` / `fprintln`）与 LANG-38（同文件删
`str_concat` / `str_dup` / `str_dup_len`）都改**同一个 unit**，`emitted_after` live pin 与
`p85`/`p88` 语料都指向该 unit。两卡落在**同一棵最终树**后再重钉一次、seed 两轮一次、dist 重出一次，
确实省掉一轮；代价是单次 diff 更大、bisect 更难——这是风险，不是判据问题。

#### 6.5.4 未过项

**E1 · `lang32_t.sh` D2.7 的零分配 / 分段断言未处理（阻断）。** 卡 S2 只说“`"…{…}".println()`
打印字面花括号，属语义迁移”，J5 只要求“改前/改后输出逐条记录”。但 D2.7 是**结构性断言**：
它要求模板展开的生成 C 只有 `ct_str_emit_raw` / `printf` 行，且不含 `malloc|str_concat|String_`。
新语义下：
- `println` 变纯透传 → 期望输出（`:92-94`）与分段形状都要改；
- 改走 `.format().println()` → 必然出现 `String_` 分配，D2.7 的“zero allocation”必红。

卡必须**显式裁定** D2.7 的去向（删掉 / 改为只覆盖 `println` 透传 / 改成“`format` 按设计分配、不再
保证零分配”），并在 J5 里把这条列进逐条记录；否则 DEV 无法在不改测试保证的前提下“全绿”。

**E2 · `codes.md` 目标错误且与 J6 矛盾（阻断）。** S1#4 与 §5 第 5 步都写“`codes.md` 的 D035 触发
位置”，但 `codes.md` / `codes.en.md` 里根本没有 `D035` / `D-035` 条目（实测零命中），D035 标签表在
spec §4.82；J6 又写“`codes.md` / `codes.en.md` 不动”。同一张卡三处口径不一。应把 S1#4 / §5 改为
“spec §4.82 的 D035 触发位置（`codes.md` 不动）”，与 J6 对齐。

**E3 · 计数与边界（nit，同批修）。**
- “`lang32_t.sh` 32 处”实测为 29 行 `print/println` 含花括号 / 37 个 `{ident}` 字面量，宜按实测写；
- J3 未覆盖 `char *` 为 `NULL` 的占位行为，建议补一档（或明确“沿用 LANG-35，NULL 走 `%s` 的
  `(null)`”）；
- S1#5 的“若不可接受，ARCH 在 1.2 内裁定是否加 `format_into(sink)`”是条件交付，但没有对应判据；
  建议要么写成 ARCH 决策点并给判据，要么明确“不在本卡范围”。

#### 6.5.5 修正后重签条件

- E1：显式处理 D2.7（含期望输出与分段断言），J5 记录该项；
- E2：S1#4 / §5 的 `codes.md` 改为 spec §4.82，与 J6 对齐；
- E3：按实测改计数、补 NULL、给 `format_into` 定性；
- 修好后按 §2 S0 语义复跑红证（`.format()` 不存在、`"…{…}".println()` 打印字面）与迁移夹具即可重签；
  **状态在实现落地前仍为 `open`**。

### 6.6 六审（2026-11-30，非作者）

> 依据 REQ 提交 `762b095b`。独立复核：`git grep` 实测 + 读 `test/ast/lang32_t.sh` /
> `docs/decisions/D-035.md` / `lib/core`；不改实现，不改源码 / `lib/core` / `bootstrap/` / 版本，
> 不 push、不打 tag。只审「任务与判据」。

#### 6.6.1 结论

| 项 | 值 |
| --- | --- |
| 签收人 | EDITOR（非作者，2026-11-30，六审） |
| 结论 | **打回**（E1–E3 实质关闭；仅剩 J5′ 一处判据不可满足 + 2 条 nit） |
| E1 | **关闭**：S1#1′ 立 `format_into(out)` 为同一解析器的零分配形态，S0 明确“D2.7 必须改针对 `format_into`，不能改成 `.format().println()`”；方向成立 |
| E2 | **关闭**：`docs/decisions/D-035.md` **存在**，且确为 D035 标签登记处（`:72`/`:75` D035-5/6、`:101`/`:108` D035-4、`:138` D035-3b、`:176` D035-7、`:196` D035-8）；S1#4、§5 第 5 步、J6 已统一为“`D-035.md` errata + spec §4.82，`codes.md` 不动” |
| E3 | **关闭**：J3 已含 **NULL `char *`**（“NULL 不崩”）；“29 行 / 37 个 `{ident}` 字面量”与本席实测一致 |
| 未过项 | **F1**（J5′ 的 grep 口径不可满足，阻断）；F2、F3（nit，同批修） |

#### 6.6.2 A–F 实测

| 项 | 实测 | 判定 |
| --- | --- | --- |
| A 计数 | 见 LANG-38 §6.2：`git grep -o` 并集 122 处 / 74 文件；排除 `lib/core/String.h.ct`（6 处）后恰为 **116 处 / 73 文件**，与卡一致；lang36 46/37、各目录分布逐项一致 | ✅ |
| B 两发射点 | `Lower.h.ct:2803` 与 `EmitInit.h.ct:286` 均为把 `"str_dup_len("` **写进生成 C**（前者 `memcpy` 进 buffer、后者 `fputs(..., self->out)`），非检测；漏改则生成 C 引用已删函数 → `cc` 报错 | ✅ |
| C `format_into` 能否保住 D2.7 | D2.7 现有判据（`lang32_t.sh:109-117`）= `grep -E '^        (ct_str_emit_raw\|printf)\('` 取分段行 + `grep -Eq 'malloc\|str_concat\|String_'` 判零分配。`format_into` 若是“分段 **`fwrite`** 直写”，**形状 grep 取不到行**（名字不符、行首 8 空格也随发射位置变） | ⚠️ 见 F1 |
| D `D-035.md` | 文件存在，D035-1…8 均在其中；`codes.md` 无 D035（五审已实测） | ✅ |
| E J3 / J5′ / 计数 | J3 含 NULL；计数一致；J5′ 的“零分配”半句可机械验证，“沿用 D2.7 的 grep 判据”不可 | 部分 |
| F 全卡口径 | S0 / S1 / S2 / S3 / J1–J8 / §5 已统一为“`format` 唯一解析入口、`print` 透传、`format_into` 零分配、`Str`·`String` 纯写出”；J1–J4、J6–J8 可机械验证；与 LANG-38 同批一次 pin / dist 自洽 | 除 J5′ 外 ✅ |

#### 6.6.3 未过项

**F1 · J5′“沿用 D2.7 的 `grep` 判据”不可满足（阻断）。** S1#1′ 把 `format_into` 定义为“分段
`fwrite` 直写”，而 D2.7 的形状判据只认 `^        (ct_str_emit_raw|printf)\(` 两种行首。
`fwrite` 行既不在白名单里，行首缩进也取决于新的发射位置，因此“分段写”这半句按现文案**验不出来**。
可保留的只有“零分配”那半句（`malloc|String_|str_concat` 不得出现）。J5′ 应拆写为：
“生成 C 中该行不含 `malloc` / `String_` / `str_concat`（沿用 D2.7 零分配判据）；分段形状按
`format_into` 的新行（`fwrite` 等）重钉，并在卡内给出新 grep 与缩进”。

**F2 · “`format()` 在内部转调它（`format_into`）”语义不通（nit，但需改）。** `format()` 返回
`String`，`format_into(out)` 写 `FILE*`，二者 sink 不同，`format()` 无法靠调用 `format_into(FILE*)`
得到 `String`。应改为“共用同一解析器与分段循环：`format()` 用 `String` sink、`format_into(out)` 用
`FILE*` sink”，把可共享的东西说清楚。

**F3 · 发射器冒烟两处口径不一（nit）。** S1#5 要求“用 `.format_into(out)` 改写 `emit/*` 3–5 点，
`.format().fprintln(out)` 作对照”，而 S3 末条仍写“用 `.format().fprintln(out)` 改写 3–5 个 `fprintf`
点（非本卡强制）”。同一实验两种写法、强制与否也不一致，应以 S1#5 为准统一。

#### 6.6.4 修正后重签条件

- F1：J5′ 拆成“零分配沿用 + 形状按新行重钉”，并给出新 grep；
- F2：S1#1′ 改为“共用解析器，两种 sink”；
- F3：S3 发射器冒烟与 S1#5 对齐；
- 以上均为文案 / 判据精度修订，不动 S0 语义与交付范围；修好后即可重签，**状态仍为 `open`**。

### 6.7 七审（2026-11-30，非作者）—— 批准

> 依据 REQ 提交 `9c975c20`。独立复核：实跑 grep（BSD grep 2.6.0-FreeBSD / `git grep`）+
> 读 J5′ / S1#1′ / S1#5 / S3 与 LANG-38 的 J1 / S2；不改实现，不改源码 / `lib/core` /
> `bootstrap/` / 版本，不 push、不打 tag。只审「任务与判据」。

#### 6.7.1 结论

| 项 | 值 |
| --- | --- |
| 签收人 | EDITOR（非作者，2026-11-30，七审） |
| 结论 | **批准**（只批准任务与判据；实现未开始，`状态` 保持 `open`） |
| F1 | **关闭**：J5′ 零分配只沿用 D2.7 反向判据，分段形状改由本卡新增夹具固定，并明写“不复用 `^        (ct_str_emit_raw\|printf)\(`” |
| F2 | **关闭**：S1#1′ 改为“共用解析器、各自 sink（`String` / `FILE*`），`format()` 不是 `format_into` 的转调” |
| F3 | **关闭**：S3 冒烟写“与 S1#5 同一口径——`.format_into(out)` 主测 + `.format().fprintln(out)` 对照” |
| 剩余阻断项 | 无（2 条非阻断注记见 §6.7.3） |

#### 6.7.2 A–E 实测 / 核对

| 项 | 实测 | 判定 |
| --- | --- | --- |
| A 词边界口径（LANG-38 J1） | 三行样例（`str_dup(x)` / `ct_str_concat(a,b,c,d)` / `str_concat(a,b)`）：plain `grep -E '\b(…)\s*\('` 命中 2 行、**排除 `ct_str_concat`**；朴素版命中 3 行。仓内 `.h`：朴素命中 `Str.shim.h:79` / `:308`，词边界 **0**；`CharStr.m.ct:70` 在词边界下也 **0** | ✅ |
| B J5′ 可验证性 | “不含 `malloc\|String_\|str_concat`”可直接 grep；分段形状由新增夹具固定、期望行在卡内贴出——**期望行目前尚未贴出**，属交付时回填项（见 §6.7.3） | ✅（附回填义务） |
| C F2 / F3 口径 | S1#1′、S1#5、S3 三处一致：`format_into` 零分配主测、`.format().fprintln(out)` 对照；`format()` 不再被写成 `format_into` 的转调 | ✅ |
| D `String.h.ct` 6 处 | 实测 `:249` / `:254` / `:261` 三个定义 + `:15` / `:16` / `:259` 三处注释 = **6**；S2 计数行写“已排除”，分布行写“属被排除的自身文件”，不再自相矛盾 | ✅ |
| E 可批准性 | 范围（`format` 唯一解析入口、`print` 透传、`format_into` 零分配、`Str`/`String` 纯写出、命名退场）明确；J1–J8 与 LANG-38 J1–J6 可机械验证；代价已登记（同改 `String.h.ct` → 一次 `p85`/`p88` 重钉、seed 两轮、goldens 25/25、一次 D1 dist 重出）；边界由所有者两次裁定 | ✅ |

#### 6.7.3 非阻断注记（执行侧，不改判据）

- **J5′ 的期望行须由 DEV 在交付时回填到卡内**（当前只有判据、没有具体期望行）；回填后 J5′ 才具备
  “照着 grep 对答案”的形态。
- **LANG-38 J1 的搜索域建议限定到 tracked 源**：本机实测其字面命令 `grep -rnE … .` 会扫进 `.temp/`
  （14,896 条噪声）；真实源码 `lib` 5 + `selfhost` 3 + `test` 100 + `examples` 6 + `docs` 1 = 115 行。
  另：**本机 `git grep` 不支持 `\b`**（同一模式实测 0 命中，会造成假绿），J1 必须用卡中写的 plain
  `grep -rnE`，不可换成 `git grep`。

#### 6.7.4 批准范围与后续

- 只批准任务与判据（S0 职责表、S1 交付含 `format_into`、S2 迁移、S3 夹具、J1–J8、§5 顺序）；
  不代笔实现、不代 ARCH 定 `.format()` / `.format_into()` / `fprint` / `fprintln` 的签名与 ABI、不代 REV 复核。
- `状态` 保持 `open`；与 LANG-38 落在同一棵最终树后再重钉 `p85` / `p88`、seed 两轮、重出 D1 dist。

## 7 REV 复核执行步骤（LANG-37 + LANG-38 同批，非作者独立复跑）

> 前提：DEV 已按 §5 顺序提交实现（红→绿证据齐、pin 已重钉）。REV 不得复用 DEV 的工作目录，
> 全部从**最终 HEAD 全新 clone 或 `git clean -fdx`** 后开始。以下 R1–R10 逐条执行并留原始输出。

### R1 环境基线

```
git log --oneline -3            # 记录被复核 HEAD
git status --porcelain          # 必须为空
CT_SOURCE_DIR=/Users/samxx/dsh-ws/ct-lang ./install.sh   # 重装到独立前缀或覆盖安装
ct --version                    # 期望 v1.2.0
```

### R2 LANG-37 正例（J1/J2：format 唯一入口）

在 `/tmp/rev37/` 建独立工程，逐条 `ct build` + 运行，记录 rc 与 stdout 逐字节：

1. `String g = "hello, {name}!".format();`（`char *name`）→ `hello, Tom!`；
2. 类型白名单各一例：`Str` / `String` / `char *` / `int` / `long` / `bool` 占位；
3. 嵌套路径：`{u.name}`、`{v[0].k}`（若在白名单内）、`Map` 取值路径；
4. `{{` / `}}` 在 `.format()` 内为字面花括号；
5. 三入口一致性：同程序分别走 `ct build` / `ct compile` / `CT_LIR=0 ct build`，输出逐字节相同（J1）。

### R3 LANG-37 透传回归（J4：print 一族行为不变除参数变形）

1. `"n={n}".println()` → 输出 `n={n}`（字面，不再展开）；
2. `"{\"a\":1}".println()` → 输出 `{"a":1}`，**rc=0**（此前 malformed 硬错，本卡废止）；
3. LANG-35 全部既有断言（`test/ast/lang35_print.sh`）绿；`%s` / `%n` 不作格式串、32 KB 阈值（J8 断层）行为不变；
4. `"n={n}".to_string()` → 仍输出 `n={n}`（数据拷贝，非缺陷）；`"{\"a\":1}".len()` → 7。

### R4 LANG-37 边界（J3）

1. 内嵌 `\0`：`"a{c}b"` 中 `c` 含 `\0` → 首 `\0` 截断口径与 LANG-35 一致；
2. NULL `char *` 占位 → 不崩（按 LANG-35 的 `(null)` 或空串口径，逐字节记录）；
3. `{}`、未闭合 `{`、`{1+}` → 既有 D035 负例在 `.format()` 上触发，文案指向 format。

### R5 写出出口（S1#3）

`Str` / `String` 的 `.println_to(out)` 纯写出：写临时文件 `cmp` 逐字节；确认**不解析**花括号
（`"a{x}".println_to(f)` 写出 `a{x}`）；仓外 strict 工程实测可用（无需 `#include`）。

### R6 LANG-38 零残留（J1/J2）

```
grep -rnE '\b(str_concat|str_dup|str_dup_len)\s*\(' --include='*.ct' lib selfhost test examples docs/snippets   # 期望空
grep -rnE '\b(str_concat|str_dup|str_dup_len)\s*\(' --include='*.h' lib                                          # 期望空（词边界，勿用 git grep）
```

两发射点核对：`Lower.h.ct` / `EmitInit.h.ct` 生成串已改；`Str.concat` 夹具（空串 / `\0` / refs 增删）实测。

### R7 夹具与迁移证据（J5）

`test/ast/lang32_t.sh` / `lang32_v.sh` / `lang32_r2.sh` / `lang33_charstr.sh` / `lang35_print.sh` 全绿；
对照 DEV 回填的“改前/改后输出逐条记录”，**抽 ≥1/3 复跑**；D2.7 断言已改为展开正确性（零分配断言废止，
不得残留 `zero allocation` 判据引用）。

### R8 全门禁（J7）

```
bash tools/check.sh all          # 8 硬门
bash tools/check.sh seed         # 两轮逐字节
python3 test/docs/check-docs.py && python3 test/docs/check-docs.py --selftest
bash tools/check.sh g1; bash tools/check.sh g6; bash tools/check.sh g8
```

### R9 pin 与 dist（J8）

`p85_corpus_sha.tsv` / `p88_metrics` live pin 与最终树一致；`bootstrap/` + `MANIFEST.sha256` 已重钉；
D1 dist 从最终树重出（记录新 sha256 与字节数），podman linux/amd64 仓库外解压冒烟三例。

### R10 报告

写 `docs/reviews/2026-12-XX-lang37-rev<N>.md`：R1–R9 逐条 PASS/FAIL/BLOCKED + 原始输出摘录；
结论三选一（verified / 打回清单 / 部分通过）。**REV 不改代码**；打回项给可复现最小用例。

## 8 DEV 处置（2026-11-30，与 LANG-38 同批）

> 基线：`04822605`（分支 `issue/lang3738`）。范围按 §2 S0/S1/S2/S3 执行；`D-013` / `D-015`、
> 版本号与 tag 未动；`codes.md` / `codes.en.md` 未改。实现提交与 LANG-38 同批（见文末
> 「提交与证据」）。

### 8.1 红证（基线编译器 + 基线 `lib/core`）

```
$ bash test/ast/lang37_format.sh /tmp/l3738/ct-ast-seed      # 基线编译器
FAIL lang37: format build: .../f.ct:13:16: error: no method 'format' on a string literal:
  not a 'Str' method and no visible 'char *' binding; bind the literal to 'char *' or 'Str' first
FAIL lang37: D035-4 empty text: .../n1.ct:2:16: error: no method 'format' on a string literal ...
FAIL lang37: D035-4 unclosed text: .../n2.ct:2:16: error: no method 'format' on a string literal ...
ok   format on a variable
```

透传红/绿对照（同一程序，基线 `lib/core` vs 本树）：

| 程序 | 基线（模板在 print） | 本树（模板归口 format） |
| --- | --- | --- |
| `int n=3; "a {n}".println();` | `a 3` | `a {n}` |
| `"{\"a\":1}".println();` | `error: malformed template placeholder: a placeholder takes a name or a field path …` | `{"a":1}`（rc=0） |
| `"n={n}".to_string(); s.println();` | `n={n}` | `n={n}`（不变） |
| `"{\"a\":1}".len()` | `7` | `7`（不变） |

### 8.2 实现

- **唯一入口 `.format()`**：`Expr.h.ct` 在字面量接收者 + `format` 时建 `__ct_template_format`
  载体，`template_expand` 复用同一个占位扫描器，按白名单把段追加到 `String` sink；结果类型是
  owning `String`（`TypeCheck` 返回 `struct String`），D035-3b 的“模板语句不产值”随入口迁移
  废止。无占位字面量等价 `to_string()` 拷贝。
- **白名单 / 注入语义**（ARCH §1.1）：`Str` / `String` 按 `ptr`+`len` 全量追加（`\0` 不截断；
  `ptr==0` 空）；`char *` 用 `ct_str_len`（首 `\0` 截断，NULL → 0 字节）；`int` / `long` 十进制；
  `bool` → `true` / `false`。`{{` / `}}` 只在 `.format()` 内为字面花括号。
- **展开 C 形态**：GNU statement expression，首段 `ct_str_alloc(<light>, (int)(sizeof(...) - 1))`，
  后续段 `ct_str_append_lit` / `ct_str_append` / `ct_str_append_int` / `ct_str_append_bool`，
  末值 `__ct_fmtN`。OOM 由 `ct_str_append*` 返回 -1 且不改 `dst`，保留已成功前缀（A4）。
- **shim 内核**（`lib/core/Str.shim.h`，`static inline`、零导出）：`ct_str_append`（realloc
  `hdr+payload`，`refs` 不变、`ct_str_live` 不重复计数）、`ct_str_append_int`（`snprintf "%ld"`）、
  `ct_str_append_bool`、`ct_str_append_lit` 宏；`ct_str_write` / `ct_str_stdout` / `ct_str_stderr`。
  shim 在 `struct String` 定义之前 include，故 append 以 `void *` + 同布局 mirror + `memcpy`
  读写句柄（结构体名在 shim 处不可见）。
- **`print` / `println` 纯透传**：删除字面量 + `print`/`println` 的模板触发；`ct_str_emit*` 三个
  内核签名与语义不动。`"a {x}".println()` 打印字面，`"{\"a\":1}".println()` 正常。
- **写出出口**：`impl Str { print_to(void *out) / println_to(void *out) }` 与 `impl String` 同名
  转发 `as_str()`；纯写出、不解析 `%` 与花括号；`void *` 跨 strict 边界（不新增 `.m.ct`）。
- **编译路径**：`.format()` 单元标记 `has_stmt_expr`，LIR 退回 AST body（与 `has_outconv` 同路）；
  `TGraph` 经 `text="struct String"` + `ct_str_alloc` 调用边保 `String` 层存活；`ct compile`
  的 `layer_wanted` 按 `.format()` 召回 `Vec` / `Str` / `String`（否则 `String.h.ct` 的 `Map`
  块缺 `Vec`）。`ExprStaticType` / `EmitHoist` 让 `.format()` 临时接收者先物化再取地址。
- **raw 初始化器**：LANG-34 的 D035-3b 扫描随 print 模板退役（`tmpl_raw_receiver` 返回 0）；
  原始文本捕获与值语义不变。
- **夹具/文档**：`lang32_t.sh` 重写为 format + 透传（23 checks）；`lang32_r2.sh` 的 paren 模板
  改 `.format()`；`lang35_print.sh` 的 F1/F9 改 format + `println_to`；新增
  `test/ast/lang37_format.sh`；spec §4.82 / §4.78 / §4.70、tutorial §22.2、glossary、
  guide、`D-035.md` §13 errata 中英同批；`codes.md` 不动。

### 8.3 夹具迁移（改前 → 改后，逐例）

| 夹具 / 断言 | 改前 | 改后 |
| --- | --- | --- |
| `lang32_t.sh` 正向 29 行 `"…{…}".println()` | print 模板分段写 | `"…{…}".format()` + `println_to` / `print_to`；输出逐字节相同（bool 按 ARCH 为 `true` / `false`） |
| `lang32_t.sh` D2.7 零分配 | `grep '^        (ct_str_emit_raw|printf)\('` | **废止**；改为 `__ct_fmt` 行上 `ct_str_alloc` + `ct_str_append*`（`append_lit/append_int/append/bool`） |
| `lang32_t.sh` D035-3b / raw 初始化器 / LANG-34 分组扫描 | 模板 print 在值位置报错 | **废止**（print 不再解析模板；`.format()` 是值）；改为透传断言 |
| `lang32_r2.sh` `("x {n}").println()` | `x 1`（print 模板） | `("x {n}").format()` → `x 1`；emit 断言改 `ct_str_alloc("x "` + `ct_str_append_int(` |
| `lang35_print.sh` F1 `"100% {x}".println()` 等 | 模板 raw 分段写 | `String a = "100% {x}".format(); a.println_to(ct_str_stdout());` 输出 `100% 1`（`%`/`%n` 仍是数据） |
| `lang35_print.sh` F9 `"{{}}".println()` / `"x {n}".println()` | 模板展开 | `"{{}}".format()` / `"x {n}".format()` + `println_to`；输出 `{}` / `x 1` |
| `lang35_print.sh` F9 emit | `ct_str_emit_raw` 相关 | 仍断言 `#include "Str.shim.h"`；format 单元带 append 内核 |
| `lang32_v.sh` / `lang33_charstr.sh` | 无模板字面量、无 `str_dup*` 调用 | **无需改写**；原样复跑 `lang32_v: OK (22 checks)`、`lang33_charstr: OK` |

#### J5′ 期望行（DEV 回填，`ct compile` 生成 C 的 `__ct_fmt` 行）

`"Hello, {name}! I am {age} years old.".format()`（`name : char *`，`age : int`）实际生成
（下面为可读性分行；生成 C 是同一行）：

```c
({ struct String __ct_fmt7 = ct_str_alloc("Hello, ", (int)((sizeof("Hello, ") - 1)));
   ct_str_append(&__ct_fmt7, (name), ct_str_len((name)));
   ct_str_append_lit(&__ct_fmt7, "! I am ", (int)((sizeof("! I am ") - 1)));
   ct_str_append_int(&__ct_fmt7, (long)(age));
   ct_str_append_lit(&__ct_fmt7, " years old.", (int)((sizeof(" years old.") - 1)));
   __ct_fmt7; })
```

`format.expected` 的 grep 口径：仅取含 `__ct_fmt` 的行，断言含
`ct_str_alloc("Hello, ",`、`ct_str_append_lit(&`、`ct_str_append(&`（Str/String 占位）、
`ct_str_append_int(&`、`ct_str_append_bool(&`，且不含 `malloc` / `str_concat`。

### 8.4 门禁（本树实测）

```
$ grep -rnE '\b(str_concat|str_dup|str_dup_len)\s*\(' --include='*.ct' lib selfhost test examples docs/snippets
（空）
$ bash test/ast/lang37_format.sh <new ct-ast>
ok ... lang37_format: OK (4 checks)
$ bash test/ast/lang32_t.sh <new ct-ast>       # 23 checks
lang32_t: OK (23 checks)
$ bash test/ast/lang32_r2.sh <new ct-ast>      # 20 checks
lang32_r2: OK (20 checks)
$ bash test/ast/lang35_print.sh <new ct-ast>   # 20 checks
lang35_print: OK (20 checks)
$ bash test/ast/lang38_concat.sh <new ct-ast>  # 3 checks
lang38_concat: OK (3 checks)
$ bash test/ast/lang36_s1.sh <new ct-ast>      # 13 passed, 0 failed
$ bash test/ast/lang36_s2.sh <new ct-ast>      # 33 passed, 0 failed
$ bash selfhost/check-goldens-ast.sh <new ct-ast>
check-goldens-ast: 25/25
$ bash selfhost/check-seed.sh
check-seed: OK (73 .c + 75 .h, two rebuild rounds byte-identical, hand-edit negative red)
$ bash selfhost/check-warnings.sh
check-warnings: 630 ok, 0 failed
$ bash selfhost/check-semantics.sh
check-semantics: OK (24 assertions)
$ bash test/ast/p85_m0.sh <new ct-ast>         # 4 passed
$ bash test/ast/p88_metrics.sh <new ct-ast>    # 9 passed
$ bash tools/check.sh g0/g1/g2/g4/g6/g8/g9
全部 OK
$ bash selfhost/check-all.sh            # 最终轮，CT_FIXPOINT_ROUNDS=3
test/run: 4 passed, 0 failed
pkg: 165 passed, 0 failed
check-ast: 1804 passed, 0 failed, 7 skipped
  self-compile (fixpoint: 3 rounds byte-identical)
check-warnings: 630 ok, 0 failed
check-semantics: OK (24 assertions)
check-docs: OK
check-goldens-ast: 25/25
check-seed: OK (73 .c + 75 .h, two rebuild rounds byte-identical, hand-edit negative red)
check-all: OK (8 hard gates green)
```

### 8.5 J1–J8

| # | 状态 | 证据 |
| --- | --- | --- |
| J1 | ✅ | `ct build` / `ct compile` / `CT_LIR=0 ct build` 三入口同一格式程序输出逐字节相同（本批探针 + `lang32_t` 的 compile/build 对照） |
| J2 | ✅ | 白名单逐字节、`{{`/`}}`、字段路径由 `lang32_t` 正向与 `lang37_format` 覆盖 |
| J3 | ✅ | `%` / `%n` 在 `.format()` 文本与值里是数据（`lang35` F1 `println_to` 逐字节）；`char *` 首 `\0` 截断、NULL 空串 |
| J4 | ✅ | `"a {n}".println()` → `a {n}`；`"{\"a\":1}".println()` → `{"a":1}` rc=0；`to_string()` / `.len()` 与基线逐字节一致；无新增诊断 |
| J5 | ✅ | 上述夹具全绿；D2.7 废止并改为展开形状断言；改前/改后见 §8.3 |
| J6 | ✅ | spec §4.82 / §4.78 / §4.70、tutorial §22.2、glossary、guide、D-035 §13 中英同批；`codes.md` / `codes.en.md` 未改 |
| J7 | ✅ | `check-all` 8 门（最终轮）、`check-ast` 0 failed + fixpoint 3 轮、`check-seed` 两轮、goldens 25/25、`check-warnings` 0、`check-docs` + `--selftest`、`g1`/`g6`/`g8` |
| J8 | ✅ | `p85_corpus_sha.tsv` / `p88_metrics` live pin 同批重钉；`bootstrap/` + `MANIFEST.sha256` 由最终树重出，`check-seed` 两轮逐字节。**D1 dist 已于 2026-11-30 收口补做**：`dist/ct-linux-x64.tar.gz` sha256 `de6f1b5f…`（2,237,671 B），podman linux/amd64 仓库外解压冒烟通过（`ct v1.2.0`、`ctc v1.2.0`、`01_greeter` 两行、`52_box_new`=`4 4`），记录见 `4cd575ff` 与 §9 |

### 8.6 提交与证据

实现与 LANG-38 同批；提交：

| 提交 | 内容 |
| --- | --- |
| `0f45ee5a` | `test(ast): LANG-38 红` |
| `08b8a35d` | `test(ast): LANG-37 红` |
| `cf69b91e` | LANG-37/38 同批实现、夹具迁移、文档 |
| `5be420c9` | `bootstrap/` + `MANIFEST.sha256`、`p85_corpus_sha.tsv`、`p88_metrics` live pin |
| `bf888021` | p39 r5 归档符号面同步 |
| `9cd5ff13` | README / lib/core README 更新 |

红证基线为 `04822605`；`/tmp/l3738/ct-ast-seed` 为基线种子编译器，`/tmp/l3738/oldtree/lib/core`
为基线内置层（`git archive HEAD lib/core`）。

## 9 处置签收（EDITOR，2026-11-30，非作者）

> 依据 [第二轮 REV 报告](../../docs/reviews/2026-11-30-lang37-38-rev2.md) §0 / §4.1 / §7 与 D1 重出记录 `4cd575ff`。
> 本段只落 `状态` / `进度` / `处置证据`，并把 §8.5 的 J8 从“dist 未执行”更新为已完成；不改 §1–§7 的判据与范围，
> 不改源码 / `lib/core` / `bootstrap/` / 版本号，不 push、不打 tag。结论归 REV（两轮独立复现 + 逐条对照），
> 本段不替代复核。

### 9.1 最终实现链（HEAD `4cd575ff` 可达）

| 环 | sha | 内容 | 核对 |
| --- | --- | --- | --- |
| 红证 | `3034d12a` | `test(ast): LANG-37 红`（父 `04822605`） | 红证基线 `04822605`；`lang37_format.sh` 4 检查（3 红，见 §8.1） |
| 实现 | `b3e0eb05` | LANG-37/38 同批实现、夹具迁移、文档 | 父 `3034d12a`，满足 T-7 |
| pin / seed | `118af582` | `bootstrap/` + `MANIFEST.sha256`、`p85_corpus_sha.tsv`、`p88_metrics` | `check-seed` 两轮逐字节 |
| 符号面 | `869e6a9d` | p39 r5 归档符号面同步 | `check-ast` 全绿 |
| 文档 | `6b0222de` | README / `lib/core` 家族说明 | `check-docs` OK |
| 复核 | `721e0235` | 两轮 REV 报告入库（rev / rev2） | REV 基线 `9b81891b` / `f3a539a1` |
| dist | `4cd575ff` | `de6f1b5f…` 重出、podman 冒烟记录 | 见 §9.3 |

> 源分支 `issue/lang3738` 的等价链（`08b8a35d` / `cf69b91e` / `5be420c9` / `bf888021` / `9cd5ff13`）
> 与上表逐对 `git patch-id --stable` 相同；本树统一使用 HEAD 可达 sha 记证据，T-7 的红证基线仍为 `04822605`。

### 9.2 两轮 REV

| 轮 | 报告 | 基线 | 结论 |
| --- | --- | --- | --- |
| 第一轮 | [2026-11-30-lang37-38-rev.md](../../docs/reviews/2026-11-30-lang37-38-rev.md) | `9b81891b` | LANG-38 `reopened`（`test/ast/lang38_concat.sh` 缺失，`check-ast 1804 passed, 1 failed, 6 skipped`）；LANG-37 J1–J6 过、J7 因同批夹具红；J8 dist 未做 |
| 第二轮 | [2026-11-30-lang37-38-rev2.md](../../docs/reviews/2026-11-30-lang37-38-rev2.md) | `f3a539a1` | **LANG-38 J1–J6 verified**；**LANG-37 J1–J7 verified**；J8 的 pin/seed 过、仅差 D1 dist/podman（U1），夹具补回后 `check-ast 1804 passed, 0 failed, 7 skipped`、`check-all: OK (8 hard gates green)` |

### 9.3 D1 dist 与 podman 冒烟（2026-11-30 收口补做）

| 项 | 值 |
| --- | --- |
| 产物 | `dist/ct-linux-x64.tar.gz`（static musl，ELF x86-64；**不入 git**） |
| sha256 | `de6f1b5f577d0d8c0a163e16adb1e5732cfe3d3f8df4fdcbb946710ffa65d914` |
| 字节数 | 2,237,671 |
| 冒烟 | **已验（podman linux/amd64）**：仓库外解压、`CT_CORE_DIR` / `CT_STD_DIR` unset，`ct v1.2.0`、`ctc v1.2.0`、`01_greeter` 两行、`52_box_new`=`4 4`；含 `lib/core/**` 13 文件；QEMU 段仍无资产 |
| 记录 | `4cd575ff`（卡 §7.3 / E-V3-11、s10-closeout D1 同批更新） |

### 9.4 签收

| 项 | 值 |
| --- | --- |
| 状态变更 | `open` → `verified`（2026-11-30） |
| 依据 | rev2 §0 / §4.1 / §7：J1–J7 verified；J8 的 pin/seed 通过，D1 重出与 podman 冒烟记录在 `4cd575ff`；门禁 8 门绿 |
| 签收人 | EDITOR（非作者，2026-11-30）：只改 `状态` / `进度` / `处置证据`、§8.5 J8 与追加本段；未参与 LANG-37 实现 |
| 未做 | 不改源码 / `lib/core` / `bootstrap/` / 版本号；不 push、不打 tag（D3 仍归所有者）；不代 REV 复核 |
| 再复核触发 | ①D3 tag 前若再从最终树重出 dist（sha 变化）；②`bootstrap/` 或 p88 pin 再变动；③`test/ast/lang37_format.sh` 语义再变更 |
