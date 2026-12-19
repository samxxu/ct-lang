# SH-224 · 模板 `.format()` 专用 C 运行时函数（调用点零生成代码，单 malloc）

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

## 目标形态（2026-12-19 USER 裁定修订：专用 C 运行时函数，调用点零生成代码）

格式化逻辑**不下沉到调用点生成**，收敛为一个**手写 C 运行时入口**（进 `lib/core`，与 `ct_str_append` 同层），发射器只发**数据**（段表 + tagged 实参数组 + 一次调用）：

```c
/* 手写 C，固定实现，全库唯一：两趟 = sizing → 单 malloc → memcpy 填充 */
struct String ct_str_format(const struct ct_fmt_seg *segs, int nsegs,
                            const struct ct_fmt_arg *args, int nargs);

/* 段表：字面段，长度编译期常量 */
struct ct_fmt_seg { const char *p; int len; };
/* tagged 实参：kind ∈ {INT, LONG, BOOL, CSTR, STR, STRING}；无 % 解析 */
struct ct_fmt_arg { int kind;
                    union { long i; int b; const char *cs;
                            struct Str s; struct String str; } u; };
```

调用点产物（**零生成 helper 函数，零内联 builder 链**）：

```c
static const struct ct_fmt_seg _ct_segs5[] = {
    {"hi ", 3}, {", n=", 4}, {".", 1}
};
struct ct_fmt_arg _ct_args5[2] = {
    {CT_FMT_CSTR, {.cs = (who)}}, {CT_FMT_INT, {.i = (n)}}
};
struct String s = ct_str_format(_ct_segs5, 3, _ct_args5, 2);
```

- `ct_str_format` 内部：一趟 sizing（字面段直加常量；`char *` 用 `strlen`；`Str`/`String` 读 `len` O(1)；`int`/`long` digits 计数）→ **单 malloc** → 一趟 memcpy 填充，0 realloc
- 热点全部集中在手写函数里：C 编译器可充分优化（inline、向量化 memcpy），一处实现全库受益、可整体审计——避免逐调用点生成代码的体积与审查负担
- **安全不变**：tagged 实参显式带类型，全程无格式解释器（SH-165 根因消除态保持）；占位类型白名单检查保留在 Ct 编译期
- **语义不变**：占位按源码顺序各求值一次（§4.82）——arg 数组求值顺序与现语义一致

## 验收

| # | 判据 |
| --- | --- |
| A1 | 探针产物 `.format()` 路径 = 段表 + arg 数组 + **一次 `ct_str_format` 调用**；无内联 `ct_str_alloc`/`ct_str_append` 链、0 处 `realloc(`、无逐调用点生成的 helper 函数；输出与现实现逐字节一致 |
| A2 | golden 重 pin 按 [D-48](../../docs/decisions/D-48.md)① 默认授权（发射器改动 + 验证通过即 pin，不停等） |
| A3 | seed 两轮逐字节 + check-all 绿；`ct_str_append`/`ct_str_append_int` 运行时函数保留（其他调用方仍用） |
| A4 | 段数压力夹具（如 8/16/32 段模板）编译产物 malloc 计数 = 1（计数探针或源码审查记录）；`ct_str_format` 位于手写 C（`lib/core`），非 Ct 生成 |

## 约束

- 依赖：SH-165 的 `Str.printf`/`String.printf` 删除收口后动工（同一发射区域，避免冲突）
- 发射器改动带 golden 变更——T-7 红证/重 pin 纪律不变（[D-47](../../docs/decisions/D-47.md) 质量墙）
- 不做倍增扩容等运行时改造（那是 `ct_str_append` 通用语义，非本卡范围；若需另行立卡）
