# DOC-108 · 清除 `## 中文` 空包装节（6 份）+ 导航索引补两行

| 项 | 值 |
| --- | --- |
| 模块 | docs（结构清理） |
| 定性 | 结构修复 + 索引补全 |
| 严重度 | **Medium** |
| 锚点 | `65d59cfd`（2026-11-29） |
| 依据 | DOC-105 的 IA 扫描已把「删冗余 `## 中文`」列为第 3 项并修了 4 份（`docs/planning/docs-ia-scan.md` §4）；DOC-107 S4 交付时发现另 6 份仍有空节，且英文镜像与中文结构因此分叉 |
| 状态 | open |
| 负责人 | DEV（写作）；EDITOR（签收）；REQ（验收） |
| 处置证据 | 待交付 |
| tag 前置 | **是**（`language-spec.md` 的结构改动必须早于 DOC-107 S5，否则 S5 译的是将被改动的结构） |
| blocked-by | 无；**DOC-107 S5 反过来依赖本 issue** |

## 1 现象（已核实）

- 6 份文档在 H1 与语言标记引用块之后有一个 `## 中文` **空节**，其下全部正文挂在 `###` 下：
  `docs/closure-conventions.md`(L15)、`docs/construction.md`(L18)、`docs/language-spec.md`(L109)、
  `docs/polymorphism.md`(L14)、`docs/roadmap.md`(L14)、`docs/vision.md`(L10)。
- 它与 AGENTS §0.4 禁止的 `## English` 段是同一类残留：语言标记已用引用行（`> 中文 · [English](…)`）
  表达，本节无任何内容价值。
- **英文镜像已按"无包装 + 顶层 `##`"翻译**（`construction.en.md` 9 个 `##`、`polymorphism.en.md` 10 个、
  `closure-conventions.en.md` 8 个），中文侧仍挂 `###` —— 两侧结构分叉，`check-docs` 只校验"英文不少于中文"
  所以没红，但这正是镜像体系要避免的漂移。
- 全仓 `#中文` 入站引用为 **0**；只有 `docs/language-spec.md:25` 的 TOC 自指与
  `examples/wave1-demo/README.md:3`（与本节无关）。

## 2 要求

### P0

1. **删 `## 中文` 空节**（6 份），把其下标题整级上提：`###`→`##`、`####`→`###`，**标题文字与顺序不动**
   （slug 由文字决定，`###`/`##` 不影响锚点，入站链接不会断）。
2. **`docs/language-spec.md` 的 TOC**：删掉自指行 `- [中文](#中文)`（L25）；其余 TOC 条目全部保留、顺序不动。
   改完 `check-docs` 的 outline 校验必须仍全绿（当前 46/46）。
3. **英文镜像对齐**：`construction.en.md`、`polymorphism.en.md`、`closure-conventions.en.md` 已是对应形态，
   改完中文后逐对核 `#`/`##` 数量相等；若因中文侧变化需要微调英文，只调层级、不改译文。
4. **`docs/README.md` 补两行索引**：`bindings-and-patterns.md` 与 `closure-conventions.md` 目前**没有**
   任何导航入口（DOC-107 S4 想加 EN 入口时才发现）。补中文行 + `· [EN](…en.md)`，归入合适分组
   （前者→「查语法 / 实践」，后者→「查语法」）。
5. **`docs/patterns.md:188` 的过期陈述**：`docs/idioms.md`（**待入库**）→ 该文件早已在库，改为在库表述。

### P1

6. 同一批扫一遍其余文档是否还有 `## 中文` / `## English` 残留（`grep -rn '^## \(中文\|English\)$'`），
   有则一并清掉；`docs/spec/**` 的逐字副本除外（门禁已豁免）。

## 3 验收

- `python3 test/docs/check-docs.py` + `--selftest` OK；`46/46 outline` 不降；
- `grep -rn '^## 中文$' docs --include='*.md' | grep -v 'docs/spec/'` 为 **0**；
- 6 份文档的 `##` 数 = 原 `###` 数 + 原 `##` 数 − 1（删掉的那一节）；英文镜像与中文 `#`/`##` 数相等；
- `#中文` 入站引用为 0（除 `examples/wave1-demo/README.md` 的自指）；
- `docs/README` 的每个消费者文档都有一行入口（含 `bindings-and-patterns` / `closure-conventions`）。

## 4 不做

- 不改任何技术内容、不改标题文字、不重排章节顺序；
- 不改 `docs/diagnostics/codes.md` 的码表、不改版本号、不改代码/测试/seed；
- 不为 `roadmap.md` / `vision.md` 新建英文镜像（不在 DOC-107 的 18 份范围内）；
- 不 push、不打 tag。

## 5 关联

- [docs-ia-scan.md](../planning/docs-ia-scan.md) §4 第 3 项（已修 4 份，本 issue 收尾其余）
- [DOC-105](doc-105-docs-structure-scan.md)、[DOC-107](doc-107-english-docs-reference-backlog.md)（S5 前置）
