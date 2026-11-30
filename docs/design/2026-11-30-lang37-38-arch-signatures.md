# ARCH 签名：LANG-37（模板出口）+ LANG-38（内置层命名退场）

| 项 | 值 |
| --- | --- |
| 日期 | 2026-11-30 |
| 席位 | ARCH（本对话内执行，所有者授权“你直接安排就可以”） |
| 对象 | [LANG-37](../../issues/lang/lang-37-template-literal-outlet.md)（EDITOR 七审批准）、[LANG-38](../../issues/lang/lang-38-builtin-string-helper-naming.md)（EDITOR 七审批准） |
| 基线 | 所有者三次裁定：① 进 1.2 tag 前；② template 归口 `format`、print 透传；③ 只留 `format` 单一入口（无 `format_into`），写出方法按 spec §5.1 命名 `print_to` / `println_to` |
| 锚点 | HEAD `63d0e9cb`；`lib/core/Str.h.ct` / `String.h.ct` / `Str.shim.h` 现状全部实读 |

## 1 LANG-37 签名

### 1.1 `.format()` → `String`（模板唯一入口）

**形态**：与今天的模板一致，是**编译器展开**，不是 `impl` 方法——字面量接收者 + 方法名
`format` 触发解析（替换原 `print`/`println` 触发位）。展开产物是 `String` **值表达式**
（D035-3b“模板不能出现在值位置”随触发位移到 `format` 后自然解除：`format` 本来就是值位置用法）。

**接收者**：字符串字面量（含占位或不含占位均可；无占位时等价 `to_string()` 语义的拷贝）。

**占位白名单与渲染规则**（逐类型定形，DEV 不得扩展）：

| 占位类型 | 渲染 | `\0` 语义 | NULL 语义 |
| --- | --- | --- | --- |
| `Str` / `String` | 按 `ptr`/`len` 全量字节（数据，不解析 `%`） | **不截断**（len 权威） | `ptr==0` → 0 字节 |
| `char *` | `ct_str_len(p)` 字节（NUL 终止测量） | 首 `\0` 截断（C 串语义，与 LANG-35 一致） | `ct_str_len(NULL)=0` → 空（不崩，跨平台确定） |
| `int` / `long` | 十进制（`%ld`，`int` 提升到 `long`） | — | — |
| `bool` | `true` / `false` | — | — |

**转义**：`{{` / `}}` → 字面 `{` / `}`，**仅在 `.format()` 语境**；其余花括号按既有 D035
规则（`{}`、未闭合、`{1+}` 等负例触发位置从 print 迁到 format，标签号不变）。

**生成 C 形态**（编译器展开为定形序列，单点分配 + 追加）：

```c
/* "a {x} b" 展开示意（x : int） */
String t0 = ct_str_alloc("a ", 2);          /* 首段字面量 */
ct_str_append_int(&t0, (long)(x));          /* 标量占位 */
ct_str_append_lit(&t0, " b", 2);            /* 尾段字面量 */
```

**新增 shim 内核**（`Str.shim.h`，全部 `static inline`，遵守 D-036 D5“头文件内、零导出”；
`ct_str_append` 系是唯一新增分配面）：

```c
/* 按 n 字节增长 dst 的 payload（realloc hdr 块，refs 不变）；OOM 返回 -1，dst 不变。 */
static inline int ct_str_append(String *dst, const char *p, int n);
/* 追加一段字面量（数据，不解析 %）。 */
#define ct_str_append_lit(dst, s, n) ct_str_append(dst, s, n)
/* 十进制 / 布尔渲染后追加。 */
static inline int ct_str_append_int(String *dst, long v);   /* snprintf "%ld" */
static inline int ct_str_append_bool(String *dst, int v);   /* "true"/"false" */
```

实现要点（DEV 遵循）：`ct_str_append` realloc `ptr - sizeof(struct ct_str_hdr)` 处的整块，
成功后回写 `dst->ptr = (char *)(h + 1)`；`refs` 原样保留（append 期间所有权不变）；
失败（OOM）返回 -1 且不改动 `dst`——**不得静默截断**（与 shim 头注释契约一致）。
`ct_str_live` 计数：realloc 不新增块，不重复计数。

**OOM 口径**：`append` 失败时展开序列以 `if (...) { /* 放弃 */ }` 跳过后续段，结果 String
为已成功的部分（与 `ct_str_alloc` 失败返回空句柄的既有降级一致，不新增诊断、不 abort）。

### 1.2 `print` / `println` 回归纯透传

- 编译器**移除**字面量接收者 `print`/`println` 上的模板解析；字面量直接走
  `ct_str_emit(ptr, len, ap, newline)`——即今天的非模板路径（`%` 解析、32 KB 断层、
  首 `\0` 截断，全部不变）；
- `ct_str_emit*` 三个内核（`ct_str_emit` / `ct_str_emit_cstr` / `ct_str_emit_raw`）**签名与
  语义均不动**；`ct_str_emit_raw` 保留（发射器与 `format` 之外的分段写仍可能用到），
  但不再被 print/println 的模板展开引用；
- 效果：`"a {x}".println()` 输出 `a {x}`；`"{\"a\":1}".println()` 从 malformed 硬错变为正常打印。

### 1.3 `print_to(out)` / `println_to(out)`（纯写出，不解析）

**关键 ABI 决定——参数类型用 `void *`，不用 `FILE *`**：

- 理由：strict 边界下用户代码不能 `#include <stdio.h>`，`FILE` 类型名不可见；若签名用
  `FILE *`，该 API 只有 allow 目录（selfhost）能用，违背“仓外可用”的卡内承诺。`void *`
  在 Ct 与 strict 边界均合法；selfhost 侧传 `FILE *` 实参由 C 隐式转换承接，零成本；
- 不新增 `.m.ct` 映射单元、不引入 `File` 类型——流句柄由下面两个 shim 入口提供。

**签名**（`impl Str` 与 `impl String` 各一份，String 版经 `as_str()` 转调，与 `print` 同构）：

```ct
pub void print_to(void *out)     /* 全量 ptr/len 字节写出；不解析 % 与花括号 */
pub void println_to(void *out)   /* 同上 + 一个 '\n' */
```

**shim 内核**：

```c
/* 把 p[0..n) 原样写入流 out（opaque，内部转 FILE*）；newline=1 追加 '\n'。
   不解析 %（数据非格式），不返回错误（与 print 一致忽略结果）。 */
static inline void ct_str_write(void *out, const char *p, int n, int newline);
/* 标准流句柄（返回 stdout/stderr 作 void*，strict 下无需 include）。 */
static inline void *ct_str_stdout(void);
static inline void *ct_str_stderr(void);
```

`ct_str_write` 实现 = `fwrite(p, 1, (size_t)n, (FILE *)out)` + `if (newline) fputc('\n', ...)`；
`out == NULL` → 直接返回（不崩）。`<stdio.h>` 已由 shim 现有 include 提供，无新增依赖。

**消费端最终形态**：

```ct
/* 写标准输出（等价 println，但 % 是数据） */
s.println_to(ct_str_stdout());
/* 发射器/文件场景 */
"  {lhs} = {rhs};\n".format().print_to(out);   /* out 为 FILE*（selfhost 内） */
```

## 2 LANG-38 签名

### 2.1 `Str.concat(Str) -> String`

```ct
impl Str {  /* String.h.ct 内扩展（与 to_string 同处，保持 Str 单元不依赖 String） */
    pub String concat(Str b) { /* 原 str_concat 函数体，a=self */ }
}
impl String {
    pub String concat(Str b) { return self->as_str().concat(b); }
}
```

- 行为逐字节 = 旧 `str_concat`：单次 `malloc(hdr + a.len + b.len + 1)`、refs=1、
  空串/`\0` 语义不变、OOM 返回空句柄；
- `String.h.ct` 文件头注释同步（`:14-16` 的单元职责清单去掉 `str_dup`/`str_dup_len`/`str_concat`）；
- **不留自由函数别名**；若 DEV 发现 `.m.ct`/shim 需要 C 侧入口，命名只允许 `ct_str_concat`
  前缀族——但现状 `Str.shim.h:308` 的 `ct_str_concat(a,b,out,cap)` 是**定长缓冲版**（签名不同），
  与新 `Str.concat` 无冲突，**不复用、不改名**。

### 2.2 `str_dup` / `str_dup_len` 删除

| 旧 | 新 | 依据 |
| --- | --- | --- |
| `str_dup(s)` | `s.to_string()` | `Str.to_string()`（String.h.ct:242）逐字节等价（同为 `ct_str_alloc(s.ptr, s.len)`） |
| `str_dup_len(p, n)` | `ct_str_alloc(p, n)` | 定义即 `return ct_str_alloc(p, n);`（String.h.ct:254-257），纯转发 |

### 2.3 两发射点成对改（生成 C 的调用名）

| 位置 | 现状 | 改为 |
| --- | --- | --- |
| `selfhost/ct-ast/backend/lir/Lower.h.ct:2803` | `const char *lit = "str_dup_len(";` | `const char *lit = "ct_str_alloc(";` |
| `selfhost/ct-ast/backend/emit/EmitInit.h.ct:286` | `fputs("str_dup_len(", self->out);` | `fputs("ct_str_alloc(", self->out);` |

生成 C 形态：`str_dup_len("x", (int)(sizeof("x") - 1))` → `ct_str_alloc("x", (int)(sizeof("x") - 1))`。
`ct_str_alloc` 已 `pub` 且随内置层拼进每个产物，**用户产物可见性无缺口**。
两发射点漏改任一处的失败模式：生成 C 引用不存在的 `str_dup_len` → `cc` 报错（可发现，非静默）。

## 3 迁移指南

### 3.1 LANG-37：`lang32_t.sh` 29 行

- 断言“模板展开进 stdout”的行 → 改 `"…{…}".format().print_to(ct_str_stdout())` 或直接
  `.format()` + `println()`（值路径）；
- **D2.7（:103-121）零分配断言废止**：改为断言 `.format()` 展开序列
  （`ct_str_alloc` 首段 + `ct_str_append*` 行存在、占位值正确）；
- 负例（D035-4 族）触发位置改到 `.format()` 上；
- `lang32_v.sh` / `lang32_r2.sh` / `lang35_print.sh` 按同规则逐行改，改前/改后输出逐条回填卡内（J5）。

### 3.2 LANG-38：116 处 / 73 文件

| 分组 | 处数 | 机械替换 |
| --- | --- | --- |
| `test/ast/lang36/**` | 46 | `str_dup("x")` → `"x".to_string()`（字面量经 Str 兜底）或 `Str` 变量 `.to_string()` |
| `test/ast/p106_str_escape/**` | 12 | 同上 |
| `test/ast/p50_*` / `23x_*` / `24x_*` / `300_*` | ~30 | `str_dup` → `to_string()`；`str_concat(a,b)` → `a.concat(b)` |
| `examples/40_str_ownership` | 6 | 同上（示例语义注释同步） |
| `lib/core/{String,Str}.h.ct` | 8 | 定义删除 + 内部调用改新名 |
| `selfhost/**`（含两发射点） | 3 | 发射串改 `ct_str_alloc(` |
| 其余（docs/snippets、p80_migrate、tutorial_cases） | ~11 | 同规则 |
| **`.sh` 内嵌 `.ct`**（上表 `*.ct` 口径不含；p44_try_drop 4、l29b3_glue 3、sh113_builtin_live 2、lang32_t 1、c2p_limits 1，另有 `intern_pool.sh:475` 对生成 C 的 `str_dup_len(` 断言串） | 12 | 同规则；`intern_pool.sh` 断言串随两发射点同步改 `ct_str_alloc(`，漏改则 `check-ast` 红 |

验收命令（词边界，禁 `git grep`；`.sh` 行补查内嵌 `.ct`，否则上两条对 `.sh` 假绿）：

```
grep -rnE '\b(str_concat|str_dup|str_dup_len)\s*\(' --include='*.ct' lib selfhost test examples docs/snippets
grep -rnE '\b(str_concat|str_dup|str_dup_len)\s*\(' --include='*.h' lib
grep -rnE '\b(str_concat|str_dup|str_dup_len)\s*\(' --include='*.sh' test
```

## 4 代价登记（DEV 同批交付）

- `lib/core`（Str.h.ct / String.h.ct / Str.shim.h）+ 编译器（模板触发位、两发射点）→
  **goldens 需重 bless**（struct 字面量初始化的生成 C 调用名变了，凡含该形态的语料逐文件记录 diff 理由）；
- `p85_corpus_sha.tsv` / `p88_metrics` live pin 重钉、`bootstrap/` + `MANIFEST.sha256` 重建、
  seed 两轮、**D1 dist 重出**（`95f7acfb…` 作废）；
- 文档：spec §4.82 / §4.78 关联段、tutorial §22、glossary、`D-035.md` errata（触发位置迁移）；
  `codes.md` 不动。

## 5 风险与开放问题（ARCH 裁定 + 留档）

| # | 问题 | 裁定 |
| --- | --- | --- |
| A1 | `format()` 是否也上 `Str`/`String` 接收者（非字面量）？ | **否**。模板解析只发生在编译期字面量上；变量接收者无占位可解析。`s.format()`（s 为变量）报 `no method` 即可 |
| A2 | `print_to` 返回 `void` 还是写结果 `int`？ | **`void`**（与 `print` 忽略结果一致）；错误上报归 REQ-MEM/后续流 API，不在本卡 |
| A3 | `Str`/`String` 占位在 format 中 `\0` 不截断，与 stdout 路径（截断）不一致？ | **有意为之**：`Str`/`String` 是长度前缀语义（len 权威），`char *` 才是 NUL 语义；两径各自与自身类型的既有契约一致，卡 J3 的“与 LANG-35 一致”限定于 `char *` 占位 |
| A4 | `ct_str_append` 失败的部分结果 | 见 §1.1 OOM 口径：保留已成功段，不 abort、不诊断（与 `ct_str_alloc` 失败降级一致） |
| A5 | `println → print_line` 是否同批改名 | **不改**（LANG-35 已发布内置名，属存量；改名进 REQ-STRNAME-1 的 v1.3 清单，待所有者另行裁定） |
