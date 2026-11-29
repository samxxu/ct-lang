# DOC-109 · 文档样例中的旧 std API（照抄编译失败）

| 项 | 值 |
| --- | --- |
| 模块 | docs（tutorial / glossary / language-spec / design）+ examples |
| 定性 | 文档缺陷（示例与现行 std 0.20.0 API 不一致） |
| 严重度 | **P0**（tutorial 的示例照抄编译失败，中英两版都受影响） |
| 依据 | [REV 评审 2026-11-29](../reviews/2026-11-29-non-snake-samples-review.md)；`language-spec §5.1` 命名契约 |
| 状态 | open |
| 负责人 | DEV（改写）；REV（复核） |
| 交付窗口 | **v1.2.0（tag 前）**——消费者文档随包发布，不能教不存在的 API |

## 1 问题

`tutorial` 与部分文档仍在使用 **pre-0.20 的 std API 名**（小驼峰）。这不是风格问题：
`std 0.20.0` 的实际方法是 snake_case，读者照抄会直接编译失败。

现行名字（`std 0.20.0` 实测）：

| 旧名（文档里） | 现行名 | 所在包 |
| --- | --- | --- |
| `checkEqInt` | `check_eq_int` | `std::test::Test` |
| `readFile` | `read` | `std::fs::FsOps` |
| `codepointCount` | `count_codepoints` | `std::utf8::Utf8Ops` |
| `toInt` | `to_int` | `std::str::CharStr` |
| `toLower` / `toUpper` | `lowercase(buf, cap)` / `uppercase(buf, cap)`（写缓冲区形态，不是原地变换） | `std::str::CharStr` |

## 2 位置清单

### P0 · tutorial（中英两版同改）

| 文件 | 行 | 现状 | 改为 |
| --- | --- | --- | --- |
| `docs/tutorial.md` | L588 | `a.toInt()` | `a.to_int()` |
| `docs/tutorial.md` | L911-912、L944 | `tp->checkEqInt(...)` | `tp->check_eq_int(...)` |
| `docs/tutorial.md` | L952 | `path.readFile(buf, 64)` | `path.read(buf, 64)` |
| `docs/tutorial.md` | L955 | `s.codepointCount()` | `s.count_codepoints()` |
| `docs/tutorial.md` | L961-962 | `"abc".toLower()` | `buf.lowercase(cap)`（写缓冲区形态） |
| `docs/tutorial.md` | L964-965 | `Utf8Ops.codepointCount()` | `Utf8Ops.count_codepoints()` |
| `docs/tutorial.en.md` | 同上各处 | 同上 | 同上（英文镜像逐处对应） |

### P1

| 文件 | 位置 | 问题 |
| --- | --- | --- |
| `docs/glossary.md` | L63 | `a.toInt()` → `a.to_int()`，或标注「旧名，仅历史说明」 |
| `docs/language-spec.md` / `.en.md` | L841、L845 | `toUpper` 的 `mut` 示例改为现行 `uppercase` 写缓冲形态，或换成仍存在的例子 |
| `docs/language-spec.md` / `.en.md` | 示例中的 `someIface` | 变量名改 snake（如 `some_iface`） |

### P2

| 文件 | 问题 |
| --- | --- |
| `docs/design/primitive-methods.md` | 设计表仍列 `toInt` / `startsWith` / `toUpper` / `toLower` 等旧名；改为现行名并注明生效版本 |
| `examples/wave1-demo/src/main.ct` | `hal::Clock.nowMs()` → `now_ms()` |

**不判违规**：`docs/history/**`、`battle/**`、`docs/phases/**`、`language-spec §5.1` 的反例表——历史证据，保留原样。

## 3 做法

1. **以 std 0.20.0 的包内 README 为准**核对每个方法签名，不要凭旧教程猜参数（尤其 `lowercase` / `uppercase` 是写缓冲区形态）；
2. 中文与英文镜像**同一提交**逐处对应修改，不得只改一侧；
3. 若某个旧名在 0.20.0 里确实没有等价方法（如原地 `toUpper`），改写成一个**能编译的新例子**，不要保留旧名；
4. 改完对每个改动块做编译核对：能放进 `docs/snippets` 的按片段流程走；不能的用临时 `ct build` 验证。

## 4 判据

| # | 判据 |
| --- | --- |
| J1 | `grep -rnE 'checkEqInt\|readFile\|codepointCount\|toLower\b\|toUpper\b\|toInt\b\|nowMs' docs/tutorial.md docs/tutorial.en.md docs/glossary.md docs/language-spec.md docs/language-spec.en.md` 为 **0**（历史目录除外） |
| J2 | 每个改动过的代码块都能编译（片段流程或临时 `ct build`），并在报告里给命令与输出 |
| J3 | 中英镜像逐处对应，`check-docs` 的英文镜像断言通过 |
| J4 | `python3 test/docs/check-docs.py` + `--selftest` OK |

## 5 关联

- 评审：[2026-11-29-non-snake-samples-review](../reviews/2026-11-29-non-snake-samples-review.md)；
- 命名契约：`docs/language-spec.md` §5.1；
- 收口表：C17 / 队列 Q-24（v1.2.0 tag 前）。
