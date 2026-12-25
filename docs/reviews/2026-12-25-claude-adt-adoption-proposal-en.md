# Proposal: full adoption of ADT / `match` in the self-hosted compiler

> **Source**: Claude (external proposal). Archive copy — original links converted to repo-relative paths.
> Companion analysis archive: [2026-12-25-claude-adt-match-analysis-en.md](2026-12-25-claude-adt-match-analysis-en.md) (baseline `e3d240ade`).
> Chinese translation: [2026-12-25-claude-adt-adoption-proposal-zh.md](2026-12-25-claude-adt-adoption-proposal-zh.md).
> **Adoption status**: merged into D-78/D-79 scope on 2026-12-25 (see the Chinese header for the merged decision).

> Status: **draft for the USER's decision.** Nothing is committed. Phase IDs, LANG/SH numbers and decision numbers are left for REQ to assign when this is finalised (spec 6.7.1 PN-12/PN-15).
> Builds on: [the companion report](2026-12-25-claude-adt-match-analysis-en.md) (findings, HEAD `e3d240ade`, `ct-ast v1.9.0`).

## 0. Goal: what "full adoption" means (measurable)

| # | End-state criterion | Today | Target |
| --- | --- | ---: | ---: |
| G-1 | Variants carrying payloads in `selfhost/ct-ast` | 0 | ≥ 40 |
| G-2 | Match arms that bind payload values | 0 | ≥ 150 |
| G-3 | `match` on an unchecked `(T){ .tag = k }` view | 63 | **0** (all go through a checked conversion or a typed view) |
| G-4 | `match` on a raw `int` with literal patterns over a kind field | 12 | 0 |
| G-5 | `_` arms over a kind ADT in migrated domains | 61 | 0, unless justified in a comment that the lint can see |
| G-6 | `.kind`/`k`/`nk ==/!= X_*` comparisons | 1,570 | ≤ 600 (−60%) |
| G-7 | Copies of `#define N_*` / `TK_*` / `RT_*` kind constants | 1,357+ | one source per kind family (the ADT) |
| G-8 | Hand-rolled tagged unions (`target_kind/a/b/key` and similar) | ≥ 1 known | 0 |

These become **ratchet metrics** (track B), so adoption can only move forward.

## 1. Strategy in one paragraph

**First fix the language, then change the policy, then migrate behind a ratchet.** The key enabler is a **typed view** pattern I checked with the current compiler. A function `Arena.view(n)` reads the flat `Node` slots once and returns a **payload ADT** (`NodeView.Bin(op, lhs, rhs)`, `NodeView.Var(name)`, …). Callers then `match` on it with bindings. The arena layout, node indices and cache behaviour stay exactly as they are, so the original "D32" concern is respected. Slot meanings, though, now live in one function instead of about 1,100 call sites.

Prototype evidence (`/tmp/adtprobe/nv.ct`): this compiles, the generated C is plain `if (tag == k)` code with field copies, it contains **0 retain/release calls** (the payloads are not owning), and it gives the correct result (`42`).

## 2. Track A: language and compiler fixes (one MINOR phase)

These remove the friction that pushes authors back to C idioms. Every item was observed in the selfhost or reproduced.

| Task | Deliverable | Verify (red first, T-7) | Effort |
| --- | --- | --- | --- |
| A1 | **Checked view conversion**: `T.from_tag(int)` returns `T`, traps on an out-of-range tag (diagnostic names `T` and the value). The `--types` lint flags a hand-written `(T){ .tag = e }` view | New `test/ast/<lang>_from_tag/`: out-of-range case exits non-zero with a fixed message; lint fixture fires; today `tag=99` silently runs the last arm (reproduced) | M |
| A2 | **`match` on built-in `Option`/`Result`**: `Option.Some(v)` / `Option.None()`, `Result.Ok(v)` / `Result.Err(e)`, for both statement and expression match; exhaustiveness included; layout and `?` unchanged | Fixture red today: `match arm names 'Option', which is not an ADT` (reproduced); green: exhaustive check, a missing arm is reported, generated C tests `.has` / `.ok` | M |
| A3 | **Arm type unification** in expression match: an integer literal arm takes the integer type already established; a ternary arm gets its type inferred | Red today: `match arm yields 'int', but an earlier arm yields 'long'` and `cannot determine the type yielded by this match arm` (both reproduced) | S |
| A4 | **Compound-literal sharp edges**: rewrite `self` inside compound literals; add the unit prefix inside a `return` compound literal | Fixtures for both edges (registered in dogfooding §3.5/§3.6); remove the workarounds at `Memory.type.ct:434` and `Intern.h.ct:179` | M |
| A5 | **Lint `match-wildcard-over-kind`** (`ct check --types`, opt-in for users, **on for selfhost**): warns on `_` over an ADT with ≥ 8 variants unless the arm carries `/* ct: wildcard-ok <reason> */` | Positive and negative fixtures; selfhost run produces a report (not a failure) | S |
| A6 | *(Optional, gated on measurement)* emit a C `switch` for tag dispatch when no arm contains a `break`/`continue` that leaves the match | Bench: selfhost self-compile time over 84-arm dispatch; adopt only if ≥ 3% faster and the C stays readable; otherwise record "not adopted" with the numbers | M |

**Version impact:** these are new language features, so per 6.7 V-1/V-2 they close as one phase with a MINOR bump. A1 traps and A2 adds patterns. User corpus goldens change only where the new syntax is used. Existing user programs produce byte-identical C, and this is checked (`check-goldens-ast`; count at time of writing 25/25, now 33/33 after later batches).

## 3. Track D: decision on the node-pool non-goal

The planning docs block this work with "节点池 `kind` 不改 ADT（D32 布局契约不动）". "D32" is a phase-9 review note, not a `D-xxx` decision. I propose a formal decision with three options:

| Option | Content | Cost | Recommendation |
| --- | --- | --- | --- |
| **A** | Keep the `Node` layout and `int kind` storage. **Allow and require** typed payload views (`Arena.view`) for consumers. TIR/LIR rows *may* embed ADT fields | Medium, incremental; layout and performance unchanged | **Recommended** |
| B | Turn `Node` itself into a payload ADT (union per kind) | High: ~1,100 slot sites, arena allocator, seed churn in one go | Not now; revisit after W3 data |
| C | Status quo (views of `int` only) | None, but G-1…G-8 can't be reached | Reject |

The decision should also say: **every new IR "kind" family must be declared as an ADT; no new `#define X_*` kind families.**

## 4. Track B: infrastructure and ratchet

| Task | Deliverable | Verify | Effort |
| --- | --- | --- | --- |
| B1 | Extend `tools/dogfood_metrics.py`: split `match` into `match_payload`, `match_view`, `match_int`; add `payload_variant`, `bind_arm`, `wildcard_kind`, `kind_cmp`, `kind_define` (UP / DOWN lists) | `--selftest` adds one red case per new counter; `--check` is green on the refreshed baseline | S |
| B2 | Single source of truth for kind numbers: a generator (or `lower_kind_check.py` extension) derives `N_*` / `TK_*` / `RT_*` from the ADT declaration, and remaining copies are checked against it, until W3 removes them | Mutation test: change one variant order and the check goes red | M |
| B3 | Selfhost gate runs the A5 lint in report mode; the count joins the ratchet as `wildcard_kind` (DOWN) | Report appears in `check-all` output; ratchet red on +1 | S |

## 5. Track C: migration waves (selfhost refactors, no user-visible change)

Order: smallest blast radius and highest signal first. Each wave is its own batch: one domain per slice, red-first, independent revert (T-1…T-7).

| Wave | Scope | Shape after | Depends on | Effort |
| --- | --- | --- | --- | --- |
| W1 | TIR call target: `Texpr.target_kind/a/b/key` plus three copies of `RT_*` | `CallTarget` payload ADT field: `Direct(int fn)`, `Var(int v)`, `Virtual(const char *key, const char *slot)`, `Indirect()`, `Intrinsic(…)`, `Builtin(…)`, `Recipe(…)`; the `TModule.type.ct:779` literal match becomes a named exhaustive match | A3 | M |
| W2 | Ownership: `OwnDecision` / `OwnPlaceKind` plus the data passed alongside them | Payload variants (`Move(int var)`, `Release(int temp)`…) | — | M |
| W3a | `NodeView` + `Arena.view(n)` (the single slot → field mapping), plus `semantics/` consumers | Typed views; delete `N_*` copies in that domain | A1, D | M |
| W3b | `emit/` consumers (37 matches, 144 kind comparisons) | Same | W3a | M ×2–3 slices |
| W3c | `grammar/` consumers (205 kind comparisons, 8 matches) | Same | W3a | M ×3 slices |
| W3d | `lir/` + `tir/` AST readers | Same | W3a | M |
| W4 | TIR/LIR row shapes: replace generic `aux/num/text/op` with a per-kind `shape` ADT field | Evaluate with W1–W3 data first (memory and compile-time numbers); decide go/no-go | W1, W3 | L → split before starting |
| W5 | Fallible lookups: selected `-1` / `int *out` APIs return `Option<T>` / `Result<T,E>` and callers use `match` | Start with the symbol / type lookup APIs | A2 | M per domain |

**Per-wave acceptance (same every time):**
- User corpus generated C byte-identical (`check-goldens-ast`); `check-ast` all green; seed two-round fixpoint.
- Selfhost's own emitted C may change (D-017 layer 2). `p88` / emit-size pins are re-baselined in the same commit, with the reason written down.
- Selfhost compile time ≤ +3% versus the wave's baseline (median of 5 runs, raw output attached).
- Ratchet: the touched domain's `payload_variant` / `bind_arm` rise, and `kind_cmp` / `match_view` / `wildcard_kind` fall; no domain gets worse.

## 6. Gate and process adaptations

1. In the dogfooding rules, keep "user corpus byte-identical". **Drop "no layout change" for selfhost-internal structs** once decision D is signed. This is the lock the earlier analysis identified ("口径问题，不是执行问题").
2. Remove the non-goal line in `docs/planning/dogfooding.md` §4 and `s8b-remaining-construction.md` §1, replacing it with a link to the new decision.
3. Update spec §4.75's "过渡拼写" note to point to this plan instead of the unmet "v1.2 Typed IR" promise.

## 7. Risks and mitigations

| Risk | Mitigation |
| --- | --- |
| Seed churn and large diffs | One domain per slice; seed regenerated once per slice; W3 split into a–d |
| Compile-time regression from view construction | Payloads are plain ints and pointers (0 retain/release in the prototype); the +3% budget is enforced per wave |
| Deeper compiler bugs surfacing in ADT codegen under 100k-line load | This is a benefit (the LANG-36 lesson). Each bug found follows the normal issue → fix → PATCH path |
| A2 breaks existing user code | Additive only: new patterns; layout, `?` and field access unchanged; goldens prove it |
| The wildcard lint is too noisy | Opt-in for users; selfhost runs in report mode first, then the ratchet tightens |

## 8. Rough sequencing

```mermaid
flowchart LR
  D["Decision D (node-pool policy)"] --> W3a
  A["Track A: language phase (MINOR)"] --> W1
  A --> W3a
  A --> W5
  B["Track B: metrics + lint"] --> W1
  W1 --> W2 --> W3a --> W3b --> W3c --> W3d --> W4{"W4 go/no-go"}
```

Tracks A, B and D can start in parallel. W1 can begin as soon as A3 lands. W4 is a separate decision based on data.

## 9. Decisions needed from you

1. **Decision D:** option A (typed views, recommended), B or C?
2. **A1 semantics:** should an out-of-range tag **trap** (recommended), or fall into a mandatory `_` arm?
3. **A6:** include the optional `switch` emission experiment, or drop it?
4. **Packaging:** track A as one MINOR phase, and track C waves as batches that **don't take a MINOR bump** (like the PH-8 migration batches)? Or should each wave be its own phase?
5. **Thresholds:** accept the G-1…G-8 targets and the +3% compile-time budget, or adjust them?

## 10. Explicitly not doing

- No change to the ADT memory layout/ABI (§4.73 frozen list), and no new pattern syntax beyond A2.
- No conversion of `Node` storage into an ADT (option B) inside this proposal.
- No forced rewrites without benefit: a site may keep `if (k == N_X)` for a single-kind guard, with no lint warning.
