# LANG-26 · 绑定点转换协议（W1，v1.1 ADR）

| 项 | 值 |
| --- | --- |
| 模块 | lang / selfhost（绑定点查找与转换） |
| 定性 | **新特性**（所有者 2026-11-22 裁定；不补签“原意图”ADR） |
| 严重度 | Medium |
| 锚点 | v0.88.3（2026-11-22） |
| 依据 | [REQ 卡评估](../../docs/reviews/2026-11-22-req-node-conversion-protocol-eval.md) |
| 状态 | verified |
| 处置证据 | **accepted（v1.1；先 ADR；容量按 SH-109 动态增长，不再受 501/512 约束）** |

## 现象

`Vec<int> v = node;` 当前没有绑定点的隐式转换；节点取值只能显式调用。
REQ 提案希望把“节点 → 容器/标量”的转换固定在绑定点，作为 JSON 等动态格式的主体验。

## 期望（v1.1，先 ADR）

1. **只在绑定点转换**：声明初始化 / 赋值 / `out` 实参 / `return`；表达式内绝不转换
   （`node + 1`、`f(node)` 编译错），负例进 `test/ast`。
2. **两档协议**：`as<T>`（宽松，缺省兜底）与 `.to<T>() -> Option<T>`（严格）成对存在；
   **绑定点裸写默认走宽松档**（所有者裁定）；严格档由 `.to<T>()` 与 `decode<T>` 边界承担。
3. **查找规则**：源类型固有方法 + 已 import 的映射 trait；未 import 时给可行动指引。
4. **容量**：SH-109 已在当前 pre 窗口放开固定 512（动态增长、65536 安全阀），本项不再受
   501/512 或 ≤11 约束。
5. **ADR 必写**：查找顺序、歧义、默认档、表达式禁区、与 `--types` 的关系、回滚。

## 非目标

- v1.0 实施；
- 表达式内隐式转换；
- 运行时反射 / 自动派生。

## 验收

- ADR 先过审，再进实现；
- 负例：表达式内转换、未 import 映射、歧义候选；
- 正例：声明/赋值/`out`/`return` 四类绑定点；
- 生成 C 中等价于显式 `as<T>()` 调用（对照组）；
- `--types` 全语料 FP=0；新增语料进 J-6；
- spec 新增节（节锚点，行号禁）。

## 连带义务（ADR 通过后再登记）

J-6 行、`stable-subset` 三档、`capabilities.tsv` 条目、`idioms` briefing 第 11 条，
均等 ADR 通过、特性正式立项后再加；现在不写“未批准特性”为既定事实。


## 处置（REQ，2026-11-22）：ADR 完成，实现 deferred 到 v1.1

- ADR：[D-020](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-020.md)（绑定点、两档、查找顺序、歧义、表达式禁区、`--types`、回滚）。
- 触发：`v1-PH-1` 开卡（v1.1）；先做 S0 容量核算，再实现四类绑定点 + 负例。
- 本卡「连带义务」在实现落地后再登记，当前不写成既定事实。


## 实现进度（DEV，2026-11-24）

v1.1 切片已落：声明/赋值/`return` 三类绑定点 + `as<T>`/`.to<T>()` + 映射 trait + 歧义/未 import 诊断；
生成 C 与显式调用逐字节一致；`--types` 语料 FP 零差异；`lang26_conv` 6/6。

2026-11-24 第二轮（D-020 §6，DEV）：

- `out` 实参写回转换已落：双向可转换时经形式类型临时量，调用后写回；失败路径
  （`false` / `err:` / 提前 `return`）不撤销；缺失/歧义硬错。生成 C 为
  `({ T t = fwd; r = call(&t); actual = rev(t); r; })`；自由函数、固有方法与
  trait 方法的调用点都已覆盖。
- `CT_BINDING_CONVERSION=0` 已接线：默认开；关闭后四类绑定点回到 v1.0 诊断，
  显式 `.as<T>()` / `.to<T>()` 不受影响。
- `decode<T>` 按 D-020 §6.2 不实现（归映射层），补了边界探针：绑定点裸写只调用
  `as`，只声明 `decode` 的类型仍是 “no conversion”。
- 探针 `lang26_conv` 17/17；`--types` 全语料 FP=0；`check-ast` 全绿。
- 本卡保持 `deferred`，不把剩余项说成完成。

## 任务描述（P-3，2026-11-24；v1.1 前置准备）

> 归属：[DOC-99](../docs/doc-99-v11-prework-tracker.md) P-3。**不 bump 版本、不写代码。**

**先纠正一个前提**：ADR 已经存在（[D-020](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-020.md)），P-3 不是“再写一份 ADR”，
而是**核对 D-020 是否覆盖剩余三项**，不够就出增量修订。

### 输入

- [D-020](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-020.md) 的六项必写：查找顺序、歧义、默认档、表达式禁区、与 `--types`
  的关系、回滚；
- 本卡「实现进度」里的剩余三项：`out` 实参写回、`decode<T>` 边界、`CT_BINDING_CONVERSION=0`；
- 已落切片的行为基线：声明/赋值/`return` 三类绑定点、`as<T>`/`.to<T>()`、映射 trait、歧义与未 import 诊断。

### 步骤

1. 逐条对照：剩余三项在 D-020 里是否已有条款？给“覆盖 / 部分覆盖 / 未覆盖”三态结论；
2. 对“部分/未覆盖”的项，写增量 ADR 段落（不重写 D-020 全文），至少回答：
   - `out` 写回：临时量的生命周期、失败路径是否写回、与定值分析的关系；
   - `decode<T>`：与 `.to<T>()` 的分工（谁解析、谁校验）、错误类型、是否允许自定义实现；
   - 开关：环境变量还是 CLI、关闭后的诊断口径、回滚是否只需一次提交；
3. 登记“连带义务”的触发时点：J-6 行、`stable-subset` 三档、`capabilities.tsv` 条目、
   `idioms` briefing 第 11 条——**只在实现完成后写**，本次只标时点；
4. 在卡内记录结论：要么“D-020 已覆盖，无需新 ADR”，要么“D-020 增补 §x”。

### 产出与验收

- 产出：D-020 的增量段落（或卡内一条“无需新 ADR”的结论 + 理由）；
- 验收：剩余三项各有一句明确结论；`check-docs` 绿；**零代码、零版本移动**；
- 非目标：实现 `out` 写回 / `decode<T>` / 开关（归 v1.1 MINOR）；不改 spec 正文。


## 复核（REV，2026-11-24）

`out` 写回转换、`CT_BINDING_CONVERSION=0` 开关与 `decode<T>` 边界探针已落；`lang26_conv` 18/0，
生成 C 与显式调用一致，`p118` 0 B 诊断，check-all 13 门、sanitizers 600、seed gate 13 绿。
剩余自动字段映射/稳定诊断码归后续，不阻塞本卡验收。
