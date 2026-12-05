/*
 * Pkg.shim.h - the raw C rotate helper used by PkgStore's SHA-256.
 *
 * SH-126 B1: the SHA code moved to `PkgStore.h.ct`; the shim keeps its old
 * base name because shims are copied by base name and `Pkg` is still the
 * facade unit in the same build.
 *
 * D-032 M2: the unit's system includes live in Pkg.h.ct now; the package root
 * `selfhost/ct-ast/ct.pkg` is allow. Macros do not cross a unit boundary and a
 * function-like macro cannot sit in a `.ct` / `.m.ct`, so the SHA-256 rotate
 * helper stays on this boundary. `ct build` copies the shim next to the
 * emitted `.c`/`.h`.
 */
#define CT_ROR(x, n) (((x) >> (n)) | ((x) << (32 - (n))))
