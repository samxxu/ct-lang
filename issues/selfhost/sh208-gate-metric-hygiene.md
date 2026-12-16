# SH-208 · 度量与门禁口径卫生包（dogfood_metrics / global-owners / SH-194 剥离器）

| 项 | 值 |
| --- | --- |
| 模块 | tools（`dogfood_metrics.py`、`test/check-global-owners.sh`、SH-194 剥离器） |
| 严重度 | P2（度量工具失真 + 门禁盲区；`tools/` 线，不占 OO 单写者） |
| 状态 | **open** |
| 窗口 | **12-17～12-19（提前，USER 2026-12-16 批准；原 01-22～01-24 作废）**（与 SH-177/SH-194 同 `tools/` 线窗） |
| 锚点 | `68c345c71`，2026-12-14 |
| 来源 | 2026-12-14 狗粮化评审 DG-05/DG-06（[评审报告](../../docs/reviews/2026-12-14-selfhost-dogfooding-review.md) §C/§E） |

## 内容

1. **`tools/dogfood_metrics.py`**（DG-06）：`count_text()` 先剥离 C 注释与字符串/字符字面量再匹配；实测虚报 `errdefer` 43→**1**（43×）、`Vec<` 118→**35**（3.4×）、`match(` 43→**29**（1.5×）；刷新 `tools/dogfood_baseline.json`；
2. **`test/check-global-owners.sh`**（DG-05）：正则 `^static [^;]*\bg_` 盲区 15 个真实可变全局（`pub g_pkg`、`pub g_body_hook`、6 个 `mem2_*` 非 `g_` 前缀文件级 static、6 个函数内 static 缓冲/计数器）——加宽为覆盖 `pub` 全局、非 `g_` 文件级可变 static、函数内 static；`mem2_*` 归 session struct、`sassert_n` 挂 Emitter 重置属源码改动，**不在本卡**（源码线另行）；
3. **SH-194 剥离器**：Mode 3 计数器（剥注释/字符串 + `\b<sym>\s*\(`）供 [SH-194](sh194-libc-ratchet-gate.md) 门禁与 dogfood_metrics 共用。

## 验收

- 负例：注释里写 `strcmp(x,y)` 不计数；`pub g_x` 被 global-owners 点名；
- `dogfood_metrics.py --print` 与 Mode 3 手工计数一致；
- SH-194 基线以剥离器输出重测 pin。

## 证据

评审报告 §C（三口径对照表）、§E（15 盲区逐行清单）。

## 处置（DEV，2026-12-16）—— 第 1 项完成，第 2/3 项状态

**红证** `f9d8c4f07`（baseline `067a9fe97`）：`test/gates/sh208_metrics_hygiene.sh`
一条 FAIL——`count_text` 把注释/字面量里的 `errdefer`、`Vec<`、`match(` 全算进去
（实测 `4 2 2`，应为 `1 0 0`）。

**修复（DG-06，第 1 项）**：`tools/dogfood_metrics.py` 新增
`strip_comments_and_literals()`——行注释 / 块注释 / 字符串 / 字符字面量置空、
换行保留（行锚定模式仍有效）、原字符位补空格（两侧 token 不粘连），
`count_text()` 改为在剥离后的正文上匹配。

**效果**（全仓合计，剥离后）：

| 指标 | 剥离前 | 剥离后 |
| --- | --- | --- |
| `errdefer` | 43 | **1** |
| `match(` | 43 | **29** |
| `Vec<` | 118 | 见 `--print`（符号域 19 → 0） |

`tools/dogfood_baseline.json` 已按剥离后输出重钉
（`--write-baseline`，16 domains）。

**绿证**：

```console
$ bash test/gates/sh208_metrics_hygiene.sh; echo rc=$?
ok   count_text strips comments and literals (errdefer=1 vec=0 match=0)
ok   global-owners pattern covers pub g_*
ok   dogfood_metrics.py --print runs
ok   dogfood baseline matches the stripped counts
sh208_metrics_hygiene: OK
rc=0
$ python3 tools/dogfood_metrics.py --check
dogfood_metrics: OK (16 domains, C-style down-only / L2 up-only ...)
```

**第 2 项（`test/check-global-owners.sh` 加宽）—— 已完成的第二次处置（2026-12-16）**：
红证 `27e7a5af8`。检测器从 `^static [^;]*\bg_` 加宽为四条臂：

| 形态 | 例 |
| --- | --- |
| `pub` 全局数据 | `pub int g_pkg`、`pub struct Pkg g_pkg` |
| 非 `g_` 前缀的文件级 static | `static int mem2_args` 等 6 个 `mem2_*` |
| 函数内 static | `static int cwd_state`、`static char buf[256]` |
| 函数指针全局 | `pub int (*g_body_hook)(...)`（多行声明，专用臂） |

并排除三类误报：**只读 `static const` 表**（`g_diag_codes`、`g_layer_files` 等 10 个
原有行因此**移出**表——它们不是可变状态）、**裸类型声明**（`pub struct X;`）、
**函数/原型**（`()` 出现在终止符前）。排序改用 `LC_ALL=C`（`g_body_hook` 的 `_`
在不同 locale 下位次不同，曾造成假 red）。

owner 表 `docs/design/oo-global-owners.tsv` 由 148 → **154** 行（+16 可变、−10 只读）。

```console
$ bash test/check-global-owners.sh
global owners: OK (154 unique globals, wide set)
$ bash test/gates/sh208_global_owners_wide.sh; echo rc=$?
ok   wide set includes pub global g_pkg
ok   wide set includes non-g_ static mem2_args … mem2_ccap（6 条）
ok   --list prints the detected set
ok   an injected pub global is detected
ok   owner table matches the wide set (global owners: OK (154 unique globals, wide set))
sh208_global_owners_wide: OK
rc=0
```

**第 3 项（SH-194 剥离器共享）**：`strip_comments_and_literals()` 已是模块级
函数，SH-194 可直接 `import dogfood_metrics` 复用；SH-194 门禁本体按
12-17～19 窗推进（D-8）。
