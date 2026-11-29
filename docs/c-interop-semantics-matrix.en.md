# Appendix: C Interop Semantics Matrix (DOC-92)

> English · [中文](c-interop-semantics-matrix.md)

> Chinese is normative. This English mirror is informative only; where the two differ,
> the Chinese text wins.
>
> This is an appendix to [guide-for-c-programmers](guide-for-c-programmers.en.md) (split out
> under g4; the guide links it from §10). It is **not a parallel specification**: it only
> indexes and decides, and semantics remain governed by the section numbers in
> [language-spec](language-spec.en.md). The tier table in `stable-subset` does not change
> because of this matrix either; the matrix answers only "which boundary does this C
> semantic take".
>
> **The three boundary values**
>
> - **pass-through**: Ct accepts it and hands it to the C compiler unchanged; C decides the
>   semantics;
> - **strict forbidden**: `.ct` / `.h.ct` is a hard error under default strict; the exit is
>   `.m.ct`, a shim or `#ct-raw` (`#ct-raw` is legal only in `.m.ct` / `.shim.c`);
> - **shim**: must go through a hand-written C adapter layer; author obligations are in the
>   [C Shim contract](c-shim-contract.en.md).
>
> Evidence level: tests/probes prove "Ct currently behaves this way", not real-board
> behaviour; actual DMA transfer still belongs to
> [TEST-22（中文）](../issues/testing/test22-dma-real-transfer-hardware-gated.md).

## 1. Matrix

| Semantic item | Ct behaviour | Boundary (pass-through · strict forbidden · shim) | Authoritative section + evidence |
| --- | --- | --- | --- |
| Pointers and null pointers | A pointer is a first-class type; `0` is the null pointer constant; `NULL` is only an all-caps macro name and Ct does not define it; releasing `own p = 0` is guarded by `if (p)` | **pass-through** (pointers / `0`); `NULL` comes from system headers, is **forbidden** in strict `.ct`, and is supplied by a shim or by `0` | [§1.2](language-spec.en.md#12-compatibility-promise-no-longer-a-c-superset-since-v10), [§4.66](language-spec.en.md#466-c-boundary-c-boundary-and-shims-phase-65-ct-ast-only); [246_own_null](../test/ast/246_own_null/prog.ct), [17_param_array](../test/ast/17_param_array/prog.ct) |
| `const` / `volatile` | Type qualifiers are emitted unchanged; `volatile` is for MMIO; `const` only means "not written"; there is no extra alias or data-race check | **pass-through**; C and the target compiler own the semantics | [§4.23](language-spec.en.md#423-built-in-type-words-and-inline-ct-ast); [39_builtin_types](../test/ast/39_builtin_types/prog.ct), [56_header_compat](../test/ast/56_header_compat/prog.ct) |
| Arrays and pointer decay (`T a[]` deprecation) | `T a[N]` is a C array; `T[]` is a slice `{ptr,len}`; `T a[]` as a parameter / field / uninitialised declaration warns through v0.x and is a hard error from v1.0; `T a[] = { … }` remains an inferred-length array; `--lib`-exported array parameters decay to pointers | **pass-through** (`T a[N]`); the deprecated `T a[]` positions are **strict forbidden (from v1.0)**; shims use only `T *` / `T a[N]`, never `T[]` | [§4.69](language-spec.en.md#469-slices-t-phase-79-ct-ast-only), [§1.2](language-spec.en.md#12-compatibility-promise-no-longer-a-c-superset-since-v10); [06_arrays](../test/ast/06_arrays/prog.ct), [17_param_array](../test/ast/17_param_array/prog.ct), [p108_multidim_param.sh](../test/ast/p108_multidim_param.sh) |
| struct layout, padding, alignment | A pure C struct follows C rules; `_Alignas` / `__attribute__((aligned/packed))` pass through unchanged; `use Trait` appends a vptr, so the layout differs from pure C; ADT layout is frozen and has no vtable | **pass-through** (pure C struct); a Ct struct containing a vptr **cannot** be used directly as C ABI; mirror fields explicitly across a boundary | [§4.35](language-spec.en.md#435-c11-alignment-and-generic-selection-ct-ast), [§4.36](language-spec.en.md#436-gnu-__attribute__-ct-ast), [§4.73](language-spec.en.md#473-minimal-adt-and-match-phase-84-ct-ast-only); [53_c11_align_generic](../test/ast/53_c11_align_generic/prog.ct), [56_header_compat](../test/ast/56_header_compat/prog.ct) |
| enum and integer conversion | A payload-free `enum` remains a C enum: members are file-scope `int` constants and implicit integer conversion is as in C; a payload makes it an ADT, not a C enum; enum constants in C headers are not recognised by default (all-caps macro names excepted) and need a mapping unit as a wrapper | **pass-through** (payload-free enum); enum constants from C headers are **strict forbidden → shim**; an ADT is not mapped to a C enum | [§4.14](language-spec.en.md#414-enum-constant-expressions-and-offsetof-ct-ast), [§4.43](language-spec.en.md#443-external-c-symbols-what-ct-knows-and-does-not-know-doc-64), [§4.73](language-spec.en.md#473-minimal-adt-and-match-phase-84-ct-ast-only); [30_enum](../test/ast/30_enum/prog.ct), [271_qualified_enum](../test/ast/271_qualified_enum/prog.ct), [p72_qualified.sh](../test/ast/p72_qualified.sh) |
| bit-field | Supports widths, unnamed padding and integer types; the width is an integer constant expression and is not folded; `offsetof` on a bit-field is C UB; `ref/out` cannot take a bit-field | **pass-through** (inside C struct/union); shared ABI structs should avoid bit-fields; on the shim side C handles it | [§4.17](language-spec.en.md#417-bit-fields-ct-ast), [§4.68](language-spec.en.md#468-ref--out-parameters-phase-78-ct-ast-only); [33_bitfield](../test/ast/33_bitfield/prog.ct), [p78_basic.sh](../test/ast/p78_basic.sh) (a bit-field cannot be a `ref/out` argument) |
| Function pointers and calling conventions | Declarations/calls/fields/typedefs/arrays are supported; no returning function pointers, no nested function pointers; closures emit `(fn, env)`; the calling convention is the C default; `--lib` can export function-pointer signatures | **pass-through** (C function pointers); a Ct closure is not a C function pointer, so across a boundary use the `void *env` protocol; C++ calling conventions are **not promised** | [§4.12](language-spec.en.md#412-function-pointers-ct-ast), [§4.44](language-spec.en.md#444-closures-phase-21-ct-ast-only), [§4.57](language-spec.en.md#457-c-abi-static-libraries-ct-build---lib-phase-39-ct-ast-only); [21_fnptr](../test/ast/21_fnptr/prog.ct), [27_fnptr_forms](../test/ast/27_fnptr_forms/prog.ct), [25_fnptr_libfn](../test/ast/25_fnptr_libfn/prog.ct) |
| variadic | `...` may appear last in a parameter list; free functions / `static` methods require at least one explicit named parameter, while instance methods and dynamic trait methods use `self` as the named parameter (zero explicit named parameters allowed, vtable slot `ret (*)(void *, <named...>, ...)`); `va_list` / `va_arg` are built in; the tail is not checked for type or arity (the caller is responsible; D035-W1 prints one notice); C variadic APIs are still best wrapped by a shim with fixed parameters | **pass-through** (calling a C variadic function directly); **V allowed**: method variadics dispatch through the vtable and the caller owns the checks; `.m.ct` can forward `...` to a shim unchanged | [§4.22](language-spec.en.md#422-variadic-functions-ct-ast), [§4.31](language-spec.en.md#431-variadic-function-pointers-ct-ast), [§4.83](language-spec.en.md#483-variadic-methods-lang-32--d-035-ct-ast-only); [38_variadic](../test/ast/38_variadic/prog.ct), [47_vararg_fnptr](../test/ast/47_vararg_fnptr/prog.ct), [lang32_v.sh](../test/ast/lang32_v.sh) |
| `setjmp` / `longjmp` | Ct defines no `jmp_buf` / `setjmp` / `longjmp`; a longjmp across a Ct frame skips `defer` / `errdefer` / Drop and is **forbidden**; compiler-internal use is not part of the user contract | **strict forbidden** (`#include <setjmp.h>`, the `jmp_buf` type, extern prototypes) **→ shim**; a shim may jump only inside C and must not jump back to the Ct caller | [§4.66](language-spec.en.md#466-c-boundary-c-boundary-and-shims-phase-65-ct-ast-only), [§4.58](language-spec.en.md#458-errdefer-err-error-exits-and-trailing-declarations-phase-40-ct-ast-only), [§4.9](language-spec.en.md#49-autodrop-new-in-phase-5-ct-line-only); `core.ct` internal usage, [p65_include.sh](../test/ast/p65_include.sh) |
| `restrict` | `restrict` / `__restrict` / `__restrict__` are type qualifiers emitted unchanged; there is no alias check, and aliasing UB belongs to C | **pass-through** | [§4.23](language-spec.en.md#423-built-in-type-words-and-inline-ct-ast), [§4.37](language-spec.en.md#437-integer-literal-suffixes-and-other-c-spellings-ct-ast); [39_builtin_types](../test/ast/39_builtin_types/prog.ct), [55_c_compat](../test/ast/55_c_compat/prog.ct) |
| Macros and the preprocessor (strict boundary) | Ct has no preprocessor: `#include` passes through only as a whole line; all-caps identifiers pass as macros; a lowercase `#define` is not expanded; object-like macros are allowed in `.m.ct`; function-like macros only in `.m.ct` / `.shim.c` | **pass-through** (all-caps macros, a whole `#include` line); `#include` and function-like macros in `.ct` are **strict forbidden → `.m.ct` / shim**; object-like macros are allowed in `.m.ct` | [§4.66](language-spec.en.md#466-c-boundary-c-boundary-and-shims-phase-65-ct-ast-only), [§4.43](language-spec.en.md#443-external-c-symbols-what-ct-knows-and-does-not-know-doc-64), [§4.41](language-spec.en.md#441-raw-pass-through-ct-raw-phase-173-ct-ast-only); [p65_raw_extern.sh](../test/ast/p65_raw_extern.sh), [p65_map.sh](../test/ast/p65_map.sh), [08_shim/header_inline](../examples/tour/08_shim/header_inline/csv/fields.shim.h), [65_raw](../test/ast/65_raw/prog.ct) |
| attribute / section / interrupt | `__attribute__((…))` is captured unchanged and re-emitted at the trailing/leading position of the declaration; Ct does not interpret `section` / `interrupt`; vector tables and interrupt handlers go in C (`startup.c` / `board.c`) or in `#ct-raw` in `.m.ct` | **pass-through** (attribute text); `#ct-raw` inside `.ct` is **strict forbidden → shim / `.m.ct`**; `interrupt` semantics are decided by the C compiler and the startup file | [§4.36](language-spec.en.md#436-gnu-__attribute__-ct-ast), [§4.41](language-spec.en.md#441-raw-pass-through-ct-raw-phase-173-ct-ast-only), [§4.66](language-spec.en.md#466-c-boundary-c-boundary-and-shims-phase-65-ct-ast-only); [54_attribute](../test/ast/54_attribute/prog.ct), [startup.c](../test/baremetal-renode/startup.c), [board.c](../test/baremetal-renode/board.c) |
| inline assembly | Ct has no inline-assembly syntax; `__asm__ volatile` may appear only in `#ct-raw` inside `.m.ct` or in `.shim.c`; no analysis and no cross-platform promise | **strict forbidden** (`.ct` / `.h.ct`) **→ shim / `.m.ct`**; `#ct-raw` content is handed to C unchanged | [§4.41](language-spec.en.md#441-raw-pass-through-ct-raw-phase-173-ct-ast-only), [§4.66](language-spec.en.md#466-c-boundary-c-boundary-and-shims-phase-65-ct-ast-only); [65_raw](../test/ast/65_raw/prog.ct), [board.c](../test/baremetal-renode/board.c) (`wfi`) |
| C++ header compatibility scope | Ct does not parse C++: classes, templates, overloading, exceptions, `namespace` and references are not in the grammar; a shim exports only through the C ABI | **not promised** (neither pass-through nor "later"); when C++ is needed, write an `extern "C"` wrapper outside Ct, and the Ct side still sees only C | [§1.2](language-spec.en.md#12-compatibility-promise-no-longer-a-c-superset-since-v10), [§4.57](language-spec.en.md#457-c-abi-static-libraries-ct-build---lib-phase-39-ct-ast-only); [bindings tier table（中文）](../test/bindings/README.md) ("C++ ABI not supported") |

## 2. Reading the table

1. **Read the boundary column before the behaviour column**: one row may be "the C spelling
   passes through, but the Ct type is not allowed"; for example, an array parameter is
   `T *` on the C side, while new Ct code should write `T[]`.
2. **Strict forbidden does not mean "never possible"**: move that line of code into `.m.ct` /
   a shim / `.shim.c`; once moved, mark ownership, error codes and context according to the
   N/O/E/D/C/A clauses of the [C Shim contract](c-shim-contract.en.md).
3. **Evidence proves only the current implementation**: a test path points at a runnable
   smoke test or probe; if behaviour conflicts with the authoritative section, the spec
   wins, and an issue link is added to this table — the wording is never changed silently.
4. **No new semantics**: this table changes no strict boundary, artefact or language
   keyword; to change a boundary, go through the authorisation matrix in
   [stable-subset（中文）](stable-subset.md), not "a casual loosening" in an appendix.

## 3. Coverage and non-coverage

- It covers the **14 items** in the DOC-92 issue list (pointers/null pointers,
  `const`/`volatile`, array decay, struct layout, enum, bit-field, function pointers,
  variadics, `setjmp`/`longjmp`, `restrict`, macros/preprocessing,
  attribute/section/interrupt, inline assembly, C++ headers); every row has an
  authoritative section and at least one piece of evidence.
- **No `unknown` row**: `setjmp`/`longjmp` is judged "strict forbidden → shim" and C++ is
  judged "not promised"; both are explicit boundaries rather than unknowns. If an
  undecidable item appears in future it must be marked `unknown` with the blocking reason
  (a missing issue or external specification), never left blank.
- **Not covered**: per-function compatibility with vendor SDKs, byte-level cross-platform
  ABI identity, C++ interop, and real-board DMA data flow. The first three are explicitly
  not promised; the last belongs to
  [TEST-22（中文）](../issues/testing/test22-dma-real-transfer-hardware-gated.md).
- Maintenance: add a row to the matrix first for a new C semantic, then add the
  authoritative section and evidence; when the row count exceeds 300, split it again under
  g4 rather than folding this table back into the guide body.
