# LANG-68 · `loop(n)` 隐式 `i` 去隐式化

| 项 | 值 |
| --- | --- |
| 模块 | language / syntax |
| 严重度 | P2 |
| 状态 | **rejected**（USER 2026-12-12） |
| 锚点 | `v1.7.0`，2026-12-11 |
| 来源 | [现代性评估](../../docs/reviews/2026-12-11-antigravity-modernity-evaluation.md) |

## 背景

```ct
loop(3) {
    printf("%d", i);
}
```

`i` 是隐式可写变量，现代语言少见；有 shadow/误用风险。

## 目标

- 改为显式绑定：
  ```ct
  loop i in 0..3 { ... }
  ```
- 或保留 `loop(n)` 但要求显式声明；
- 给出弃用窗。

## 用户处置（2026-12-12）

`loop(n)` 的隐式 `i` 是**刻意设计**，用于节省语法，不是缺陷。

- 不改为 `loop i in 0..n`；
- 不加 deprecation warning；
- 不提供迁移；
- 不进入架构阻塞清单。

重开条件：只有语言规范明确改变该语法，或用户另行裁定。

## 验收（历史）

- 新语法/诊断；
- 旧 `loop(n)` 至少一个 MINOR 的 warning；
- 迁移配方；
- 不改变循环语义。
