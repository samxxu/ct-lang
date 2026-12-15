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
