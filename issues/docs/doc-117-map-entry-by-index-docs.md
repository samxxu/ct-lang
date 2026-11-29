# DOC-117 · `Map` 按下标取条目 `entry(i)` 的公开说明

| 项 | 值 |
| --- | --- |
| 模块 | docs（`lib/core/README.md` 中英、`docs/language-spec.md` §4.52.1） |
| 定性 | 文档缺陷（能力已存在，公开面未说明；外部提案因此误判“没有入口”） |
| 严重度 | **P2**（不影响正确性；导致调用方每次 `foreach` 自数或误用 `at(0)`） |
| 依据 | [提案评估](../../docs/reviews/2026-11-30-aggregate-containers-proposal-eval.md) §3；`lib/core/Vec.h.ct:684` 已实现 |
| 状态 | open |
| 负责人 | DEV（文档）→ REV（复核） |
| 交付窗口 | v1.2.x 文档批次，或与 [LANG-36](../lang/lang-36-owning-aggregate-container-elements.md) 同批（v1.3.0）；不阻塞 v1.2.0 tag |
| 关联 | 提案 A 项的编译器阻断见 LANG-36；本条只处理 B 项的文档面 |

## 1 问题

- `Map.entry(int) -> MapEntry<K,V>` 已存在：按**插入序**返回第 i 个条目、越界返回零条目、O(1)
  （`lib/core/Vec.h.ct:684`）。
- spec §4.52.1 的方法速查表已列 `entry(int)`，但**没有一句语义说明**：顺序、复杂度、返回值是
  借用视图、容器变更/释放后失效、越界零条目。
- `lib/core/README.md` 的 §取用契约（`:162-167`）只列 `get` / `at` / `has`；`entry` 仅在
  `foreach` 一句中出现。外部调用方据 README 判断“没有按下标入口”，改用 `forEach` 自数 O(n)，
  或误写 `m.at(0)`（`at` 的形参是**键**，`int` 键时能编译、字符串键时报
  `expected 'struct Str', got 'int'`）。
- 实测：`Map<String,int>` 上 `m.entry(1).value` 输出正确；容器随后被释放时，编译器报
  `a borrowed view is invalidated by a later mutation of its container; copy it with retain() first`。

## 2 要求

1. `lib/core/README.md`（中英）在“取用契约”补 `Map::entry(int)` 一行，写清：
   - 按**插入序**的第 i 个条目，O(1)；
   - 返回 `MapEntry<K,V>` 的**借用视图**（不 retain；`release()` / 修改容器后失效，不得 `release`）；
   - 越界/空 Map 返回零条目（`key` / `value` 均为零值），不 abort；
   - 与 `get(k)` / `at(k)`（按键）的区别；`Vec` 侧对应的是 `get(i)` 值 / `at(i)` 指针。
2. spec §4.52.1 在该表下补 2–3 行同样的语义说明（表已列签名，缺语义）。
3. 中英同步；不改 API、不改源码。

## 3 判据

| # | 判据 |
| --- | --- |
| J1 | `grep -n 'entry' lib/core/README.md` 命中出现在“取用契约”段，且同段含 `O(1)`、插入序、借用/失效、越界零条目四要素（中英各一处） |
| J2 | spec §4.52.1 表后有 `entry` 的语义说明，且与 README 不矛盾 |
| J3 | `python3 test/docs/check-docs.py` + `--selftest` OK；中英链接/锚点不变 |
| J4 | 示例可编译：`Map<String,int> m; m.entry(0).value`（说明块给一行最小示例，用 `printf("%d")` 而非 `%s`） |

## 4 关联

- 提案评估：[2026-11-30-aggregate-containers-proposal-eval.md](../../docs/reviews/2026-11-30-aggregate-containers-proposal-eval.md) §3；
- 编译器侧：[LANG-36](../lang/lang-36-owning-aggregate-container-elements.md)（聚合体元素）；
- 方法表：`docs/language-spec.md` §4.52.1。
