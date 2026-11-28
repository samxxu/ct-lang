# README 全面评审（结构优先）

| 项 | 值 |
| --- | --- |
| 基线 | `8012fd27` |
| 日期 | 2026-11-28 |
| 席位 | REVIEW |
| 对象 | [README.md](../../README.md)（727 行）、[README.en.md](../../README.en.md)（103 行） |
| 范围 | 只评审，不改 README；不涉及实现 |

## 0. 结论

**内容强，结构不合格。** README 有很好的素材：可执行片段、真实边界、许可说明、示例索引；
但它的组织方式像一个“开发者的特性展示页”，不是一门计算机语言的首页。

总体评分（5 分制）：

| 维度 | 分 | 判断 |
| --- | ---: | --- |
| 内容真实性 | 4.0 | 大量实测、有 `// source:`、有 C 边界诚实说明 |
| 首屏/第一印象 | 2.5 | 有标题和定位，但首屏信息过密，无状态/安装 CTA |
| 信息架构 | 2.0 | 600 行 showcase 在 quick start 之前；无 TOC；顶层用 `###` |
| 快速开始 | 2.5 | 安装命令在 L622；L0 回退路径已失效；首个样例不是 Hello World |
| 语言项目完整性 | 2.0 | 缺 requirements、平台、生态/工具、贡献、状态/稳定性 |
| 双语一致性 | 1.5 | 英文 103 行，内容与中文不同且已过期 |
| 可维护性 | 2.5 | 内容持续追加，章节号 0.1–0.13 已出现断号/小数号 |

**建议目标：把 README 压到 180–240 行，quick start 进前 60 行，把 §0.1–§0.13 的大部分移到
`docs/showcase.md` 或 `examples/README.md`。**

## 1. P0：事实/可执行性问题（不只是结构）

### 1.1 Quick Start 的 L0 回退路径已不存在

`README.md:635` 写“本地四级自举”，`README.md:639` 写：

```sh
gcc selfhost/l0/ctc.c -o ctc
```

但当前树只有 `selfhost/ct-ast`，没有 `selfhost/l0`（也没有 `l1`/`l2`）。`README.md:701`
仍描述 `l0 → l1 → l2 → ct-ast` 的自举链，同样与当前 L1/L2 退役后的结构不符。

英文 README 的 Quick Start 也有同一行（`README.en.md:26`）和同一段自举链描述
（`README.en.md:79`）。

**处理**：删除 L0 回退与四级自举叙述；只保留当前可执行的安装路径和 `selfhost/ct-ast` 主线。
这是 P0，不是“排版问题”。

### 1.2 英文 README 已过期，且与中文口径冲突

| 项 | 中文 | 英文 |
| --- | --- | --- |
| 门禁数 | `README.md:708` 写 8 道硬门禁 | `README.en.md:90` 写 11 hard gates |
| 默认类型检查 | `README.md:7` 写 `ct build` 默认 `--check-level=error` | `README.en.md:9` 写 compilation path “performs no type checking” |
| 最新特性 | 已有 `print/println`、U16、常量键折叠、接口值下标 | 基本未覆盖这些 1.2 能力 |

英文 README 还声明 “AI agents should use README.md”，但如果它作为人类入口，就不应保留过期事实。

**处理**：二选一并写清：
- **完整镜像**：与中文同步重写（推荐，若英文入口仍要维护）；
- **短版概览**：明确“这是简版，完整事实以中文 README 为准”，并同步修正 8 门、默认检查、
  最新特性三处，不能继续声称 11 门/无类型检查。

## 2. P1：信息架构与阅读路径

### 2.1 Quick Start 被 600 行 showcase 埋住

- `### 1. 快速开始` 在 `README.md:622`，全文 727 行；
- 它前面是 `### 0. 真实用法展示` 的 13 个子节（`0.1`–`0.13`），从 L25 到 L621；
- 新用户先看到 HTTP/C 互操作、`char *` 边界、`--c-boundary=allow`、`Phase 78/79/81/84/…`
  等实现细节，而不是“怎么装、怎么跑 Hello World”。

对语言项目，README 的前 60 行应回答：**是什么、现在什么状态、怎么装、怎么跑第一个程序、
去哪读文档**。当前顺序正好相反。

### 2.2 首个“完整样例”不是 Hello World

`### 1` 开头说“0.1 的静态宿主链就是本仓库的第一个完整样例”，然后让用户构建
`examples/47_chain_factory`（需要多单元、C 边界、shim）；而仓库最简单的入门样例
`examples/01_greeter` 只在后面的命令示例里出现一次，也没有展示输出。

**处理**：Quick Start 的第一段应为：

```sh
ct -v
ct build examples/01_greeter/greeter.ct -o /tmp/greeter && /tmp/greeter
# 期望输出（按实际补）
```

再给“下一步：tutorial / examples/README”。

### 2.3 没有 TOC，顶层使用 `###`，章节号已漂移

- 全文只有 `#` 标题和 `### 0`–`### 7`，没有 `##` 顶层节；`####` 是 showcase 子节；
- 没有 Table of Contents；
- 小节号从 `0.8` 直接到 `0.10`，中间没有 `0.9`，又插入 `0.5.1`；
- `0.10`/`0.11`/`0.12`/`0.13` 是后续追加，编号不再表达顺序。

**处理**：顶层改为 `##`；showcase 子节改成 `###`；删掉数字编号或统一重排；
在标题下加 8–10 行 TOC。

### 2.4 语言项目缺少的首页信息

当前 README 缺少以下高价值栏目（有些只在正文深处出现一次）：

| 栏目 | 现状 | 建议 |
| --- | --- | --- |
| Requirements / platforms | 只写 `gcc`，没有 OS/arch/C 标准 | 明确 Linux/macOS/Windows、C99/C11、`git`（包管理） |
| Status / stability | 只有 `v1.2.0`，没有“稳定/实验/未定稿”口径 | 一段状态表；说明 1.x 的兼容窗口 |
| Ecosystem | 只在命令表里提 `ct-pkg`/`std` | 单独“Packages & stdlib”段 |
| Tooling | 未提 `ct-vscode` 编辑器 | 一行链接 + 独立仓事实 |
| Examples index | 未链接 `examples/README.md` | 在 Quick Start 后直接链接 |
| Docs map | 只在 §5 一行 | 表格：tutorial/spec/guide/idioms/patterns/memory |
| Contributing / security | 只有联系邮箱 | 贡献入口、issue 模板、安全报告渠道（至少 TBD） |
| Build from source / tests | 安装命令有，开发流程无 | 一段 `selfhost/check-all.sh`、`check-docs`、`check-seed` |

## 3. P1：内容层级与措辞

### 3.1 首屏信息过密

`README.md:7-19` 在第一屏同时讲：

- `ct compile` 不检查、`ct build` 默认 error；
- `ct check` 的受限范围；
- 兼容承诺、C 不是超集、迁移窗口。

这些是**高级用户/迁移用户**的信息。首屏应先给 3–5 行定位，兼容细节放到“Compatibility”段。

### 3.2 `### 3. 能力一览` 是 changelog 式罗列

20 条 bullet 里大量 `Phase 26/28/29/…/84`、`v1.2`、`SH-…`、实现细节；对语言用户，应该先给
6–8 条能力（trait、内存、字符串、泛型、ADT、C 互操作、包/工具），Phase 号放括号或链接。

### 3.3 `c` 代码围栏用在 Ct 代码上

`README.md:43/73/87/123` 的围栏是 ```c，但内容是 Ct 扩展（`Vec<Shape>`、`foreach`、
`split_once`、`Map<String,int>`）。这会让高亮器按 C 解析，且与后面 9 个 ```ct 围栏不一致。

**处理**：统一改为 ```ct；纯 C 对照才用 ```c，并在段首说明。

### 3.4 C 互操作段落在首屏造成误解

§0.1/§0.2 先讲 `char *`、`.m.ct`、shim、`--c-boundary=allow`，并反复警告“这是 C 边界”。
这些内容很重要，但应移到“C interoperability”专节；首屏 showcase 用 2–3 个纯 Ct 例子
（trait、String/ADT、泛型）即可。

## 4. 建议的新结构

```text
Logo / 标题 / 一句话定位 / 版本 / 徽章（可选）

## 1. What is Ct
   3–5 行：source-to-source、trait、生成可读 C、不声称 C 超集

## 2. Quick start
   安装（当前唯一有效路径）
   ct -v
   Hello World（examples/01_greeter）及期望输出
   下一步：tutorial、examples/README

## 3. What you get
   6–8 条能力，每条一行 + spec/示例链接
   trait / 内存与所有权 / String/Str / 泛型 / ADT+match / C 互操作 / 包与工具

## 4. Showcase
   只保留 2–3 个最小例子（trait + ADT，或 String + 泛型）
   其余 0.1–0.13 移到 docs/showcase.md，README 留链接

## 5. Documentation map
   tutorial / language-spec / guide-for-c-programmers / idioms / patterns / memory-guide

## 6. Ecosystem & tooling
   ct-pkg/std、ct-vscode、包管理命令、examples 索引

## 7. Compatibility & status
   v1.2.0 状态、C 不超集、strict C boundary、迁移、版本/稳定性口径

## 8. Build, test, contribute
   源码构建、check-all/check-docs/check-seed、贡献入口、安全报告

## 9. License / contact
   保留现有 GPL + exception + MIT 说明
```

## 5. 保留的优点

- `// source:` / `// shape:` 的可执行片段纪律很好，应保留；
- C 互操作边界、SH-123 类似残余的“不假装 clean”口径很好，应保留为高级节；
- GPL + LICENSE.EXCEPTION + examples/test MIT 的许可说明清楚；
- `docs/roadmap`、`docs/glossary`、`docs/tutorial` 链接已存在；
- 例子覆盖广，问题不是素材不够，而是**首页不该把所有素材一次铺开**。

## 6. 建议优先级

| 优先级 | 动作 |
| --- | --- |
| P0 | 删除/替换失效的 `selfhost/l0` Quick Start 与四级自举描述 |
| P0 | 修英文 README 的 11 gates / 无类型检查 / 最新特性三处，或降级为“短版概览” |
| P1 | 加 TOC；顶层改 `##`；Quick Start 移到前 60 行；Hello World 先行 |
| P1 | 把 0.1–0.13 拆到 `docs/showcase.md`，README 只留 2–3 个例子 |
| P1 | 增加 Requirements/Status/Ecosystem/Tooling/Examples/Docs map 段 |
| P2 | 统一 `ct` 代码围栏；压缩 Phase 号；补 Contributing/Security |

> 本报告只评审，不改 README；建议由 EDITOR/REQ 决定是否按 §4 重排。
