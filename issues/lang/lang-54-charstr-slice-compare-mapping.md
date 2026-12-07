# LANG-54 · core `CharStr` 的 `slice` / `compare` 映射与 C shim 不一致

| 项 | 值 |
| --- | --- |
| 模块 | `lib/core/CharStr.m.ct` / `lib/core/Str.shim.h` / `test/ast/lang33_charstr.sh` |
| 定性 | **核心映射不一致（build break）**，不是 std 的 shim 问题；不改语言语义、C ABI 或 `Str` / `String` 行为 |
| 严重度 | **P1**：任何消费方在 ct 1.3.2 对 `char *` 调用 `.slice(...)` / `.compare(...)` 都会编译失败 |
| 锚点 | std 侧 `tests/str` 遗留测试（std issue 0019）；std 在 ct v1.3.2 下 25/25，仅该测试暴露 |
| 状态 | **verified** |
| 窗口 | **1.3.3（patch，2026-12-06 已排期）**；从 `v1.3.2` 单独切，独立于 REF-1，不阻塞执行方 |
| 负责人 | DEV（映射 + 回归）；VERIFY（Linux/GCC、macOS/clang）；REV（映射数与 golden） |
| 依据 | 外部报告（2026-12-06）；[`CharStr.m.ct`](../../lib/core/CharStr.m.ct#L75-L79)；[`Str.shim.h`](../../lib/core/Str.shim.h#L293-L307)；[`lang33_charstr.sh`](../../test/ast/lang33_charstr.sh#L286-L325) |
| 关联 | [LANG-33](../../test/ast/lang33_charstr.sh)、[LANG-52](lang-52-print-data-channel.md)、[v1-PH-3](../../docs/phases/v1-PH-3/card.md) |

## 1 现象

Ct 层映射文件声明：

- `slice(...) -> ct_str_slice(...)`
- `compare(...) -> ct_str_compare(...)`

但 core 的 C 头只提供：

- `ct_str_slice_copy(const char *s, int start, int end, char *out, int cap)`
- `ct_str_compare_cstr(const char *a, const char *b)`
- `ct_str_compare_n(const char *a, int alen, const char *b, int blen)`

没有 `ct_str_slice` / `ct_str_compare`。生成的 C 因此报：

```text
error: call to undeclared function 'ct_str_slice'
  note: 'ct_str_slice_copy' declared here
error: call to undeclared function 'ct_str_compare'
  note: 'ct_str_compare_n' declared here
```

`compare_locale` / `compare_ignore_case` / `compare_with` / `compare_prefix` 的映射正确；只有这两个是坏的。

## 2 根因

`CharStr.m.ct` 的映射名与 `Str.shim.h` 的实际函数名漂移。`ct_str_slice_copy` 与 `ct_str_compare_cstr` 已存在且签名完全匹配，属于“改名后映射未同步”，不是缺实现。

## 3 复现

```text
$ ct --version
ct v1.3.2

$ cat >/tmp/charstr_repro.ct <<'EOF'
int main(void) {
    char buf[32];
    char *s = "hello";
    if (s.slice(1, 3, buf, 32) != 0) return 1;
    if ("abc".compare("abd") != -1) return 2;
    if ("abc".compare("abc") != 0) return 3;
    return 0;
}
EOF

$ ct build -I . /tmp/charstr_repro.ct -o /tmp/charstr_repro
```

## 4 修复建议（二选一，推荐 A）

**A. 改映射（推荐，改动最小且签名完全匹配）**

```text
-    slice(s, start, end, out, cap) -> ct_str_slice(s, start, end, out, cap);
+    slice(s, start, end, out, cap) -> ct_str_slice_copy(s, start, end, out, cap);

-    compare(s, other) -> ct_str_compare(s, other);
+    compare(s, other) -> ct_str_compare_cstr(s, other);
```

`ct_str_slice_copy` 的边界行为与旧 `slice` 一致（反向区间、越界返回 -1）；`ct_str_compare_cstr` 内部用 `ct_str_compare_n` + `ct_str_len`，对 NUL 结尾的 `char *` 语义正确。

**B. 补兼容名**

在 `Str.shim.h` 增加 `ct_str_slice` / `ct_str_compare` 两个 `static inline` wrapper。若选 B，需确认不与未来 ABI 冲突，并保留两个名字的文档。**默认选 A。**

## 5 验收

| # | 判据 |
| --- | --- |
| A1 | 原始 repro 在 1.3.2 源码上构建通过，运行返回 0 |
| A2 | `slice` 三例：`"hello".slice(1,3)` → `"el"`，rc 0；`slice(4,2)` → rc -1；`slice(0,9)` → rc -1 |
| A3 | `compare` 三态：`"abc"` vs `"abd"` → -1；相等 → 0；`"abd"` vs `"abc"` → 1 |
| A4 | core 现有测试全绿；Linux/GCC 与 macOS/clang 至少各跑一次 |
| A5 | 交付给出 commit、版本与验证输出；std 侧不需要改 `requires`（`>=1.3.0` 接受修复版） |
| A6 | 回归用例落在 ct-lang 自己的 core 测试里，不依赖 std 的测试 |

## 6 边界

- 不改 std 仓库；std 已删除 `tests/str`，不要求恢复。
- 不重命名 `ct_str_slice_copy` / `ct_str_compare_n` / `ct_str_compare_cstr`。
- 只改这两个映射（或补两个 wrapper），不顺手改 `Str` / `String` 的行为。
- `CharStr` 的映射数保持 37；`lang33_charstr.sh` 的 S2 形状断言不改。

## 7 本地核验（临时，未入库）

2026-12-06 曾用 A 方案做过一次临时验证，结果：

- `lang33_charstr.sh` 20/20 OK（新增 slice/compare 正负例）；
- 原始 repro 构建通过、运行 rc=0；
- `g6` / `check-docs` 通过。

该临时改动已撤回，代码以执行方实现为准；本卡只记录需求与验收。

## 8 排期与发布路径（2026-12-06）

- **版本**：`1.3.3`（patch）；不是 MINOR，不占 phase，不进入 `1.4.0` 范围。
- **基线**：tag `v1.3.2`。只 cherry-pick 本卡改动（`CharStr.m.ct` + `lang33_charstr.sh`），**不混入 REF-1 提交**。
- **执行**：由执行方在 REF-1 空档执行；本卡不阻塞 REF-1，也不要求执行方切换当前工作树。
- **发布门禁**：A1–A6 + `lang33_charstr.sh` 全绿 + `g6` / `check-docs` + Linux/GCC 与 macOS/clang 各一次。
- **不做**：不 bump `CTC_VERSION` 到 1.4；不 tag/push；不动 `bootstrap/`；不改 std。
- **发布顺序**：1.3.3 独立先发；REF-1 的 R6-2c、55 条 import、14 目录迁移仍按原排期，不被本 patch 阻塞。

## 9 处置（2026-12-06）

- A 方案：`slice -> ct_str_slice_copy`、`compare -> ct_str_compare_cstr`。
- `lang33_charstr.sh` S7 覆盖 slice 三例、compare 三态；原始 repro `ct build`/运行 rc=0。
- 发布 `1.3.3`；release 分支从 `v1.3.2` 单独切，主树 cherry-pick 映射与测试。
