# LANG-52 · 字符串出口拆分：`print` / `println` 数据通道，`printf` 格式通道

| 项 | 值 |
| --- | --- |
| 模块 | `lib/core/Str.h.ct` / `String.h.ct` / `CharStr.m.ct` / `Str.shim.h` + language-spec + tests |
| 定性 | **破坏性 API/语义变更（P1，非 patch）**：把“写数据”和“格式化”拆成两种显式出口；`print` / `println` 不再解释 `%`，格式化迁移到 `printf` |
| 严重度 | **High（P1）**：旧 `println` 同时承担数据与格式化，数据路径经过 `ct_str_emit_cstr` 适配层；不可信文本存在格式串解释面，hello 产物也带格式化 kernel |
| 锚点 | 用户 2026-12-04 实测：`"hello".println()` 生成 C 依赖 `Str.shim.h` 的 `ct_str_emit_cstr`；`hello_str` 的 `--emit-c=single` 为 636 行 |
| 状态 | **verified** |
| 窗口 | **1.3.0**（破坏性 MINOR，随 v1.3.0 发布；不是 patch） |
| blocked-by | 空（决策已由 [D-039](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-039.md) 定；LANG-30 / LANG-35 的旧格式化语义由本条取代） |
| 负责人 | REQ（口径）；ARCH（D-039 / §4.78）；DEV（Str/String/CharStr 与 shim）；VERIFY（字节/格式/负例）；REV（golden 与 release 签收） |
| 依据 | `println` 是可变形参方法，旧实现把接收者当格式串交给 `ct_str_emit`；`"hello".println()` 也必须引入 `va_list` 适配层。数据出口不应有格式化能力，格式化应由 `printf` 显式选择 |
| 关联 | [D-039](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-039.md)、[REQ-STROUT-1](../../docs/planning/requirements-pool.md#req-strout-1--字符串出口必须区分数据通道与格式通道)、[LANG-30](lang-30-str-print-api.md)、[LANG-35](lang-35-unified-variadic-print.md)、[TEST-31](../testing/test31-emit-size-budget.md)、§4.78 |

## 1 决策

`Str` / `String` / `CharStr` 的出口分为两类：

| 出口 | 语义 | 生成 C |
| --- | --- | --- |
| `print()` / `println()` | 只写字节；`%`（含 `%n`）与内嵌 `\0` 都是数据；`println` 补一个 `\n` | `Str` / `String`：`fwrite` + `fputc`；`CharStr`：`fputs` / `fprintf("%s\n")` |
| `printf(...)` | 显式格式化；不自动换行 | `char *` 直映射 C `printf`；`Str` / `String` 经长度感知的 `ct_str_emit` |

`write` / `puts` 保留为数据通道兼容别名。删除 `ct_str_emit_cstr` / `ct_str_write_cstr`；`ct_str_emit` 仅保留给 `printf` 与编译器模板 raw 段。

## 2 验收

| # | 判据 | 证据 |
| --- | --- | --- |
| A1 | `"hello".println()` 的生成 C 不含 `ct_str_emit` / `ct_str_emit_cstr`，`main` 直接使用 `fprintf` / `fputs` / `fwrite` | `test/ast/lang30_print.sh`；`hello_lit` 21 行 |
| A2 | `String` 的 `println` 函数体是 `fwrite` + `fputc`，无 `va_start` / `va_list` / `ct_str_emit`；运行输出逐字节正确 | `test/ast/lang35_print.sh`；`hello_str` 117 行（旧 636） |
| A3 | `%`、`%n`、内嵌 `\0` 在 `print` / `println` 中只写字节；只有 `printf` 解释格式 | `test/ast/lang35_print.sh` data/format 对照 |
| A4 | `CharStr.print` / `println` 使用 `fputs` / `fprintf`；`CharStr.printf` 使用 C `printf`，`NULL` 为空串 | `test/ast/lang33_charstr.sh`；37 个映射 |
| A5 | `Str.printf` / `String.printf` 对字面量格式直接是 C `printf`；长度感知接收者走一次 `ct_str_emit`，不追加换行 | `lang35/data + printf split`、`lang30` printf 断言 |
| A6 | 树内无 `ct_str_emit_cstr` / `ct_str_write_cstr` 引用 | `grep` 为空；`Str.shim.h` 只留 `ct_str_emit` |
| A7 | 所有树内 `println(...)` 格式化调用已迁移为 `printf(...)`；spec / tutorial / idioms / stable-subset 已改写 | `check-docs: OK`；`lang30` / `lang35` 绿 |
| A8 | `hello_str --emit-c=single` ≤150 行且无格式化 kernel；`check-emit-size` 全绿 | `selfhost/check-emit-size.sh` 37 checks |
| A9 | 发布：`v1.3.0` tag / release 含源码、linux-x64、SHA256 与签名 | `994b604ef`；release `v1.3.0` |

## 3 证据（2026-12-04）

- 提交：`994b604ef`（`lang: split print/println data channel from printf format channel (D-039)`）。
- 发布：tag `v1.3.0`；GitHub Release 非 draft，资产 `ct-linux-x64.tar.gz`、`ct-src-v1.3.0.tar.gz`、`SHA256SUMS`、`SHA256SUMS.sig`。
- 测试：`lang30/str-print`、`lang32/r2`、`lang32/v`、`lang33/charstr`、`lang35/data + printf split`、`sh135/default-trim` 通过；`check-warnings` 710 ok；`check-emit-size` 37 checks OK；`p85` / `p88` 语料哈希已重签并通过。
- 体积：`hello_str` 的 `--emit-c=single` 从 636 行降到 99 行（按 `test/ast/emit_size` 夹具；用户 `Hello, Ct!` 版本 117 行），`println` 函数体为 `fwrite` + `fputc`。

## 4 迁移

- `"x=%d".println(x)` → `"x=%d".printf(x)`；需要换行写 `"x=%d\n".printf(x)`。
- 不可信文本直接用 `print` / `println` / `write` / `puts`，不要用 `printf`。
- `CharStr` 的 `.println()` 仍写 C 字符串到 `\0`；`Str` / `String` 的 `println` 保留内嵌 `\0`。

## 5 已知边界

- `Str` / `String` 单元仍 `#include "Str.shim.h"`（其它字符串方法使用 `ct_str_*`）；`println` 本身已不调用 shim，彻底去掉该 include 需要 SH-134 的单元拆分。
- `Str` / `String.printf` 对长度感知接收者保留一个 `ct_str_emit`（C 的 `va_list` 限制）；`char *printf` 是纯 C `printf`。
- 不做编译期格式串校验；格式正确性仍由调用者与 C 编译器负责。
- 没有新增 `printlnf`；换行由格式串中的 `\n` 表达。
