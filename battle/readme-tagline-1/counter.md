# battle/readme-tagline-1 反证席（REVIEW）——B 不是标题下的第一行

- 席位：REVIEW（反证席）。基线 `baed073d`（v1.2.0）。只写本文件，不动 README / 评审 / issue / 源码。
- 立场：**不接受 B（`A modern way to write C.`）原样作为标题下第一行**。推荐 **C**（`Modern abstractions, plain C.`）；
  A 只在"与定义句成对、且禁止单行场景"时可接受；D 兜底；B 只在修正并成对时接受。
- 一句话：B 是四个候选里**语法最顺、单看最不冒犯**的一句，但它把"编译器 + 生成普通 C"讲成了
  "一种写 C 的方式"，在首屏单独出现时最容易被读成 C 的新方言或 C23 写法。

## 争点

`battle/readme-tagline-1/question.md:31` 问三件事：B 是否优于 A/C/D；若 B 胜出下一行定义怎么写；
不选 B 时选谁。本席回答第一、第三，并在 E5 给出第二的前置条件。

`battle/readme-tagline-1/question.md:23` 的硬约束可拆成四条可判定项：

| # | 约束 | 本席的判定标准 |
| --- | --- | --- |
| H-1 | 不暗示 C 超集、C 源码全兼容 | 口号单独读一遍，会不会让人问"我的 C99 能直接编吗" |
| H-2 | 不写主观比较 | 不出现 better / 优于 |
| H-3 | 能服务中文 README，不强行逐字翻译 | 中文直译是否仍指"编译器"而不是"写法/风格" |
| H-4 | 不能让读者以为是新的 C 标准 | 不出现"现代 C / 新 C / C2x"一类可被读成标准的措辞 |

核心争点不是"B 有没有错"，而是：**标题下只有一行额度时，这一行应该回答"Ct 是什么关系"还是
"你怎么写"**。B 选后者；README 的定位要求前者。

## 失效条件（什么情况下本席认输）

- **F1**：若所有出现位置都能保证下一行紧跟定义句（含 GitHub About、包描述等不可控位置也能保证），
  则 B 的"孤句"风险消失，E3-R3 降级，B 可与 C 平手。
- **F2**：若所有者明确接受"读者第一反应是 C 方言"这一代价并写入 decision，则 R1/R4 只剩风格问题。
- **F3**：若目标读者实测把 C 的 "plain C" 读成"只有 C、没有抽象"，C 的精确度优势不成立，本席改推 A。
- **F4**：若有可复核的读者测试证明 B 的回忆率/点击率显著高于 C，且 H-1…H-4 仍满足，品牌优先，本席接受 B-fix。
- **F5**：若 A 被证明能在首屏一句内同时消解"新标准"与"超集"两条风险（`docs/reviews/2026-11-30-readme-review.md:117`），
  A 的记忆点优势足以压过 C，本席改推 A。

## E1 可复制度量（客观差异，不靠语感）

```console
$ for s in 'Modern C, still C.' 'A modern way to write C.' 'Modern abstractions, plain C.' 'Modern traits, plain C.'; do
>   set -- $s
>   printf '%-32s words=%d chars=%d commas=%d\n' "$s" "$#" "$(printf %s "$s" | wc -c | tr -d ' ')" "$(printf %s "$s" | tr -cd ',' | wc -c | tr -d ' ')"
> done
Modern C, still C.               words=4 chars=18 commas=1
A modern way to write C.         words=6 chars=24 commas=0
Modern abstractions, plain C.    words=4 chars=29 commas=1
Modern traits, plain C.          words=4 chars=23 commas=1
```

```console
$ grep -n "source-to-source 编译器" README.md; grep -n "普通 C\|纯 C" README.md
6:**Ct** 是一个 **source-to-source 编译器**：把带 trait 语法的 `.ct` 源文件翻译成可读的普通 C。
30:`String` / `Str`、切片、`ref` / `out`、`Box<T>`、ADT 与 `match` 写日常代码，编译器把它们展开成纯 C。
$ grep -n "ordinary C\|plain C" README.en.md
10:readable, ordinary C with a stable naming contract, ready for the system C compiler or an existing C
33:`Box<T>`, ADTs and `match`. The compiler lowers all of it to plain C.
$ for f in README.md README.en.md; do printf '%s: "way to write" hits = %s\n' "$f" "$(grep -c 'way to write' "$f")"; done
README.md: "way to write" hits = 0
README.en.md: "way to write" hits = 0
```

读法（音节按常见切分手数，误差 ±1）：

| 候选 | 词数 | 音节≈ | 停顿 | 结构 |
| --- | ---: | ---: | --- | --- |
| A `Modern C, still C.` | 4 | 5 | 1 逗号 | 名词短语 + 名词短语，两句都落在 C |
| B `A modern way to write C.` | 6 | 7 | 0 | 冠词开头的一个散文从句，句末 write / C 双重重音 |
| C `Modern abstractions, plain C.` | 4 | 7 | 1 逗号 | 名词短语 + 名词短语，落在 C；与 A 同构 |
| C2 `Modern traits, plain C.` | 4 | 5 | 1 逗号 | 同 C，但把 abstractions 换成 traits，与 A 等长 |

两个结论：

1. **B 并不比 C 短**：B 与 C 都是约 7 音节、B 还多 2 个词；B 的"顺"来自它是完整句子，不来自它更凝练。
2. **B 的 6 个词里，`a` / `to` 是虚词，`way` 是空泛名词**；真正承载产品信息的只有 `modern` / `write` / `C`；
   其中 `way` 恰好是品类错位的来源（见 E3-R1）。

仓库自身词汇对 B 是零命中：`README.md` 与 `README.en.md` 都没有 "way to write"；而 C 候选的
"plain C" 与 `README.en.md:33` 逐字相同，"普通 C" 与 `README.md:6` 相同。

## E2 事实锚点（含不利于本席的几条）

| 事实 | 位置 | 对本席的用途 |
| --- | --- | --- |
| 标题已经是 `Ct — C with Traits 编译器` | `README.md:2` | 标题已承担 trait + 编译器，本席"B 缺 trait"的论据要降级 |
| 写的是 `.ct` 源文件，产物是"可读的普通 C" | `README.md:6` | B 的 "write C" 宾语错位；C 的 "plain C" 与正文同词 |
| 编译器把 trait 代码"展开成纯 C" | `README.md:30` | 同上，产物事实在正文里已说死 |
| v1.0 起不再自称 C 超集 | `README.md:9`（续至 `:10`）、`README.md:242` | B 的 "write C" 与 A 的 "still C" 同属源码兼容暗示，B 不比 A 安全到哪去 |
| 英文镜像首页写 "ordinary C"，§1 写 "lower … to plain C" | `README.en.md:10`、`README.en.md:33` | C 的措辞是仓库自己的英文，B 不是 |
| Ct 的源文件后缀是 `.ct` | `docs/glossary.md:30` | "write C" 与术语表冲突 |
| 项目画像："Ct —— *C with Traits* 到纯 C 的 source-to-source 编译器" | `AGENTS.md:606` | 仓库的标准一句话里没有 "way" 这个品类 |
| A 作为副标题 8/10，但作为无下一句的首句 5/10；两条风险是 "Modern C" 歧义与 "still C" 超集暗示 | `docs/reviews/2026-11-30-readme-review.md:112`、`:115`、`:117` | A 的强项是节奏，不是无歧义 |
| review 原话："不要把口号单独留在首屏" | `docs/reviews/2026-11-30-readme-review.md:142` | B 最依赖"下一句"，而它最可能单独出现 |
| review 承认 B"语法通顺，但仍需下一句解释 Ct 是什么"，并把 C 列为"最精确" | `docs/reviews/2026-11-30-readme-review.md:166`、`:167` | 这是**不利于本席**的一条：B 的可读性是真的 |
| review 推荐排序：A、C、B | `docs/reviews/2026-11-30-readme-review.md:173` | 本席把 C 提到第一，需要额外理由（见 E4.3） |
| 用户偏好 B | `battle/readme-tagline-1/question.md:17` | **不利于本席**：反证席不能把偏好当零分，只能要求它付条件 |

**不利于本席的三条，先认下来**：

1. `README.md:2` 的标题已经给了 trait 与"编译器"，所以"B 缺 trait"只在 B 需要单独承担定位时才成立；
   若强制成对，这条降级为次要。
2. `docs/reviews/2026-11-30-readme-review.md:166` 承认 B 语法通顺；B 确实是四句里唯一完整的句子。
3. `battle/readme-tagline-1/question.md:17` 的用户偏好是真实约束；反证席的目标是让偏好付代价、而不是无视它。

## E3 B 的具体风险（R1–R7）

### R1 品类错位：`way` 回答"怎么写"，标题回答"是什么"

`README.md:2` 说"编译器"，B 说"一种方式"。两行并列时，读者拿到两个不同品类：一个是产品（编译器），
一个是方法（way）。中文更明显——"用现代方式写 C"是**写法**，不是**工具**。
`AGENTS.md:606` 的标准一句话用的是"source-to-source 编译器"，不是"way"。

### R2 动词宾语错位：Ct 写的是 `.ct`，不是 C

`README.md:6` 的事实是"把带 trait 语法的 `.ct` 源文件翻译成……普通 C"；`docs/glossary.md:30` 记源文件后缀
`.ct`。B 的 "write C" 把源语言写成 C，与这两处事实差一层。
A 的 "still C" 还可以被下一句限定成"生态/ABI/生成物仍是 C"（`docs/reviews/2026-11-30-readme-review.md:137`），
B 的 "write" 不行：**动词的宾语就是源语言**，改限定等于改句子。这是 B 比 A 更难修的地方。

### R3 孤句风险：B 是四个候选里最依赖下一句的

`battle/readme-tagline-1/question.md:9` 说口号"不承担完整定义"；`docs/reviews/2026-11-30-readme-review.md:142`
说"不要把口号单独留在首屏"。B 一旦单独出现（首屏、About、包描述、搜索结果摘要），"way"与"write C"
没有任何上下文纠正，直接落到 R1/R4。

### R4 方言/新标准误读：正好撞 H-1 与 H-4

"A modern way to write C" 是"新方言 / 新写法 / 新工具"的标准句式；读者自然会问："这是不是 C 超集？
是不是 C2x 的一种写法？" 这与 `README.md:9` 的不超集声明、`README.md:242` 的兼容承诺冲突。
A 有同样风险但至少留了 "still C" 可被定义句救；C 直接用 "plain C" 把答案放在句子里；B 两者都没有。

### R5 信息密度最低：唯一内容词讲的是"写"，不是"得到"

B 的内容词是 `modern` / `write` / `C`：没有 trait（标题有，可降级）、没有生成物、没有 ABI、没有渐进。
C 的 "plain C" 一句话给了产物；A 的 "still C" 给了生态延续。B 给的是动作，不是结果。
对一个 source-to-source 编译器，"你得到什么"比"你怎么写"更接近定位。

### R6 节奏：B 是散文节奏，不是品牌节奏

E1 的数据：B 6 词 7 音节 0 停顿，冠词开头，句末 `write` 与 `C` 两个重音相撞；A/C 都是"逗号 + 名词短语 +
落在 C 上"的品牌节奏。B 读起来像半句话（"A modern way to write C … is to use Ct"），这就是
`battle/readme-tagline-1/question.md:18` 说 C"不如 A/B 有节奏"的直觉来源——但数据上 C 与 B 同为 7 音节，
C 反而保留了 A 的停顿结构（E4.3）。

### R7 中文语境：直译会漂移成"风格指南"

`README.md:4` 是中文 README，正文 normative（`README.en.md:6` 也这么写）。B 的直译"用现代方式写 C"
在中文里最自然的读法是"C 的现代写法 / C23 写法指南"，而不是"一个编译器"；它也不呼应正文的"普通 C"
（`README.md:6`）。C 的直译"现代抽象，普通 C"直接复用正文词，读者不需要二次翻译。

### 但 B 的优势是真的，本席不抹掉

1. **语法最完整**：四个候选里只有 B 是一个完整句子（`docs/reviews/2026-11-30-readme-review.md:166`）。
2. **规避了 A 的两条具体风险**：没有 "Modern C" 的标准歧义，没有 "still C" 的超集暗示（`docs/reviews/2026-11-30-readme-review.md:117`）。
3. **完全不碰主观比较**：满足 `battle/readme-tagline-1/question.md:25`，比 A 的"modern"更干净。
4. **用户视角**：动词是 write，比 A/C 的"抽象/编译器"更亲切。
5. **中文直译通顺**，不需要硬译。

回应：这五条加起来是"不冒犯、不错误、不费解"，不是"说清 Ct 是什么"。B 的得分全在**语气**，
失分全在**定位**；battle 要选的是一句既吸引又不误导的话，语气不能单独胜出。

## E4 反例句与 A/C/D 对比

### 4.1 反例句（把 B 放回真实场景）

| # | 场景 | 读者看到 | 会读成 | 与仓库事实的冲突 |
| --- | --- | --- | --- | --- |
| 1 | GitHub About / 搜索结果，只有一句 | `A modern way to write C.` | C 的新方言、新写法 | `README.md:9` 不超集；`docs/glossary.md:30` 源文件是 .ct |
| 2 | 中文首屏直译 | `用现代方式写 C` | C23 / 现代 C 写法指南 | `README.md:6` 是编译器，不是写法 |
| 3 | 类比 TypeScript | `A modern way to write C`，读者自动补 "like TS for JS" | C 的超集 | 超集正是 `README.md:9` 明确否认的 |
| 4 | 贴给 clang-tidy / C23 迁移工具当 About | `A modern way to write C.` | 完全成立 | 反过来证明这句话不专属 Ct |
| 5 | 问一位 C 程序员"Ct 是什么"，答 B | `A modern way to write C.` | "那我的 C99 代码能直接编？" | 不能；这正是文档要澄清的第一个问题 |
| 6 | 团队周会转述 | "又一个 C 方言" | 先观望 | 与"渐进接入、C ABI、生成普通 C"的卖点相反 |

一句话反例：

- 若 B 成立，则 "**Clang-Tidy：A modern way to write C**" 也成立——它不编译、不生成 C、没有 trait。
  一个能贴到任何 C 工具上的句子，承担不了 Ct 的定位。
- B 说 "write C"，`README.md:6` 说写的是 `.ct`；两句不能同时为真。
- B 的 7 个音节里，`a` / `to` / `way` 三个词不提供产品信息；A 用 5 个音节说了两件事。
- 把 B 单独给陌生读者，他问的是"这是新方言吗"；把 C 单独给他，他问的是"抽象怎么落到普通 C"——
  后者才是这个项目要回答的问题。

### 4.2 与 A/C/D 对比表

| 维度 | A `Modern C, still C.` | B `A modern way to write C.` | C `Modern abstractions, plain C.` | D 无口号 |
| --- | --- | --- | --- | --- |
| 词/音节/停顿 | 4 / 5 / 逗号 | 6 / 7 / 无 | 4 / 7 / 逗号 | — |
| 第一反应品类 | 新 C 标准、现代 C 写法 | 新写法、方言、工具 | 抽象 → 普通 C 的编译器 | 只读到标题"编译器" |
| 与 C 的关系 | "仍是 C"（生态，但易读成源码兼容） | "写 C"（与 .ct 冲突） | "产物是普通 C"（与正文同词） | 未表态 |
| trait/能力信息 | 靠标题与定义句 | 无 | "abstractions" 粗覆盖 trait/泛型/ADT | 标题已给 |
| 超集/新标准风险（H-1/H-4） | 中高（review 自己列的 117/118） | 中（way → 方言） | 低（plain C 指产物） | 零 |
| 中文直译 | 现代 C，仍是 C（歧义） | 用现代方式写 C（像风格指南） | 现代抽象，普通 C（同词） | — |
| 单独出现的兜底 | 中（still C 至少给生态） | 低（只剩方言暗示） | 高（把产物说了） | 高 |
| 记忆点 | 高（`docs/reviews/2026-11-30-readme-review.md:112`：8/10） | 中低（像半句） | 中高（对仗；review 称"最精确"） | 低 |
| review 排序 | 1 | 3 | 2 | 未评 |

### 4.3 为什么本席把 C 排在 A 前，又不接受"B 比 C 有节奏"

- **C 与 A 同构**：4 词、1 逗号、两个名词短语、重音落在 C。C 多出来的长度是 "abstractions" 的 3 个音节，
  换来"抽象 / 普通"的对照；不是"没节奏"，是"节奏更重"。
- **C 与 B 同长**：都是约 7 音节。说"C 不如 B 有节奏"在数据上不成立；真实差异是 B 更像口语、C 更像铭文。
- **A 的问题不在节奏，在定义额度**：若选 A，下一行必须同时辟谣"不是新标准"（review 117）与"不是超集"（review 118），
  一句定义的额度被吃掉一半；C 把这两件事在口号里就答了（plain C 是产物，不是语言承诺），
  下一行可以只讲产品。这是本席把 C 提到第一的额外理由（回应 E2 的"不利于本席"）。
- 若团队更看重记忆点、且愿意承担 A 的两条风险并用定义句消解，A 仍是可接受的第二选择——本席不反对 A，
  只反对"B 更安全所以选 B"这一条推理。

## E5 可接受的 B 修正版、条件与推荐

### 5.1 两档修正（都保留 B 的 user voice）

**B-fix-1（最小成对，保留原句）**

```text
> A modern way to write C.

Ct 把 trait / impl、泛型、ADT / match、String / Str、Box / Vec / Map、Result / ? 带到 C 上，
再编译成可读的普通 C；保留 C ABI，可渐进接入。
```

成立条件：B 与定义句在同一首屏块内**相邻**（不隔版本行、TOC、代码块），且定义句必须出现
"`.ct`（或 Ct 源文件）"与"普通 C"两个事实。若定义句只能放 §1，则 B 不得单独留在首屏
（`docs/reviews/2026-11-30-readme-review.md:142`）。

**B-fix-2（单行修正，保留 way 并补输出）**

```text
A modern way to write C — plain C comes out.
```

更短的两拍版：

```text
A modern way to write C. Plain C out.
```

两版都补上了"产物"这个缺失事实，但**都没有修掉 "write C" 的源语言错位**（E3-R2），所以仍需 B-fix-1 的成对条件；
它们只是把 B 从"缺输出"降到"源语言仍不精确"。

### 5.2 接受 B 的五个条件（缺一即回退 C）

| # | 条件 | 判据 |
| --- | --- | --- |
| CB-1 | 位置：B 只能"标题下 + 下一行定义句"，或"定义句之后的品牌句" | 首屏内 B 的相邻行必须含定义；不得成为首屏唯一一句 |
| CB-2 | 定义句义务：同一句写清"写 `.ct`/源文件"与"生成普通 C" | 定义句里两词都在；不得让 "write C" 被读成源码兼容 |
| CB-3 | 单行场景禁用：GitHub About、包描述、文档索引、社交预览一律用 C 或 D | 全仓 grep 该句，只允许 README 首屏且成对出现 |
| CB-4 | 不许为配合口号改事实 | `README.md:9`、`README.md:242` 的"不自称 C 超集"不得删除或弱化 |
| CB-5 | 双份同改 | `README.en.md:2` 是 informative mirror，同轮同结构；中文 normative（`README.en.md:6`） |

### 5.3 本席推荐排序

1. **C `Modern abstractions, plain C.`（首选）**——唯一同时满足 H-1/H-4、与正文同词、保留 A 的停顿结构、
   中文直译不漂移的候选。条件：与一句定义成对（`docs/reviews/2026-11-30-readme-review.md:150`）；
   现有 `README.md:6` 已经是那句定义，不需要新造事实。
2. **A `Modern C, still C.`（次选）**——记忆点最高；但"Modern C"的标准歧义与"still C"的超集暗示是 review 自列的
   两条风险（`docs/reviews/2026-11-30-readme-review.md:117`），必须由下一句在首屏内消解，且单行场景不得使用。
3. **D 无口号（兜底）**——零误读；`README.md:2` 的标题已承担定义，D 只丢钩子、不丢信息。比 B 原样安全。
4. **B 原样——不接受**；若所有者坚持，只接受 B-fix-1/2 + CB-1…CB-5。

### 5.4 一个可选的收紧（不是新候选，是 C 的变体）

若希望口号里出现 trait、又保留 C 的节奏：`Modern traits, plain C.`（4 词 5 音节 1 逗号，与 A 等长）。
它比 C 更贴 `README.md:2` 的标题，但覆盖面从"泛型/ADT/String"收窄到 trait；是否采用取决于
"口号是否必须自己承担 trait 信息"——在标题已给 trait 的前提下，本席仍首选 C。

### 5.5 对主张书的直接回应（读完 `claim.md` 后）

主张书（`battle/readme-tagline-1/claim.md:158`）的结论是"B 胜出，条件是 B + 定义句成对落地"。
本席不否认它把条件写清了；争的是条件是否成立、以及 B 是否只是"泛"。

1. **"泛"还是"假"：主张书把 B 分错了类。** `battle/readme-tagline-1/claim.md:58` 说 B 单独出现最坏是"泛"，
   `:60` 把风险分成"泛=注意力 / 假=可信度"。但 "write C" 是一条关于**源语言**的断言，`README.md:6` 与
   `docs/glossary.md:30` 都说源文件是 `.ct`。B 的"假"不在兼容性（它没说"C 全集都能编"），而在"你写的是 C"
   这句听起来太像常识，读者不会去查。主张书给 B 的 C-1 打"● 无断言"（`battle/readme-tagline-1/claim.md:78`），
   只在对 "write C" 作最宽松读法时成立；A 的 "still C" 至少留了一个可被限定成"生态/ABI"的 "still"，
   B 的 "write" 没有这个退路（E3-R2）。
2. **"让出定义位置"依赖一个题面没有保证的编辑动作。** `battle/readme-tagline-1/claim.md:33`–`:38` 把 B 的价值
   一半押在"下一行定义"上，`battle/readme-tagline-1/claim.md:168` 自己把"首屏只放一句"列为 F1。
   但 `battle/readme-tagline-1/question.md:26` 只说"**可**与下一行定义配合"，`battle/readme-tagline-1/question.md:9`
   把完整定义放 §1——"可"不是"必须"，§1 也不在首屏。A/C 不依赖这个动作。
3. **"C 把定义句的活干完"是风格判断，不是缺陷。** `battle/readme-tagline-1/claim.md:163` 认为 C 预支定义、
   下一行只能重复；但定义句可以**细化**（"普通 C" → 生成物 / ABI / 渐进），不是复述。反过来，B 让出的那一行
   必须同时完成"辟谣 + 定义"，一句额度不够（`docs/reviews/2026-11-30-readme-review.md:117`、`:118`）；
   C 让出的那一行可以只讲产品。
4. **两席的距离只剩两条可判事实。** 主张书自认的 W-1/W-3/W-4/W-5（`battle/readme-tagline-1/claim.md:94`、
   `:96`、`:97`、`:98`）就是本席的 R1/R2/R5/R6，其缓解全部落在"定义句同一句"（CB-1/CB-2）。所以：
   - 定义句是否被保证——本席读题面为"不保证"（`battle/readme-tagline-1/question.md:26` 的"可"）；
   - "write C" 是否算假陈述——本席判"算"（`README.md:6`）。
   裁判若两条都判主张席赢，本席接受 B-fix；否则 B 原样不成立。

**再认一条不利于本席的**：`battle/readme-tagline-1/claim.md:67` 说 "abstractions" 对 C 用户是负资产
（抽象常被读成开销/魔法）。这条本席接受，是 C 的真实成本；若裁判采纳，C 的最小修正不是回到 B，
而是 `Modern traits, plain C.`（4 词 5 音节，与 A 等长，与标题 `README.md:2` 同词），它同时回应
"缺 trait"与"abstraction 负资产"两条批评。这也说明：B 的"缺 trait"不是不能解，解的方向是**加信息**，不是减信息。

## 结论

- **B 不是坏口号，是一句不精确且不可单独兜底的口号**：语法最顺、最不冒犯，但把"编译器/产物"讲成"写 C 的方式"，
  单独出现时最容易被读成新方言/新标准；这正好撞上 `battle/readme-tagline-1/question.md:23` 的硬约束。
- **推荐 C**：`Modern abstractions, plain C.`——产物事实与正文同词，无标准/超集歧义，中文直译不漂移，
  且保留了 A 的逗号与落点节奏。若 "abstractions" 的 C 用户负资产（`battle/readme-tagline-1/claim.md:67`）
  被裁判采纳，用 C 的收紧变体 `Modern traits, plain C.`，仍属 C、不回到 B。A 次选（必须成对、禁单行），
  D 兜底，B 原样不接受。
- **与主张席的真正分歧只有两条**：定义句是否被题面保证（"可" vs "必须"），以及 "write C" 是否算假陈述。
  两条都判主张席赢，本席接受 B-fix；否则 B 原样不成立。
- **若所有者坚持 B**：用 B-fix-1（成对）或 B-fix-2（补输出）+ CB-1…CB-5；同时接受"首屏多一行、定义句更重"的代价。
- 一句话判据：把口号单独给一个没读过 README 的 C 程序员看，问他"这是什么"。C 的答案落在"编译器/产物"，
  B 的答案落在"新写法/方言"——这就是本席不接受 B 的全部理由。
