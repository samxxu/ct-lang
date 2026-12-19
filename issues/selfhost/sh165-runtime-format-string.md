# SH-165 · `Str.printf`/`String.printf` 运行时格式串

| 项 | 值 |
| --- | --- |
| 模块 | lib/core / C boundary |
| 严重度 | **High** |
| 状态 | **verified** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 窗口 | **12-25～01-02**（M1 四卡顺延——急件包 12-16～24 插头部；2026-12-16 USER 前移预案执行确认） |
| 来源 | [边界审计](../../docs/reviews/2026-12-11-antigravity-boundary-audit-evaluation.md) B-2 |

## 现象

```ct
Str user = Str::from_char_str(argv[1]);
user.printf();
```

`printf` 把 `self` 的运行时字节作为 `vfprintf` 格式串：

- `%p` 泄露栈/内存；
- `%n` 可写/崩溃；
- 编译期无字面量要求。

## 修复

- `.printf(...)` 只接受编译期字符串字面量；
- 或拆成 `printf_literal` / 显式 `printf_raw`（需审计）；
- 格式符与参数类型/arity 检查；
- `ct_str_emit` 的 VLA/vfprintf 路径加边界。

## 验收

- `Str`/`String` 的 `printf` 成员已删除，不再有运行时格式串入口；`char *` 作为 `CharStr` 按规范 §4.78 直接映射 C `printf`（含运行时格式串，C 互操作语义）；
- 字面量格式串正例；
- `%p`/`%n` 负例；
- 不改变 `.print()`/`.println()` 数据语义。

## 处置（DEV，2026-12-17）

**已修，两层都落地**。裁定见 battle `sh165-printf-format`（采 A + 两层防护）。

| 层 | 提交 | 内容 |
| --- | --- | --- |
| 库层 | `081acbf0a` | `Str::printf` / `String::printf` 把接收者当数据 `fwrite`，尾部不再转发 `vfprintf` |
| 编译期 | `5e3022ba3` | 运行时接收者 → **硬错** |

**漏洞可复现（修复前）**：

```ct
Str s = Str::from_char_str("SECRET=%p%p%p");
s.printf();
```

```console
SECRET=0x400000000x99abb9d00x102960a11     <- 三个地址泄露
```

**修复后**：

| 用例 | 结果 |
| --- | --- |
| 运行时接收者 | **编译期硬错** `'.printf' needs a compile-time string literal receiver` |
| `"n=%d\n".printf(3)` | `n=3`，正常 |
| 运行时串强行绕过编译器（库层） | 字面输出，**零地址泄露** + stderr 说明 |

**关键实现事实**：**字面量接收者根本不走 `Str::printf`**——编译器把它展开成 C 的
`printf("...", args)`。所以凡到达该方法的，必然来自运行时数据，库层可无条件加固。

**踩的坑**：`vararg_warn` 有 **3 个调用点**，只改第一个不生效；想在函数内统一处理不行
（返回 `void`）。三处各加守卫。

**验收**：`test/ast/p160_charstr.sh` 新增 2 条（SH-165、SH-166），**13 passed, 0 failed**；
红证：恢复旧实现 → 12/1，失败信息带三个泄露地址。

**未做**：与 SH-194（方法体 libc 直接调用棘轮）的边界未查——见 battle 未消解项。

**随附的计数更新**：本修改改变了带 `String`/`Str` 打印的程序的发射文本（`ct_str_emit`
→ `fwrite` + stderr 提示），因此 `test/probes/p85_corpus_sha.tsv` 中 27/95 行过期，
已在 `8f4a5f0c9` 重钉（与 SH-166 一起；diff 证明变化就是这两处修改）。

## 回归与修复（DEV，2026-12-17）——compile 模式的字面量 `.printf` 被误杀

SH-165 的编译期守卫假设「字面量接收者永远走 C printf，不会到变参方法」。
**这只在 build 模式成立**：build 有零 import 的 `CharStr`（`char *`）映射，字面量按
`char *` 候选走 C printf；**ct compile 单文件模式没有该映射**，字面量落到 `Str.printf`，
被守卫拒绝：

```console
$ ct compile x.ct -o out.c          # x.ct: "literal=%d\n".printf(7);
error: '.printf' needs a compile-time string literal receiver ...
```

而且 `Str.printf` 已改为数据-only，**无参数的字面量调用**（`"100%%\n".printf()`）
虽然不报错，却输出 `100%%` 加 `<suppressed...>`——也不对。

**修**（`Expr.h.ct` `pf_member_call`）：字面量接收者 + `printf` + **没有 `char *` 映射**时，
直接把调用转成 C `printf`（与 build 的 CharStr 映射同一结果，规范 §4.78）。

```console
$ ct compile x.ct -o out.c    # now: printf("literal=%d\n", 7);
$ ./out                       # literal=7
$ # "100%%\n".printf()        # now: printf("100%%\n"); -> 100%
```

**影响测试**（同一改动引起，见 SH-223 记录）：lang30/lang33 已按新语义更新断言；
lang35 的 S2/S3/J8 仍按「运行时接收者格式化」写，待按新语义改写。

## REV 复核签收（2026-12-19）

- USER 2026-12-19 明确范围：`char *` 是作为 `CharStr` 类型使用，`.printf` 自动映射为
  C `printf("p", param1, param2...)` 是预期行为；`SH-165` 的编译期字面量约束只针对
  `Str` / `String`。
- 独立复跑 `ct-ast v1.8.1`：`test/ast/p160_charstr.sh` 13/13、`test/ast/lang30_print.sh`、
  `test/ast/lang35_print.sh` 全部通过；运行时 `Str` 带变参时 compile 模式硬错，无变参时
  库层数据化防护生效；`char *` 运行时 `p.printf()` 按 C 互操作直映射 C `printf`，不再
  视为本卡缺口。
- 证据见 [docs/reviews/2026-12-19-sh155-165-166-rev.md](../../docs/reviews/2026-12-19-sh155-165-166-rev.md)。
- **2026-12-19 USER 最终决定**：既然 Ct 已有 template 语法，删除 `Str.printf`���`String.printf` 两个运行时成员；保留 `CharStr`/`char *` 的完整 C `printf` 映射与字面量 `.printf` 降级。实现已落：`lib/core/Str.h.ct`、`lib/core/String.h.ct` 删除成员；`p160_charstr.sh` 改为断言 `Str` 无 `printf` 成员并回归 `CharStr` 运行时 C `printf`；`lang30`/`lang33`/`lang35`、`p85`、goldens、seed 与规范 §4.78 同步。`check-all` 16 门绿。
