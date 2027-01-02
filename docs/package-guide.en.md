# Package author guide

> English · [中文](package-guide.md)

> Chinese is normative. This English mirror is informative only; where the two differ,
> the Chinese text wins.
>
> Status: v1 (first draft in Phase 18.1, 2026-11-02; re-checked against v0.88.1 on
> 2026-11-21; `c-boundary` / `leaks` and the D-032 package-root semantics added against
> v1.2.0 on 2026-11-28). The tool implementation is
> [`selfhost/ct-ast/tool/pkg/`](../selfhost/ct-ast/pkg/); binding spellings are in
> [test/bindings/README.md（中文）](../test/bindings/README.md); the first official packages
> are 18.3–18.5 of [phase18.md（中文）](phases/v0-PH-18/card.md).

---

## Contents

- [0. Three roles: consumer / publisher / index](#0-three-roles-consumer--publisher--index)
- [1. What a package looks like](#1-what-a-package-looks-like)
- [2. The keys of `ct.pkg`](#2-the-keys-of-ctpkg)
- [3. Naming and dependency version ranges](#3-naming-and-dependency-version-ranges)
- [4. Consuming](#4-consuming)
- [5. C ABI static libraries (`ct build --lib`)](#5-c-abi-static-libraries-ct-build---lib)
- [6. Common failures](#6-common-failures)
- [7. Current contract and pitfalls (read before changing the contract)](#7-current-contract-and-pitfalls-read-before-changing-the-contract)
- [8. v1 migration: `ct migrate`](#8-v1-migration-ct-migrate)

## 0. Three roles: consumer / publisher / index

| Role | Who you are | Entry | What not to do |
| --- | --- | --- | --- |
| Consumer | Uses someone else's package | `ct get` + `ct build` (`ct install` / `ct verify` / `ct update` / `ct migrate` assist) | Do not copy package sources into the project; do not assume a bare name resolves a third party |
| Publisher | Publishes their own package | This document: `ct.pkg` + `ns-root` + directory layout; the publish script is `tools/package.sh` in the `ct-pkg/index` repository | Do not invent manifest keys; do not carry a token into `ct` |
| Index maintainer | Makes a package resolvable by `ct get <pub>/<name>` | The index generator and CI in the `ct-pkg/index` repository | Do not scan organisations on the client; do not hand-edit generated output |

The three responsibilities and the currently resolvable scope are in
[ct-pkg](ct-pkg.en.md); the index fields and trust boundary are in
[ct-pkg-index](ct-pkg-index.en.md).
How to design a package API (object-style calls, capability parasitism, the ①/②/③
three layers, resources and error handling) is in
[package-coding-conventions](package-coding-conventions.en.md); this document covers only the
manifest and tool behaviour.

## 1. What a package looks like

> Release, tag, release dispatch, digest and index-onboarding rules for a package repository
> (a proposal awaiting acceptance by the target group):
> [ct-pkg-package-maintainer-rules.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-pkg-package-maintainer-rules.md).

The **root of a package repository is the package root**: `ct.pkg` sits at the root and the
source units sit in the subdirectory named by the manifest's `ns-root` (`ns-root = .` puts the
units side by side with `ct.pkg`). The `-I` a consumer receives is
`<store>/<publisher>/<name>/<version>/<ns-root>`, and "package root = unit root" is no longer
assumed.

```text
hello/
├── ct.pkg          # 清单（唯一由工具强制的文件）
├── LICENSE         # 可选；工具不校验
└── src/            # ns-root，可换成别的相对目录或 .
    └── hello.h.ct  # 源码单元，可多个
```

Source units follow the "one unit, one primary type" rule of [AGENTS.md（中文）](../AGENTS.md) §2:

- `.h.ct`: `trait` / `struct` declarations, global instances, and `pub fn` functions —
  **a `.h.ct` may export functions**; std putting its implementations in `.ct` is only a style
  choice;
- `.ct`: an ordinary implementation unit that publishes no interface; a top-level function that
  must be exported across units still has to be written in a `.h.ct` and marked `pub`;
- `.m.ct`: zero-cost static mapping, producing no `.c` / `.h`;
- the binding form (`#include` pass-through + `map`) per
  [test/bindings/README.md（中文）](../test/bindings/README.md).

Scope of `pub`: for top-level declarations (top-level functions, `typedef`, `struct` / `trait`
and global variables) `pub` decides cross-unit visibility; top-level functions and globals not
marked `pub` belong to this unit only. Inherent methods inside an `impl` are **private by
default** — they do not enter the `.h`, the definition is emitted `static`, and a cross-unit
call is an error; only `pub` makes them public. `pub` is allowed only on inherent `impl`
methods of a `pub struct` in a `.h.ct` unit, and writing `pub` on a trait impl method is a hard
error ([language-spec §4.60](language-spec.en.md), Phase 42). A unit-private helper can be
either an inherent method without `pub` or a `static` free function in a `.ct` file.

### Unit directory = namespace

If a unit declares a file-level namespace, it must sit in the directory of the same name: a unit
with `namespace a::b;` lives at `<package root>/a/b/`.

```text
acme/
├── ct.pkg
├── acme/
│   ├── Uart.h.ct        # namespace acme;
│   └── uart.m.ct        # namespace acme;
└── examples/
    └── main.ct          # import acme::Uart;  无 namespace，不受目录规则约束
```

- This is existing compiler semantics (D13 option A: validate only, never infer). With
  `--ns-root <package root>`, `ct build` checks the directory of every input unit that declares
  a namespace and reports `namespace 'a::b' does not match the directory '...'` on a mismatch.
- Without `--ns-root` this check is skipped; `--ns-root` checks only the units under that root
  (files outside the root are silently skipped), so a self-check passes the package root and
  hands in every unit of the package.
- Units without a `namespace` declaration are not bound by the directory rule (`C` mapping
  units and `.m.ct` shims mostly fall into this class); their location is decided only by the
  resolution path of `import a::b::Unit`. Adding a namespace to such a unit changes its exported
  symbols and is a breaking change.

## 2. The keys of `ct.pkg`

A line-oriented manifest: `key = value`, `#` starts a comment, `dep` may repeat, unknown keys
are **ignored** (forward compatibility).

| Key | Required | Meaning |
| --- | --- | --- |
| `name` | yes | Package name, see §3 |
| `publisher` | yes since S1 | Publisher; with `name` it forms `<publisher>/<name>`, the first segment of the store path; `local` is a reserved word |
| `ns-root` | yes since S1 | The unit-tree root inside the package (relative to the package root, no `..`, the directory must exist); `-I` points at `<version directory>/<ns-root>` |
| `version` | yes | `x.y.z` (the tool parses only the first three numbers; pre-release / build metadata are not included) |
| `dep` | no, may repeat | Dependency, `name` or `name@range`; the format is the same as Phase 8 |
| `c-boundary` | no | `strict` \| `allow`: the C-boundary policy of this package's units. **A missing key means strict** (since v1.2 there is no old-package allow window); a project migrating from a v1 lock gets `allow` written once by `ct migrate`, and an explicit key is never rewritten |
| `leaks` | no | `warn` \| `error`: the level of this package's leak diagnostics and of the direct-cycle warning on `Box<X>` fields (v0.82.0, D-012). Defaults to `warn`; `error` makes `ct build` / `ct compile` fail; unrelated to `c-boundary` |
| `cflags` | no | Extra compile options when a consumer compiles this package; `ct install` folds them into the command it prints |
| `ldflags` | no | Link options (e.g. `-lm` for a C-mapping package), same as above |
| `requires` | no | A constraint on the compiler version; **`ct get` / `ct install` fail when it is not met**, and only `--force` downgrades that to a warning |
| `licence` | no | Licence identifier (SPDX style, e.g. `MIT`). **Convention only, the tool does not parse it** |

Since S1, `publisher` + `ns-root` are the mandatory identity of the store and lock v2; writing
`ns-root` is no longer silently ignored.
**After S7**: `publisher` / `ns-root` are mandatory identity; a missing one fails directly and
no longer falls back to `vendor/`; missing just one, or `publisher = local`, or an absolute
`ns-root` / one containing `..` / one whose directory does not exist, is a hard error.

A package's `.ct` files do not write `#include <stdio.h>`: the compiler **adds the header for
direct calls** to the `printf` family (language spec §4.67); for symbols outside that set such
as `syslog`/`open`, use a `.m.ct` mapping or declare them in a shim.

`c-boundary` is read by `ct build` / `ct pkg check`: under `strict`, the package's `.ct/.h.ct`
may not `#include` directly, may not use `#ct-raw`/`extern`/function-like macros, and the exit
is `<base>.shim.h` or `.m.ct`; `allow` keeps the old behaviour.
**Since v1.2 a missing key means strict**: a new package writing `c-boundary = strict` is making
an explicit declaration, and an old package gets `c-boundary = allow` automatically during
`ct migrate` (see language spec §4.66 and §8 of this document).

**The package root covers the subtree (D-032).** `c-boundary` and `leaks` share one scope: walk
**up** from the unit's directory to the nearest `ct.pkg`; that manifest is the package root of
the unit's package and its keys apply to the whole subtree; the upward search stops at the
unit's **owning root** (the `-I` root or the built-in-layer root) and never crosses it or walks
to the filesystem root. When a subdirectory carries its own `ct.pkg`, **the nearest one wins**
and the parent's keys do not spill into the subpackage; when no manifest or key is found,
`c-boundary` is strict and `leaks` is warn. The built-in layer's `lib/core/ct.pkg` therefore
covers the whole subtree including `utf16/`; `selfhost/ct-ast/ct.pkg` and `lib/core/ct.pkg` are
the only two explicit `allow`s in the repository, not path special cases. The consumer default
is still strict ([D-032（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-032.md), [language-spec §4.66](language-spec.en.md)).

`leaks` is read by `ct build` / `ct compile` / `ct check` and resolved from the same source as
`c-boundary` (D-032; package root covers the subtree, parent keys do not spill; language spec
§4.72): under `error`, this package's `potential leak` diagnostics and the direct-cycle warning
on `Box<X>` fields become build failures, exiting before any `.c` is written; a missing key, an
unknown value and old packages stay on `warn`. It does not change `c-boundary`, nor the
semantics of `--debug-leaks`.

`cflags` / `ldflags` / `requires` are read by `ct install`; `install` joins every package's
`cflags` / `ldflags` into **one** `ct build` command and fails directly on an unsatisfied
`requires` (`ct install --force` continues and prints the reason to stderr). `requires` is also
checked in `ct get`, and **before `ct.lock` is written**: when unsatisfied, this `get` fails and
not one byte of the existing `ct.lock` changes (`ct get --force` continues with a warning).

## 3. Naming and dependency version ranges

- Package name: `[a-z0-9][a-z0-9-]*` (lower-case letters, digits, hyphens; must not start with a
  hyphen).
- Source naming inside the package follows
  [language-spec §5.1](language-spec.en.md): functions / methods are `snake_case` starting
  with an action verb, types are `PascalCase`, no lower camel case anywhere; direct libc
  mappings (`printf` and friends) keep their original names. The naming criteria for a package
  API (no host repetition, abbreviation admission, mathematical notation) are in
  [package-coding-conventions CG-1](package-coding-conventions.en.md#1-naming).
- A `dep` range uses the Phase 8 subset: `^x.y.z`, `~x.y.z`, `>=` / `>` / `<` / `<=` / `=`, a
  bare version (exact) or `*`, with space-separated clauses meaning AND. Omitting the range or
  writing `*` takes the latest version; an explicit range uses MVS (the lowest version that
  satisfies it).

## 4. Consuming

An official package has the identity `publisher = ct` and the canonical name `ct/std` (lock
lines and store paths are both `ct/<name>`). This build **has no built-in official pin table**
and resolves no external package by name; every source must be given explicitly.

Resolution rules (the pin part of [D-010（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-010.md) was removed from this
build):

| Input | Resolution |
| --- | --- |
| bare name `std` | **hard error**: no resolver; the diagnostic points at a git URL, a local directory, or an explicit index |
| `ct/<name>` | needs an explicit index (`--index` / `CT_INDEX`); absent, it is a hard error |
| `<pub>/<name>` | requires an index / URL / local directory; a missing index is a hard error |
| an explicit URL / local directory | direct |

A named package must be written `publisher/<name>`, even when the name is unique;
`CT_REGISTRY` is no longer a fallback path for bare names.
The index is six whitespace-separated fields of plain text per line:

```text
name version publisher git-url tag sha256:<64 hex>
```

An old five-field line (`name version git-url tag sha256:<hex>`, without `publisher`) is a
**per-line hard error**: a request that hits one fails and suggests the six-field form, while
the other six-field lines in the index are unaffected (contract v1, item 5 of
[D-014（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-014.md)); the generator side has stopped producing them. Fields and
the trust model are in [ct-pkg-index](ct-pkg-index.en.md).

The digest is computed with the same algorithm as `ct.lock` (sort by path, then feed every
file's relative path and content into a single SHA-256 stream). Locally, `CT_INDEX=<file>` or
`--index <file>` points at any plain-text index. The full contract for the consumer and the
publisher side (`package.sh`) is in
[ct-pkg-get-contract（中文）](planning/ct-pkg-get-contract.md).

### 4.1 Trust model: explicit index / URL, no built-in strong check

| Source | Trust source | Verification | Failure behaviour |
| --- | --- | --- | --- |
| Named package `ct/<name>`, `<pub>/<name>` | The index / URL / local directory the caller explicitly supplied | Compare the index line's `tag` + `sha256` with the fetched content; the index itself is **unsigned** | An unreadable index, a missing line or a digest mismatch is a hard error; a missing index never falls back to a bare name |
| Explicit URL / local directory | The address the caller wrote | Fetch directly and let `ct.lock` pin the digest | An unreachable address or digest mismatch is a hard error |

- **No built-in pin strong check**: this build carries no official version, tag or digest; for a
  stronger guarantee use an explicit URL and let `ct.lock` pin the digest.
- **An index is only a convenience**: it centralises the `name → url/tag/sha256` mapping and
  provides no publisher identity signature. The trust boundary is "the index file you chose +
  the `<publisher>/<name>` you wrote explicitly".

```sh
ct get --index <file> ct/std@0.20.0   # named package: explicit index
ct get --refresh <spec>               # discard the git cache and fetch again
ct get <pub>/<name>@<range>           # qualified publisher + --index/CT_INDEX
ct get <git-url>                      # give the source directly
ct get ./path                         # a local directory lands by manifest publisher/ns-root
ct verify [--strict]         # 离线：v2 校验 store、v1 校验 vendor；--strict 拒绝 dir/v1
ct install                   # 离线：校验摘要与依赖覆盖，打印带 store ns-root 的 ct build 命令
ct migrate                   # 离线：把 vendor/ 搬进 store，重写 v2 lock（保留版本/发布方）
ct update                    # 离线：v2 校验 store 并保留钉住的版本；迁移旧 std/std 身份
ct index verify ./index      # 只读：逐行校验索引；不联网、不写 store/lock
ct index verify ./index --json   # 同一判定，CI 可解析（退出码 0/1/2）
```

An index line has **six fields**: `name version publisher git-url tag sha256:<64 lowercase
hex>`.
**An old five-field line is a per-line hard error** (item 5 of [D-014（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-014.md)):
when `ct get`'s request resolution hits one it fails
(`index row for '<spec> <version>' is legacy (five fields); a six-field row is required`),
while six-field lines in the same file keep working; `ct index verify` scans the whole index and
reports the line number and category per line
(`legacy-five-field` / `field-count` / `identity` / `tag-version` / `digest` / `duplicate`).
Publishing prerequisite: the index repository clears the old lines first, then the `ct` with the
hard error ships.

When `ct update` meets the old official identity `std/std`, it reports an error and does not
rewrite it (this build has no pin target to resolve); `ct verify` only warns
`legacy publisher 'std'` for the old identity and does not fail. `ct install` / `ct build` never
rewrite the lock.

`ct verify` only verifies digests and **does not read `ct.pkg`**; whether the manifest's `dep`
entries are covered by `ct.lock` is decided by `ct install` (a missing dependency reports
`dependency '<spec>' is not satisfied by ct.lock`).
By default `ct get` prints `requested`, `resolved`, `source` (a single `url@<package version>`),
`tag`, `commit`, `store`, `digest` and `action` per package; `-q` / `--quiet` prints one line
`name version url@version` per package; `--json` outputs `requested`, `packages[]` and
`summary`, with each package also carrying `"spec":"<url>@<version>"`.

`ct get` resolves one spec at a time but keeps the other lines in `ct.lock` that were not
re-resolved; fetching the same package again only replaces that package's line and never
duplicates it. Fetching a new package therefore does not lose previously pinned versions, and a
later `ct update` still resolves by the commit in the lock.
`ct get` may use git — it is the **only** subprocess call in the package-management path;
`ct update` / `ct verify` / `ct install` use zero network and zero subprocesses. On the compiler
side `ct compile` / `ct build --emit-c` use zero network and zero subprocesses, but the default
form of `ct build` forks a subprocess through `$CC` to link (`--cc` > `$CC` > `cc`).

**A git failure is diagnosable and recoverable (PKG-23).** When `git clone` / `git fetch` /
`git checkout` fails, `ct get` first prints `ctc: git fetch of '<url>' failed` (likewise for
clone/checkout), then the last 8 lines of git stderr (redacted: userinfo in the URL becomes
`***`), then classifies it and gives an action:
`network/proxy unreachable` (retry, check `https_proxy`/`ALL_PROXY` and DNS),
`authentication/permission denied` (check credentials/SSH keys; git does not prompt,
`GIT_TERMINAL_PROMPT=0`), `remote tag/object missing` (the pin/tag is not on the remote — check
the pin/tag or publish it), `package cache is corrupt` (it gives the cache path and
`rm -rf '<cache>'`, or `ct get --refresh <spec>`), and an unclassified catch-all. `--refresh`
discards the cache and re-clones only for that call; a normal cache is unaffected; the success
path and the v2 lock line are unchanged. The failure still happens before `ct.lock` is written,
so the old lock stays byte-identical (no half-written line). The git subprocess has a bounded
timeout (`CT_GIT_TIMEOUT`, default 180s; plus `http.lowSpeedTime=60`) and
`GIT_TERMINAL_PROMPT=0` (CI-9); wrapping the probe in an extra `timeout` is still recommended.

## 5. C ABI static libraries (`ct build --lib`)

A package author can turn the C-compatible `pub` functions of a root `.h.ct` into a static
library for a pure C project to link directly:

```sh
ct build --lib mylib.h.ct --outdir .ctbuild
# .ctbuild/mylib.abi.h
# .ctbuild/libmylib.a
cc -I .ctbuild consumer.c .ctbuild/libmylib.a -o consumer
```

- Only `pub` functions that are **defined in the root `.h.ct`** and whose signature contains
  only C scalars / `void` / pointers / array parameters (decayed) / function pointers enter the
  export surface; by-value structs, trait values, `Vec`/`Map`/`Option`/`Result`/`Str` and `own`
  are all hard errors.
- Generic templates are not exported and get `L39-1w`; `main`, `pub` globals and `.m.ct` with a
  C shim in the root unit get `L39-3/4/5` respectively; the `pub` of imported units only get the
  `L39-6` summary and do not enter the ABI.
- `ref` / `out` parameters are ordinary pointers in the C ABI: `pub int bump(ref int x)` is
  emitted as `int bump(int *);`, and a C consumer passes `&value` directly. The "caller
  initialises / every path assigns" rules of `out` are Ct source-level checks; the C side only
  sees `T *` and cannot distinguish `ref` from `out` in the ABI header, so the contract rests on
  the package documentation and function comments.
- The archive also contains **internal symbols** such as `Str_*` and vtables; the `nm -g`
  surface ⊋ the export surface, and **only the declarations in `.abi.h` are the ABI**. Do not
  treat `nm` output as a public contract.
- `Box<T>` (v0-PH-81) is a compiler-generated nominal handle, not a C ABI type: the export
  surface allows only C scalars / `void` / pointers / array parameters / function pointers, and
  a by-value `Box<T>` is rejected like a by-value struct. A C consumer sees `T *` / a plain
  struct; the 16-byte handle and 8-byte header are Ct-internal layout (a golden assertion) and no
  cross-compiler ABI is promised. Cross-unit `Box<T>` in `ct build` is unsupported in v0.81.0;
  do not write `Box<T>` in an export signature.
- Non-`pub` top-level functions/globals are `static` under `--lib`; exported definitions get
  `visibility("default")` and the rest are compiled with `-fvisibility=hidden`.
- Not done: by-value structs / `pub` globals / generic functions / dylibs / MSVC; these are the
  open items T39-1–T39-3 (see §7 of the
  [phase39 card（中文）](phases/v0-PH-39/card.md)).

### 5.1 Why the archive is full: contract surface vs self-consumption

A `--lib` archive is an **ABI contract surface**: the compiler emits **every** unit loaded by
this build (including the built-in `Vec` / `Option` / `Result` / `Str` / `String` / `U16Str` /
`U16String` layers), every `pub` definition, and every instance and vtable, **without pruning
by the library's internal call graph**. The same `libX.a` has the same symbol surface for every
consumer; even if the library only calls `String.println()` internally, the archive still
contains the full `String` / `Str` / `U16String` symbols. This is deliberate: a consumer may
call the library's exported types and methods at another time, from another repository, so the
contract cannot depend on one build's call graph.

By contrast, **self-consumption products** are pruned to what is reachable from the entry point:

| Product | Use | Contents |
| --- | --- | --- |
| Default `ct build` executable / intermediate C in `.ctbuild/` | Run it yourself | Reachable runtime definitions only; `String.c` for `hello_str` omits methods it never calls |
| `ct build --emit-c=multi/single` | Inspect / compile it yourself | Same; `single` folds the pruned runtime into one `.c` |
| `ct build --lib` + `.abi.h` | Third-party linking | **Full contract surface**, never pruned; size optimisation belongs to the consumer's link step |

Therefore:

- Do not use `--emit-c` output as a library ABI. Its symbols may appear or disappear as the
  entry point changes; use `--lib` when you need a stable surface.
- Do not treat "many symbols" in `nm` as a defect. The `nm -g` surface of `--lib` ⊋ the export
  surface, and only `.abi.h` is the ABI (see the bullet above).
- To shrink the final program, add `-ffunction-sections -fdata-sections -Wl,--gc-sections`
  (ELF) or `-Wl,-dead_strip` (macOS) on the **consumer** side; do not ask the library author to
  shrink the archive.
- Authority: [D-038（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-038.md) §2.5.

## 6. Common failures

| Symptom | Cause | Action |
| --- | --- | --- |
| `cannot read '<dir>/ct.pkg'` | Missing manifest, or empty `name` / `version` | Add the key; a value may not be blank |
| `... does not satisfy '<range>'` | Version outside the range | Change the `dep` range or release a new version |
| `no tag of '<name>' satisfies '<range>'` | The git source has no matching tag | Handle it in the package repository; this repository does not restate the release steps |
| `digest ... does not match ct.lock` | `vendor/` was modified or the lock is stale | Re-run `ct get` / `ct update` |
| an error on `requires 'ct >= …'` | The compiler is too old | Upgrade the compiler; if you really must continue, use `ct get --force` / `ct install --force` |
| The index cannot be read | Wrong `--index` / `CT_INDEX` path | Check the path; without an index a bare name cannot resolve |
| `git fetch ... failed` + `network/proxy unreachable` | Network, DNS or proxy unreachable | Retry; check `https_proxy` / `ALL_PROXY` / DNS; `CT_GIT_TIMEOUT` adjusts the timeout |
| `... authentication/permission denied` | Credentials, token or SSH key unavailable | Use valid credentials; git runs with `GIT_TERMINAL_PROMPT=0` and will not prompt |
| `... remote tag/object missing` | The remote lacks the tag/object named by the index or URL | Check the tag or publish it first; for an explicit version use `ct get --index <file> ct/std@0.20.0` |
| `... package cache is corrupt` | The cached `.git` is corrupt or the origin differs | `rm -rf '<cache>'` and retry, or `ct get --refresh <spec>` |

## 7. Current contract and pitfalls (read before changing the contract)

> This section records the **real behaviour of `ct v0.88.1`** (re-checked 2026-11-21); the D-032
> package-root wording was added on 2026-11-28 against v1.2.0, and the other items were not
> re-measured. The mechanism's origin is the
> [proposal（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-pkg-shared-store.md) and the
> [requirements finalisation（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ct-pkg-shared-store-requirements.md); differences
> in earlier versions hold only during the §8 compatibility window.

### 7.1 `ns-root` replaces "package root = unit root"

- The package root is still the repository root (holding `ct.pkg`), while the unit-tree root is
  declared by `ns-root`; `ns-root` must be relative to the package root, contain no `..`, and
  name an existing directory.
- `import a::b::U` under `-I <store>/<pkg>/<ver>/<ns-root>` looks for `<ns-root>/a/b/U.h.ct`;
  directory names must still match the first namespace segment.
- The old "package root = unit root" holds only during the §8 compatibility window and is no
  longer the contract for new packages.

### 7.2 Packages whose units live in `src/` can now be consumed directly

For example fsguard with `ns-root = src`: after `ct get`, `ct build` adds the store's
`-I …/src` automatically and a consumer no longer writes the include root by hand; `ct install`
prints the same directory. An old project that still puts units at the package root works only
through the v1 compatibility path in §8.

### 7.3 The `-I` form of `ct install`, and no import validation

- v2 lock: `-I $CT_HOME/pkg/<publisher>/<name>/<version>/<ns-root>` (the last segment is omitted
  when `ns-root = .`).
- It does exactly three things: verify store digests, verify that `dep` is covered by the lock,
  and join `cflags`/`ldflags`. When the lock carries a `dir` line, the printed build command
  includes `--allow-dev-override` (SH-176: a live local tree needs the explicit opt-in, or the
  printed command cannot run).
- **It does not resolve imports**: when a unit inside a package is missing it still returns
  `rc=0`. `ct install` exiting 0 ≠ the consumer can compile.

### 7.4 `namespace` and `ns-root`

- Since S1 `ns-root` is a mandatory manifest key: the store's `-I` points at
  `<version directory>/<ns-root>`, and `ct pkg check` validates the relative path, the absence
  of `..` and the existence of the directory.
- The old **`namespace = <first segment>`** is still read by the compiler
  (`Module.h.ct` `ct_rel_cands`) and kept as a compatibility key; new packages must not write
  it, and the two are opposite in meaning: `namespace` strips the first import segment while
  `ns-root` adds a prefix to the root directory.
- `ct build --ns-root <dir>` is still an independent per-unit directory check, unrelated to the
  manifest key.

### 7.5 Shared store and building (S1/S2)

- Store: `$CT_HOME/pkg/<publisher>/<name>/<version>/` (`CT_HOME` defaults to `$HOME/.ct`);
  reinstalling the same version is a no-op when the digest is the same and a hard error without
  overwriting when it differs; directories of different versions coexist.
- A v2 lock line has seven fields
  `<pub>/<name> <version> <type> <locator> <commit|-> <ns-root> <sha256:…>`; since S7 `vendor/`
  is no longer written; migrating an old project is §8.
- **`ct build` reads `./ct.lock` by default**: a v2 git line is checked against its 7th-field
  store tree digest first (a mismatch reports `does not match ct.lock`, even without
  `--locked`) and then gets `-I $CT_HOME/pkg/<pkg>/<ver>/<ns-root>` added automatically. A
  v2 `dir` line is a live local tree: it is refused by default and needs the explicit
  `--allow-dev-override` opt-in, which also prints
  `note: '<pkg>' resolves to the local directory (dev override)` on stderr. A user's explicit
  `-I` still applies and is ordered first; duplicate roots are de-duplicated by the existing
  import rules.
- `ct build --locked`: a missing store reports `is not installed`, a digest mismatch reports
  `does not match ct.lock`, and there is no fallback; a `dir` line is re-hashed from the
  actual local tree and compared with the lock (mismatch, or a missing `sha256v2:` digest,
  is red); no lock or a v1 lock also fails directly; `--locked` and `--allow-dev-override`
  are mutually exclusive.
- Without a `ct.lock` there is no fallback to `vendor/` any more; an old project runs
  `ct migrate` first, see §8.
- `ct get` merging the lock and `ct verify` de-duplicate by the **full `<publisher>/<name>`
  identity**: one line per identity, and the same name under different publishers (e.g.
  `a/hello`, `b/hello`) may coexist as two lines; when `ct build` reads the lock it still
  requires a single line per bare package name inside the dependency graph (whatever the
  publisher) → `package '<name>' is required twice: a/<name> and b/<name>`.
- `ct verify`: it checks the path the build actually adds as `-I` -- a v2 git line checks
  the store version directory and its 7th-field digest; a `dir` line hashes the local tree
  (the same path the build uses, including the `ns-root` subdirectory existence) instead of
  a store copy the build never reads. Missing reports `is not installed` /
  `is not a directory` and a mismatch reports `does not match ct.lock`. `--strict` rejects
  any `dir` line or v1 lock.
- `ct migrate`: reads the v1 lock and `vendor/<name>`, writes each tree into the store (the
  digest must match the lock) and rewrites a seven-field v2 lock; afterwards
  `mv vendor /tmp/v && ct build main.ct -o build` no longer needs vendor. A migrated line is the
  store-backed `git - -` (v1 did not record the URL; an existing commit is kept).
- For v2, `ct update` is an **offline pin audit**: verify the store, require every direct
  dependency of `ct.pkg` to be covered by the lock, and write the pinned v2 lines back
  unchanged; it never invents a new version without a network. A missing dependency reports
  `is not satisfied by ct.lock`.
- Boundary: a package repository's `publisher` / `ns-root` / tag declarations belong to that
  package repository and to no phase of this one. S7 has removed the vendor path; cache keys
  still use the bare package name (PKG-5).
- Item-by-item defects are in
  [PKG-3 … PKG-8（中文）](../issues/packages/pkg-3-unknown-keys-silently-ignored.md).

#### 7.6 Slices `T[]` do not cross the package boundary (v0-PH-79)

A slice is a `{ptr,len}` borrow view and is allowed only in parameters, local variables,
expression temporaries and return values; it **cannot** be a struct field, a global, an
interface value, a `Box<T>`, an `Option`/`Result`, a container element, a generic argument or a
closure capture, and therefore never appears in a `--lib` ABI header. To pass read-only data
across packages, pass `String`/`Str` (v0-PH-80), or: at the C boundary use
`(const T *data, size_t len)`; inside a package pass `T[]` directly and let the caller keep the
backing storage alive. A `T a[]` parameter / uninitialised declaration warns (a hard error in
v1), and new code writes `T[]` (a view) or `T a[N]` (an array).

## 8. v1 migration: `ct migrate`

S7 has removed `vendor/` reads and writes; v1 locks and lock-less vendor projects no longer
build. The only remaining bridge is `ct migrate`: it reads the old `vendor/<name>` tree,
verifies the digest, writes it into the shared store and rewrites `ct.lock` as v2.

```sh
ct migrate                  # 读取 v1 + vendor/，写入 store 与 v2 lock
mv vendor /tmp/v            # 迁移后可移走
ct build main.ct -o build   # 从 store 取包
```

Since v1.2 `ct migrate` does one more thing: if the project's own `ct.pkg` has no `c-boundary`
key, it writes `c-boundary = allow` so an old project keeps its previous C usage under the
global strict default; a project that already has the key (any value) is not rewritten. When
migration fails (missing `publisher` / `ns-root`, a digest mismatch, a missing vendor item),
`ct migrate` returns non-zero and never treats the old directory as a success. On a v1 lock,
`ct build` / `install` / `verify` / `update` all fail directly and suggest
`run 'ct migrate'`; `ct get` also refuses to append v2 lines to a v1 lock.
