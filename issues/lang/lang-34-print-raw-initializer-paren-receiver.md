# LANG-34 · 复合初值里的括号字符接收者绕过 D035-3b 并发射非法 C

| 项 | 值 |
| --- | --- |
| 模块 | lang / selfhost（parser 的 `tmpl_raw_receiver` / `tmpl_raw_scan`） |
| 定性 | 缺陷（LANG-32 REV F13；F10 raw 初值扫描的残余覆盖，不是 F1/F7 修复引入的回归） |
| 严重度 | **Low（P3）**——只在复合初值里再套冗余分组括号时触发，不阻断 v1.2.0 tag |
| 锚点 | `a0a56661`（2026-11-29） |
| 依据 | [2026-11-29-lang32-rev2.md](../../docs/reviews/2026-11-29-lang32-rev2.md) §2 F13（REV 独立复核）；[D-035](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-035.md) D2.7（模板调用必须是完整表达式语句，值位置报 D035-3b） |
| 状态 | verified |
| 负责人 | REQ（排期）；DEV（修）；REVIEW（复核） |
| 处置证据 | 红证 `b4850ac6` / 修复 `a6eb6ccc` / 处置记录 `bcb6fca0`（当前分支；与 `issue/lang34` 的 `085c78a0` / `66544728` / `f0df3f28` **树逐字节相同**，见 §6.4）；[REV 复核](../../docs/reviews/2026-11-29-lang34-rev.md)（`4a5aa198`，2026-11-29）判 `fixed → verified`：六例 `compile`/`check` 均 rc 1、各恰一条 D035-3b、列落字面量 `"`、无产物；调用/逗号组不误报；门禁 `check-all: OK (8 hard gates green)`、`lang32_r2` 20 / `lang32_t` 40 / `lang32_v` 22 / `lang33` OK、`check-ast` 1800/0/6、`check-warnings` 630/0、goldens 25/25、g1/g6/g8 OK；**闭环签收**（EDITOR 2026-11-29，见 §7） |

## 1 现象

复合初值（`{ … }`）里的模板调用本应按 D035-3b 报「值位置」硬错（F10 已修四例）。但接收者多套一层
分组括号时，`tmpl_raw_scan` 的文本扫描认不出 `"…")` 后接 `.println(` 的形状，两个模式都放行并写出非法 C：

```console
$ cat f10_paren.ct
int main(void) { int n = 1; int a[2] = { ("x {n}").println(), 2 }; return a[1]; }
$ ./.temp/ct-ast compile f10_paren.ct -o f10_paren.c   # rc 0，产物写入
$ ./.temp/ct-ast check f10_paren.ct                    # rc 0
$ grep -n 'a\[2\]' f10_paren.c
771:    int a[2] = { ("x {n}").println(), 2 };
$ cc -Wall -Wextra -std=c99 f10_paren.c
f10_paren.c:771:25: error: member reference base type 'char[6]' is not a structure or union
```

`(("x {n}")).println()`、`{ .x = ("x {n}").println() }`、`{ ("x {nme}").println() }` 同样 rc 0 / 产物非法。

## 2 期望

`compile` 与 `check` 都 rc 1，恰一条 D035-3b
`a template print is a statement and does not produce a value`，列指向复合初值内的字面量 `"`，不写产物、不到 `cc`。

## 3 落点与影响面

- [Parser.h.ct](../../selfhost/ct-ast/grammar/Parser.h.ct):1595 的 `tmpl_raw_receiver`
  只跳过空白/注释再找 `.`，没有像 F1 的驱动扫描那样剥离**分组**括号
  （对照 [Driver.h.ct](../../selfhost/ct-ast/cli/Driver.h.ct):198-205 的分类规则：
  分组 `(` 与调用 `(` / 逗号组不剥离）；
- `tmpl_raw_scan`（同文件 `:1608`）因此漏掉 `"…")` 后接 `.print(` / `.println(` 的文本形状。
- 影响面：D035-3b 的值位置判据在「raw 初值 + 冗余分组括号」这一变体上未覆盖；F10 的四个判据形态不受影响，
  S1–S4 的出口判据不受影响。属既有 raw 初值缝隙（普通方法调用放进 `{…}` 本来也不展开）的变体。

## 4 处置选项（不动 D-035 的技术裁定）

1. **推荐**：`tmpl_raw_receiver` 复用 F1 的分组剥离规则（改动局部，可加进 `lang32_t` 的 F10 负例），
   修完按 6.6 T-7 补红证；
2. 或由 ARCH 在 [D-035](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-035.md) errata 明确排除「复合初值内括号接收者」形态
   （需 ARCH 定，不由编辑/DEV 代改 ADR）；
3. 若 tag 前不修，需在发布说明或 errata 登记排除范围；本 issue 保持 `open` 供 REQ 排期。

## 5 关联

- [LANG-32 §9/§10](lang-32-variadic-methods-and-print-template.md)（F10 四例已关闭；F13 为残余）
- [2026-11-29-lang32-rev2.md](../../docs/reviews/2026-11-29-lang32-rev2.md) §2 F13、§6 未覆盖声明第 9 条
- [D-035](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-035.md) D2.7、§11 errata

## 6 处置（DEV，2026-11-29；LANG-34 / REV F13）

`{ … }` 初值按源文本保存（`N_RAW`）。`tmpl_raw_receiver` 只接受「字面量紧接
`.print(` / `.println(`」，字面量外套冗余**分组**括号后文本形状对不上，
compile / check 均放行并写出非法 C。本轮按 §4 选项 1 修：raw 扫描复用 F1
（[Driver.h.ct](../../selfhost/ct-ast/cli/Driver.h.ct):198-205 的
`src_has_str_recv`）的分组剥离规则，不改 D-035 技术裁定，不排除该形态。
front-matter 的 `status` 未动（保持 `open`，等 REV 复核；AGENTS §5.4）。

| 项 | 值 |
| --- | --- |
| 红证 | `085c78a0`（父 `42b97d4d`，`test(lang32): LANG-34 红`） |
| 实现 | `66544728`（`fix(lang32): LANG-34 …`；seed 同批、p88 live pin 同批） |
| 修复落点 | `frontend/parse/Parser.h.ct` 的 `tmpl_raw_scan` |
| 复现 | §6.1（baseline `42b97d4d`） |
| 回归 | §6.2（`check-all: OK (8 hard gates green)` 等） |

### 6.1 复现（baseline `42b97d4d`，compiler 由该提交的 seed 构建）

```console
$ ./.temp/ct-ast-base compile p1.ct -o p1.c   # rc 0，产物写入
$ ./.temp/ct-ast-base check p1.ct             # rc 0
$ grep -n 'a\[2\]' p1.c
771:    int a[2] = { ("x {n}").println(), 2 };
$ cc -Wall -Wextra -std=c99 p1.c
p1.c:771:27: error: member reference base type 'char[6]' is not a structure or union
```

红证（`bash test/ast/lang32_t.sh ./.temp/ct-ast-base`，exit 6）：

```console
FAIL lang32t: LANG-34 l34_paren: compile=0/0 check=0/0
FAIL lang32t: LANG-34 l34_paren2: compile=0/0 check=0/0
FAIL lang32t: LANG-34 l34_desig: compile=0/0 check=0/0
FAIL lang32t: LANG-34 l34_undef: compile=0/0 check=0/0
FAIL lang32t: LANG-34 l34_plain: compile=0/0 check=0/0
FAIL lang32t: LANG-34 l34_wscom: compile=0/0 check=0/0
```

`(("x {n}")).println()`、`{ .x = ("x {n}").println() }`、`{ ("x {nme}").println() }`、
无占位的 `{ ("x").println(), 2 }`、空白/注释分隔的
`{ ( /* c */ "x {n}" ) . println ( ), 2 }` 全部 rc 0 并写非法 C。同一批
夹具里 `{ f(), 2 }`、`(f("x {n}")).println(`、`(n, "x {n}").println(` 保持绿
（后两者是调用/逗号组，不是分组；raw 路径不展开普通方法调用属既有边界，本轮不扩大）。

### 6.2 修复（`66544728`）

- `tmpl_raw_scan` 改为单遍分组感知扫描：`last` 判定 `(` 是调用还是分组
  （标识符/字面量/数字/`)`/`]` 之后为调用，`return`/`sizeof` 等关键字之后为分组），
  `scall/ssig/slit` 三数组与 F1 同义；组内「恰好一个操作数且是字面量」才在组闭括号后
  接受 `.print(` / `.println(`；
- 空白/注释在扫描期跳过（注释里的字符串不再误报），字符/字符串字面量按词法跳过；
- 诊断位置随分组链回传到字面量 `"`，每个值位置恰一条；raw 文本无占位也算
  `void` print 的值位置（`{ ("x").println(), 2 }`）；非接收者的分组字面量不报；
- 深度守卫 32 层：超出容量的开括号不误弹外层组；调用括号与逗号组仍不剥离。

绿证（compiler 由本提交的 seed 构建）：五例 compile/check 均 rc 1、各恰一条
D035-3b、列落 `"`、不写产物；`{ f(), 2 }` 编译并运行：

```console
$ ./.temp/ct-ast-l34 compile p1.ct -o p1.c; echo rc=$?
p1.ct:1:43: error: a template print is a statement and does not produce a value
ctc: 1 error(s) generated
rc=1                      # p1.c 不存在；check 同 rc/同位置
$ ./.temp/ct-ast-l34 compile p2.ct ...   # 1:44（双括号）
$ ... p3.ct（designated）-> 2:50；p4.ct（{nme}）-> 1:32；p5.ct（无占位）-> 1:32
$ bash test/ast/lang32_t.sh ./.temp/ct-ast-l34   -> lang32_t: OK (40 checks)
```

seed 同批重生成（`bootstrap/ct-ast/Parser.c` + `bootstrap/MANIFEST.sha256`）；
p88 live pin 同批校准为发射 C `101271` 行（`Emitter.h.ct` 仍 1610）。

### 6.3 回归与门禁（`66544728`）

```console
$ bash test/ast/lang32_r2.sh ./.temp/ct-ast-l34  -> lang32_r2: OK (20 checks)
$ bash test/ast/lang32_t.sh  ./.temp/ct-ast-l34  -> lang32_t: OK (40 checks)
$ bash test/ast/lang32_v.sh  ./.temp/ct-ast-l34  -> lang32_v: OK (22 checks)
$ bash test/ast/lang33_charstr.sh ./.temp/ct-ast-l34 -> lang33_charstr: OK
$ bash test/ast/p88_emit.sh ./.temp/ct-ast-l34   -> 85 corpus files byte-identical
$ bash test/ast/p88_metrics.sh ./.temp/ct-ast-l34 -> 9 passed, 0 failed
$ bash selfhost/check-seed.sh
check-seed: OK (73 .c + 75 .h, two rebuild rounds byte-identical, hand-edit negative red)
$ TMPDIR=/tmp/... CT_C_BOUNDARY=allow bash selfhost/check-all.sh
test/run: 4 passed, 0 failed
== summary: 165 passed, 0 failed ==
== summary: 1800 passed, 0 failed, 6 skipped ==
check-warnings: 630 ok, 0 failed
check-docs: OK (4078 relative links in 496 files, ...)
check-goldens-ast: 25/25
check-all: OK (8 hard gates green)
```

> 环境注：`check-all` 的 gate 12 与 harness 临时夹具需要
> `CT_C_BOUNDARY=allow`（gate 脚本未内建；baseline `42b97d4d` 同口径复跑
> `check-goldens-ast` 也是 20/25），且 `TMPDIR` 须在仓库外，否则
> `c-boundary-wrap.sh` 会把 `.temp/` 下的夹具当仓内语料按 strict 判红。
> 两者都与本修复无关，baseline 同样触发。

### 6.4 提交等价登记（EDITOR，2026-11-29；不改 §6 的 DEV 原始记录）

§6 表里的红证/实现/记录 sha 属 `issue/lang34` 分支；本 issue 落 `verified` 所在的工作树是
`issue/lang34edit`（同内容重放，REV 复核在 `.temp/wt-lang34rev` @ `bcb6fca0` 上）。两链一一对应，
对应提交的**树对象相同**（即目录内容逐字节相同，仅提交对象/父链 sha 不同）：

| 角色 | `issue/lang34`（§6 原记录） | 当前分支 `issue/lang34edit` | 树对象 | 树差 |
| --- | --- | --- | --- | --- |
| 红证（test） | `085c78a0` | `b4850ac6` | `d29f01a4` | 空 |
| 实现（fix） | `66544728` | `a6eb6ccc` | `ed0d2175` | 空 |
| 处置记录（docs） | `f0df3f28` | `bcb6fca0` | `8af02455` | 空 |

父链同构且满足 T-7：`b4850ac6` 的父是 baseline `42b97d4d`，`a6eb6ccc` 的父是 `b4850ac6`，
`bcb6fca0` 的父是 `a6eb6ccc`；`git merge-base --is-ancestor 42b97d4d HEAD` 为真。

> 后来者若要追溯，请按**所在分支**取 sha：在 `issue/lang34` 上用 `085c78a0`/`66544728`，
> 在本分支（及合入后的 `main`）上用 `b4850ac6`/`a6eb6ccc`。直接拿 `085c78a0` 到本分支做
> `git merge-base --is-ancestor` 会得到假阴性（它是等价重放，不在本分支历史里），不是回归证据。
> 本段只登记等价关系，不改写 §6 的原始记录（AGENTS §5.4：`fixed` 主张归 DEV）。

## 7 签收（EDITOR，2026-11-29，非作者）

> 状态 `verified` 依 [REV 独立复核](../../docs/reviews/2026-11-29-lang34-rev.md)：六例在 `compile` 与 `check` 下
> 均 rc 1、各恰一条 D035-3b、列落字面量 `"`、不写产物；调用括号与逗号组不误报、生成 C 与基线逐字节相同；
> 红证在 `42b97d4d` 上独立复现；语言夹具 / p88 101271 / seed 两轮 / `check-all` 8 门 / `check-ast` 1800/0/6
> / warnings 630/0 / goldens 25/25 / docs / g1/g6/g8 全绿（C1–C13 逐条通过）。
> EDITOR 只落状态与证据，不改正文判据、不改 D-035 技术裁定、不改源码/版本，不 push/tag；本段不替代复核。

| 项 | 落点 |
| --- | --- |
| 红证 / 修复 / 处置记录 | `b4850ac6` / `a6eb6ccc` / `bcb6fca0`（当前分支）；`issue/lang34` 等价链 `085c78a0` / `66544728` / `f0df3f28`，**树逐字节相同**（§6.4） |
| 复核报告 | [2026-11-29-lang34-rev.md](../../docs/reviews/2026-11-29-lang34-rev.md)（`4a5aa198`）：判定 `fixed → verified`，C1–C13 通过，§5 三条非阻断观察 |
| 台账动作 | 只改 front-matter `状态`（`open` → `verified`）与 `处置证据`，并追加 §6.4 等价登记与本段；§5.1 的「改 §6 sha」按**登记等价、保留 DEV 原始记录**落地（§5.4：`fixed` 主张归 DEV，编辑不改写） |
| 未转办项 | §5.2 调用/逗号组仍写非法 C 属既有边界、本轮未扩大，未另立条目（若将来要求展开，由 REQ 另开）；§5.3 `CTC_VERSION` 仍 `1.2.0`（pre-tag），PATCH 是否随发版补由 REQ/所有者裁定，不属本项未过项 |
| 签收 | EDITOR（2026-11-29，非作者）：只改状态与证据，不改源码/版本，不 push/tag |

**门禁末行（签收实跑，本工作树 `issue/lang34edit`）**

```console
$ python3 test/docs/check-docs.py | grep '^check-docs:'
check-docs: OK (4085 relative links in 497 files, 2120 fragment(s) in 881 Markdown files, v1.2.0, 8 hard gates, 73 phase status, 8 适用版本 header(s), 2 superseded link(s), 26 signoff(s), 12 briefing item(s), 34 J-6 row(s), 39 stability row(s), 3 compat marker(s), 20 capability row(s), 0 bare CT + 0 bare ct in 98 active file(s), 4 README snippet source(s), 125/125 outline entr(ies), 3 spec line anchor(s) in 3 ledger entr(ies), 47 diagnostic code(s), 638 EN link(s) in 24 English mirror(s))
$ bash tools/check.sh g1 | tail -2
g1: OK (phase IDs all v<M>-PH-<n>, window W2; 77 card(s), 77 ledger row(s))
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
$ bash tools/check.sh g6 | tail -1
g6: OK (334 issues; open=1 verified=316 rejected=13 deferred=2 superseded=2)
```

`g6` 的 `open=1`（余 [LANG-33](lang-33-charstr-into-core.md)）、`verified=316`：LANG-34 由 `open` 计入
`verified`，证据字段非空（§5.4、G6）。
