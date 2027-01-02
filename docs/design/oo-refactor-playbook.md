# OO 重构 Playbook（2026-12-11）

> 状态：规则文本已定；批量改造授权见 [D-087](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-087.md)（2026-12-11，EDITOR 代签；USER 授权）。

## 1 目的

把 OO 化从“形状计数”改成：

```text
对象责任 → 模式选择 → DDR → 评审 → 结构测试 → 门禁
```

本文件不定义“所有类型都要对象化”。  
`object / session / value / row / adapter / namespace` 必须先分类。

## 2 OO 判据

一个类型只有满足以下条件时才算对象化：

1. 有明确责任；
2. 拥有状态；
3. 自己维护不变量；
4. 行为在状态所有者上；
5. 生命周期明确；
6. 依赖显式；
7. 对外只暴露行为；
8. 名字表达领域，不表达 C 布局；
9. 可以单独测试；
10. 删除它，责任会散落。

不满足的类型可以是 row/value/adapter，不强行对象化。

## 3 Pattern Playbook

| 变化点 | 模式 | 触发条件 | 禁止条件 | 验收 |
| --- | --- | --- | --- | --- |
| 多后端 | Strategy / Bridge | 实现可替换 | 只有一个实现 | 新实现不改调用方 |
| 编译流水线 | Chain / Pipeline | 阶段可增删 | 阶段固定且无扩展 | 插入 pass 不改 driver |
| AST 多操作 | Visitor / Interpreter | 节点稳定、操作增长 | 已有 `match` 足够 | 新操作不改节点 |
| C ABI | Adapter / Facade | 跨 C 边界 | 领域对象直接暴露 | `.abi.h` 无内部布局 |
| 诊断 | Observer / Collector | 多 sink、可测试 | 全局 `printf` | 假 sink 可观察 |
| 符号表 | Repository / Composite | 多作用域 | 直接摸全局表 | 假表可替换 |
| 会话 | Session / Builder | 一次流程状态 | 全局单例 | 两 session 隔离 |
| 字符串池 | Flyweight | 高频重复 | 无共享需求 | 只 intern 一次 |
| 清理 | Command / Visitor | 可组合 | 分散 if | 可单测组合 |
| 可选 pass | Decorator / Chain | 开关组合 | 布尔堆叠 | 包装不改主体 |

原则：

- 模式由变化点驱动，不由模式清单驱动；
- 一个实现不抽接口；
- Singleton 不拿来藏全局；
- Facade 只用于边界；
- Manager/Helper/Util 不是模式。

## 4 DDR 模板

每个类型开工前必须写：

```text
类型：
文件：
分类：object / session / value / row / adapter / namespace
责任：
不变量：
状态归属：
生命周期：
依赖及注入：
对外接口：
变化点：
模式：
为什么是它：
为什么不是更简单写法：
为什么不是别的模式：
结构后果：
测试策略：
C 名映射：
```

没有 DDR，不写代码。

## 5 评审门

```text
ARCH 写 DDR
REV 审 DDR
ARCH 修订
EDITOR 签收
DEV 实现
```

评审只问：

1. 状态归谁？
2. 行为为什么在这里？
3. 依赖方向对不对？
4. 变化点是否真实？
5. 模式是否比简单写法更合适？

签收后冻结，DEV 不改设计。

## 6 结构门禁

模式名不检查，检查后果：

| ID | 判据 | 失败 |
| --- | --- | --- |
| OO-1 | 状态方法只读写 `self`/`owner` | 红 |
| OO-2 | 非 owner 不读写 `g_*` | 红 |
| OO-3 | 协作者通过字段/参数注入 | 红 |
| OO-4 | 一个类型一个 inherent impl | 红 |
| OO-5 | 公共接口有界，不返回内部可变引用 | 红 |
| OO-6 | 同 kind 分支不散落多文件 | 红 |
| OO-7 | `.abi.h` 不出现领域布局 | 红 |
| OO-8 | 源类型 PascalCase，无 `ct_` 前缀 | 红 |
| OO-9 | 关键协作者可替换 | 红 |
| OO-10 | 删除类型会导致责任散落 | 评审 |

## 7 试点

见 [oo-pilot.md](oo-pilot.md)。

试点代码和证据在 [oo-pilot-artifacts/](oo-pilot-artifacts/)。

`ExprCallCheck` 已通过完整 `check-ast`（1887 passed / 0 failed / 7 skipped）；  
`CallTemps` 只有结构试点；`LowerSession` 只做 DDR。

## 8 门禁接入顺序

1. 先在试点跑结构自检；
2. 再把检查器接入 `selfhost/check-all.sh` 的新增检查；
3. 先 warn，后红；
4. 给存量 baseline，只降不升；
5. 新代码直接红。

## 9 反模式

- 空 struct + static + `g_*`；
- `Ns` facade 隐藏 host；
- 一个类型多个 1 方法 impl；
- 全局单例伪装依赖注入；
- `void *` + 手工 vtable；
- Manager/Helper/Util 承载领域行为；
- 只有一个实现的接口；
- `.abi.h` 暴露领域布局；
- 源类型 `ct_snake_case`；
- 为了模式而模式。
