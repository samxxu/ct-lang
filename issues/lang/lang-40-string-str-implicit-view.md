# LANG-40 · 实参位 `String` / 字面量 → `Str` 隐式零拷贝视图转换（REQ-STRVIEW）

| 项 | 值 |
| --- | --- |
| 模块 | lang / selfhost（前端实参走查：`lit_coerce` 绑定路径 + trait/recipe 派发路径） |
| 定性 | 易用性增强（调用点现硬错，须手写 `.as_str()`；零拷贝方向隐式化开销为零） |
| 严重度 | **Medium**（有可用绕行写法 `.as_str()`，但每个 `Str` 形参调用点都要写，观感差；所有者 2026-11-30 点名） |
| 版本 | 目标 **v1.2.0（tag 前）**；立案基线 HEAD `d357bf29`；硬错实测于安装版 `ct v1.2.0` |
| 锚点 | 2026-11-30，所有者裁定「**不要推到 v1.3，v1.2，全部搞定这些。请做排期**」 |
| 依据 | [REQ-STRVIEW](../../docs/planning/requirements-pool.md)（实测硬错原文 + ARCH 评估结论）；[D34-8 评估报告 §4 第一行](https://github.com/samxxu/ct-governance/blob/main/docs/design/2026-11-30-d34-8-remaining-surface-arch-eval.md)；`battle/string-cast-1/verdict.md:29-33`（留口条件）；README §4.1 greeter 样例 |
| 状态 | verified |
| 进度 | 已交付并 `verified`（DEV 实现 → REV 复核 → EDITOR 签收 2026-12-01）；证据见下行「处置证据」与 §6 |
| 负责人 | ARCH（✅ 评估即签名基础）→ DEV → REV |
| 交付窗口 | **v1.2.0（tag 前）**——批次 **B-B**（排期见 [s10 收口 §13](../../docs/phases/v1-PH-2/s10-closeout.md)）；评估报告 §4 的「v1.3 首批」窗口建议已被所有者 2026-11-30 裁定取代 |
| 关联 | [LANG-41](lang-41-arg-temp-owner-release.md)（分配方向的门，不在本卡）；[SH-106](../selfhost/sh106-str-view-escape-no-lint.md)；spec §4.70（`String` 引用计数与 `Str` 借用边界） |
| 处置证据 | DEV 2026-11-30（分支 `issue/lang40`；最终链在本分支 `issue/lang4044edit`，HEAD `db7fe50d`）：红 `d4fbddf7`（父 `7b0e3542`）→ 实现 `6b70a948` → README/snippet `acd4679c` → seed/p88 `a76a73af` → 处置 `93f54291`；与源分支逐提交等价（REV [报告](../../docs/reviews/2026-12-01-lang40-44-rev.md) §8.3 的 `git range-diff` 全 `=`）。REV 2026-12-01（基线 `6bc5d643`，报告 `db7fe50d`）判 **J1–J7 verified**（§2 / §7）；夹具 `lang40_strview` 18/18，基线 `7b0e3542` 复跑 8 项红。门禁：`check-all: OK (8 hard gates green)`、`check-ast 1810 passed, 0 failed, 7 skipped`、fixpoint 2 轮、`check-seed` 两轮、goldens 25/25、warnings 630/0、`check-docs` OK、`g1`/`g6`/`g8` OK、`check-sanitizers: OK (708 checks)`。EDITOR 2026-12-01 签收（非作者，见 §6）。 |

## 1 问题

形参为 `Str` 的方法，实参位传 `String` 或字符串字面量现在都是硬错（REQ 实测原文，安装版 `ct v1.2.0`）：

```console
p.greet(jerry)    → error: type mismatch: 'greet' argument 1: expected 'struct Str', got 'struct String'
p.greet("Jerry")  → error: type mismatch: 'greet' argument 1: expected 'struct Str', got 'char *'
```

所有者 2026-11-30：「这里还要将 string 转换成 STR，这不是给人显得很麻烦嘛？」
`String→Str` 是同布局 `{ptr,len}` 的零拷贝视图（`lib/core/String.h.ct:43-46` / `lib/core/Str.h.ct:22-25`），
字面量的 ptr/len 编译期已知（`ExprTypes.h.ct:960-962`）——隐式插入的开销为零。

## 2 方案 / 路线（引用评估报告，不重复正文）

技术路线以 [D34-8 评估报告 §4 第一行](https://github.com/samxxu/ct-governance/blob/main/docs/design/2026-11-30-d34-8-remaining-surface-arch-eval.md)
与 [REQ-STRVIEW](../../docs/planning/requirements-pool.md) 的 ARCH 评估结论为准：

- **仅零拷贝方向、仅实参位强制**：形参为 `Str` 时，实参 `String` → 直接取 `{ptr,len}` 视图；
  字符串字面量 → 编译期 `Str`。前端 2–3 文件，复用既有 `lit_coerce` 绑定
  （`frontend/parse/Expr.h.ct:5609-5619`），补 trait/recipe 路径（`Expr.h.ct:3669` / `:4348` / `:5141`）；
  改动面约 battle 全案 1/3；
- **分配方向不在本卡**：`Str→String`、`String→char*` 必然分配，隐式化等于把泄漏变默认行为
  （`verdict.md:11`；评估 §1 小结），待 [LANG-41](lang-41-arg-temp-owner-release.md)（D34-8 档1）开门后再议；
- **负例硬错保留**：`Str→String`、`String→char*`、U16（`U16String`）相关实参位、变参段、
  `out` 形参槽一律不隐式转换；
- **方法解析无歧义**：同名方法（`len`/`print`）只在接收者位分派（`Expr.h.ct:633-653`），
  实参位强制不产生二义（评估已核实）；
- **Z6 单向放宽**：全仓夹具无「expected 'struct Str', got 'struct String'」断言（评估核实
  test/ast 0 命中，审计 2026-11-30 复验仍 0；`p80_retain.sh:170` 为 return 位反向断言，不受影响），
  既有报错调用变合法、无既有合法程序变非法，不破坏已冻结语义；
- **与 LANG-41 同区排序**：本卡（B-B）与 LANG-41（B-C）同触碰 `frontend/parse/Expr.h.ct`
  实参走查区，本卡先行，LANG-41 以本卡合入后的树为基。

## 3 判据

| # | 判据 |
| --- | --- |
| J1 | `p.greet(jerry)`（`String` 实参）直接编译运行，输出 `Hello, Jerry! I am Tom`（REQ 探针转绿，先红后绿） |
| J2 | `p.greet("Jerry")`（字面量实参）直接编译运行，同输出 |
| J3 | 零拷贝：夹具断言调用前后 `ct_str_live_count()` 不变，生成 C 直接取 ptr/len、无新增 `ct_str_alloc` 调用 |
| J4 | 既有 `.as_str()` 写法仍合法、输出逐字节不变（单向放宽，零回归） |
| J5 | 负例硬错保留：`Str→String`、`String→char*`、U16、变参段、`out` 槽各一条夹具，仍报类型不匹配 |
| J6 | README §4.1 greeter 样例同批改回免 `.as_str()` 形态：`README.md` 代码块、`docs/snippets/README/0.1_greeter.ct`、`.expected.out` 同批（DOC-96 逐字节一致断言通过） |
| J7 | 全门禁：`check-all`、`check-ast`（含新夹具）+ fixpoint、`check-seed` 两轮、goldens、`check-docs`、`g1`/`g6`/`g8` |

## 4 顺序（v1.2 窗口，批次 B-B）

1. DEV 红证：把 §1 两条硬错探针收进夹具（如 `test/ast/lang40_strview.sh`），先红后绿
   （AGENTS 6.6 T-7，红证带 `baseline: <sha>` 与原始输出）；
2. DEV 实施：实参位单向强制（路线见 §2，前端 2–3 文件）；
3. 同批改 README §4.1 样例与 snippet（J6）；
4. REV 复核：J1–J7 逐条对照，独立复跑两条探针 → EDITOR 签收（非作者席位）。

> 批次注：本卡独立成批 B-B，独立过 `check-all`；p85/p88/bootstrap 重钉、seed 两轮、
> goldens 重 bless、D1 dist 重出统一在最终树一次完成（见 s10 收口 §13 收口段）。

## 5 DEV 处置（2026-11-30，v1.2 tag 前）

### 5.1 根因与实现

`Str` 形参的实参位在四条走查里各自判定：普通函数在自由调用段先跑 `lit_coerce`
再 `argtype_check`；有界模板（原 `Expr.h.ct:3669` 区）、动态 trait（原 `:4348`
区）与静态 recipe 的三种限定调用（原 `:5141` 区）**只**跑
`argtype_check(_static)`。于是 `p.greet(jerry)` / `p.greet("Jerry")` 在 trait
路径直接报 `expected 'struct Str', got 'struct String'` / `got 'char *'`——
字面量也没有走 `lit_coerce`。

实现只改 `frontend/parse/Expr.h.ct`（+194 / -13）：

- 新增 `strview_rewrite`（`:1503`；按 `bind_outconv_rewrite` 的三臂取命名形参的
  类型与注解）、`strview_place`（`:1483`，`String` 可寻址 place）与
  `strview_type_is`（`:1465`）；
- 逐位先跑既有 `lit_coerce`：`String` 字面量 → immortal 句柄，`Str` 字面量 →
  编译期 `{ptr,len}`（`aux=2`），句柄→指针保留 P-3.5 的 `cannot convert`；
- 再在「形参基类型 `Str` + 实参 `String` place」时合成用户本来要写的
  `as_str()`（`N_MCALL aux=9`）——生成 C 即 `String_as_str(&x)`，其函数体是
  `ct_str_view(self->ptr, self->len)`：零拷贝、不分配、不 retain；
- 四处接入：普通函数（`:5796`）、有界模板（`:3814`）、动态 trait（`:4502`）、
  静态 recipe 三种限定调用（`:5305` / `:5356` / `:5435`）。

边界：

- `ref` / `out` 槽不做视图（写方向不是借用；`out` 负例保持类型不匹配）；
- 变参段不遍历（走查止于 `nparams`），尾实参原样发射；
- 返回 `String` 的**表达式临时量**不隐式转换：视图借不到生命周期，临时 owner
  释放属 [LANG-41](lang-41-arg-temp-owner-release.md)，仍按原类型不匹配报错；
- `U16String` / `U16Str` 不经此路；形参行缓冲 16 行，>16 形参的签名只在头 16
  位判定（与 `bind_outconv_rewrite` 同口径，surplus 原样保留）。

### 5.2 红证（baseline `7b0e3542`）

夹具先于修复提交（`59258a84` 的父提交 `db6dc58b`），其父即 `7b0e3542`；用该
基线的冻结 seed 构建编译器复跑：

```console
$ TMPDIR=<tmp> bash test/ast/lang40_strview.sh <baseline ct-ast>
FAIL lang40: trait-var (J1: String actual) build: prog.ct:14:7: error: type mismatch: 'greet' argument 1: expected 'struct Str', got 'struct String'
FAIL lang40: trait-lit (J2: literal actual) build: prog.ct:14:7: error: type mismatch: 'greet' argument 1: expected 'struct Str', got 'char *'
FAIL lang40: free-fn (ordinary function path) build: prog.ct:6:5: error: type mismatch: 'take' argument 1: expected 'struct Str', got 'struct String'
FAIL lang40: bounded (constrained call path) build: prog.ct:8:45: error: type mismatch: 'greet' argument 1: expected 'struct Str', got 'struct String'
FAIL lang40: recipe (static namespace recipe path) build: prog.ct:8:20: error: type mismatch: 'take' argument 1: expected 'struct Str', got 'struct String'
FAIL lang40: live (J3: heap count unchanged) build: prog.ct:7:5: error: type mismatch: 'greet' argument 1: expected 'struct Str', got 'struct String'
FAIL lang40: J4 bare build: prog.ct:14:7: error: type mismatch: 'greet' argument 1: expected 'struct Str', got 'struct String'
FAIL lang40: variadic (named slot only) build: prog.ct:6:5: error: type mismatch: 'log' argument 1: expected 'struct Str', got 'struct String'
lang40_strview: 13 checks, 8 failed
rc=1（显式 `.as_str()` 与五条负例同轮已绿）
```

### 5.3 绿证（实现 `59258a84` 之后）

```console
$ bash test/ast/lang40_strview.sh <new ct-ast>
ok   trait-var (J1: String actual)
ok   trait-lit (J2: literal actual)
ok   free-fn (ordinary function path)
ok   bounded (constrained call path)
ok   recipe (static namespace recipe path)
ok   live (J3: heap count unchanged)
ok   J3: a String place emits the as_str view (ptr/len, no copy)
ok   J3: a literal emits the compile-time ptr/len
ok   J3: no ct_str_alloc at the call site
ok   J4: bare and explicit .as_str() emit byte-identical C
ok   explicit .as_str() still runs
ok   N1 Str->String (hard error kept)
ok   N2 String->char* (hard error kept)
ok   N3 UTF-16 handle (hard error kept)
ok   N4 out slot (hard error kept)
ok   variadic (named slot only)
ok   N5: the named Str slot is viewed and the variadic tail is untouched
ok   N5: no view is inserted into the variadic tail

lang40_strview: 18 checks, 0 failed
```

发射 C 抽样（实现后）：

```console
p.__greeter_vptr->greet(&p, String_as_str(&jerry));
p.__greeter_vptr->greet(&p, ((struct Str){ (char *)"Jerry", (int)(sizeof("Jerry") - 1) }));
log(String_as_str(&jerry), "Tail");     /* 变参尾实参不动 */
```

### 5.4 J1–J7

| # | 状态 | 证据 |
| --- | --- | --- |
| J1 | ✅ | `p.greet(jerry)` build+run → `Hello, Jerry! I am Tom`；夹具 `trait-var` 绿；生成 C `greet(&p, String_as_str(&jerry))` |
| J2 | ✅ | `p.greet("Jerry")` 同输出；生成 C 为编译期 `(struct Str){ ptr, sizeof-1 }`；夹具 `trait-lit` 绿 |
| J3 | ✅ | `ct_str_live_count` 调用前后 1 → 1（release 后 0）；调用点 0 处 `ct_str_alloc`；`String` place 走 `String_as_str(&owned)`，字面量走 `(struct Str){...}` |
| J4 | ✅ | 显式 `.as_str()` 仍可运行、输出逐字节不变；免写与显式形态的 `--emit-c --no-line` 产物树 `diff -r -x .ctcache` 为空 |
| J5 | ✅ | 五条负例：`Str→String` 仍 `type mismatch`；`String→char*` 仍 P-3.5 `cannot convert`；`U16String` 仍 `type mismatch`；`out` 槽仍 `type mismatch`；变参段不插入视图（`log(String_as_str(&jerry), "Tail")`，尾实参照旧） |
| J6 | ✅ | README §4.1 与 `docs/snippets/README/0.1_greeter.ct` 同批改回 `p.greet(jerry);`；`check-docs: OK`（4 README snippet source(s)，块逐字节）；snippet build 输出与 `.expected.out` 逐字节相同 |
| J7 | ✅ | `check-all: OK (8 hard gates green)`；`check-ast: 1806 passed, 0 failed, 7 skipped`（含 `lang40/Str view at argument position`）+ fixpoint 2 轮；`check-seed: OK`（两轮逐字节 + 手改负例红）；goldens 25/25；`check-warnings: 630 ok, 0 failed`；`check-docs: OK`；`g1` / `g6` / `g8` OK；`p88/metrics` ok（emitted 48223 → 102352） |

### 5.5 提交（分支 `issue/lang40`；未 push / 未打 tag / 未改版本）

| 提交 | 内容 |
| --- | --- |
| `db6dc58b` | `test(ast): LANG-40 红`（父 `7b0e3542`；夹具 + check-ast 接线） |
| `59258a84` | `fix(selfhost): LANG-40 实参位 String/字面量 -> Str 隐式零拷贝视图` |
| `f319f78c` | `docs(lang40): README §4.1 greeter 回免 .as_str() 形态` |
| `865715d8` | `chore(seed): LANG-40 同批重钉 bootstrap/MANIFEST + p88 emitted_after` |
| 本提交 | `docs(issues): LANG-40 DEV 处置与红绿证据` |

### 5.6 未执行项与观察

- 只改 `frontend/parse/Expr.h.ct` + 夹具 + README/snippet + seed/p88 pin；
  D-013 / D-015、版本号、tag 未动；未实现 LANG-41（分配方向）。
- 观察（未立案，供 REQ/REV 决定）：非泛型 **inherent** 方法的实参位本身不做
  类型判定（`chk_mcall_args` 对 `inst < 0` 直接返回 0），因此
  `impl P { void g(Str s) }` 的 `p.g(jerry)` 在本卡前后都会产出非法 C 并由 cc
  报错；本卡 §2 只列普通函数 / trait / recipe 三条路径，未改该既有缺口。
- 观察（未立案）：无 vptr 的裸 struct 指定初始化器
  `(Holder){ .tag = "Tag" }` 不会把字面量绑成 `String` 字段（生成
  `{.tag = "Tag"}`，cc 报 `-Wmissing-field-initializers`）；该行为在基线
  编译器上相同，与本卡无关（带 `use`/vptr 的 `Person` 走重写路径，正常）。
- D1 dist 重出与 p85/p88/bootstrap 的**最终树**重钉按 s10 §13 留给 v1.2
  收口批；本批已完成 seed 两轮重钉与 p88 `emitted_after` 校准，goldens
  25/25 无需重 bless，`p85` 语料 sha 未动。

## 6 处置签收（EDITOR，2026-12-01，非作者）

> 依据 [REV 报告](../../docs/reviews/2026-12-01-lang40-44-rev.md) §2 / §7 / §9。本段只落
> `状态` / `进度` / `处置证据` 与本段；不改 §1–§5 的判据、范围与 DEV 记录，不改源码 /
> `lib/core` / `bootstrap/` / 版本号，不 push、不打 tag。结论归 REV（独立构建 + 逐卡
> 红证复跑 + 逐条对照），本段不替代复核。

### 6.1 最终链

| 环节 | 提交 / 报告 |
| --- | --- |
| 红（父 `7b0e3542`） | `d4fbddf7` `test(ast): LANG-40 红` |
| 实现 | `6b70a948` `fix(selfhost): LANG-40 实参位 String/字面量 -> Str 隐式零拷贝视图` |
| README / snippet | `acd4679c` |
| seed / p88 pin | `a76a73af` |
| DEV 处置 | `93f54291` |
| REV | [2026-12-01-lang40-44-rev.md](../../docs/reviews/2026-12-01-lang40-44-rev.md)（`db7fe50d`） |
| 复核结论 | J1–J7 verified；`lang40_strview: 18 checks, 0 failed` |

> 卡 §5.5 的 `db6dc58b` / `59258a84` / `f319f78c` / `865715d8` 是 rebase 前口径；本分支
> 最终链见上表，REV §8.3 的 `git range-diff` 对三批逐提交全部为 `=`。

### 6.2 判据与门禁

| 项 | 结果 |
| --- | --- |
| J1 / J2 | ✅ `p.greet(jerry)` / `p.greet("Jerry")` → `Hello, Jerry! I am Tom`；生成 C `String_as_str(&jerry)` / 编译期 `(struct Str){…}` |
| J3 / J4 / J5 | ✅ 零拷贝（调用点 0 处 `ct_str_alloc`）、显式 `.as_str()` 逐字节相同、五条负例仍硬错 |
| J6 | ✅ README §4.1 与 `docs/snippets/README/0.1_greeter.ct` 均为 `p.greet(jerry);` |
| J7 门禁 | ✅ `check-all: OK (8 hard gates green)`、`check-ast 1810 passed, 0 failed, 7 skipped`、fixpoint 2 轮、`check-seed` 两轮、goldens 25/25、warnings 630/0、`check-docs` OK、`g1`/`g6`/`g8` OK |

边界沿用 §5.1 / §5.6：`ref` / `out` 槽、变参尾、表达式临时量与 `U16` 不经此路；
超过 16 个形参与非泛型 inherent 方法实参位是既有缺口，不在本卡范围。

### 6.3 签收

| 项 | 值 |
| --- | --- |
| 状态变更 | `open` → `verified`（2026-12-01） |
| 依据 | REV §2 / §7 / §9：J1–J7 verified，§9 建议 `verified` |
| 签收人 | EDITOR（非作者，2026-12-01） |
| 未做 | 不改源码 / `lib/core` / `bootstrap/` / 版本号；不 push、不打 tag；D1 dist 待最终树由 DEV 重出 |
| 再复核触发 | ①`Expr.h.ct` 实参走查区再变；②`test/ast/lang40_strview.sh` 再变；③`bind_outconv_rewrite` 的 16 形参上界调整 |
