# DOC-109 · 文档样例中的旧 std API（照抄编译失败）

| 项 | 值 |
| --- | --- |
| 模块 | docs（tutorial / glossary / language-spec / design）+ examples |
| 定性 | 文档缺陷（示例与现行 std 0.20.0 API 不一致） |
| 严重度 | **P0**（tutorial 的示例照抄编译失败，中英两版都受影响） |
| 依据 | [REV 评审 2026-11-29](../reviews/2026-11-29-non-snake-samples-review.md)；`language-spec §5.1` 命名契约 |
| 状态 | verified |
| 负责人 | DEV（改写）；REV（复核） |
| 交付窗口 | **v1.2.0（tag 前）**——消费者文档随包发布，不能教不存在的 API |
| 处置证据 | 实现 `747d2d9f`（`docs(DOC-109): tutorial/spec/design/examples 改用 std 0.20 snake_case API`，8 文件 +75/−58：tutorial 中英、glossary、language-spec 中英、design/primitive-methods、wave1-demo README 与 `main.ct` 逐处改为现行 std 0.20.0 名）；未过项修复 `e3ffbe71`（`docs(DOC-109): 修 REV 未过项（J2/F1/F2/hal 注记）`，5 文件 +137/−58：Test / native OO 块补 `--c-boundary=allow` 与 `import` / `main`、`lowercase` / `uppercase` 改为「写 `out`、`cap` 含 NUL、成功 0 / 失败 `-1`」、design 明确 `int` 无这两个方法、wave1 保留 `now_ms` 并声明外部 hal 未检出 + CI `if:false`）；复核报告 [2026-11-30-doc-109-111-rev.md](../../docs/reviews/2026-11-30-doc-109-111-rev.md)（REV，非作者，§2 / §6 判 `verified`，未过项 0，仅余 F4 非阻断建议）；门禁末行 `check-docs` / `g1` / `g6` 均 OK（原文见文末 §6.5）；EDITOR 签收 2026-11-30（非作者，只落状态与证据） |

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

## 6 处置（EDITOR 签收，2026-11-30，非作者）

> 状态 `verified` 依 REV 复核报告 [2026-11-30-doc-109-111-rev.md](../../docs/reviews/2026-11-30-doc-109-111-rev.md) §2 / §6：J1 / J3 / J4 通过；J2 的可执行块在固定树 `e3ffbe71` 上复跑通过（Test / native OO 中英四块 build=0、各 `2 checks, 0 failures`）；第一轮 F1 / F2 / F5 与 EN `:2862` 已修，F3 已补 import 说明；唯一保留项是 F4（`mut` 例子的非阻断建议）。EDITOR 只落 `状态` 与 `处置证据`、追加本段，不改 §1–§5 的判据与范围，不改源码 / 版本 / `tag 前置`。

| 项 | 落点 |
| --- | --- |
| 实现 | `747d2d9f`：`docs(DOC-109): tutorial/spec/design/examples 改用 std 0.20 snake_case API`（8 文件 +75/−58）。tutorial 中英、glossary、language-spec 中英、design/primitive-methods、wave1-demo README 与 `main.ct` 逐处改为现行 std 0.20.0 名 |
| 未过项修复 | `e3ffbe71`：`docs(DOC-109): 修 REV 未过项（J2/F1/F2/hal 注记）`（5 文件 +137/−58；父提交 `1a68a6cb`，`747d2d9f` 为其祖先）。Test / native OO 块补 `--c-boundary=allow` 说明与 `import` / `main`；`lowercase` / `uppercase` 改为「写 `out`、`cap` 含 NUL、成功 0 / 失败 `-1`」；design 明确 `int` 无这两个方法；wave1 保留 `now_ms` 并声明外部 hal 未检出 + CI `if:false` |
| 复核报告 | [2026-11-30-doc-109-111-rev.md](../../docs/reviews/2026-11-30-doc-109-111-rev.md)（REV，非作者）：§2.1–§2.6 逐条对照 J1–J4 与 F1–F5，§4 门禁末行，§5 未覆盖声明（wave1 外部依赖、未重建编译器、`/tmp/doc109rev2` 一次性提取树） |
| 边界 | 两个提交只改文档与样例（`docs/**`、`examples/wave1-demo/**`），不碰编译器 / `lib/core` / 版本落点 / tag；复核与签收均未 push/tag |
| 签收 | EDITOR（2026-11-30，非作者）：只改 `状态` 与 `处置证据`，并追加本段；结论归 REV，复核证据不可由签收替代 |

### 6.1 J1 的显式例外（§5.1 反例表）

J1 字面 grep 仍有 10 行命中，全部落在 `language-spec` §5.1「源码命名约定」的规则行 / 反例表（中文 `2185`–`2237`、EN `2635`–`2707`），是该节自身保留的旧名反例；按 issue §2 末「不判违规」排除后，`tutorial.md` / `tutorial.en.md` / `glossary.md` 计数均为 0。J1 按此显式例外读，不改判据文本。

### 6.2 wave1 / hal 外部依赖风险（已声明，不计未修复）

| 项 | 事实 | 落点 |
| --- | --- | --- |
| 调用 | demo 调 `hal::Clock.now_ms()`，与 `v0-PH-18` 卡片记录的 `Clock(now_ms)` 契约一致 | `examples/wave1-demo/src/main.ct:56-57`；`docs/phases/v0-PH-18/card.md:107` |
| 声明 | README 与源码注释均写明：`hal` / `hal-posix` 是外部仓、本仓无检出、调用无法本地核实；tag 重发后复验再启用 job | `examples/wave1-demo/README.md:29-33`；`main.ct:32-37` |
| 不可构建 | `ct build examples/wave1-demo/src/main.ct` → `ctc: cannot resolve import 'hal/Uart'`，exit 1 | 本机无 `hal` 包 |
| CI | `packages.yml` 两个 wave1 job 均 `if: false` | `.github/workflows/packages.yml:52` / `:94` |

结论：wave1 样例是**已声明的外部依赖风险**（`hal` / `hal-posix` 未发布、本机未安装；未读其他项目工作树，DB-3），不按未修复缺陷计；恢复条件是 `ct-pkg/hal` re-tag 后复验 `now_ms` 并删除 `if: false`。不阻塞 DOC-109 的 `verified`。

### 6.3 Test / native OO 块需 `--c-boundary=allow`

`std 0.20.0` 的 `test` / `arena` 单元仍含 `#include`，包默认 strict，所以 tutorial 的两个 `std` 块直接 build 会报：

```console
Test.h.ct:24:1: error: a strict C boundary forbids '#include'; use .m.ct or <base>.shim.h
```

（OO 块报 `Arena.h.ct:27:1` 同一错误，exit 1。）`e3ffbe71` 已在这两个块后写明需要显式 `--c-boundary=allow`（或在自己 `ct.pkg` 写 `c-boundary = allow`），并补齐 `import` / `main`；加该参数后 build exit 0、运行 `2 checks, 0 failures`，中英四块（Test / OO × zh / en）均实跑通过。落点：`docs/tutorial.md:901-915`（块）+ `:917-921`（边界说明）/ `:933-965`（块）+ `:969-970`；`docs/tutorial.en.md:1004-1018` + `:1020-1024` / `:1040-1072` + `:1076-1077`。

### 6.4 `lowercase` / `uppercase` 的返回与缓冲区语义

现行写法是写缓冲区形态，不是原地变换：`lowercase(out, cap)` / `uppercase(out, cap)` 接收者只读，结果写 `out`；`cap` 是 `out` 的总字节数（含结尾 NUL）；成功返回 0，放不下或指针为 `NULL` 返回 `-1`。`"abc".lowercase(buf, 16)` 对字面量安全，但 `buf` 必须可写。设计侧同时明确 `std 0.20.0` 只把 `uppercase` / `lowercase` 挂在 `char` 宿主，`int` 宿主没有这两个方法（`char *` 宿主是同名写缓冲区重载）。

落点：`docs/tutorial.md:986-988`、`docs/tutorial.en.md:1094-1097`、`docs/design/primitive-methods.md:19-24` / `:114` / `:118-122`。

### 6.5 门禁末行（签收实跑）

```console
$ python3 test/docs/check-docs.py | grep '^check-docs:'
check-docs: OK (4186 relative links in 507 files, 2133 fragment(s) in 904 Markdown files, v1.2.0, 8 hard gates, 73 phase status, 8 适用版本 header(s), 2 superseded link(s), 26 signoff(s), 12 briefing item(s), 34 J-6 row(s), 39 stability row(s), 3 compat marker(s), 20 capability row(s), 0 bare CT + 0 bare ct in 98 active file(s), 4 README snippet source(s), 125/125 outline entr(ies), 3 spec line anchor(s) in 3 ledger entr(ies), 47 diagnostic code(s), 640 EN link(s) in 24 English mirror(s))
$ python3 test/docs/check-docs.py --selftest | tail -1
english-mirror selftest: OK (16 cases)
$ bash tools/check.sh g1 | tail -1
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
$ bash tools/check.sh g6 | tail -1
g6: OK (343 issues; open=4 verified=320 rejected=13 deferred=3 superseded=3)
```

本工作树 `issue/doc109edit`（HEAD `9a7cc821`）上签收实跑；未跑 `g4` / `g8`（REV 已在 `e3ffbe71` 固定树跑 `g4` / `g6`，`g8` 在 `main` 跑，见报告 §4）。
