# Closure and container callback conventions (Phase 21 S0)

> English · [中文](closure-conventions.md)

> Chinese is normative. This English mirror is informative only; where the two differ,
> the Chinese text wins.
>
> **Status: S0 conventions** (2026-11-08, the first slice of Phase 21). This document writes
> conventions only and does not change the compiler; tier ② closures (`=>`) become available only
> after S3, and what you can write today is **tier ①** (`struct` + `trait` + an adapter function).
> Applies to: `ct -v` (the ct-ast mainline).
>
> Related: [phases/v0-PH-21/card.md（中文）](phases/v0-PH-21/card.md) (decisions D21-1–D21-17 and
> slices S0–S7), [language-spec.md（中文）](language-spec.md),
> [memory-guide](memory-guide.en.md), and the runnable example
> [../examples/09_callback/callback.ct](../examples/09_callback/callback.ct).

---

## 0. One-page conclusions

| # | Convention | Content |
| --- | --- | --- |
| 1 | There is only one callback shape | The two words `(fn, env)`, where `env` is the callback's **first** parameter; no packed struct |
| 2 | Containers do not hold callbacks | A container uses `(fn, env)` only inside the current call and **must not** store either of the two words |
| 3 | A closure is a binding, not a value | A closure variable cannot be copied, reassigned, used as a field / element / return value, or held by a container |
| 4 | C callbacks with no env slot | Signatures such as `qsort` accept neither tier ② nor tier ①; do not use them as a benefit example |
| 5 | Report escapes at the source position when possible | The only case that cannot be blocked is "`env` handed to someone else as `void *` and stored" (E8), see §6 |

## 1. Container callback signature

A function through which a container / algorithm accepts a callback **may only** use the shape
below:

```c
int ring_each(struct IntRing *r, int (*fn)(void *env, int x), void *env);
```

- `env` is always the callback's first parameter; `fn` and `env` are **adjacent** in the parameter
  list, with `fn` first.
- `env` is supplied by the caller and its lifetime is guaranteed by the caller; the container only
  passes it through to `fn` unchanged.
- The element type is concrete: without generics `VecInt` / `VecStr` each need their own container
  function; what a closure saves is the adapter at the **call site**, not the container function
  itself.
- A closure used as an argument is **one source-level argument** that expands into two C arguments
  at the `(fn, env)` parameter pair, and the arity check counts two. The recognition rule is narrow
  and decidable: when the callee's parameter list contains an adjacent
  `ret (*P)(void *self, …)` + `void *E`, the closure argument must land at the start of that pair.
- **A container must not keep `env`**: a stack environment does not outlive the container; a
  callback that must be held long-term uses tier ①, and the caller manages its lifetime.
- **C callbacks with no env slot** (the `qsort` comparator `int (*)(const void *, const void *)`)
  can take neither tier; that is decided by the signature, not a gap in closure capability.

## 2. Write tier ① today

Tier ① is an explicit `struct` + `trait`: the object itself is the `env`, and the adapter function
is the `fn`.

```c
trait IntOp {
    int apply(int x);
}

struct Adder {
    int n;
} use IntOp;

impl IntOp for Adder {
    int apply(int x) {
        return x + self->n;
    }
}

/* 适配函数：形状与生成的 impl 包装一致，env 就是对象本身 */
static int adder_call(void *env, int x) {
    struct Adder *a;
    a = (struct Adder *)env;
    return a->apply(x);
}

struct Adder a = { .n = 10 };
ring_each(&r, adder_call, &a);
```

The impl wrapper `<Struct>_<Trait>_<method>(void *self, …)` is itself a ready-made `fn`, but it is
emitted `static` and **cannot be referenced by name from source**, so when crossing a unit or
passing its address the author writes the two-line adapter above. For a complete runnable example
see [../examples/09_callback/callback.ct](../examples/09_callback/callback.ct).

## 3. The shape of tier ② once it lands (after S3)

```c
int n = 3;
int (*add)(int x) = (int x) => x + n;   /* 左侧函数指针给出返回类型，不推断 */
ring_each(&r, add);
```

- The surface type reuses the function-pointer declaration; no `auto` is introduced and no type
  inference is done (D21-1).
- Captures are **by value**, evaluated at the creation point, and captured names are read-only;
  writing a captured name or taking its address is an error, and writing back goes through an
  explicit pointer dereference (D21-2).
- A closure variable is **a binding, not a value**: it is created only at the declaration; it can
  be called, and it can be passed as a whole pair into an `(fn, env)` parameter (R03), but copy /
  reassignment / field / element / return value are all errors (D21-13 / D21-16).
- The environment lives on the stack, and the closure value itself cannot be held by a container
  (see item 3 of §0).
- Since S5 a literal used directly as an argument (`ring_each(&r, (int x) => x + 1)`) is compared
  parameter by parameter against the host `(fn, env)` pair, and the return type comes from the host
  `fn` (D21-14); it can also be assigned to an already declared closure variable first. A declared
  binding can likewise be passed as a whole pair (`ring_each(&r, add)`, R03): it fills in its own
  trampoline and environment address, the parameter list is matched against the host's tail, and
  the return type follows the declaration and is not rewritten by the host.
- The block-body form `(int x) => { … }` and nested closures have been available since S5; inner
  captures are copied by value out of the outer env field, producing no pointer chains between
  envs.

## 4. Generated artefacts and naming (the shape frozen by S3)

The following shape was frozen when tier ② landed (S3):

```c
struct __ct_cl_env_1 { int n; };
static int __ct_cl_tramp_1(void *self, int x) {
    struct __ct_cl_env_1 *e = self;
    return x + e->n;
}
int apply(int base) {
    int n = 3;
    struct __ct_cl_env_1 __ct_cl_env_v_1 = { n };
    return __ct_cl_tramp_1(&__ct_cl_env_v_1, 5);
}
```

- The three names share one `N`: `__ct_cl_env_<N>` (the struct tag), `__ct_cl_tramp_<N>` (the
  trampoline) and `__ct_cl_env_v_<N>` (the stack instance). `N` is a **unit-level monotonic
  counter** that is never reused once allocated; it carries no function name and no namespace
  prefix (D21-3 / D21-8).
- The env struct and the trampoline are always emitted at **file scope of this unit's `.c`**; the
  trampoline is `static` and never enters a `.h`; it is legal for the two units of `ct build` to
  each have their own `__ct_cl_tramp_1`.
- The emission point is "pre-scan by owner function, emit in place before the function body"
  (D21-15); **a unit with zero closures produces byte-identical output**.
- `__ct_` is a compiler-reserved prefix; a user declaration of an identifier starting with `__ct_`
  is an error.
- The env struct is not registered in the symbol table; each closure occupies 1 source-level
  variable + 1 closure-table entry.

## 5. ABI freeze and diagnostics

The ABI is **frozen at S3**: the order of `(fn, env)`, the naming rules and the call-site expansion
rules are not changed afterwards; the frozen clauses do not include the shape "a closure literal
used directly as an argument" (that is S5, D21-14).

Diagnostics are **stable English text** (no error codes), and every error is followed by a separate
`note:` line giving a copyable tier ① spelling (the `note:` channel landed in S4; this document
pins the contract first):

```text
t.ct:4:9: error: a closure cannot escape through 'return'
t.ct:4:9: note: tier 1: trait Op { int call(int x); } ...
```

`note:` uses a separate channel: it does not increase the error count, does not occupy
`MAX_ERRORS`, and does not enter `warnings` in `--diagnostics=json`; neither the exit code of
`ct check` nor the `N` of `ctc: N error(s) generated` changes. The wording list (lower-case, no
full stop, single-quoted identifiers) is governed by §4.6 of
[phases/v0-PH-21/card.md（中文）](phases/v0-PH-21/card.md).

## 6. Known unprotected surfaces (must be stated honestly)

- **E8 (not checked)**: `env` is handed to an opaque C function as a `void *`, or to **another Ct
  function** (including the planned std `each(v, fn, env)`) and then stored by the other side into
  a global / field / container; the compiler **cannot see it** and does not report an error. The
  receiver only sees an ordinary `void *` parameter. Only API conventions (a container does not
  hold `env`) and documentation constraints help. When the compiler cannot recognise the callee's
  `(fn, env)` parameter pair, it prints the following through the note channel after the error,
  stating the remaining risk explicitly:
  `note: the compiler cannot see whether the callee keeps the environment; the environment dies with this frame`.
  A declared binding and an inline literal are equally exposed to E8: the env is still a stack
  object, and handing it to a receiver that stores it dangles just the same (R03 only allows
  passing it as a whole pair; it does not change its lifetime).
- **E9 (not checked)**: a `goto` that jumps over a closure declaration silently disables it, the
  same as the current state of `own` / `borrow`.
- **Forbidden by design** (not a bug): a closure type appearing in `.h.ct`, as a return value, as a
  field or array element, declaring a closure variable in another unit, as the initializer of a
  global (including a `pub` global), capturing an array by value (a C array has no value semantics;
  a single assignment inside the env cannot copy it over).
- **Crossing units is allowed**: pass the **address** of a trampoline / impl wrapper as an argument
  to a function in another unit and let that side call it at run time; `static` only blocks
  "referencing by symbol name".

## 7. Which tier to use when

| Scenario | Choice |
| --- | --- |
| The callback is used only inside this call (loop in place, pass it right there) | Tier ② (after S3); today use tier ① |
| The callback must be held long-term by a container / global / field | Tier ① (the object manages its own lifetime) |
| A captured variable must be written back | Capture a pointer and dereference it explicitly inside the closure (D21-2); or use tier ① |
| The same callback must be referenced by symbol across units | Tier ① plus your own `pub` wrapper |
| The C callback signature has no `void *` slot (`qsort` etc.) | Neither works; change the signature or use global state |
