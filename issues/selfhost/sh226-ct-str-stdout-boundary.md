# SH-226 · `ct_str_stdout()` 在 strict C boundary 下被拒（`undeclared function`），lang32/lang35 三个夹具长期红

| 项 | 值 |
| --- | --- |
| 模块 | lib/core shim 边界 / 发射器 strict-C-boundary 校验 |
| 严重度 | **P2**（不影响发布产物；夹具长期红掩盖真实回归） |
| 状态 | verified |
| 窗口 | 源码线批间空隙随批清 |
| 来源 | 2026-12-22 做 SH-224 时对照基线发现 |

## 现象

任何走 `s.println_to(ct_str_stdout())` 形态的 Ct 程序，在 `ct build` 时报：

```
error: a strict C boundary forbids a call to undeclared function 'ct_str_stdout';
declare it in <base>.shim.h or map it in .m.ct
```

最小复现（`/tmp/pt.ct`）：

```ct
int main(void) {
    int n = 1;
    String s = ("x {n}").format();
    s.println_to(ct_str_stdout());
    s.release();
    return 0;
}
```

```
$ CT_CORE_DIR=$PWD/lib/core <ct> build /tmp/pt.ct -o /tmp/pt.bin
/tmp/pt.ct:4:1: error: a strict C boundary forbids a call to undeclared function 'ct_str_stdout'; ...
```

## 影响

- `test/ast/lang32_r2.sh` → `F1 paren_t` 用例红
- `test/ast/lang32_t.sh` → `ct build format` 用例红
- `test/ast/lang35_print.sh` → 部分用例红

## 基线确认（非 SH-224 引入）

在 v1.9.0 发布编译器（`CTC_VERSION "1.9.0"`，不改任何源码）上跑同一探针，报**同一个错**：

```
$ CT_CORE_DIR=$PWD/lib/core ./.temp/m2/v190/ct build /tmp/pt.ct -o /tmp/pt2.bin
/tmp/pt.ct:4:1: error: a strict C boundary forbids a call to undeclared function 'ct_str_stdout'; ...
```

`git stash` 掉全部 SH-224 改动后跑 `selfhost/check-all.sh`：AST 段 `1908 passed, 1 failed`，失败项即 `lang32/r2`。

## 待查方向（未定，需 REG/ARCH 判定）

1. `ct_str_stdout` 是否存在于 `lib/core` 的 shim prologue？若存在，`println_to` 路径为何没把它带进来；
2. strict C boundary 的白名单（`<base>.shim.h` 声明 / `.m.ct` 映射）是否需要显式登记 `ct_str_stdout`；
3. 是否有调用路径（如 `println_to` 直写流）绕过了 `Str`/`String` 单元的 include 链。

## 验收

| # | 判据 |
| --- | --- |
| A1 | 上面的最小复现 `ct build` 退出码 0，产物运行输出 `x 1` |
| A2 | `test/ast/lang32_r2.sh` / `lang32_t.sh` / `lang35_print.sh` 在**基线编译器**上由红转绿（不是靠放宽断言） |
| A3 | shim 边界修复带负例：构造一个仍引用未声明函数的探针，确认 boundary 检查仍会红（防止修复变成"关掉检查"） |

## 备注

SH-224 在 2026-12-22 改造 `.format()` 发射形态时，把 `lang32_t` / `lang35` 里断言旧 `ct_str_alloc` + `ct_str_append` 形态的那几条更新为断言 `ct_str_format`；本卡只跟踪 `ct_str_stdout` 这一条独立缺陷，与发射形态变更无因果关系。

## 红证（DEV，2026-12-24）

契约依据：`docs/language-spec.md` §4.82 明文「标准流句柄 `ct_str_stdout()` /
`ct_str_stderr()`（返回 `void *`），strict 下无需 include」——因此「待查方向（未定）」
由规范直接裁决：实现未把这两个句柄列进 strict 调用的内置 IO 例外，是缺陷不是设计分歧。

新增 `test/ast/sh226_stdout_handles.sh`（strict 默认下 `println_to(ct_str_stdout())` /
`print_to(ct_str_stderr())` 须编译运行；未声明 C 函数仍须被拒的负例）。

`baseline: ef977d3a6`：

```console
$ sh test/ast/sh226_stdout_handles.sh .temp/sh229/ct-new
FAIL sh226: the strict boundary refused the standard-stream handles: probe.ct:4:1:
  error: a strict C boundary forbids a call to undeclared function 'ct_str_stdout'; ...
ok   an undeclared C function is still refused
sh226_stdout_handles: 1 passed, 1 failed
exit=1
```

## 处置（DEV，2026-12-24）

`fixed` 主张：规范 §4.82 已定契约（`ct_str_stdout()` / `ct_str_stderr()` strict 下可用、
无需 include），缺陷在实现：`PsUtilNs::pp_builtin_io` 的 strict 直调例外名单缺这两个句柄。
修复 = 把 `"ct_str_stdout"`、`"ct_str_stderr"` 加入该名单（19→21 项），不放宽任何其他边界：
未声明 C 函数（负例 `ct_fake_stream()`）仍被拒，`#include`/`#ct-raw`/裸原型等 strict 规则不动。

改动（实现提交：本提交）：

- `selfhost/ct-ast/grammar/ParseSupport.h.ct`：`pp_builtin_io` 名单 19→21 + 注释引 §4.82/SH-226。
- `bootstrap/ct-ast/ParseSupport.c` + `bootstrap/MANIFEST.sha256`：`gen-seed.sh` 重签。
- `selfhost/check-ast.sh`：gate 8 硬链 `test/ast/sh226_stdout_handles.sh`（正例 + 负例）。

验收：

```console
$ sh test/ast/sh226_stdout_handles.sh .temp/sh229/ct-new2
ok   ct_str_stdout()/ct_str_stderr() compile and run under the strict boundary
ok   an undeclared C function is still refused
sh226_stdout_handles: 2 passed, 0 failed
```

- A1（最小复现 `ct build` rc=0、输出 `x 1`）：满足（正例夹具即最小复现的扩展，strict 默认下编译运行）。
- A2（lang32_r2 / lang32_t 严格默认下红→绿）：满足（Checker 独立起严格默认环境复跑：
  lang32_r2 `OK (20 checks)`、lang32_t `OK (23 checks)`，基线编译器同两夹具红）。
  `lang35_print` 脚本第 22 行自带 `export CT_C_BOUNDARY=allow`，基线本来即绿——不由它
  证明收敛；strict 默认下 `ct_str_stdout()/ct_str_stderr()` 的红→绿由
  `sh226_stdout_handles.sh` 夹具证明。修复区间未改任何既有夹具/allow 表。
- A3（负例）：未声明函数仍拒（见上）；另 `check-ast` 既有 strict 负例不回归。
- 种子：`bash selfhost/check-seed.sh` → `check-seed: OK (128 .c + 130 .h, two rebuild rounds byte-identical, hand-edit negative red)`。
- 指标随批：`p88` 9 passed（emitted C 193165 → 193166，`docs/history/p88_metrics.md` 已校准）；
  `lang73_census` 刷新（ParseSupport.h.ct 2449 → 2452 行）；`g0/g1/g6/g8`、check-docs、
  dogfood_metrics 全 OK；`bash selfhost/check-all.sh` 结果见下条。
- Checker（`checker-sh226`，D-60②）：**绿**（A1/A3 满足、A2 实质满足；独立重跑
  check-seed / g0/g1/g6/g8 / check-docs / p88 / census 全绿；负例 `ct_fake_stream()` 仍拒）。
- `bash selfhost/check-all.sh` 首跑：gate 8 报 `FAIL SH-226 strict stream handles`——负例在
  harness 的 temp-allow 包装下没有走 strict（正例 ok）；夹具已 `export CT_C_BOUNDARY=strict`
  钉死（属夹具环境问题，非实现问题）。
- 重跑：`check-all: OK (16 hard gates green)`；gate 8 `ok SH-226 standard-stream handles under the strict C boundary`。

## 最终复核（Checker，2026-12-27）

复核对象：main `352a4e39b`（SH-226 修复 `c5ddfec2d`，红证 `f056a847a`）。

- A1：满足。从冻结 seed 构建 ct 后，最小复现 `ct build` rc=0，运行输出 `x 1`。
- A2：满足（实质）。strict 默认下 `lang32_r2.sh` → `OK (20 checks)`、`lang32_t.sh` → `OK (23 checks)`；
  基线编译器（`f056a847a`）同两夹具红（`F1 paren_t` / strict 拒 `ct_str_stdout`）。
  `lang35_print` 仍因脚本 `export CT_C_BOUNDARY=allow` 基线即绿，不属本卡证明路径；未改既有夹具/断言。
- A3：满足。`sh226_stdout_handles.sh` → 2 passed/0 failed；`ct_fake_stream()` 仍被拒；
  `#include` / `#ct-raw` / `extern` / 裸原型 strict 探针均 rc=1。
- 门禁：`check-seed` 两轮逐字节 OK；g0/g1/g6/g8、check-docs、p88（9 passed）、lang73 census 均绿。
- CI：main `1b2db3cd4` 的 ci run `52042930985` 三平台 success（含 `c5ddfec2d`），日志有
  `ok SH-226 standard-stream handles under the strict C boundary` 与 `check-all: OK (19 hard gates green)`；
  其后 `a38eeb719` / `352a4e39b` 仅 `.md` 变更，按 paths-ignore 不触发 CI。
- 无硬缺口；状态置 `verified`。
