# Distribution artefact: `ct-linux-x64.tar.gz`

> English · [中文](dist.md)

> Chinese is normative. This English mirror is informative only; where the two differ,
> the Chinese text wins.
>
> Artefact format since v0-PH-83 · **current version 1.2.6** · contract [§4.4（中文）](planning/ct-pkg-get-contract.md), item 6 of [D-014（中文）](decisions/D-014.md)

Every MINOR release ships one Linux x64 artefact, used by the `ct-pkg/index` CI and by users who
pin a version without installing from source. The artefact **is not committed to git**
(`dist/` is in `.gitignore`); at release time it is uploaded to the stable URL of the GitHub
Release.

## Contents

- [1. Artefacts](#1-artefacts)
- [2. Building](#2-building)
- [3. Verifying a Linux binary on a non-Linux host](#3-verifying-a-linux-binary-on-a-non-linux-host)
- [4. Acceptance (E83-6)](#4-acceptance-e83-6)
- [5. Known boundaries](#5-known-boundaries)
- [6. Accepted residuals (installer)](#6-accepted-residuals-installer)

## 1. Artefacts

```text
ct-linux-x64.tar.gz           # contains ct, the ctc -> ct symlink, LICENSE, LICENSE.EXCEPTION and lib/core/**
ct-linux-x64.tar.gz.sha256    # `<hex>  ct-linux-x64.tar.gz`; `sha256sum -c` verifies it
```

The two licence files travel with the binary (`LICENSE` is GPL-3.0-or-later, `LICENSE.EXCEPTION` is
the output exception), so redistributing `ct` does not require fetching them from the repository
(PKG-17/FR-22). The built-in layer `lib/core/**` has one line per file; its file count equals
`find lib/core -type f | wc -l` in the repository (currently 13).

```console
$ tar -tzf dist/ct-linux-x64.tar.gz
ct
ctc
LICENSE
LICENSE.EXCEPTION
lib/core/Box.h.ct
...
$ tar -xzf dist/ct-linux-x64.tar.gz -C /tmp/ct-dist
$ /tmp/ct-dist/ct -v
ct v1.2.6
```

The version string comes from `CTC_VERSION` in `selfhost/ct-ast/main.ct` (currently `1.2.6`) and
changes with the release; the `v1.2.6` in the examples is only the current value, not a fixed
contract. **The concrete hex of `.sha256` is not written into the document**:
`selfhost/make-dist.sh` regenerates it on every release, and the final
`dist/ct-linux-x64.tar.gz.sha256` plus the Release asset are authoritative; this document gives
only the `<hex>` placeholder and the verification method, and does not copy a digest that would
go stale.

The install shape follows the single-entry convention: put `ct` into `~/.local/bin`; `ctc` is a
compatibility alias for the same binary (`ln -s ct ctc`; the tarball already contains a
symlink). It is **not** a multi-file runtime and has no dynamic dependencies.

Stable URLs (after release):

```text
https://github.com/samxxu/ct-lang/releases/download/v<MAJOR>.<MINOR>.<PATCH>/ct-linux-x64.tar.gz
https://github.com/samxxu/ct-lang/releases/download/v<MAJOR>.<MINOR>.<PATCH>/ct-linux-x64.tar.gz.sha256
```

The index CI verifies sha256 when pinning a version, then `tar -xzf` to get `ct`; do not
`curl | sh` an unverified binary.

### Tags are not releases

- **A tag is only a pointer**: pushing `vX.Y.Z` runs the build/preflight, but does not imply a
  GitHub Release.
- **`v1.2.1` and `v1.2.2` have a Release**; `v1.2.2` is the installer-upgrade hotfix
  exception, and later patch versions are tag-only by default. A stable URL exists only when the
  matching Release does.
- The release workflow's `publish` job is gated by the `PUBLISH_TAGS` repository variable
  (comma-separated, default `v1.2.1,v1.2.2`). Tags outside the list run build and smoke only;
  `publish` is skipped, so a missing signing key cannot make every tag push red.
- To publish a new version, append its tag to `PUBLISH_TAGS` (Settings → Variables) instead of
  hard-coding it in the workflow.
- The `v1.2.1` / `v1.2.2` flow itself is unchanged: environment approval, refuse-republish and
  `SHA256SUMS` upload all stay.

## 2. Building

The same four-stage bootstrap applies (L0 → L1 → L2 → ct-ast), with only the last step switched
to the Linux x86-64 target:

```console
# Linux 主机（权威路径；优先静态链接，缺静态 libc 时回退到宿主 glibc）
$ bash selfhost/make-dist.sh

# macOS 主机：zig cc 交叉编译到 static musl
$ ZIG=/path/to/zig bash selfhost/make-dist.sh --cross /path/to/zig
```

`make-dist.sh` prints `linkage`: `static` (Linux static) / `static musl` (zig cross) /
`dynamic (host glibc …)`. **glibc baseline**: a dynamic artefact runs only on the build machine's
glibc or newer; for maximum compatibility use zig's static musl. The artefact name is fixed as
`ct-linux-x64.tar.gz`, and the version comes from `CTC_VERSION` in `selfhost/ct-ast/main.ct`.

After the build, `make-dist.sh` runs one smoke test: when the host is Linux it runs `./ct -v`
directly; otherwise it calls `selfhost/run-linux-binary.sh` (see §3). When neither is available
it prints `smoke: UNVERIFIED` and does **not** claim success.

## 3. Verifying a Linux binary on a non-Linux host

`selfhost/run-linux-binary.sh` uses QEMU to boot a minimal Linux (Alpine kernel + static busybox
and a one-shot initramfs), puts the binary inside, executes it and forwards stdout and the exit
code. The assets are not in git; they live in `.temp/ph83/linux/` (or the directory named by
`CT_LINUX_ASSETS`):

```console
$ mkdir -p .temp/ph83/linux
$ curl -fsSL https://dl-cdn.alpinelinux.org/alpine/v3.20/releases/x86_64/netboot/vmlinuz-virt \
    -o .temp/ph83/linux/vmlinuz
$ curl -fsSL https://busybox.net/downloads/binaries/1.35.0-x86_64-linux-musl/busybox \
    -o .temp/ph83/linux/busybox

$ sh selfhost/run-linux-binary.sh dist-ct/ct -v
ct v1.2.6
```

It needs `qemu-system-x86_64`, `cpio` and `gzip`; if any is missing the script exits 77 (skip)
and does not fake success. This is the path the repository uses on macOS to verify S83d: a zig
cross build, then QEMU boots Linux and runs `ct -v`.

## 4. Acceptance (E83-6)

```console
$ sh test/ast/p83_dist.sh --require
ok   sha256sum -c accepts the artefact
ok   sha256 matches <hex>
ok   the tarball contains ct, ctc, 2 licences and 13 lib/core files
ok   unpacked ct is executable
ok   unpacked ctc is the ct symlink
ok   ELF 64-bit x86-64 (...)
ok   unpacked ct -v prints 'ct v1.2.6'
p83_dist: OK
```

`--require` is the strict mode used for closing a card or recording a release: it fails when the
artefact is missing or cannot run on Linux. The regular `check-ast` wiring does not pass
`--require` and reports `skip` (77) on CI without a `dist/`, so "no artefact" is never recorded
as success.

## 5. Known boundaries

| Item | Current state |
| --- | --- |
| Platform | Only `linux-x64` is shipped (the minimal artefact of item 6 of D-014); macOS / Windows artefacts are outside the v0-PH-83 scope |
| Built-in layer | `lib/core/**` ships with the artefact; `ct` looks only for a sibling `lib/core`, with no install manifest or multi-prefix search. An explicit `CT_CORE_DIR` does **not** have to be named `lib/core` (SH-125 F2: the layer is identified by where the lookup found it, not by the directory name); a missing directory is still a hard error |
| Reproducible | No bit-for-bit reproduction: tar mtime/uid are not normalised, and the zig version affects the artefact too; a release pins that one artefact by `.sha256` |
| Revocation | There is no signing/pin infrastructure (item 6 of D-014); only sha256 + a stable URL |
| Upload | This card does not push and does not tag; the artefact is generated and verified in the local `dist/`, and the upload is performed by the release action |

## 6. Accepted residuals (installer)

The full threat model and the eight dispositions are in
[security/threat-model.md（中文）](security/threat-model.md) section 2; this table records only the
items that touch the installer and the artefact:

| Residual | Status | Condition |
| --- | --- | --- |
| TOCTOU between the check and `rm`/write | accepted | A POSIX shell has no `O_NOFOLLOW`; the installer shrinks the window and pins directories with `cd -P`, and does not claim atomicity |
| `$top` is a symlink | fixed | Resolved once to its physical path, with G10 regression; still bounded by the TOCTOU window above |
| `PATH` inheritance | accepted | The installer resolves `cc`/`tar`/`curl` through the caller's `PATH`; CI or privileged installs use a clean `PATH` or absolute paths |
| post-link injection | accepted | The install tree is user-writable; whoever can write it already owns the user, and swapping the output directory between compile and archive is the same boundary |
| root install write-through | accepted | Install only from a trusted source tree; the shared prefix's parent must be root-controlled; the installer is not a privilege-escalation tool |
