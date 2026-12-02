<!-- SPDX-License-Identifier: MIT; see ../LICENSE.EXCEPTION -->

# examples — sample index

> English · [中文](README.md)

> Chinese is normative; this English mirror is informative. If the two disagree, the Chinese
> text wins.

Every directory is a small runnable program covering one class of `ct` capability; the only
exception is `49_socket` (a documentation-only sample: the std-side API has not landed and it
does not enter the compile/run gates). Grouped by capability: **impl / vtable**, **block-level
cleanup**, **type hosts**, **closures**, **loop semantics**, **array initializers and generics**,
**the new handle layer and new features (ref/out, slices, Box/new, ADT/match, pattern extensions,
generic ADTs, U16, constant-key folding, interface-value subscript)**, **near-phase
capabilities**, **networking (documentation-only)**, plus the **tour** and **C superset**
directory-level sample sets.

## Table of contents

- [impl / vtable](#impl--vtable)
- [Block-level cleanup](#block-level-cleanup)
- [Type hosts](#type-hosts)
- [Closures](#closures)
- [loop semantics](#loop-semantics)
- [Array initializers and generics](#array-initializers-and-generics)
- [New handle layer and new features](#new-handle-layer-and-new-features)
- [Near-phase capabilities (TEST-23)](#near-phase-capabilities-test-23)
- [Networking (documentation-only)](#networking-documentation-only)
- [Tour and C superset (directory-level)](#tour-and-c-superset-directory-level)
- [Gate ownership](#gate-ownership)

## impl / vtable

`impl` lands on a struct and methods dispatch through a vtable; the call site sees no pointer
or vtable.

| Directory | What it demonstrates | Prerequisites | Local gate ownership |
| --- | --- | --- | --- |
| `01_greeter` | Smallest usable form: one trait, one struct, one impl, two calls | none | `test/run.sh` + `check-ast.sh` + `check-warnings.sh` |
| `02_market` | Several objects calling each other; the same trait with different implementations on two structs; at the end `Reporter all[2]` dispatches an interface-value array uniformly through `broadcast()` | ct-ast (interface-value arrays) | `test/run.sh` + `check-ast.sh` + `check-warnings.sh` |
| `03_receivers` | The receiver can be an array element, a pointer-array element, or a pointer field chain | none | same as above |
| `04_rvalue` | rvalue receiver (a factory return value called directly), the receiver evaluated once; **the chain limit is one step, it is not fluent** | none | same as above |
| `05_body_dispatch` | Recursive dispatch through the vtable inside an `impl` method body (field chain / argument / local variable) | none | same as above |
| `06_iface_field` | Interface-value fields (automatic boxing) side by side with pointer fields to interface values (`Node *node` + `w.node->show()`) | none | same as above |
| `41_runtime_checks` | The safe path of `ct build --runtime-checks`: normal interface dispatch keeps its output; abort on an empty vtable is covered by `test/ast/219_runtime_guard` | ct-ast (`--runtime-checks`) | `check-ast.sh` |
| `07_dialect` | A DSL in comments expanded into pure Ct by a `ct-dialects/` plugin, with the compiler unaware | plugin (bundled in the directory) | same as above (`test/run.sh` dialect layer) |
| `08_map_binding` | `map trait ... for instance`: bind a global instance that cannot be changed and box it; the `src/type_bridge/` subpackage also demonstrates a pointer-alias host for `map ... for type` (`pub type FileHandle = struct ct_file *;` + consumer-side `f.read()`) | ct-ast (`map`); the subpackage needs multi-unit `ct build` | `test/run.sh` (instance single file) + `check-ast.sh` + `check-warnings.sh` (instance single file) + the src-layout build section of `check-warnings.sh` |
| `09_callback` | Container callback conventions: tier ① a handwritten `(fn, env)` pair; tier ② a `=>` closure literal in `callback_tier2.ct` | tier ① none; tier ② ct-ast | `test/run.sh` + `check-ast.sh` + `check-warnings.sh` |
| `73_trait_default` | Trait default methods: a default body calls an abstract method of the same trait; the body expands once per adopting struct, and an explicit impl method overrides the default slot | ct-ast | `check-ast.sh` (compile + run) + `check-warnings.sh` |
| `74_dispatch_modes` | One job written three ways side by side: a function-pointer member (per instance, swappable at run time, indirect call) / a trait-less inherent impl (static dispatch, no vtable or vptr in the product) / a trait impl (vptr + vtable) | ct-ast | `check-ast.sh` (compile + run) + `check-warnings.sh` |
| `wave1-demo` | Smallest built-in-core (`String`) example; formerly the Wave 1 external-package demo, now the external packages are gone | none | example (plain `ct build`) |

## Block-level cleanup

| Directory | What it demonstrates | Prerequisites | Local gate ownership |
| --- | --- | --- | --- |
| `42_defer` | Block-level `defer { … }`: last-in first-out, also runs on the `return` path; the return expression is evaluated before defer runs | ct-ast | `test/run.sh` |
| `43_errdefer` | Trailing `errdefer` / `defer` and `$`: only error exits run errdefer, ordinary returns run defer only | ct-ast | `test/run.sh` |
| `45_error_return_contract` | The `return err:` payload type contract and error exits | ct-ast | `test/run.sh` |
| `46_result_try` | Suffix `?`: take the value on success, return `Outer::err` on failure | ct-ast | `test/run.sh` |
| `60_defer_snapshot` | The `return` expression is copied before defer runs (defer rewriting a local does not affect the return value); nested-block defers run inner first | ct-ast | `check-ast.sh` (compile + run) + `check-warnings.sh` |
| `61_errdefer_vs_return` | Triggering looks only at the exit form: `return -1;` does not run errdefer, `return err: 7;` does; the same stack is LIFO, not segmented by kind | ct-ast | same as above |
| `62_try_cleanup` | On `?` failure both inner `defer` and `errdefer` run and the outer function still returns `err`; `a ? b : c` is still a ternary | ct-ast | same as above |

## Type hosts

`map trait ... for type <C spelling>` attaches methods directly to a C type: no wrapper, no
vtable, no allocation; every call site expands in place into an ordinary C call. The key is the
**spelling**: `int`, `unsigned` and `unsigned int` are three different keys.

The main file of `08_map_binding` uses `map ... for instance`, binding one instance that still
has to be boxed into a trait value; its `src/type_bridge/` subpackage uses `for type FileHandle`
instead, where `pub type FileHandle = struct ct_file *;` is a pure compile-time alias (no
typedef emitted) and the consumer writes `f.read()`. The two samples in the table below also use
`for type`; their call sites are ordinary C values, with no boxing.

| Directory | What it demonstrates | Prerequisites | Local gate ownership |
| --- | --- | --- | --- |
| `13_builder_chain` | Start from a string → `.builder()` factory → a three-hop host-method chain `"10".builder().add(1).add(2).value()`; user code names no struct and no free function | ct-ast + multi-unit `ct build` | `check-warnings.sh` (the section added for this file) |
| `14_scalar_host` | Methods on `int` / `char *` / `double` / `unsigned long`, including chained calls | ct-ast + multi-unit `ct build` | same as above |
| `38_ecosystem_reuse` | Ecosystem reuse (Phase 34 S10): the consumer side uses `pub` generics, `pub` struct methods and `Option` / `Result`; the entry is `src/main.ct`, multi-unit `ct build` only | ct-ast + multi-unit `ct build` | the src-layout build section of `check-ast.sh` |
| `47_chain_factory` | The target shape of the full path; what actually runs here is the **static host**: start from a URL string → `method("GET")` factory on `char *` → the request object's header/timeout chain → `send()` closes it; `send()` is a stub, connecting curl only swaps the shim. The host is a struct, not a trait object (the three breakpoints of the full path on 0.44.1 are in language-spec §4.10.1) | ct-ast + multi-unit `ct build` | the src-layout build section of `check-warnings.sh` |
| `48_string_steps` | Lightweight path: attach `split_once` / `len` directly on `char *`, methods return `char *` and the chain continues; no object, no interface value, no vtable | ct-ast + multi-unit `ct build` | same as above |

`08_map_binding/src`, `13`, `14` and `47` all carry `.m.ct` mapping units and `import`, so they
can only use `ct build` in multi-unit mode; the entry therefore lives at
`examples/<dir>/src/main.ct` (three levels) instead of `examples/<dir>/*.ct`, which is compiled
single-file. `wave1-demo` uses the same `src/` layout.

## Closures

A closure is a `(fn, env)` pair, `env` is the first parameter of the callback; containers must
not retain those two words.

| Directory | What it demonstrates | Prerequisites | Local gate ownership |
| --- | --- | --- | --- |
| `10_closure_pipeline` | Calling conventions for closure literals / declared bindings, together with `loop(n)` | ct-ast | `test/run.sh` + `check-ast.sh` + `check-warnings.sh` |
| `12_closure_in_loop` | Creating a closure inside a loop body: capture by value, keep only the variables of the creating round | ct-ast | same as above |
| `17_static_map_closure` | A closure literal as the argument of a `.m.ct` static mapped call (Phase 25): the array decays to `int *`, and the recipe passes `(fn, env)` unchanged to the synchronous C consumer | ct-ast + multi-unit `ct build` | the src-layout build section of `check-warnings.sh` |

Tier ② of `09_callback` (`callback_tier2.ct`) also belongs to this group: a `=>` closure literal
fills both `(fn, env)` slots, so the handwritten adapter of tier ① is no longer needed. It is a
separate file so that `callback.ct` keeps running on L0.

## loop semantics

The counting loops `loop(n)` / `loop(a..b)`, and statement-level iteration over arrays
`foreach (array) { … item … }`.

| Directory | What it demonstrates | Prerequisites | Local gate ownership |
| --- | --- | --- | --- |
| `11_loop_semantics` | `loop(n)` (0..n-1) and `loop(a..b)` (a..b-1): the bound is evaluated once, `i` is writable | ct-ast | `test/run.sh` + `check-ast.sh` + `check-warnings.sh` |
| `20_foreach_statement` | Statement-level `foreach (array) { … item … }` (Phase 27): implicit `item` bound by value, `break` / `continue` / block-level `return` pass straight through, closures in the block; contrast with the library-level `each` of 19 | ct-ast | `test/run.sh` + `check-ast.sh` + `check-warnings.sh` |

`foreach` and `each` are not the same mechanism: `foreach` walks only **arrays of known length**,
iteration belongs to the caller, and `break` / `continue` / `return` all work; `each` is a
container's own method (trait or generic free function), iteration belongs to the container, and
the callback can only fold values, not exit early. `20` writes both paths side by side in one
file for comparison.

## Array initializers and generics

| Directory | What it demonstrates | Prerequisites | Local gate ownership |
| --- | --- | --- | --- |
| `15_range_init` | Array range initializers `0..n(<expr>)` (Phase 24): file-scope `static const` tables and local tables, `$` is the index, the output is a brace list rather than a loop | ct-ast | `test/run.sh` + `check-ast.sh` + `check-warnings.sh` |
| `16_generic_min` | Generic functions (Phase 26): `T larger<T>(T, T)` instantiated with `int` / `double`, each instance a separate `static` C function | ct-ast | same as above |
| `18_generic_string_table` | A generic function instantiated explicitly with `char *`, iterating, searching and transforming a string table; closures participate only as `(fn, env)` arguments of free functions | ct-ast | same as above |
| `19_container_each_generic` | A container struct provides an `each` method (trait + `impl`), whose body calls the generic `walk<char *>`; the method path writes an explicit `(fn, env)`, the free-function path uses a capturing closure literal | ct-ast | same as above |
| `21_generic_bound` | Bounded generics (Phase 28): `sort<T: Compare>` / `largest<T: Compare>` call bounded methods inside the template body; the two unrelated structs `Num` and `Word` each get an instance, lowering to a bare `S_Compare_vtable.cmp` call | ct-ast | `test/run.sh` + `check-ast.sh` + `check-warnings.sh` |
| `22_foreach_map` | `foreach` container protocol (Phase 29): `Vec<int>` / `Vec<Point>` bind a read-only `i` and a by-value `item`, `Map<String, int>` yields `item.key` / `item.value` in insertion order | ct-ast | `test/run.sh` + `check-ast.sh` + `check-warnings.sh` |
| `23_generic_stack` | User generic struct (Phase 29): `struct Stack<T>` with bare `T` / `T *` / `T items[N]` fields, two layouts `Stack<int>` and `Stack<char *>`, `impl<T> Stack<T>` static dispatch | ct-ast | `test/run.sh` + `check-ast.sh` + `check-warnings.sh` |
| `65_generic_trait_instances` | Monomorphisation of generic traits: `Next<int>` and `Next<Str>` are two independent traits with their own vtables; `T: Next<int>` covers only the int instance | ct-ast | `check-ast.sh` (compile + run) + `check-warnings.sh` |
| `66_functor` | Functor signature sugar `(A,B) => R`: typedef / struct field / parameter / table positions, mutually type-identical with a bare function pointer; a closure literal is not a function pointer and is rejected | ct-ast | same as above |
| `24_vec_ops` | The full built-in `Vec` API (Phase 29): boundary semantics of `push` / `pop` / `get` / `set` / `len` / `clear`, reference counting and zero-count release of `retain` / `release` | ct-ast | `test/run.sh` + `check-ast.sh` + `check-warnings.sh` |
| `25_wordcount` | A real program (Phase 29): `Map<String, int>` word frequency, printing in insertion order first, then copying entries (borrowing `Str` views) into a report sorted by count | ct-ast | `test/run.sh` + `check-ast.sh` + `check-warnings.sh` |
| `26_range_vec` | Range-initializer construction of `Vec<T>` (Phase 29 P29): `Vec<int> sq = 4..8 { $ * $ }` lowers purely to a compound literal + `Vec<T>::from`, `foreach` binds `i` / `item`, and `Vec<Str>::from(arr, n)` is called directly | ct-ast | `test/run.sh` + `check-ast.sh` + `check-warnings.sh` |
| `27_map_keys` | The three `Map` key kinds (Phase 29 V29-1): `put` / `get` / `remove` / `len` for `Map<long, int>` / `Map<int, String>` / `Map<String, int>`, proving `long` keys do not use byte-string comparison and keys outside the allowlist are a compile-time hard error | ct-ast | `test/run.sh` + `check-ast.sh` + `check-warnings.sh` |
| `28_subscript_forms` | The allowed surface of container-subscript judgement (Phase 29 V29-4d): arrays, array/pointer fields, pointer chains peeled star by star `ppv[0][0]` / `pppv[0][0][0]` / `(*ppv)[0]`, plus functions and methods returning `int *` and functions returning `int **` | ct-ast | `test/run.sh` + `check-ast.sh` + `check-warnings.sh` |
| `29_into_block` | Receiver context block (Phase 30): statement and value forms for pointer / lvalue / rvalue receivers, in-block `.name` and `$`, the post-block suffix chain `->field`, and identifier compatibility of `int into = 1;` | ct-ast | `test/run.sh` + `check-ast.sh` + `check-warnings.sh` |
| `32_container_subscript` | Subscript sugar (Phase 31): read/write separation for `v[i]` / `m[k]`, chained `g[i][j]`, out-of-range returning an empty handle | ct-ast | `test/run.sh` + `check-ast.sh` + `check-warnings.sh` |
| `33_vec_brace_init` | `Vec` brace initializers (Phase 31): owning elements, a non-empty header for empty `{}`, equivalence with `from` | ct-ast | `test/run.sh` + `check-ast.sh` + `check-warnings.sh` |
| `34_map_literal` | `Map` literals (Phase 31): insertion order, in-place overwrite of duplicate keys, compile-time `duplicate key` for duplicate keys | ct-ast | `test/run.sh` + `check-ast.sh` + `check-warnings.sh` |
| `30_iface_container` | Interface values into containers (Phase 31 O1): `Vec<Show>` / `Map<String, Show>` store two-word interface values directly; boxing happens at `push` / `put`, the container neither retains nor releases the pointed-to object, and reading back yields a borrow view | ct-ast | `check-ast.sh` (compile + run) + `check-warnings.sh` |
| `35_type_safety` | Every shape judged by `ct check --types` (Phase 32): declaration / assignment / `into` field / value return / void return / `Vec`·`Map` arguments; valid programs still build and run | ct-ast | `check-ast.sh` (compile + run) + `check-warnings.sh` |
| `36_bounded_struct` | Bounded generic structs (Phase 33): `struct Box<T: Show>`, `impl<T> Box<T>` inherits the bound and dispatches statically without a vptr; `Box<Circle>` can be a `Vec` element | ct-ast | `check-ast.sh` (compile + run) + `check-warnings.sh` |
| `37_nested_pattern` | Nested impl patterns (Phase 33): `impl<T> Box<Box<T>>` / `impl<T> Pair<int, Box<T>>` match recursively by structure and bind from inside out, with no vtable | ct-ast | `check-ast.sh` (compile + run) + `check-warnings.sh` |
| `39_generic_trait` | Generic-trait monomorphisation (Phase 35): `Iter<T>` generates the two traits and vtables `Iter<int>` / `Iter<Str>` per argument; `T: Iter<int>` covers only the int instance | ct-ast | `check-ast.sh` (compile + run) + `check-warnings.sh` |

## New handle layer and new features

The four minimal handle samples cover PH-78 / PH-79 / PH-81 / PH-84; `67`–`72` cover v1-PH-2's
S4 pattern extensions, S5 or/guards, S6 generic ADTs, U16 strings, constant-key folding and
interface-value subscript; each has a single `prog.ct` and depends on no shim. The first line
`//@ct-requires: ct-ast` sends `test/run.sh` down the ct-ast path, and the corpus layer of
`check-ast.sh` also compiles and runs them, comparing byte-for-byte with `prog.expected.out`.

| Directory | What it demonstrates | Prerequisites | Local gate ownership |
| --- | --- | --- | --- |
| `50_ref_out` | `ref` read/write borrows and `out` write-out parameters; call sites write no `&` / `*`, the signature emits as an ordinary C pointer | ct-ast | `test/run.sh` + `check-ast.sh` (compile) + the new-handle build section of `check-warnings.sh` |
| `51_slice` | `T[]` slices, automatic length on arrays, sub-slices `s[1..3]` (half-open) and `xs.len` | ct-ast | same as above |
| `52_box_new` | `Box<T>` / `new T { … }`, `at()` lending `T *`, `release()` freeing; SH-116 fixed the Box built-in unit in build mode, so `ct build` works | ct-ast | same as above (compile + build) |
| `53_match_adt` | Minimal ADT + exhaustive `match`; the `String` payload binds the literal `"hi"` directly at the constructor argument and `release()` is explicit in the binding | ct-ast | same as above |
| `58_optional_chain` | `?.` through nullable pointers: the receiver is evaluated once (`__ct_optN` temporary), an empty receiver reads as `0`; there is no `T?` / `Maybe<T>` result type | ct-ast | `check-ast.sh` (compile + run) + `check-warnings.sh` |
| `59_custom_subscript` | `x[k]` → `get(k)`, `x[k] = v` → `set(k, v)`; from S2 matching is by **name + parameter type**: `get(int)` and `get(Str)` coexist on one struct, `s[0]` / `s[name]` each pick their version (`char *` key forms in `test/ast/index_overload_both`) | ct-ast | `check-ast.sh` (compile + run) + `check-warnings.sh` |
| `63_ref_out_places` | `ref` / `out` write back to the caller: `ref` must already be initialized, a trivial `out` may be uninitialized; the argument must be an assignable place | ct-ast | same as above |
| `64_match_expr` | Expression `match` + `yield`: block arms yield no implicit value, the subject is evaluated once, `_` is last and unique | ct-ast | same as above |
| `67_adt_patterns` | S4 patterns: integer/character literals, nested patterns in enum payloads (`Shape.At(Point { x: 0, y })`), explicit subpatterns / shorthand bindings / `..` in struct patterns | ct-ast | `check-ast.sh` (compile + run) + `check-warnings.sh` |
| `68_adt_guards` | S5 patterns: or-patterns (`Circle(r) \| Square(r)`, `0 \| 1`) and guards (`pattern if expr`); guards do not count toward exhaustiveness | ct-ast | same as above |
| `69_generic_adt` | S6 generic ADTs: instantiation of `enum Opt<T>` / `enum Res<T,E>`, explicit and inferred construction, `match` patterns, nested instances `Opt<Opt<int>>` | ct-ast | same as above |
| `70_const_key_fold` | Constant-key folding (D-031): `p["x"]` and `p["y"]` fold to field access at compile time, so the generated C has no `get` call/temporary; an unknown field coexisting with a same-named `get` is a hard error | ct-ast | `check-ast.sh` (compile + run) + `check-warnings.sh` |
| `71_iface_subscript` | Interface-value subscript (I2 / D-034): after trait methods `get`/`set` take the `index` modifier, interface values `s[k]` / `s[k] = v` reuse the existing get/set slots, adding zero vtable slots; int keys, zero pointers | ct-ast | same as above |
| `72_u16_strings` | `String` / `Str` ↔ `U16String` / `U16Str`: `from_utf8`, `as_str`, `len` and the ownership boundary of release | ct-ast | same as above |
| `40_str_ownership` | `String` / `Str` ownership (Phase 80): `retain` / `release` share the buffer, `own String *` goes through Drop, `Option<String>` / `Vec<String>` propagate lifetimes; `as_str()` takes a borrow view | ct-ast | `check-ast.sh` (compile + run) + `check-warnings.sh` |
| `44_atomic_counter` | Atomic concurrency (Phase 42): counting loops with `atomic int` + `ct_atomic_store` / `ct_atomic_cas` / `ct_atomic_load` | ct-ast | `check-ast.sh` (compile + run) + `check-warnings.sh` |

## Near-phase capabilities (TEST-23)

Each of the four capability gaps listed by the v0.77 review has a minimal sample; they are
driven by the near-phase layer of `test/run.sh` and do not relax any default build path.

| Directory | What it demonstrates | Prerequisites | Local gate ownership |
| --- | --- | --- | --- |
| `54_freestanding_alloc` | `--freestanding` pulls in no libc / heap, `--alloc` maps `malloc`/`free` to target symbols; the output compiles with `-ffreestanding -nostdlib -c` and its only undefined symbols are the mapped names | ct-ast | the near-phase layer of `test/run.sh` |
| `55_c_boundary_shim` | `.m.ct` static mapping + `.shim.h` / `.shim.c`: call sites expand into ordinary C calls, and globals such as `errno` are carried by the shim | ct-ast + build mode | `test/run.sh` near-phase + the src-layout section of `check-warnings.sh` |
| `56_emit_model` | The `ct.model` schema v1 of `--emit-model`: a read-only projection of structs / functions / line numbers | ct-ast | the near-phase layer of `test/run.sh` |
| `57_check_types` | The opt-in type checking of `ct-ast check --types`; the default build path is unchanged | ct-ast | the near-phase layer of `test/run.sh` |

## Networking (documentation-only)

| Directory | What it demonstrates | Prerequisites | Local gate ownership |
| --- | --- | --- | --- |
| `49_socket` | The chained-call shape of sockets: `Socket` is a pure alias of `FileDesc`, the chain starts at `(SOCK_STREAM).make_socket(AF_INET)`, `bind` / `listen` / `connect` return the receiver, `accept` yields an `own` handle, `recv` / `send` return byte counts; includes the contradiction between connection failure and chaining | the std-side `FileDesc` / `Socket` landing (not present in the repository today) | **not gated**: only `README.md`, the code is a shape sketch |

## Tour and C superset (directory-level)

These two are **sample collections**, not single programs: the entry is `run.sh` in each
directory, and they are not gated file-by-file as `examples/*/*.ct`.

| Directory | What it demonstrates | Prerequisites | Local gate ownership |
| --- | --- | --- | --- |
| `c-superset` | C superset sample collection: source files written as ordinary C, verifying exact / near-exact emission; each feature has at least two angles, and counter-cases compare exit codes and stderr | ct-ast | **not in `check-all.sh`**: `examples/c-superset/run.sh` runs itself |
| `tour` | A tour of language features (18 clusters, 35 samples: trait / generics / memory / diagnostics / CLI / construction semantics); driven by `cases.tsv`, some clusters are ct-ast only | ct-ast (a few clusters can be recompiled on L0) | **not wired into `check-all.sh`**: `examples/tour/run.sh` runs itself |

## Gate ownership

- `test/run.sh`: the end-to-end layer, covering `examples/*/*.ct` in compile mode. Files with
  `//@ct-requires: ct-ast` (the interface-value array of `02_market`, the `=>` of
  `09_callback/callback_tier2.ct`, the `map` of `08_map_binding/map_binding.ct`, the `loop` of
  `json`, and `10`/`11`/`12`/`15`/`16`/`18`/`19`/`20`) are no longer skipped: on first sight it
  builds the L0 → L1 → L2 → ct-ast chain in a temporary directory, then compiles with ct-ast,
  builds with `cc`, runs and compares `expected.out`. This path carries its own red proof —
  replacing a real sample's golden with content the program cannot print must be rejected by
  the diff stage, otherwise that gate item counts as failed.
- `check-ast.sh`: the corpus layer compiles `examples/*/*.ct` one by one in compile mode and
  compares output when there is an `expected.out`; the three-level `src/` entries are outside
  its glob (the corpus layer of `check-ast.sh` stays in compile mode).
- `check-warnings.sh`: the zero-warning gate for the same corpus; there is also a build-mode
  section for `examples/*/src/main.ct`, covering `08_map_binding/src`, `13_builder_chain` and
  `14_scalar_host` (the directory must contain `.m.ct`); the **new-handle build section**
  further covers `50`–`53` and `docs/snippets/README/*.ct`: `ct build`, run, and compare
  byte-for-byte with `prog.expected.out` / `*.expected.out`. Passing `test/run.sh` /
  `check-ast.sh` in compile mode does not mean build passes; this path of `52` was fixed by
  SH-116.
- The near-phase layer of `test/run.sh`: `54`–`57` each keep their generation / build /
  assertion commands; `54` runs `--freestanding --alloc`, `55` runs `.m.ct` + shim, `56` reads
  the `--emit-model` JSON, `57` runs `check --types`.
- `wave1-demo` uses only the built-in core layer (`String`); it needs no external package or
  index and builds with a plain `ct build`.
