![Ct logo](docs/assets/ct-logo.png)
# Ct — the C with Traits compiler

> **v1.9.0** · English · [中文](README.md)

> Informative English mirror of [README.md](README.md). **Chinese is normative**: where the two
> disagree, the Chinese text wins, and AI agents should read the Chinese original.

> **A modern way to write C.**

Ct lets you write `.ct` sources using traits and impls, generics, ADTs and `match`, `String` and
`Str`, and `Result` and `?`, then compiles them into readable, ordinary C. The compiler generates
the boilerplate — vtables, retain/release, error propagation — and the result is something a human
can read, hand straight to the system `cc`, and link against existing C libraries. The C ABI and
type layout are preserved: a Ct struct can be passed directly to a C function, and a C library can
be called directly from `.ct`. That means you can adopt Ct one file at a time instead of rewriting
a whole project. Ct is not a C superset: the C core passes straight through, but the full C
language is not promised; the boundary is in §8.

## Table of contents

- [1. What Ct is](#1-what-ct-is)
- [2. Quick start](#2-quick-start)
- [3. What you get](#3-what-you-get)
- [4. Showcase](#4-showcase)
- [5. Documentation map](#5-documentation-map)
- [6. Ecosystem and tooling](#6-ecosystem-and-tooling)
- [7. C interoperability (advanced)](#7-c-interoperability-advanced)
- [8. Compatibility and status](#8-compatibility-and-status)
- [9. Build, test and contribute](#9-build-test-and-contribute)
- [10. License](#10-license)

## 1. What Ct is

**Ct** is a **source-to-source compiler**: it translates `.ct` sources that use trait syntax into
ordinary C. The compiler generates vtables, `_self` casts and cleanup boilerplate, with a stable
naming contract for the output. ADT/`match` is covered in §4.73; ADTs in §18 of the tutorial, and
the internal `kind` discriminant rewrite in §6. See [tutorial](docs/tutorial.en.md) §18; the
implementation-level `kind` rewrite is in [language-spec](docs/language-spec.en.md) §4.74.

| Need | How you write it in C, and what it costs | The Ct counterpart |
| --- | --- | --- |
| Interfaces / polymorphism | `struct Vtbl` + function pointers + `void *self` + casts; every new implementation touches the vtable and the wrappers | `trait` / `impl` / `use`, with the vtable generated |
| Strings / arrays | NUL + `strlen` / `strdup` / `free`; `T *a, int n` passed as a pair; slice pointers computed by hand, with length and lifetime left to convention | `String` / `Str` / `T[]`, `.len` and borrowed views |
| Ownership / cleanup | `malloc/free` ordering and `goto cleanup`; a repeated `release` at every error exit | `own` / `Drop` / `defer` / `errdefer`, with cleanup edges generated |
| Errors / ADTs | return codes + out-params + `goto`; `tag + union + switch + default`, with no exhaustiveness check | `Result` / `?`; ADTs + exhaustive `match` |
| Generics / containers | macros, `void*`, a rewrite per type; `realloc`, capacity and element release maintained by hand | monomorphised generics; `Vec` / `Map` / `Option` / `Result` |

C's minimalism, predictability and stable ABI are strengths. The trouble is that as a project grows,
that hand-written boilerplate stops being a one-off investment and becomes a permanent maintenance
burden. Ct does not set out to add a hidden mechanism on top of C: the output is still ordinary C;
Ct simply moves the boilerplate for everyday abstraction, strings, ownership and error paths into
the language.

- **Zero runtime**: no extra runtime library, no VM, GC or hidden dispatch layer; the artefact is
  self-contained — the helpers that `String` and the containers need are generated into the same
  `.c`. Trait object polymorphism dispatches through a vtable, generics are monomorphised per type,
  and bound calls land directly on the concrete implementation.
- **Incremental**: `ct compile` only translates; `ct build` runs the static type checker by
  default. `ct check` performs syntax and semantic checks only by default; `--types` adds type
  checking, and every finding is treated as an error. `ct build` and `ct compile` share
  `--check-level=error|warn|off`: `warn` reports only `warning:`, while `off` disables this class of
  checks (syntax and semantic errors are still reported). The switch has no effect on `ct check`.

## 2. Quick start

Install (built from source; requires a C compiler, `tar`, and `curl` or `wget`. On macOS `cc` comes
from the Xcode Command Line Tools; on Linux x64 you can also use the release artefact, see §6):

```sh
curl -fsSL https://raw.githubusercontent.com/samxxu/ct-lang/v1.9.0/install.sh | sh
# pin a release tag, never the floating main; the script verifies SHA256SUMS and its signature
export PATH="$HOME/.local/bin:$PATH"   # if install.sh reports that it is not on PATH
ct -v
# ct v1.9.0
```

By default this installs `ct` to `~/.local/bin` and the built-in layer to
`~/.local/share/ct/lib/core`. The command above installs the latest `main`; to pin a version, use
`sh -s -- --version <tag>`. The source tree (including `examples/` and `tutorial`) is kept at
`~/.local/share/ct/src/<ref>/` with a `.ct-install-manifest` (ref / verified tarball sha256 / UTC
install date); `--no-src` or `CT_NO_SRC=1` skips it and `CT_SRC_DIR` redirects the target root.

The first program, `hello.ct`:

```ct
// shape: Hello World; the full sample (trait + String + factory) is in §4
int main(void)
{
    "Hello, Ct!".println();
    return 0;
}
```

`ct build hello.ct -o /tmp/hello && /tmp/hello` prints `Hello, Ct!`. Next, read
[tutorial](docs/tutorial.en.md) (a chapter-by-chapter tutorial whose commands can be pasted
directly) and [examples/README](examples/README.en.md) (every runnable sample).

## 3. What you get

The table is an index of capabilities; terms and deeper treatment are in
[glossary（中文）](docs/glossary.md) and [tutorial](docs/tutorial.en.md).

| Capability | What it includes |
| --- | --- |
| [Two ways to write it](docs/tutorial.en.md#core-paradigm-start-from-a-string--hide-construction-in-a-factory--object-method-chain) | The lightweight path attaches methods to base types; the full path is string → factory → trait object → method chain |
| [traits, generics and containers](docs/tutorial.en.md#1-the-first-program-one-trait-one-struct-one-implementation) | `trait` / `impl` / `use`, default methods, interface values; generic functions with `T: Trait` bounds, generic structs and traits, monomorphisation; `Vec` / `Map` / `Option` / `Result` |
| [Memory and parameters](docs/tutorial.en.md#8-memory-drop-delete-own-leak-warnings) | `Drop` / `delete`, `own`, `defer` / `errdefer`, `borrow` + `Handback`, leak warnings; `ref` / `out` and `T[]` slices |
| [Strings](docs/tutorial.en.md#11-minimal-sample-interface-value-and-string) | `String` owns (refcounted; literals are immortal), `Str` is a borrowed, zero-copy view; `core::CharStr` is the host mapping for `char *` (`\0`-terminated, no import). `Str` / `String` use a `{ptr,len}` contract and preserve embedded `\0` by `len`; `print()` / `println()` are the data channel (`Str` / `String` keep NUL, `char *` truncates at the first `\0`), while `printf(...)` is the explicit format channel |
| [ADTs and single-object handles](docs/tutorial.en.md#18-minimal-adt-and-match-phase-84-available-since-v0840) | An `enum` whose members carry payloads is a sum type, with exhaustive `match` and the S4–S6 patterns; `Box<T>` + `new T { … }`, with automatic `b.f` dereference |
| [Modules, mappings and pass-through](docs/tutorial.en.md#7-modularity-namespace-import-pub-multiple-files) | `namespace` / `import` / `pub` / multi-file `ct build`; `map trait … for instance`, `.m.ct`, shims, `#ct-raw` |
| [Libraries, atomics and error exits](docs/tutorial.en.md#1015-atomic-concurrency-atomic-t-and-ct_atomic_-phase-41) | C ABI static libraries (`--lib`), `atomic T` + `ct_atomic_*`, method-level `pub`, `return err:` / `expr?` |

<!-- cap:paths -->
<!-- cap:traits -->
<!-- cap:generic-fn -->
<!-- cap:generic-struct -->
<!-- cap:generic-trait -->
<!-- cap:containers -->
<!-- cap:option-result -->
<!-- cap:memory -->
<!-- cap:params-slices -->
<!-- cap:strings -->
<!-- cap:adt -->
<!-- cap:box -->
<!-- cap:modules -->
<!-- cap:mapping -->
<!-- cap:passthrough -->
<!-- cap:abi -->
<!-- cap:atomics -->
<!-- cap:method-pub -->
<!-- cap:return-err -->
<!-- cap:try -->

Every v1.2 addition has a complete sample in [examples/README](examples/README.en.md): constant-key
folding [70_const_key_fold](examples/70_const_key_fold), interface-value subscript
[71_iface_subscript](examples/71_iface_subscript), pattern extensions (literals / guards / generic
ADTs) [67_adt_patterns](examples/67_adt_patterns)–[69_generic_adt](examples/69_generic_adt), functor
signature sugar [66_functor](examples/66_functor), UTF-16 [72_u16_strings](examples/72_u16_strings),
and `print` / `println` [48_string_steps](examples/48_string_steps).

**String conventions (best practice, SH-225 / SH-227).** `Str` is the borrowed view (prefer
it for interfaces and parameters), `String` owns storage, `CharStr` is the C interop exit;
`as_` names a borrowed view, `to_` a new copy, and the C exit is `to_char_str(buf, cap)`.
At argument position `String`/`CharStr` -> `Str` inserts a view conversion; the owning
direction is always explicit. The Ct source face keeps no bare `char *`: C API call sites
pass `CharStr` directly (same representation); the one legal spelling is the
`map trait CharStr for type char *` binding declaration in `lib/core/CharStr.m.ct`; see
[language spec §4.78](docs/language-spec.en.md#478-string-exits-print--println-data-channel-printf-format-channel-v13).

## 4. Showcase

§4.1–§4.3 are single-file programs that `ct build` directly and that have expected output; §4.4 is
a multi-unit project that also builds directly. C interoperability is in §7.

### 4.1 Owning strings, and trait + String + factory

`String` is a refcounted owning string. A literal binds to an **immortal static block** (`release`
is a no-op); heap copies produced by `.format()` / `.concat()` are **released automatically by the
compiler when they leave scope or the expression ends** (owning locals at scope exit, temporaries
at the end of the whole expression, with `return` and error paths covered too). No hand-written
`release`, no `goto cleanup`:

```ct
// shape: template + heap owning String auto-released; Str binds the literal with zero copy
int main(void)
{
    Str who = "Ct";
    String msg = "Hello, {who}!".format();   // heap copy; auto-released at scope exit
    msg.println();
    return 0;
}
```

`ct build hello.ct -o /tmp/hello && /tmp/hello` prints `Hello, Ct!` as well. `defer { … }` is for
resources that have no Drop glue (fds, `FILE *`) or that need explicit ordering; the `String`
refcount and the `Str` borrow boundary are in [language-spec](docs/language-spec.en.md) §4.70.

A `trait` declares a capability, a `struct` adopts it with `use`, and a factory keeps field order
inside the implementation, so call sites show only business logic.

```ct
// source: docs/snippets/README/0.1_greeter.ct
trait Greeter { void greet(Str other); }
struct Person { String name; } use Greeter;

impl Greeter for Person {
    void greet(Str other) { "Hello, {other}! I am {self.name}".format().println(); }
}

static Person person(String name) { return (Person){ .name = name }; }

int main(void)
{
    Person p = person("Tom");
    String jerry = "Jerry";
    p.greet(jerry);   // Str parameter: a String converts to a zero-copy borrow view
    return 0;
}
```

`ct build docs/snippets/README/0.1_greeter.ct -o /tmp/greeter && /tmp/greeter` → `Hello, Jerry! I am Tom`.
Both strings come from literals (immortal), so nothing needs releasing. Full sample:
[examples/01_greeter](examples/01_greeter).

### 4.2 ADTs + exhaustive `match`

An `enum` member with a payload makes a sum type, and `match` must cover every variant. To the left
of `=>` is a **pattern**, to the right a handler block: `Msg.Text(body)` binds the payload to the
local `body` (pattern-binding syntax, not a closure). An owning payload enters the binding as a
retained copy; the author releases the copy explicitly and the original is untouched. In the sample,
`"hi"` binds directly at that owning-payload position as an immortal `String` (the binding site is
an ADT constructor argument and follows the same rule as declaration initialisers), so no
`.to_string()` is needed. Full sample: [examples/53_match_adt](examples/53_match_adt).

```ct
// source: examples/53_match_adt/prog.ct
enum Msg { Text(String body), Empty(), }

int main(void)
{
    Msg m = Msg.Text("hi");
    match (m) {
        Msg.Text(body) => { body.puts(); body.release(); }
        Msg.Empty() => { printf("empty\n"); }
    }
    return 0;
}
```

`ct build examples/53_match_adt/prog.ct -o /tmp/adt && /tmp/adt` → `hi`.

### 4.3 Generics and bounds

Templates are monomorphised per type, and call sites spell the type argument explicitly; `T: Score`
accepts only types that implement the trait. Each instance is a separate `static` C function, with
no boxing and no vtable.

```ct
// source: docs/snippets/README/0.7_generics.ct
T max_of<T>(T a, T b) { return a > b ? a : b; }

trait Score { int score(void); }
struct Run { int n; } use Score;
impl Score for Run { int score(void) { return self.n * 10; } }

int best<T: Score>(T a, T b) { return a.score() > b.score() ? a.score() : b.score(); }

int main(void)
{
    Run a = { 3 };
    Run b = { 5 };
    printf("max=%d best=%d\n", max_of<int>(3, 7), best<Run>(a, b));
    return 0;
}
```

`ct build docs/snippets/README/0.7_generics.ct -o /tmp/gen && /tmp/gen` → `max=7 best=50`.
More samples: [21_generic_bound](examples/21_generic_bound),
[16_generic_min](examples/16_generic_min).

### 4.4 Chained calls: one HTTP request

[examples/47_chain_factory](examples/47_chain_factory) writes a request as one expression through
three receiver levels: string → request object → response object. Configuration methods return the
object by value, so the chain never breaks; call sites never see the request object's fields or
type name (the host is a struct bound to C functions by `http.m.ct`, with no vtable).

```ct
// shape: the shape of the chain; the full runnable project is examples/47_chain_factory
int status = "https://api.example.com/users"
                 .method("GET")
                 .header("Accept", "application/json")
                 .timeout(3000)
                 .send()
                 .status();
```

`ct build examples/47_chain_factory/src/main.ct -o /tmp/http && /tmp/http` → `200 {"users":3}`.
`send()` is a stub and does not use the network; to wire in curl, replace only the implementation in
`src/http/http.shim.h` — the chain and `http.m.ct` stay unchanged.

## 5. Documentation map

| Document | Content | When to read it |
| --- | --- | --- |
| [docs/README.en.md](docs/README.en.md) | Index of every document, with reading paths | You do not know where to look |
| [tutorial](docs/tutorial.en.md) | Chapter-by-chapter introduction: install → first program → trait / interface values / String → method dispatch → interface polymorphism → modules → memory → `map` / bindings → core paradigm → `std`; includes a command reference and common pitfalls | First time using Ct |
| [examples/README](examples/README.en.md) | Every runnable sample, numbered by feature | You want to run something, or find samples by feature |
| [language-spec](docs/language-spec.en.md) | `.ct` grammar, lowering rules, naming contract, capacity limits and explicit non-goals | You want to know exactly what C is generated |
| [guide-for-c-programmers](docs/guide-for-c-programmers.en.md) | C migration mapping: the same job written in C and in Ct | Migrating from C |
| [idioms](docs/idioms.en.md) | Idiom priorities: ownership layers, String / Str, slices, ref / out, ADTs, iteration | Choosing an approach before writing code |
| [patterns](docs/patterns.en.md) | Design patterns in Ct and their trade-offs | Choosing a pattern before writing code |
| [memory-guide](docs/memory-guide.en.md) | Pointer-level memory practice: when you must touch pointers | You need pointers or the C boundary |
| [glossary（中文）](docs/glossary.md) | Glossary of terms | Looking up a term |
| [std-catalog](docs/std-catalog.en.md) | `std` module entry points | Looking up the standard library |
| [diagnostics/codes.md](docs/diagnostics/codes.en.md) | Stable diagnostic-code registry, shared by text and JSON | IDE / CI integration, editing diagnostics |

The table lists language and example documentation; package, distribution and contribution
documentation is in §6 and §9.

## 6. Ecosystem and tooling

- **Package manager and standard library**: `ct get` pulls a package into the shared store (a
  directory under `$CT_HOME`) and writes a v2 `ct.lock`; this build has no built-in pin table, so
  the source must be explicit (a git URL, a local directory, or an index row such as
  `ct get --index <file> ct/std@0.20.0`). `ct update` / `ct install` / `ct verify` validate the
  store and the lock offline, and `ct migrate` moves a v1 `vendor/` into the store. The standard
  library is the ct-pkg package `std`; external packages no longer take part in this repository's
  examples or gates and are never resolved by name. Package authors should read
  [package-guide](docs/package-guide.en.md); the index format is in
  [ct-pkg-index](docs/ct-pkg-index.en.md).
- **Commands**: `ct compile` (single file → `.c`), `ct build` (multiple files → executable),
  `ct check` / `ct check --types` (no output), `ct pkg check` (validate a package directory),
  `ct index verify`, `ct -v` / `ct -h`. Exit codes are `0` for success and `1` for hard errors;
  diagnostics use `file:line:col: error: message`. Commands and switches are in
  [tutorial](docs/tutorial.en.md) §11 and in `ct -h`.
- **Editor and distribution**: the separate [ct-vscode](https://github.com/samxxu/ct-vscode)
  repository; every MINOR ships one Linux x64 artefact, with contents and checksums in
  [dist](docs/dist.en.md).

## 7. C interoperability (advanced)

The goal is not "no pointers anywhere in the documentation", but **ordinary Ct code without
pointers, with the C boundary stating explicitly why a pointer is required there**. The C boundary
is `strict` by default: `.ct` / `.h.ct` files may not `#include`, use `#ct-raw`, declare `extern`
or write functional `#define` directly; the exits are a `<base>.shim.h` or a `.m.ct` unit. Packages
set `c-boundary` in `ct.pkg`, and the command-line switch is
`--c-boundary=strict|allow`. Internal layers and migrated projects have an explicit allow window
(see spec §4.66). libc I/O is auto-headed per call
([language-spec](docs/language-spec.en.md) §4.67); details are in
[c-shim-contract](docs/c-shim-contract.en.md) and
[c-interop-semantics-matrix](docs/c-interop-semantics-matrix.en.md).

| Position | Ordinary Ct (default) | C boundary (pointers required) |
| --- | --- | --- |
| Strings | `String` owns / `Str` borrows; `len` preserves embedded `\0`, printing truncates at the first `\0` | `char *` + `.to_char_str(buf, cap)`（栈缓冲） |
| Literals / `char *` (host mapping) | `"Hi".println()`, `s.len()` (`core::CharStr`, no import; `\0`-terminated) | `printf` + `strlen` (C boundary, up to the first `\0`) |
| Heap object | `Box<T>` + `new T { … }` + `.release()` | `malloc` / `free`, `own T *` |
| Struct fields | `b.f` (`Box` dereferences automatically) | `p->f` (C struct pointer) |
| Multiple returns | `ref` / `out` / `Result<T,E>` | out-param `T *` (C ABI) |
| Array arguments | `T[]` + `.len` | `T *` + a length argument (C ABI) |

Write the following **only when handing data to an API that knows nothing but C** (registered in
`test/c-boundary-allow.tsv`); do not copy it into ordinary code — everyday style is in §4:

```ct
// source: docs/snippets/README/0.13_c_boundary.ct
#include <string.h>
#include <stdlib.h>

int main(void)
{
    String greet = "hello, ct";
    char view[16];               // a \0-terminated buffer is only needed across the C boundary
    greet.to_char_str(view, 16);
    printf("%d %s\n", (int)strlen(view), view);
    greet.release();
    return 0;
}
```

`ct build docs/snippets/README/0.13_c_boundary.ct --c-boundary=allow -o /tmp/cb && /tmp/cb` → `9 hello, ct`.
`greet` binds a literal, so `release` is a no-op; only a real heap string needs a manual release. To
attach a trait to a global instance you cannot modify, see
[examples/08_map_binding](examples/08_map_binding); to export a C ABI static library use
`ct build --lib`.

## 8. Compatibility and status

- **Current version**: v1.9.0. Platforms: Linux and macOS build from source (a GCC/Clang-compatible C99 `cc`;
  generated C may use GNU extensions such as `__attribute__`, `__atomic__*` and GNU statement
  expressions; `atomic` needs C11; `ct get` needs `git`); the prebuilt artefact is Linux x64.
- **Compatibility promise**: since v1.0 Ct no longer calls itself a C superset. The C core passes
  through with its original syntax, but functional macros, strict-boundary `#include` / `#ct-raw` /
  `extern`, and the old pipeline syntax are no longer promised. Old projects should use a v0.x
  compiler or `ct migrate` (the latter handles only the lock and the C-boundary key; sources still
  need manual edits inside the window); the migration and deprecation windows for `T a[]` and `Box`
  are in [spec §1.2](docs/language-spec.en.md#12-compatibility-promise-no-longer-a-c-superset-since-v10).
  The string-family chain is `std::str::String` → `std::str::CharStr` (std 0.20) →
  `core::CharStr` (no import since v1.2); std 0.21 removes the package `CharStr`, and during the
  migration core shadows it with a warning.
- **Stability tiers**: since v1.0, the C core, trait semantics, the generated-C naming contract,
  the ABI, the diagnostics format and the CLI subcommands are frozen. Among the v1.2 / v1.3
  additions, constant-key folding, interface-value subscript, functor signature sugar, the
  `print` / `println` data channel and the `printf` format channel, the default `strict` C boundary,
  and the ADT pattern extensions (literals / guards / generic ADTs) are frozen; the UTF-16 type pair
  (`U16String` / `U16Str`) is still freezing; everything else follows the three tiers of
  [stable-subset（中文）](docs/stable-subset.md).

## 9. Build, test and contribute

Build and install from source (the seed is the frozen `bootstrap/ct-ast`, so no old compiler chain
is needed):

```sh
CT_SOURCE_DIR=. ./install.sh        # installs into ~/.local/bin
```

Development gates (from the repository root; requires `cc`, `diff`, `git` and `python3`):

- `bash selfhost/check-all.sh`: runs the 10 hard gates in one go (the two governance gates, G0 spec
  landing and G8 version coherence, run first): `test/run.sh`, `test/pkg/run.sh`, `check-ast.sh`,
  `check-warnings.sh`, `check-semantics.sh`, `test/docs/check-docs.py`, `check-goldens-ast.sh`,
  `check-seed.sh`, `test/security/run.sh`, `test/ast/lib_contract.sh`. The acceptance probes at the
  end only report and never block;
- `bash tools/ci-gates.sh g1 g2 g4 g5 g6 g7 g9`: runs the seven governance gates one by one and prints
  each exit code (both the Linux `ubuntu-gcc` and macOS `macos-clang` main CI jobs run exactly this;
  the preflight requires Python >= 3.7 and a missing script or dependency fails the job instead of
  skipping);
- `python3 tools/check-feature-matrix.py --strict`: the feature × sample × test matrix (not one of
  the 10 hard gates; it is invoked by the governance gates in `tools/check.sh`).

Read [AGENTS.md（中文）](AGENTS.md) before making changes; open an
[issue](https://github.com/samxxu/ct-lang/issues) for questions and proposals; security issues are
covered in §10 — do not post exploitable details in a public issue.

## 10. License

GPL-3.0-or-later for the compiler itself (see [LICENSE](LICENSE); the `-or-later` version statement
is at the top of [LICENSE.EXCEPTION](LICENSE.EXCEPTION)). Generated `.c` / `.h` files and your `.ct`
sources are **not covered by the GPL** ([LICENSE.EXCEPTION](LICENSE.EXCEPTION)); `examples/`,
`test/` and `editors/` are MIT, with the terms in the same file; everything else (including `docs/`)
is GPL-3.0-or-later. For security issues, commercial licensing or other licence exceptions, contact
samxxu@gmail.com. Author: Sam X. Xu.
