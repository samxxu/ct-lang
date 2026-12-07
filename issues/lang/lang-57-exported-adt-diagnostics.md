# LANG-57 · 导出 ADT 的可见性诊断与 `match (*ptr)` 类型推断

| 项 | 值 |
| --- | --- |
| 模块 | selfhost 检查器 / 导出面诊断 / `match` subject 类型推断 |
| 定性 | 诊断与易用性欠账；不改变 ADT 布局或运行时语义 |
| 严重度 | **P2**：应在 Ct 阶段给固定诊断，避免落到 cc 警告或要求中间值 |
| 锚点 | `ct v1.3.5`；外部报告 2026-12-07 §7 |
| 状态 | **verified** |
| 窗口 | **1.3.6（patch，已排期，2026-12-07）**：LANG-55/56 之后做；容量不足则留到下个 patch，不预设版本号 |
| 负责人 | DEV（诊断/推断）；VERIFY（固定诊断码与负例） |
| 依据 | 外部报告 §7；**两项均未在本仓复现**（2026-12-07 仅核对报告与 LANG-55 导出路径，未跑夹具）；LANG-55 导出路径 |
| 关联 | [LANG-55](lang-55-exported-adt-glue-linkage.md)、[LANG-50](lang-50-exported-header-incomplete-instance-diagnostic.md) |

## 1 现象

> 2026-12-07：以下两条来自外部报告，本仓尚未复现；开工前先各写一个红证夹具。

### 1.1 非 `pub` ADT 用于导出的 `Vec<E>`

消费者 cc 报：

```text
declaration of 'struct Val' will not be visible outside of this function
```

期望：Ct 阶段给固定诊断，或按导出面自动提升可见性。默认选“固定诊断”，不静默提升。

### 1.2 `match (*ptr)`

```text
cannot determine the type of the match subject
```

目前必须先：

```text
JsonNode v = *ptr;
match (v) { ... }
```

期望：直接 `match (*ptr)` / 字段链可用；若暂不支持，文档明确要求中间值，并给可操作诊断。

## 2 修复要求

1. 非 `pub` ADT 出现在导出 `Vec<E>` / `Map<K,E>` 时，Ct 阶段给固定诊断码，指出需要 `pub` 或改用非导出面。
2. `match` subject 为解引用/字段链时，能推断类型则直接支持；不能推断时给固定诊断，并在文档写明中间值写法。
3. 不改变现有合法程序的生成结果；只补诊断与推断。

## 3 验收

| # | 判据 |
| --- | --- |
| A1 | 非 `pub` ADT 导出负例稳定报固定诊断，不再落到 cc 警告 |
| A2 | `pub` 版本同例构建通过 |
| A3 | `match (*ptr)` 正例通过；不支持时给固定诊断 + 文档 |
| A4 | `g6` / `check-docs` / 相关 goldens 全绿 |

## 4 排期

- `1.3.6` 低优先；LANG-55/56 完成后做。
- 若容量不足，留到下个 patch；不为此新开版本位。

## 5 处置

### 5.1 红证（baseline `746930736`）

实现前的 HEAD 即 `746930736`。用 `bootstrap/ct-ast` 构建的基线编译器跑新夹具
`test/ast/lang57_export_diag.sh`：

```console
$ bash test/ast/lang57_export_diag.sh /tmp/l57-dev/ct-ast; echo rc=$?
FAIL lang57: vec_nonpub: missing fixed diagnostic [E-TYPE-003]
FAIL lang57: vec_nonpub: the cc visibility warning still escapes
  .ctbuild/x.h:24:39: warning: declaration of 'struct Val' will not be visible outside of this function [-Wvisibility]
FAIL lang57: map_nonpub: missing fixed diagnostic [E-TYPE-003]
  .ctbuild/x.h:27:16: error: field has incomplete type 'struct Val'
FAIL lang57: field_nonpub: missing fixed diagnostic [E-TYPE-003]
FAIL lang57: global_nonpub: missing fixed diagnostic [E-TYPE-003]
FAIL lang57: match_deref: the deref / field-chain subject did not build
  prog.ct:17:5: error: cannot determine the type of the match subject
  prog.ct:31:5: error: cannot determine the type of the match subject
FAIL lang57: match_conditional: missing fixed diagnostic [E-TYPE-004]
  prog.ct:9:5: error: cannot determine the type of the match subject [E-PARSE-999]
lang57: 16 passed, 22 failed
rc=1
```

红提交只加夹具、`check-ast` 接线与本段证据，不含实现。

> 基线 `746930736` 的 `selfhost/check-ast.sh` 在 `lang55/adt-export-link` 的
> `else` 分支后缺 `fi`（`40948a70d` 引入）：`bash -n` 报
> `line 9987: syntax error: unexpected end of file`，且 lang55 成功时其后的门禁全被
> 当作 else 分支跳过。本红提交一并补上该 `fi`，否则 LANG-57 夹具无法在 check-ast 中执行。

### 5.2 实现（绿）

红提交：`085197aee`（`test(ast): LANG-57 红`，父 `746930736`）；实现提交为
`fix(ast): LANG-57 导出 ADT 可见性诊断与 match 解引用推断`（本段所在提交）。

- **非 pub 导出面（E-TYPE-003）**：`selfhost/ct-ast/emit/EmitShell.h.ct` 新增
  `header_npub_type`，在写任何导出头内容之前由 `header_layout_check` 对
  `LPS_PROTO`（`pub` 函数返回/参数）、导出 `pub struct` 字段与导出 `pub` 全局做按值检查：
  - 直接按值使用非 `pub` ADT/struct，或经 `Vec<E>` / `Map<K,E>` 等按值泛型实例的
    实参递归命中，即报固定诊断：
    `exported function '<f>' uses non-pub type '<T>'; declare '<T>' pub or move this use off the exported surface`
    （字段形态为 `exported field '<f>' ...`），位置取函数行或字段名。
  - 指针/数组拼写只需 tag，不报；实例行、模板行不误判。
  - 诊断发生在 `cc` 之前，`-Wvisibility` / `incomplete type` / `conflicting types`
    不再出现。
- **`match (*ptr)`（E-TYPE-004）**：`selfhost/ct-ast/semantics/TypeInfer.h.ct` 给
  `tc_expr_type` 补 `NK_DEREF` 切片 `tc_expr_deref`，按被指类型去掉一个 `*`。因此
  `match (*p)`、`(*p).f`、`p->f.g` 都能推断主语；字段链本身沿用既有
  `tc_expr_member_or_arrow`。仍不可推断的主语（如条件表达式 `c ? a : b`）保留原文案
  `cannot determine the type of the match subject`，并登记固定码 `E-TYPE-004`；
  规范给出中间值写法 `T v = c ? a : b; match (v) { … }`。
- **码与文档**：`diag/DiagRegistry.h.ct` 增 `E-TYPE-003` / `E-TYPE-004`；
  `docs/diagnostics/codes.md` / `codes.en.md` 增两行并把计数改为 65（E 49 + W 16，
  TYPE 7）；`docs/language-spec.md` / `.en.md` §4.73 主语段补解引用/字段链与中间值写法。
- **夹具与探针**：`test/ast/lang57_export_diag.sh` 覆盖 Vec/Map/字段/全局四种非 pub 形态、
  `pub` 正例（无 cc 警告）、`match (*p)` / `(*p).f` / `p->f.g` / 表达式 `match`、
  条件主语负例与中间值正例；接入 `selfhost/check-ast.sh`。新增 `Deref` 切片使
  `test/ast/p87_checker.sh` 的切片清单从 16/21 变为 17/22；源码增加使
  `docs/history/p88_metrics.md` 的 live pin `emitted_after` 更新为 `152098`。
- **bootstrap**：`bash selfhost/gen-seed.sh` 重生成（122 `.c` + 124 `.h`），未手改；
  `check-seed` 两轮逐字节。

### 5.3 绿证（同一工作树；未 push / 未改版本 / 未打 tag）

```console
$ bash test/ast/lang57_export_diag.sh <seed-ct-ast>
lang57: 38 passed, 0 failed
OK lang57

$ bash test/ast/p87_checker.sh <seed-ct-ast>
p87checker: slices=17 kinds=22
p87checker: 6 passed, 0 failed

$ bash test/ast/p88_metrics.sh <seed-ct-ast>
p88metrics: 9 passed, 0 failed
  p88metrics: emitted C 49115 -> 152098

$ bash selfhost/check-seed.sh
check-seed: OK (122 .c + 124 .h, two rebuild rounds byte-identical, hand-edit negative red)

$ bash selfhost/check-all.sh
  ok    lang57/export-diag (OK lang57)
  == summary: 1859 passed, 0 failed, 7 skipped ==
  pkg/run.sh: 168 passed, 0 failed
  check-warnings: 747 ok, 0 failed
  check-semantics: OK (24 assertions)
  check-goldens-ast: 33/33 (+ emit 4/4, archive-manifest 46 files)
  security probes: 10 PASS, 0 EXPECTED-FAIL
  lib-contract: OK (27 checks)
check-all: OK (10 hard gates green)

$ bash selfhost/check-sanitizers.sh
check-sanitizers: OK (712 checks, no sanitizer report)

$ python3 test/docs/check-docs.py
check-docs: OK (..., v1.3.5, 10 hard gates, ..., 65 diagnostic code(s), ...)
```

### 5.4 边界与未做

- `ct check` 是单单元入口，不写导出头，因此 E-TYPE-003 只在 `ct build` 的 header
  writer 触发；与 LANG-50 的既有边界一致。`ct build` 在 `cc` 之前非零退出。
- 条件表达式主语仍不推断（`E-TYPE-004`），规范已写中间值写法；本卡不扩表达式
  `match` 的非 ADT 主语。
- 指针元素（`Vec<Val *>`）只发 fwd tag，不误报；直接按值导出非 pub 类型也一并
  命中（比卡片 §1.1 的 Vec/Map 形态更严，方向一致）。
- 版本仍为 `1.3.5`；未 push、未改版本、未打 tag。`status` 保持 `open`，等待 VERIFY/REV。
