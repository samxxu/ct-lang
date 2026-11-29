# battle/readme-tagline-1 主张席（REQ）

- 立场：**B `A modern way to write C.` 是 README 标题下最合适的一行口号**；但这是**条件成立**的结论——
  B 必须与紧随其后的一句定义成对出现。单独放一句 B、后面不接定义，不在本席主张范围内。
- 依据：README 首屏现状（`README.md:1`）、评审 §1.5–§1.7（`docs/reviews/2026-11-30-readme-review.md:110`）、
  `check-docs` 的机械约束（`test/docs/check-docs.py:559`）。
- 范围：只主张首屏两行（口号 + 定义）与英文镜像的同位两行；不主张改 §1 正文、§8 兼容口径、
  版本行最终位置与排版细节（后者归 EDITOR）。本席**不改 README**。
- 读取基线：HEAD `5d32431b`。本席取证时工作树只有一处非本席改动 `lib/core/Str.shim.h`；取证后
  `docs/language-spec.md` / `docs/tutorial.md` 又被其他席位改动，与本席无关，也未纳入本席输出。
- 轮次：首轮主张书（T2）。

## 0. 争点与判据（C-1…C-6，供裁判逐条判）

争点：标题下第一行口号，A / B / C / D 四选一；若选 B，下一行定义怎么写才不空泛。

| ID | 判据（`question.md` 硬约束的逐条化） | 本席的核对方式 |
| --- | --- | --- |
| C-1 | 不暗示 C 超集、C 源码全兼容、内存安全，也不让读者以为是新的 C 标准 | 首屏 8 行内不出现 `超集 / superset / 内存安全 / memory-safe`；口号本身不含任何兼容性或安全断言 |
| C-2 | 不写主观比较（“更好”一类） | 口号与定义句不出现比较级、不出现“更好 / 替代 C” |
| C-3 | 能同时服务中文 README（中文正文解释，不强行逐字翻译） | 口号为英文品牌句，定义句为中文；中文可自然说出，不需先翻译英文再理解 |
| C-4 | 与下一行定义分工，不要求口号讲完所有卖点 | 定义句**同一句**里能放下“trait / 普通 C / C ABI / 渐进”四件事，且不显拥挤 |
| C-5 | 保留普通 C、C ABI、渐进接入的定位 | 四件事在“口号 + 定义句”两行内至少各出现一次；§8 的兼容口径不动（`README.md:242`） |
| C-6 | 品牌记忆点：短、可复述、**被单独引用时不产生假陈述** | 口号单独出现在徽章/幻灯片/issue 标题时，最坏后果是“泛”还是“假” |

> 判定口径说明：C-1 是硬约束，权重高于 C-6。理由见 §1 理由二与 §2 表尾。

## 1. B 的三条最强理由

### 理由一：B 是唯一不与定义句抢活的口号——标题 / 口号 / 定义三级分工成立

标题已经给了身份：`README.md:2` 是 `# Ct — C with Traits 编译器`。首屏缺的不是定义，是钩子。

- **C 自带一份压缩定义**（“现代抽象 + 普通 C”），下一行只能重复或补充，读者连读两句定义；
- **A 自带一个需要当场澄清的断言**（`still C`），下一行被迫先做否定（“不是超集”），首屏以纠错开场；
- **B 的信息量最低**，正是一行钩子应有的信息量；提问“什么方式？”由定义句回答。

评审自己的结论是“口号必须‘口号 + 一句定义’成对出现”（`docs/reviews/2026-11-30-readme-review.md:150`）。
B 是四者中最贴合这个格式的：它把定义的位置完整让出来，而 A/C 都在句内预支了定义。

代价也要说清：B 单独出现时几乎不传递信息。本席接受这一点，并把它写成失效条件（§5 F1），
而不是假装 B 单独也够用。

### 理由二：把“现代”放在写法上，而不是放在 C 的身份上——误读面最小

评审列了 A 的两处读法风险（`docs/reviews/2026-11-30-readme-review.md:117`、`:118`）：

1. `Modern C` 可被读成 C11 / C17 / C23，以为这是新的 C 标准；
2. `still C` 可被读成“C 源码全兼容”，即可被读成超集。

本仓库自己就用 C99 / C11 指标准（`README.md:240`），`modern C` 的词汇空间**在本仓库内**已被占用；
而 B 的 `modern` 修饰的是 `way`，受事是“写法”，不是语言。C 本身在句中没有被评价。

更关键的是**口号会被单独引用**（徽章、幻灯片、issue 标题、别人转述）。脱离上下文时：

- A 的 `still C` 带着超集读法出厂，而 §8 明文“不再自称 C 超集”（`README.md:242`）——首屏与 §8 自相矛盾，
  而这种矛盾**门禁抓不到**：`check-docs` 只校验 `ct-compat` 标记与短语（`test/docs/check-docs.py:1406`），
  不校验口号的语义；
- B 被单独引用时最坏结果是“泛”，不会变成一句假陈述。

风险类型不同：泛的代价是注意力，假的代价是可信度。在一个把“不超集”写成兼容承诺的项目里，后者不可接受。

### 理由三：对 C 用户，B 把 C 放在宾语位——是“多一种写法”，不是“另一个 C”

B 的句法是：主语省略（就是读者），谓语 `write`，宾语 `C`。C 程序员被放在作者位，Ct 是方式，不是替代物。

- A 的 `Modern C` 把 C 本身标成需要现代化的对象（哪怕 `still C` 在补救）；
- C 的 `abstractions` 对 C 用户是历史负资产词（抽象常等于开销/魔法），评审也说它“不如 A/B 有节奏”
  （`docs/reviews/2026-11-30-readme-review.md:167`）；
- B 的“写 C”与产物“普通 C”、接入“一个文件”是同一条动作链：**写 → 编译 → 交付普通 C → 保留 ABI → 渐进**。
  定义句顺着这条链写，不需要转折；A 的 `still C` 是状态断言，要接 ABI/渐进必须再解释“still 指什么”，多一层。

中文侧同样成立：B 可自然说成“用现代的方式写 C”，中文读者不需要先翻译英文再理解，满足 C-3。

## 2. A / B / C / D 对比

| 判据 | A `Modern C, still C.` | B `A modern way to write C.` | C `Modern abstractions, plain C.` | D 不放口号 |
| --- | --- | --- | --- | --- |
| C-1 不误读 | ○ 两处读法风险评审自认（`:117`、`:118`） | ● 无断言，无兼容/安全语义 | ● `plain C` 说的是产物，不碰输入兼容 | ● 无断言 |
| C-2 无比较 | ◐ 非比较，但 `still` 带辩护语气 | ● 只给“写法”加时间形容词，不评价 C 本身 | ● 无比较 | ● 无比较 |
| C-3 中文适配 | ◐ 直译“现代 C，仍然是 C”同义反复 | ● “用现代的方式写 C”自然 | ◐ “现代抽象，普通 C”可译但偏术语 | ○ 无内容可译 |
| C-4 与定义句分工 | ○ 自带断言，定义句先做澄清 | ● 信息最低，定义句有完整位置 | ○ 本身是压缩定义，定义句重复 | ● 不抢话，但也没钩子 |
| C-5 普通 C / ABI / 渐进 | ◐ `still C` 可引申，但需解释 | ● 由定义句一句讲完，链条顺 | ● `plain C` 直给产物，缺 ABI 与渐进 | ○ 全靠 §1 |
| C-6 记忆点 / 可复述 | ● 最短、对仗、有转折，最强 | ◐ 自然但平铺，无转折 | ◐ 精确但无动词 | ○ 零 |
| 单独出现时的下限 | ◐ 需当场澄清 | ◐ 泛 | ● 准，但读者读不到“给谁用” | ○ 只剩标题 |
| 综合（本席判定） | C-6 最强，C-1 有硬伤 | **C-1～C-5 全过，C-6 中等** | C-1/C-5 强，C-4/C-6 弱 | 安全但零收益 |

表尾说明：C-6 权重低于 C-1。若只看记忆点，A 胜；但 C-1 是硬约束，A 要靠下一行纠错才达标，
B 不需要纠错就达标。这就是本席判定 B 胜的根据。

## 3. B 的弱点（本席自认，不藏）

| # | 弱点 | 后果 | 缓解 / 本席是否接受 |
| --- | --- | --- | --- |
| W-1 | **偏泛**：任何 C 工具（格式化器、linter、构建系统、IDE 插件、跨语言转译器）都能用这句 | 单看口号，读者不知道这是编译器，更不知道有 trait | 定义句必须在**同一句**里给出 trait、普通 C、C ABI、渐进四件事；若落地时删掉定义句，本席主张自动失效（F1） |
| W-2 | `modern` 是无从证伪的营销词，且与 C 标准词汇（C99/C11）撞车 | 少数读者仍可能先想到“又一个现代 C” | `a way to` 把 modern 绑定到写法；定义句用“普通 C”锚定产物，全文不出现 `modern C` 这个搭配 |
| W-3 | `way` 可被读成风格指南、构建工具或编辑器插件 | 读者可能带着错误预期往下读 | 定义句第二个分句“编译成可读的普通 C”立刻表明这是编译器；首屏无需再解释 |
| W-4 | 口号里没有 `trait`，而 trait 是项目名与核心卖点 | 单看口号，Ct 与标题 `C with Traits` 的联系没被强化 | 标题已承担 trait 信息，口号不重复标题属分工；定义句第二行补 trait |
| W-5 | 记忆点弱于 A：A 有对仗与 `still` 的转折，B 是平铺陈述 | 首次阅读的“记住率”可能低于 A | 承认。用动作感（写 C）与第二行的节奏补；若 owner 更看重“一句成篇”，改推 A（F1） |
| W-6 | 撞句：`a modern way to write X` 是常见句式 | 搜索独特性低，品牌辨识靠重复使用而非句式独创 | 接受。品牌句的价值在长期一致使用，不在句式的独创性 |
| W-7 | 英文句对中文读者少一层触点 | 中文读者可能跳过这行 | 所有英文候选共有此问题；中文定义句承担解释，符合 C-3“不强行逐字翻译” |

诚实结论：**W-1 是真实缺陷，且只能靠定义句治**。B 不是“更好的口号”，而是“唯一不给首屏添新断言的钩子”；
它的价值一半在句内，一半在它让出来的那一行。

## 4. 建议文案：B + 下一行定义

### 4.1 中文 README（`README.md` 首屏）

```text
![Ct logo](docs/assets/ct-logo.png)
# Ct — C with Traits 编译器

> **A modern way to write C.**

Ct 让你用 trait / impl、泛型、ADT / match、`String` / `Str`、所有权句柄与 `Result` / `?` 写 C，
再编译成可读的普通 C；保留 C ABI，可从一个文件渐进接入。

> **v1.2.0** · 中文 · [English](README.en.md)
```

### 4.2 英文镜像（`README.en.md` 首屏）

```text
# Ct — the C with Traits compiler

> **A modern way to write C.**

Ct lets you write C with traits, generics, ADTs / match, strings and ownership handles — compiled to
readable ordinary C, with the C ABI intact and adoption one file at a time.
```

### 4.3 这样写的理由（逐点可核对）

1. **第一行只做钩子**：6 个词，零断言。没有“超集”“兼容”“安全”“更好”一类词。
2. **第二行同一句给四个事实**：trait（名字）、普通 C（产物）、C ABI（互操作）、一个文件（渐进）；
   顺序照动作链“写 → 编译 → 交付 → 接入”，不堆能力清单。以 `Ct` 作主语（“Ct 让你…写 C”），
   既接住第一行的 `write C`，也避免无主语的祈使句被读成操作说明。
3. **第二行不出现边界词**：超集/内存安全的澄清留在 §1.2 或 §8（评审 §1.3 的位置映射；§1.2 是评审建议的
   新小节，未落地前以 §8 为准）。
   把首屏 L9–10 的“不再自称 C 超集”移走**不会**让 DOC-76 变红：该检查只要求 README 全文中仍有
   `不再自称 C 超集` 这句（`test/docs/check-docs.py:1406`），而 §8 已有一处（`README.md:242`）；
   落地时必须保留 §8 那句与 `ct-compat` 标记。
4. **不做比较**：不写“更好”“替代”“更现代”，只陈述你能怎么写、产物是什么。
5. **版本行下移到定义句之后**：语言/版本切换属元数据，不该插在口号与定义之间；DOC-106 只要求切换行
   在前 20 行内（`test/docs/check-docs.py:2229`），下移安全。若作者坚持版本行留在标题正下方，
   改为“版本行 → 口号 → 定义”，**口号与定义仍必须相邻**，这是本席主张的硬条件。
6. **中英各自成句**，不逐字对译；英文句不出现 `superset` 一类词，中文句不出现“超集”以外的兼容表述。

### 4.4 与 README 既有改写的衔接（口径，不是改稿）

- 现 L6–10 的 source-to-source 摘要在落地时按评审 §1.1 压缩；否则首屏会同时出现“口号 + 定义 +
  三条实现细节 + 超集声明”，B 的钩子作用被淹掉。
- README 的实际编辑属 DOC-101 / DOC-103 的负责席位，本席只给两行文案与位置；两份 README 同批改，
  避免中英首屏不同步。

## 5. 结论

**B 胜出，条件是“B + 定义句”成对落地。** 分三句：

1. B 是四者中唯一在“不误读”（C-1）下还能当钩子的候选：它不预支定义，也不预支兼容性断言；
2. A 的记忆点真实且最强，但以 C-1 为代价，而它的高分本来就借了定义句（评审 `:127`–`:139`）；
   两者都要定义句时，A 还多背一个需要澄清的断言；
3. C 最精确，适合当 §1 的小标题或第二行备选，不适合当标题下第一行（它把定义句的活干完了）；
   D 不解决首屏仍是实现摘要的问题（`README.md:6`）。

**失效条件（供反证席直接攻击）。** 下列任一条成立，本席主张不成立或需改推：

- **F1**：owner 决定首屏只放一句、后面不接定义 → B 失效，改推 A（记忆点）或 C（准确）。
- **F2**：首屏必须一行内同时给出 trait + 普通 C + ABI → B 失效，改推 C 或长句。
- **F3**：出现实测（用户测试 / issue）证明“a modern way”被读成风格指南或构建工具的比例，
  高于“still C”被读成超集的比例 → B 的相对优势消失。
- **F4**：中英品牌句被要求逐字对应 → B 需另译中文口号，C-3 / C-6 重新计分。

**生效范围。** 只覆盖 `README.md` 与 `README.en.md` 首屏两行及英文镜像同位；不覆盖 §1、§8、
DOC-101 的行数口径、版本行最终位置。范围外不得引用本结论。

**提请裁判判定的三件事。** ①C-1～C-6 是否如本席所述；②§4 两行是否满足 C-4/C-5；③F1–F4 是否成立。

## E1 — 证据：命令与原始输出

基线 HEAD `5d32431b`；均在仓库根目录执行，输出原样粘贴（未改行、未摘要）。取证时工作树只有
`lib/core/Str.shim.h` 一处非本席改动；此后 `docs/language-spec.md` / `docs/tutorial.md` 被其他席位
改动，复跑 `check-docs` 的计数可能与下方不同，但本席证据的时点见本条。

```console
$ sed -n '1,12p' README.md
![Ct logo](docs/assets/ct-logo.png)
# Ct — C with Traits 编译器

> **v1.2.0** · 中文 · [English](README.en.md)

**Ct** 是一个 **source-to-source 编译器**：把带 trait 语法的 `.ct` 源文件翻译成可读的普通 C。
vtable、`_self` 强转与清理样板由编译器生成，生成物命名契约稳定，可直接交给系统 C 编译器，也能和
已有 C 库对接。`ct build` 默认以 `--check-level=error` 跑静态类型检查，有发现即在写产物前失败；
显式 `--check-level=warn` 只报 `warning:`，`--check-level=off` 才静默。Ct 自 v1.0 起**不再自称
C 超集**：C 的表达式、语句与类型核心仍按原语法透传，但不再承诺 C 全集。
```

```console
$ grep -n "C99\|C11\|C17\|C23" README.md README.en.md
README.md:240:- **当前版本**：v1.2.0。平台：Linux 与 macOS 可从源码构建（C99 编译器；`atomic` 需要 C11；包管理
README.en.md:241:- **Current version**: v1.2.0. Linux and macOS build from source (C99; `atomic` needs C11; `git` for
```

```console
$ grep -rn "modern\|Modern" README.md README.en.md docs/language-spec.md docs/tutorial.md; echo "exit=$?"
exit=1
```

```console
$ grep -n "superset\|超集" README.md README.en.md
README.md:10:C 超集**：C 的表达式、语句与类型核心仍按原语法透传，但不再承诺 C 全集。
README.md:12:<!-- ct-compat: not-c-superset claim=v1.0-not-c-superset spec=1.2 -->
README.md:242:- **兼容承诺**：v1.0 起不再自称 C 超集；C 核心按原语法透传，但函数式宏、strict 边界下的
README.en.md:13:Since v1.0 Ct **no longer claims to be a C superset**: the C core still passes through, but the full C
README.en.md:243:- **Compatibility promise**: Ct no longer claims to be a C superset; functional macros, strict-boundary
```

```console
$ wc -l README.md README.en.md
     276 README.md
     277 README.en.md
```

```console
$ grep -n "def resolve_fragment\|def switch_line_ok\|def english_structure_issues\|def english_pair_issues\|def file_line_count" test/docs/check-docs.py
553:def file_line_count(path):
559:def resolve_fragment(path, fragment):
2229:def switch_line_ok(text, basename, hint):
2251:def english_pair_issues(rel, text, zh_rel, zh_text):
2267:def english_structure_issues(rel, text, zh_text):
```

```console
$ python3 test/docs/check-docs.py 2>&1 | tail -5; echo "exit=${PIPESTATUS[0]}"
spec pin: skipped (spec not found)
check-docs: OK (4142 relative links in 504 files, 2121 fragment(s) in 892 Markdown files, v1.2.0, 8 hard gates, 73 phase status, 8 适用版本 header(s), 2 superseded link(s), 26 signoff(s), 12 briefing item(s), 34 J-6 row(s), 39 stability row(s), 3 compat marker(s), 20 capability row(s), 0 bare CT + 0 bare ct in 98 active file(s), 4 README snippet source(s), 125/125 outline entr(ies), 3 spec line anchor(s) in 3 ledger entr(ies), 47 diagnostic code(s), 638 EN link(s) in 24 English mirror(s))
design window: ok (73/12)
exit=0
```

```console
$ grep -n "g4-size" docs/planning/docs-ia-scan.md
22:| 长度 | README 目标 ≤260（DOC-101）；tutorial 见 DOC-102；其余按 G4 的「单份 ≤300 行」口径。本仓 `tools/check.sh` 里**没有** `g4-size` 的实现，所以长度超标不产生门禁红，只作为待拆候选登记 |
```

## E2 — 证据：锚点（一条不利于己方）

支持本席：

| 锚点 | 内容 | 用来支持 |
| --- | --- | --- |
| `README.md:2` | 标题 `# Ct — C with Traits 编译器` | 身份已由标题承担，口号不必重复定义 |
| `README.md:6` | 首屏第一段是 `source-to-source` 实现摘要 | D 的现状：不解决首屏问题 |
| `README.md:240` | 用 C99 / C11 指 C 标准 | `modern C` 在本仓库有现成歧义土壤 |
| `README.md:242` | §8“不再自称 C 超集” | A 的 `still C` 与 §8 的张力；也是 DOC-76 短语的现存落点 |
| `docs/reviews/2026-11-30-readme-review.md:117` | `Modern C` 可被读成新标准 | C-1 上 A 的风险 |
| `docs/reviews/2026-11-30-readme-review.md:118` | `still C` 可被读成超集 | C-1 上 A 的风险 |
| `docs/reviews/2026-11-30-readme-review.md:150` | “口号必须‘口号 + 一句定义’成对出现” | 本席的条件式主张符合评审结论 |
| `docs/reviews/2026-11-30-readme-review.md:166` | B“语法通顺，但仍需下一句解释” | 本席承认并写进 W-1 / F1 |
| `test/docs/check-docs.py:559` | 行锚点只判是否越界 | README 加两行不会让历史 `#L...` 变死链 |
| `test/docs/check-docs.py:2229` | 切换行只要求在前 20 行内 | 版本行下移安全 |
| `test/docs/check-docs.py:2267` | EN 结构只比 H1/H2 计数 | 中英各加两行不破镜像 |
| `test/docs/check-docs.py:1406` | DOC-76 只要求全文有“不再自称 C 超集” | 把该句从首屏移入 §1.2 或 §8 仍绿 |

**不利于己方（必须列出）：**

| 锚点 | 内容 | 不利于本席之处 |
| --- | --- | --- |
| `docs/reviews/2026-11-30-readme-review.md:112` | A“作为副标题/口号：合适，8/10” | 评审对 A 的正面评价高于对 B 的 |
| `docs/reviews/2026-11-30-readme-review.md:172` | 评审排序把 `Modern C, still C.` 列第一 | 本席主张与评审默认排序相反 |
| `docs/reviews/2026-11-30-readme-review.md:166` | B“仍需下一句解释” | B 单独不成立，只能条件式胜出 |

本席不回避这三点：`8/10` 评的是“副标题/品牌句”且已内含下一句定义（`:127`–`:139`），本 battle 的位置是
标题下第一行，评审同一节 `:115` 对 A 在这个位置只给 `5/10`；而 B 的 `:166` 正是本席写进 W-1 的弱点。

## E3 — 可证伪预测

若主张成立且按 §4 落地，下列四条应**同时**成立；任一条不成立，本席的落地形态需修，或主张被削弱：

1. 首屏 8 行内，口号与定义句合计不超过 3 个物理行，且定义句同一句含 `trait`、`普通 C`、`C ABI`、`一个文件`：
   `sed -n '1,8p' README.md | grep -c "trait"` → 预期 `1`。
2. 首屏 8 行内不出现边界词与比较词：
   `sed -n '1,8p' README.md | grep -nE "超集|superset|内存安全|memory-safe|更好"` → 预期无输出、`exit=1`。
3. 门禁不变红，且不新增链接/片段：
   `python3 test/docs/check-docs.py` → 预期 `check-docs: OK`，且 fragment 计数仍为 `2121`
   （若 §1.2 落点顺带新增 spec 链接，计数会变——那是改稿决定，不计入口号成本）。
4. DOC-76 短语与标记仍在：
   `grep -c "不再自称 C 超集" README.md` → 预期 `1`（在 §8 的 `README.md:242`）；`grep -c "ct-compat:" README.md` → 预期 `1`。

## E4 — 代价量化

| 项 | 值 |
| --- | --- |
| 改动文件 | 口号两行本身：`README.md` +2 行；`README.en.md` +2 行；其余 0。若同时按 §4.4 压缩 L6–10、把超集句移入 §1.2/§8，那是 README 改写的账（DOC-101/DOC-103），不计入口号成本 |
| 行数 | 276 → 278；277 → 279；在 G4 的 300 行口径内；本仓无 `g4-size` 实现，超标不产生门禁红（`docs/planning/docs-ia-scan.md:22`） |
| 影响门禁 | `check-docs` 预期绿（行锚点只判越界、EN 结构按标题计数、切换行前 20 行）；`check-warnings` 不涉及（无新增代码块、无 snippet 变更）；`check-feature-matrix` 不涉及 README 行数 |
| 回退 | 单个文档提交即可 `git revert`；无跨文件依赖、无版本位移动 |
| 既有账 | DOC-101 的 ≤260 行目标与现状 276 的差距是**既有**账，不由 B 造成；若 EDITOR 决定守 260，应先按评审 §5 压缩 §3 表，而不是砍口号 |

## E5 — 对对方最强论点的回应

**对方最强论点（逐字引用）：** “作为副标题/口号：合适，8/10。”（`docs/reviews/2026-11-30-readme-review.md:112`）
以及同一评审的排序：“`Modern C, still C.`（品牌句）+ 一句定义”（`:172`）。

回应：

1. **位置不对齐**。`8/10` 评的是“副标题/品牌句”；同一节 `:115` 明说“作为开篇第一句、且没有下一句限定：
   不够合适，5/10”。本 battle 的位置是标题下第一行、承担首屏第一印象，正是后者。拿前者的分数给后者辩护，
   是把两个位置混成一个。
2. **8 分是组合分**。评审给 A 的用法是“口号 + 定义句”（`:127`–`:139`），A 的好分数借了定义句；
   B 需要的是同一个定义句，但不需要额外做否定澄清。两者都依赖定义句时，A 多背一个待澄清的断言。
3. **记忆点承认**。C-6 上 A 确实强于 B，本席不辩。争的是权重：C-1 是硬约束，C-6 是偏好；
   一个需要下一行纠错的口号，把纠错成本放进了首屏。
4. **对 C 的 steelman**（“最精确”）。精确恰是 C-4 的反面：它把定义句的活干完了，下一行无处可写；
   精确的口号适合 §1 的小标题，不适合钩子。若首屏只允许一行（F2），C 反而更优——这也是本席列出 F2 的原因。
5. **对 D 的 steelman**（“最保守”）。D 的风险不在少了记忆点，而在首屏仍是实现摘要（`README.md:6`）；
   评审 §1.1 已判这是问题。D 把问题原样保留。

## 附注（不属本席权限，交 EDITOR / 调度）

`question.md` 目前缺 §7.8 T0 要求的 `head` / `trigger` / `proposer` / `opposition` / `judge` / `forbidden`
字段与 `J-*` 逐条判据行；`tools/check-battle.py` 会因此报错。本席未改 `question.md`（不在授权内），
建议由 EDITOR 立案补齐，并把 §0 的 C-1～C-6 登记为 `J-*`。
