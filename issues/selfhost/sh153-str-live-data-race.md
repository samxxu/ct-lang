# SH-153 · `ct_str_live` 非原子全局计数导致跨线程数据竞争

| 项 | 值 |
| --- | --- |
| 模块 | `lib/core` / String |
| 严重度 | P1 |
| 状态 | **open** |
| 窗口 | **F2：12-13～12-14；目标 v1.7.2** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 来源 | [Antigravity 源码审计](../../docs/reviews/2026-12-11-antigravity-source-audit-evaluation.md) A-1 |

## 现象

`String.h.ct`：

```c
static int ct_str_live = 0;
```

每次堆字符串分配/释放都 `++/--`，非原子。

即使两个线程分配**完全独立**的 `String`，也会竞争同一全局计数。

## 影响

- C 侧多线程使用 `String` 时存在数据竞争（UB）；
- 与“RC 非原子”不同，这是调试计数器引入的**额外**竞争；
- 单线程编译不受影响。

## 修复方向

- 改为 `_Atomic int`；或
- 仅在 `CT_STR_LIVE` 调试构建启用；或
- 用线程局部计数 + 汇总。

不改变 RC 本身“非原子”的契约。

## 验收

- TSan 夹具：两线程独立 `String` 分配/释放无 race；
- 单线程 `ct_str_live_count` 语义不变；
- 不改变 `String` 布局/ABI；
- ASan/UBSan 干净。
