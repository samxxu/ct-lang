# LANG-38 · 内置层字符串辅助函数命名退场（`str_concat` / `str_dup` / `str_dup_len`）

| 项 | 值 |
| --- | --- |
| 模块 | `lib/core`（`String.h.ct` 及全仓调用点） |
| 定性 | 命名债 + 冗余 API（`str_` 前缀是 C 时代残留；`str_dup` 与 `Str.to_string()` 完全重复） |
| 严重度 | **Medium**（不改行为，但污染内置层公开面；1.2 发布后即冻结，越晚越贵） |
| 锚点 | 2026-11-30，所有者：“**str_concat 这个名字不好吧，前面为什么还要 STR 呢？**”；随后裁定“**这几个问题全部在 V1.2 中实现。不要推到 1.3。**” |
| 依据 | `lib/core/String.h.ct:249` / `:254` / `:261` 三处定义；`Str.to_string()`（`:152`）与 `String.to_string()`（`:242`）已覆盖 `str_dup` 语义；`ct_str_alloc` 已 `pub` |
| 状态 | open |
| 卡审阅 | 待 EDITOR 五审（与 LANG-37 同批送审） |
| 负责人 | ARCH（是否保留 C 边界自由函数）→ DEV（实施）→ REV（复核） |
| 交付窗口 | **v1.2.0（tag 前）**——所有者 2026-11-30 裁定。与 [LANG-37](lang-37-template-literal-outlet.md) **同批**落地，共用一次 `p85`/`p88` 重钉与一次 D1 dist 重出 |
| 关联 | [REQ-STRNAME-1](../../docs/planning/requirements-pool.md)；LANG-36 夹具（`test/ast/lang36/**` 约 30 处 `str_dup`）；`selfhost/ct-ast/backend/lir/Lower.h.ct:2803` 的字面量匹配 |

## 1 问题

`lib/core/String.h.ct` 里三个 `str_` 前缀自由函数：

| 定义 | 现状 | 问题 |
| --- | --- | --- |
| `:249` `pub String str_dup(Str s)` | 注释自述 “migrated spelling of the old str_concat” | 与 `Str.to_string()`（`:152`）**完全重复**，纯冗余 |
| `:254` `pub String str_dup_len(const char *p, int n)` | 按长度拷贝 | 等价于已 `pub` 的 `ct_str_alloc(p, n)` |
| `:261` `pub String str_concat(Str a, Str b)` | 二元拼接 | 同文件已有 `Str` / `String` 类型名，自由函数再冠 `str_` 属命名倒退；Ct 有方法与 trait，接收者天然是 `a` |

其余 `ct_str_*` 属内置层内核命名（`ct_` 前缀表示“运行时入口”），**不在本卡范围**。

## 2 要求

### S1 命名与删除

| 现状 | 目标 | 说明 |
| --- | --- | --- |
| `str_concat(a, b)` | **`a.concat(b)`**（`Str` 上的方法，返回 `String`） | `String` 侧同名方法转调，或直接复用 `Str` 实现 |
| `str_dup(s)` | **删除**，调用点改 `s.to_string()` | 行为等价，零新代码 |
| `str_dup_len(p, n)` | **删除**（或降为内部 `static`），调用点改 `ct_str_alloc(p, n)` | `ct_str_alloc` 已 `pub` |

约束：

- **行为逐字节不变**：`Str.concat` 的分配、`\0` 截断、空串语义必须与 `str_concat` 完全一致；
- 若 ARCH 判定必须保留 C 边界自由函数（供 `.m.ct` / shim 调用），保留形态必须是
  `ct_str_concat`（`ct_` 前缀表“运行时入口”），**不得**保留 `str_` 前缀；
- 不给 `String` 加 `+` 运算符（本卡只做命名，不做运算符糖）。

### S2 调用点迁移（全量，不保留兼容别名）

按 `*.ct` 限定统计 **51 处 / 40 个文件**：

- `test/ast/lang36/**` 约 30 处（LANG-36 已 verified 夹具）——只改写法，**不改期望结果**；
- `selfhost/ct-ast/backend/lir/Lower.h.ct:2803` 有字面量 `"str_dup_len("` 的**字符串匹配**，
  改名后必须同批更新检测串，否则该识别逻辑静默失效（本卡最容易踩的坑）；
- `lib/core/String.h.ct` 5 处内部调用；
- 其余散落在 `selfhost/` 与 `test/`。

**不保留 `str_dup` / `str_concat` 兼容别名**（1.2 尚未发布，无外部用户；保留别名等于把债再冻结一轮）。

### S3 测试与文档

- 新增夹具：`Str.concat` 在空串、`\0` 截断、`Str`→`String` 所有权（`refs`）三种情形与旧实现逐字节一致；
- `test/ast/lang36/**` 全绿且**输出不变**（rename 不得改变任何断言结果）；
- 文档：`docs/language-spec.md` 的内置容器/字符串方法速查表（节锚点 `#4521-内置容器方法速查`）
  与 `glossary` 里的 `str_concat` / `str_dup` 条目同步；中英镜像同批。

## 3 不做

- 不改 `String` / `Str` 任何既有方法签名；
- 不做 `String + String` 运算符糖（另卡）；
- 不重命名 `ct_str_*` 内核（`ct_` 前缀是内置层入口约定，与 `str_` 债性质不同）。

## 4 判据

| # | 判据 |
| --- | --- |
| J1 | `str_concat` / `str_dup` / `str_dup_len` 在 `lib/core` 与全仓 `*.ct` 中**零残留**（`grep -rn` 为空） |
| J2 | `Lower.h.ct` 的字面量检测串已同批更新，LANG-36 夹具全绿且输出逐字节不变 |
| J3 | `Str.concat` 空串 / `\0` 截断 / refs 增删与旧实现一致（新夹具） |
| J4 | `check-all` 8 门、`check-ast` 0 failed + fixpoint、`check-seed` 两轮、goldens 25/25、`check-warnings` 0、`check-docs` + `--selftest`、`g1`/`g6`/`g8` |
| J5 | `p85` / `p88` 语料与 `emitted_after` live pin 重钉；`bootstrap/` 与 `MANIFEST.sha256` 同批 |
| J6 | 文档：方法速查表、`glossary`、中英镜像同批；无新增诊断标签（本卡不产生诊断） |

## 5 顺序

**与 LANG-37 同一批次**（两者都改 `lib/core/String.h.ct`，分开做会把 `p85`/`p88` 重钉与 dist 重出各做两遍）：

1. ARCH 定 `Str.concat` 签名与是否保留 `ct_str_concat`；
2. DEV 先做 rename + 删除 + 调用点迁移（纯机械，先让 J1 绿）；
3. 同批做 LANG-37 的 `.format()` / `print` 去模板 / `Str.fprintln(out)`；
4. 夹具与文档；
5. 全门禁 → `p85`/`p88` 重钉 → **D1 重出 dist**（一次）→ 所有者手工 tag（D3）。

> **顺序硬约束**：LANG-38 与 LANG-37 必须**落在同一棵最终树**上再重钉 pin、再出 dist，
> 否则 `emitted_after` 与 `MANIFEST.sha256` 要重来一遍。
