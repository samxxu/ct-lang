# Design patterns in Ct

> English · [中文](patterns.md)

> Chinese is normative. This English mirror is informative only; where the two differ,
> the Chinese text wins.
>
> **Applies to**: the current mainline **ct-ast** (the version is whatever `ct -v` prints; no
> version number is pinned here).
>
> **v1.2 new-feature entry points**: the pattern spellings for constant-key folding I1, interface
> subscript I2 and `print` / `println` are in §8.

> Purpose: verify that "the language features OO needs are already complete". Ct adds no language
> feature for design patterns — once `trait` / `impl`, interface values / arrays / fields,
> composition, `namespace` / `import`, `map`, and `own` / `Drop` are established, they are enough
> to express the backbone of the patterns. The "explicitly unsupported" list in language-spec §8
> (inheritance, full type checking, complete visibility modifiers, template-argument deduction) is
> a **design decision**, not a TODO; generic **functions**, generic structs and generic traits have
> each landed (Phase 26 / 29 / 35) and can replace part of monomorphisation.

## Contents

- [1. A runnable verification](#1-a-runnable-verification)
- [2. Three replacement rules without inheritance](#2-three-replacement-rules-without-inheritance)
- [3. How the remaining patterns land](#3-how-the-remaining-patterns-land)
- [4. Boundaries (a trade-off, not a gap)](#4-boundaries-a-trade-off-not-a-gap)
- [5 Parent-child structure (trees)](#5-parent-child-structure-trees)
- [6. Rewriting `kind` discrimination as an exhaustive `match`](#6-rewriting-kind-discrimination-as-an-exhaustive-match)
- [7. Choosing between handles and borrow views](#7-choosing-between-handles-and-borrow-views)
- [8. Pattern spellings for v1.2 features](#8-pattern-spellings-for-v12-features)

## 1. A runnable verification

Under `test/patterns/` each pattern is a single-file program; the "design patterns" section of
`selfhost/check-ast.sh` compiles it, builds it, runs it and compares its output. The probe asserts
only "the generated C compiles + the output matches"; it does not inspect `ct`'s leak warnings.
`factory_method` uses `malloc` to create its product, currently needs `--c-boundary=allow`, and may
carry two leak warnings, but those are not part of the failure condition.

| Pattern | File | Mechanisms used |
| --- | --- | --- |
| Strategy | [strategy/prog.ct](../test/patterns/strategy/prog.ct) | trait + `impl` + interface parameter |
| Observer | [observer/prog.ct](../test/patterns/observer/prog.ct) | interface-array field + Subject pointer |
| Decorator | [decorator/prog.ct](../test/patterns/decorator/prog.ct) | an interface field holding an implementation of the same interface |
| Composite | [composite/prog.ct](../test/patterns/composite/prog.ct) | interface-array field + recursive calls |
| Factory Method | [factory_method/prog.ct](../test/patterns/factory_method/prog.ct) | a factory function returning an interface + heap-object boxing |
| Template Method | [template_method/prog.ct](../test/patterns/template_method/prog.ct) | a free function holding the skeleton, steps extracted into a trait |

**An interface value is a borrow view**: `T x = obj;` emits `(void *)&obj`, and the interface value
does not own `obj`. Storing a local object in an interface container that outlives it (a field, a
global, an array in an earlier stack frame) leaves a dangling view in the container; `ct` has no
compile-time diagnostic and does no runtime check either. When registering an Observer across
frames, put the container and the observer in one heap object and release them through the same
handle:

```ct
trait Observer {
    void update(int v);
}

struct Log { int n; } use Observer;
struct Adder { int n; } use Observer;

impl Observer for Log { void update(int v) { self->n = self->n + v; } }
impl Observer for Adder { void update(int v) { self->n = self->n + v * 2; } }

struct Subject {
    Observer obs[4];
    int n;
};

struct Bundle {                 /* Subject and the observers share one lifetime */
    Log l;
    Adder a;
    Subject s;
};

static void notify(Subject *s, int v)
{
    int i;

    for (i = 0; i < s->n; i++) s->obs[i].update(v);
}

int main(void)
{
    Box<Bundle> b = new Bundle { .l = { 0 }, .a = { 0 }, .s = { .n = 0 } };

    b.s.obs[b.s.n] = b.l;       /* the interface value points into b's payload; no extra allocation */
    b.s.n = b.s.n + 1;
    b.s.obs[b.s.n] = b.a;
    b.s.n = b.s.n + 1;

    notify(&b.s, 5);
    printf("%d %d %d\n", b.l.n, b.a.n, b.s.n);   /* 5 10 2 */

    b.release();                /* one release reclaims the container and both observers */
    return 0;
}
```

- `Bundle` puts `Subject` and the two observers in one `Box` payload: the interface array points at
  fields in the same block, and `b.release()` reclaims everything at once, so "the container is
  alive but the object has already returned" cannot happen.
- The probe version in `test/patterns/observer` uses stack objects in the same `main` frame (strict,
  zero warnings) and verifies the interface-array mechanism; use the heap-object shape above for
  cross-function registration.

Run: `bash selfhost/check-ast.sh` (patterns only: look for `pattern/<name>` in the output). A single
program can also be built directly with `ct compile prog.ct -o prog.c && cc prog.c -o prog`.

## 2. Three replacement rules without inheritance

1. **Inheritance → composition + interface field.** When "reuse the parent's behaviour" is needed,
   turn the reused part into a trait and hold it in an interface field; Decorator / Composite /
   Bridge / Proxy all have this shape.
2. **Generic container → monomorphic or type-erased.** Prefer the built-in `Vec<T>` / `Map<K, V>`,
   or write your own generic struct (`struct Name<T>`, Phase 29); alternatively accept only
   interface values (erase to a trait). Generic functions and generic traits are equally available
   (Phase 26 / 35).
3. **Template method → put the skeleton in a free function.** "The parent calls the child's steps"
   becomes "a free function accepts a step interface"; the skeleton exists once, and different
   `impl`s provide the steps.

## 3. How the remaining patterns land

| Pattern | Spelling |
| --- | --- |
| State | Make the state a trait implementation; the context holds a `State` field or swaps in a new implementation on demand |
| Command | A command trait (`execute` / `undo`); the caller holds an interface value or an array |
| Chain of Responsibility | A handler trait; each implementation holds the next handler as an interface field |
| Visitor | The element trait's `accept(Visitor)` calls back into the visitor's per-type method (double single dispatch) |
| Adapter | Compose an existing implementation, implement the target trait and forward |
| Proxy | Same shape as Decorator: implement the target trait and decide internally whether / when to forward |
| Facade | One `namespace` exports a few `pub` functions and hides the internal units |
| Singleton | A `pub` global instance inside a namespace (the bindings spelling of an instance), or a file-scope object |
| Iterator | A trait (`next` / `done`) + a struct holding the cursor state |
| Builder | Start from a string → factory → the trait-defined object type → an interface chain; the full definition and the two-tier decision are in [language-spec §4.10.1](language-spec.en.md#4101-chain-builder-paradigm-authoritative-definition-and-the-two-paths), the HTTP recipe is in [bindings-and-patterns §8](bindings-and-patterns.en.md), and stateless conversions take the lightweight path ([examples/48_string_steps](../examples/48_string_steps/src/main.ct)) |
| Prototype | The trait's `clone` method returns an interface; each implementation copies itself |
| Abstract Factory | One factory struct whose members are a set of interfaces (a product family) |
| Memento | A plain struct stores the snapshot; the originator does the storing and retrieving |
| Mediator | A mediator trait; colleagues hold a mediator interface field |
| Interpreter | A Composite variant: terminals and composite nodes share an `eval` interface |
| Flyweight | A global pool + reuse of interface values, with the pool capacity fixed by convention |

## 4. Boundaries (a trade-off, not a gap)

- **The default path is still not full type checking**: since v1.2 `ct compile` / `ct build` by
  default perform the three classes of judgement from
  [language-spec §4.53](language-spec.en.md#453-optional-type-checking-ct-check---types-phase-32)
  (declaration initialisers/assignments, `return`, arguments to containers and generic inherent
  methods), defaulting to `error`, and `--check-level=warn|off` can lower or disable it; but beyond
  those three classes it is still not a full type system — most arithmetic mismatches are only
  reported by the C compiler (`ct build` relays cc's errors), while **by-value struct
  argument/return mismatches** (since v0.53.2) and **impl signature drift** (since v0.45) have long
  been hard errors. `ct check --types` is kept as an explicit single-file entry point (the same
  criteria, at `ct check`'s strict severity), not a second type system. Ct positions itself as
  "translating Ct into readable C", and that does not change this property.
- **Interface arrays still have a fixed capacity**: `Vec<T>` / `Map<K,V>` are built-in dynamic
  containers, but an array of interface values (`Iface a[N]`) still has a fixed capacity; when a
  variable count is needed use `Vec<Iface>`. The Observer / Composite fixtures demonstrate the
  structure with fixed limits; it is not that the language cannot grow dynamically.
- **No inheritance**: when "is-a" is needed use a trait + composition; when implementation reuse is
  needed, lift the implementation into a free function or another trait.
- **Generic functions / structs / traits have landed, but there is no parameter inference**:
  generic functions, generic structs and generic traits landed in Phase 26 / 29 / 35 respectively;
  prefer the built-in `Vec<T>` / `Map<K, V>` for containers (no import needed), and handle the rest
  by monomorphisation or interface erasure. Ct still has no inheritance and no template-argument
  deduction; that is the trade-off that keeps it simple.

If a pattern really cannot be written, the correct order is: first record the **concrete blocker**
(what cannot be written, a minimal reproduction), then evaluate whether the language is worth
changing; do not add a feature first and look for a use afterwards.

## 5 Parent-child structure (trees)

`Box<T>` ([language-spec §4.71](language-spec.en.md)) is the only owning single-object handle;
the standard way to write a tree is **own downwards, escape upwards**:

```ct
struct Node {                 /* ct: allow-cycle */
    Box<Node> first_child;    /* owning：向下 */
    Node *parent;             /* 逃生层裸指针：向上，不参与计数，天然破环 */
}
```

- `first_child` is a `Box<Node>`: when the parent is released the child is released recursively by
  static type, and the depth is determined by the tree structure;
- `parent` uses a raw pointer: it does not own upwards and cannot lock into a reference cycle with
  the children's refs;
- The `struct` line must carry `/* ct: allow-cycle */`, otherwise since v0.82.0 it reports
  `potential reference cycle: Node -> Node` (v0-PH-82 / D-012). The check only expands `Box<X>`
  fields, so writing `parent` as a raw pointer already "breaks the cycle by hand"; the marker writes
  the author's intent into the code and lets `ct check` leave a `note:` for auditing.
- When enforcement is needed write `leaks = error` in `ct.pkg`: a direct cycle that misses the
  marker fails the build, while trees carrying `allow-cycle` are unaffected.
- Sibling chains and multi-way trees work the same way: ownership only follows the downward
  `Box<>` edges; upward edges are always raw pointers or indices.

## 6. Rewriting `kind` discrimination as an exhaustive `match`

There are two ways to write tag discrimination for a tree. The old way makes `kind` a hand-numbered
C `enum` with the payload flattened into the same struct, and `switch` coverage depends on the
author:

```ct
/* C 风格旧写法（对照）：手写 kind 判别 + switch */
enum OldKind { K_NUM, K_ADD };

struct OldNode {
    int kind;
    int v;
    struct OldNode *l;
    struct OldNode *r;
};

int old_eval(struct OldNode *n)
{
    switch (n->kind) {
    case K_NUM:
        return n->v;
    case K_ADD:
        return old_eval(n->l) + old_eval(n->r);
    }
    return 0;                       /* 漏一个 kind 时这里静默兜底 */
}
```

The new way uses a minimal ADT ([language-spec §4.73](language-spec.en.md)): the variant itself
carries the tag, the payload is grouped by variant, and a `match` that misses one arm is a
compile-time error:

```ct
enum Node {
    Num(int v),
    Add(Box<Node> l, Box<Node> r),
}

int eval(Node *n)
{
    match (n) {
        Node.Num(v) => { return v; }
        Node.Add(l, r) => { return eval(l.at()) + eval(r.at()); }
    }
}
```

The mechanical correspondence:

| Old spelling | New spelling |
| --- | --- |
| The `int kind;` field | Delete it; the variant decides the tag |
| `enum OldKind { K_NUM, K_ADD }` | `enum Node { Num(...), Add(...) }` |
| Flattened payload fields (`v` / `l` / `r`) | Each variant's own payload (`Num(int v)`, `Add(Box<Node> l, Box<Node> r)`) |
| `case K_NUM:` + `n->v` | `Node.Num(v) => { … v … }` |
| `default:` / a trailing `return 0` | Add the missing variant, or write an explicit `_ => { … }` |
| `n->kind` reads the tag | `match (n)`: reads `n->tag` when `n` is a `Node *`, and `n.tag` when it is a `Node` value |

Two engineering constraints:

- Branch bodies do not fall through: finishing an arm leaves the `match`, so `break` is no longer
  needed; a `break` inside a branch still means a break of the **outer loop** (the emission is an
  if/else chain, not a C `switch`).
- `_` is only a **fallback for a non-exhaustive match**; once every variant is covered, `_` is not
  required, and writing it makes `ct check --types` report it as "superfluous", because the wildcard
  would hide variants added later.

A runnable equivalent sample: [test/ast/291_adt_kind_rewrite/prog.ct](../test/ast/291_adt_kind_rewrite/prog.ct)
(the same tree is evaluated with the old `switch` and the new `match`, and the outputs agree).

## 7. Choosing between handles and borrow views

The single authority for the criteria is `docs/idioms.md` (not yet in the repository; the revised
draft is [DOC-85（中文）](../issues/docs/doc-85-idiom-priority-card.md)). This section gives only the
one-line criteria for choosing a pattern; the mechanism details are in
[language-spec](language-spec.en.md) §4.68–§4.71 and are not repeated here.

| Scenario | Choice | One-line criterion | Authority |
| --- | --- | --- | --- |
| Own or borrow | `String` / `Str` | Must it still be alive after this line → `String`; a single glance → `Str` | `idioms.md` |
| Passing an array / container | `T[]` slice | The length travels with the pointer; do not use `T *a, int n` | `idioms.md` |
| Writing back to the caller | `out T` / `ref T` | Use `out` for pure outputs (definite assignment) and `ref` for read-write; do not use a bare out pointer | `idioms.md` |
| A single heap object | `Box<T>` | Box only when it is held across functions; a stack value is enough otherwise | `idioms.md` |
| Pointers | `T *` | Only in shims / MMIO / extern and the escape layer; in application code think `Str` / slices / `Box` first | `idioms.md` |

**An interface value is a borrow view**: `T x = obj;` emits `(void *)&obj`; the interface value
does not own `obj`. If a local object is stored in an interface container that outlives it (a
field, a global, or an array in an earlier frame), the container keeps a dangling view. `ct` has
no compile-time diagnostic and performs no runtime check. When registering observers across
frames, keep the container and the observers in the same heap object and release them through one
handle:

## 8. Pattern spellings for v1.2 features

| Scenario | Spelling | One-line criterion | Authority |
| --- | --- | --- | --- |
| Reading a literal field of a user struct | `p["x"]` (I1 folds it to `p.x` at compile time) | A non-pointer struct value + a single literal key; having both the field and a `get` is an ambiguity hard error; the write form does not fold | [language-spec §4.79](language-spec.en.md) |
| Keyed access on an interface value | `s[k]` / `s[k] = v` (I2) | The trait's `get` / `set` are marked `index`; concrete types still only accept inherent `impl`, and no vtable slot is added | [language-spec §4.80](language-spec.en.md) |
| String output | `Str.println()` / `String.println()` | Byte semantics, zero allocation, does not go through C-boundary heap copies; use `to_char_str(buf, cap)` only when handing the string to C's `%s` | [language-spec §4.78](language-spec.en.md) |
