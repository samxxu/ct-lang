# OO 化重构程序总览（2026-12-11）

> 状态：D-087 已签收（2026-12-11，EDITOR 代签；USER 授权）；S0 可启动，S1 按排期在 S0 后启动。
> 本文只描述已确定的程序，不替代 DDR。

## 1 目标

把“C with methods”改成对象模型：

```text
责任 → 不变量 → 生命周期 → 依赖 → 接口 → 模式 → 测试
```

不是：

- 每个 struct 加方法；
- static 清零；
- 每个类型一个 `get()`；
- 每个文件套模式。

`object / session / value / row / adapter / namespace` 先分类，再谈改造。

## 2 已确定的原则

| # | 原则 |
| --- | --- |
| 1 | 状态必须有 owner |
| 2 | 行为在状态所有者上 |
| 3 | 不变量由 owner 维护 |
| 4 | 依赖显式注入 |
| 5 | 接口只暴露行为 |
| 6 | 变化点用模式隔离 |
| 7 | row/DTO 不强行对象化 |
| 8 | 源名 PascalCase，无 `ct_` |
| 9 | C 名由 emitter 生成 |
| 10 | 没有 DDR 不开工 |

## 3 全仓盘点

| 项 | 数量 |
| --- | ---: |
| 源类型 | 555 |
| 源文件 | 134 |
| host-facade | 26 |
| `g_*` | 140 |
| `ct_*` / 非 PascalCase | 385 次出现 / 323 个唯一类型 |
| accessor 候选 | 98 |

这些不是“候选文件”，是已进入主表 `type-spec.tsv` 的存量。

## 4 已完成的试点

### ExprCallCheck

- `ct_ExprCallCheck` → `ExprCallCheck`
- 删除 facade
- 7 个实例方法
- 19 个调用点
- `check-ast`：

```text
1887 passed, 0 failed, 7 skipped
```

### CallTemps

- 7 个实例方法
- 删除 `ct_CallTempsNs`
- 删除 `g_calltemps`
- 仅结构验证；109 个消费端未改，未完整编译。

### LowerSession

- DDR 判定：已是 session；
- 不重写 154 方法；
- 不做为了试点而改。

## 5 关键纠错

| 错误 | 修正 |
| --- | --- |
| `ct_ExprCallCheckNs` 当独立单例 | host-facade，并入 host |
| `TModule` 6 个 facade 当 pure | host-facade，全部并入 `TModule` |
| `TModule` accessor 留自由选择 | 6 个 `_view` 只读，不对象化 |
| `ct_*` target 仍保留 | 273 个 target 改 PascalCase |
| “有 TSV 行”当“有方案” | 逐类型 DDR，TSV 只是索引 |
| 批量改 TModule 直接绿 | 失败即记录，不伪装 |

## 6 产物

- [OO Playbook](oo-refactor-playbook.md)
- [OO 试点记录](oo-pilot.md)
- [讨论日志](oo-discussion-log.md)
- [battle oo-refactor-1 判决](../../battle/oo-refactor-1/verdict.md)
- [源码形态审计](oo-source-audit.md)
- [逐类型主表](oo-type-spec.tsv)
- [逐文件索引](oo-type-spec-by-file.md)
- [主表说明](oo-type-spec.md)
- [排期](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-refactor-schedule.md)
- [任务板](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-task-board.md)
- [D-087](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-087.md)

## 7 排期原则

- 先 DDR，后代码；
- 先 TModule，后其余 facade；
- 每批一个可编译闭环；
- 不允许“批量替换后等以后修”；
- 没有 green 不算完成；
- 可以回滚。

## 8 已知未完成

- `TModule` 724 引用（含清单 731）；
- 其余 25 个 facade；
- 140 个 `g_*` 的 owner 表；
- 98 个 accessor 逐项；
- 385 次命名出现 / 323 个唯一类型；
- 结构/命名门禁接 CI。

## 9 结论

当前不是“已经 OO 化”，而是：

> **规则已定、存量已盘点、一个完整试点已绿、排期已签收。**

D-087 已签收；改源码仍须按批次 DDR 与验收推进。
