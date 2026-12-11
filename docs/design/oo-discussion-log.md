# OO 重构讨论日志（2026-12-11）

> 记录讨论中被确认、被推翻、被纠正的内容。  
> 只记设计结论，不复述全部对话。

## 1 起点

用户目标：

- 不是再做一次全仓扫描；
- 不是用模板/计数代替设计；
- 每个类型要有具体重构方案；
- OO 化要到位，模式要落地；
- 不接受“文档很好看，代码不能做”。

## 2 被确认的 OO 理解

- 对象有身份、状态、行为、不变量、生命周期；
- 封装的是决策，不是字段；
- 抽象是稳定契约；
- 多态是替换，不是 if/else；
- 组合优于继承；
- 对象之间是消息协作；
- 设计模式是变化点的解法，不是清单。

## 3 被确认的 Pattern Playbook

- Strategy / Bridge：多后端；
- Chain / Pipeline：阶段；
- Visitor / Interpreter：AST 操作；
- Adapter / Facade：C ABI；
- Observer / Collector：诊断；
- Repository / Composite：符号表；
- Session / Builder：流程状态；
- Flyweight：字符串池；
- Command / Visitor：清理；
- Decorator / Chain：可选 pass。

禁止：一个实现抽接口、Singleton 藏全局、Facade 掩盖对象缺失、Manager/Helper/Util。

## 4 被确认的 DDR

每个类型必须写：

```text
责任 / 不变量 / 状态归属 / 生命周期 / 依赖 /
接口 / 变化点 / 模式 / 替代方案 / 测试 / C 名
```

没有 DDR 不写代码。

## 5 关键抽查与纠错

### EmitBoundary

- 3 个 stateful namespace 共用一个 `EntryWriter`；
- 不能各建一份状态；
- `EmitBoundary` row 不动；
- 最终决定：Cfg/Plan 是 Run 的 view。

### ExprCallCheck

- 原判：keep-row + 新建 ExprCallCheck 单例；
- 实际：host object + facade；
- 修正：`ExprCallCheck` 吸收 7 个 host 参数方法；
- 完整编译 green。

### Diag

- `g_diag` 归属冲突：`Diag` 与 `DiagCfg` 都声称拥有；
- 文档必须先解决 owner，不能直接派工。

### CleanupPlanner

- `CleanupPlanner` 是 unit marker；
- `LowerSession` 是 session；
- 不为 OO 重写 154 方法。

### ct_lcleanup 命名

- `ct_lcleanup` / `ct_lexpr` / `ct_lscope` 是 C snake 名泄漏；
- 源类型应 PascalCase，C 名由 emitter 映射；
- 全仓 357 个命名违规。

### TModule

- 6 个 `ct_Tmod*` 是 host facade，不是 pure namespace；
- 43 个方法并入 `TModule`；
- 4 个纯 helper 保持 static pure；
- 6 个 accessor 改 `*_view`，只读，不对象化；
- 724 个 .ct 引用 / 731 含清单未迁移。

### type-spec 的冲突

- `naming=rename` 但 `target=ct_*` 自相矛盾；
- 已把 273 个 target 改为 PascalCase；
- target 不得以 `ct_` 开头。

## 6 被推翻的做法

| 做法 | 原因 |
| --- | --- |
| 用 555 行 TSV 当完整方案 | 只有形状，没有责任/不变量/模式 |
| 28 批全自动判型 | 把 host-param facade 误判为 pure |
| 批量替换 TModule 后直接宣称完成 | 编译未 green |
| 为了编译方便加 Singleton | 违背 OO |
| 把所有 struct 都对象化 | row/DTO 不该强行对象化 |
| “留给 DDR 决定” | 决策必须现在给出 |

## 7 当前边界

- `ExprCallCheck`：完整 green；
- `CallTemps`：结构试点，未完整编译；
- `TModule`：已定方案，未 green；
- 其余 facade：未迁移；
- 命名/门禁：未接 CI。

## 8 结论

> 讨论已经足够多；下一步只接受“一个类型一页 DDR + 一个批次一个 green”，不再接受新的总览式空转。
