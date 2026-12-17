# battle/s1-facts-scope 主张席（DEV）— 采乙：S1 的核心先交、节点随 v1 补齐，期不改字段语义

## 立场摘要

**采乙**。D-070 的字段名与语义不改；但 S1 的 3 天窗口只能先交编译器今天能稳得
的核心事实（units / types / functions / 字段可见性 / features），`globals` /
`nodes` / `imports` / `locals` / `calls` 随后在**同一个 S1 目标下**补齐。
我的证据是实测的两条硬约束，不是估计。

## E1 — 命令与原始输出

```console
$ ct build --emit-c -o dir --emit-model dir/m.json -I selfhost/ct-ast selfhost/ct-ast/main.ct
model keys: ['schema','schema_version','compiler','file','structs','enums','functions']
structs: 1  enums: 0  functions: 197
```

```console
$ time (ct build ... --emit-model dir/m.json ...)
real 0m46.614s          # successful build, rc=0
```

- 只有 `structs` / `enums` / `functions`；D-070 的 `globals` / `nodes` / `features`
  没有，`imports` / `locals` / `calls` 也没有；
- model 的 `file` 是**入口单元**（`main.ct`），导入单元的类型不进来；
- 单次 46.6s；按单元跑 128 次远超 D-069 的「全量 audit < 5 秒」。

## E2 — 锚点

- **【核心】** `docs/decisions/D-070.md:14`：事实 = units / types / functions /
  globals / features；`:15`：`nodes` 只含规则需要的 AST 结构；
- **【核心】** `docs/decisions/D-069.md:37`：性能目标「单次全量 audit < 5 秒」；
- **【核心】** `docs/decisions/D-069.md:29`：「不引入第二套 parser/typechecker」；
- **【支持乙】** `docs/decisions/D-070.md:117`：「新增节点/字段升 schema minor」；
- **【不利于乙，承认】** D-070 是 USER 签收的 schema，`nodes`/`globals` 正是
  S2/S3 规则要用的那部分（`docs/decisions/D-070.md:14-15`）；把它们延后不是零代价，
  必须显式写缺口，且 S1 不能报「全量 facts」完成。

## E3 — 可证伪预测

若乙正确：

1. S1a 能用编译器侧的**单次全量路径**把 128 单元的 units / types / functions /
   字段可见性 / 可确定的 features 交出来，且 JSON 可解析；
2. 剩余 D-070 字段（globals / nodes / locals / calls / imports）在 S1b 补齐前，
   S2/S3 的 H/W 规则无法开工——这会表现为 S2 的依赖缺字段；
3. 若 3 天内做不到 S1a，则乙的「核心先交」也不成立，应报重排而非再缩。

若甲（一次交齐）正确：

1. 3 天内应出现一个编译器侧的全量 AST 导出并达到 <5s；
2. 否则甲的窗口判断错，乙的实测分母成立。

## E4 — 代价量化

| 方案 | S1 工作量 | 对 S2 的可用性 | 风险 |
| --- | --- | --- | --- |
| **甲 一次交齐** | 大（新全量 AST 导出 + 全部字段） | 高 | 3 天窗口几乎必然食言 |
| **乙 核心先交 + 同一目标下补齐** | 中→大（分两步） | 中（S1b 后才齐） | 需显式写明 S1 未完/节点缺口 |
| 丙 外部扫描 | 中 | 低/违规 | 违反 D-069:29 |

## E5 — 对反对席最强论点的 steelman 回应

反对席最强论点：**「D-070 是 USER 签收的 v1，不能由 DEV 用『3 天忙不过来』把它
缩成 1.0 核心；要么一次交齐，要么报 USER 重定窗口。」**

**这个论点成立，我接受它的治理约束。** 我修正乙的表述：

- **验收对象不缩**：S1 的目标仍是 D-070 v1 全字段；不把部分字段改名为「1.0 核心」
  当作 v1 交付；
- **阶段划分是内部分步**：S1a（核心）+ S1b（补全）都属 S1；S1 在二者都完成前不算完，
  S2 不开工；
- 若窗口装不下，**报 REQ/EDITOR 重排**，不由 DEV 自行降格。

我保留的只有一点实测结论：**不能用 3 天一次交齐来假设**；若反对席能指出一个
3 天内可完成的编译器全量导出方案，我接受甲。

- 席位：DEV（本会话，单会话偏离见 `question.md`）
