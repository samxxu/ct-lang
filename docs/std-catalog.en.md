# `std` module quick reference (a thin catalogue, no API copies)

> English · [中文](std-catalog.md)

> Chinese is normative. This English mirror is informative only; where the two differ,
> the Chinese text wins.
>
> Answers one question: **which `std` module the capability you need lives in, and what its
> entry is called**. Full methods, parameters, return values, memory ownership and pitfalls are
> in the package's `std/<mod>/README.md`; this document does not copy them.
>
> Checked against: `std 0.20.0` (measured 2026-11-23), 16 modules. This build **no longer ships
> an official pin table** and never resolves an external package by name; the version is whatever
> an explicit source (git URL / local directory / index row) resolves.

## 1. Look at the built-in layer first (no install, no import)

`lib/core/` is the built-in layer pre-resolved by the compiler; both `ct compile` and
`ct build` load it automatically:

| Name | Form | Notes |
| --- | --- | --- |
| `Vec<T>` | dynamic array | move semantics + `retain()`; `len` / `has` / `at` / `push` / `pop` / `release` |
| `Map<K,V>` | insertion-order map | key whitelist `int` / `long` / `char *` / `Str`; fixed capacity, a new key is refused when full |
| `MapEntry<K,V>` | the `item` of `foreach` | `key` / `value` fields |
| `Option<T>` | has a value / no value | `has` + `value` |
| `Result<T,E>` | success / failure | `ok` + `value` / `err` |
| `Str` | length-carrying string | `char *data` + `int len` |
| `CharStr` | `char *` host mapping | `length()` / `len()` / `print()` / `println()` / `printf(...)` and 32 more, zero import; `print` / `println` are the data channel (`fputs` / `fprintf`), `printf` maps to C `printf` (§4.78); NUL-terminated, zero allocation |

These are **compiler-reserved names**, not part of the `std` package; `std::vec` / `std::map`
were deleted in std 0.3.0. `CharStr` has shipped with the built-in layer since LANG-33 / D-036
(zero import); std 0.20.0 still carries `std::str::CharStr`, and during migration core wins the
same name with one warning; std 0.21.0 deletes the package unit. Since DOC-87 Stage 2 the canonical spelling is `core::Vec` /
`core::String` and so on (source-level namespaces); the root spelling still works inside a
one-MINOR compatibility window and the generated C does not change (see
[lib/core/README](../lib/core/README.en.md)). Details are in
[lib/core/README](../lib/core/README.en.md) and
[language-spec §4.51](language-spec.en.md#451-generic-structs-inherent-methods-and-built-in-containers-phase-29).

## 2. The `std` package modules

Install:

```sh
ct get --index <file> ct/std@0.20.0   # or ct get <git-url> / ct get ./local-checkout
```

The import form is fixed as `import std::<mod>::<Unit>;`; `<Unit>` is the "entry" in the table
below.

| Module | Purpose | Entry `import` |
| --- | --- | --- |
| `std::str` | `char *` byte-string methods: `find` / `slice` / `concat` / `split_into` / case / number parsing. **0.21.0 removes `std::str::CharStr`**; use the built-in `core::CharStr` (zero import, see §1) | `std::str::CharStr` (0.20.0 only) |
| `std::io` | stdio streams and file descriptors; `File` / `FileDesc` are `Drop` resource handles | `std::io::Stdout` / `std::io::File` |
| `std::fs` | `char *` path methods, directory stream `Dir`, metadata `Stat` | `std::fs::Fs` |
| `std::utf8` | UTF-8 decode, encode, code-point counting; strict validation, no allocation | `std::utf8::Utf8Ops` |
| `std::num` | Integer and character host methods: `to_str` / `to_base` / `clamp` / `is_digit` | `std::num::Num` |
| `std::math` | Floating-point methods: `Float` / `Real`, `x.sqrt()` / `x.pow(2.0)` | `std::math::Real` |
| `std::search` | `qsort` / `bsearch` forwarding with a comparator | `std::search::Search` |
| `std::arena` | Block bump allocator `Arena` (provided by the external `ct/std` 0.20.0; not a compiler built-in layer, and not resolved by this repository) | `std::arena::Arena` |
| `std::test` | Assertion counter `Test`; `check*` / `report` | `std::test::Test` |
| `std::env` | Copying reads and writes of environment variables | `std::env::Env` |
| `std::process` | `fork` / `exec*` / `wait*` / signals / `getpid` | `std::process::Process` |
| `std::errno` | Copying reads of `errno` and `strerror` | `std::errno::Errno` |
| `std::locale` | Locale naming, applying and number conventions | `std::locale::LocaleHandle` |
| `std::wchar` | Wide-character and multibyte conversion (`<wchar.h>`) | `std::wchar::Wchar` |
| `std::time` | Clocks, calendars and the `Timer` | `std::time::Time` / `std::time::Timer` |
| `std::net` | TCP / UDP sockets; `Socket` is a `FileDesc` alias | `std::net::Socket` |

Two implementation forms; do not apply one's rules to the other:

- **C host mapping** (`.m.ct` + same-named `.shim.h`): the method layer of `str` / `io` / `fs` /
  `utf8` / `num` / `math` / `search` / `env` / `process` / `errno` / `wchar` / `time`. The
  receiver is a type C already has (`char *`, `int`, `double` …), and the call site expands
  directly into a C call.
- **Ct-owned types** (`.h.ct` + inherent `impl`): the value types of `arena` / `test`, plus the
  resource handles `io::File` / `io::FileDesc` / `fs::Dir` / `locale::LocaleHandle` /
  `time::Timer`.

The package also has internal units such as `mmap` / `poll` / `posix` / `thread` without their
own README (the directories exist but are not in the table above); when you need one, read the
source and the `ct.pkg` `requires` first and do not treat an internal unit as a stable API.

## 3. Where it is installed, where to read the full API

An explicit source (`ct get --index <file> ct/std@0.20.0`, `ct get <git-url>`, or a local
directory) writes the package into the shared store; `ct build` adds the include
root automatically from `ct.lock`:

```
$CT_HOME/pkg/ct/std/0.20.0/            # ns-root = .，include root 就是版本目录
$CT_HOME/pkg/ct/std/0.20.0/std/<mod>/  # 模块目录
$CT_HOME/pkg/ct/std/0.20.0/std/<mod>/README.md  # 方法全集、参数、返回值、内存归属、坑
```

`CT_HOME` defaults to `$HOME/.ct`. Each module in the package has exactly one `README.md`, and
**no separate `tutorial.md`**; for introductory usage see
[tutorial §10](tutorial.en.md#10-builtin-layer-the-std-package-and-language-feature-topics).

## 4. Boundaries

- No full API copy: this document is only a "requirement → module → entry" index;
- Do not copy `std` sources into a project; the consuming entry is `ct get` and the publishing
  entry is in `ct-pkg` (see [ct-pkg](ct-pkg.en.md));
- Do not assume implicit dependencies between modules:
  `ldflags = -lm` serves only `std::math`, and the other modules follow their own READMEs;
- Do not treat the future modules in `proposals/` as the current state.
