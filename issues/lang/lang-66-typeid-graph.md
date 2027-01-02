# LANG-66 · TypeId 图替代字符串类型表示

| 项 | 值 |
| --- | --- |
| 模块 | language / compiler architecture |
| 严重度 | P2（长期架构） |
| 状态 | **open** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 触发 | deferred（[D-088](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-088.md) 四触发条件，满足其一即排窗） |
| 窗口 | **P4 队列**（D-088 触发条件之一满足即定序；M3 收口后批间空隙优先——M3 provisional 05-11～05-29；D-24 2026-12-16 USER 批准） |
| 来源 | [现代性评估](../../docs/reviews/2026-12-11-antigravity-modernity-evaluation.md) |

## 背景

编译器内部用 interned C 类型字符串、`MAX_TEXT=160`、`char[65536]` 表示类型，导致：

- 4 层泛型嵌套上限；
- O(N³) 类型推断；
- 文本比较/拼接；
- 难做类型推导。

## 目标

- 用 `TypeId` 图/表表示类型；
- 泛型/实例/指针/数组结构化；
- 消除字符串比较和固定缓冲区；
- 为局部类型推导铺路。

## 验收

- 现有语言行为/goldens/诊断不变；
- 深泛型不再受 4 层限制；
- TypeInfer 基准改善；
- 迁移分阶段，可回滚；
- 与 REF-3c 串行。

## 不做

- 不在 1.7.x 直接重写；
- 不改变 C ABI；
- 不改变用户语法。
