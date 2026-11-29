---
id: SH-124
title: "ct 接受 cast 到 struct/未知类型并 emit 非法 C，ct check 仍 rc=0"
status: verified
area: selfhost
severity: P1
opened: 2026-11-28
confirmed-by: battle/string-cast-1
---

# SH-124 · struct/未知类型 cast 被静默接受

## 来源

[battle/string-cast-1](../../battle/string-cast-1/verdict.md)；v1.2.0 实测。

## 现象

```ct
String t = (String)v;     /* v: Str */
Str u = (Str)s;           /* s: String */
```

- parser 接受任意 type text 的 cast；
- `ct compile` rc=0，发射 `(struct String)(v)`；
- cc 报 `used type 'struct String' where arithmetic or pointer type is required`；
- `(NoSuchType)n` 也被接受；
- `ct check` / `ct check --types` 均 rc=0。

## 期望

- 非标量 cast 在 ct 层硬错；
- 未知类型 cast 硬错；
- String/Str 的 cast 不在本缺陷中“实现语义”；见 battle 判决（不做 cast 糖）；
- 负例覆盖：struct cast、未知类型、`(String)String` 同 struct（若语法保留也必须明确语义）。

## 验收

- `ct compile` 对上述 cast rc!=0，不落 `.c`；
- 诊断指向 cast 的 `(` 或类型；
- `ct check`/`--types` 一致；
- 不改变现有标量 cast 行为；golden 不变。

## 范围

P2；类型/诊断修复，不涉及 String/Str 转换语义。

## 处置方案（REQ，2026-11-28，未实施）

### 原则

**只做拒绝，不实现 String/Str cast 语义。**  
`(String)str`、`(Str)string` 仍然不是转换语法；转换继续用 `.as_str()` / `.to_string()`。

### 修复层次

1. **Parser 早拒绝（主）**
   - `Expr.h.ct` 的 cast 分支拿到 `tbuf` 后、创建 `N_CAST` 前，分类目标：
     - 标量 / 指针 / 函数指针 / enum → 允许；
     - `struct` / `union` / 数组 / 函数 → 硬错；
     - 未知类型 → 硬错。
   - 诊断位置：cast 的 `(` 或类型名；文案例如：
     - `a cast target must be a scalar or pointer type, got 'struct String'`
     - `unknown type 'NoSuchType' in cast`
   - 不依赖 `--types`；`ct compile` 也必须红。

2. **类型别名解析（S2）**
   - `String` / `Str` 是 typedef/内置别名，不能只 grep `struct`；
   - 用类型表把 `String` 解析到 `struct String`，再判定非标量；
   - 不改变现有标量 cast 的解析/发射。

3. **Emitter 防守（S3）**
   - 即使 parser 漏洞，`EmitExpr.h.ct` 的 `em_expr_cast` 也不得 emit `(struct X)(...)`；
   - 发现非标量直接 `fail`，不落 `.c`。

### 负例

- `(struct S)x`、`(union U)x` → 硬错；
- `(String)str`、`(Str)string`、`(String)String` → 硬错；
- `(NoSuchType)x` → 硬错；
- 正例：`(int)x`、`(char *)p`、`(enum E)e`、函数指针 cast 不回归；
- `ct check` / `ct check --types` / `ct compile` 三入口一致。

### 验收命令

```sh
ct compile test/ast/errors/cast_struct.ct -o /tmp/cast.c   # rc!=0，无文件
ct check --types test/ast/errors/cast_unknown.ct           # rc!=0，位置在 cast
ct compile test/ast/p_cast_scalar.ct -o /tmp/scalar.c      # rc=0
bash selfhost/check-ast.sh
python3 test/docs/check-docs.py
```

### 不做什么

- 不新增 `(String)` / `(Str)` 转换语义；
- 不放宽到 C++ 式 struct cast；
- 不改标量 cast 的生成物。

## 排期（REQ，2026-11-29）

- Owner：DEV；复验：VERIFY/REV。
- 位置：**v1.2.0 tag 前置 S0**，先于 SH-123/SH-94；完成前不 tag。
- 切片：parser 分类 → 别名解析 → emitter 防守；每片独立提交/回退。
- 门禁：`ct compile`、`ct check`、`ct check --types` 三入口一致；标量 cast 正例不回归；`check-docs` 绿。

## 处置（DEV，2026-11-29）

**主张：fixed（正文处置段；`status` 仍为 `open`，待 VERIFY/REV 复核）。**

> EDITOR 2026-11-29：REV 复核通过后 front-matter 已置 `verified`，见文末
> 「处置（REV 复核 → `verified`，EDITOR 落库）」；本行保留 DEV 当时的原始主张。

### 提交

| 片 | sha | 内容 |
| --- | --- | --- |
| 红 | `0bc69f6d` | 7 个负例 + 正例 + `p124_cast.sh` 三入口探针 + `check-ast` 接入；基线 `2b4ffda2` 实测 7 个负例全红 |
| 修 | `1c900a61` | parser cast 目标分类（类型表 + 标量/指针/enum/函数指针允许）、诊断位置、emitter 防守、全单元 `#include` 证据；`bootstrap` seed 同批重生成 |
| 校准 | `82bcb3bd` | `p88` live pin `99149 -> 99417`（编译器自身源码增长；用户语料与 goldens 不变） |

### 行为

- `(struct S)x`、`(union U)x`、`(Foo)x`（`typedef struct`）→
  `file:line:col: error: a cast target must be a scalar or pointer type, got '…'`；
- `(String)v` / `(Str)s` → `… got 'struct String'` / `… got 'struct Str'`；
- `(String)String` → 同上（target 先判，不再落到 operand 的 `use of an undeclared variable`）；
- `(NoSuchType)n` → `… error: unknown type 'NoSuchType' in cast; …`；
- 标量 / 多词标量 / 指针 / 函数指针 typedef / enum（tag 与别名）不回归；
- `time_t` / `clock_t` / `off_t` 等标准头 typedef 沿用 include 证据，
  `test/ast/51_cast_header_type` 与 `examples/c-superset/s19_header_typenames/*` 保持绿；
- `ct compile` / `ct check` / `ct check --types` 三入口同诊断、同位置（cast 的 `(`），
  失败不写 `.c`。
- 分类不是文本 grep：`String`/`Str` 已由类型读取器展开为 `struct <tag>`；
  保留自身拼写的 typedef 走 `find_type` 的 kind 与 target 递归，
  `typedef struct {…} Foo` 由 struct 行兜住。

### 验证（原始输出摘要）

```console
$ bash selfhost/check-all.sh
check-all: OK (8 hard gates green)

  check-ast:      == summary: 1795 passed, 0 failed, 6 skipped ==
  check-warnings: check-warnings: 630 ok, 0 failed
  check-semantics: check-semantics: OK (24 assertions)
  check-goldens:  check-goldens-ast: 25/25
  check-seed:     check-seed: OK (73 .c + 75 .h, two rebuild rounds byte-identical, hand-edit negative red)

$ sh test/ast/p124_cast.sh <seed-built ct>
13 ok / 0 fail（7 负例三入口一致 + 2 文案 + 正例 compile/build-run/check/--types）

$ bash test/ast/p85_m0.sh <seed-built ct>
p85m0: 4 passed, 0 failed（用户语料生成 C 逐字节）

$ python3 test/docs/check-docs.py
check-docs: OK

$ bash tools/check.sh g1 / g6 / g8
g1: OK; g6: OK (331 issues); g8: OK (PN-2 version coherence)
```

### 边界

- 不放宽到 C++ 式 struct cast；不实现 `(String)` / `(Str)` 转换语义（继续用
  `.as_str()` / `.to_string()`）；
- 未 bump 版本、未打 tag、未 push（按本轮 DEV 指令）；
- 未覆盖：泛型类型参数 `(T)` 在模板体里仍按类型名放行；`(T)` 实例化为**保留自身拼写的
  typedef 结构体/联合体别名**（`Foo`/`U`）时未二次判定，不在本缺陷范围（按 REV §6.1 收窄；
  canonical `struct Pair` 已被 emitter 拒绝，见下节 B1）。

## 处置（REV 复核 → `verified`，EDITOR 落库，2026-11-29）

> 依据 [SH-124 独立复核](../../docs/reviews/2026-11-29-sh124-rev.md) §8：**fixed → verified**
> （7 负例三入口 rc=1、不落 `.c`、诊断在 `(`；4 类正例不回归；`p124` 13/0；`p85_m0` 4/0；
> 4 夹具生成 C 逐字节；`check-all` 8/8、`check-ast` 1795/0/6、warnings 630/0、goldens 25/25、
> seed 两轮、docs、g1/g6/g8、p88 9/0（99,417））；报告另给 B1/B2/O3 三条观察（§6）与
> 「阻断性未过项 0」。状态字段由 EDITOR 代 REV 机械落库，verified 的判定出自该报告，
> 非 EDITOR 自判；本段只补台账与边界表述，未改源码 / seed / 版本，未 push、未打 tag。

### 提交（红 → 修 → 校准）

| 片 | sha | 内容 | REV 证据 |
| --- | --- | --- | --- |
| 红 | `0bc69f6d` | 7 个负例 + 正例 + `p124_cast.sh` 三入口探针 + `check-ast` 接入；基线 `2b4ffda2` | 基线 7 负例全红；`test` 提交是 `fix` 的父提交、`2b4ffda2` 为 `HEAD` 祖先（REV §2.1，T-7） |
| 修 | `1c900a61` | parser cast 目标分类（类型表 + 标量/指针/enum/函数指针允许）、诊断位置、emitter 防守、标准头 `#include` 证据；seed 同批重生成 | 三入口 rc=1、不落 `.c`、诊断在 cast 的 `(`；`p124` 13/0（REV §3） |
| 校准 | `82bcb3bd` | `p88` live pin `99149 → 99417`（编译器自身源码增长；用户语料与 goldens 不变） | p88 9/0（99,417）；`CTC_VERSION` 仍 `1.2.0`（REV §5.3） |

### 门禁

REV 独立复跑（报告 §4–§5）：`check-all` **8/8**、`check-ast` **1795/0/6**、warnings **630/0**、
goldens **25/25**、seed 两轮逐字节、`check-docs` OK、`g1/g6/g8` 绿、`p124` **13/0**、
`p85_m0` **4/0**；`325` / `51` / `39` / `125` 生成 C 逐字节相同；p88 **9/0（99,417）**。

本次落库实跑（本工作树，2026-11-29）：

```console
$ python3 test/docs/check-docs.py | grep '^check-docs:'
check-docs: OK (3971 relative links in 489 files, 2078 fragment(s) in 870 Markdown files, v1.2.0, 8 hard gates, 73 phase status, 8 适用版本 header(s), 2 superseded link(s), 24 signoff(s), 12 briefing item(s), 34 J-6 row(s), 35 stability row(s), 3 compat marker(s), 20 capability row(s), 0 bare CT + 0 bare ct in 98 active file(s), 4 README snippet source(s), 122/122 outline entr(ies), 3 spec line anchor(s) in 3 ledger entr(ies), 47 diagnostic code(s), 632 EN link(s) in 24 English mirror(s))
$ bash tools/check.sh g1 | tail -1
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
$ bash tools/check.sh g6 | tail -1
g6: OK (331 issues; open=1 verified=313 rejected=13 deferred=2 superseded=2)
$ bash tools/check.sh g8 | tail -1
g8: OK (PN-2 version coherence; 9 legacy offsets)
```

### 边界（B1 / B2 / O3，REV §6）

- **B1（按 REV 收窄）**：泛型类型参数 `(T)` 在模板体里仍按类型名放行；**`(T)` 实例化为
  保留自身拼写的 typedef 结构体/联合体别名**（如 `Foo`、`U`）**时未二次判定**，不在本缺陷
  范围。REV §6.1 实测：`T = struct Pair` 已被 emitter 的 `em_cast_target_non_scalar`
  `fail`（rc=1，不落 `.c`）；`T = Foo` / `T = U` 仍 rc=0，分别发射 `(Foo)(0)` / `(U)(0)`。
  这是既有行为、非本次回归；「实例化后按类型表重判 cast 目标」属后续独立条目
  （REQ 裁定是否立案，本轮未立），本 issue 不承载。
- **B2（已登记设计边界）**：`(NoSuchType *)` 的指针目标不查 pointee。修复原则是「任意指针
  合法」（[Expr.h.ct](../../selfhost/ct-ast/frontend/parse/Expr.h.ct) 读到 `*` 即允许）；
  `ct compile` / `ct check` / `--types` 均 rc=0，发射 `((NoSuchType *)(n) != 0)`，`cc` 才报
  undeclared。该形态在 7 个直接 cast 负例与 phase 卡验收之外，是显式设计选择的既有行为，
  本 issue 不阻断。若 REQ 要求字面覆盖「未知类型 cast 硬错」，另立条目把「指针目标 pointee
  也查表」作为独立改动（会影响 `(struct tm *)` 一类 C-interop 指针）。
- **O3（文案 / 文档）**：自定义 C 头 typedef 不被编译器解析，只有标准头 typedef 表
  （`map_std_typedef`）。include 自定义头（`typedef int myint;`）后 `(myint)n` 仍硬错，诊断
  `unknown type 'myint' in cast; include the header that typedefs it, or declare 'pub type myint = <C spelling>;'`；
  「include the header」只对标准头成立，**自定义头 typedef 需用 `pub type`**（只允许在
  `.h.ct` / `.m.ct`）。语料 / goldens 无此形态，`check-all` 未回归。

### 未覆盖（EDITOR 落库边界）

- 本次只实跑 `check-docs` / `g1` / `g6`（附 `g8`）；`check-all` / `check-ast` / `check-seed` /
  `check-goldens` / sanitizer 的逐字节与计数证据引用 REV 报告 §4–§5，未在落库会话重跑。
- 未在 Linux / x86-64、QEMU、dist 产物上复核；未跑 sanitizer / tsan（同 REV §7）。
- 未改源码 / seed / 版本 / tag；未 push。B1 的后续条目与 B2 的 pointee 查表本轮未立案
  （EDITOR 只落库状态与边界，留给 REQ 裁定）；`issues/README.md` 的历史索引行未改，
  状态以本文件 front-matter 与本段为准。
