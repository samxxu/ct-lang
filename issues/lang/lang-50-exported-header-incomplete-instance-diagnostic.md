# LANG-50 · 导出头按值字段引用不可见泛型实例时缺 Ct 诊断

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（frontend/typecheck + EmitHeader 规划）+ language-spec |
| 定性 | **bug（诊断缺陷）**：导出头把泛型实例用于按值字段，布局不可见时仍生成不完整 C，`ct check` 假绿，直到 cc 才失败；诊断判据按 **D-037 的 C 规则**（按值使用要求完整布局可见） |
| 严重度 | **High（P1：导出接口不可用，且错误暴露在 cc 阶段）** |
| 锚点 | `2026-12-02` 所有者裁定“是 bug，需要完整修复”；外部复现 `ct v1.2.2` |
| 状态 | **verified** |
| 窗口 | **v1.2.6 第一批，本批第一张卡** |
| 负责人 | DEV（frontend/typecheck + EmitHeader 规划）；ARCH（§4.51 诊断口径）；VERIFY（负例/退出码）；REV（不误伤既有形态） |
| 依据 | `pub struct Holder { Vec<String> v; } use Drop;` 生成头只有 `struct Vec_String;`，完整定义在 `x.c` 的 `#include "x.h"` 之后，消费方 cc 报 `field has incomplete type` |
| 关联 | [D-037](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-037.md)（ABI 方向 C）、[battle/abi-direction-1](../../battle/abi-direction-1/question.md)、[LANG-51](lang-51-exported-header-generic-layout.md)（C 落地，本卡是其前置）、[LANG-28](lang-28-json-tree-b.md)、§4.51 2615-2616 / 2670-2671、§4.11.2 |

## 1 目标

只做止血：在 **Ct 编译期**识别“导出 `.h.ct` 的 `pub struct` 含按值泛型实例字段，而该实例布局无法在本头文件内闭合”，给出固定诊断并非零退出；禁止再生成不完整 C 交给 cc。

诊断判据统一按 **D-037 的 C 规则**：**按值使用要求完整布局可见**。本卡只落诊断与错误文案；不生成不透明 API、不删除 `#ifdef` 双视图、不把混合可见性类型改为指针构造——这些属于 [LANG-51](lang-51-exported-header-generic-layout.md) / `1.3.0`。因此本卡可以留在 `v1.2.6` 作为 fail-closed 先行，版本策略不因本卡改变。

本卡**不实现**完整布局，不声称支持 `Vec<UserStruct>` / `Map<String,UserStruct>`；完整支持见 [LANG-51](lang-51-exported-header-generic-layout.md)。

## 2 判定范围

必须报错的形态：

- `pub struct Holder { Vec<String> v; }`
- `pub struct Holder { Vec<UserStruct> v; }`
- `pub struct Holder { Map<String,UserStruct> m; }`
- `pub struct Holder { Map<String,UserStruct *> m; }`
- 上述形态即使带 `use Drop` 也一样报错（`use Drop` 会强制整份布局进头，见 [§4.11.2](../../docs/language-spec.md#4112-字段级可见性lang-9--v0-ph-73)）。
- 按 D-037：按值使用任一「完整布局不可见」的导出类型（含混用 `pub` / 非 `pub` 字段的类型）都属同一判据；本卡先覆盖导出头按值字段这一形态。

不得误伤的形态：

- 已预实例化、布局在共享头可见的 `Vec<int>`、`Map<int,int>`、`Vec<Foo *>`、`Map<char *, Foo *>`；
- 指针字段 `Vec<Foo> *` / `Map<String,Foo> *`（只需前向声明）；
- 普通 `.ct` 单元里的同类字段（现有路径可编译）；
- 全私有但布局完整可见的核心类型（`Box` / `Option` / `String`）继续按值，不受本卡影响。

## 3 诊断契约

- 触发点：导出头类型规划 / 按值使用判定阶段；错误带文件、行、列、字段名、实例名。
- 判据：D-037 的 C 规则——按值使用要求完整布局可见；布局不可见时只能改指针。
- 固定文本（**定稿**，2026-12-03 DEV）：
  `exported field '<field>' uses generic instance '<inst>' whose layout is not available in this header; use a pointer field (D-037)`
  - `'<field>'` 是字段名；`'<inst>'` 是编码后的实例名（如 `Vec_String` / `Map_String_lib__User`），与生成头里的 tag 一致。
  - 去掉草案里的 `or wait for LANG-51`：编译器诊断不引用内部后续卡；改用指针是当前唯一可执行出口。
  - 位置：字段名（`file:line:col`），不指向 `struct` 关键字。
- 退出码非 0；不产出可被 cc 消费的 `.h`/`.c` 组合（至少保证 `ct build` 在 cc 前失败）。
- 负例进 `test/ast`，断言错误文本与退出码；正例断言既有形态不变。

## 4 规范同步（验收项）

- [§4.11.2](../../docs/language-spec.md#4112-字段级可见性lang-9--v0-ph-73) 与 [§4.51](../../docs/language-spec.md#451-泛型-struct固有方法与内置容器phase-29) 已按 [D-037](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-037.md) 改写：导出头只有「完整布局」或「只有 tag」两种形态，不存在字段不全的定义。
- 本卡落地后，诊断与规范一致；任何文档/卡片不得声称 `Vec<UserStruct>` / `Map<String,UserStruct>` 已支持，直到 LANG-51 完成。

## 5 验收判据

- 四个失败形态全部在 `ct check` / `ct build` 阶段报固定诊断，**没有** cc 的 `incomplete type`。
- 四个既有可过形态与普通 `.ct` 形态不回归。
- `check-ast`、`check-warnings`、`check-semantics`、`check-goldens-ast`、`check-seed`（两轮）、`check-all`、`check-docs` 绿。
- 新增负例覆盖 `Vec<String>`、`Vec<UserStruct>`、`Map<String,UserStruct>`、`Map<String,UserStruct *>`、`use Drop`；正例覆盖四个既有可过形态。

## 6 与后续卡的关系

- LANG-51 按 D-037 的 C 规则落地：完整布局类继续按值，混合可见性类改不透明句柄。本卡的负例在 LANG-51 完成后按 C 分类处理：完整布局形态转正例，不透明形态保留为“按值使用”负例。
- LANG-51 随 `1.3.0`（破坏性 MINOR，非 patch）发布；本卡留在 `v1.2.6` 作为诊断先行。
- 本卡不依赖 LANG-28 的 B1/B3；LANG-51 也不再依赖——B1/B3 已由 [LANG-29](lang-29-adt-match-complete.md) 于 2026-11-24 交付并 `verified`（见 LANG-51 §2.1）。

## 7 DEV 处置（分支 `issue/lang50`；未 push / 未改版本 / 未打 tag）

### 7.1 实现

- **固定诊断**：`exported field '<field>' uses generic instance '<inst>' whose layout is not available in this header; use a pointer field (D-037)`；位置取字段名（`file:line:col`）。
- `selfhost/ct-ast/backend/emit/EmitShell.h.ct`：`write_unit_header_body` 在写任何头内容之前调用
  `header_layout_check`。它遍历本单元导出 `LPS_TYPE` 行里的 `pub struct`，对每个按值字段取
  `type_inst_index`；`header_inst_available` 按 `ct_shell_plan_add_glue` 的 header 规则判断布局是否
  可见——`pub` 模板、属主是 `.h.ct`、元素非 foreign，且属主头是本头 / 内置层 / 直接或传递依赖头。
  不可见即用 `Field.line` / `Field.col` 报错并返回非零。
- `frontend/module/Module.h.ct`：`write_unit_header` 的失败改走 `fail_emit`，把 emitter 记下的行/列
  带回 driver（原 `fail` 会退化成 `ctc:` 无位置）。只影响头写入失败的定位，不改任何诊断文本。
- **不做**：不实现完整布局、不生成不透明 API、不删除 `#ifdef CT_UNIT_PRIVATE`、不改 ABI、不把
  混合可见性类型改成指针构造；这些属于 LANG-51 / `1.3.0`。指针字段因 `type_needs_layout` 对 `*`
  直接返回 0 而跳过；普通 `.ct` 不经过 header writer。

### 7.2 红证（baseline `ce0e6a55`）

```console
$ TMPDIR=<tmp> bash test/ast/lang50_export_layout.sh <baseline ct-ast>
FAIL lang50: lang50_vec_string: fixed diagnostic
  .ctbuild/x.h:24:23: error: field has incomplete type 'struct Vec_String'
FAIL lang50: lang50_vec_user: fixed diagnostic
  .ctbuild/x.h:24:26: error: field has incomplete type 'struct Vec_lib__User'
FAIL lang50: lang50_map_string_user: fixed diagnostic
  .ctbuild/x.h:25:33: error: field has incomplete type 'struct Map_String_lib__User'
FAIL lang50: lang50_map_string_user_p: fixed diagnostic
  .ctbuild/x.h:25:35: error: field has incomplete type 'struct Map_String_lib__User_p'
FAIL lang50: lang50_use_drop: fixed diagnostic
  .ctbuild/x.h:24:23: error: field has incomplete type 'struct Vec_String'
...
lang50: 15 failure(s)
$ echo $?
1
```

红证的 15 项 = 5 个失败形态 × 3 条断言（固定诊断 / 无 cc incomplete type / 无残留头）。同时
`Vec<int>` / `Map<int,int>` / `Vec<User *>` / `Map<char *, User *>`、两个指针字段、`String` /
`Option<int>` 与普通 `.ct` 在 baseline 全绿，证明夹具只测本卡目标。

### 7.3 绿证（最终树）

```console
$ TMPDIR=<tmp> bash test/ast/lang50_export_layout.sh <final ct-ast>
ok   lang50_vec_string: Vec_String refused at the field's line and column
ok   lang50_vec_string: no cc incomplete-type failure
ok   lang50_vec_string: no consumable header product
...（5 个失败形态 × 3 条断言）
ok   lang50_vec_int: Vec<int> builds and runs
ok   lang50_map_int_int: Map<int, int> builds and runs
ok   lang50_vec_user_p: Vec<User *> builds and runs
ok   lang50_map_char_user_p: Map<char *, User *> builds and runs
ok   lang50_ptr_vec_user: pointer field Vec<User> * builds
ok   lang50_ptr_map_user: pointer field Map<String, User> * builds
ok   lang50_string: core type String builds
ok   lang50_option_int: core type Option<int> builds
ok   lang50_plain: ordinary .ct passes ct check
ok   lang50_plain: ordinary .ct emits complete C
lang50: 0 failure(s)
```

实际诊断样例（`ct build`，cc 之前）：

```console
$ ct build -I . prog.ct -o out/prog
./lib/x.h.ct:4:17: error: exported field 'held' uses generic instance 'Vec_String' whose layout is not available in this header; use a pointer field (D-037)
$ echo $?
1
```

### 7.4 规范同步

- [§4.11.2](../../docs/language-spec.md#4112-字段级可见性lang-9--v0-ph-73)：新增「诊断先行（LANG-50 / v1.2.6）」条，写死固定文本、位置、指针字段/普通 `.ct` 不受影响，以及 `1.3.0` 前不得声称 `Vec<UserStruct>` / `Map<String,UserStruct>` 已支持。
- [§4.51](../../docs/language-spec.md#451-泛型-struct固有方法与内置容器phase-29)：在实例化条补 Ct 阶段硬错与 LANG-51 边界。
- `docs/history/p88_metrics.md`：发射 C 118778 → 118917（+139，只来自编译器自身源码），pin 与叙述同步。

### 7.5 门禁

| 门禁 | 结果 |
| --- | --- |
| `check-ast` | `summary: 1833 passed, 0 failed, 6 skipped`；`self-compile (fixpoint: 2 rounds byte-identical)`；`ok lang50/export-layout (lang50: 0 failure(s))` |
| `check-all` | `check-all: OK (9 hard gates green)` |
| `check-seed`（两轮） | `check-seed: OK (95 .c + 97 .h, two rebuild rounds byte-identical, hand-edit negative red)` |
| `check-goldens-ast` | `check-goldens-ast: 25/25`；`archive-manifest: OK (46 files)` |
| `check-warnings` | `check-warnings: 655 ok, 0 failed` |
| `check-semantics` | `check-semantics: OK (24 assertions)` |
| `check-docs` | `check-docs: OK (4807 relative links in 551 files, …, v1.2.5, 9 hard gates, …)` |
| `g1` / `g6` / `g8` | `g1: OK (phase IDs all v<M>-PH-<n>, window W2; 77 card(s), 77 ledger row(s))`；`g6: OK (400 issues; …)`；`g8: OK (PN-2 version coherence; 9 legacy offsets)` |
| 版本 | 仍 `1.2.5`（本卡不 bump；`v1.2.6` 批次收口时统一移动） |

### 7.6 提交

| 提交 | 内容 |
| --- | --- |
| `79a5f4bfe` | `test(ast): LANG-50 红（导出头按值泛型实例）`（父 `ce0e6a55`；夹具 + check-ast 接线） |
| `f2dfd2dff` | `fix(selfhost): LANG-50 导出头按值泛型实例在 Ct 阶段硬错` |
| `802bdad39` | `chore(seed): LANG-50 重钉 bootstrap/MANIFEST`（gen-seed 重出 95 .c + 97 .h；未手改） |
| `966ebf4e5` | `test(ast): LANG-50 夹具沿用导出的 CC`（REV O1 指出原表漏列） |
| `84c3c9450` | `docs(spec): LANG-50 §4.11.2/§4.51 诊断口径 + 处置与证据` |

> 2026-12-04 收口：上表原引 `08978730` / `d544e7a8` / `fdafc281` 是合入前
> `issue/lang50` 链的 sha（tree 与本分支对应提交相同），已改为本分支实际 sha；
> 与 [REV 报告](../../docs/reviews/2026-12-03-lang50-rev.md) §7 O1 的建议一致。

### 7.7 边界与观察

- `ct check` 是单单元、不支持 `import`；多单元导出头的布局不可见只出现在 `ct build` 的 header
  writer。本卡在 `ct build` 写头前失败（cc 之前），未声称 `ct check` 覆盖多单元。
- 指针字段不触发本诊断：`type_needs_layout` 对含 `*` 的拼写直接返回 0。最小夹具里
  `Vec<String> *` / `Map<String,User> *` 仍可能在更晚的 `cc` 阶段因 `String.h` 未进 include 闭包而
  失败（既有依赖头问题，与本卡诊断无关）；夹具用 `Vec<User> *` 与带 `String` 字段的
  `Map<String,User> *` 证明指针形态不被本卡误伤。
- 本卡不实现完整布局；`Vec<UserStruct>` / `Map<String,UserStruct>` 仍未支持，完整支持见 LANG-51。


## 8 REV 复核与收口（2026-12-04）

| 项 | 值 |
| --- | --- |
| 状态 | **verified** |
| 复核报告 | [2026-12-03-lang50-rev.md](../../docs/reviews/2026-12-03-lang50-rev.md)：**`REV: 通过`**（5 形态 × 3 断言、正例/不回归、红绿链、`check-all` 9 门、规范一致均独立复现） |
| 交付版本 | `v1.2.6`（`CTC_VERSION` 1.2.6；本卡在 `v1.2.5` 批次内实现、`v1.2.6` 收口） |
| 已知边界 | ① `ct check` 单单元路径不覆盖多单元导出头，只有 `ct build` 写头前硬错（REV O4）；② 用户自定义泛型模板的跨单元元素（如 `Pair<User>`）仍落到 cc（REV O2，不属本卡 §5 五种形态，归 LANG-51 收口前推广或另立）；③ `Box<T>` 在 `.h.ct` 解析期仍不接受字段形态（REV O3，既有边界）；④ 失败路径可能留 `.ctbuild/*.c`（无 `.h`），不构成可消费头（REV O5）。 |
| 未声称 | 不声称 `Vec<UserStruct>` / `Map<String,UserStruct>` 已支持，也不声称“所有按值泛型实例已 fail-closed”（REV O2）；完整布局见 [LANG-51](lang-51-exported-header-generic-layout.md) / `1.3.0`。 |

```console
$ sh test/ast/lang50_export_layout.sh .temp/v126/ct-final
lang50: 0 failure(s)
```

