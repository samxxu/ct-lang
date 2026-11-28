# DOC-102 · tutorial 入门路径与 C 互操作前置（v1.2 大改）

| 项 | 值 |
| --- | --- |
| 模块 | docs（新用户教程） |
| 定性 | 文档重排（入口路径 + 章节顺序） |
| 严重度 | **Medium** |
| 锚点 | `19522642`（2026-11-28）；tutorial 自 `4fb7e4e9` 起未变 |
| 依据 | [样例代表性评审](../../docs/reviews/2026-11-28-docs-sample-representativeness-review.md) §1、§3 |
| 状态 | open |
| 负责人 | DEV（写作）；EDITOR（编排/签收）；REQ（主张与验收） |
| 处置证据 | 待交付；交付后在此登记提交与门禁末行 |
| 拆分决策 | 所有者 2026-11-28 选 **A：不拆分**；在 2502 行内重排 + 26 章 TOC + 入门路径，保持现有锚点 |
| tag 前置 | **否**（所有者 2026-11-28 选 C：仅 DOC-101/103 阻塞 tag） |
| blocked-by | 无（与 DOC-101 可同批或顺序执行；跨文档锚点需同批修） |

## 现象（已核实）

- `docs/tutorial.md` 2502 行、26 个 `##` 章节；
- 开头 `## 核心范式`（L23）立即声明 **C 互操作边界（B-7）**，正文是 `char *`、`.m.ct`、
  `map trait`、shim；首个代码围栏 L56 是 `#include <stdio.h>` + `char *`；
- `## 0. 安装` 在 L252，`## 1. 第一个程序` 在 L279——比 C 互操作晚 250 行；
- `String` / `Str` 的独立章节在 §22（L2388 起），`String` 作为类型在 §1 已出现；
- ADT / `match` 在 §18（L2111）；接口值下标（I2）在 §6.1（L497）；
- **I1 常量键折叠没有独立小节**，`examples/70_const_key_fold` 无入口；
- 围栏口径（已更正评审中的统计）：```c 代码块 **39**、```ct **40**（评审写的 “c 79” 把 ```ct 也计入，
  不正确）；但“大量 ```c 块里是 Ct 扩展语法”这一点仍需按块抽查后统一。

## 要求

### P0
1. **调整入口顺序**：把 `## 核心范式` 的 C 互操作段移到后面的 C interop 章；开头改为
   安装 → `examples/01_greeter`（Hello World）→ trait/接口值 / `String` 的最小样例。
2. **补 I1 小节**：常量键折叠 `p["x"]` → `p.x`，链接 `examples/70_const_key_fold` 与 spec §4.79；
   I2 的 §6.1 保留。
3. **统一围栏**：纯 Ct 代码用 ```ct；真正的 C 对照/生成 C 用 ```c 并在段首标“C 对照”。
   动手前先按块抽查，列出仍需改的块；不要机械替换。

### P1
4. 加 26 章 TOC 与“入门路径”（安装 → 第一个程序 → trait/接口 → String/Str → ADT/match →
   泛型 → 高级/C 互操作）。
5. **不拆分**（所有者 2026-11-28 选 A）：保持单文件；`docs/planning/docs-ia-scan.md` 的锚点清单
   用于确认重排后全仓 60 个 `tutorial.md#...` 链接零死链，不作为拆分依据。

## 验收

- tutorial 前 100 行内出现安装与第一个纯 Ct 程序；
- I1 有独立小节与 `examples/70` 链接；I2 §6.1 保留；
- Ct 代码块使用 ```ct；C 对照块有明确标注；
- 若拆分：`python3 test/docs/check-docs.py` 零死链，所有原 `tutorial.md#...` 链接有落点；
- `check-docs` + `--selftest` OK。

## 不做

- 不改 `guide-for-c-programmers.md`（C-first 是读者契约，保留 C→Ct 配对与标签）；
- 不改 `memory-guide.md` 的指针层定位（保留顶部“新代码先读 guide”声明）；
- 不改 `idioms.md` / `patterns.md`（已值优先，C 只作对照）；
- 不改 selfhost/test/AGENTS/spec/ADR；不改版本号；不 push、不打 tag。

## 关联

- [样例代表性评审](../../docs/reviews/2026-11-28-docs-sample-representativeness-review.md)
- [DOC-86](doc-86-readme-v088-rewrite.md)（README 与 tutorial 联动的前一轮）
- [DOC-101](doc-101-readme-first-impression.md)（README 首屏大改）
- [feature-examples-matrix](../../docs/planning/feature-examples-matrix.md)
