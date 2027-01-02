# Proposal: Full Adoption of ADT and `match` in CT and the Self-Host Compiler

> **存档说明（2026-12-25）**：外部 antigravity proposal 原文（英文）存档，快照
> `e3d240ade`。原文 `file:///root/...` 容器内链已换算为仓内相对路径；姊妹篇
> 分析报告中文译稿见 [2026-12-25-external-adt-match-analysis-zh.md](2026-12-25-external-adt-match-analysis-zh.md)。
> 采纳裁定见 [LANG-79](../../issues/lang/lang-79-adt-match-ergonomics-wave0.md)（D-78）与 [SH-230](../../issues/selfhost/sh230-dogfood-metrics-adt-signals.md)。

**Status**: Draft RFC for User Review (`HEAD` baseline: `e3d240ade`, `v1.9.0-121-ge3d240ade`)
**Non-Goals**: Do not break C ABI for existing user code; do not alter `Arena`'s flat `Node` pool memory layout (`D-032`); do not force `match` where a simple 2-branch `if/else` is clearer.

---

## 1. Problem Statement & Core Thesis

At `e3d240ade`, CT's ADT and `match` implementation is functionally rich on paper (`LANG-29`, `v1-PH-2` S4–S6), yet in the 131-file, ~118K-LOC self-host compiler:
- **0 of 7 `enum`s** carry any payload fields; **0** are stored as struct fields.
- **63 of 75 `match (` sites (84.0%)** are synthetic casts from raw `int` (`match ((NodeKind){ .tag = k })`), **11 (14.7%)** match raw `int`s, and **0** bind payloads, match structs, or use expression `match`.
- **32 hand-rolled `int kind` flat structs** (up to 42 fields in `struct Lstmt`), **2,784 duplicated `#define` tag macros**, **82 tag `else if` chains (`187` branches)**, and **90 `strcmp` chains (`196` branches)** dominate the compiler's own corpus.

**Core Thesis**: Adoption failed to take off organically not because developers ignored ADT/`match`, but because **using ADT/`match` in CT today is often harder, noisier, and slower-looking than C `switch` / `else if`**. Forcing more self-host rewrites *before* fixing compiler ergonomics will only produce more synthetic `{ .tag = k }` casts and `goto fall;` workarounds (`1b0170bce`).

Therefore, this proposal sequences **Compiler & Stdlib Ergonomics first (Wave 0)**, followed by **Tier-1 Payload ADT Pilot (Wave 1)**, **Structural Cleanup (Wave 2)**, and **Honest Ratchet Metrics (Wave 3)**.

---

## 2. Wave 0 — Compiler & Stdlib Ergonomics (Unblocking Natural Usage)

### E1. Native `match` Support for Built-In `Option<T>` and `Result<T, E>` (P1)
**Blocker**: [lib/core/Option.h.ct:34](../../lib/core/Option.h.ct#L34) and [lib/core/Result.h.ct:32](../../lib/core/Result.h.ct#L32) are generic `struct`s, NOT ADTs. Users cannot `match` them, and shadowing them with `enum Result<T, E>` breaks `?` ([adt-generic.md §9](https://github.com/samxxu/ct-governance/blob/main/docs/design/adt-generic.md#L112-L120)).

**Proposed Design (Option A — Zero-ABI-Break Pattern Bridge, Recommended)**:
- Keep the existing `struct Option<T>` / `struct Result<T, E>` C layout and `?` lowering untouched (zero ABI/golden breakage).
- Teach [StmtMatch.type.ct](../../selfhost/ct-ast/grammar/StmtMatch.type.ct#L1955) (`pat_classify` + `pat_parse_atom`) to recognize built-in `Option<T>` and `Result<T, E>` subjects as 2-variant virtual ADTs:
  - `Option<T>`: `Option.Some(v)` (condition `.has != 0`, payload `.value`) and `Option.None()` (condition `.has == 0`), exhaustiveness requires both (or `_`).
  - `Result<T, E>`: `Result.Ok(v)` (condition `.ok != 0`, payload `.value`) and `Result.Err(e)` (condition `.ok == 0`, payload `.err`), exhaustiveness requires both (or `_`).
- Allow both statement `match` and expression `match` on built-in `Option<T>` and `Result<T, E>`.
- Preserve `S6b` shadowing precedence: if a unit explicitly declares `enum Option<T>` / `enum Result<T, E>`, user ADT resolution wins as today.

*(Alternative — Option B: Migrate `lib/core/{Option,Result}.h.ct` to genuine `enum` ADTs and rewrite `?` lowering. Cleaner conceptually, but breaks C struct field ABI `.has`/`.ok`/`.value`/`.err` — better deferred to a `v2.0` boundary.)*

```ct
// After E1 — works seamlessly alongside `?` with zero ABI break:
match (InternNs::put(s, len)) {
    Result.Ok(buf) => { return buf; }
    Result.Err(_)  => { return (const char *)0; }
}
```

### E2. Lower Pure Tag & Integer `match` to C `switch` + Clean Exhaustive Tail (P1)
**Blocker**: every `match` lowers to linear `if (1 && (_ct_matchN == k)) / else if (...)` cascades ([bootstrap/ct-ast/LirPrint.c:976-1013](../../bootstrap/ct-ast/LirPrint.c#L976-L1013)), losing jump-table clarity/performance and forcing dead `return 0;` tails to silence GCC `-Wreturn-type`.

**Proposed Design**:
- Add predicate `match_is_switchable(int n)`: true when no `if` guards AND every non-wildcard arm tests only top-level ADT `.tag` values or scalar integer/char literals (including `|` or-patterns).
- Emit clean C `switch` on `_ct_matchN.tag`; for 100%-exhaustive ADT `match` without `_`, emit the final arm as `default:` (or append `default: abort();` / `__builtin_unreachable()` when every arm returns) — eliminating dead trailing returns in `OwnershipPlanner.type.ct:528` and `LirPrint.type.ct:845`.
- Also clean the non-switchable emitter so it never emits redundant `if (1 && (...))`.

### E3. Shorthand Patterns & Subject Ergonomics (P1)
**Blockers**: unit variants require full qualification + empty `()` every arm (`LirPrint.type.ct:824` 250-char lines); subject rejects embedded method calls (D4 slice ②) and `self` inside compound literals ([dogfooding.md §3.6](https://github.com/samxxu/ct-governance/blob/main/docs/planning/dogfooding.md#L152)); no early exit from a match arm without `goto fall;` (`1b0170bce`).

**Proposed Design**:
- **E3a — Leading-dot & 0-arity shorthand**: allow `.Variant(p...)` as shorthand for `T.Variant(p...)` (zero ambiguity — `.` cannot start a variable name); allow omitting `()` on 0-arity unit variants.
- **E3b — Fix subject type inference & `self` in compound literals** (member/deref on method calls resolve static type in `parse_match`; emitter descends into `N_COMPOUND`).
- **E3c — Optional arm-exit ergonomics** *(decision item)*: labeled `break` (`'m: match`) OR match-expression/helper extraction. Do **not** overload bare `break` (conflicts with enclosing-loop `break` — Rust semantics).

### E4. String-Literal Patterns for `const char *` / `Str` / `String` (P2)
**Blocker**: string literal patterns hard-error (`StmtMatch.type.ct:1689-1693`), leaving **90 `strcmp` chains (`196` branches)** un-matchable.
**Proposed Design**: extend `pat_classify` with `PAT_K_CSTR` / `PAT_K_STR`; require final unguarded `_` arm (open set). Lowering: `const char *` → `(_ct_matchN != 0 && strcmp(_ct_matchN, "lit") == 0)` (NULL-safe); `Str`/`String` → `(_ct_matchN.len == L && _ct_matchN.ptr != 0 && memcmp(_ct_matchN.ptr, "lit", L) == 0)` (zero-alloc, O(1) length reject, embedded-NUL safe). Also satisfies `SH-194` libc ratchet.

### E5. Borrowed Bindings (`ref x`) & Strict-C99 Expression `match` (P2)
**Blockers**: per `LANG-56`, owning payload bindings trigger unconditional `retain`+`release`; expression `match` restricted to ADT subjects and emits GNU `({ ... })` (`SH-189`).
**Proposed Design**: **E5a** `T.Variant(ref x)` binds `const PayloadT *x = &_ct_matchN.u.Variant.f;` (zero retain/release; no escape/mutate); **E5b** hoist expression-match result temp `_ct_mresN` (existing LIR/LowerExpr temp-hoisting pass) instead of `({ ... })`, open expression match to integer/string/struct/`Option`/`Result` subjects.

### E6. Typed Enum Tag Values (Eliminating Duplicated `#define` Mirrors) (P2)
**Blocker**: all 7 `enum`s are zero-payload ADT enums whose variants are constructors, not integer constants → **2,784 copy-pasted `#define` lines**.
**Proposed Design**: either (a) let pure unit-only enums gain exact 4-byte int representation, direct struct-field storage (`NodeKind kind;`) and direct comparison — **or (even simpler Stage-1)** export plain C-style `pub enum` constants across `import` via `LANG-15` AND allow `match` on plain C-style enums with **full exhaustiveness checking** — eliminating all 2,784 `#define`s AND all 63 synthetic casts in one stroke. **(Recommended: (a) per USER decision D-78 — recorded as LANG-15 extension.)**

---

## 3. Wave 1 — Self-Host Pilot: First Real Payload ADTs & `else if` Cleanup

1. **Pilot 1 — First 6 True Payload ADTs** (outside `D-032` hot arenas): `Warn` ([Diag.h.ct:43](../../selfhost/ct-ast/diag/Diag.h.ct#L43), 9 fields), `Lrawc` ([LModuleTypes.type.ct:135](../../selfhost/ct-ast/lir/LModuleTypes.type.ct#L135)), `Lcleanup`/`Tcleanup`, `LowerConfig` ([Lower.h.ct:297](../../selfhost/ct-ast/lir/Lower.h.ct#L297)), `Tedge` ([TGraph.h.ct:79](../../selfhost/ct-ast/tir/TGraph.h.ct#L79)).
2. **Pilot 2 — `Option`/`Result` + `match` Dogfooding**: [source/Intern.h.ct:166-225](../../selfhost/ct-ast/source/Intern.h.ct#L166-L225) + one `pkg/` parser, consume with `match` (via E1).
3. **Pilot 3 — Top Tag `else if` Chains (34 chains ≥3 branches)**: EmitWriters.h.ct:4452-4462/:4074/:3041 (30+ redundant `arena->node(n)` calls), EmitHeader.type.ct:155-167 (12-way), EntryWriter.h.ct:1749 (6-way), LowerExpr.type.ct:1407, LirPrint.type.ct:1566/:2673.

## 4. Wave 2 — Structural Cleanup

1. **Split `struct Lstmt`** (42 fields → common header + `enum LStmtBody` payload ADT): expected `sizeof` −50~65% + cross-variant field-misuse eliminated at compile time; evaluate same for `Tdecl`(21)/`Texpr`(18)/`Tstmt`(15)/`Lexpr`(12)/`Lblock`(23), benchmarking RSS & build time per slice.
2. **Eliminate 2,784 `#define` mirrors (via E6)**; preserves `D-032` (`struct Node` stays flat pool, only `int kind` → `enum NodeKind kind`, same 4-byte layout).
3. **Migrate top `strcmp` chains (via E4)**: TBuilder::intrinsic_class (40), ExprTypeParse::is_type_word (34), ExprTypeTextNs::tscalar (31), Driver::parse_head (29), PkgInstall::install_main (23), etc.

## 5. Wave 3 — Honest Governance & Ratchet Metrics (`tools/dogfood_metrics.py`)

Upgrade with comment/string stripping and 5 signals: `synthetic_match_cast` (down, 63→0), `tag_elseif_chains` (down, 34→≤5), `tag_define_copies` (down, 2784→0), `payload_adt_enums` (up, 0→≥8*), `payload_match_arms` (up, 0→≥50). *D-78 修正：目标 ≥6（与 6 试点一致）。

## 6. Acceptance Criteria & Verification

- `ACC-ADT-1` E1: matchable in statement & expression match; `?` works; ASan clean; existing goldens byte-identical.
- `ACC-ADT-2` E2: pure tag/int match emits C `switch`; exhaustive ADT match compiles `-Wall -Wextra -Werror=return-type` without dead returns; check-warnings 0.
- `ACC-ADT-3` E3: `.Variant`, 0-arity elision, method-call subject, self-in-compound-literal pass positive + negative tests.
- `ACC-ADT-4` E4: string patterns for `const char *`/`Str`/`String` (NULL + NUL safety), ASan/UBSan clean.
- `ACC-ADT-5` E5: `ref x` zero retain/release, mutation/escape rejected; expression match under `-std=c99 -pedantic`.
- `ACC-ADT-6` Wave 1–2: metrics thresholds, two-round byte-identical seed, check-all green, RSS non-regression.

## 7. Ordering, Risks & Open Decisions

- **Sequencing**: Wave 0 (E1–E3) as dedicated post-`SH-195` compiler window; E4/E5 pair with `SH-189`/`SH-194`; Wave 1–2 slice-by-slice after seed bootstrap promotes Wave 0.
- **Risks**: bootstrap staging lag (mitigate: separate Wave 0 from Wave 1 commits); mega-struct split regression (mitigate: gate Wave 2 behind Wave 1, measure RSS per slice).
- **Decisions**: E1 Option A vs B; E3a `.Variant` vs bare; E6 (a) vs (b); scope Wave-0-first. **（USER 已裁定，2026-12-25 D-78：A / `.Variant` / (a)归 LANG-15 / Wave 0 先行，E5 并 LANG-56，E4 挂 SH-194 协同，排期走选项三。）**
