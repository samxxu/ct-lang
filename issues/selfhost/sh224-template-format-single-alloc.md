# SH-224 · 模板 `.format()` 单次分配发射（sizing pass + 单 malloc + 纯 memcpy）

| 项 | 值 |
| --- | --- |
| 模块 | selfhost/ct-ast 发射器（模板字面量路径，§4.82） |
| 类型 | 性能优化（生成 C 质量环） |
| 严重度 | **Low**（正确性无涉；收益可测量） |
| 状态 | open |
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

## 目标形态

字面段长度**编译期全知**（`sizeof-1`），变量段可 sizing——发射器改为产出单次分配形态：

```c
size_t need = <Σ 字面段常量> + ct_str_len(who) + <int 位数> + <N 段 NUL 预算>;
struct String s = ct_str_alloc_sized(need);
/* N 次 memcpy，0 次 realloc */
```

- 单 malloc + 纯 memcpy，0 realloc；比手写 `snprintf` 更快（无运行时格式解释器、无缓冲截断）
- **安全不变**：仍无任何运行时格式解析（SH-165 根因消除态保持）；`ct_str_append_int` 内部单标量 `snprintf` 可保留或换 digits 计数，不引入解释器

## 验收

| # | 判据 |
| --- | --- |
| A1 | 探针产物 `.format()` 路径 0 处 `ct_str_append(`/`realloc(` 调用（sizing + memcpy 形态），输出与现实现逐字节一致 |
| A2 | golden 重 pin 按 [D-48](../../docs/decisions/D-48.md)① 默认授权（发射器改动 + 验证通过即 pin，不停等） |
| A3 | seed 两轮逐字节 + check-all 绿；`ct_str_append`/`ct_str_append_int` 运行时函数保留（其他调用方仍用） |
| A4 | 段数压力夹具（如 8/16/32 段模板）编译产物拼接路径 malloc 计数 = 1（可用计数探针或源码审查记录） |

## 约束

- 依赖：SH-165 的 `Str.printf`/`String.printf` 删除收口后动工（同一发射区域，避免冲突）
- 发射器改动带 golden 变更——T-7 红证/重 pin 纪律不变（[D-47](../../docs/decisions/D-47.md) 质量墙）
- 不做倍增扩容等运行时改造（那是 `ct_str_append` 通用语义，非本卡范围；若需另行立卡）
