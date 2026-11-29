verdict: modified

# battle/readme-tagline-1 判决（EDITOR）

| 项 | 值 |
| --- | --- |
| 裁判席位 | EDITOR（只做判决，不改 README / 源码 / issues / 评审报告；不自签 REVIEW） |
| 日期 | 2026-11-30 |
| 基线 | `5d32431b`（HEAD）。counter 自报基线 `baed073d`；两提交间 `README.md` / `README.en.md` 无差异（`git diff --stat baed073d 5d32431b -- README.md README.en.md` 为空，差异仅在 `issues/lang/lang-35-unified-variadic-print.md`），故 counter 的 README 锚点在 `5d32431b` 仍成立 |
| 轮次 | 1 轮（claim / counter / verify） |
| 争点 | 标题下第一行：A / B / C / D 四选一；若 B 胜出，下一行定义怎么写才不空泛 |
| 判决 | **B 条件接受**：`A modern way to write C.` 只与定义句成对出现在 README 首屏；强制条件 CB-1…CB-5（见 §4） |
| `verdict: modified` 的含义 | 采纳 claim 的“B + 定义句”结论，但收窄落地形态（禁单行、定义句须写 `.ct`、中文侧不单独直译），故不是 `accepted`（B 原样不成立），也不是 `rejected`（B 未被整体否定） |

**判据权重声明。** 用户偏好（`question.md:17`）不作为判据，本席只按 `question.md:39-47` 的 J-1…J-5、`verify.json` 的 V1–V4 与 `file:line` 事实判定。J-1、J-2 是 `question.md:31-37` 的硬约束，权重高于 J-5 的记忆点；A 的记忆点优势不能抵消 J-1。

## 1 逐条判定（判据 × 证据 × 二元）

| J | 判据（`question.md:41-47`） | 证据 | 判定 | 成立方式 |
| --- | --- | --- | --- | --- |
| J-1 | 口号单独出现或与下一行定义成对出现时，都不暗示 C 超集、C 源码全兼容或内存安全，也不让人误以为是新的 C 标准 | V3（`README.md:9-10`、`:242` 的“不再自称 C 超集”口径）；V1（首屏事实：标题已给身份，`:6` 才是 source-to-source）；V2（“way to write”在 `README.md` / `README.en.md` 零命中，B 是新增品牌句）；`counter.md:152`（B 规避了 A 的“Modern C 标准歧义”与“still C 超集暗示”）；`docs/reviews/2026-11-30-readme-review.md:117-118`（两条风险是 A 的，不是 B 的） | **成立** | 无条件 |
| J-2 | 不写主观比较（`better` / “比 C 更好”），不把 Ct 定位成替代 C | V1（首屏无比较词）；`docs/reviews/2026-11-30-readme-review.md:159`（“better C”才是主观比较、才读成“替代 C”）；B 句法把 C 放宾语位、Ct 是方式（`claim.md:63-71`） | **成立** | 无条件 |
| J-3 | 标题下这一行只做钩子，不抢定义句的活；下一行仍能写清“trait / 普通 C / C ABI / 渐进接入” | V1（`README.md:2` 标题已给身份，`:6` 才是实现摘要）；`docs/reviews/2026-11-30-readme-review.md:150`（口号 + 一句定义成对）；`claim.md:135-138`（定义句一句放下四事实）；反例：`README.md:6` 的现状是 D 的失败面 | **成立** | 条件：CB-1、CB-2 |
| J-4 | 中文 README 能自然解释，不产生“写法/风格指南”漂移；英文与中文语义顺序一致 | V1（中文 normative 首屏；`README.en.md:6` 写 informative mirror）；`counter.md:143-147`（直译“用现代方式写 C”会漂成风格指南）；`claim.md:148`（中英各自成句、不逐字对译） | **成立** | 条件：CB-1、CB-3、CB-5；中文侧保留英文品牌句原文，不单独直译 |
| J-5 | 记忆点/节奏可复述，且代价（行数、门禁、回退）可接受 | V2 + `counter.md:43-47`（B：6 词 / ≈7 音节 / 0 逗号；A：4 词 / 5 音节 / 1 逗号）；V4（`check-docs` OK，exit 0；本席复跑 4144 links / 895 files，exit 0）；`docs/planning/docs-ia-scan.md:22`（本仓无 `g4-size` 实现，260 行目标只登记不产生门禁红）；`claim.md:296-299`（+2 行/文件，单提交可 revert） | **成立** | 无条件（代价可接受；记忆点弱于 A 是 J-5 内的次级项，不构成不成立） |

**J-1 的判定口径（必须先说清，否则本条无法二元）。** J-1 判“口号文本是否作出、或必然引出兼容性/安全性/新标准断言”，不判“没有任何读者会生出任何联想”。若把任何品类联想都算暗示超集，则 A/B/C/D 全不成立（C 的 `plain C` 对完全陌生的读者同样可被误读），判据失去区分度。按此口径：B 的 `modern` 修饰 `way`，不修饰 `C`，句中无 C 超集、C 源码全兼容、内存安全、C2x 一类断言；`counter.md:152` 自己承认 B 没有 A 的两条具体风险。“`way` → 新方言/风格指南”的品类联想归 J-3/J-4 与 CB-3 处理，不计入 J-1。**A 的 J-1 不成立**：`docs/reviews/2026-11-30-readme-review.md:117-118` 是评审自列的“新标准 + 超集”两条读法，且成对出现时仍需定义句先做否定澄清——两种形态不能都过 J-1。

## 2 两席真正分歧的裁定

claim（`claim.md:303`）与 counter（`counter.md:286-288`）自认只剩两条可判事实，本席逐条裁定：

| # | 分歧 | 本席裁定 | 落地 |
| --- | --- | --- | --- |
| 1 | “定义句是否被题面保证”（`question.md:26` 用“可”而非“必须”） | **counter 对**：题面不保证成对。但“题面不保证”推不出“B 不成立”——EDITOR 的职责正是把“可”写成落地硬条件，故 B 只能条件接受 | CB-1 把成对写成不可拆的落地条件；CB-3 禁单行场景 |
| 2 | “`write C` 是否算假陈述” | **双方各对一半**：不算“假”，算“不精确”。源文件是 `.ct`（`docs/glossary.md:30`），但 Ct 的语言就是“C + trait 语法”（`README.md:2` 标题 `C with Traits`、`:6`“带 trait 语法的 `.ct` 源文件”），`write C` 在“C with Traits”口径下成立；风险是读者把它读成源码兼容 | CB-2 要求定义句同一句写 `.ct`（或“源文件”）与“普通 C”，用一句把源语言与产物都钉住；CB-3 禁单行，消除无定义句兜底的使用面 |
| 3 | B 单独出现是“泛”还是“假”（`claim.md:58-60` vs `counter.md:270-274`） | **counter 对一半**：单独出现时不是“泛”（泛 = 无断言；B 的 `write C` 是有内容的断言），而是**品类错误**——把编译器说成一种写法 | 承认 claim 的 C-6 分类需修正；结论不是废弃 B，而是 CB-3 让 B 只出现在有定义句的场合 |
| 4 | B vs C（`claim.md:163` vs `counter.md:280-283`） | **claim 对**：C 自含压缩定义（“现代抽象 + 普通 C”），按 `question.md:45` 的“只做钩子，不抢定义句的活”口径，它在 J-3 上不成立；counter 的“定义句可以细化”只证明 C 可成对，不证明 C 不抢活。另 `abstractions` 对 C 用户是负资产（`claim.md:67`；`counter.md:290` 自认接受） | C 作次选/回退，不作第一行 |

补充裁定：claim 附注（`claim.md:323`）称 `question.md` 缺 `head` / `trigger` / `proposer` / `opposition` / `judge` / `forbidden` 与 `J-*` 判据行——**该附注已过时**：`question.md:1-9` 现已有六字段，`:39-47` 已有 J-1…J-5；`bash tools/battle.sh check readme-tagline-1` 返回 `PASS (0 errors, 0 warnings)`。本席不改 `question.md`，仅记录。

## 3 最终选择

**选 B 条件接受。** 四选一的理由（同一把 J-1…J-5 尺子）：

| 候选 | J-1 | J-2 | J-3 | J-4 | J-5 | 结论 |
| --- | --- | --- | --- | --- | --- | --- |
| A `Modern C, still C.` | 不成立（`:117`/`:118` 两条读法；成对也要定义句纠错） | 成立 | 成立 | 成立 | 成立（最强） | 回退次选，且必须成对、禁单行 |
| **B `A modern way to write C.`** | 成立 | 成立 | 成立（CB-1/CB-2） | 成立（CB-1/CB-3/CB-5） | 成立 | **首选，条件接受** |
| C `Modern abstractions, plain C.` | 成立 | 成立 | 不成立（自含压缩定义，抢钩子的活） | 成立（偏术语） | 成立 | 次选/回退 |
| D 不放口号 | 成立 | 成立 | 不成立（无钩子，首屏仍是实现摘要 `README.md:6`） | 成立 | 不成立（零记忆点） | 兜底 |

- **不选 B 原样**：counter 的 R2（`write C` 与 `.ct` 差一层）与 R3（孤句风险）各成立一半；B 单独使用属品类错误，只有成对才可用。
- **不选 C**：C 在 J-1/J-2 上比 B 更稳，但 J-3 不过——它把定义句的活干完了，与本 battle 的位置前提（`question.md:20`：“只负责吸引读者，不承担完整定义”）冲突；C 的精确性更适合当 §1 小标题或第二行备选。若 `abstractions` 的 C 用户负资产被否决，C 的最小修正 `Modern traits, plain C.`（`counter.md:261`）仍属回退项，不回到 B。
- **不选 A**：J-1 是硬约束；A 要么单独出现带风险，要么靠下一行先做否定（“不是超集”）开场——纠错成本进了首屏。
- **不选 D**：D 保留 `README.md:6` 的实现摘要作首屏第一段，正是 DOC-101 要修的问题。
- **回退顺序**：C → A（仅成对、禁单行、定义句先消解 `:117`/`:118`）→ D。若 DOC-101 落地时 CB-1/CB-2 被削（首屏只留一行，或定义句被压成不提 `.ct`），本判决自动转为 C，下一行定义沿用 §5 同一句定义，不转 B 原样、不转 A 原样。

## 4 强制条件（CB-1…CB-5，与 `counter.md:241-247` 逐条对齐）

| # | 条件 | 落地判据 |
| --- | --- | --- |
| CB-1 | 位置：B 只作“标题下 + 相邻定义句”，或“定义句之后的品牌句”；不得成为首屏唯一一句 | 在 `# ` 标题之后、第一个 `## ` 之前的首屏块内，口号与定义句相邻出现；两者之间不得插入版本行、目录或代码块。若版本行保留在标题正下方，顺序为“版本行 → 口号 → 定义”，口号与定义仍须相邻 |
| CB-2 | 定义句义务：同一句写清“写 `.ct` / Ct 源文件”与“生成普通 C” | 定义句同时含 `.ct`（或“源文件”）与“普通 C”；英文镜像含 `.ct` 与 `ordinary C`（`README.en.md:10` 用词）。只写“写 C”不通过——`write C` 不得被读成源码兼容 |
| CB-3 | 单行场景禁用：GitHub About、包描述、文档索引、社交预览一律用 C 或 D | `grep -rn 'A modern way to write C' --include='*.md' .` 只允许命中 `README.md` 与 `README.en.md` 的首屏成对处（各 1 次）；其它任何位置出现即违规 |
| CB-4 | 不许为配合口号改事实 | `README.md:9-10`、`:242` 的“不再自称 C 超集”不得删除或弱化；`<!-- ct-compat: ... -->`（`README.md:12`）保留；若首屏那句下移，落点须在 §1.2 或 §8，且全仓仍至少有一处 |
| CB-5 | 双份同改 | `README.en.md` 首屏同位同结构（口号 + 定义句；informative，中文 normative，见 `README.en.md:6`）；`python3 test/docs/check-docs.py` exit 0（V4 基线） |

补充（J-4 的条件，不另立 CB 编号）：中文侧保留英文品牌句原文，**不得**把 `A modern way to write C` 单独直译成“用现代的方式写 C”充当定义句；中文定义句以 `Ct` 作主语，紧跟品牌句。

## 5 落地文案（交 DOC-101 / README 编辑；本席不改 README）

一句话：**标题下第一行放 `> **A modern way to write C.**`，紧接同一句定义句 `Ct 让你用 trait / impl、泛型、ADT / match、String / Str 与 Result / ? 写 .ct 源文件，再编译成可读的普通 C；保留 C ABI，可从一个文件渐进接入。`——两行成对，不得拆开单用。**

中文 `README.md` 首屏：

```text
> **A modern way to write C.**

Ct 让你用 trait / impl、泛型、ADT / match、`String` / `Str` 与 `Result` / `?` 写 `.ct` 源文件，
再编译成可读的普通 C；保留 C ABI，可从一个文件渐进接入。
```

英文镜像 `README.en.md`（informative，同位同结构）：

```text
> **A modern way to write C.**

Ct lets you write `.ct` source files with traits, generics, ADTs / match, strings and ownership
handles — compiled to readable ordinary C, with the C ABI intact and adoption one file at a time.
```

要点：①口号零断言、只做钩子；②定义句同一句给出 trait、`.ct` 源文件、普通 C、C ABI、一个文件渐进；③不出现 `better` / “更好” / “替代 C”；④不出现“超集 / superset / 内存安全 / memory-safe”；⑤版本行可置于定义句之后（`check-docs.py:2229` 只要求切换行在前 20 行内），但不得插在口号与定义句之间。

## 6 证据限制与校正

- **V4 复跑差异**：`verify.json` V4 只记 `check-docs: OK`；claim E1（`claim.md:238`）记 4142 links / 892 md；本席 2026-11-30 复跑为 4144 links / 895 md / exit 0，差异来自工作树其他席位的 `docs/language-spec.md`、`docs/tutorial.md` 改动，`README.md` 未变，不影响判决。
- **不可机械检测项**：`check-docs` 不校验口号语义（`test/docs/check-docs.py:1406` 只校验 `ct-compat` 标记与短语）；CB-1、CB-2 需 DOC-101 评审人工核对，CB-3/CB-4/CB-5 可 grep/门禁化。本席不声称 CB-1/CB-2 自动可查。
- **未做读者测试**：counter 的 F3/F4（读者实测）本轮无法满足；J-5 的“记忆点”按词数/音节/停顿量近似判，属可复现的近似量，不是用户测试结论。
- **未覆盖**：本判决只覆盖 `README.md` / `README.en.md` 首屏两行与英文镜像同位，不覆盖 §1 正文、§8 兼容口径、DOC-101 的 260 行口径、版本行最终位置与排版（归 DOC-101 编辑席位）。

## 7 判决小结（≤5 行）

1. `verdict: modified` —— B 条件接受；J-1…J-5 全过，J-3/J-4 以 CB-1…CB-5 为条件；A 失 J-1，C 失 J-3，D 失 J-3 钩子。
2. 强制条件：CB-1 成对相邻、CB-2 定义句写 `.ct` + 普通 C、CB-3 禁单行、CB-4 不删 `:242` 不超集与 `ct-compat`、CB-5 双份同改。
3. 落地：口号一行 + 定义句一句（含 trait / `.ct` 源文件 / 普通 C / C ABI / 一个文件渐进）；中文侧保留英文品牌句，不单独直译。
4. 回退：C `Modern abstractions, plain C.`（下一行沿用同一句定义）→ A（仅成对、禁单行）→ D。
5. 用户偏好（`question.md:17`）未计入判据；CB-1/CB-2 依赖 DOC-101 评审人工核对，门禁只兜 CB-3/CB-4/CB-5。
