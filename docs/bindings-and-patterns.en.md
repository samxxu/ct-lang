# Bindings and pattern recipes

> English · [中文](bindings-and-patterns.md)

> Chinese is normative. This English mirror is informative only; where the two differ,
> the Chinese text wins.
>
> For people writing bindings, container wrappers and C interop in Ct. Each recipe gives:
> **when to use it → the minimal copyable code → common mistakes → one negative example (what red
> looks like)**. The code follows the unit conventions of `ct build`; spellings that work only under
> the single-file `ct-ast` are marked separately.
>
> Related specifications: [language-spec.md](language-spec.en.md) (`.h.ct` / `.m.ct` /
> variadics / function pointers / containers), [package-guide](package-guide.en.md). This document
> adds no language feature; it records only spellings that work today.
>
> **Baseline shape for the C boundary**: the complete shim (`.shim.h` + `.shim.c` + `.m.ct`) is
> given once, in [§2](#2-variadic-c-functions-three-curl_setopt_-shims); escape-layer snippets in
> the other sections no longer repeat `<...>` or `#include`, and when C declarations are needed go
> back to the shim in §2 or include them yourself in a package with `--c-boundary=allow`. The
> normative definition of the strict boundary is in
> [language-spec §4.66](language-spec.en.md).

## 1 Heterogeneous values: `union` + `int tag` + `Map<char *, struct JsonRef>`

**When to use it**: JSON nodes, parameter tables, a DSL's `Value` — the same slot may hold an
integer, a float or a string; tell them apart with a tag and put the value in a `union`.

```ct
union JsonValue {
    int i;
    double d;
    char *s;
};

struct JsonRef {
    int tag;              /* 0 = int, 1 = double, 2 = string */
    union JsonValue v;
};

int main(void)
{
    Map<char *, struct JsonRef> obj = {};
    struct JsonRef r;
    struct JsonRef *p;

    r.tag = 0;
    r.v.i = 42;
    obj.put("answer", r);

    r.tag = 2;
    r.v.s = "ct";
    obj.put("name", r);

    p = obj.get("answer");          /* V = struct JsonRef，get 返回 V* */
    if (p != 0 && p->tag == 0)
        printf("%d\n", (*p).v.i);   /* 多一层 *：p 指向槽位里的值 */

    obj.release();
    return 0;
}
```

- The key of `Map<char *, V>` is a `char *`, compared with `strcmp`; **the key is not copied** and
  must outlive the map (a literal, a static table, or a heap string freed by hand before the map is
  released).
- `V` is copied into the slot by value; `struct JsonRef` has no `retain` / `release`, so releasing
  the map does not recursively free the heap memory `v.s` points at — whoever allocates frees it.
- `get` returns `V *`. When `V` is itself a pointer it is `V **`; that is where "one extra `*`"
  comes from.
- Initialise an empty map with `= {}`, or write `obj.h = 0;`; `put` on a `Map` allocates the header
  only when `h == 0`.
- `printf` gets `<stdio.h>` added by the compiler for a direct call, and **needs no `#include`**
  ([§4.67](language-spec.en.md)); this snippet is directly `ct build`-able under the strict
  boundary.

**Common mistakes**

1. Writing the value type as `Map<char *, struct JsonRef *>` and then receiving it as
   `struct JsonRef *p = obj.get(...)`: `get` returns `struct JsonRef **`, one level deeper.
2. Using a stack local `char key[16]` as the key; after the function returns the map is full of
   dangling keys.
3. Assuming `obj.release()` frees `v.s`; it releases element by element only for **element types
   that have the `__ct_elem_release` protocol** (containers, `String`, `Box`, `use Drop` and so
   on); a bare `struct JsonRef` has no such protocol and `v.s` is still yours.

**Negative example (expected red)**

```c
Map<char *, struct JsonRef *> m = {};
struct JsonRef *p = m.get("k");
```

```text
error: initializer: expected 'struct JsonRef *', got 'struct JsonRef * *'
```

Fix: use `struct JsonRef` as the value (the spelling in this document), or write
`struct JsonRef **pp = m.get("k");` explicitly.

## 2 Variadic C functions: three `curl_setopt_*` shims

**When to use it**: the third argument of a C API is variadic and its type changes with the option
(`curl_easy_setopt` is the classic case); exposing `...` directly postpones type errors to run time.
Three shims with concrete types pin the types down.

```c
/* curl.shim.h —— 与 curl.m.ct 同目录、同 base */
#ifndef CURL_SHIM_H
#define CURL_SHIM_H

#include <curl/curl.h>

int curl_setopt_long(CURL *h, int opt, long v);
int curl_setopt_str(CURL *h, int opt, char *v);
int curl_setopt_ptr(CURL *h, int opt, void *v);
int curl_logf(char *fmt, ...);

#endif
```

```c
/* curl.shim.c */
#include "curl.shim.h"
#include <stdarg.h>
#include <stdio.h>

int curl_setopt_long(CURL *h, int opt, long v)
{
    return (int)curl_easy_setopt(h, (CURLoption)opt, v);
}

int curl_setopt_str(CURL *h, int opt, char *v)
{
    return (int)curl_easy_setopt(h, (CURLoption)opt, v);
}

int curl_setopt_ptr(CURL *h, int opt, void *v)
{
    return (int)curl_easy_setopt(h, (CURLoption)opt, v);
}

int curl_logf(char *fmt, ...)
{
    va_list ap;
    int n;

    va_start(ap, fmt);
    n = vfprintf(stderr, fmt, ap);
    va_end(ap);
    return n;
}
```

```c
/* curl.m.ct —— 只写 recipe；shim 头由编译器自动 include 进消费者 .c */

namespace curl;

pub trait Easy {
    int setopt_long(void *h, int opt, long v);
    int setopt_str(void *h, int opt, char *v);
    int setopt_ptr(void *h, int opt, void *v);
    int logf(char *fmt, ...);
}

map trait Easy for namespace curl {
    setopt_long(h, opt, v) -> curl_setopt_long(h, opt, v);
    setopt_str(h, opt, v)  -> curl_setopt_str(h, opt, v);
    setopt_ptr(h, opt, v)  -> curl_setopt_ptr(h, opt, v);
    logf(fmt, ...)         -> fprintf(stderr, fmt, ...);
}
```

```c
/* main.ct —— 必须走 ct build；.m.ct 不能被 ct compile 直接编译 */

import curl::curl;

int main(void)
{
    void *h = curl_easy_init();
    int rc;

    if (h == 0) return 1;
    rc = curl::Easy::setopt_long(h, CURLOPT_TIMEOUT, 10);
    curl::Easy::logf("rc=%d\n", rc);
    curl_easy_cleanup(h);
    return 0;
}
```

- `.shim.h` / `.shim.c` must share the directory and base name with `.m.ct`; if a `.shim.c` exists,
  a `.shim.h` must exist too. The **formal contract** (naming, header boundaries, ownership, error
  codes, ISR/task context, ABI, host mock + Renode) is in
  [the C shim contract](c-shim-contract.en.md); this document gives only the recipe.
- The shim header is resolved by **file name**; `ct build` automatically adds `-I <shim directory>`
  to the `cc` line and includes it.
- `void *` is used for `CURL *` so that Ct does not need to know the types in the C header; C allows
  an implicit conversion of `void *` to an object pointer, and the ABI is unchanged.
- A `.m.ct` method may end with `...`, and the recipe must forward `...` unchanged; `...` must
  appear **both** in the binding and in the method signature, and last in both.

**Method-side variadics (LANG-32 / D-035).** In an ordinary `.ct`, a struct inherent method or a
dynamic trait method may also be variadic; no shim is needed because the receiver is the named
parameter C requires (`self`), and the vtable slot is spelled
`ret (*)(void *, <named...>, ...)`:

```c

struct Log { int base; }

impl Log {
    /* zero explicit named parameters is legal: `self` is the va_start anchor */
    int show(...) {
        va_list ap;
        int n;
        va_start(ap, self);
        n = va_arg(ap, int);
        va_end(ap);
        return self->base + n;
    }
}
```

- The tail is **not checked** for type or count (as with C varargs in §4.22); the first time
  arguments enter a method's variadic tail, stderr carries
  `ctc: warning: the '...' arguments of '<callee>' are passed through unchecked; types and count
  are the caller's responsibility`. **Errors there surface only at run time, and the caller is
  responsible.**
- The trait and the impl must agree on `...` (D035-7); a closure cannot go in a `...` tail
  (D035-8).
- `.m.ct` static recipes keep the forwarding rule above and do not get that notice.

**Common mistakes**

1. Writing `...` in a free function or a `static` method with no named parameter: reports
   `'...' needs a named parameter before it` (an instance method's `self` satisfies it; see the
   method-side note above).
2. The `.m.ct` trait has `...` but the recipe does not: reports
   `a variadic trait method must forward '...' in its binding`.
3. `ct compile curl.m.ct`: `.m.ct` is only imported by `ct build`, and `ct compile` refuses it
   directly.

**Negative example (expected red)**

```c
pub trait Bad { int m(char *fmt, ...); }
map trait Bad for namespace lib { m(..., fmt) -> printf(..., fmt); }
```

```text
error: '...' must be the last binding parameter
```

## 3 Function pointers across modules: `pub typedef` + `.h.ct`

**When to use it**: callback tables, plugin entry points, publishing a C library's `fn` pointer type
to several units. The type is written once in `.h.ct`, and consumers use its bare name.

```c
/* lib/callback.h.ct */
namespace lib;

pub typedef int (*BinOp)(int, int);

pub struct Calc {
    BinOp op;
};

pub int calc_run(struct Calc *c, int a, int b);
int calc_run(struct Calc *c, int a, int b)
{
    return (*c->op)(a, b);
}
```

```c
/* main.ct */

import lib::callback;

static int add(int a, int b) { return a + b; }

int main(void)
{
    Calc c;

    c.op = add;
    printf("%d\n", calc_run(&c, 2, 3));
    return 0;
}
```

- `pub typedef` enters the dependent units' generated `.h` just like `pub struct` / `pub trait`;
  consumers write the bare names `Calc` / `BinOp`, and the compiler resolves them to the C names in
  the namespace. `pub` **functions** differ: the call site must carry the namespace, written
  `lib::calc_run(...)`; a bare `calc_run(...)` reports that a namespace qualification is required.
- The function-pointer type itself is emitted in the same shape as the source, but the generated C
  name carries the namespace prefix (`BinOp` → `lib_BinOp`, `Calc` → `struct lib_Calc`); the Ct side
  still writes the bare names `Calc` / `BinOp`. Cross-unit ABI compatibility relies on **every unit
  declaring with the same `.h.ct`** — do not write one typedef with a different spelling in each of
  two units.
- Points to watch at the binding boundary:
  - The C-side function pointer's calling convention must match the `ret (*)(params)` Ct emits; do
    not pass a non-default convention such as `__stdcall` across a DLL/so boundary.
  - Do not treat a Ct closure literal as an ordinary function pointer: a closure has the two-word
    `(fn, env)` ABI, not a single C pointer (see SH-67). For a callback, write a named function, or
    use an explicit `struct` + trait.
  - A variadic function pointer must have a named parameter before `...` (`int (*logf)(char *, ...)`
    is fine; `int (*bad)(...)` reports `'...' needs a named parameter before it`).
  - Nested function pointers (`int (**f)(int)`) and arrays of function pointers as parameters are
    not supported.

**Common mistakes**

1. Writing only `typedef` in `.h.ct` without `pub`: consumers cannot see the type.
2. Assigning a closure literal to a function-pointer field, expecting it to be a C callback.
3. Two units each writing `typedef int (*Cb)(int);` and one of them with different parameter types;
   the link step does not complain, and the stack is misaligned at run time.

**Negative example (expected red)**

```c
Calc c;
c.op = (int x, int y) => x + y;
```

```text
error: this closure is a binding, not a value (inline it or use a struct + trait)
```

For a callback, write a named function, or change it to a `struct` + `trait` following the `note:`
hint.


## 4 The four semantics of `foreach` over a `Vec`

**When to use it**: iterating the built-in `Vec<T>`, when you need to know the loop bounds and
whether `item` and `i` really are slots inside the container.

```c

int main(void)
{
    Vec<int> xs = { 1, 2, 3 };
    Vec<int> alias = xs.retain();   /* 第二个 handle，用来在 body 里增长 */
    int rounds = 0;

    foreach (xs) {
        rounds = rounds + 1;
        item = item + 100;          /* 只改副本，不回写 xs */
        if (rounds == 1)
            alias.push(4);          /* 通过另一个 handle 增长：不延长本轮 */
    }

    printf("%d %d %d\n", rounds, xs.len(), xs.get(0));
    alias.release();
    xs.release();
    return 0;
}
```

Output: `3 4 1`. The four semantics:

| # | Semantics | Meaning |
| --- | --- | --- |
| 1 | The length is snapshotted once | The loop bound is `len()` at the moment `foreach` is entered; growing inside the body does not extend this round |
| 2 | `item` is copied by value | Changing `item` does not change the container slot; to write back use `set(i, item)` |
| 3 | `i` is read-only | `i = …` / `i++` / `&i` are all hard errors; it is a position, not a variable |
| 4 | Changing the container inside the body does not extend the loop | Directly changing the iterated variable (`xs.push` etc.) is a separate L31-22 hard error; changing it through another handle still runs only the snapshotted length |

**Common mistakes**

1. Calling `xs.push(x)` / `xs.set(...)` directly inside `foreach (xs)`: reports
   `cannot mutate the container being iterated; take a copy or collect the indices first`.
2. Assuming `item = ...` writes back into the container; it only changes the local copy.
3. Using `i` as a writable counter.

**Negative example (expected red)**

```c
foreach (xs) {
    i = 10;
}
```

```text
error: the foreach index 'i' is read-only
```

## 5 `own` and `Vec<char>`: a factory handle can be released automatically too

**When to use it**: you need a heap object that is released automatically, or you want to build a
string with `Vec<char>`. `own` has three common initialisers: `malloc(...)`, `calloc(...)`, and a
**factory call returning `struct X *`**; all three generate the same AutoDrop (`Drop` + `free` +
nulling). `own T *p = 0;` is a legal empty initialiser and registers no AutoDrop.

> This section uses `malloc` / `free` / `memcpy`, which belong to the C boundary: declare the C
> prototypes in a shim as in §2, or include them in a package with `--c-boundary=allow`; only the
> Ct side is shown below and the `#include`s are not repeated.

```ct
/* C declarations: see the shim in §2 or an allow package */
struct Buf {
    char *data;
    int len;
} use Drop;

impl Drop for Buf {
    void drop() {
        free(self->data);
    }
}

static struct Buf *buf_new(int n)
{
    struct Buf *b = malloc(sizeof(struct Buf));
    if (b == 0) return 0;
    b->data = malloc((size_t)n + 1);
    if (b->data == 0) {
        free(b);
        return 0;
    }
    b->len = 0;
    return b;
}

static void buf_release(struct Buf *b)
{
    if (b == 0) return;
    free(b->data);          /* the part Drop is responsible for */
    free(b);                /* the handle itself */
}

int main(void)
{
    own struct Buf *a = calloc(1, sizeof(struct Buf));
    a->data = malloc(8);
    a->len = 5;
    memcpy(a->data, "hello", 5);
    /* automatic at block end: Buf_Drop_drop(a) + free(a) */

    own struct Buf *b = buf_new(8);   /* factory call: legal, the same AutoDrop is generated */
    b->data[0] = 'x';
    b->len = 1;
    /* automatic at block end: Buf_Drop_drop(b) + free(b) */

    struct Buf *raw = buf_new(8);     /* bare handle: no AutoDrop */
    raw->len = 2;
    buf_release(raw);                 /* without own, write the Drop fields + free the handle by hand */

    printf("%d\n", a->len);
    return 0;
}
```

- `own T *p = malloc(...)` / `calloc(...)` / `factory()` are all legal provided the factory returns
  `struct T *`; all three initialisers enter the AutoDrop ledger.
- `own` still rejects **ordinary variables / other expressions**: `own struct Buf *o = b;` (`b` is a
  variable) reports
  `'own' requires a malloc, calloc or factory call returning 'struct Buf *'`. A factory returning
  `void *` or another type (an allocator such as `arena_take`, for example) is also out of scope.
- A bare handle without `own` has no AutoDrop: the end of the block will not `free` it for you, so
  release must be hand-written like `buf_release`, spelling out the fields `Drop` is responsible
  for and the release of the handle itself.
- `Vec<char>` is not a string: it has no `reserve`, no bulk append and no `c_str`; `get` returns a
  **copy by value**, and there is no guarantee of a trailing `\0`. When building one you must
  supply the last step yourself:

```ct
/* C declarations: see the shim in §2 or an allow package */
Vec<char> v = {};
char *s;
int k;

v.push('h');
v.push('i');
v.push(0);
s = malloc((size_t)v.len() + 1);
for (k = 0; k < v.len(); k++) s[k] = v.get(k);
s[v.len()] = 0;
v.release();
printf("%s\n", s);
free(s);
```

- A `Vec<T>` handle has only `h`, no `data` field; do not write `v.data`.

**Common mistakes**

1. `own struct Buf *o = b;` — the initialiser is an ordinary variable, not a `malloc` / `calloc` /
   factory call.
2. `char *p = v.data;` — a `Vec`'s layout is `{ ct_buf *h; }`, with no `data`.
3. Passing a `Vec<char>` to C as a `Str` when there is no trailing `\0`.

**Negative example (expected red)**

```ct
struct Buf *b = buf_new(8);
own struct Buf *o = b;
```

```text
error: 'own' requires a malloc, calloc or factory call returning 'struct Buf *'
```

## 6 Nullable lookups: `Map.get` returns 0 for a missing key

**When to use it**: a table lookup where the key may not exist; `Map.get` represents "absent" with
a null pointer, not with a sentinel return value.

```c

int main(void)
{
    Map<char *, int> m = {};
    int *p;

    m.put("a", 1);

    p = m.get("a");
    if (p != 0)
        printf("%d\n", *p);

    p = m.get("missing");
    if (p == 0)
        printf("missing\n");

    m.release();
    return 0;
}
```

- `get` returns `0` for an empty table, a missing key, or a `0` key (the `get` in
  `lib/core/Vec.h.ct`).
- When you only need to know whether a key exists, use `has` (v0-PH-50): `Map::has(k)`,
  `Vec::has(i)`; `Vec::at(i)` returns a borrowed pointer and `0` on a miss. When `has` is true a
  value that happens to be `0` is still a legal hit, and it is not confused with "not found".
- What is returned is the **slot's address**, not a copy; it stays valid until the next `put` /
  `remove` / `clear` that grows or moves the table. If it must survive an operation, copy the value
  out first.
- Chained access must check for null by hand; C has no `?.`:

```c
struct JsonRef *r = obj.get("k");
if (r != 0 && r->tag == 0)
    printf("%d\n", r->v.i);
```

**Common mistakes**

1. `int v = *m.get("missing");` — it compiles, and dereferences a null pointer at run time.
2. Storing the pointer `get` returned, then `put`ting another key; after growth the pointer dangles.
3. Assuming a missing key returns the value `0`; what is returned is a `0` **pointer**, not an
   `int` zero value.

**Negative example (expected red)**

```c
Map<char *, int> m = {};
int v = *m.get("missing");
```

```text
$ ./a.out
zsh: segmentation fault
```

No compile error, SIGSEGV at run time — that is exactly why checking for null by hand is mandatory.

## 7 Atomic types and operations: `atomic T` + `ct_atomic_*` (Phase 41)

**When to use it**: shared counters across threads, cancellation flags, lock-free published
pointers. Since Phase 41 Ct provides the `atomic T` modifier and three built-in operations;
`_Atomic` / `atomic_load` / `atomic_store` from `<stdatomic.h>` still pass through as ordinary C
calls and are not taken over.

```ct
int main(void)
{
    atomic int hits = 0;
    atomic bool ready = 0;
    int expected = 0;

    ct_atomic_store(&hits, 1);
    if (!ct_atomic_cas(&hits, &expected, 2))
        return 1;
    ct_atomic_store(&ready, 1);
    printf("%d %d %d\n", ct_atomic_load(&hits),
           (int)ct_atomic_load(&ready), expected);
    return 0;
}
```

- `atomic int` / `atomic long` / `atomic bool` / `atomic void *` map to `_Atomic(T)`;
  `atomic int *` is "a pointer to an atomic int".
- The built-in operations are `ct_atomic_load` / `ct_atomic_store` / `ct_atomic_cas`, all seq_cst.
- CAS's second argument must be passed by address: `ct_atomic_cas(&x, &expected, desired)`; on
  failure the actual value is written back.
- **C11**: `ct build` uses `-std=c11` for atomic units; compile the C generated by `ct compile` with
  `-std=c11`.
- Atomic operations need a C11 compiler with `__atomic_*` support (GCC ≥ 4.7 / clang ≥ 3.1).
- `atomic` is a contextual modifier, not an unconditional keyword; `int atomic = 1;` stays legal.

**Relation to `<stdatomic.h>`**: the standard names `atomic_load` / `atomic_store` and the macro
usage of `_Atomic(struct S)` are unaffected; Ct's built-in names carry the `ct_` prefix. Do not
define functions with the same names as `ct_atomic_*`.

**Gate**: `test/ast/p41_*` covers load/store/CAS/cancellation flags/reference counting;
`selfhost/check-tsan.sh` runs TSan in the nightly Linux job. It is not the 12th hard gate; without
TSan locally it prints `SKIP`.

## 8 Chain builders: a string factory + object method chains (HTTP requests)

The paradigm definition is the same sentence shared by all documents, with a fixed three-part order:

1. **The starting point is a string**, not a constructor.
2. **Create the trait-defined object type through a factory**, not a struct; the struct is an
   implementation detail and does not appear in user code.
3. **The chain hangs off the interface**, and configuration methods return the same interface type.

The full explanation, the criteria for the two tiers, and the per-segment boundaries and error
wording of 0.44.1 are written only once in
[language-spec §4.10.1](language-spec.en.md#4101-chain-builder-paradigm-authoritative-definition-and-the-two-paths); this section
gives only the recipe.

**Pick the tier first**: the object is stateless, has a single implementation, and the caller does
not need to program against an interface → the lightweight path, with methods hung directly on the
primitive type (see the string-splitting recipe at the end of this section; the complete program is
in [examples/48_string_steps](../examples/48_string_steps/src/main.ct)); stateful, multiple
implementations, the caller programs against an interface → the full path, i.e. this section's main
recipe. Lightweight is not a wrong spelling.

**When to use it**: constructions such as a request or a configuration that "start from a piece of
text, configure a few items, and take one result". The goal is that the call site shows neither
construction details nor a long list of local variables. The main recipe here is an HTTP request
(the target shape of the full path; the interface segment does not hold yet in 0.44.1, and what
actually runs is the static-host shape, see §4.10.1):

```c
int status = "https://api.example.com/users"
                 .method("GET")                    /* char * 上的工厂 */
                 .header("Accept", "application/json")
                 .timeout(3000)
                 .send()                           /* 请求对象 → 响应对象 */
                 .status();
```

Three layers of receiver: `char *` (carrying only the factory) → the request object (configuration
methods return the host itself) → the response object (the closing method). Users see only these
three positions and never the host's concrete type name. For the runnable version (a static host,
not a trait object) see [examples/47_chain_factory](../examples/47_chain_factory/src/main.ct); the
0.44.1 breakpoint of the full path is in
[language-spec §4.10.1](language-spec.en.md#4101-chain-builder-paradigm-authoritative-definition-and-the-two-paths).

`http.shim.h` — an ordinary C adaptation layer (**stub**, no network):

```c
#ifndef HTTP_SHIM_H
#define HTTP_SHIM_H

struct HttpRequest {
    char *url;
    char *verb;
    char *accept;
    int timeout_ms;
    int headers;
};

struct HttpResponse {
    int status;
    char *body;
};

static inline struct HttpRequest http_request_new(const char *url, const char *verb)
{
    struct HttpRequest r;
    r.url = (char *)url;
    r.verb = (char *)verb;
    r.accept = "";
    r.timeout_ms = 0;
    r.headers = 0;
    return r;
}

static inline struct HttpRequest http_request_header(struct HttpRequest r,
                                                     const char *name,
                                                     const char *value)
{
    if (name != 0 && value != 0) {
        r.headers = r.headers + 1;
        if (name[0] == 'A' && name[1] == 'c') r.accept = (char *)value;
    }
    return r;
}

static inline struct HttpRequest http_request_timeout(struct HttpRequest r, int ms)
{
    r.timeout_ms = ms;
    return r;
}

/* 唯一会“发请求”的位置。stub；接 curl 时改成 curl_easy_perform。 */
static inline struct HttpResponse http_request_send(struct HttpRequest r)
{
    struct HttpResponse resp;
    if (r.timeout_ms < 0) {
        resp.status = 408;
        resp.body = "stub: timeout";
    } else {
        resp.status = 200;
        resp.body = "{\"users\":3}";
    }
    return resp;
}

static inline int http_response_status(struct HttpResponse r) { return r.status; }
static inline char *http_response_body(struct HttpResponse r) { return r.body; }

#endif
```

`http.m.ct` — which host each of the three layers of methods is bound to:

```c
namespace http;


pub type CRequest = struct HttpRequest;
pub type CResponse = struct HttpResponse;

pub trait HttpEntry {
    CRequest method(char *verb);
}

pub trait RequestBuilder {
    CRequest header(char *name, char *value);
    CRequest timeout(int ms);
    CResponse send();
}

pub trait ResponseView {
    int status();
    char *body();
}

map trait HttpEntry for type char * {
    method(s, verb) -> http_request_new(s, verb);
}

map trait RequestBuilder for type CRequest {
    header(r, name, value) -> http_request_header(r, name, value);
    timeout(r, ms)         -> http_request_timeout(r, ms);
    send(r)                -> http_request_send(r);
}

map trait ResponseView for type CResponse {
    status(r) -> http_response_status(r);
    body(r)   -> http_response_body(r);
}
```

`main.ct`:

```c
//@ct-requires: ct-ast
import http::http;


int main(void)
{
    int status = "https://api.example.com/users"
                     .method("GET")
                     .header("Accept", "application/json")
                     .timeout(3000)
                     .send()
                     .status();

    char *body = "https://api.example.com/users"
                     .method("GET")
                     .header("Accept", "application/json")
                     .send()
                     .body();

    printf("%d %s\n", status, body);
    return 0;
}
```

```sh
ct build examples/47_chain_factory/src/main.ct -o /tmp/http47 && /tmp/http47
# 200 {"users":3}
```

**Why it works**:

- Every hop is a type-host static mapping (defined in
  [language-spec §4.10.1](language-spec.en.md#4101-chain-builder-paradigm-authoritative-definition-and-the-two-paths)) that
  expands into one bare C call:
  `http_response_status(http_request_send(http_request_timeout(http_request_header(http_request_new("https://api.example.com/users", "GET"), "Accept", "application/json"), 3000)))`.
  No vtable, no boxing and no temporary objects.
- The `char *` host only acts as a factory and stores no state; the state lives in the host the
  factory produces, and the call site cannot see it.
- `header()` / `timeout()` return the host itself by value, so the next hop can keep using `.`.

**Lightweight recipe (stateless, single implementation)**: also starts from a string but introduces
no object. Hang the methods directly on `char *`; as long as they return `char *` the chain
continues, and `len()` closes it (the complete program is in
[examples/48_string_steps](../examples/48_string_steps/src/main.ct)):

```c
import text::text;

int n = "alpha,beta,gamma".split_once(',').split_once(',').len();   /* 5 */
```

```c
/* text.m.ct */
map trait TextSteps for type char * {
    split_once(s, sep) -> text_split_once(s, sep);
    len(s)            -> text_len(s);
}
```

The generated output is likewise nested bare C calls, with no vtable and no interface value. This
tier does not solve polymorphism; when multiple implementations are needed, go back to the full
recipe above.

**Common misreadings**

1. **"An impl method cannot be a receiver" ≠ "Ct does not support chaining".** Chaining goes through
   type-host static mappings; classic `impl` / inherent `impl` take the dispatch path, and a method
   result cannot be the next receiver — the second hop reports
   `method receiver must be a variable, an element, a call or a field chain`. Keep the two paths
   apart.
2. **"Hanging methods on `char *`" ≠ "adding state to a string".** A `char *` host has only
   factories, no fields; nor can you write `impl Trait for char *` (it reports
   `impl for undefined struct 'char'`). Methods come only from an imported `.m.ct` mapping unit;
   without the import they do not exist, and the call reports
   `no method 'get' for type 'char *'`.

**Boundaries**

The full boundary (including why segments 2 and 3 of 0.44.1 do not hold) is only in
[language-spec §4.10.1](language-spec.en.md#4101-chain-builder-paradigm-authoritative-definition-and-the-two-paths); here are only
the two easiest to trip over when writing a recipe:

- `map trait … for type …` may only be written in `.m.ct`; written in an ordinary `.ct` it reports
  `a type host is only allowed in a .m.ct unit`.
- The result of calling an opaque C shim function cannot start a chain directly (Ct does not have
  its return type); land it in a variable first, or wrap it in a Ct function with an explicit return
  type.

`send()` is currently a stub and sends no network traffic; to use real curl, replace only the
`http_*` implementations in `http.shim.h` — the Ct chain and `http.m.ct` stay unchanged. For the
item-by-item run evidence (exit codes and error wording) see
[history/reports/chain-builder-paradigm/probe.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/history/reports/chain-builder-paradigm/probe.md).

**Negative example (expected red)**

```c
/* char * 上没有 impl；方法也不会凭空出现 */
trait UrlOps { char *get(); }
impl UrlOps for char * { char *get() { return self; } }
```

```text
error: impl for undefined struct 'char'
```

```c
/* 没有 import 映射单元时，字符串上直接调方法 */
"https://example.com".get();
```

```text
error: no method 'get' for type 'char *'
```

## 9 The third source of binding-point conversion: `map binding`

**When to use it**: a type pair (`Node -> Num`) has a fixed conversion function, and you want to
call it like an explicit `as<T>()` while also writing it bare in declaration initialisation,
assignment and `return`; the conversion implementation belongs to an importable mapping unit, not
to an inherent method of the source type.

```ct
/* shapes.h.ct */
pub struct Node { int v; }
pub struct Num  { int n; }
pub struct Num node_to_num(struct Node x) {
    Num r = { x.v + 7 };
    return r;
}
```

```ct
/* ops.m.ct —— 映射单元，不产生产物 */
map binding struct Node -> struct Num {
    from(x) -> node_to_num(x);
}
```

```ct
/* prog.ct */
import shapes;
import ops;

struct Num twice(struct Node n)
{
    return n;                      /* return 处裸写即转换 */
}

int main(void)
{
    struct Node node = { 5 };
    struct Num a = node;           /* 声明初始化 */
    struct Num b;
    b = node;                      /* 赋值 */
    struct Num c = node.as<Num>(); /* 显式宽松档 */
    return a.n + b.n + c.n + twice(node).n == 4 * 12 ? 0 : 1;
}
```

- Lookup order: the source type's inherent `as` → an imported `map binding` → an imported
  `map trait` (D-021 §4); once one hits, the later ones do not take part.
- The recipe expands **at the use site** (`node_to_num((node))`), with no wrapper / vtable / runtime
  registry; if only `map binding` is written and never used, the generated C contains no such call.
- Without importing `ops` it is a "missing conversion" hard error, and the diagnostic suggests
  importing a mapping unit with a `map binding`; when two imported units provide the same pair it
  reports an ambiguity and lists both candidate file names.
- Only one hop: `A -> B` and `B -> C` will not convert `A` directly to `C`.
- `map binding` may only be written in `.m.ct`; the strict tier `to<T>()` is still provided only by
  an inherent `to` / `map trait` (the boundary of this slice).

**Negative example (expected red)**

```ct
import shapes;      /* 故意不 import ops */
int main(void)
{
    struct Node n = { 5 };
    struct Num a = n;
    return a.n;
}
```

```text
error: no conversion from 'struct Node' to 'struct Num'; add an inherent 'as' method
on 'struct Node', import a mapping trait that declares 'as', or import a mapping unit
with a 'map binding' for this pair
```
