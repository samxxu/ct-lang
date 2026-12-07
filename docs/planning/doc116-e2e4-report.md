# DOC-116 E2–E4 交付报告（英文镜像全文重译/同步）

| 项 | 值 |
| --- | --- |
| 卡片 | [DOC-116](../../issues/docs/doc-116-english-full-retranslation.md) |
| 工作树 | `.temp/wt-doc116`（分支 `issue/doc116`，基线 HEAD `1eadf6515`） |
| 版本 | v1.3.4（未 bump、未 tag、未 push） |
| 日期 | 2026-12-07 |
| 口径 | 中文 normative，英文 informative；英文镜像文件头保留 “Chinese is normative” |
| 范围 | 24 份 `*.en.md`（DOC-106 配对规则），含 README / language-spec / tutorial / guide 及其附录 |

## 1 E1 基线复核

重译前按 [`zh-doc-freeze-v135.md`](zh-doc-freeze-v135.md) 复核冻结提交 `ea2a3f0d1` 的四个中文源，`sha256` 全部一致，未发生“冻结后变更”：

| 文件 | 冻结 sha256 | 本次复核 |
| --- | --- | --- |
| `README.md` | `ebf985c935caa1c17d811109f836e46d0899ca70e7d0252121a61fa74d0dbbf1` | 一致 |
| `docs/language-spec.md` | `b6ee75070924312cf730d273675107a5e7cdf0a514c0b830c96d8621373a4cfb` | 一致 |
| `docs/tutorial.md` | `61db42073467f50b210a5a07e8663fe732eb3cb2ccef2a92273b411649adcb1c` | 一致 |
| `docs/guide-for-c-programmers.md` | `90b536edb97accc83cf28f49e95bacfe5dc556b470260a5fa4a9b43044d4f74b` | 一致 |

## 2 E2 翻译/同步方式

以冻结中文为唯一事实源，逐节对照英文镜像；不以旧英文为底稿逐句 patch。按文件形态分三类：

- **全篇重译**：正文全部按中文重写，保留代码块、`// source:` 标记与结构：`README.en.md`、`docs/guide-for-c-programmers.en.md`、`docs/idioms.en.md`、`lib/core/README.en.md`。
- **全文逐节同步**：逐节核对后重译发生漂移的节，其余节确认一致后保留；重译节在表中列出。
- **全文逐节核对**：结构、术语、数值断言、链接四类断言与中文一致，未产生改动。

### 2.1 逐文件结果

| 文件 | 中文行 | 英文行 | 结构（H2/H3） | 处理 | 英文 sha256 前 12 位 |
| --- | ---: | ---: | --- | --- | --- |
| `README.en.md` | 365 | 408 | 11 / 4 | 全篇重译；同步 v1.3.4、10 道硬门禁、`--check-level`、稳定子集 | `6581d45a233f` |
| `docs/README.en.md` | 187 | 205 | 7 / 1 | 全文逐节同步；硬门禁计数 8 → 10 | `6092f9983b10` |
| `docs/bindings-and-patterns.en.md` | 888 | 966 | 9 / 0 | 全文逐节同步；重译 §1 异构值、§2 变参 shim、§3 函数指针、§5 `own` 与工厂，并去掉与中文不一致的多余 `#include` | `a453e8daa13d` |
| `docs/c-interop-semantics-matrix.en.md` | 60 | 79 | 3 / 0 | 全文逐节核对：矩阵行为与中文一致 | `506e6081c7e1` |
| `docs/c-shim-contract.en.md` | 233 | 267 | 8 / 4 | 全文逐节同步；补译 §1 `Str` 只读 `const` 契约（LANG-47） | `7e6dc886f16a` |
| `docs/closure-conventions.en.md` | 164 | 202 | 8 / 0 | 全文逐节核对：闭包三层模型与中文一致 | `b787ac2d920f` |
| `docs/construction.en.md` | 226 | 274 | 9 / 5 | 全文逐节核对：vptr 构造语义与中文一致 | `f54ecc2d8009` |
| `docs/ct-pkg-index.en.md` | 82 | 101 | 5 / 0 | 全文逐节核对：索引契约与中文一致 | `8fc995a010f8` |
| `docs/ct-pkg.en.md` | 55 | 69 | 5 / 0 | 全文逐节核对：`ct-pkg` 命令面与中文一致 | `ac139e1bdc40` |
| `docs/diagnostics/codes.en.md` | 127 | 146 | 6 / 0 | 全文逐节核对：63 个诊断码逐行对齐（门禁校验） | `1a15fa45423b` |
| `docs/dist.en.md` | 193 | 220 | 7 / 1 | 全文逐节同步；重写 §1 安装形态、§4 验收（含 `check-dist-install.sh`）、§5 生成 C 确定性 | `9cd75b56dc6a` |
| `docs/guide-for-c-programmers.en.md` | 620 | 694 | 11 / 9 | 全篇重译；修正 `test/pkg/run.sh` / `test/run.sh` 计数、`Str` 位置矩阵、`const` 契约 | `7e4a533db03f` |
| `docs/idioms.en.md` | 169 | 219 | 13 / 1 | 全篇重译；briefing 由中文改为英文，修正 `core::CharStr` 零 import、ADT payload 与 `own` 相关事实 | `78bf0a07385a` |
| `docs/language-spec.en.md` | 4664 | 5899 | 49 / 77 | 全文逐节同步；重译 §1 入口表、§4.51、§4.56、§4.57、§4.70、§4.81、§4.82，并翻译 §1 顶层构造清单 | `19b8f82133fc` |
| `docs/llm-guide.en.md` | 83 | 95 | 6 / 0 | 全文逐节核对：助手口径与中文一致 | `33ca89cbba33` |
| `docs/memory-guide.en.md` | 635 | 705 | 18 / 11 | 全文逐节同步；同步 `E-MEM-001`、`own` 的工厂调用与约束表、移交型工厂样例、决策图与 arena 风险 | `4c4052130879` |
| `docs/package-coding-conventions.en.md` | 189 | 198 | 9 / 0 | 全文逐节核对：包编码条款与中文一致 | `657a49a0dcc7` |
| `docs/package-guide.en.md` | 379 | 497 | 10 / 8 | 全文逐节核对：`ct.pkg` / `--lib` / store 契约与中文一致 | `9fa4595619b9` |
| `docs/patterns.en.md` | 267 | 300 | 9 / 0 | 全文逐节同步；§1 全节重译（补回“探针不查泄漏告警 / `factory_method` 需 allow”与 Observer 堆对象样例） | `619534068eee` |
| `docs/polymorphism.en.md` | 223 | 258 | 10 / 4 | 全文逐节核对：接口多态边界与中文一致 | `271f4e5f4446` |
| `docs/std-catalog.en.md` | 91 | 108 | 4 / 0 | 全文逐节核对：std 入口与中文一致 | `1fa8db34e226` |
| `docs/tutorial.en.md` | 2653 | 2995 | 27 / 41 | 全文逐节同步；§11 命令行表补 `--emit-c=single`，`--emit-c` 改为“用户 TU + `ct_runtime.c/.h`” | `3903598d3a57` |
| `examples/README.en.md` | 209 | 229 | 12 / 0 | 全文逐节核对：样例索引与中文一致 | `f9c667361e45` |
| `lib/core/README.en.md` | 239 | 303 | 9 / 2 | 全篇重译；修正“`CharStr` 仍在 std 包”、八单元/九槽、`const char *ptr`、字符串族表与 SH-120 | `da1a58051657` |

## 3 关键事实核对

以下事实逐项在英文中核对（中文为准，不新增英文事实）：

| 事实 | 落点 | 结果 |
| --- | --- | --- |
| `print` / `println` 是数据通道，`printf` 是格式通道（不自动换行，`%n` 只对常量格式串） | README §3、guide §22、idioms §1/§11、spec §4.78/§4.82 | 一致 |
| `Str` / `String` 保留内嵌 `\0`，`char *` 在首个 `\0` 截断 | README §3/§7、guide §3、lib/core README | 一致 |
| `core::CharStr` 零 import；std 0.20 的 `std::str::CharStr` 在 0.21 删除，迁移期 core 胜出并 warning | README §8、idioms §3、lib/core README、spec §4.81 | 一致 |
| `Str.ptr` 自 LANG-47 起为 `const char *`；`ct_str_view(const char *, int)` 收窄；旧 `.o` 不得复用 | guide §3.2、c-shim §1、spec §4.56/§4.70、lib/core README | 一致 |
| `own` 接受 `malloc` / `calloc` / 返回 `struct X *` 的工厂调用；`= 0` 不登记 AutoDrop | bindings §5、memory-guide §2/§7.2、spec §4.51 | 一致 |
| `E-MEM-001` 在调用点报错，覆盖同单元一层摘要 | memory-guide §5.2/§10/§15 | 一致 |
| v1.3.4；10 道硬门禁；`--check-level` 默认 `error` | README §1/§8/§9、docs/README §4 | 一致 |
| `--emit-c` 为 multi（用户 TU + `ct_runtime.c/.h`）/ `--emit-c=single`（单文件、`/* file.ct:NN */`） | tutorial §11、spec §1、dist §1 | 一致 |
| ADT owning payload 按 retain/release 浅共享；裸 `Str` 不能作 payload | idioms §2/§7、guide §4、spec §4.73 | 一致 |
| `Map` 插入序、`Str` 键深拷贝、`foreach` 的 `Str` 键只借不 release | spec §4.51、lib/core README | 一致 |

## 4 E3 门禁与结构断言

结构对齐不止 H1/H2 计数：对 24 对文件逐份比较标题层级序列（H1–H6，跳过代码围栏），**24/24 序列完全相同**。`check-docs` 的 EN 断言同时覆盖配对、`// source:` 集合、链接与锚点、`## English` 禁用、`Chinese is normative` 文件头：

```console
$ python3 test/docs/check-docs.py
spec pin: skipped (spec not found)
check-docs: OK (5939 relative links in 627 files, 2516 fragment(s) in 1114 Markdown files, v1.3.4, 10 hard gates, 73 phase status, 8 适用版本 header(s), 2 superseded link(s), 44 signoff(s), 12 briefing item(s), 34 J-6 row(s), 41 stability row(s), 2 compat marker(s), 20 capability row(s), 0 bare CT + 0 bare ct in 134 active file(s), 4 README snippet source(s), 125/125 outline entr(ies), 3 spec line anchor(s) in 3 ledger entr(ies), 63 diagnostic code(s), 689 EN link(s) in 24 English mirror(s))
design window: ok (73/12)
```

- EN 镜像：24；EN 链接：689；spec 目录：125/125 条可解析。
- 英文文件头全部含 “Chinese is normative”；无 `## English` 段。
- 英文内部锚点由 `check-docs` 的 fragment 检查覆盖（README / guide / spec 互链均在本轮验证）。

## 5 E4 改动边界

```console
$ git diff --stat
 15 files changed, 1213 insertions(+), 830 deletions(-)
```

英文改动为 12 份 `*.en.md`，其余为 DOC-116 卡片、计划/路线图状态与本报告；中文源四件 `sha256` 与冻结表一致（见 §1），未改源码、未改 `CTC_VERSION`、未 bump 版本、未 tag、未 push。

- 未改任何中文事实；中文源未编辑。
- 未新增英文代码块副本（`docs/snippets` 无 `.en.` 文件，门禁校验）。

## 6 残余与建议

1. 英文为 informative；语义冲突以中文为准。本轮以“逐节对照 + 漂移节重译”完成全文同步，未把每一段都替换成全新措辞；`README` / `guide` / `idioms` / `lib/core README` 为整篇重写。
2. REV 抽查建议优先看本轮重译节：spec §4.51 / §4.56 / §4.57 / §4.70 / §4.81 / §4.82，guide §3.2 / §6.1 / §7.1，memory-guide §5.2，bindings §5，patterns §1。
3. 后续中文若变更，按冻结规则在 DOC-116 处理记录登记并重译对应节；不得让英文镜像静默落后。
