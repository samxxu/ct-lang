/*
 * Pkg.shim.h - the C-only surface of selfhost/ct-ast/pkg/PkgStore.type.ct.
 *
 * SH-126 B1: the SHA code moved to the PkgStore component; the shim keeps its
 * old base name because shims are copied by base name and `Pkg` is still the
 * facade unit in the same build.
 *
 * D-032 M2: the unit's system includes live in the .ct now; the package root
 * `selfhost/ct-ast/ct.pkg` is allow. Only a declaration a `.ct` cannot spell
 * belongs on this boundary. `ct build` copies the shim next to the emitted
 * `.c`/`.h`.
 *
 * SH-192: the SHA-256 rotate is no longer a function-like macro here. It is
 * the private `static inline` method PkgShaNs::ror32 in PkgStore.type.ct, so
 * the argument is evaluated once and every rotate count (including 0) is
 * defined. This shim is retained as the unit's C boundary for D-032's
 * three-shim inventory; it currently declares no C symbol.
 */
