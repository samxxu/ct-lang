# STD 包交接：JSON 缺口中的 std 项（2026-12-08）

| 项 | 值 |
| --- | --- |
| 来源 | `ct-json/docs/review/2026-12-08-ct-json-gap-register.md` |
| 基线 | `ct v1.4.0`、`ct/std 0.25.0` |
| 归属 | STD 包仓库；**不改 Ct 编译器/语言** |
| 目的 | 让 JSON 包能在不引入 C 边界、不逐 token 泄漏的前提下实现 parse/emit |

## 1. 需要 STD 处理的项

### S-1（对应 G-12）按长度的字符串/数字/UTF-8 入口

现状：

- `CharStr.parse_long_long(char *, long long *)`、`parse_real(char *, double *)` 只接受 NUL 结尾 `char *`；
- `Utf8Ops.decode` / `count_codepoints` / `encode` 的宿主是 `char *`，没有长度参数；
- `Str` 是 `{const char *ptr; int len}`，可含内嵌 `\0`；
- 桥接只能 `Str.to_string().cstr()`，而 `cstr()` 内部 `malloc`，Ct 表面没有释放裸指针的入口。

请求（任一方案）：

1. 增加按长度入口：
   - `parse_long_long(Str, long long *)`
   - `parse_real(Str, double *)`
   - `Utf8Ops.decode(Str, int off, int *)`
   - `count_codepoints(Str)`
2. 或提供明确的 `cstr_alloc` / `cstr_free` / 借用式 NUL 视图；
3. 或把 `Str` 纳入 `CharStr` / `Utf8Ops` 的宿主类型。

验收：

- 含内嵌 `\0`、尾随字节、非 ASCII 的 `Str` 切片可解析/校验；
- `leaks` 为 0；
- 不要求 JSON 侧走 C 边界。

### S-2（对应 G-13）growable `String` builder

现状：

- `String.concat(Str)` 每次返回新分配；
- `String.ptr` / `len` 不是 `pub`，无法原地写；
- `Vec<char>` 没有到 `String` / `char *` 的批量转换入口。

影响：JSON emit 用 `out = out.concat(piece)` 是 O(n²)；自建 `Vec<char>` 又缺转换。

请求：

- `StringBuilder`：`append(Str)` / `append_byte` / `reserve` / `take()` / `as_str()`；
- 或 `String.reserve` + `append`；
- 明确 `take()` 的所有权与空 builder 行为。

验收：

- 1 MB 文档 emit 时间随长度近线性；
- 无每片段分配；
- 现有 `String.concat` 行为不回归。

### S-3（对应 G-20）`Map` 大对象性能

现状：

- `Map<String,V>` 是插入序数组 + 线性扫描；
- K=4 无感，K 千级每对象约 0.5 ms 量级；
- 需要保留插入序、last-wins 语义。

请求：

- 给出 K=4/64/1024 的插入/查找基准；
- 评估开放寻址/辅助索引等方案；
- 明确是否接受“K 千级 O(K²)”作为已知边界；
- 任何优化必须保持插入序与 last-wins。

## 2. 不属于 STD 的项

- G-01/G-02/G-03：Ct 编译器所有权缺陷；
- G-10/G-11/G-14：Ct 语言/codegen/告警；
- G-15：Ct 侧借用文档契约；
- G-21：JSON 侧文法校验；
- G-22：Ct 的 `ct get` 消费链验证。

## 3. 回复格式

请按 S-1/S-2/S-3 逐项回复：

- 受理/拒绝；
- 采用哪个 API 方案；
- 目标 std 版本；
- 验收命令与原始输出；
- 是否需要 Ct 侧配合（若需要，另提，不在本交接中预设）。

## 4. 一句话

> **STD 只需补“按长度 API、StringBuilder、Map 大 K 性能”三块；Ct 编译器侧的 P0 由 Ct 自己修，JSON 侧文法校验由 JSON 自己修。**
