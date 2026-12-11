# SH-168 · `parse_pat_arg` 堆越界写

| 项 | 值 |
| --- | --- |
| 模块 | grammar / parser |
| 严重度 | **P1** |
| 状态 | **open** |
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
