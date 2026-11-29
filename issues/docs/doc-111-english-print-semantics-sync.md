# DOC-111 · 英文镜像的 `print` / `println` 语义同步（LANG-35 / S1a）

| 项 | 值 |
| --- | --- |
| 模块 | docs（`language-spec.en.md`、`tutorial.en.md`） |
| 定性 | 文档缺陷（英文镜像仍是 LANG-30 口径，与已 `verified` 的 LANG-35 相反） |
| 严重度 | **P1**（英文读者照抄会得到相反结论：EN 写“按 `len` 写全字节、`a\0b` 写 3 字节”，中文规范已是“格式串、首个 `\0` 截断”） |
| 依据 | [LANG-35](../lang/lang-35-unified-variadic-print.md) §7.10 F4（REV rev3 登记，建议另立 DOC）；LANG-35 已 `verified` |
| 状态 | superseded |
| 负责人 | DEV（英译改写）；REV（复核） |
| 交付窗口 | v1.2.0 tag 前若时间允许；否则随 v1.2.x 文档批次（英文镜像为 informative，AGENTS §0.4） |
| 处置证据 | — |

> 后续：本条的英文逐条同步由 [DOC-116](doc-116-english-full-retranslation.md) 全文重译承接；本条保留为历史记录。

## 1 问题（REQ 已独立核对行号）

| # | 位置 | 现状 | 应为 |
| --- | --- | --- | --- |
| T1 | `docs/language-spec.en.md:4981-4992` | §4.78 签名仍为零参 `void print();` / `void println();` | 三类型（`Str` / `String` / `CharStr`）统一为 `void print(...)` / `void println(...)`，与中文 §4.78 一致 |
| T2 | `docs/language-spec.en.md:5006-5017` | “Byte semantics” + “Zero allocation” 写 `fwrite(ptr, 1, len, stdout)`、`a\0b` 写 3 字节 | C 格式串透传：栈上 NUL 视图 + 唯一 `vfprintf(stdout, …)`，首个 `\0` 截断；`%` 需 `%%`；零实参输出自身 |
| T3 | `docs/language-spec.en.md` §4.78 全节 | 无长串阈值 | 补 32 KB 表：`n < 32768` 格式解释；`n >= 32768` 原始字节写出、`%` 不解析（`CT_STR_EMIT_STACK_CAP`） |
| T4 | `docs/language-spec.en.md:5271-5277` | §4.81 写 `print()` / `println()` 写出 NUL 字节，并列出 `ct_str_len` / `ct_str_write` / `ct_str_println` / … | 变参 + 共享内核 `ct_str_emit` + 两个适配器（`ct_str_emit_cstr` / `ct_str_emit_raw`）；四个旧固定参数导出已删除 |
| T5 | `docs/tutorial.en.md:2866-2894` | §22.1 仍是 LANG-30：零参、`a\0b` 写 3 字节、无变参示例 | 与中文 `tutorial.md` §22.1 对齐：变参示例、`%`/`%%`、首个 `\0` 截断、32 KB 阈值、一份实现 |

**口径确认**：英文镜像为 informative，中文为 normative（AGENTS §0.4）；改写不得引入中文没有的
新规则，也不得把“存储按 `len` 保留内嵌 `\0`”与“打印在首个 `\0` 截断”混写（见 DOC-110 §6.1）。

## 2 做法

1. 以中文 [spec §4.78](../../docs/language-spec.md) 与 [tutorial §22.1](../../docs/tutorial.md) 为
   源，逐段英译；保留英文镜像的交叉链接与标题锚点（`check-docs` 的 outline 断言会校验）。
2. §4.81 只改 `print` / `println` 相关段与 `ct_str_*` 列表，不重写 LANG-33 的加载/可见性规则。
3. §4.82（模板）若已同步则不动；若引用了 `Str.print` 的旧语义，同批修正。
4. 同一提交内改两个文件，不碰源码、版本、`lib/core`。

## 3 判据

| # | 判据 |
| --- | --- |
| J1 | `grep -n 'void print(\.\.\.)' docs/language-spec.en.md` 在 §4.78 / §4.81 各 ≥ 1；EN 不再出现零参 `void print();` |
| J2 | `grep -n 'CT_STR_EMIT_STACK_CAP\|32768' docs/language-spec.en.md docs/tutorial.en.md` 均 ≥ 1 |
| J3 | `grep -nE 'ct_str_write\|ct_str_print_cstr\|ct_str_println_cstr' docs/language-spec.en.md docs/tutorial.en.md` 为 **0** |
| J4 | 英文 §4.78 同时含 `vfprintf`、`first '\0'`（或等价截断句）、`%%` 三个要素；tutorial §22.1 有一处变参调用示例 |
| J5 | `python3 test/docs/check-docs.py` + `--selftest` OK；中英对应节号与锚点不变 |

## 4 关联

- [LANG-35](../lang/lang-35-unified-variadic-print.md)（§7.10 F4、§7.12 S1a）；
- [DOC-110](doc-110-readme-lang33-fact-sync.md) §6.1（两族语义，勿混写）；
- [DOC-107](doc-107-english-docs-reference-backlog.md)（EN-3 / S5 的 `language-spec.en.md` 基线）；
- 收口表：队列 Q-26（不阻塞 tag，所有者可裁量批次）。

## 5 承接

所有者 2026-11-30：英文版不逐条同步；本条的 `print`/`println` 英文修正并入 [DOC-116](doc-116-english-full-retranslation.md) 的中文定稿后全文重译。
