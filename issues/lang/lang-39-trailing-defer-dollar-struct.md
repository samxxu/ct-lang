# LANG-39 · 尾随声明 `defer` 块内 `$` 别名在 struct 类型上失败（tir verifier + unknown receiver type）

| 项 | 值 |
| --- | --- |
| 模块 | lang / selfhost（尾随声明 `$` 别名展开：前端解析/Lower → TIR verify） |
| 定性 | 缺陷（spec §4.58 承诺 `$` 是声明名的只读别名、与写名字等价；该形态在 struct 类型上硬错） |
| 严重度 | **Medium**（变量名形态与标量类型 `$` 均可用，但 spec §4.58 承诺的等价形态之一硬错） |
| 版本 | 实测于安装版 `ct v1.2.0`（seed） |
| 锚点 | 2026-11-30，HEAD `fd5da962`；REQ 实测探针 `/tmp/rme/t3.ct` |
| 依据 | [language-spec §4.58](../../docs/language-spec.md#458-errdefererr-错误出口与尾随声明phase-40仅-ct-ast)：「`$` 是 `name` 的只读别名，块内可直接写名字」；`examples/43_errdefer/prog.ct:7`（int 形态 `$` 正常） |
| 状态 | verified |
| 进度 | 已交付并 `verified`（DEV 实现 → REV 复核 → EDITOR 签收 2026-11-30）；D1 dist 重出仍待（发布环境步骤，见 §6.4） |
| 处置证据 | DEV 2026-11-30（红证基线 `d357bf29`，本树等价基线 `9883af07`）：红证 `8f7f2c26` → 实现 `44c6aa5d` → seed/pin `3f185fd1` → 处置文档 `3104ed6a`（均为 HEAD `92714e58` 祖先；rebase 前等价链 `879c27d1` / `87d166a1` / `6f6f9ece` / `b7c51966` 与 §5.5 表逐对 `git range-diff` 为 `=`）。REV：[2026-11-30-lang39-rev.md](../../docs/reviews/2026-11-30-lang39-rev.md)（基线 `3104ed6a`）判 **verified**：J1–J3 全过、未过项 0。门禁（REV 独立复跑）：`check-all: OK (8 hard gates green)`、`check-ast 1805 passed, 0 failed, 7 skipped` + fixpoint 3 轮、`check-seed` 两轮逐字节、goldens 25/25、warnings 630/0、`check-docs: OK`、`g1` / `g6` / `g8` OK、p88 9/0（emitted 102164）。EDITOR 签收 2026-11-30（非作者，只落状态与证据，见 §6）。 |
| 负责人 | DEV（修复）→ REV（复核） |
| 交付窗口 | **v1.2.0（tag 前）**——所有者 2026-11-30 裁定「1.2 之前要把它给解决」；批次 **B-A**（LANG-39..44 六卡之首；LANG-37/38 已闭已钉，本卡批内自足） |
| 关联 | [REQ-STRVIEW](../../docs/planning/requirements-pool.md)（同为所有者 2026-11-30 的 `String` 易用性反馈，独立条目，互不依赖） |

## 1 问题

尾随声明 `Type name = expr defer { … };`：当声明类型是 **struct**（如 `String`）时，块内用
`$` 别名访问声明编译失败——tir verifier 报 invariant failure，方法解析报 unknown receiver
type；块内直接写变量名正常；`int` 等标量类型用 `$` 正常。spec §4.58 规定两种形态等价，
故 `$` 形态在 struct 类型下失败是缺陷。

### 1.1 最小复现（REQ 2026-11-30 实测，安装版 `ct v1.2.0`，`/tmp/rme/t3.ct`）

```ct
int main(void)
{
    String msg = "Hello, Ct!" defer { $.release(); };
    msg.println();
    return 0;
}
```

```console
$ ct build t3.ct -o t3
t3.ct:3:0: error: call has no resolved target [E-IR-103]
tir: verifier: 1 TIR invariant failure(s) in this unit
t3.ct:3:1: error: cannot resolve the method trait (unknown receiver type)
rc=1
```

### 1.2 对照一：同一声明，块内改用变量名（正常，`/tmp/rme/t6.ct`）

```ct
int main(void)
{
    String msg = "Hello, Ct!" defer { printf("bye %d\n", (int)msg.len); };
    msg.println();
    return 0;
}
```

```console
$ ct build t6.ct -o t6 && ./t6
Hello, Ct!
bye 10
```

### 1.3 对照二：int 类型 + `$`（正常，仓内既有夹具 `examples/43_errdefer/prog.ct:7`）

```ct
int y = 2 defer { printf("d%d\n", $); };
```

该 example 编译、运行均正常——`$` 别名在标量类型上工作。

### 1.4 定性

spec §4.58 明确「`$` 是 `name` 的只读别名，块内可直接写名字」——两种形态应等价。
变量名形态（§1.2）与标量 `$` 形态（§1.3）都可用、唯独 struct `$` 形态硬错（§1.1），
说明 struct 类型的别名展开路径断裂；报错面在 TIR 验证与方法解析，根因在上游展开。
README 已改用 `defer { msg.release(); }` 块形态绕开（README.md §4.1）。

### 1.5 根因（ARCH 调查 2026-11-30，代码证据）

- `$` 在尾随块内先建为 `N_VAR text="$"`（`selfhost/ct-ast/frontend/parse/Expr.h.ct:4771-4774`），
  块解析**结束后**才由 `trailing_alias` 改写为声明名（`StmtDefer.h.ct:166-192`）；
- 但块内解析 `$.release()` 时就要查接收者类型（`Expr.h.ct:3599` `expr_type_text` 路径）——此时 `$` 未注册，
  返回 -1，N_MCALL 的 trait 名留空（`Expr.h.ct:3579`）；改写只动 N_VAR，**不重解析** N_MCALL；
- int 之所以正常：`$` 仅作 printf 实参，无需 parse 期接收者类型，TIR 按名字兜住
  （`TBuilder.h.ct:1150-1159`）；struct 方法调用必须 parse 期记 trait
  （`Expr.h.ct:3586` 注释），空 trait 名到发射端报 unknown receiver（`EmitExpr.h.ct:2238-2239`），
  verifier 报 V3 `call has no resolved target [E-IR-103]`（`Verifier.h.ct:208-219`）；
- **引入时间**：PH-40 R5 首版即此设计（红测 `984245f2` + 实现 `b0b02fbc`，2026-11-13，v0.40.0），
  属**实现疏漏**（改写时机晚于 trait 解析），非重构回归；
- **未暴露原因**：全部既有 `$` 夹具均为 int 值用法（p40_trailing、examples/43），
  仓内无任何 `$.` 方法调用用例——夹具盲区。本卡修复时 F1 夹具必须补上（J1 即防复发回归）。

**修复面（DEV 二选一）**：① parse 尾随块前把 `$` 注册为带声明类型的临时别名变量
（`StmtDefer.h.ct:196-251`）；② `trailing_alias` 改写后对块内空 trait 的 N_MCALL 重跑
`Expr.h.ct:3590-3599` 解析（改动更局部）。

## 2 要求

- **F1**：尾随声明块内 `$` 在 struct 类型（至少 `String`；`Vec` / `Map` 等内置 struct 类型
  同批覆盖）上展开为声明变量的只读别名，生成 C 通过 tir verifier；
- **F2**：标量形态（`int` / `long` / `bool` / `char *`）的 `$` 行为逐字节不变，
  `examples/43_errdefer` 夹具零回归；
- **F3**：负例不动——对 `$` 赋值仍报 L40-10、块内声明与 `$` 同名仍报
  `a trailing block cannot shadow the '$' name`、尾随块注册时机不变。

## 3 判据

| # | 判据 |
| --- | --- |
| J1 | §1.1 最小复现转绿：`ct build` rc=0，运行输出 `Hello, Ct!`，`$.release()` 在出口正常执行 |
| J2 | `$` 形态与变量名形态**逐字节等价**：同一程序两种写法的生成 C 与运行输出一致 |
| J3 | 全门禁：`check-all`、`check-ast`（含 `examples/43_errdefer`）、`check-seed` 两轮、goldens、`check-docs`、`g1` / `g6` / `g8` |

## 4 顺序（v1.2 窗口，批次 B-A）

1. DEV 红证：把 §1.1 收进夹具（如 `test/ast/lang39_trailing_dollar_struct.sh`），
   先红后绿（AGENTS 6.6 T-7，红证带 `baseline: <sha>` 与原始输出）；
2. DEV 修复：`$` 别名展开覆盖 struct 类型（修复面见 §1.5，二选一）；
3. REV 复核：J1–J3 逐条对照，独立复跑 §1.1–§1.3 三个探针。

> **同批硬约束**：本卡与 LANG-37/38 必须落在同一棵最终树上再重钉 pin、再出 dist。

> 本卡立案时未改任何源码 / 测试 / README；§1.1–§1.3 输出均为安装版 `ct v1.2.0` 实测原文。

## 5 DEV 处置（2026-11-30，v1.2 tag 前）

### 5.1 根因与修复（§1.5 方案①）

代码证据与 §1.5 一致：块内 `$` 先建为 `N_VAR text="$"`（`Expr.h.ct:4770-4774`），
而 `$.method` 的 trait 名在**块解析期**解析（`Expr.h.ct:3579` 起）：局部名到发射端
已不在作用域，所以方法调用必须当场记下 trait。此时 `$` 未注册，`var_type("$")`
返回 -1，`N_MCALL` 的 trait 留空；`trailing_alias` 在块解析**之后**只改写
`N_VAR`，不重解析 `N_MCALL`。struct 接收者因此到后端报 unknown receiver，TIR
verifier 报 V3 `call has no resolved target [E-IR-103]`；int 等标量只把 `$` 当
实参、TIR 按名字兜住，故此前只有夹具盲区未暴露。

采用方案①（parse 前注册临时别名，覆盖 parse 期 trait）：`parse_trailing_defer`
在 parse 块之前 push 一个临时作用域，用声明变量的类型 `declare_var("$", decl.text)`
把别名登记进符号表，并复制 `is_array` / `dims` / `is_slice` / `slice_elem` /
`slice_const` / `slice_escape` / `cview` / `initialized` / `str_immortal` /
`str_escape` / `st`，使别名在 parse 期与直接写名字等价；块解析结束立即 pop
（`StmtDefer.h.ct:236-272`）。`trailing_alias` 仍把 `N_VAR` 的 `$` 改写为声明名，
TIR / 发射端看到的仍是声明名；**不重解析整块**，无二次副作用，尾随块的注册时机
与负例均未改动。方案②（改写后重解析空 trait 的 `N_MCALL`）未采用：需要把
`Expr.h.ct:3590-3599` 的解析段抽成可重入 helper，改动面更大且要处理接收者子树
已解析状态。

### 5.2 红证（baseline `d357bf29`）

夹具 `test/ast/lang39_trailing_dollar_struct.sh` 先于修复提交
（`879c27d1` 的父提交即 `d357bf29`），用该基线的冻结 seed 构建编译器：

```console
$ TMPDIR=<tmp> bash test/ast/lang39_trailing_dollar_struct.sh <baseline ct-ast>
FAIL lang39: string §1.1 repro build: prog.ct:3:0: error: call has no resolved target [E-IR-103]
  tir: verifier: 1 TIR invariant failure(s) in this unit
  prog.ct:3:1: error: cannot resolve the method trait (unknown receiver type)
FAIL lang39: string $.release() runs at the exit build: ... E-IR-103 ...
FAIL lang39: string errdefer $ alias build: ... E-IR-103 ...
FAIL lang39: Vec<int> $ receiver build: ... E-IR-103 (2 failures)
FAIL lang39: Map<char *, int> $ receiver build: ... E-IR-103 (2 failures)
FAIL lang39: string/vec/map J2 dollar build: ... E-IR-103
FAIL lang39: string release emit: String_release(&msg) missing from the emitted C
rc=9（14 项中 9 项红；标量对照、examples/43_errdefer、两条负例同轮已绿）
```

### 5.3 绿证（修复提交 `87d166a1` 之后）

```console
$ bash test/ast/lang39_trailing_dollar_struct.sh <new ct-ast>
ok   string §1.1 repro
ok   string $.release() runs at the exit
ok   string errdefer $ alias
ok   Vec<int> $ receiver
ok   Map<char *, int> $ receiver
ok   string J2 byte-identical C + output
ok   vec J2 byte-identical C + output
ok   map J2 byte-identical C + output
ok   string $.release() emitted as String_release(&msg)
ok   scalar int/long/_Bool/char * $
ok   examples/43_errdefer
ok   scalar J2 byte-identical C + output
ok   assign to $ is L40-10 (struct)
ok   shadowing the name is refused (struct)
lang39_trailing_dollar_struct: OK (14 checks)
```

F2（标量逐字节不变）另用基线编译器对照：`int` / `long` / `_Bool` / `bool`
（`#include <stdbool.h>` + `--c-boundary=allow`）/ `char *` 五种 `$` 的发射 C
与修复前 `diff -r -x .ctcache` 为空；`examples/43_errdefer` 输出与
`prog.expected.out` 逐字节相同；`bash test/ast/p40_trailing.sh <new ct-ast>`
输出 `p40_r5: OK`（L40-10 / shadow / 时机负例不动）。

### 5.4 J1–J3

| # | 状态 | 证据 |
| --- | --- | --- |
| J1 | ✅ | §1.1 原样转绿：`ct build` rc=0、输出 `Hello, Ct!`；堆拷贝用例在块内打印 `refs=1` → `after=0`，证明 `$.release()` 在出口执行；发射 C 含 `String_release(&msg);` |
| J2 | ✅ | String / Vec / Map 三种 struct 的 `$` 与变量名形态：同一路径 `--emit-c --no-line` 的产物树 `diff -r -x .ctcache` 为空，两份可执行输出 `cmp` 相同；标量形态同法通过 |
| J3 | ✅ | `check-all: OK (8 hard gates green)`；`check-ast: 1805 passed, 0 failed, 7 skipped`（含 `lang39/trailing $ alias on struct receivers`）+ fixpoint 3 轮；`check-seed: OK (73 .c + 75 .h, two rebuild rounds byte-identical, hand-edit negative red)`；goldens 25/25；`check-warnings: 630 ok, 0 failed`；`check-docs: OK`；`g1` / `g6` / `g8` OK；`p88metrics: 9 passed, 0 failed`（emitted 48223 → 102164） |

### 5.5 提交（分支 `issue/lang39`，未 push / 未打 tag / 未改版本）

| 提交 | 内容 |
| --- | --- |
| `879c27d1` | `test(ast): LANG-39 红`（父 `d357bf29`；夹具 + check-ast 接线） |
| `87d166a1` | `fix(selfhost): LANG-39 尾随 defer 的 $ 别名按声明类型在 parse 期注册` |
| `6f6f9ece` | `chore(seed): LANG-39 同批重钉 bootstrap/MANIFEST + p88 emitted_after` |
| 本提交 | `docs(issues): LANG-39 DEV 处置与红绿证据` |

> 注：上表为 rebase 前分支口径；本分支最终树对应 `8f7f2c26` / `44c6aa5d` / `3f185fd1` / `3104ed6a`
> （红证基线 `d357bf29` 对应 `9883af07`），`git range-diff` 四对全 `=`（REV 报告 §7.6），见 §6.1。

### 5.6 边界与未执行项

- 只改 `StmtDefer.h.ct`（+33 行）：未动 `Expr.h.ct`、`StmtCore.h.ct` 的接口与
  `trailing_alias`；D-013 / D-015 未动；版本号与 tag 未动（所有者窗口）。
- 未 push、未打 tag：按交底留给父会话/所有者。
- D1 dist 重出与 podman linux/amd64 冒烟未在本轮执行（同 LANG-37/38，发布环境步骤）。
- seed 与 `p88` pin 已同批：`bootstrap/ct-ast/StmtDefer.c` +26 行、
  `bootstrap/MANIFEST.sha256` 同步、`p88_metrics.emitted_after` 102138 → 102164。

## 6 处置签收（EDITOR，2026-11-30，非作者）

> 依据 [REV 报告](../../docs/reviews/2026-11-30-lang39-rev.md) §0 / §2–§5 / §8。本段只落
> `状态` / `进度` / `处置证据`，追加最终提交链与签收结论；不改 §1–§5 的判据、范围与红绿证原文，
> 不改源码 / `bootstrap/` / 版本号，不 push、不打 tag。结论归 REV（独立复现 + 逐条对照），
> 本段不替代复核。

### 6.1 最终提交链（HEAD `92714e58` 可达）

| 环 | sha | 内容 | 核对 |
| --- | --- | --- | --- |
| 红证 | `8f7f2c26` | `test(ast): LANG-39 红`（父 `9883af07`；夹具 + check-ast 接线） | 红证基线 `d357bf29`（本树等价 `9883af07`）；夹具 14 检查 9 红，见 §5.2 / REV §2.4 |
| 实现 | `44c6aa5d` | `fix(selfhost): LANG-39 尾随 defer 的 $ 别名按声明类型在 parse 期注册` | 父 `8f7f2c26`，满足 T-7 先红后绿 |
| seed / pin | `3f185fd1` | `chore(seed): LANG-39 同批重钉 bootstrap/MANIFEST + p88 emitted_after` | `check-seed` 两轮逐字节；REV §6.3 自举发射树与 seed 一致 |
| 处置文档 | `3104ed6a` | `docs(issues): LANG-39 DEV 处置与红绿证据` | 仅 issue 文档，无源码 / 版本改动 |
| 复核 | `92714e58` | `docs(review): LANG-39 复核通过` | REV 基线 `3104ed6a` |

> rebase 前等价链 `879c27d1` / `87d166a1` / `6f6f9ece` / `b7c51966` 与上表四环逐对
> `git range-diff` 全 `=`，内容等价、仅追溯口径不同（见 §5.5 注与 REV §7.6）。

### 6.2 复核结论

| 判据 | 结果 | 证据（REV 独立复跑） |
| --- | --- | --- |
| J1 | ✅ | §1.1 原样 `ct build` rc=0、运行输出 `Hello, Ct!`；`refs=1` → `after=0`；`Vec<int>` / `Map<char *, int>` 出口释放后 `len()==0`（REV §2.1–§2.3） |
| J2 | ✅ | `String` / `Vec<int>` / `Map<char *, int>` / 用户 struct 四例 `diff -r -x .ctcache` 为空、`prog.c` sha256 相同、运行输出 `cmp` 相同、无裸 `$`（REV §3） |
| F1 | ✅ | 内置 struct 三例 + 用户自定义 struct（trait 方法）`$.sum()` 探针通过；旧编译器同例 `E-IR-103`（REV §2.5） |
| F2 | ✅ | `int` / `long` / `_Bool` / `char *` 与 `examples/43_errdefer` 发射 C 逐字节不变；`bool`（`stdbool.h` + `--c-boundary=allow`）通过（REV §4.1） |
| F3 | ✅ | 对 `$` 赋值仍报 L40-10；同名 shadow 仍报 `a trailing block cannot shadow the '$' name`（嵌套位置同样拒绝）；`p40_trailing.sh` 输出 `p40_r5: OK`（REV §4.2） |
| J3 | ✅ | `check-all` 8/8、`check-ast 1805 passed, 0 failed, 7 skipped` + fixpoint 3 轮、seed 两轮、goldens 25/25、warnings 630/0、`check-docs` OK、`g1` / `g6` / `g8` OK、p88 9/0（REV §5） |
| D1 | ⏳ 待重出 | dist 须从含 LANG-39 的 v1.2 最终树重出 + podman linux/amd64 冒烟；本轮与 REV 均未执行（REV §7.1，s10 的 D1 已转 ⛔） |

### 6.3 门禁（EDITOR 签收轮）

```console
$ python3 test/docs/check-docs.py
check-docs: OK (4375 relative links in 523 files, 2170 fragment(s) in 931 Markdown files, v1.2.0, 8 hard gates, 73 phase status, 8 适用版本 header(s), 2 superseded link(s), 26 signoff(s), 12 briefing item(s), 34 J-6 row(s), 39 stability row(s), 2 compat marker(s), 20 capability row(s), 0 bare CT + 0 bare ct in 98 active file(s), 4 README snippet source(s), 125/125 outline entr(ies), 3 spec line anchor(s) in 3 ledger entr(ies), 48 diagnostic code(s), 641 EN link(s) in 24 English mirror(s))
design window: ok (73/12)
$ bash tools/check.sh g1
g1: OK (phase IDs all v<M>-PH-<n>, window W2; 77 card(s), 77 ledger row(s))
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
$ bash tools/check.sh g6
g6: OK (354 issues; open=5 verified=329 rejected=13 deferred=4 superseded=3)
```

### 6.4 签收

| 项 | 值 |
| --- | --- |
| 状态变更 | `open` → `verified`（2026-11-30） |
| 依据 | REV §0 / §8：J1–J3 全过、未过项 0；F1–F3 逐条对照通过；门禁 8 门 + `g1` / `g6` / `g8` 绿 |
| 签收人 | EDITOR（非作者，2026-11-30）：只改 `状态` / `进度` / `处置证据`、追加本段与 §5.5 注；未参与 LANG-39 实现 |
| 未做 | 不改源码 / `bootstrap/` / 版本号；不 push、不打 tag；不代 REV 复核；**D1 dist 重出仍待**（发布环境步骤，交收口 / 所有者） |
| 再复核触发 | ①D1 从最终树重出（dist sha 变化）；②`bootstrap/` 或 p88 pin 再变动；③`test/ast/lang39_trailing_dollar_struct.sh` 语义再变更 |
