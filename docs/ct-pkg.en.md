# The ct-pkg ecosystem: three roles and their boundaries

> English · [中文](ct-pkg.md)

> Chinese is normative. This English mirror is informative only; where the two differ,
> the Chinese text wins.
>
> Keeps "who provides what, who consumes what, who publishes what" apart. This document only
> indexes responsibilities and entries; the manifest details are in
> [package-guide](package-guide.en.md) and the index fields in
> [ct-pkg-index](ct-pkg-index.en.md).
> Checked against: `ct` 0.77.1 (2026-11-20).

## 1. Three roles

| Role | Owner | Provides | Consume/publish entry |
| --- | --- | --- | --- |
| Compiler | This repository, `ct-lang` | The `ct` / `ctc` binaries, language semantics, package resolution and `ct get` | `ct`; sources in `selfhost/ct-ast/**` |
| Standard library | `ct-pkg/std` (canonical name `ct/std`) | `std::str` / `fs` / `io` / `utf8` / `num` / `math` / `search` / `arena` / `test` / `env` / `process` / `errno` / `locale` / `wchar` / `time` / `net` | Consume from an explicit source (git URL / local directory / index row); the catalogue is [std-catalog](std-catalog.en.md) |
| Index / publishing | `ct-pkg/index` | The plain-text index, `tools/package.sh`, index generation and CI | Publishing scripts + CI; **not inside the `ct` binary** |

This repository no longer involves external packages: examples and gates use only the built-in
layer (`lib/core`) and never resolve or embed an external package.

## 2. This repository does not embed `std`

- `std` is an independent ct-pkg package and is not released with this repository; this
  repository's `test/std/` has been removed.
- This repository's `lib/core/` **carries only the compiler built-in layer**: `Vec` / `Map` /
  `MapEntry` / `Option` / `Result` / `Str`, pre-resolved automatically and free of `import`,
  see [lib/core/README](../lib/core/README.en.md). It is not the `std` package and does not copy
  modules such as `std::str` / `std::fs`.
- The consuming entry is `ct get`: name a git URL, a local directory, or use an explicit index
  with `ct/std`; the canonical name is still `ct/std`, landing in
  `$CT_HOME/pkg/ct/std/<version>/`; `ct build` adds the include root automatically from
  `ct.lock`.

## 3. Consuming, publishing and the index are not one command

| Action | Entry | Owner | Boundary |
| --- | --- | --- | --- |
| Consume / install a package | `ct get` + `ct build` / `ct install` / `ct verify` / `ct update` / `ct migrate` | The `ct` binary | `ct get` is the only command in the package-management path that may call the system `git`; the compiler core does not go online |
| Publish a package | `tools/package.sh` in the `ct-pkg/index` repository (tag / release / index line) | The package repository + the index repository's CI | Needs a token; **not hooked into `ct`**, so write credentials never enter a binary meant for every user |
| Generate / refresh the index | The generator and CI of the `ct-pkg/index` repository | The index repository | A new package enters the index after its first valid release; the client does not scan organisations |
| Read-only preflight | `ct pkg check <dir>` (native check, aligned with PK-1/2/5/8 of `package-check.sh`) | The `ct` binary | Checks the manifest / `ns-root` / `c-boundary` etc.; **not a publish API** |

The boundary of `ct pkg` was finalised by [D-010（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-010.md) as **B′**:
`ct pkg` is an alias of `ct install`, and `ct pkg check <dir>` is a native read-only check; no
`package.sh` pass-through is done. DOC-73 earlier described `ct pkg check` as "transitional";
that wording was superseded by the B′ finalisation of v0-PH-77 / D-010.

## 4. What can be resolved today (measured)

- This build **has no built-in official pin table** and resolves no external package by name:
  both `ct get std` and `ct get ct/std` give an explicit diagnostic that points at a git URL, a
  local directory, or an explicit index.
- A named package must be written `<publisher>/<name>` and needs an explicit index
  (`ct get --index <file> …` or `CT_INDEX`); a bare name has no resolver.
- The index currently has no signature; an explicit index is only a convenience, not a strong
  verification source, see [ct-pkg-index](ct-pkg-index.en.md).
- A legacy `std/std` lock row only warns and is not migrated; `ct update` refuses to rewrite it.

## 5. What we do not do

- Do not copy `std` sources into this repository;
- Do not put publishing scripts, tokens or index-maintenance logic into `ct`;
- Do not go online by default and do not clone the index automatically;
- Do not treat the index / publishing proposals under `proposals/` as the current state (a
  proposal is accepted by the target repository).
