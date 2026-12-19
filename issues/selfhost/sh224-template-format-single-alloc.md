# SH-224 · 模板 `.format()` 专用 C 运行时函数（骨架串 + varargs，调用点零生成代码）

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

## 目标形态（2026-12-19 USER 三次裁定定稿：`ct_charstr_format(char *parts[])`）

发射器把 `.format()` 拆成**片段数组**，全部统一为 `char *`；手写 C 运行时函数只做**拼接**：

```c
/* 手写 C，进 lib/core，全库唯一实现：NULL 哨兵结尾 */
struct String ct_charstr_format(char *parts[]);

/* 调用点产物：片段数组 + 标量转串用固定栈缓冲 helper（均为手写 C，零生成函数逻辑） */
char _ct_b1[24];
char *parts[] = { "hi ", (who), ", n=", ct_charstr_int(_ct_b1, n), ".", 0 };
struct String s = ct_charstr_format(parts);
```

- `ct_charstr_format`：一趟 strlen 求和 sizing → 单 malloc → 一趟 memcpy，0 realloc——**就做拼接这一件事**
- 标量占位（int/long/bool）→ 固定栈缓冲 helper（`ct_charstr_int(buf, v)` 等手写 C，返回 buf 指针；重入安全，无堆分配）
- `Str`/`String` 占位 → `.cstr()` 视图（`ct_Str_cstr`，NUL 拷贝一次；长度感知路径留待后续，先求 ABI 极简）
- **安全不变**：片段就是数据，无任何 `%`/标记解析（SH-165 根因消除态保持）；占位类型白名单检查保留在 Ct 编译期
- 演进记录：struct 双数组形态 → 骨架串+varargs → **USER 终裁 `char *parts[]` 片段数组**（最简 ABI）

## 验收

| # | 判据 |
| --- | --- |
| A1 | 探针产物 `.format()` 路径 = `char *parts[]` 片段数组 + **一次 `ct_charstr_format` 调用**；无内联 `ct_str_alloc`/`ct_str_append` 链、0 处 `realloc(`、无逐调用点生成的 helper 函数；输出与现实现逐字节一致 |
| A2 | golden 重 pin 按 [D-48](../../docs/decisions/D-48.md)① 默认授权（发射器改动 + 验证通过即 pin，不停等） |
| A3 | seed 两轮逐字节 + check-all 绿；`ct_str_append`/`ct_str_append_int` 运行时函数保留（其他调用方仍用） |
| A4 | 段数压力夹具（如 8/16/32 段模板）编译产物 malloc 计数 = 1（计数探针或源码审查记录）；`ct_str_format` 位于手写 C（`lib/core`），非 Ct 生成 |

## 约束

- 依赖：SH-165 的 `Str.printf`/`String.printf` 删除收口后动工（同一发射区域，避免冲突）
- 发射器改动带 golden 变更——T-7 红证/重 pin 纪律不变（[D-47](../../docs/decisions/D-47.md) 质量墙）
- 不做倍增扩容等运行时改造（那是 `ct_str_append` 通用语义，非本卡范围；若需另行立卡）
