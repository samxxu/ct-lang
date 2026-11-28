# battle/string-cast-1 — String/Str 的 cast 糖与传参隐式转换

| 字段 | 值 |
| --- | --- |
| 争点 | 是否允许 `(String)str` / `(Str)string` 作为 `to_string()` / `as_str()` 的语法糖，并允许普通实参自动转换 |
| 当前 HEAD | `fede1033`（v1.2.0；§4.70 String/Str；§4.76 绑定点转换） |
| 触发理由 | 用户认为方法调用可读性/优雅性不足，希望 cast 糖与参数隐式转换；要求 battle |
| proposer | REQ（主张 A：cast 糖 + 普通实参隐式转换） |
| opposition | REVIEW（主张 B：不做隐式；cast 糖也需严格限制，方法保持显式） |
| judge | EDITOR |
| 禁止触碰 | `selfhost/**`、`test/**`、`docs/language-spec.md`；只写 `battle/string-cast-1/` 与 `/tmp` |

## 位置 A（cast 糖 + 参数隐式）

1. `(String)str` ≡ `str.to_string()`（owning 副本）；
2. `(Str)string` ≡ `string.as_str()`（借用视图）；
3. 普通实参位置自动做上述转换：
   ```ct
   void f(String s);
   void g(Str s);
   f(view);   /* to_string */
   g(owner);  /* as_str */
   ```
4. 仍保留 `.as_str()` / `.to_string()` 作为显式写法。

## 位置 B（不做隐式；cast 糖严格限制）

1. 普通实参不自动转换；保持 §4.76 的“表达式内不转换”边界；
2. `String`/`Str` 仍用 `.as_str()` / `.to_string()`；
3. 如要做 cast 糖，只允许显式、无分配歧义的形态，并必须写清所有权；
4. 理由：`Str` 是 borrowed view，`String` 是 owning；隐式转换会隐藏分配/借用/生命周期。

## 判据

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 所有权语义：borrow vs copy、refcount、临时生命周期 | 语义矩阵/ASan |
| J-2 | 隐式成本：普通实参每次调用是否静默分配/复制 | 成本探针 |
| J-3 | 生命周期：`Str` 借用临时/owner 释放后逃逸 | 逃逸负例 |
| J-4 | 解析/兼容：C 风格 cast 到 struct、优先级、与 §4.76 交互 | parser 夹具 |
| J-5 | 诊断/重载：歧义、缺转换、`Option` 失败、错误可读性 | 负例 |
| J-6 | 实现/回归：Lexer/Parser/TypeCheck/Emitter、golden、自举 | 文件/行数/门禁 |

## 证据要求

按 §7.7 E1–E5。重点核：
- `docs/language-spec.md` §4.70（String/Str 布局与 `as_str`/`to_string`）；
- §4.76（绑定点转换；普通实参明确不转换）；
- `String` 的 Drop/refcount；`Str` 无 Drop；
- 现有 `test/ast` String/Str 夹具与 `check-ast`/ASan。
