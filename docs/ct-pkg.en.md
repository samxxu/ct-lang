# The ct-pkg ecosystem: four roles and their boundaries

> English · [中文](ct-pkg.md)

> Chinese is normative. This English mirror is informative only; where the two differ,
> the Chinese text wins.
>
> Keeps "who provides what, who consumes what, who publishes what" apart. This document only
> indexes responsibilities and entries; the manifest details are in
> [package-guide](package-guide.en.md) and the index fields in
> [ct-pkg-index](ct-pkg-index.en.md).
> Checked against: `ct` 0.77.1 (2026-11-20).

## 1. Four roles

| Role | Owner | Provides | Consume/publish entry |
| --- | --- | --- | --- |
| Compiler | This repository, `ct-lang` | The `ct` / `ctc` binaries, language semantics, package resolution and `ct get` | `ct`; sources in `selfhost/ct-ast/**` |
| Standard library | `ct-pkg/std` (canonical name `ct/std`) | `std::str` / `fs` / `io` / `utf8` / `num` / `math` / `search` / `arena` / `test` / `env` / `process` / `errno` / `locale` / `wchar` / `time` / `net` | Consume with `ct get ct/std`; the catalogue is [std-catalog](std-catalog.en.md) |
| Platform packages | `ct-pkg/hal` (contract), `ct-pkg/hal-posix` (platform implementation) | Hardware abstraction and POSIX platform capabilities | The repositories live in ct-pkg; **currently only `ct/std` is in the built-in pin table** |
| Index / publishing | `ct-pkg/index` | The plain-text index, `tools/package.sh`, index generation and CI | Publishing scripts + CI; **not inside the `ct` binary** |

## 2. This repository does not embed `std`

- `std` is an independent ct-pkg package and is not released with this repository; this
  repository's `test/std/` has been removed.
- This repository's `lib/core/` **carries only the compiler built-in layer**: `Vec` / `Map` /
  `MapEntry` / `Option` / `Result` / `Str`, pre-resolved automatically and free of `import`,
  see [lib/core/README](../lib/core/README.en.md). It is not the `std` package and does not copy
  modules such as `std::str` / `std::fs`.
- The consuming entry is `ct get`: the official identity is `publisher = ct`, the canonical name
  is `ct/std`, landing in `$CT_HOME/pkg/ct/std/<version>/`; `ct build` adds the include root
  automatically from `ct.lock`.

## 3. Consuming, publishing and the index are not one command

| Action | Entry | Owner | Boundary |
| --- | --- | --- | --- |
| Consume / install a package | `ct get` + `ct build` / `ct install` / `ct verify` / `ct update` / `ct migrate` | The `ct` binary | `ct get` is the only command in the package-management path that may call the system `git`; the compiler core does not go online |
| Publish a package | `tools/package.sh` in the `ct-pkg/index` repository (tag / release / index line) | The package repository + the index repository's CI | Needs a token; **not hooked into `ct`**, so write credentials never enter a binary meant for every user |
| Generate / refresh the index | The generator and CI of the `ct-pkg/index` repository | The index repository | A new package enters the index after its first valid release; the client does not scan organisations |
| Read-only preflight | `ct pkg check <dir>` (native check, aligned with PK-1/2/5/8 of `package-check.sh`) | The `ct` binary | Checks the manifest / `ns-root` / `c-boundary` etc.; **not a publish API** |

The boundary of `ct pkg` was finalised by [D-010（中文）](decisions/D-010.md) as **B′**:
`ct pkg` is an alias of `ct install`, and `ct pkg check <dir>` is a native read-only check; no
`package.sh` pass-through is done. DOC-73 earlier described `ct pkg check` as "transitional";
that wording was superseded by the B′ finalisation of v0-PH-77 / D-010.

## 4. What can be resolved today (measured)

- **The official pin table holds only `ct/std`** (`std 0.20.0`, with url / tag / sha256 compiled
  into `ct`): both `ct get ct/std` and `ct get std` are official paths usable without an index.
- **`ct/hal` is not in the pin table yet**: the repository is at `ct-pkg/hal`, but the official
  index line is still an old five-field line (no `publisher`). Under contract v1 (item 5 of
  [D-014（中文）](decisions/D-014.md)), a request that hits a five-field line is a **per-line
  hard error**; to use it you must supply a six-field index line (`--index` / `CT_INDEX`) or an
  explicit URL, until the package repository adds `publisher = ct` and refreshes the index.
- A third-party package must be written `<publisher>/<name>`; a bare name resolves only
  official packages and does not query the index.
- The index currently has no signature; the pin table provides strong checking only for
  official packages, and a third-party index is only a convenience, see
  [ct-pkg-index](ct-pkg-index.en.md).

## 5. What we do not do

- Do not copy `std` or `hal` sources into this repository;
- Do not put publishing scripts, tokens or index-maintenance logic into `ct`;
- Do not go online by default and do not clone the index automatically;
- Do not treat the index / publishing proposals under `proposals/` as the current state (a
  proposal is accepted by the target repository).
