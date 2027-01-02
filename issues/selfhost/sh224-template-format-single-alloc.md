# SH-224 · 模板 `.format()` 专用 C 运行时函数（`Str` 视图片段数组，单 malloc 零解析）

| 项 | 值 |
| --- | --- |
| 模块 | selfhost/ct-ast 发射器（模板字面量路径，§4.82） |
| 类型 | 性能优化（生成 C 质量环） |
| 严重度 | **Low**（正确性无涉；收益可测量） |
| 状态 | verified |
| 窗口 | 源码线批间空隙随批清（最早 **02-04**，M2 之后、fmt 锁形 02-03 之后；不与迁移批次 01-13～27 并行——同占 selfhost 单写者） |
| 来源 | 2026-12-19 探针实测（USER 提问「拼接效率」触发，[`/tmp/fmt-probe/`](file:///private/tmp/fmt-probe/fmt_probe.ct)） |

## 现状（红证实测）

探针 `"hi {who}, n={n}.".format()`（3 字面段 + `char *` + `int`）当前发射产物：

```c
struct String _ct_fmt5 = ct_str_alloc("hi ", (int)((sizeof("hi ") - 1)));
ct_str_append(&_ct_fmt5, (who), ct_str_len((who)));
ct_str_append(&_ct_fmt5, ", n=", (int)((sizeof(", n=") - 1)));
ct_str_append_int(&_ct_fmt5, (long)(n));
ct_str_append(&_ct_fmt5, ".", (int)((sizeof(".") - 1)));
```

根因：[`ct_str_append`](../../lib/core/Str.shim.h#L655) **每次调用一次 `realloc`**（`need = hdr + len + n + 1`，无倍增扩容）。N 段模板 = 1 malloc + (N−1) realloc + N memcpy，段数多时内存搬运 O(L²)。

## 目标形态（2026-12-19 USER 四次裁定终稿：`Str` 视图片段数组）

发射器把 `.format()` 拆为 **`Str` 视图片段数组**（`{ptr, len}`——字面段 len 编译期常量、`Str`/`String` 占位零拷贝直传），手写 C 运行时函数只做**拼接**：

```c
/* 手写 C，进 lib/core，全库唯一实现：len=-1 哨兵结尾（视图无 NUL 约定） */
struct String ct_str_format(const struct Str parts[]);

/* 调用点产物：字面段编译期常量视图 + 零拷贝 Str 参 + 标量栈缓冲 helper */
char _ct_b1[24];
const struct Str parts[] = {
    ct_str_lit("hi "), (who /* Str 视图直传 */),
    ct_str_lit(", n="), ct_str_int(_ct_b1, n),
    ct_str_lit("."), {0, -1}
};
struct String s = ct_str_format(parts);
```

- **三类字符串统一（2026-12-19 USER 裁定）**：模板格式化**只有一种实现**——三种字符串类型的占位在编译期降层统一为 `Str` 视图后再进入 `ct_str_format`：`CharStr`（`char *`）→ 隐式视图转换（运行时一次 `strlen` 构造 `{ptr, len}`，C 串本质成本仅此一处）；`String` → `as_str()` 借用（零拷贝，现成 API）；`Str` → 本体直传。运行时函数**无任何字符串类型分支**，标量占位（int/long/bool）走栈缓冲 helper 转 `Str` 视图，同样归一
- `ct_str_format` 内部：sizing（字面段 len 常量折叠 + `Str` 参读 len O(1) + `char *` 参 strlen——C 串本质成本 + 标量 digits）→ **单 malloc** → 一趟 memcpy，0 realloc
- **性能封顶**：剩余成本 = 问题下限（1 分配 + 1 趟 memcpy + 参数信息成本），无结构性瓶颈；实现时顺手做常量段表 `.rodata` 静态化
- **正确性红利**：视图承载内嵌 `\0` 保真（`char *` 形态会经 `.cstr()` 语义降级，此形态消除该步）
- **安全不变**：片段即数据，无任何 `%`/标记解析（SH-165 根因消除态保持）；占位类型白名单检查保留在 Ct 编译期；占位按源码顺序各求值一次（§4.82）
- 演进记录：struct 双数组 → 骨架串+varargs → `char *parts[]` → **`Str` 视图 `parts[]` 终稿**（USER 裁定：view 形式自带 len 免重算长度，性能更高且消 NUL 拷贝）

## 验收

| # | 判据 |
| --- | --- |
| A1 | 探针产物 `.format()` 路径 = `Str` 视图片段数组 + **一次 `ct_str_format` 调用**；三类字符串占位（CharStr/String/Str）降层后统一为 `Str` 视图（运行时无类型分支）；无内联 `ct_str_alloc`/`ct_str_append` 链、0 处 `realloc(`、无 `.cstr()` 降级拷贝、无逐调用点生成的 helper 函数；输出与现实现逐字节一致 |
| A2 | golden 重 pin 按 [D-48](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-48.md)① 默认授权（发射器改动 + 验证通过即 pin，不停等） |
| A3 | seed 两轮逐字节 + check-all 绿；`ct_str_append`/`ct_str_append_int` 运行时函数保留（其他调用方仍用） |
| A4 | 段数压力夹具（如 8/16/32 段模板）编译产物 malloc 计数 = 1（计数探针或源码审查记录）；`ct_str_format` 位于手写 C（`lib/core`），非 Ct 生成 |

## 约束

- 依赖：SH-165 的 `Str.printf`/`String.printf` 删除收口后动工（同一发射区域，避免冲突）
- 发射器改动带 golden 变更——T-7 红证/重 pin 纪律不变（[D-47](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-47.md) 质量墙）
- 不做倍增扩容等运行时改造（那是 `ct_str_append` 通用语义，非本卡范围；若需另行立卡）

## 处置（DEV，2026-12-22）

### 红证（T-7）

- `baseline: faefc6934`
- 夹具：`test/ast/sh224_format_parts.sh`
- 命令：`CT_HARNESS_TEMP_ALLOW=1 sh test/ast/sh224_format_parts.sh ./.temp/m2/v190/ct`
- 原始输出：
  ```
  FAIL sh224_format_parts: the .format() expansion does not call ct_str_format
  ```
- 退出码：1
- 说明：夹具的三类型一致性检查、3/8/32 段构建检查均已通过，唯一失败在 A1 的核心判据——当前发射器仍生成 `ct_str_alloc` + `ct_str_append*` 链，不生成 `ct_str_format(parts)`。基线产物形态（`probe.ct` 实测）：
  ```c
  struct String _ct_fmt5 = ct_str_alloc("hi ", 4);
  ct_str_append(&_ct_fmt5, (who), ct_str_len((who)));
  ct_str_append(&_ct_fmt5, ", n=", 4);
  ct_str_append_int(&_ct_fmt5, (long)(n));
  ct_str_append(&_ct_fmt5, ".", 1);
  ```

## 处置（DEV，2026-12-22，实现收口）

### 首段字面量取法（原来卡住的三轮试错的根因）

`Expr.tmpl_expand_fmt_finish`（`selfhost/ct-ast/grammar/Expr.h.ct:1454-1471`）把段链的
**第一个元素**（`aux == TMPL_FMT_LIT`）从 `a` 链弹出，存进 `N_BLOCK.b` 的退休种子调用
`ct_str_alloc(lit0, len)`；`tmpl_alloc_call`（`:1376-1400`）定义其槽位：

- `call.a` = 首段 `N_STR` 节点（字面量本身）
- `call.b` = `-1`
- 字节数**不可从 `node(lit).next` 解引用**：该槽在此复用了兄弟链指针的语义位存字节数，
  当索引读会取到错误节点（实测得 16 而非 3）。发射侧用 `sizeof(lit) - 1`。

结论：首段在 `b` 槽，`a` 链只承载其后的段——两者都取，既不重复也不丢失。

### 标量段

`TMPL_FMT_INT` / `LONG` / `BOOL` = **4 / 5 / 6**（`Expr.h.ct:720-722`）。三者都走栈缓冲：
先在数组之前 `snprintf` 进 `char X_bN[32]`，再以 `{buf, strlen(buf)}` 视图进 parts 数组。
不能在聚合初始化里放语句表达式（C99 不允许）。

### 运行时

`ct_str_format`（`lib/core/String.h.ct`）：一次 sizing、一次 `malloc`、一趟 `memcpy`，
0 realloc；结果与 `ct_str_alloc` 同布局，是可继续 append 的普通拥有句柄。

### 验证

| 判据 | 结果 |
| --- | --- |
| A1 | `test/ast/sh224_format_parts.sh` → `OK (ct_str_format over Str views; 3/8/32 segments build)` |
| A2 | goldens 按 D-48① 重 pin：`sh130/{multi,single}`、`codegen/{greeter,match_adt}`、`38_error_try.c`；`check-emit-goldens.sh` → 4/4 |
| A3 | `check-seed.sh` → OK（两轮 byte-identical）；`check-all.sh` AST 段 1906 passed / 3 failed，三个失败均归 SH-226（`ct_str_stdout` 既有缺陷，基线同样复现） |
| A4 | 3 / 8 / 32 段模板均在夹具内构建通过；`ct_str_format` 手写于 `lib/core`，非 Ct 生成 |

主要提交：`45464154c`（红证）、`1f9187d98`（实现）。

## 复核（2026-12-25）

Checker（`checker-sh224`，D-60②）：**绿**——A1～A4 逐项满足，卡保持 open
（状态词归 REV）。复核对象 `45464154c`（红）+ `1f9187d98`（实现），在当前树
`0bb7e52e4` 独立重建 ct-ast 后复验：

- A1：format 产物为 `const struct Str _ct_fmtN_parts[]` + 一次
  `ct_str_format(parts)`（语句/表达式两发射点）；三类型统一 Str 视图（运行时无
  类型分支）；format 路径 `ct_str_alloc`/`ct_str_append*`/`realloc`/`.cstr()`/
  逐调用点 helper 均 0；与 `faefc6934` 基线同探针逐字节对拍一致（char*/String/Str、
  int/long/bool、3/32 段、空模板、转义等）。
- A2：D-48① 授权下 goldens 重 pin（sh130/multi,single、codegen/greeter,match_adt、
  38_error_try.c）；当前 `check-emit-goldens.sh` 4/4、`check-goldens-ast.sh`
  33/33；红证 `45464154c` 可复现。
- A3：`check-seed` 两轮逐字节 OK；`check-all` → **18 hard gates green**（AST
  1913 passed / 0 failed；SH-226 原有 3 项红已消）；`ct_str_append`/
  `ct_str_append_int` 仍保留；发射器已不再引用。
- A4：3/8/32 段模板实测 `malloc=1 realloc=0`（另测精确 8/16/32 段同）；运行时
  `ct_str_format` 在手写 `lib/core/String.h.ct`，非逐调用点生成。
- 非阻断事实：专用夹具 `test/ast/sh224_format_parts.sh` 未接 check-all（手工
  运行通过）；卡面红证段「3/8/32 段构建已通过」措辞与夹具执行顺序不符（核心
  A1 断言先 die）；实现提交当时 seed 的 `EmitWriters.c` 不含 `ct_str_format`，
  该 seed 在后续 `cce806360` 进入 HEAD（HEAD 上 check-seed 绿）；红提交
  `45464154c` 非实现提交的父提交（中间有 45aad65fb/770dc0f68）；发射器仍留
  `CT_SH224_DEBUG` 调试钩子（仅 stderr）。均不影响 A1～A4。

## 最终复核（checker-sh224，2026-12-27）—— 通过，verified

final HEAD `d7c27ea13`（code HEAD `1de36700d`；当前 HEAD 相对代码 HEAD 仅 6 个
docs/issues 文件）独立复验：A1～A4 仍成立，无硬缺口。

- 冻结 seed（128 .c + 130 .h）重建 ct-ast 零警告；`test/ast/sh224_format_parts.sh`
  → `OK (ct_str_format over Str views; 3/8/32 segments build)`；当前 `.format()`
  产物仍为 `const struct Str parts[]` + 一次 `ct_str_format`（语句/表达式两路径），
  三类型统一 Str 视图（char* 现经 SH-225 A3 的 `ct_Str_from_char_str` 映射，
  仍是零拷贝 Str 视图）；format 路径 `ct_str_alloc`/`ct_str_append*`/`realloc`/
  `.cstr()`/逐调用点 helper 均 0；与 `faefc6934` 基线同探针字节一致。
- A2：`check-emit-goldens.sh` 4/4、`check-goldens-ast.sh` 33/33、codegen
  goldens（greeter/match_adt/functor）PASS。
- A3：`check-seed` 两轮逐字节 OK；代码 HEAD `1de36700d` 的 in-repo check-all
  记录为 `OK (19 hard gates green)`（gate 8 1916 passed，SH-223-sh165 最终复核/
  check-ledger）；本轮定向门禁 `lang32_t` 23 checks、`lang35_print` 20 checks、
  `p39_r5` OK、g1/libc/charstr/adt-signals OK；`ct_str_append`/
  `ct_str_append_int` 仍保留。
- A4：精确 8/16/32 段模板实测 `malloc=1 realloc=0`；`ct_str_format` 仍在手写
  `lib/core/String.h.ct:658-682`，单 malloc、无 realloc、无类型分支。
- 窗口/D-64：本卡窗口栏“最早 02-04”为原排期注记；实现已于 12-22 落地，
  D-64（`docs/planning/task-dispatch-2026-12-13.md:61` ⑧）明确
  SH-224/225/199/200 账面收口（翻 verified）随批清，故本次账面收口获授权。
- 2026-12-25 复核所列非阻断事实（专用夹具未接 check-all、红证措辞、seed 时间线、
  红提交非父提交、`CT_SH224_DEBUG` 调试钩子）本轮回读仍属实，均不影响 A1～A4；
  D-61 不适用。本轮仅改本卡状态与本节，未改源码或其他卡。
