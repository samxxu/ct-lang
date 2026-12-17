---
id: s0-audit-json-schema
head: cf483b72c
round: 1
---

# battle/s0-audit-json-schema 裁决（EDITOR）

## 0 席位声明

三席同源（`deviation: single-session-workflow`），不构成独立复核；以可复跑证据为据。

## 1 争点收敛

两席一致同意：**输出必须来自源码，不能读 `coverage.tsv`**。
分歧在 S0 是否要演示「代码事实 ↔ F-编号」的关联（join）。

**本席采反对席的加强版**，理由见裁定二。

## 2 关键事实

| 事实 | 出处 |
| --- | --- |
| `schema v1` 全仓只有一处提及（S1 那格），**从未定义** | `feature-audit-rollout.md:123` |
| S0 只有「1 unit」与闸门，**没有验收判据** | `D-075.md:13`、`:22` |
| SOURCE-AUDIT 的终点是 `R feature_usage` | `feature-audit-rollout.md:124` |
| 编译器已能产出代码结构（普查工具为证） | `tools/gates/lang73_census.py` |
| `coverage.tsv` 是人工维护的 F→夹具映射，不含代码结构 | `test/planning/feature-audit-coverage.tsv` |

## 3 决定性的判断（采纳反对席）

> **编译器吐代码事实没有风险**——普查工具已经证明它做得到。
> **有风险的是「F-编号 ↔ 代码符号」的映射**——F-编号是人类给的标签，编译器不知道。

而 S1 只有 **3 天**（12-29～31），S0 有 **2 天**（12-22～23）。
把 join 风险留在 S1，等于用 3 天做 2 天都未必够的事。

## 4 裁定

### 裁定一：`ct audit` 的输出必须来自源码

不得读 `coverage.tsv` 来填充 facts。判据：**改一处源码，输出必须跟着变**。
（读表方案的输出与源码无关——这是二者的分水岭。）

### 裁定二：S0 必须演示一次 join

S0 的交付不只有代码事实，还要**挑一个 F-编号做样本**，把它的代码侧事实关联起来。
建议用 **F-44（字段可见性）**——D-075 里已有它的夹具安排，是最现成的样本。

**只做一个**，不做全部 57 条。目的是证明「这条路走得通」，不是走完全程。

### 裁定三：schema 的最终形态归 S1

S0 产出的 JSON 是**草案**，可以是主张席提议的那个最小集
（`unit` / `symbols` / `impls` / `imports`）。S1 有权改动它。
**S0 只证明可行，不定型。**

这与 D-075「S0 spike（1 unit）」一致，也回应了主张席
「现在 join 等于同时定型两个不稳定物」的顾虑——**演示 ≠ 定型**。

### 裁定四：S0 的验收判据（补上 D-075 缺的那一条）

> S0 通过 = ①`ct audit --json <unit>` 产出合法 JSON；
> ②输出随源码变化（改一处 trait，JSON 跟着变）；
> ③ JSON 里有至少一个 F-编号与代码符号的关联，且该关联可由人工核对为真。

三条都可机械验证。**这是 D-075 与 rollout 文档都缺的东西**，本裁定补上。

## 5 未消解

- **F-44 的样本具体怎么关联**：需要知道 F-44 对应代码里的哪个符号。本席没查
  （`coverage.tsv` 里 F-44 那行值得先看）——这是 S0 开工第一步；
- **`ct audit` 的实现路径未定**：是在 `Driver.h.ct` 加子命令，还是独立单元？
  取决于编译器现有的符号表能不能直接被读。本席未验；
- **JSON 输出用什么生成**：仓里有 `put_json_parse`（`ParseSupport.h.ct`）用过，
  但那是转义工具不是序列化器。是否需要引入结构化的做法未定；
- **57 条 F-编号里有多少能自动关联**：本席只裁定了「演示一个」，没评估规模化。

## 6 对 S0 窗口的直接影响

12-22～23 两天，DEV 的活变成三块：

1. `ct audit --json <unit>` 子命令（主体）；
2. 从源码收集 facts（普查工具可以直接复用其扫描逻辑）；
3. F-44 一个样本的 join 演示。

**比「只做代码事实」多一项，但少掉了 S1 撞墙的风险。**

- 裁决：EDITOR（本会话席位）

## 7 裁定后补充：F-44 的 join 已经找到机械依据（DEV，2026-12-17）

裁定五说「F-44 对应代码里的哪个符号本席没查」。查了，结果比预期好：

```console
$ grep "F-44" test/planning/feature-audit-coverage.tsv
F-44  字段级可见性  test/ast/p73_export.sh  test/ast/lang51_export_layout.sh  candidate  ...

$ sed -n '18p' selfhost/ct-ast/symbols/Field.type.ct
    int  is_pub;                /* PH-73: only `pub` fields enter the public header */
```

**F-44 的夹具名里有 `p73`，代码注释里有 `PH-73`** —— 两边用同一个 phase 编号，
**join 可以机械对上，不需要人工标注**。

进一步统计这类线索的覆盖面：

```console
$ grep -rho "PH-44\|PH-73\|LANG-51\|PH-59\|PH-74" selfhost/ct-ast/*/*.ct | sort | uniq -c
  50 LANG-51
   1 PH-44
   2 PH-59
   1 PH-73
   1 PH-74
```

**结论**：join 的机制是「用 phase 编号对上代码注释与夹具名」。

**但覆盖率实测后必须更正上文的乐观说法**（2026-12-17 复核）：

```console
F 编号总数 57
fixture 名里带 phase 编号的: 13 (23%)
能与代码注释对上编号的:      9 (16%)
```

**只有 16%（9/57）的 F 编号能靠 phase 编号机械对上。**

进一步查过另外两条可能的线索，都不成立：

| 线索 | 是否可用 |
| --- | --- |
| fixture 名 ↔ feature 描述 | ❌ 无对应（`13_builder_chain` ↔ 「paths 两档写法」） |
| fixture 路径 ↔ 代码文件路径 | ❌ 夹具在 `test/`，代码在 `selfhost/`，无结构对应 |

**所以：「机械 join」只能覆盖六分之一，其余 84% 仍需要人工判定**
（或者需要一种新的标注机制——那是 S1 之后的事）。

**这对 S0 判据的影响**：裁定四第 ③ 条「至少一个 F 关联可人工核对为真」
仍然成立（`F-44 ↔ Field.is_pub` 确实是真关联），但**不能据此宣称
「join 已机械化」**——它只证明了「存在可机械发现的关联」，没证明「大多数能自动」。

**对 S0 判据的细化**：裁定四第 ③ 条「至少一个 F 关联可人工核对为真」，
现在有具体样本：`F-44 ↔ Field.is_pub`（`symbols/Field.type.ct:18`）。

## 8 另一条 join 线索也排除了（DEV，2026-12-17）

§7 更正后，试了第三条路径：**用 `feature` 描述里的关键词去匹配代码符号名**。

```console
$ # 收集 selfhost/ct-ast 里所有 struct/enum/trait/fn 的名字，
$ # 与 coverage.tsv 的 feature 描述取交集
可用 feature 关键词对上代码符号的: 0 / 56 (0%)
```

**一条都对不上。** 原因是语言不匹配：`feature` 是**中英混杂的概念描述**
（`trait/impl/use/默认方法`、`paths 两档写法`、`ref/out 参数与切片`），
代码符号是结构化英文名（`Trait`、`Impl`、`Paths`）——概念词与标识符之间
没有可直接计算的映射。

**至此三条 join 路径都试过了**：

| 路径 | 覆盖率 |
| --- | --- |
| fixture 名的 phase 编号 ↔ 代码注释编号 | **16%**（9/57） |
| feature 描述关键词 ↔ 代码符号名 | **0%**（0/56） |
| fixture 路径 ↔ 代码文件路径 | 无结构对应 |

**结论：F-编号与代码符号之间没有可靠的自动 join。** 16% 那条是唯一有效的，
而且它依赖的是**注释里恰好写了 phase 编号**这种偶然。

**对 S1 的直接影响**：「schema v1 全量 facts」不能假设「facts 自带 F 关联」。
若 S1 需要每条 fact 都归到 F 编号，就必须**新增一种标注机制**
（例如代码里写 `/* @fid F-44 */`），那是 S1 的设计内容，不是 S0 能解决的。

**对 S0 的影响**：裁定二「演示一次 join」仍然合理——它证明了**存在**可机械发现的关联，
也顺带证明了**这种关联是稀疏的**（16%）。S0 的报告应把 16% 这个数字写进去。

## 9 16% 那 9 条的真伪复核（DEV，2026-12-17）——可用，但粒度是「文件集合」

§8 说 16% 依赖偶然。抽查这 9 条后发现**还要再细分一层**：

`F-14`（Box/new）对上的 `PH-81` 在代码里散布 **16 个文件**（`Module` / `Driver` /
`SourceScan` / `DeclWriter` / `EmitWriters` …）。第一反应是「假阳性」——
一个特性怎么会散在 16 个文件？

抽查每处的注释内容：

```console
Module.h.ct        /* PH-81: the `Box.h.ct` unit is loaded only when a build input ... */
Driver.h.ct        /* PH-81: the built-in layer must load for `Box<T>` ... */
SourceScan.h.ct    /* PH-81: the Box template has its own unit, so programs ... */
DeclWriter.h.ct    /* PH-81: a built-in Box instance carries per-instance helpers ... */
EmitWriters.h.ct   /* PH-81: a bare string literal in a `String` field is ... */
```

**五处全部与 Box 相关。** `PH-81` 不是「Box 实现在这里」，而是
**「Box 这个特性批次改过这里」**——所以它天然是一对多。

**修正 §8 的措辞**：这 16% 不是「假阳性」，而是**粒度不同**：

| 问法 | phase 编号能答吗 |
| --- | --- |
| 「F-14 对应哪个**符号**？」 | ❌ 不能（Box 相关代码散在 16 个文件） |
| 「F-14 涉及**哪些文件**？」 | ✅ **能**（这 16 个文件都是） |

**这对 S1 的意义**：如果 `feature_usage` 的粒度是**文件级**（"这个特性涉及哪些单元"），
那 16% 是可用的；如果是**符号级**（"这个特性由哪个 struct 实现"），那 16% 也不够用。

**这个粒度问题必须先定，否则 S0 演示出来的东西可能不是 S1 想要的。**
本席不擅自定 —— 建议 S0 的交付里**同时给出文件级与符号级两种切法**，
让 S1 看到差别后再选。

## 10 粒度问题有答案，在文档里——**unit 级（文件级）**（DEV，2026-12-17）

§9 说「粒度必须先定」。开了 battle 准备裁定，结果**查文档时发现早有答案**：

`docs/planning/selfhost-source-audit-gate.md:83`：

> **按 unit 统计** Ct 正向特性使用：trait/impl、`::`、ADT/match、`own`/Drop、
> defer/errdefer/`?`、generic/typeclass、closure、map/shim、
> `?.`/`$`/`into`/`loop`/`foreach`、String/Str/Vec/Map/Box

**粒度是 unit（= 一个 `.ct` 文件），正是文件级。**

所以 §9 的两种切法里，**文件级是对的**，符号级不是需求：

| 问法 | 是否是需求 |
| --- | --- |
| 「F-14 涉及**哪些文件**？」 | ✅ **这是 `feature_usage` 的定义** |
| 「F-14 对应哪个**符号**？」 | ❌ 不是需求 |

**§8 那句「F-编号与代码符号之间没有可靠的自动 join」因此要再收窄**：
准确说法是「没有可靠的**符号级** join；**文件级**有，覆盖率 16%」。

**battle 已撤回**——文档里有的东西不该开 battle 裁定，是我没先查全。
（教训：裁定前先搜「我要裁定的这个东西，是不是已经有定义」。）

**对 S0 的最终影响**：
1. S0 演示的 join 应当是**文件级**（F-44 → `symbols/Field.type.ct`）；
2. 16% 的覆盖率是**文件级 join 的真实覆盖**，不是乐观估计；
3. 剩下 84% 的文件没有 phase 编号注释——S1 若要求全覆盖，需要新增标注。

## 11 两个覆盖率数字（DEV，2026-12-17）——16% 与 55%

§10 定了粒度是 unit 级。据此重新量两个视角：

```console
单元总数: 131
被 phase 编号覆盖的单元: 72 (55%)
```

| 视角 | 数字 | 含义 |
| --- | --- | --- |
| **F 编号侧** | 9/57 = **16%** | 多少个 F 编号能找出对应文件 |
| **单元侧** | 72/131 = **55%** | 多少个 `.ct` 文件带 phase 编号注释 |

**差异为什么这么大**：一个 phase 编号覆盖多个文件（`PH-81` 覆盖 16 个），
所以「文件被覆盖」的概率远高于「F 编号能找到文件」。

**对 S1 的意义**：

- `feature_usage` 是**按 unit 统计**的，所以真正相关的是 **55%**——
  即「约一半的单元能被归到某个特性」；
- 但 S1 还需要知道「**哪些特性用在了哪里**」，那是 F 编号侧的口径，即 **16%**；
- **两个数字回答的是不同问题，不能互相替代**。

**对 S0 的建议**：S0 的演示报告应当**同时给出两个数字**，让 S1 看清
「文件覆盖 55%、特性覆盖 16%」这个落差来自哪里（phase 编号是一对多的）。

## 12 重大发现：`--emit-model` 已经存在，但输出不是合法 JSON（DEV，2026-12-17）

S0 要的 `ct audit --json` 看起来要从零做。**查了一下，编译器已有 `--emit-model`**：

```console
$ ct build --emit-model - -I selfhost/ct-ast selfhost/ct-ast/main.ct
{
  "schema": "ct.model",
  "schema_version": 1,
  "compiler": "ct v1.8.2",
  "file": "lib/core/Result.h.ct",
  "structs": [{"kind":"struct","name":"MainNs","file":"...","line":43,"fields":[]}],
  "enums": [],
  "functions": [{"name":"ct_str_seq_len","cname":"...","visibility":"unknown",...}]
}
```

**结构、字段、`schema_version` 都有了。** S0 的主体（结构化 fact 输出）不用重写。

**但输出不是合法 JSON**——第 10 行起混进了构建命令：

```console
$ ct build --emit-model - ... | sed -n '10p'
'cc' -std=c99 -I '.ctbuild' '.ctbuild/Vec.c' ...
```

`python3 -c 'json.load(sys.stdin)'` 直接报 `Extra data: line 10 column 1`。

**根因**：`--emit-model -` 把模型写到 stdout，而 **构建命令（`'cc' ...`）也打到 stdout**，
两者混流。

**已验证**：换成 `--emit-model <file>` 时输出**是合法 JSON**：

```console
$ ct build --emit-model /tmp/model.json -I selfhost/ct-ast selfhost/ct-ast/main.ct
$ python3 -c "import json; d=json.load(open('/tmp/model.json')); print(list(d.keys())[:6])"
['schema', 'schema_version', 'compiler', 'file', 'structs', 'enums']      <- 合法
```

**所以缺陷只在 `-`（stdout）通道，不在模型本身。**

**对 S0 的直接影响**：
1. S0 的主体工作量**大幅下降**——不是从零写扫描器，而是**把已有模型输出整成一个
   干净、可解析、可按单元查询的接口**；
2. 「`ct audit --json <unit>`」可能只需要在 `--emit-model` 之上加**单元过滤**
   与**输出通道分离**；
3. 这条应当在 12-22 开工时先确认（`--emit-model <file>` 是否干净），
   再决定是新建子命令还是修现有出口。

**本席核到的两个真实缺陷**（不在 S0 scope 内，登记）：
- `--emit-model -` 与构建命令混流，输出不可解析；
- 模型里的 `"visibility":"unknown"` —— 字段可见性（正是 F-44 关注的）是 unknown，
  需要确认这是模型不采集还是采集失败。

## 13 模型的字段能力未验证完（DEV，2026-12-17）——如实登记

§12 确认 `--emit-model <file>` 输出合法 JSON。进一步想验证「字段级可见性」
（F-44 关心的那个）是否在模型里，**没验成功**：

| 尝试 | 结果 |
| --- | --- |
| 完整构建 `main.ct` 的模型 | ✅ 合法 JSON，但只有 1 个 struct（`MainNs`，字段空）——`main.ct` 本身就没几个 struct |
| `lib/core/Vec.h.ct` 单文件 | ❌ 内建层不能单独构建（`Vec` 是 built-in type） |
| `selfhost/.../Field.type.ct` + `-I` | ❌ `namespace 'symbols' does not match the directory ''` |

**所以「模型里 struct 的 field 是否带可见性」仍未验证。** 已知的只有：

```console
$ # from the full-build model
struct 的字段: ['kind', 'name', 'file', 'line', 'fields']
function 的字段: ['name', 'cname', 'visibility', 'returns', 'line', 'params']
```

`fields` 存在但样例为空；`visibility` 是 **function** 的，不是字段的。

**这直接影响 S0 的可行性判断**：若模型不采集字段可见性，则 F-44 的演示需要
改从源码扫描（像普查工具那样）而不是从模型。**这是 12-22 开工第一个要确认的事。**

**已补验（用一个专门造的入口单元）**：

```ct
pub struct Widget {
    pub int shown;      /* pub */
    int hidden;         /* 私有 */
}
```

```console
$ ct build --emit-model w.json probe.ct
struct: Widget | fields: [
  {'name': 'shown',  'type':'int', 'visibility':'unknown', 'loc':{...}},
  {'name': 'hidden', 'type':'int', 'visibility':'unknown', 'loc':{...}} ]
```

**`pub` 与私有字段都报 `unknown`——模型没有采集字段可见性。**

**这是 S0 的硬阻塞**：F-44（字段级可见性）**无法从模型得到**，
只能像普查工具那样**从源码扫描**。

**S0 的实现路径因此分成两半**：
- 符号/函数/trait 级事实 → 用 `--emit-model`（已有）；
- **字段可见性 → 必须扫源码**（`is_pub` 字段，`symbols/Field.type.ct:18`）。

这个混合方案是 S0 的真实形态，不是「全部用模型」。

## 14 「扫源码」那一半已实现并验证（DEV，2026-12-17）

§13 确认模型不采集字段可见性，S0 必须扫源码。写了
[`tools/field_visibility.py`](../../tools/field_visibility.py) 并验证。

**判据**（从 F-44 的夹具 `test/ast/p73_export.sh` 学到的真实语法）：

```ct
pub struct Conn {
    pub int fd;        <- pub 字段
    int secret;        <- 私有字段
}
```

**验证 1（正确性）**——用夹具的真实形态：

```console
$ python3 tools/field_visibility.py clean.ct
file            struct   field   visibility
clean.ct        Conn     fd      pub
clean.ct        Conn     secret  private

1 struct(s), 1 pub field(s), 1 private field(s)
```

`impl Conn { ... }` 没有被误判成第二个 struct（第一版测试输入里混进了夹具的
C 代码块，导致出现假阳性——问题在测试输入，不在扫描器，已修正）。

**验证 2（规模）**——全树扫描：

```console
$ python3 tools/field_visibility.py --all
525 struct(s), 0 pub field(s), 1171 private field(s)
```

**525 个 struct、1171 个字段，`pub` 字段为 0。**

用独立方式复核（`grep -rE '^    pub \w+ \w+;'`）：**同样是 0**。
所以不是扫描器漏判，是 **selfhost 代码里确实没有 pub 字段**——
所有 struct 都在编译器内部，字段全部私有。

**这对 F-44 的意义**：F-44（字段级可见性）在 **selfhost 当前代码上无从演示**，
因为一个 pub 字段都没有。演示必须用 **`test/` 里的用户侧夹具**
（`test/ast/p73_export.sh` 就是），或者临时造一个。

**这一条 S0 开工时要用到**，不是纸上结论。

## 15 S0 端到端演示已做（DEV，2026-12-17）——模型 + 扫描器 join

用 F-44 的真实形态（`pub struct Conn { pub int fd; int secret; }`）走通了整个流程。

**第一步：取模型**。踩了两个坑才拿到：

- `--emit-model <file>` 导出的是**最后一个输入**对应的单元（`Module.h.ct:4346-4355`
  的 `want = r->inputs[r->ninput - 1]`）——把目标单元放最后；
- `namespace lib` 要求单元在 `<root>/lib/` 下（`check_ns_dir`），否则报
  `namespace 'lib' does not match the directory ''`——并且这条**没有诊断**，是 SH-155
  的出口兜底补了一句。

```console
$ ct build --emit-model m2.json -I .temp/s0 main2.ct lib/s.h.ct
$ python3 -c "import json; d=json.load(open('m2.json')); print(d['structs'])"
lib_Conn: fields=[{'name':'fd','visibility':'unknown'},{'name':'secret','visibility':'unknown'}]
```

**第二步：join**（[`tools/s0_join_demo.py`](../../tools/s0_join_demo.py)）：

```console
$ python3 tools/s0_join_demo.py --model m2.json --source lib/s.h.ct
Conn  (model name: lib_Conn)
  fd           int        source=pub      model=unknown
  secret       int        source=private  model=unknown
```

**合并后每个字段既拿到了模型的结构信息，也拿到了源码的可见性**——
这正是 S0 要证明的「混合方案可行」。

**又发现一个模型缺陷**（登记，不在 S0 scope）：导入的 struct 被归属到**入口文件**——
`lib_Conn` 的 `loc.file` 是 `main2.ct`、`line: 2`（那是 `int main` 所在行），
而它实际声明在 `lib/s.h.ct:2`。模型没有为跨单元类型保留来源位置。

## 16 S0 的命令形态已可运行（DEV，2026-12-17）——`tools/ct_audit.py`

S0 的交付物写的是 `ct audit --json Parser.h.ct`。做成 `ct` 的子命令要动
`Driver.h.ct`（并重签种子），本席先交一个**等价的包装层** `tools/ct_audit.py`，
它做三件事（正是裁定一/二定下的）：

1. `ct build --emit-c -o <dir> --emit-model <file> -I selfhost/ct-ast main.ct <unit>`
   ——`--emit-c` 用来跳过会失败的 C 编译阶段（双输入下 cc 会报错，见 §15 的坑）；
2. `field_visibility.scan(unit)` 拿字段可见性；
3. 按 (struct, field) join，输出一份 JSON。

**实测**：

```console
$ python3 tools/ct_audit.py --unit selfhost/ct-ast/symbols/Field.type.ct --ct ./ct
{"schema":"ct.audit","schema_version":0,"unit":"selfhost/ct-ast/symbols/Field.type.ct",
 "compiler":"ct v1.8.2",
 "structs":[{"struct":"Field","model_name":"symbols_Field","fields":[
   {"name":"name","type":"const char *","public":false,"visibility":"private"}, ... ]}]}

$ python3 tools/ct_audit.py --unit selfhost/ct-ast/grammar/Parser.h.ct --ct ./ct
structs: 12  functions: 196          <- S0 指定的那个单元
```

**失败路径**：不存在的单元 → `rc=1`、**stdout 零字节**（不产半截 JSON）：
`ct audit: no model produced (rc=1)`。

**顺手修的扫描器缺陷**：`const char *name;` 这样的**指针字段**被漏掉了——
正则要求 `*` 与名字间有空格，而实际写作 `*name`。修后 `Field` 从 4 字段变 7 字段
（`name`/`type`/`line`/`col`/`dims`/`is_pub`/`is_bitfield`）。**漏字段会让审计静默少报，
不能留。**

**未做**：没做成 `ct` 的子命令本身（需改 `Driver.h.ct` + 重签种子），
`tools/ct_audit.py` 是它的前置；schema 仍是草案（`schema_version: 0`），
按裁定三归 S1 定型；F 编号关联未加入（16% 覆盖率，见 §11）。

## 17 F 关联也加进了 `ct_audit`（DEV，2026-12-17）——裁定二的那一次 join

`ct_audit.py` 现在还会从 `test/planning/feature-audit-coverage.tsv` 建一张
「phase 编号 → F-编号」的表，再扫单元源码里的 `PH-nn` / `LANG-nn` 标签，把命中的
F 编号写进输出的 `features` 字段。

**实测**：

```console
$ ct_audit.py --unit selfhost/ct-ast/symbols/Field.type.ct
features: [{'fid': 'F-44', 'feature': '字段级可见性', 'via': 'PH-73'}]

$ ct_audit.py --unit selfhost/ct-ast/grammar/Parser.h.ct
unit: Parser.h.ct | structs: 12 | features: 4   ['F-56','F-55','F-44','F-14']
```

**`Field.type.ct` → F-44 via PH-73**：这正是裁定二要求「至少一个可核对为真的 F 关联」
的那个样本，现在它是**程序输出**而不是手工填的。

**注意覆盖率的边界仍然在**：只有注释里写了 phase 编号的单元才有 `features`（16%）。
没写的就是空数组——那不是「没有特性」，是「关联不到」。这个局限写进了输出的语义，
S1 不能把空数组理解成「确认未使用」。

## 18 S0 回归测试（DEV，2026-12-17）

`test/audit/ct_audit.sh <ct>` 固定住三条行为，防止后面的改动悄悄改坏：

| 用例 | 断言 |
| --- | --- |
| `Field.type.ct` | 7 个字段、全 private、`features` 含 `F-44` |
| `Parser.h.ct` | 产出含 struct 与 function 的文档 |
| 不存在的单元 | `rc=1` 且 stdout 零字节 |

```console
$ sh test/audit/ct_audit.sh ./ct
ok   Field.type.ct: 7 fields, private, F-44 linked
ok   Parser.h.ct: a document with structs and functions
ok   a missing unit: rc=1, empty stdout
ct_audit: 3 passed, 0 failed
```

**第三条是负例**：`ct_audit` 失败时必须不产出任何东西——半截 JSON 会被下游当成
有效文档读进去。这条是唯一一个专门防「半成功」的用例。

写测试时发现一件事：三个工具脚本的权限是 `-rw-------`，**没有可执行位**，
测试里直接调用会静默失败（stderr 被重定向掉）。已加 `chmod +x`。
EOF
python3 test/docs/check-docs.py >/tmp/d.log 2>&1; echo "docs=$?"; bash tools/check.sh g6 >/tmp/g6.log 2>&1; echo "g6=$?"

## 19 SH-222 第②条已修：模型自己给字段可见性（DEV，2026-12-17）

§13 说「模型不采集字段可见性」，这直接否掉了 `ct audit` 用模型的可能。
查了根源后把它修了——**改动只有两行**：

- `emit/EntryWriter.h.ct:2068`：建 `LMP_MSTRUCT_FIELD` 行时把
  `struct_field_at(si,i)->is_pub` 放入 `t3` 槽（`"pub"` / `"private"`）；
- `emit/EmitHeader.h.ct:542`：发 `visibility` 时读 `c->t3`（空则回落 `unknown`）。

```console
$ ct build --emit-model vis.json m.ct demo/p.h.ct
[('demo_Widget', [('shown','pub'), ('hidden','private')])]
```

**`test/model/run.sh:38` 原本断言 `visibility == "unknown"`** —— 它把这个缺陷
写成了契约。不改的话，修好模型反而会被测试打红。已改为 `"private"`（夹具字段全私有）。

**这一条修完，S0 的「混合方案」少了一半负担**：`ct_audit` 可以只读模型拿可见性，
`field_visibility.py` 降为**核对工具**（保留）。

## 20 SH-222 三条全修完（DEV，2026-12-17）

- **① stdout 混流**：5 处 cc 回显在 `model_path == "-"` 时改打 stderr。
  `--emit-model - | python3 -c 'json.load(...)'` 现在直接通过；
- **② 字段可见性**：§19 已修；
- **③ 跨单元归属**：`Module::write_model` 按 `prog` 找单元并
  `EmitBoundaryCfg::set_path(units[wu].path)`——之前 `env.path` 停在最后 emit 的单元。
  修后 `demo_Widget` 的 `loc.file` 是 `demo/p.h.ct`（不是入口 `m.ct`）。

**S0 的混合方案此后可以简化**：模型本身就能给出全部要的 facts，
`tools/field_visibility.py` 降为核对工具（保留，用于对照与 S1 的独立验证）。
