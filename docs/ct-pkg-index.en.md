# The ct-pkg index: fields, resolution and the trust boundary

> English · [中文](ct-pkg-index.md)

> Chinese is normative. This English mirror is informative only; where the two differ,
> the Chinese text wins.
>
> Describes **what the `index` file of `ct-pkg/index` currently looks like**, how the consumer
> side resolves it, and which parts are target shapes. The difference between this document and
> [proposals/ct-pkg-index-proposal.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-pkg-index-proposal.md): the proposal
> is a **target shape awaiting acceptance by the target group**, not the current state; the
> current state is governed by this document and
> [ct-pkg-get-contract（中文）](planning/ct-pkg-get-contract.md).
> Checked against: `ct` 0.77.1 (2026-11-20).
>
> **Gate policy (2026-12-02):** this repository's `packages` gate is offline and runs only the
> in-repo fixtures under `test/pkg/run.sh`; `ct-pkg/index`, `ct get` and `hal-posix` are no longer
> hard prerequisites for CI or releases. This document describes the index format and consumer
> semantics only; it does not mean this repository's CI depends on an external index.

## 1. What it is

`index` is a plain-text, whitespace-separated manifest with **one line per version**; the same
package may have several lines. The consumer side takes the lowest satisfying version (MVS) for
a version range; with no range / `*` it takes the highest version.

The index is **not** a package manifest (`ct.pkg`) and is not published with the package; it is
a build artefact of the `ct-pkg/index` repository.

## 2. Two line forms (currently coexisting)

| Form | Fields | Current status |
| --- | --- | --- |
| **Six fields** (current) | `name version publisher git-url tag sha256:<hex>` | Can land in the shared store; the external `std` example line is six fields (this repository no longer embeds it) |
| **Five fields** (old line) | `name version git-url tag sha256:<hex>` | A **per-line hard error** (item 5 of [D-014（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-014.md)): a request that hits one fails and is told to use six fields; the other six-field lines are unaffected |

Implementation status (v0.83.0): when `ct get`'s index lookup hits an old five-field line it is
a hard error (item 5 of [D-014（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-014.md)); `ct index verify` scans the whole
index read-only and reports old and bad lines per line (contract v1 §4.4,
[v0-PH-83（中文）](phases/v0-PH-83/card.md)). The generator side has stopped producing new
five-field lines; clearing the old lines in the index repository is a publishing prerequisite.

Measured field distribution of the current official index (when the network is available):

```sh
curl -fsSL https://raw.githubusercontent.com/ct-pkg/index/master/index \
  | awk 'NF{print NF}' | sort | uniq -c
```

The shape of an external `std` line (six fields, measured 2026-11-23; this repository does not
embed it, so a caller-supplied index must provide it):

```text
std 0.20.0 ct https://github.com/ct-pkg/std v0.20.0 sha256:60d2e7dd157facc775e80d45e6769c4f2bfe7273feed6af7ccba9676d8ae42a7
```

> Five fields / six fields are **not** a "current vs target" either-or: six fields is the
> current form and five fields is a legacy line still in the file. The "the current official
> index is five fields and six fields is the target" written in DOC-73 was superseded by the
> external alignment of v0-PH-77 (E77-8).

## 3. Resolution and the security boundary

| Layer | Trust source | Verification | Failure behaviour |
| --- | --- | --- | --- |
| Named package `ct/<name>`, `<pub>/<name>` | The index / URL / local directory the caller explicitly supplied | Compare the index line's `tag` + `sha256` with the fetched content; the index itself is **unsigned**; `ct index verify` can do a read-only structural check first | An unreadable index, a missing line or a digest mismatch is a hard error |
| Bare name `std` | No resolver | — | A hard error that points at a git URL, a local directory, or an explicit index |

- `--index <file>` / `CT_INDEX=<file>` are both **explicit** inputs; `ct` does not go online by
  default and does not clone the index automatically.
- This build has no built-in pin table; a named package must be written
  `<publisher>/<name>`, and every bare name gets a diagnostic.
- **Do not claim the index is trustworthy**: the six-field `publisher` is only an identity
  field, not a signature; signing has not landed, and a stronger guarantee uses an explicit URL
  with `ct.lock` pinning the digest.

## 4. Publish entry

- A package's tag / release / index line are handled by `tools/package.sh` and CI in the
  `ct-pkg/index` repository; a token is required.
- The publish script **is not in the `ct` binary**: `ct pkg check <dir>` is only a native
  read-only preflight (B′, see [ct-pkg](ct-pkg.en.md)), not a publish command.
- Consumers only read the index; the client does not scan organisations or automatically trust
  new packages.
- `ct index verify [<file>] [--json]` is a local read-only audit: no network, no store/lock
  writes; exit code 0 valid / 1 bad lines (per-line numbers) / 2 usage or unreadable. A single
  index `<file>` > `CT_INDEX` > `$CT_HOME/index/index`.

## 5. Current state vs proposal

| Item | Current state | Proposal (awaiting acceptance by the target group) |
| --- | --- | --- |
| Fields | Six fields current; an old five-field line is a per-line hard error (contract v1; implementation in PKG-13) | Six fields + recall rules + schema |
| Signing | **Not implemented**; the only strong check is the sha256 in a caller-supplied index line (this build has no built-in pin table) | `index.sig` / signed tags / protected commits |
| Generation | The index repository's `tools/package.sh` + CI | Scheduled scanning + allowlist + replayable generation |
| Client | Explicit `--index` / `CT_INDEX`; no network | Does not change "the client does not scan organisations" |

The target shape, six delivery items and acceptance boundary are in
[proposals/ct-pkg-index-proposal.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-pkg-index-proposal.md); before the
proposal is accepted and implemented, signing, automatic indexing or any format other than six
fields **must not** be written up as the current state.
