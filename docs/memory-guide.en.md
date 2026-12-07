# Ct memory management practice guide

> English · [中文](memory-guide.md)

> Chinese is normative. This English mirror is informative only; where the two differ,
> the Chinese text wins.
>
> **New code should read this first**: [guide-for-c-programmers](guide-for-c-programmers.en.md)
> (the v1.2 handle layer: `String` / `Str` / `Box<T>` / `Vec<T>` / ADT). This document keeps the
> pointer-layer model of `own` / `borrow` / `Drop` and mainly targets the escape layer, old code
> and custom allocators.
>
> **v1.3 new-feature entry points (this does not change the document's positioning)**: new code
> prints through `Str` / `String`'s data channel `print` / `println` ([§4.78](language-spec.en.md),
> zero shim and zero allocation; `%` and an embedded `\0` are data), or `printf(...)` for C
> formatting; reading a user struct uses constant-key folding `p["x"]` → `p.x` (I1,
> [§4.79](language-spec.en.md)); keyed access on an interface value uses `s[k]` / `s[k] = v`
> (I2, [§4.80](language-spec.en.md)). These three belong to the handle layer and the syntax
> layer; this document still covers only the pointer layer of `own` / `borrow` / `Drop`.
>
> **Code shape**: the examples here are pointer-layer `own` / `borrow` / `Drop` code. For the full
> shim shape see [bindings-and-patterns §2](bindings-and-patterns.en.md#2-variadic-c-functions-three-curl_setopt_-shims);
> this document keeps `#include <stdlib.h>` only at its first appearance in §2, and the remaining
> snippets omit C headers, to be completed with `ct build --c-boundary=allow` (or a package's
> `c-boundary = allow`). The normative definition of the strict boundary is in
> [§4.66](language-spec.en.md).
>
> **Applies to**: the current mainline **ct-ast** (`selfhost/ct-ast/main.ct`; the version is shown
> by `ct -v` and not pinned here). The frozen L2 serves only as a regression reference; wherever
> the two behave differently, the text marks it separately.
> **Companions**: [language-spec](language-spec.en.md) §4.9 (AutoDrop) and §4.40 (`borrow`),
> [tutorial](tutorial.en.md) section 8, and [design/borrow.md（中文）](history/design/borrow.md)
> (`borrow` / `Handback`, **landed**).
> **In one sentence**: Ct compresses memory management from "tree-shaped complexity" to "constant
> complexity", and the only difficulty left is "who owns it".

---

## Contents

- [0. Remember one rule first](#0-remember-one-rule-first)
- [1. Four kinds of objects, four ways to handle them](#1-four-kinds-of-objects-four-ways-to-handle-them)
- [2. Scenario 1: an exclusive heap object → use `own`](#2-scenario-1-an-exclusive-heap-object--use-own)
- [3. Scenario 2: free it early → use `delete`](#3-scenario-2-free-it-early--use-delete)
- [4. Scenario 3: the object holds resources → `Drop` recursion](#4-scenario-3-the-object-holds-resources--drop-recursion)
- [5. Scenario 4: a borrowed pointer → do nothing](#5-scenario-4-a-borrowed-pointer--do-nothing)
- [6. Scenario 5: transfer of ownership → `own` steps aside](#6-scenario-5-transfer-of-ownership--own-steps-aside)
- [7. Factories and memory policy: converge the lifetime in one place](#7-factories-and-memory-policy-converge-the-lifetime-in-one-place)
- [8. Scenario 6: unclear ownership → Arena (proposal, not landed)](#8-scenario-6-unclear-ownership--arena-proposal-not-landed)
- [9. Decision table: pick the right one at a glance](#9-decision-table-pick-the-right-one-at-a-glance)
- [10. Common pitfalls checklist](#10-common-pitfalls-checklist)
- [11. How to use leak warnings](#11-how-to-use-leak-warnings)
- [12. Do we still need to worry?](#12-do-we-still-need-to-worry)
- [13. Seven rules worth writing into the team conventions](#13-seven-rules-worth-writing-into-the-team-conventions)
- [14. One-sentence mental model](#14-one-sentence-mental-model)
- [15. `borrow` + `Handback` (landed in v0.16.0)](#15-borrow--handback-landed-in-v0160)
- [16. General principle: the three roots of ownership](#16-general-principle-the-three-roots-of-ownership)

## 0. Remember one rule first

> **Whoever owns it, frees it.**
> Not "whoever created it frees it" — `create` / `own` / `borrow` are three different things, yet
> in C's syntax they look exactly the same (they are all just a pointer).

Ct has already done the two hardest things for you:

1. **Nested recursive release** (`Drop` drills down automatically)
2. **Scope-exit fallback** (`own` + AutoDrop)

All you have to do is: **decide whether this object is yours.**

## 1. Four kinds of objects, four ways to handle them

| Where the object lives | Do you manage it | How |
| --- | --- | --- |
| **On the stack** `Box b;` | No | reclaimed automatically when the function returns; heap resources are handled by `Drop` |
| **Static / global** `static Box b;` | No | lives for the whole program, never freed |
| **On the heap, exclusively yours** | Yes | **`own`** (scope fallback) or **`delete`** (early free) |
| **Borrowed** | **Never** | do nothing |

The third row is where the effort goes; everything below is about it.

## 2. Scenario 1: an exclusive heap object → use `own`

```ct
#include <stdlib.h>

struct Box { int n; } use Drop;

impl Drop for Box {
    void drop() { /* 释放它持有的资源，不要 free(self) */ }
}

int main(void)
{
    {
        own Box *b = malloc(sizeof(struct Box));
        b->n = 2;
    }                     /* → if (b) { Box_Drop_drop(b); free(b); } */
    return 0;
}
```

- **Multiple `own`s are released in reverse declaration order**: those created first depend on
  those created later, and the order is correct.
- **`own` accepts `malloc` / `calloc`, or a factory call returning that `struct X *`**; all three
  generate the same AutoDrop (`Drop` + `free` + nulling), see §7.2.
- **`own` only accepts `malloc` / `calloc` initialisers** (see the factory exception in §6).

> **The current state of exit release** (since v0.16.0, fixed by
> [SH-33（中文）](../issues/selfhost/sh33-autodrop-return-no-inject.md)): AutoDrop injects the release
> at the closing `}` of the scope and **before every `return`**, and **also nulls the pointer**:
>
> ```c
> int f(void) {
>     own Box *b = malloc(sizeof(struct Box));
>     b->n = 1;
>     /* generated: int __ct_ret = b->n;
>        if (b) { Box_Drop_drop(b); free(b); b = 0; }
>        return __ct_ret; */
>     return b->n;
> }
> ```
>
> The release statement is injected inside the branch, so inline `return`s such as `if (c) return 1;`
> are equally covered. Putting `own` inside a block is still good **style** (the release point is
> closer to the use), but it is **no longer required**.

### The hard constraints of `own` (violating one is a compile-time error)

| Constraint | Message on violation |
| --- | --- |
| Must be a **struct pointer** | `struct 'int' does not use trait 'Drop'` (a non-struct type has no `Drop` implementation) |
| The initialiser is `malloc` / `calloc` or a factory call returning that `struct X *`; the empty initialiser `= 0` is also legal (and registers no AutoDrop) | `'own' requires a malloc, calloc or factory call returning 'struct X *'` |
| The struct must `use Drop` | — |
| Only **inside a function body** | `'own' is only allowed inside a function body` |
| The array shape is not supported | `'own' does not support arrays` |
| The closing `}` must be at the **start of a line** | `auto-drop requires the closing '}' at the start of a line` |
| Not allowed inside a `switch` body | `own is not supported inside a switch` |
| Not allowed for a `static` local | `a static local cannot be 'own'` |

The start-of-line requirement for `return` **holds only on L2** (line-by-line rewriting needs it).
ct-ast has **no requirement** on the position of `return`: the release is injected before the
`return`, and an inline `if (c) return 1;` is still injected inside the branch.

## 3. Scenario 2: free it early → use `delete`

```ct
Box *p = malloc(sizeof(struct Box));
p->n = 1;
delete p;      /* → if (p) { Box_Drop_drop(p); free(p); p = 0; } */
```

Two behaviours to remember:

1. **`delete` nulls the pointer.** Afterwards `p == 0`, so you no longer need to write `p = 0;` by
   hand; when the argument is not an lvalue (e.g. `delete get();`) it only frees and assigns
   nothing.
2. **`delete` cancels autodrop**, so there is no double free — mixing `own` + `delete` is therefore
   safe

**Typical misuse**: `delete` on a borrowed pointer (§5), or `delete` on an arena pointer (§8).

## 4. Scenario 3: the object holds resources → `Drop` recursion

This is the biggest pain Ct eliminates. Previously you had to hand-write
`free(cfg->dev->buf->data); free(cfg->dev->buf); …`; miss one level and it leaks, add one level and
it double-frees.

```ct
struct Buffer { char *data; } use Drop;
struct Device { struct Buffer *buf; } use Drop;
struct Config { struct Device *dev; } use Drop;

impl Drop for Buffer { void drop() { free(self->data); } }
impl Drop for Device { void drop() { delete self->buf; } }
impl Drop for Config { void drop() { delete self->dev; } }

int main(void)
{
    {
        own Config *c = malloc(sizeof(struct Config));
        c->dev = malloc(sizeof(struct Device));
        c->dev->buf = malloc(sizeof(struct Buffer));
        c->dev->buf->data = malloc(8);
        /* … 用 … */
    }                     /* 出口：Config → Device → Buffer → free(data) */
    return 0;
}
```

**Key points**:

- `drop()` releases only **the resources the object itself holds**; do not `free(self)` — the outer
  layer does that
- Inner layers use `delete` to trigger the next level of recursion
- The difficulty drops from "managing a tree" to "managing the root node"
- For the outer layer still use `own` inside a block (reason in the status note of §2)

## 5. Scenario 4: a borrowed pointer → do nothing

```c
/* C 对照：借来的指针，不拥有 */
struct Context { struct Buffer *buf; };   /* 只是引用，不拥有 */

void render(struct Context *ctx)
{
    /* ctx 和 ctx->buf 都是借来的 —— 绝不能 delete */
    draw(ctx->buf);
}
```

The test is simple: **did you ever call `malloc` for it? If not, it is not yours.**

C's syntax does not distinguish own / borrow, and Ct currently has no syntax marker either — so this
relies on **convention** (the `borrow` proposal is in §15). Mark parameters with
`/* borrowed */`.

### 5.1 The correct mental model: an "owner", not a "reference count"

When deciding whether you may free, the question is not "**how many pointers point at it**" but:

> **Is there still anyone who thinks it is their job to free it?**

```ct
int handle(void)
{
    own Request *r = malloc(sizeof(struct Request));
    parse(r);        /* r 传进去了，但 parse 只是借用 */
    render(r);       /* 同上，借用指针随栈帧消失 */
    return 0;
}
```

The call stack unwinds layer by layer, and by the time control returns to the owner **all the
intermediate borrowed pointers have vanished with their own stack frames**. So "in the end only one
owner remains" does not contradict "several pointers exist at the same time" — none of them own.

**Conclusion: passing to sub-functions is safe, even with many levels of nesting** — as long as
those sub-functions only borrow.

### 5.2 The one thing to guard against: a pointer flowing somewhere that outlives the current scope

```c
/* C 对照：全局存指针，寿命失控 */
Request *g_last;                    /* 全局，活得比谁都长 */

void store(Request *r)
{
    g_last = r;                     /* 存起来了 */
}

int handle(void)
{
    Request *r = malloc(sizeof(struct Request));
    store(r);                       /* 传参 —— 不算逃逸 */
    delete r;                       /* ← 释放后 g_last 变悬垂指针 */
    return 0;
}
```

**Ct reports an error instead of staying silent.** `ct build` reports `E-MEM-001` at the call
site, in the form:
`call to 'store': parameter 'r' is stored outside the call (write at line <N>); declare the parameter 'borrow'`.
To let a parameter escape for real, write `borrow` explicitly on `store`'s parameter and spell it
out in the contract; otherwise the compiler does not allow a callee to write it into a global /
field / container. This check is a **one-level summary within the same unit** (direct writes plus
one-hop call propagation): cross-unit, function pointers and deeper hand-offs can still slip
through, so lifetime contracts are still a human decision.

> **A same-level assignment is caught by escape analysis; hiding it inside a callee is now caught
> one level deep by `E-MEM-001`, but deeper hand-offs still need the contract.**

### 5.3 Long-lived objects: create them up front, only borrow

```c
/* C 对照：长寿命全局，只借用 */
static Logger g_logger;            /* 程序启动时建好，从不释放 */

void handle(void)
{
    g_logger.log("...");           /* 只是引用，绝不 delete */
}
```

Ct blocks one mistake syntactically: `own` is allowed only inside a function body, and **at file
scope it is an immediate compile error** (`'own' is only allowed inside a function body`) — you
cannot accidentally mark a global object as `own`.

Global / static objects are naturally "created once, live until the program ends, never freed" and
are **outside the scope of the memory-management machinery**.

## 6. Scenario 5: transfer of ownership → `own` steps aside

```ct
Box *q = 0;
{
    own Box *p = malloc(sizeof(struct Box));
    q = p;                   /* p 以独立右值出现 = 逃逸，取消 p 的 autodrop */
}
```

Three cases that cancel autodrop:

| Case | Consequence |
| --- | --- |
| `p = …;` reassignment | autodrop is cancelled |
| `q = p;` as a standalone rvalue | autodrop is cancelled (transfer of ownership) |
| `return p;` | autodrop is cancelled (handed to the caller) |

**Not an escape**: reads of fields / elements such as `x = p->n;`, `x = p[0];`.

Escape analysis is **conservative**: it prefers a missed release (a leak warning) over a wrong
release (double free, freeing a borrowed object). That is the right trade-off — **a leak can be
warned about, a dangling pointer cannot**.

## 7. Factories and memory policy: converge the lifetime in one place

In Ct's memory system a factory is not merely "useful"; it is the glue that strings together three
mechanisms: traits, `Drop` and pooling:

| Ct mechanism | What it plays in a factory |
| --- | --- |
| **trait** | The factory returns an interface type, and the caller does not care about the concrete type |
| **Drop** | The destruction policy is defined in one place instead of being scattered |
| **Arena / pool** | The carrier for bounded reuse and batch reclamation |

> A factory **creating** is not the same as a factory **owning**. Ownership is about "does anyone
> still think it is their job to free it after it is returned".

> The functions `dial` / `close` / `pool_lookup` / `make` / `pool_add` / `conn_open_extra` in this
> section are **illustrative functions**; replace them with your own implementations. This section
> only demonstrates ownership and release responsibility.

### 7.1 Three factory shapes

| Shape | Memory policy | Does the factory keep the pointer | Caller contract |
| --- | --- | --- | --- |
| **Handover** | Allocate on demand, discard after use | No | `own` or `delete` |
| **Shared** | Pooled reuse, held long-term | Yes | **Borrow, never free** |
| **Bounded** | Keep N, still create beyond that, reclaim when pressure falls | Yes | **Borrow, never free** |

The last two impose exactly the same contract on the caller — only the factory's internal policy
differs. That is precisely the value of OO: **the caller does not need to know which one you use.**

### 7.2 Handover factory: the caller is the owner

```ct
struct Conn { int fd; } use Drop;

impl Drop for Conn {
    void drop() { close(self->fd); }
}

struct Conn *conn_open(const char *host)
{
    struct Conn *c = malloc(sizeof(struct Conn));
    c->fd = dial(host);
    return c;                    /* 所有权移交给调用者 */
}

int main(void)
{
    own struct Conn *c = conn_open("a.b.c");
    /* … use … */
    return 0;                    /* exit: Conn_Drop_drop(c) + free(c) + null */
}
```

> `own Conn *c = conn_open(...)` is now **legal**: the initialiser is a factory call returning
> `struct Conn *`, and it generates AutoDrop exactly like `malloc` / `calloc`. To release early,
> `delete c;`.
> The precondition for `own` is still factory semantics — only a **handover** factory's return
> value can be taken over; shared / bounded factories are always borrowed and never released.

Rule: **the factory creates it and hands it over, after which the factory no longer holds the
pointer** → it is an ordinary object, owned or deleted by the caller.

### 7.3 Shared factory: the caller does nothing

```c
/* C 对照：共享型工厂，只借出、不移交 */
struct Conn *conn_get(const char *host)   /* 从池里取，可能是复用的 */
{
    struct Conn *c = pool_lookup(host);
    if (c == 0) { c = make(host); pool_add(c); }
    return c;                    /* 借出，不是移交 */
}

int main(void)
{
    struct Conn *c = conn_get("a.b.c");
    /* … 用 … */
    return 0;                    /* 不 delete！工厂仍持有它 */
}
```

Two iron rules:

- **Handover** → the caller `delete`s
- **Shared / bounded** → **do nothing**, pure borrowing

### 7.4 Naming convention: the only guard before `borrow` lands

Ct currently has no syntax distinguishing own / borrow, so **the two factory kinds must be told
apart by naming**:

| Handover (the caller frees) | Borrow (never free) |
| --- | --- |
| `*_open` / `*_create` / `*_make` | `*_get` / `*_lookup` / `*_shared` / `*_borrow` |

Add one more comment line in the header as a second safety net:

```c
/* C 对照：移交型工厂，caller owns */
struct Conn *conn_open(const char *h);   /* caller owns */
struct Conn *conn_get(const char *h);    /* borrowed, do not free */
```

### 7.5 Bounded factory: implementing the eviction policy with a static pool

```ct
struct ConnPool { struct Conn slots[10]; int used[10]; } use Drop;
static struct Conn *conn_open_extra(void);   /* 定义在本文件后面：CT 要求「先声明后用」 */

struct Conn *pool_acquire(struct ConnPool *p)
{
    int i;
    for (i = 0; i < 10; i++) {
        if (p->used[i] == 0) { p->used[i] = 1; return &p->slots[i]; }
    }
    return conn_open_extra();        /* 超出上限：照建，但不在池里 */
}

void pool_release(struct ConnPool *p, struct Conn *c)
{
    int i;
    for (i = 0; i < 10; i++) {
        if (&p->slots[i] == c) { p->used[i] = 0; return; }
    }
    delete c;                        /* 池外的临时对象，压力回落时回收 */
}

impl Drop for ConnPool {
    void drop() {
        int i;
        for (i = 0; i < 10; i++) {
            if (self->used[i]) { Conn_Drop_drop(&self->slots[i]); self->used[i] = 0; }
        }
    }
}
```

**Note the divide here**: a slot inside the pool (in the static array) is **never `free`d**, only
marked `used`; only temporary objects outside the pool are really allocated and need `delete`. The
caller may receive either kind, **so it never frees anything**.

> Implementation hint: **only `self` can be used** inside an `impl` body; writing `p->used[i]` there
> reports `use of an undeclared variable`. `Conn_Drop_drop` is the real mangled function name, and
> calling it directly from source is legal (the emitter provides a prototype); if it is called
> before its definition, add a prototype line such as `static void conn_close(struct Conn *c);`
> yourself.

### 7.6 ⚠️ The bottom line: the factory itself must be bounded

This is the **single non-negotiable** requirement when designing a factory:

- A cache that only grows = **memory grows monotonically**
- A registry that is never cleaned = the same
- And such a leak **cannot be found by the compiler** — the objects are all held "legally"; it is not
  that nobody frees them

So when setting the policy, **"a limit + eviction" is the default requirement, not an optional
optimisation**:

1. If there is a cache there must be a **limit**
2. If there is a limit there must be an **eviction policy** (LRU / idle timeout / reference counting)
3. `Drop` must be able to empty the whole pool at once (see `ConnPool_Drop_drop` in 7.5)

### 7.7 Special value in embedded systems

- **Small stack** (a few KB) → large objects cannot live on the stack; factories manage the heap /
  static pool centrally
- **The heap is often missing** → a static pool (N preallocated slots) is far more reliable than
  `malloc`
- **No fragmentation** → a pool of fixed-size slots has no fragmentation problem at all
- **Determinism** → the allocation cost is fixed, usable in hard real time

So in embedded systems **a bounded pooling factory should be the most recommended shape**, not the
handover one.

## 8. Scenario 6: unclear ownership → Arena (proposal, not landed)

> **Status**: proposal. `selfhost/ct-ast/runtime/arena/Arena.h.ct` is currently only a **compiler-
> internal node pool**, not a library for users; the code below is **pseudo-code** and does not
> compile today.

```c
/* 伪代码：Arena 尚未作为官方库存在 */
int handle(void)
{
    Arena a;
    arena_init(&a, 4096);

    Request *r = arena_take(&a, sizeof(struct Request));
    Buffer  *b = arena_take(&a, sizeof(struct Buffer));
    r->buf = b;

    parse(r);        /* 随便传五道，谁引用都不用管，也不用 delete */

    arena_reset(&a); /* 一次归零，完事 */
    return 0;
}
```

The principle: a bump pointer, allocation is one addition; **nothing is freed individually** — when
the lifetime boundary is reached the whole block is reset to zero. "Should this be deleted?" is not
solved under an arena; the **question disappears**.

> ⚠️ The real risk today: `own` accepts only `malloc` / `calloc` or a factory call returning that
> `struct X *`, and `arena_take` returns `void *`, so an arena object **can neither be `own`ed nor
> `delete`d**. The code `delete` generates is just `free(p)` — calling
> it on an arena pointer frees memory that was never `malloc`ed, **and crashes immediately**. The
> current compiler cannot recognise "this pointer comes from an arena"; only naming distinguishes
> them.

Two limitations of an arena; do not overuse it:

- **Deferred release**: objects only "die" at `reset`. Objects holding **fds / locks / hardware
  handles** **must not go into an arena**; keep using `own` / `delete` for those.
- **No individual reclamation**: long-lived objects mixed into the pool waste memory.

## 9. Decision table: pick the right one at a glance

```text
Where does this object come from?
├─ Borrowed (parameter / global / shared factory *_get)
│   └────────────────────→ do nothing, never delete
├─ Handover factory (*_open / *_create / *_make)
│   └────────────────────→ delete (cannot own)
└─ malloc'd by me
    ├─ Is the lifetime a clear boundary (one request / one frame / one connection)?
    │   └─ yes ───────────→ Arena (official library pending; for now a static pool or own)
    └─ no (a single exclusive object)
        ├─ Can it survive until the end of the block?
        │   └─ yes ───────→ own inside the block (nothing hand-written)
        └─ needs early release ──→ delete (nulls it automatically)
```

One more **self-check before freeing**:

```text
我要释放它了 —— 还有没有人觉得自己该释放它？
├─ 没有（中间都是借用，栈帧已退净） → 放心释放
└─ 有（被存进全局 / 长周期容器 / 共享工厂）→ 不该我释放
```

## 10. Common pitfalls checklist

| Pitfall | Symptom | How to avoid it |
| --- | --- | --- |
| The `}` is not at the start of a line | Compile error `auto-drop requires …` | Put `}` on its own line |
| Using `own` inside a `switch` body | Compile error | Move it outside the switch, or use `delete` |
| **A `goto` jumping out of scope** | **No release, silent leak** | Do not use `goto` to jump over an `own` declaration |
| **A callee storing the pointer in a global** | The call site reports `E-MEM-001`; the object can still dangle | Mark the parameter `borrow` and spell out the contract, or do not write such a function |
| `delete` on a borrowed pointer | double free | Mark the parameter `borrow` |
| `delete` on an object returned by a shared factory | double free / corrupting the pool | Tell `*_get` and `*_open` apart by name |
| `own` on a **shared** factory return value | Scope exit wrongly releases a shared object (double free / corrupting the pool) | Tell transfer and borrow apart by name; only borrow from a shared factory, never `own` |
| **A factory cache that only grows** | **Memory grows monotonically, the compiler cannot find it** | A cache must have a limit + eviction |
| `delete` on an arena pointer | **Immediate crash** | Only `reset` an arena, never `delete` |
| Ignoring leak warnings | A real leak | The warning is conservative; do not expect it to guess |

**The two most dangerous**:

- **`goto`** — the silent failure that shares its origin with `own`
- **A callee storing into a global** — `E-MEM-001` covers only a one-level summary within the
  same unit; cross-unit / deeper hand-offs are still unprotected

## 11. How to use leak warnings

```sh
$ ct leak.ct -o leak.c
leak.ct:20: warning: potential leak: 'leak' (Box*) allocated but never deleted

$ ct --diagnostics=json leak.ct -o leak.c    # 机器可读，写 stdout
```

- It is a **warning, not an error**, and does not stop compilation
- Path-sensitive: conditional `return`s are taken into account
- Covers `impl` method bodies
- **Only plain `malloc` pointers are reported**: `own` variables have autodrop registered and are
  **outside the leak analysis's reporting scope** (so a silent leak of a top-level `own` does not
  even get a warning)
- **Conservative**: prefer a miss to a false positive — no warning does not mean no leak
- **Package-level enforcement**: `leaks = error` in `ct.pkg` (v0.82.0, language specification
  §4.72) turns this package's `potential leak` and direct-cycle warnings into build failures; the
  default is `warn`, and old packages are unchanged
- **Direct cycles in `Box<T>` fields**: limited to 3 edges in depth; self-cycles / A→B→A /
  A→B→C→A report `potential reference cycle`, worded as "possible leak unless the cycle is broken
  by hand"; trees / parent-child structures use `/* ct: allow-cycle */` plus an upward raw pointer
  ([patterns §5](patterns.en.md#5-parent-child-structure-trees))
- **Not covered**: runtime cycles, and indirect cycles through `Vec<Box<T>>` / generics / typedefs;
  `--debug-leaks` still reports only unpaired alloc/release counts and is not cycle detection

The right attitude: **treat a warning as a hint to check, not as a guarantee to relax on.**

## 12. Do we still need to worry?

**In most cases, no.** Already eliminated:

- ✅ Layer-by-layer omissions in nested release (`Drop` recursion)
- ✅ Forgetting to free (`own` fallback **+** leak warnings; release and null on `}` and before
  every `return`)
- ✅ Inconsistent release across multiple paths (handled uniformly at scope exit)

What remains:

- ⚠️ **Telling own / borrow apart** (`borrow` can already annotate, but you still rely on it when
  things go wrong)
- ⚠️ **`goto` silently disabling release**
- ⚠️ **A callee storing the pointer in a global** (no interprocedural analysis)
- ⚠️ **Mixing arena with `delete`** (crashes today)
- ⚠️ **Unbounded factory caches** (a leak the compiler cannot find)

None of these is a "did you remember" problem; they are all **structural boundaries** — as long as
you avoid `goto`, never `delete` an arena pointer, never free borrowed pointers, do not write
"stores into a global" functions, and keep every factory bounded, the rest is up to the compiler.

**Assessment of the system**: at the mechanism level it has taken shape (`own` + `Drop` recursion +
leak warnings + `borrow` + factory convergence); tooling still has the last mile — Arena is not
exposed as an official library (§8).

## 13. Seven rules worth writing into the team conventions

1. **Default to `own` inside a block**; if you can avoid hand-writing `delete`, do (the release point
   stays closer to the use)
2. **Write `borrow` on function parameters** to state that they are not owned
3. **Never write functions that "store the incoming pointer into a global / long-lived container"**;
   if it is really needed, let the caller not `own` it and make the container responsible
4. **Tell factory kinds apart by name**: `*_open` / `*_create` / `*_make` = handover (the caller
   `delete`s); `*_get` / `*_lookup` / `*_shared` = borrow (the caller never frees)
5. **Create long-lived objects during initialisation**; functions only use them, never create,
   only borrow, never delete (Ct already guarantees `own` is unavailable at file scope)
6. **Use an arena only where the boundary is clear, and never `delete` an arena pointer**
7. **Factories must be bounded**: a cache must have a limit, a limit must have an eviction policy,
   and `Drop` must be able to empty the whole pool at once

## 14. One-sentence mental model

> **Passing to a sub-function is safe (even with many levels of nesting), because borrowed pointers
> vanish with the stack frame; the only danger is "a pointer flows somewhere that outlives the
> current scope".**
>
> The criterion is not "how many pointers point at it", but "is there still anyone who thinks it is
> their job to free it".
>
> And the point of a factory is: **to converge the answer to "who should free it" into one place.**

## 15. `borrow` + `Handback` (landed in v0.16.0)

To give "borrow" a syntax marker, the design is in
[design/borrow.md（中文）](history/design/borrow.md) (the full proposal + premise corrections +
decision items D1–D6). The one-sentence version:

- **`borrow` as a parameter annotation** (stage one): zero change to code generation, only two
  checks — `delete` is forbidden, and storing into a longer-lived place is forbidden
- **`borrow` as a variable declaration** (stage two): at exit it automatically runs
  `<S>_Handback_handback(p); p = 0;`, **without `free`**, fully symmetric with `own`
- **`Handback` is implemented on the borrowed object** (not on the factory): at scope exit the
  compiler only has the object pointer, and the hand-back action must be reachable from that pointer
- **It does not eliminate all dangling pointers**: `store(r)` is now blocked by `E-MEM-001`
  (the parameter must be marked `borrow`), but that is only a one-level summary within the same
  unit; cross-unit, function pointers and deeper hand-offs can still slip through, and `goto`
  remains a silent failure
- **Known limitations**: `impl Handback for S` must be in the same unit as the borrow point
  (`borrow` and the implementation do not cross units yet), and a borrowed handle cannot be
  reassigned, nor stored in a `static` local or a global

## 16. General principle: the three roots of ownership

> **For every heap object, ownership must be traceable to a "root"; no pointer floats outside
> unmanaged.**

| Root | Shape | Release time |
| --- | --- | --- |
| **Stack frame** | `own T *p` inside a block | automatically at scope exit |
| **Static storage** | the global / `static` object itself | at program end, never freed |
| **Container / factory** | pools, registries, bounded caches | emptied as a whole when the container's `Drop` runs |

**So what to avoid is not "global variables" but "unmanaged global pointers".**

| Shape | Verdict |
| --- | --- |
| `static Logger g_logger;` (the object **is** static storage) | ✅ **recommended**, the embedded first choice, never leaks |
| `static ConnPool g_pool;` (the container holds all objects) | ✅ **recommended**, bounded + `Drop` can empty it |
| `Request *g_last;` (a heap pointer attached to a global inside a function) | ❌ **the only dangerous shape**, nobody owns it |

Static allocation is exactly what embedded systems encourage — small stacks, a frequently missing
heap. What Ct discourages is "attaching a heap pointer to a global", which leaves ownership without
a root.

Only three things are left to human judgement (all structural boundaries, not memory problems):

1. **Factories must be bounded** (an unbounded cache is the only leak the compiler cannot find)
2. **Do not use `goto` to jump over `own` / `borrow` declarations** (the only silent failure)
3. **Never write functions that "store the incoming pointer into a global"** (the only unprotected
   dangling source; no interprocedural analysis)
