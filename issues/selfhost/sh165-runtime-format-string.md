# SH-165 · `Str.printf`/`String.printf` 运行时格式串

| 项 | 值 |
| --- | --- |
| 模块 | lib/core / C boundary |
| 严重度 | **High** |
| 状态 | **open** |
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

- 运行时 `Str`/`String`/`char *` 作为格式串 → 编译错误；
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
