# General coding clauses for Ct packages (CG-1…CG-7)

> English · [中文](package-coding-conventions.md)

> Chinese is normative. This English mirror is informative only; where the two differ,
> the Chinese text wins.
>
> **Source**: the specification repository's `methodology/ct-package-coding-general.md`,
> handed over through PROP-004 (2026-11-23); the original has been incorporated since
> `1.15.0`. The clause bodies are unchanged: only the Ct spelling follows this repository's
> writing rules, and the source plus the authority relationship were added; the intake record
> is [DOC-95（中文）](../issues/docs/doc-95-package-coding-conventions-intake.md).
>
> **Applies to**: the public API and implementation organisation of any Ct package. **Does not
> apply to**: package-specific clauses, module names and method tables, which stay in each
> package's own `docs/`.
>
> **Authority**: naming details are governed by
> [language-spec §5.1](language-spec.en.md#51-source-naming-conventions-language--standard-library--ct-pkg-stable-contract);
> manifest keys and tool behaviour are governed by [package-guide](package-guide.en.md). This
> document only adds criteria for the layer "how to design a package API"; on a conflict those
> two win, and this document is corrected.
>
> **In force**: on the Ct side since 2026-11-23. The specification repository deletes or
> read-only archives the original file when methodology 2.0.0 ships.

> This document states only clauses that hold for every Ct package; it binds no specific
> module, method table or per-package naming ledger.

## Chapter index

| Number | Clause | Where to read |
| --- | --- | --- |
| CG-1 | Naming | §1 |
| CG-2 | Object-style calls only | §2 |
| CG-3 | Capabilities parasitise base types | §3 |
| CG-4 | The ①/②/③ three layers and admission to the convenience layer | §4 |
| CG-5 | The factory produces `own`, release stays inside the package | §5 |
| CG-6 | Explicit failure and partial reads and writes | §6 |
| CG-7 | The mapping is the only implementation | §7 |

## 1. Naming

| # | Rule | Criterion |
| --- | --- | --- |
| CG-1 | Identifiers use `snake_case`; spell names out by default, keep only abbreviations obvious at a glance; keep mathematical notation as written; a method name must not repeat information the host or the type already carries | An abbreviation must have a same-kind precedent inside the package; `device.tmo()` (abbreviation), `circle.area_of_circle()` (repeats the host), `path.file_mode()` (repeats type information), `angle.sine()` (rewrites mathematical notation) all fail |

```ct
/* 正例 */
device.timeout();
circle.area();
connection.reconnect();
path.mode();
angle.sin();
```

```ct
/* 反例 */
device.tmo();              // 错：缩写
circle.area_of_circle();   // 错：重复宿主
path.file_mode();          // 错：重复对象的类型信息
angle.sine();              // 错：sin 是通用数学记号，保留原名
```

## 2. Object-style calls only, no bare function entry

| # | Rule | Criterion |
| --- | --- | --- |
| CG-2 | A capability always hangs off a host; the same capability gets no second free-function entry | When an object-style entry exists, a bare function entry with the same name or meaning fails (e.g. `copy_from(buffer, src, n)`) |

```ct
/* 正例 */
buffer.copy_from(src, n);
item.refresh();
```

```ct
/* 反例 */
copy_from(buffer, src, n);  // 错：裸函数入口，与对象式重复
```

## 3. Capabilities parasitise base types (including factory parasitism)

| # | Rule | Criterion |
| --- | --- | --- |
| CG-3 | Parasitise an existing base type first; a factory starts from a string and adds no object wrapper | Inventing a type for a string (`resource_new("config")`), or a factory that does not start from a string (`load(r)`), fails |

```ct
/* 正例 */
"config".load();
"dir".open_dir();
```

```ct
/* 反例 */
Resource r = resource_new("config");  // 错：为字符串另造类型
load(r);                              // 错：工厂没有从字符串起头
```

## 4. The ①/②/③ three layers and admission to the convenience layer

| # | Rule | Criterion |
| --- | --- | --- |
| CG-4 | ① zero-code mapping; ② convenience methods; ③ only for genuine resource ownership. The bar for ② is "clearly shorter and more natural to read", not "wrappable means wrap it" | A new ② must show the contrast with ① and prove it is shorter or more natural; wrapping for wrapping's sake, or putting ③ on a type with no resource lifetime, fails |

```ct
/* 正例 */
native_call(&state);                 // ① 直连
"abc".starts_with("a");              // ② 明显更短
own Handle h = "res".open();         // ③ 真持有资源
```

```ct
/* 反例 */
struct Byte { int v; };              // 错：基础类型足够，不必建 struct
"abc".lowercase_text();              // 错：没有比 lowercase 更短或更自然
```

## 5. Factory-produced resource objects are `own`; release stays inside the package

| # | Rule | Criterion |
| --- | --- | --- |
| CG-5 | A factory returns an `own` handle; leaving the scope closes it inside the package; an explicit `close()` only serves early closing and is idempotent | A public interface must not leak a bare handle and must not hand release responsibility to the caller; repeated `close()` calls must not fail |

```ct
/* 正例 */
{
    own Handle h = "res".open();
    h.use();
}   /* 包内关闭，调用方不 free */
```

```ct
/* 反例 */
Handle *h = open_raw("res");   // 错：裸句柄外泄
/* ... */
close_raw(h);                  // 错：释放责任丢给调用方
```

## 6. Explicit failure returns, partial reads and writes, and `EINTR`

| # | Rule | Criterion |
| --- | --- | --- |
| CG-6 | Fail through an explicit return value; loop reads and writes over the actual byte count; retry `EINTR` and never assume one call fills the buffer | Treating one call as a full read (`h.read(buf, want)`), or merging `EINTR` with real errors (`if (n < 0) return;`), fails |

```ct
/* 正例 */
char buf[4096];
int total = 0;
while (total < want) {
    int n = h.read(buf + total, want - total);
    if (n < 0) {
        if (errno == EINTR) continue;
        break;
    }
    if (n == 0) break;
    total += n;
}
```

```ct
/* 反例 */
h.read(buf, want);          // 错：忽略部分读
if (n < 0) return;          // 错：没有区分 EINTR 与真实错误
```

## 7. The mapping is the only implementation

| # | Rule | Criterion |
| --- | --- | --- |
| CG-7 | Each capability has exactly one implementation: the `shim` forwards the platform function, the method layer reuses ①, and the convenience layer copies no logic | The method layer writing its own algorithm around ①/`shim` (e.g. scanning a string for its length), or the same logic appearing in two places, fails |

```ct
/* 正例 */
int width() { return platform_width(self); }
char *to_text(out, cap) { return platform_to_text(self, out, cap); }
```

```ct
/* 反例 */
int width() {
    int n = 0;
    while (self[n]) n++;     // 错：绕过 ①，另写一套实现
    return n;
}
```

## 8. Division of labour with existing documents

| Clause | Where the detail is |
| --- | --- |
| CG-1 Naming | The source-naming contract is [language-spec §5.1](language-spec.en.md#51-source-naming-conventions-language--standard-library--ct-pkg-stable-contract); package names and dependency ranges are [package-guide §3](package-guide.en.md#3-naming-and-dependency-version-ranges); this document gives only the package-API criteria |
| CG-2 Object-style calls | This document |
| CG-3 Capability parasitism | This document |
| CG-4 Three-layer model | This document |
| CG-5 Resources and release | The semantics of `own` / `Drop` / `Box<T>` are in [language-spec §4.71](language-spec.en.md#471-box--new-single-object-handles-phase-81-ct-ast-only) and [memory-guide](memory-guide.en.md); this document gives only the responsibility boundary of a package's public interface |
| CG-6 Explicit failure | This document (implementation side); the C boundary contract is [c-shim-contract](c-shim-contract.en.md) |
| CG-7 Mapping as the only implementation | This document; the binding / `map` spellings are in [package-guide](package-guide.en.md) and [test/bindings/README.md（中文）](../test/bindings/README.md) |
