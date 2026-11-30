![Ct logo](docs/assets/ct-logo.png)
# Ct — the C with Traits compiler

> English · [中文](README.md)

> Informative English mirror of [README.md](README.md). **The Chinese text is normative**: if the two
> disagree, the Chinese version wins. AI agents should read the Chinese original.

Ct lets you write `.ct` source files with traits / impl, generics, ADT / match, String / Str and
Result / ?, and compiles them into readable, ordinary C: vtables, retain/release and error
propagation are generated for you; the output is human-readable, compiles with the system `cc`,
and links against existing C libraries. The C ABI and type layout are preserved — Ct structs can
be passed straight to C functions and C libraries can be called from `.ct` — so adoption is
incremental, one file at a time. Ct is not a C superset: the C core passes through, but the full C
language is not promised; see §8.

**Ct** is a **source-to-source compiler** that translates `.ct` files (C plus trait syntax) into
readable, ordinary C with a stable naming contract, ready for the system C compiler or an existing C
library. `ct build` runs the static type checker with `--check-level=error` by default and fails before
writing output; `--check-level=warn` only reports `warning:`, and `--check-level=off` silences it.
Since v1.0 Ct **no longer claims to be a C superset**: the C core still passes through, but the full C
language is not promised.

## Table of contents

- [1. What is Ct](#1-what-is-ct)
- [2. Quick start](#2-quick-start)
- [3. What you get](#3-what-you-get)
- [4. Showcase](#4-showcase)
- [5. Documentation map](#5-documentation-map)
- [6. Ecosystem & tooling](#6-ecosystem--tooling)
- [7. C interoperability (advanced)](#7-c-interoperability-advanced)
- [8. Compatibility & status](#8-compatibility--status)
- [9. Build, test, contribute](#9-build-test-contribute)
- [10. License](#10-license)

## 1. What is Ct

Ct pairs C's expressive power with trait-based object abstraction: describe behaviour with
`trait` / `impl` / `use`, then write everyday code with `String` / `Str`, slices, `ref` / `out`,
`Box<T>`, ADTs and `match`. The compiler lowers all of it to plain C.

- **Zero runtime**: no VM, GC or hidden dispatch layer; trait dispatch is a vtable and generics are
  monomorphised at compile time.
- **Incremental checking**: `ct compile` only translates, `ct build` type-checks by default, and
  `ct check` / `ct check --types` offer different granularities.

## 2. Quick start

Install (the only supported path; requires a C compiler, `tar`, and `curl` or `wget`):

```sh
curl -fsSL https://raw.githubusercontent.com/samxxu/ct-lang/main/install.sh | sh
ct -v
# ct v1.2.0
```

The first program, `hello.ct`:

```ct
// shape: Hello World; the full trait + String + factory sample is in §4
int main(void)
{
    "Hello, Ct!".println();
    return 0;
}
```

`ct build hello.ct -o /tmp/hello && /tmp/hello` prints `Hello, Ct!`. Next read
[tutorial](docs/tutorial.en.md) and [examples/README（中文）](examples/README.md).

## 3. What you get

| Capability | What you can write |
| --- | --- |
| Two tracks | The light path attaches methods to base types; the full path is string → factory → trait object → method chain |
| traits, generics, containers | `trait` / `impl` / `use`, default methods, interface values; generics with `T: Trait` bounds, generic structs / traits, monomorphisation; `Vec` / `Map` / `Option` / `Result` |
| Memory and parameters | `Drop` / `delete`, `own`, `defer` / `errdefer`, `borrow` + `Handback`, leak warnings; `ref` / `out` and `T[]` slices |
| Strings | `String` owns (refcounted, literals are immortal), `Str` is a borrowed zero-copy view, `core::CharStr` is the `char *` host mapping (NUL-terminated, zero import); `Str` / `String` use a `{ptr,len}` contract and their storage/byte APIs keep embedded `\0` by `len`; `print()` / `println()` share one variadic pass-through and all three truncate at the first `\0` like a C format string |
| ADTs and handles | an `enum` with payloads is a sum type, exhaustive `match` plus S4–S6 patterns; `Box<T>` + `new T { … }`, automatic `b.f` dereference |
| Modules and interop | `namespace` / `import` / `pub` / multi-file `ct build`; `map trait … for instance`, `.m.ct`, shims, `#ct-raw`; C ABI static libraries (`--lib`), `atomic T`, `return err:` / `expr?` |

Every v1.2 addition has a runnable sample in [examples/README（中文）](examples/README.md): constant-key
folding [70_const_key_fold](examples/70_const_key_fold), interface-value subscript
[71_iface_subscript](examples/71_iface_subscript), pattern extensions S4–S6
[67](examples/67_adt_patterns)–[69_generic_adt](examples/69_generic_adt), UTF-16 strings
[72_u16_strings](examples/72_u16_strings). The default check level is `error`; the C boundary is
`strict`.

## 4. Showcase

The first three are pure Ct single-file programs, buildable with `ct build`; C interop lives in §7.

### 4.1 Owning strings, trait + String + factory

`String` is a refcounted owning string. Literals bind to an **immortal** static block (`release`
is a no-op); heap copies produced by `.format()` / `.concat()` are **released automatically by the
compiler at function exit** (every return / error path is covered) — no hand-written `release`,
no `goto cleanup`:

```ct
// shape: template + heap owning String auto-released; the first screen uses zero-import char * + core::CharStr
int main(void)
{
    char *who = "Ct";
    String msg = "Hello, {who}!".format();   // heap copy; auto-released at exit
    msg.println();
    return 0;
}
```

`ct build hello.ct -o /tmp/hello && /tmp/hello` prints `Hello, Ct!` as well. `defer { … }` is
for resources without Drop glue (fd, `FILE *`) or where explicit ordering matters; the `String`
refcounting and `Str` borrow boundary are in §4.70.

A `trait` declares capabilities, a `struct` adopts it with `use`, and a factory keeps field order hidden.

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
    p.greet(jerry.as_str());   // as_str() is a zero-copy borrow view
    return 0;
}
```

`ct build docs/snippets/README/0.1_greeter.ct -o /tmp/greeter && /tmp/greeter` prints
`Hello, Jerry! I am Tom`. Both strings come from literals (immortal) — no release needed.
Full sample: [examples/01_greeter](examples/01_greeter).

### 4.2 ADT + exhaustive `match`

An `enum` member with a payload makes a sum type; `match` must cover every variant. In `=>` the left
side is a **pattern** and the right side a handler block: `Msg.Text(body)` binds the payload to a
local variable `body` (pattern-binding syntax, not a closure); owning payloads are released by the
author.

```ct
// source: examples/53_match_adt/prog.ct
enum Msg { Text(String body), Empty(), }

int main(void)
{
    Msg m = Msg.Text("hi".to_string());
    match (m) {
        Msg.Text(body) => { body.println(); body.release(); }
        Msg.Empty() => { printf("empty\n"); }
    }
    return 0;
}
```

`ct build examples/53_match_adt/prog.ct -o /tmp/adt && /tmp/adt` prints `hi`.

### 4.3 Generics and bounds

Templates are monomorphised per type; `T: Score` accepts only implementors, one `static` C function per instance.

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

`ct build docs/snippets/README/0.7_generics.ct -o /tmp/gen && /tmp/gen` prints `max=7 best=50`.

## 5. Documentation map

| Document | Content | When to read |
| --- | --- | --- |
| [docs/README.md（中文）](docs/README.md) | Index and reading paths for every document | You cannot find the right page |
| [tutorial](docs/tutorial.en.md) | Install → first program → traits → interface polymorphism → modules → memory → `map` → `std`; command reference and pitfalls | First time |
| [language-spec](docs/language-spec.en.md) | `.ct` grammar, lowering rules, naming contract, capacity limits and non-goals | What C is generated |
| [guide-for-c-programmers](docs/guide-for-c-programmers.en.md) / [idioms](docs/idioms.en.md) / [patterns](docs/patterns.en.md) | C migration model, idiom priority, design-pattern recipes | Migrating from C, choosing idioms |
| [memory-guide](docs/memory-guide.en.md) / [glossary（中文）](docs/glossary.md) / [std-catalog](docs/std-catalog.en.md) | Memory practice; terminology; `std` module entries | Escape hatches, terms, stdlib |
| [diagnostics/codes.en.md](docs/diagnostics/codes.en.md) | Stable diagnostic-code registry shared by text and JSON | IDE / CI integration |

## 6. Ecosystem & tooling

- **Package manager and stdlib**: `ct get` / `ct install` / `ct verify` / `ct migrate` fetch into a shared
  store and write a v2 `ct.lock`; stdlib is the ct-pkg `std`, platform packages are `hal` / `hal-posix`
  ([package-guide](docs/package-guide.en.md), [ct-pkg-index](docs/ct-pkg-index.en.md)).
- **Commands**: `ct compile`, `ct build`, `ct check` / `ct check --types`, `ct index verify`,
  `ct -v` / `ct -h`; exit `0`/`1`, diagnostics `file:line:col: error: message`.
- **Editor and distribution**: [ct-vscode](https://github.com/samxxu/ct-vscode); each MINOR ships a Linux
  x64 artifact, see [dist](docs/dist.en.md).

## 7. C interoperability (advanced)

The goal is not "zero pointers in the docs" but **ordinary Ct code without pointers, with every C
boundary explicitly justified**. The C boundary is `strict` by default: `.ct` / `.h.ct` files may not
`#include`, use `#ct-raw` / `extern`, or functional macros directly; the exits are a `<base>.shim.h` or a
`.m.ct` unit. Packages set `c-boundary` in `ct.pkg`; the CLI flag is `--c-boundary=strict|allow`.
Details: [c-shim-contract](docs/c-shim-contract.en.md) and
[c-interop-semantics-matrix](docs/c-interop-semantics-matrix.en.md).

| Position | Ordinary Ct (default) | C boundary (pointers required) |
| --- | --- | --- |
| Strings | `String` owns / `Str` borrows, `print()` / `println()` | `char *` + `.cstr()` + `free` |
| String literal / `char *` | `"Hi".println()`, `s.len()` (`core::CharStr`, zero import, NUL-terminated); `Str` / `String` keep embedded `\0` in `len`, but printing truncates at the first `\0` | `printf` + `strlen` (C boundary, stops at the first `\0`) |
| Heap object | `Box<T>` + `new T { … }` + `.release()` | `malloc` / `free`, `own T *` |
| Struct fields | `b.f` (`Box` auto-deref) | `p->f` (C struct pointer) |
| Multiple returns | `ref` / `out` / `Result<T,E>` | out-param `T *` (C ABI) |
| Array argument | `T[]` + `.len` | `T *` + length argument (C ABI) |

The block below is what you write **only when handing data to a C-only API** (registered in
`test/c-boundary-allow.tsv`); ordinary code uses the §4 style:

```ct
// source: docs/snippets/README/0.13_c_boundary.ct
#include <string.h>
#include <stdlib.h>

int main(void)
{
    String greet = "hello, ct";
    char *view = greet.cstr();   // NUL-terminated copy only at the C boundary
    printf("%d %s\n", (int)strlen(view), view);
    free(view);
    greet.release();
    return 0;
}
```

`ct build docs/snippets/README/0.13_c_boundary.ct --c-boundary=allow -o /tmp/cb && /tmp/cb` prints
`9 hello, ct`; `ct build --lib` exports a C ABI static library.

## 8. Compatibility & status

- **Current version**: v1.2.0. Linux and macOS build from source (C99; `atomic` needs C11; `git` for
  packages); the prebuilt artifact is Linux x64.
- **Compatibility promise**: Ct no longer claims to be a C superset; functional macros, strict-boundary
  `#include` and old pipeline syntax are not promised. Old projects use a v0.x compiler or `ct migrate`;
  the `T a[]` / `Box` window is in [spec §1.2](docs/language-spec.en.md); the string-family chain is
  `std::str::String` → `std::str::CharStr` (std 0.20) → `core::CharStr` (zero import since v1.2);
  std 0.21 removes the package `CharStr`, with core shadowing plus a warning during migration.
- **Stability tiers**: C core, trait semantics, naming contract, ABI, diagnostics and CLI are frozen since
  v1.0; v1.2 constant-key folding, interface-value subscript, functor sugar and `print` / `println` are
  frozen too; the rest follows [stable-subset（中文）](docs/stable-subset.md).

## 9. Build, test, contribute

Build and install from source (the seed is the frozen `bootstrap/ct-ast`; no old compiler chain):

```sh
CT_SOURCE_DIR=. ./install.sh        # installs into ~/.local/bin
```

Development gates (repository root):

- `bash selfhost/check-all.sh` — 8 hard gates;
- `python3 test/docs/check-docs.py` — links, version, capability markers and README snippet parity;
- `bash selfhost/check-warnings.sh` — warning-free generated C, snippets and samples built and run;
- `python3 tools/check-feature-matrix.py --strict` — feature × example × test matrix;
- `bash selfhost/check-seed.sh` — frozen-seed fixpoint.

Read [AGENTS.md（中文）](AGENTS.md) before changing code; open an
[issue](https://github.com/samxxu/ct-lang/issues) for questions and proposals; report security issues to
samxxu@gmail.com instead of a public issue.

## 10. License

GPL-3.0-or-later for the compiler itself (see [LICENSE](LICENSE)); the generated `.c` / `.h` and your
`.ct` sources are **not covered by the GPL** ([LICENSE.EXCEPTION](LICENSE.EXCEPTION)); `examples/`,
`test/` and `editors/` are MIT. For commercial licensing or exceptions contact samxxu@gmail.com.
Author: Sam X. Xu · please open an [issue](https://github.com/samxxu/ct-lang/issues) first.
