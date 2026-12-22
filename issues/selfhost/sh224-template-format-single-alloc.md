# SH-224 · 模板 `.format()` 专用 C 运行时函数（`Str` 视图片段数组，单 malloc 零解析）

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

## 目标形态（2026-12-19 USER 四次裁定终稿：`Str` 视图片段数组）

发射器把 `.format()` 拆为 **`Str` 视图片段数组**（`{ptr, len}`——字面段 len 编译期常量、`Str`/`String` 占位零拷贝直传），手写 C 运行时函数只做**拼接**：

```c
/* 手写 C，进 lib/core，全库唯一实现：len=-1 哨兵结尾（视图无 NUL 约定） */
struct String ct_str_format(const struct Str parts[]);

/* 调用点产物：字面段编译期常量视图 + 零拷贝 Str 参 + 标量栈缓冲 helper */
char _ct_b1[24];
const struct Str parts[] = {
    ct_str_lit("hi "), (who /* Str 视图直传 */),
    ct_str_lit(", n="), ct_str_int(_ct_b1, n),
    ct_str_lit("."), {0, -1}
};
struct String s = ct_str_format(parts);
```

- **三类字符串统一（2026-12-19 USER 裁定）**：模板格式化**只有一种实现**——三种字符串类型的占位在编译期降层统一为 `Str` 视图后再进入 `ct_str_format`：`CharStr`（`char *`）→ 隐式视图转换（运行时一次 `strlen` 构造 `{ptr, len}`，C 串本质成本仅此一处）；`String` → `as_str()` 借用（零拷贝，现成 API）；`Str` → 本体直传。运行时函数**无任何字符串类型分支**，标量占位（int/long/bool）走栈缓冲 helper 转 `Str` 视图，同样归一
- `ct_str_format` 内部：sizing（字面段 len 常量折叠 + `Str` 参读 len O(1) + `char *` 参 strlen——C 串本质成本 + 标量 digits）→ **单 malloc** → 一趟 memcpy，0 realloc
- **性能封顶**：剩余成本 = 问题下限（1 分配 + 1 趟 memcpy + 参数信息成本），无结构性瓶颈；实现时顺手做常量段表 `.rodata` 静态化
- **正确性红利**：视图承载内嵌 `\0` 保真（`char *` 形态会经 `.cstr()` 语义降级，此形态消除该步）
- **安全不变**：片段即数据，无任何 `%`/标记解析（SH-165 根因消除态保持）；占位类型白名单检查保留在 Ct 编译期；占位按源码顺序各求值一次（§4.82）
- 演进记录：struct 双数组 → 骨架串+varargs → `char *parts[]` → **`Str` 视图 `parts[]` 终稿**（USER 裁定：view 形式自带 len 免重算长度，性能更高且消 NUL 拷贝）

## 验收

| # | 判据 |
| --- | --- |
| A1 | 探针产物 `.format()` 路径 = `Str` 视图片段数组 + **一次 `ct_str_format` 调用**；三类字符串占位（CharStr/String/Str）降层后统一为 `Str` 视图（运行时无类型分支）；无内联 `ct_str_alloc`/`ct_str_append` 链、0 处 `realloc(`、无 `.cstr()` 降级拷贝、无逐调用点生成的 helper 函数；输出与现实现逐字节一致 |
| A2 | golden 重 pin 按 [D-48](../../docs/decisions/D-48.md)① 默认授权（发射器改动 + 验证通过即 pin，不停等） |
| A3 | seed 两轮逐字节 + check-all 绿；`ct_str_append`/`ct_str_append_int` 运行时函数保留（其他调用方仍用） |
| A4 | 段数压力夹具（如 8/16/32 段模板）编译产物 malloc 计数 = 1（计数探针或源码审查记录）；`ct_str_format` 位于手写 C（`lib/core`），非 Ct 生成 |

## 约束

- 依赖：SH-165 的 `Str.printf`/`String.printf` 删除收口后动工（同一发射区域，避免冲突）
- 发射器改动带 golden 变更——T-7 红证/重 pin 纪律不变（[D-47](../../docs/decisions/D-47.md) 质量墙）
- 不做倍增扩容等运行时改造（那是 `ct_str_append` 通用语义，非本卡范围；若需另行立卡）

## 处置（DEV，2026-12-22）

### 红证（T-7）

- `baseline: faefc6934`
- 夹具：`test/ast/sh224_format_parts.sh`
- 命令：`CT_HARNESS_TEMP_ALLOW=1 sh test/ast/sh224_format_parts.sh ./.temp/m2/v190/ct`
- 原始输出：
  ```
  FAIL sh224_format_parts: the .format() expansion does not call ct_str_format
  ```
- 退出码：1
- 说明：夹具的三类型一致性检查、3/8/32 段构建检查均已通过，唯一失败在 A1 的核心判据——当前发射器仍生成 `ct_str_alloc` + `ct_str_append*` 链，不生成 `ct_str_format(parts)`。基线产物形态（`probe.ct` 实测）：
  ```c
  struct String _ct_fmt5 = ct_str_alloc("hi ", 4);
  ct_str_append(&_ct_fmt5, (who), ct_str_len((who)));
  ct_str_append(&_ct_fmt5, ", n=", 4);
  ct_str_append_int(&_ct_fmt5, (long)(n));
  ct_str_append(&_ct_fmt5, ".", 1);
  ```
