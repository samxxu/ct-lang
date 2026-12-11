# SH-168 · `parse_pat_arg` 堆越界写

| 项 | 值 |
| --- | --- |
| 模块 | grammar / parser |
| 严重度 | **P1** |
| 状态 | **verified** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 来源 | [稳健性审计](../../docs/reviews/2026-12-11-antigravity-robustness-audit-evaluation.md) R-1 |

## 现象

`parse_pat_arg` 的 `>` 分支：

```c
n += snprintf(out + n, (size_t)(cap - n), ">");
```

`n >= cap` 时 `cap - n` 下溢为巨大 `size_t`，继续写。

PoC：

```ct
struct Box<T>{T v;};
impl<T> Box<A < < < ... > > > > { }
```

深度 157 时越界约 156 字节；depth ≤4 静默。

## 验收

- 越界输入被拒绝（`pattern is too long`）；
- Valgrind/ASan 无 invalid write；
- 合法 `Box<...>` 模式不误伤；
- 不改变 parser 语义。

## 处置（DEV，2026-12-11）

`fixed` 主张，红提交 `705d39a2a`（baseline `160549c22`），实现提交 `8e91e8fbb`。

- 根因：`parse_pat_arg` 的 `>` 分支没有长度检查。157 层嵌套 `<` 后 `n` 已到
  158（`MAX_TEXT` 160），第一个 `>` 用 `snprintf(out + n, (size_t)(cap - n), ">")`
  继续写；`n` 越过 `cap` 后 `cap - n` 下溢为巨大 `size_t`，越界写。
- 修复：新增文件内 `pat_arg_room(n, cap, need)`（`n >= 0 && n < cap &&
  need < cap - n`，`need` 含结尾 NUL），`<` / `>` / `*` / `>>` / 标识符 /
  括号 token / 整数字面量的每一处 `snprintf` 与 `tok_copy` 写入前统一检查；
  `>` 分支补上缺失守卫。拒绝文案仍是 `an impl pattern is too long`，
  `MAX_TEXT`、用户语法与 C ABI 不变。
- 不改变 parser 语义：深度上限仍由 `base + depth > 4` 决定；合法
  `Box<...>`（`207_depth4_boundary` 的 5 个 `Box`、203–206）仍 exit 0，
  6 个 `Box` 仍报 `3:32: impl pattern nesting exceeds 4 levels`。

红证：

```console
$ ct-old test/ast/errors/impl_pattern_deep157.ct -o out.c
test/ast/errors/impl_pattern_deep157.ct:4:327: error: impl pattern nesting exceeds 4 levels
exit=1
$ grep -F '4:329: error: an impl pattern is too long' out.err
（无命中：旧实现未按长度拒绝）

$ ASAN_OPTIONS=abort_on_error=1:detect_leaks=0 ct-asan-old impl_pattern_deep157.ct
==19233==ERROR: AddressSanitizer: heap-buffer-overflow ...
WRITE of size 1 ... 1 bytes after 160-byte region
    #6 ... ct_grammar_Parser_grammar_ParseOps_parse_pat_arg Parser.h.ct:5248
exit=134
```

绿证（修复后的 seed / stage 编译器）：

```console
$ ct test/ast/errors/impl_pattern_deep157.ct -o out.c
test/ast/errors/impl_pattern_deep157.ct:4:329: error: an impl pattern is too long
exit=1
$ ct test/ast/207_depth4_boundary/prog.ct -o out.c            # exit 0
$ ct test/ast/errors/nested_pattern_depth.ct -o out.c
test/ast/errors/nested_pattern_depth.ct:3:32: error: impl pattern nesting exceeds 4 levels
$ ASAN_OPTIONS=abort_on_error=1:detect_leaks=0 ct-asan impl_pattern_deep157.ct
（exit=1，无 AddressSanitizer / runtime error 报告）
```

版本 `CTC_VERSION 1.7.3`，seed 重钉；`check-seed` 两轮逐字节、
`check-all` 10 道硬门禁、goldens、pkg、security、`check-sanitizers` 见交付报告。
按派工指令未 push、未打 tag。
