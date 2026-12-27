---
id: SH-223
title: "SH-165 的回归与测试后果：compile 模式字面量 .printf、3 个语言测试、p88 计数"
status: verified
area: selfhost
severity: P1
opened: 2026-12-17
confirmed-by: DEV（check-all 于 89be9e7a6 之后）
---

# SH-223 · SH-165 的回归与后果

| 项 | 值 |
| --- | --- |
| 模块 | selfhost / grammar / tests |
| 严重度 | **P1**（`ct compile` 的字面量 `.printf` 被误拒；多个 check-all 门禁变红） |
| 状态 | **verified** |
| 锚点 | `bf04f2901`（修复提交） |
| 来源 | SH-165 的编译期守卫 + check-all 复验 |

## 现象与根因

SH-165 在 `Expr::vararg_warn` 的三个调用点加了守卫：运行时接收者调用 `.printf(...)`
→ 编译期硬错。守卫的假设是「字面量接收者永远走 C printf，不会到变参方法」。

**该假设只在 build 模式成立**（build 有零 import 的 `CharStr`/`char *` 映射）。
**`ct compile` 单文件模式没有该映射**，字面量落到 `Str.printf`：

```console
$ ct compile x.ct -o out.c          # x.ct: "literal=%d\n".printf(7);
error: '.printf' needs a compile-time string literal receiver ...
```

而且 `Str.printf` 在 SH-165 已改为**数据-only**，无参数的字面量调用
`"100%%\n".printf()` 虽然不报错，却输出 `100%%` 加 `<suppressed...>`。

## 后果（check-all 变红）

| 门禁 | 现象 | 原因 |
| --- | --- | --- |
| `lang30/str-print` | 断言 `ct_Str_printf` body 含 `ct_str_emit` | SH-165 改为数据-only |
| `lang33/charstr` | 断言 `Str.h.ct` 走 `ct_str_emit` | 同上 |
| `lang35/data + printf split` | S2/S3/J8 夹具用运行时接收者 + 实参 | 被 SH-165 守卫拒绝 |
| `p88/metrics` | Emitter.h.ct 行数、发射 C 数漂移 | 后续改动累积（非错误） |

## 已修（DEV，2026-12-17，`bf04f2901`）

- **compile 模式字面量 `.printf`**：`Expr.h.ct` 的 `pf_member_call` 加规则——字面量
  接收者 + `printf` + 无 `char *` 映射时转成 C `printf`（规范 §4.78 的格式通道）。
  验证 `printf("literal=%d\n", 7)` → 运行输出 `literal=7`；`"100%%\n".printf()` → `100%`。
- **lang30/lang33**：断言改为 SH-165 后的数据-only body（`fwrite` + suppressed 提示）。
- **lang35**：S2/S3 夹具改为字面量接收者；J8 的 32KB「是数据」旧断言改为
  「长字面量在两种长度都格式化（C printf 无阈值）」。

## 待办

- **`ct_str_emit` 的格式阈值现在是否还有用户路径**：疑似没有（只有
  `ct_str_emit_raw` 常量 `"%.*s"` 的调用）。如果确实没有，应在文档里写清或清理；
  这条属于设计，需 REQ 定。
- **lang35 J8 语义变更**需 REV 复核（旧 32768 数据断言已删除）。
- 其余测试是否还有依赖「运行时接收者格式化」的未跑到的（本次是 check-all 报的 3 个）。

## 验收

1. `ct compile` + 字面量 `.printf` 编译通过并正确格式化；
2. `bash test/ast/lang30_print.sh <ct>`、`lang33_charstr.sh`、`lang35_print.sh`、
   `p88_metrics.sh` 全绿（已测得 3 语言测试 + p88 9/9）；
3. check-all 全绿（待重跑）。

## 复验与追加（DEV，2026-12-17）

`check-all` 在 `b08d7cbbd` 后 **OK（15 hard gates green）**。本轮后续修掉的：
- 兜底误报（解析错误 → `has_error`；警告 → `nwarn()`）；
- type-cap 棘轮（helper 移到 `PuFail` 直接读 diag）；
- libc 棘轮（`strcmp` → 字符判定，strcmp 回到 1447）；
- static / emit / codegen goldens 重钉；p88 计数 192370；
- p86 harness 走 c-boundary wrapper（16 条基线恢复）、p85 语料清单重钉（27 行）。

## 复核（2026-12-25）

Checker（`checker-sh223s165`，D-60②）：**绿**——验收 1～3 逐项满足，卡保持 open
（状态词归 REV）。复核对象：修复 `bf04f2901` 与夹具/计数 `bc51a06e8` 等，当前树
`6fd47b183` 独立重建 ct-ast 复验：

- 验收 1：`ct compile` + `"literal=%d\n".printf(7)` / `"100%%\n".printf()` rc=0，
  生成 C 为 `printf(...)`（无 `ct_Str_printf`），cc 零警告，运行输出 `literal=7` /
  `100%`；`Expr.h.ct:4859-4876` 规则与 seed 一致。
- 验收 2：`lang30_print` / `lang33_charstr` / `lang35_print` / `p88_metrics` 全绿
  （p88 9/0；lang35 含 J8 32767/32768 两条）；旧 32768「数据」断言已删。
- 验收 3：本地 `check-all: OK (18 hard gates green)`（gate 8 1913 passed / 0 failed /
  6 skipped；goldens 33/33、4/4；check-seed 两轮逐字节；security 13 PASS）。
- 复核观察（非验收）：卡面「现象」的 `'.printf' needs a compile-time string literal
  receiver` 诊断已随 `879db0761` 删除 `Str/String.printf` 成员而变为
  `no method 'printf'`；`lang35_print.sh` 头注释仍写旧语义（断言已新）；
  `ct_str_emit` 阈值待办仍是设计项（`CT_STR_EMIT_STACK_CAP 32768` 仍在）；J8 语义变更
  的 REV 复核未代签。均不影响验收 1～3。

## 最终复核（checker-sh223s165，2026-12-27）—— 通过，verified

final HEAD `1de36700d` 独立复验：验收 1～3 仍成立，无硬缺口。

- 验收 1：冻结 seed 清单 258 项重建 ct-ast；`"literal=%d\n".printf(7)` /
  `"100%%\n".printf()` 经 `ct compile` rc=0，生成 C 为 `printf(...)`，
  `cc -Wall -Wextra -std=c99` 零警告，运行输出 `literal=7` / `100%`；规则仍在
  `selfhost/ct-ast/grammar/Expr.h.ct:4826-4848`，seed `bootstrap/ct-ast/Expr.c:5188`
  同规则。
- 验收 2：`lang30_print: OK`（10 ok）、`lang33_charstr: OK`（20 ok）、
  `lang35_print: OK (20 checks)`（J8 32767/32768 两条）、
  `p88_metrics: 9 passed, 0 failed`（emitted C 49119 → 199938）。
- 验收 3：本轮完整 `check-all: OK (19 hard gates green)`（gate 8 1916 passed /
  0 failed / 6 skipped；`check-goldens-ast: 33/33`、`check-emit-goldens: 4/4`；
  `check-seed` 两轮逐字节；security 13 PASS）；g1/g6/g8 与 `dogfood_metrics --check`
  均 OK。
- 观察（非验收，沿用 2026-12-25 记录）：守卫诊断文本已随 `879db0761` 变为
  `no method 'printf'`；`lang35_print.sh` 头注释仍写旧语义；`ct_str_emit` 阈值与
  J8 REV 仍为设计/REV 待办。D-61 不适用。
