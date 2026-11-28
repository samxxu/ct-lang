# Object construction semantics (Construction)

> English · [中文](construction.md)

> Chinese is normative. This English mirror is informative only; where the two differ,
> the Chinese text wins.
>
> **Nature: mechanism description (describing the status quo).** This document explains the
> semantics of "who writes an object's vptr, and when", corresponding to 0.1.6 / 0.1.7 / 0.1.8 of
> [roadmap（中文）](roadmap.md) (composition / arrays / free). These semantics **are implemented**:
> all four construction shapes — stack variables, nested fields, array elements and heap objects —
> write the vptr (heap objects: see 3.5 and D1=A of
> [restore（中文）](history/design/restore.md)). Section 6 preserves the decision record.
>
> **Scope**: the body uses **L0** (`selfhost/l0/ctc.c`, `try_var_decl()` etc.) as its subject,
> because this semantics was first fixed there. ct-ast implements the same construction-point
> semantics, the code being in
> [`backend/emit/Init.h.ct`](../selfhost/ct-ast/backend/emit/Init.h.ct), but **relaxes** several of
> them — field arrays `Person xs[3];` and the like see
> [language-spec §6（中文）](language-spec.md). Wherever this document disagrees with measured
> ct-ast behaviour, the behaviour of language-spec and the installation entry point wins.

---

## 1. Why a separate semantics is needed

In the current implementation the vptr is written in only **one** place: when `try_var_decl()`
handles "a struct variable declaration at the start of a line", it appends
`.__<trait>_vptr = &…_vtable` to the initializer. That is, **"writing the vptr" is tied to "the
declaration of a local stack variable"**. As soon as an object appears in any other shape, nobody
writes the vptr:

| Shape | Status quo at draft time (2026-10-11) | Consequence at that time |
| --- | --- | --- |
| Stack variable declaration (`Person p = {...}` / `Person p;`) | ✅ written | works |
| **Nested field** (`struct Shop { Person owner; }`) | ❌ the field type is not even `struct`-qualified, and `owner`'s vptr is never written | does not compile / crashes |
| **Array element** (`Person ps[2];`) | ❌ the element vptr is never written, `ps[0].greet()` is not rewritten | crashes / does not compile |
| **Heap object** (`Person *q = malloc(...)`) | ❌ only the pointer is registered, the pointee's vptr is never written | runtime segfault (measured exit 139) |

> The table above is a snapshot from draft time; all four rows are implemented today, covered by
> `test/cases/{07,15,16,17,28}_*`.

The root cause is that **the concept of a "construction point" is missing**: the compiler has no
model of "at which moment an object is created and should be initialised", so it can only cover
part of the cases through the one coincidence of "rewriting the declaration line".

## 2. Core semantics (the definition this document argues for)

> **Construction point**: the moment an object is created. There are only two —
> (a) **on the stack**: a variable declaration with (or able to receive) an initializer;
> (b) **on the heap**: a `malloc` / `calloc` declaration of a struct pointer (the draft wrote
> `new <Struct>`; the implementation switched to D1=A, which adds no new syntax).
>
> **Construction rule**: at a construction point the compiler must write the vptr of the object
> **itself and of every "dispatchable sub-object" inside it**. A "dispatchable sub-object" = a
> field / array element whose type is a known Ct struct and that struct `use`s at least one trait.

Corollaries:

1. **Recursion**: constructing `Shop s` includes constructing `s.owner` (a Person).
2. **Write only at construction points**: a bare `malloc` with no declaration is not a construction
   point; a declaration `T *p = malloc|calloc(...)` is, and the vptr is written after the
   declaration.
3. **Pure C structs are unaffected**: the field type is not a Ct struct (or the struct `use`s no
   trait) → nothing is written or rewritten.

## 3. Expansion drafts per shape

### 3.1 Composition: qualifying field types (0.1.6a, the lightest)

```c
struct Shop { Person owner; };
```

```c
struct Shop { struct Person owner; };
```

- Requires **partially parsing the struct body**: recognise simple fields of the form
  `Ident Name ;` where `Ident` is a known Ct struct → insert `struct `. The remaining fields are
  kept as they are.
- Explicitly not handled (kept as pass-through and recorded as a limitation): multiple declarators
  `Person a, b;`, bit-fields, field arrays `Person xs[3];`, anonymous nested structs, and fields
  produced by macro expansion. **Field arrays are limited to L0 / L2 only** — ct-ast already
  supports them (writing the vptr element by element, see [language-spec §6（中文）](language-spec.md)).

### 3.2 Composition: recursive vptr writing (0.1.6b)

```c
Shop s;
```

```c
struct Shop s = { .owner = { .__greeter_vptr = &Person_Greeter_vtable } };
```

- The expression reuses **nested designated initialisers**: the sub-object's vptr becomes part of
  the outer initializer.
- If the outer object itself also `use`s a trait, it is joined into the same initializer:
  ```c
  struct Shop s = { .__shop_iface_vptr = &Shop_ShopIface_vtable,
                    .owner = { .__greeter_vptr = &Person_Greeter_vtable } };
  ```
- Array fields are not recursed into for now (see the limitation in 3.1).
- Consistent with the existing 0.1.4 decision: a declaration without an initializer is completed
  into a declaration with one (the side effect is that the remaining fields are zero-initialised).

### 3.3 Composition: method calls on a field chain (0.1.6c, the heaviest)

```c
s.owner.greet();
```

```c
s.owner.__greeter_vptr->greet(&s.owner);
```

- The precondition is that the compiler can **infer the static type along the field chain**: `s` is
  a `Shop` → `.owner` is a `Person` → `.greet` is a trait method of `Person`.
- The symbol table therefore needs a new **field table**: `Struct` records
  `field name → type name (known ct structs only)`. This differs from the current "variable table
  has no types" state and is the **structurally heaviest** piece of this design.
- Suggest scheduling it as **a separate item** (0.1.6c) and not mixing it with 3.1/3.2: 3.1+3.2
  only make "an object be constructed correctly"; 3.3 is what makes "sending messages to
  sub-objects" possible.

### 3.4 Array elements (0.1.7)

```c
Person ps[2];
```

```c
struct Person ps[2];
{ size_t __ct_i; for (__ct_i = 0; __ct_i < 2; __ct_i++) ps[__ct_i].__greeter_vptr = &Person_Greeter_vtable; }
```

- Write the loop as a block plus a temporary variable with a fixed prefix (`__ct_i`) to avoid
  polluting the user's namespace.
- Element method calls: `ps[0].greet()` → `ps[0].__greeter_vptr->greet(&ps[0])`. This requires
  `transform_calls` to recognise `identifier [ constant ] . member (`.
- **Suggested scope**: support only "an array declaration without an initializer + an element vptr
  loop + element calls with constant subscripts"; arrays with initializers
  (`Person ps[2] = { {...}, {...} }`) and non-constant subscripts are listed as limitations.

### 3.5 Heap objects: `new` / `delete` (0.1.8)

> **This section has evolved**: `delete` landed; **`new` was not introduced**, and heap objects are
> instead recognised through `T *p = malloc|calloc(...)` declarations
> ([restore（中文）](history/design/restore.md) D1=A, see the implementation note in section 6).
> The original `new` draft is kept below as a decision record.

```c
Person *q = new Person;
delete q;
```

```c
struct Person *q = malloc(sizeof(struct Person));
q->__greeter_vptr = &Person_Greeter_vtable;
if (q) free(q);
```

- `new <Struct>` is a new **construction point**, so the recursion rule applies equally
  (`new Shop` writes `q->owner`'s vptr).
- The **minimal version** of `delete` is only `if (p) free(p);`; the version that releases
  resources belongs to Phase 1's Drop/delete (see the "memory management" decision in
  [roadmap（中文）](roadmap.md)).
- **Keyword conflicts**: `new` / `delete` are not reserved words in C, so `word_at()` must be used
  for word-boundary checking, and they trigger only in the two shapes `new <known struct name>` /
  `delete <expression>;`; everything else passes through unchanged.
- **`<stdlib.h>`**: the expansion uses `malloc` / `free`. The generated output is currently
  "self-contained, with no extra include"; the suggestion is to **require the source file to
  `#include <stdlib.h>` itself** (the user was already using `malloc`), and ctc does not invent
  includes. This is a point that needs confirmation (see section 6).

## 4. Relationship with existing mechanisms

| Mechanism | Impact |
| --- | --- |
| `try_var_decl()` | Upgraded from "declaration-line rewriting" to "**declaration processing**": type qualification + (own / nested / array) vptr writing |
| `parse_struct()` / `emit_struct_def()` | Needs **partial parsing of fields** to support 3.1 / 3.2 / 3.3; the struct body is no longer pure pass-through |
| Symbol table `Struct` | A new field table (name + type), used for field qualification and field-chain inference |
| `transform_calls()` | A new `arr[const].m(` shape; the field chains of 3.3 reuse the same parsing |
| `scope_track()` | Unaffected: construction expansion is written directly by the compiler and does not go through source scanning |
| Naming rules | The vptr naming is unchanged; the new temporary-variable prefix (`__ct_i`) must be registered in language-spec |

## 5. Risks and costs

1. **The promise "the struct body is passed through unchanged" is partially broken**: field types
   are rewritten. We must confirm whether the existing goldens are affected (`struct Point { int x;
   int y; };` in `03_passthrough` has only scalar fields → expected unchanged).
2. **The field table is a structural change**: the symbol table grows from "variable name → struct"
   to "field name → type", and must handle duplicate names and unknown names (field types that are
   not Ct structs).
3. **Temporary-variable conflicts**: the `__ct_i` of the array loop needs block scope and a prefix
   users cannot plausibly use.
4. **Expansion size**: deeply nested recursive initializers get long; a depth limit is needed, with
   `die` on overflow.
5. **`new` / `delete` conflicting with user identifiers**: mitigated by word boundaries + shape
   restrictions, but ambiguity cannot be eliminated 100%.
6. **`<stdlib.h>`**: see 3.5.

## 6. Decisions to confirm (the user must decide before landing)

| # | Question | Candidates | Impact |
| --- | --- | --- | --- |
| D1 | Should composition's **field-chain method call** (`s.owner.m()`) be part of Phase 0? | A. include it (needs the field table) / B. do only type qualification + recursive vptr, leave chained calls for later | Decides the size of 0.1.6; under B "you can construct but cannot send messages to sub-objects" |
| D2 | Arrays: support only declarations **without an initializer**? | A. only without an initializer + constant subscripts / B. also arrays with initializers | Decides the complexity of 0.1.7 |
| D3 | How are heap objects created? | A. `new` / `delete` syntax / B. generate a `<Struct>_new()` helper / C. do nothing and require the user to write it | Decides whether a new keyword is introduced (Phase 1 already settled on `delete`, which is continuous with A) |
| D4 | Freeing: how far does Phase 0 go? | A. only `free` (Drop stays in Phase 1) / B. introduce a minimal Drop now | A leaves a half-finished "cannot release resources" feel; B pulls Phase 1 in |
| D5 | When the output needs `malloc` / `free`, who is responsible for `<stdlib.h>`? | A. require the source file to include it itself / B. ctc inserts it automatically after the banner | A keeps "invent nothing"; B breaks "complete pass-through" |

**Decided (2026-10-11, confirmed by the user)**: D1 = include field-chain calls (scheduled after
0.1.6a/b); D2 = support only declarations without an initializer + constant subscripts;
**D3 = do not introduce `new`** (after review it was **withdrawn**: not in the plan, and it did not
really close the `malloc` hole anyway); **D4 = postponed** (Phase 0 lands only `delete q;` →
`if (q) free(q);`, the Drop version stays in Phase 1); **D5 = A** (even after the heap vptr lands,
the source file is still required to `#include <stdlib.h>` itself; the compiler inserts no include).

> **Heap-object creation (landed, [restore（中文）](history/design/restore.md) D1=A)**: `new` was not
> introduced; `T *p = malloc|calloc(...)` (a struct pointer) is treated as a heap construction
> point, and the vptr (including nested fields) is written automatically after the declaration;
> `delete` expands to `if (q) free(q);`. A bare `malloc` / an unregistered shape is still raw
> memory and is unaffected. See [language-spec（中文）](language-spec.md) §4.7.

**Landing implementation note**: the **construction semantics** of 0.1.6–0.1.8 were implemented as
described here; two points differ from the draft, and the implementation wins:

1. **Nested vptrs use "assignment after the declaration" rather than nested designated
   initialisers**: draft 3.2 imagines `.owner = { .__x_vptr = … }`, but if the user already wrote
   `.owner = { .name = … }`, the appended second `.owner` would **override** the first (the C99
   rule). The implementation instead assigns statement by statement after the declaration
   (`s.owner.__greeter_vptr = …;`), so it never overrides the user's own initializer.
2. **Arrays also use assignment** (draft 3.4 already did); only the **object's own vptr** still goes
   through a designated initializer. This yields one limitation: **an object containing a nested
   object or an array must be declared inside a function** (file scope has nowhere to put these
   assignment statements), and going out of bounds `die`s instead of producing bad C. For **heap
   objects** (draft 3.5) only `delete` was kept this time; creation was postponed to Phase 1.

## 7. Acceptance and testing requirements

- **Runtime cases (required)**: all four problem classes are **runtime** problems (crashes on a
  null vptr), which byte comparison cannot catch; the cases must actually compile and run, and
  their stdout must be compared.
- **Reverse verification (do not overreach)**:
  - Ordinary C `struct` definitions (whose field types are not Ct structs) are not rewritten;
  - Pure C array / pointer / `malloc` usage (without Ct structs) is not rewritten;
  - All 24 existing cases stay green (including the byte-identical `ctc ctc.c` pass-through).
- **Negative cases**: statically decidable errors such as an unknown field type or an exceeded
  recursion depth must `die`.
- **Documentation**: the naming and expansion rules go into `docs/language-spec.md`; the
  transformation table in `README.md` is synchronised.

## 8. Suggested landing order (each step independently verifiable)

```
0.1.6a 字段类型限定（struct 体部分解析）          ← 最轻，先做
0.1.6b 递归 vptr 写入（嵌套指定初始化）
0.1.6c 字段链方法调用（字段表 + 静态类型推导）    ← 最重，取决于 D1
0.1.7  数组元素 vptr + arr[const].m()
0.1.8  new / delete（堆构造点 + 最小释放）        ← 取决于 D3 / D4 / D5
```

Every step goes through the loop "add a failing case → implement → all green"; at the end of each
step re-run `./test/run.sh` and the three manual checks.

## 9. Explicit non-goals

- No constructor parameters (`new Person("Tom")`), no destructor semantics, no exceptions.
- No generic containers (`List<Person>`).
- No offset-based implicit vptr layout (that is the "interface polymorphism" topic of Phase 0.2 in
  [roadmap（中文）](roadmap.md)).
- The published vptr naming rules are not changed.
