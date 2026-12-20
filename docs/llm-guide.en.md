# LLM usage guide: check the ecosystem before writing code

> English · [中文](llm-guide.md)

> Chinese is normative. This English mirror is informative only; where the two differ,
> the Chinese text wins.
>
> The entry point for LLMs / agents. Goal: before writing any Ct code, first confirm whether
> the language syntax, the standard library and the index already
> contain an implementation; **do not rewrite std, do not copy package sources, and do not
> mistake a proposal for the current state**.
> Applies to: the install line ct-ast; for the actual version run `ct -v`.

## 1. Fixed decision order

Check in this order; do not jump to the next step while the previous one still answers:

1. **Language / syntax / expansion rules / explicit non-goals** → [language-spec](language-spec.en.md);
2. **Containers / strings / files / UTF-8 / numbers / math / time / network / process / arena / test** →
   check [std-catalog](std-catalog.en.md) first (the `std` package);
3. **General capabilities / third-party libraries** → check
   [ct-pkg-index](ct-pkg-index.en.md) and the published packages first;
4. **None of the above** → only then implement it; if it is reusable, publish it as a package —
   **do not vendor it**.

## 2. Hard rules (violating one is an error)

| # | Rule |
| --- | --- |
| H1 | `Vec<T>` / `Map<K,V>` / `Option<T>` / `Result<T,E>` / `String` / `Str` / `U16String` / `U16Str` are the **compiler built-in layer** (`lib/core/`; canonical spelling `core::Vec` / `core::String`, the UTF-16 pair is `core::utf16::U16String` / `core::utf16::U16Str`, the root spelling still works inside the compatibility window); loaded automatically, **no import needed**; `String` is the owning handle and `Str` the borrow view (since v0-PH-80 there is no owning `Str`). Do not rewrite them, and do not `import std::vec` / `std::map` again (both modules were deleted in std 0.3.0; see [lib/core/README](../lib/core/README.en.md)) |
| H2 | Standard-library modules (`std::fs` / `io` / `utf8` / `num` / `test` …) come from the external `ct/std` and must be installed from an explicit source (`ct get --index <file> ct/std@0.20.0`, a git URL, or a local directory), then imported as `import std::<mod>::<Unit>`; **do not hand-write replacements** — the complete entry is [std-catalog](std-catalog.en.md) |
| H3 | Someone else's package is fetched with `ct get <publisher>/<name>` (plus `--index` / `CT_INDEX`) or an explicit URL / local directory; **do not copy sources into this repository**, and do not assume a bare name resolves (this build has no pin table, so a bare name always gets a diagnostic) |
| H4 | The package format is `ct.pkg` + `publisher` + `ns-root`; do not invent manifest keys or a directory layout — see [package-guide](package-guide.en.md) |
| H5 | The index is currently six-field plain text (an old five-field line is a per-line hard error); **the index has no signature**, so do not claim it is "trustworthy" or "pinned" — see [ct-pkg-index](ct-pkg-index.en.md) |
| H6 | Documents under `proposals/` are **proposals**, not the current state; the current state is governed by language-spec, std-catalog, package-guide and ct-pkg-index |

## 3. Requirement → what to check first

| Requirement | Check first | Do not |
| --- | --- | --- |
| Dynamic array / map | built-in `Vec<T>` / `Map<K,V>` | write your own `struct` + `realloc` container |
| String search / slice / concatenation / split / number parsing | built-in `String` / `Str` (`byte_index_of` / `slice` / `byte_slice` / `to_char_str`; `String` owns, `Str` borrows) | hand-write `split` or copy the package's `String` |
| File / directory / metadata | `std::fs`, `std::io` | hand-write `opendir` / `stat` wrappers |
| UTF-8 codec / code-point counting | `std::utf8` | hand-write a UTF-8 state machine |
| Numbers / floats / math | `std::num`, `std::math` | rewrite `to_str` / `sqrt` wrappers |
| Time / timers / network / process / environment variables | `std::time`, `std::net`, `std::process`, `std::env` | `#include` system headers and wrap them yourself |
| Test assertions | `std::test` | bring your own assertion macro set |

## 4. Minimal commands

```sh
ct get --index <file> ct/std@0.20.0  # no built-in pin table; named package needs an index
ct get <git-url>                     # or give the source directly
ct get ./local-checkout              # or a local directory
ct build main.ct -o main             # ct.lock adds the store's include root

ct get <pub>/<name> --index <file>   # third party: explicit index
CT_INDEX=<file> ct get <pub>/<name>  # or the environment variable
ct verify                            # check the store and lock offline
ct install                           # print the -I / cflags / ldflags build command
```

A package lands in `$CT_HOME/pkg/<publisher>/<name>/<version>/` (`CT_HOME` defaults to
`$HOME/.ct`); the full API is in each package's `std/<mod>/README.md`, and this repository does
not copy it. A bare name `std` no longer resolves; it only gets the explicit-source diagnostic.

## 5. Judgement examples

- **"Implement a string split"**: look at the built-in `String` / `Str` first — splitting on a
  separator is available by combining `byte_index_of` + `byte_slice`; do not rewrite `String`.
- **"Implement Vec / Map"**: use the built-in generics; `Vec<T>` / `Map<K,V>` are pre-resolved
  by the compiler, see
  [language-spec §4.51](language-spec.en.md#451-generic-structs-inherent-methods-and-built-in-containers-phase-29).
- **"Add a package"**: write `ct.pkg` (`publisher` + `ns-root`), publish to `ct-pkg/index` with
  `tools/package.sh`; consumers run `ct get <pub>/<name>`. Do not vendor package sources into
  the project.
- **"What is the index format"**: six fields
  `name version publisher url tag sha256:<hex>`; an old five-field line parses but has no
  `publisher` and cannot land in the store. See [ct-pkg-index](ct-pkg-index.en.md).

## 6. Documentation map

| Document | Content |
| --- | --- |
| [idioms](idioms.en.md) | Idiom priorities and choices (ownership layers, String/Str, slices, ref/out, ADT, iteration, leaks); the briefing appendix carries spec section numbers |
| [language-spec](language-spec.en.md) | Syntax, expansion, capacity, explicit non-goals |
| [std-catalog](std-catalog.en.md) | The purpose of the 16 `std` modules, the entry `import`, where the API lives |
| [ct-pkg](ct-pkg.en.md) | The three roles: compiler / std / index |
| [ct-pkg-index](ct-pkg-index.en.md) | Index fields, trust boundary, publish entry |
| [package-guide](package-guide.en.md) | For package authors: manifest keys, `ns-root`, `ct install` |
| [tutorial](tutorial.en.md) | From installation to multiple files, memory and `map` |

When documentation and a measurement disagree, judge by `ct -v` and the actual command output
first, and file the discrepancy under `issues/`; do not change the implementation to match an
old document.
