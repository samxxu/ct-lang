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

## 目标形态（2026-12-19 USER 裁定三次修订定稿：骨架串 + varargs，调用点零生成代码）

格式化逻辑**不下沉到调用点生成**，收敛为**手写 C 运行时入口**（进 `lib/core`，与 `ct_str_append` 同层）。发射器只发**一个编译期常量骨架串 + 原样实参**：

```c
/* 手写 C，固定实现，全库唯一：sizing → 单 malloc → memcpy 填充 */
struct String ct_str_format(const char *skel, ...);

/* 调用点产物——printf 级人机工学，零 struct、零生成 helper */
struct String s = ct_str_format("hi \xC5, n=\xC1.", who, n);
```

- **标记字节内嵌类型**：`\xC1`=int、`\xC2`=long、`\xC3`=bool、`\xC4`=char *、`\xC5`=Str、`\xC6`=String；按出现顺序消费 varargs（与 §4.82 占位按源码顺序求值一次的语义一致）。varargs 消费必须逐实参知道类型——类型编译期已知，直接编进标记字节，调用点无需任何附加数据结构
- `Str`/`String` 实参传指针（`va_arg` 取指针，ABI 干净）；字面文本中的 `\xC0`-`\xCF` 字节编译期成对转义（遍历器还原为字面），罕见路径
- `ct_str_format` 内部：一趟 sizing（字面段 strlen 直加、标记字节跳过、按 tag 分型：CSTR 用 strlen / STR·STRING 读 len O(1) / 整数 digits 计数）→ **单 malloc** → 一趟 memcpy 填充，0 realloc
- **安全不变**：全程无 `%` 解析、无格式解释器（SH-165 根因消除态保持）；占位类型白名单检查保留在 Ct 编译期
- 演进记录：struct 段表+arg 数组双数组形态（初稿）→ USER 裁定过度设计，定稿为骨架串 + varargs

## 验收

| # | 判据 |
| --- | --- |
| A1 | 探针产物 `.format()` 路径 = 一个常量骨架串 + 原样实参的**一次 `ct_str_format` 调用**；无内联 `ct_str_alloc`/`ct_str_append` 链、0 处 `realloc(`、无逐调用点生成的 helper 函数；输出与现实现逐字节一致 |
| A2 | golden 重 pin 按 [D-48](../../docs/decisions/D-48.md)① 默认授权（发射器改动 + 验证通过即 pin，不停等） |
| A3 | seed 两轮逐字节 + check-all 绿；`ct_str_append`/`ct_str_append_int` 运行时函数保留（其他调用方仍用） |
| A4 | 段数压力夹具（如 8/16/32 段模板）编译产物 malloc 计数 = 1（计数探针或源码审查记录）；`ct_str_format` 位于手写 C（`lib/core`），非 Ct 生成 |

## 约束

- 依赖：SH-165 的 `Str.printf`/`String.printf` 删除收口后动工（同一发射区域，避免冲突）
- 发射器改动带 golden 变更——T-7 红证/重 pin 纪律不变（[D-47](../../docs/decisions/D-47.md) 质量墙）
- 不做倍增扩容等运行时改造（那是 `ct_str_append` 通用语义，非本卡范围；若需另行立卡）
