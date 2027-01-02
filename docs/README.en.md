# Documentation map

> English · [中文](README.md)

> **Current version v1.7.18.** All phase cards live under [phases/](phases/), one card per
> directory (`docs/phases/v<M>-PH-<n>/card.md`, PN-1); `design/` keeps only plans, reviews
> and mapping records, `history/design/` is a historical snapshot; review reports and the
> other historical records are under [history（中文）](history/README.md). See
> [../README.md](../README.en.md) for the repository entry and [../AGENTS.md（中文）](../AGENTS.md)
> for the change rules.
>
> **Language convention:** Chinese is normative; the English text is a parallel mirror
> `X.en.md` next to each Chinese file (the root README keeps [README.en.md](../README.en.md)),
> informative only; AI agents read Chinese only.

---

## Table of contents

- [1.2 New features](#12-new-features)
- [First steps](#first-steps)
- [Syntax reference](#syntax-reference)
- [Migration](#migration)
- [Internals](#internals)
- [Documentation conventions (checked by `test/docs/check-docs.py`)](#documentation-conventions-checked-by-testdocscheck-docspy)

## 1.2 New features

Syntax and conventions frozen in the v1.2 window. Each row gives the spec section, a runnable
sample and the terminology entry; see [language-spec](language-spec.en.md) for details and
[../examples/README.md](../examples/README.en.md) for the sample index.

| Feature | Spec | Sample | Term / entry |
| --- | --- | --- | --- |
| Constant-key folding (I1): `p["x"]` → `p.x` | [§4.79](language-spec.en.md#479-constant-key-folding-v1-ph-2-s8a-ct-ast-only) | [70_const_key_fold](../examples/70_const_key_fold/) | [glossary constant-key folding（中文）](glossary.md#1-语言构造) |
| Interface-value subscript (I2): `s[k]` / `s[k] = v` | [§4.80](language-spec.en.md#480-interface-value-subscript-v12--d-034-ct-ast-only) | [71_iface_subscript](../examples/71_iface_subscript/) | [glossary `index`（中文）](glossary.md#1-语言构造) |
| `Str` / `String` `print()` / `println()` (data) and `printf(...)` (format) | [§4.78](language-spec.en.md) | [48_string_steps](../examples/48_string_steps/) | [idioms §1](idioms.en.md#1-ct-is-built-on-top-of-c-not-a-c-superset) |
| Pattern extensions S4 / S5, generic ADT S6 | [§4.73](language-spec.en.md#473-minimal-adt-and-match-phase-84-ct-ast-only) | [67](../examples/67_adt_patterns/)–[69](../examples/69_generic_adt/) | [tutorial](tutorial.en.md) chapter 18 |
| Functor signature sugar `(A,B) => R` | [§4.77](language-spec.en.md#477-functor-signature-sugar-a-b--r-v1-ph-2-s3-ct-ast-only) | [66_functor](../examples/66_functor/) | [idioms §11](idioms.en.md#11-prefer--avoid-quick-reference) |
| `U16String` / `U16Str` | [§4.70](language-spec.en.md#470-string--str-utf-8-owning-and-borrowing-phase-80-ct-ast-only) | [72_u16_strings](../examples/72_u16_strings/) | [glossary §1（中文）](glossary.md#1-语言构造) |
| C boundary strict by default, package root covers the subtree (D-032) | [§4.66](language-spec.en.md#466-c-boundary-c-boundary-and-shims-phase-65-ct-ast-only) | [55_c_boundary_shim](../examples/55_c_boundary_shim/) | [package-guide §2](package-guide.en.md#2-the-keys-of-ctpkg) |
| Type checking defaults to `error` (`--check-level` can lower it) | [§4.53](language-spec.en.md#453-optional-type-checking-ct-check---types-phase-32) | [57_check_types](../examples/57_check_types/) | [patterns §4](patterns.en.md#4-boundaries-a-trade-off-not-a-gap) |

## First steps

| Document | Content | When to read |
| --- | --- | --- |
| [tutorial.md](tutorial.en.md) | Chapter-by-chapter introduction: install → first program → trait / interface value / `String` → method dispatch → interface polymorphism → modules → memory → `map` / bindings → core paradigm (C interop) → `std`; plus a CLI quick reference and common pitfalls | First use |
| [idioms.md](idioms.en.md) | Ct idiom priority: ownership layers, String/Str, slices, ref/out, ADT, iteration, leaks; the briefing appendix carries spec section numbers | Choose an approach before writing code; feed compressed facts to a coding assistant |
| [llm-guide.md](llm-guide.en.md) | Fixed decision order and hard rules for LLM / agents | Before writing any Ct code |
| [std-catalog.md](std-catalog.en.md) | The 16 `std` modules: purpose, entry `import`, where the full API lives | Need containers / strings / files / UTF-8 / arena / test |
| [ct-pkg.md](ct-pkg.en.md) | The four ct-pkg roles: compiler / std / platform package / index | Decide who should provide a capability |

## Syntax reference

| Document | Content | When to read |
| --- | --- | --- |
| [language-spec.md](language-spec.en.md) | `.ct` syntax and expansion rules, naming contract, capacity limits, explicit non-goals | Want to know "what C does this form expand to" |
| [language-spec.md §4.10.1](language-spec.en.md#4101-chain-builder-paradigm-authoritative-definition-and-the-two-paths) | **The single authoritative definition of the chain-builder paradigm**: the three-stage order, how to choose between the lightweight / full paths, per-stage boundaries and the exact error text (including the state after SH-75) | Writing or judging a chain call |
| [glossary.md（中文）](glossary.md) | Glossary: project names, language constructs, internal symbols | Hit an unfamiliar term |
| [diagnostics/codes.en.md](diagnostics/codes.en.md) | Stable diagnostic-code registry: `E-` / `W-<domain>-<number>`, shared text/JSON, duplicate rules and extension flow (LANG-25) | Wire into an IDE/CI, add a diagnostic or change its text |
| [polymorphism.md](polymorphism.en.md) | Interface polymorphism and dispatch | Design object collaboration |
| [construction.md](construction.en.md) | Object-construction semantics (who writes the vptr, and when) | Debug construction-time problems |
| [patterns.md](patterns.en.md) | Design patterns under the existing features | Decide "should we add a language feature" |
| [memory-guide.md](memory-guide.en.md) | Pointer-layer memory practice: `own` / `borrow` / factories / pools / arena | Write the escape layer or maintain old code |
| [stable-subset.md（中文）](stable-subset.md) | Three stability tiers and the change-authorisation matrix: what is frozen, who can approve, the deadline version | Decide whether a change may be made and who must approve it |
| [modern-oo-gap.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/modern-oo-gap.md) | Requirements-side assessment: the gap list against modern OO, battle records and three-tier conclusions (**moved to governance repo**, `CT-GOV-1`) | Decide "which language features are still missing" |
| [package-coding-conventions.md](package-coding-conventions.en.md) | General package coding clauses CG-1…CG-7: naming, object-style calls, capability parasitism, the three-layer model, resources and error handling, single implementation of mappings | Design or review a package's public API |
| [ct-pkg-index.md](ct-pkg-index.en.md) | The current six-field index form, legacy five-field compatibility, trust boundary and publish entry | Add a package, query the index, judge trustworthiness |
| [bindings-and-patterns.en.md](bindings-and-patterns.en.md) | Bindings and pattern recipes: heterogeneous values, container wrappers and C interop; each entry gives the scenario → minimal copyable code → common errors → negative cases | Write bindings / container wrappers / call C |
| [closure-conventions.en.md](closure-conventions.en.md) | Closure and container-callback conventions: callbacks take exactly `(fn, env)`, containers do not own callbacks, a closure is a binding not a value | Write callbacks / container callback adapters |

## Migration

| Document | Content | When to read |
| --- | --- | --- |
| [guide-for-c-programmers.md](guide-for-c-programmers.en.md) | A memory mental model for C programmers: `String`/`Str`, slices, `ref`/`out`, `Box`, ADT/`match`, residual risks; each C contrast block is followed by the Ct spelling | Moving from C to Ct |
| [c-shim-contract.en.md](c-shim-contract.en.md) | The formal contract for handwritten C shims: files/naming, header boundary, ownership, error codes, ISR/task context, ABI, five hard DMA clauses, host mock + Renode smoke test | Write or review a shim, bring up bare metal |
| [c-interop-semantics-matrix.md](c-interop-semantics-matrix.en.md) | Guide appendix: the C interop semantics matrix; 14 items each give the Ct behaviour, the boundary (pass-through · strict no-go · shim) and the authoritative section + evidence | Look up which boundary a C form takes |
| [package-guide.md](package-guide.en.md) | Package author guide: `ct.pkg` keys (including `c-boundary` / `leaks`), `ns-root`, `ct install` / `ct build` behaviour, `ct migrate` and common failures; includes the full `--lib` contract surface vs pruned self-consumption products | Write, consume or migrate a package |

## Internals

| Document | Content | When to read |
| --- | --- | --- |
| [vision.md（中文）](vision.md) | Positioning, design principles and ecosystem strategy | Want to know "why it is designed this way" |
| [architecture.md（中文）](architecture.md) | Compiler internals and key algorithms | Change the compiler |
| [design/lowering-invariants.md（中文）](design/lowering-invariants.md) | Pre-emission lowering invariants: cleanup edges, errdefer, temporary materialisation, the mechanically checkable subset and the remaining items (SH-111) | Change the emitter / debug temporaries and cleanup edges |
| [dist.en.md](dist.en.md) | Linux x64 distribution artefacts: content, build, acceptance and known boundaries | Publish or verify binary artefacts |

> Documents under `proposals/` are **proposals**, not the current state; the current state is
> this table plus language-spec / package-guide / ct-pkg-index. The index has no signatures;
> do not claim trustworthiness before pin / signatures land.

### Plans and ledgers

| Document | Content |
| --- | --- |
| [roadmap.md（中文）](roadmap.md) | Brief phase table: phase / topic / status / close-out version / detail entry |
| [proposals/phase-numbering-major-reset.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/phase-numbering-major-reset.md) | Main-spec CR proposal: renumber each MAJOR from `v0-PH-0`, `MINOR == n` within the major; `v1-PH-0`/`v1-PH-1`, historical `PH-*` never reused | View the major-version phase numbering proposal |
| [planning/phase-migration-blockers.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/planning/phase-migration-blockers.md) | Phase-ID migration blockers: the old major's `version-minor` offset, card layout, old card fields; no file moves before a decision | View migration blockers |
| [planning/v1-release-plan.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/planning/v1-release-plan.md) | v1.0/v1.1 release route (**planned**): v1.0 AST-only removal of the old pipeline (keep the seed), opt-in B checker; v1.1 syntax modernisation → A strict compilation path | View the v1 release route |
| [proposals/typed-lowered-ir.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/typed-lowered-ir.md) | v1.2 Typed/Lowered IR design proposal (**design accepted, not implemented**): TIR/LIR, unified cleanup CFG, emitter contract, invariant verifier, migration/rollback and the semantic dependency graph; implementation deferred to `v1-PH-2` ([D-026（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-026.md)) | View the v1.2 IR design |
| [planning/typecheck-semantic-plan.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/planning/typecheck-semantic-plan.md) | Type/semantic checking (**delivered, historical plan**): v0-PH-68–71 closed (versions 0.67.0–0.70.0) — type core → cross-unit/generics → CFG → own/borrow; all opt-in, outside the compilation path | View the type-checking plan and close-out trace |
| [planning/post-58-plan.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/planning/post-58-plan.md) | Re-sequencing assessment after 58: registered-item matrix, dependencies, order and parallelism, abandon/merge list, numbering breaks and open decisions | Decide what to do after 58 and what not to do |
| [planning/hardware-readiness-requirements.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/planning/hardware-readiness-requirements.md) | Hardware-readiness requirements (assessment output, **not chartered**): P0 array/const vptr, v0-PH-64 freestanding/alloc/const vtable, hardware pilot; includes adopt/defer/reject and order | View hardware requirements and acceptance |
| [planning/post-58-phase-sequence.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/planning/post-58-phase-sequence.md) | The formal phase sequence after 58: close the package-manager line first, order the language line by dependency, version slots and parallel lanes | The build order to follow |
| [history/phase-log.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md) | Per-phase log: detailed records for Phase 0–42, version records, settled decisions and open items |
| [history/p88_metrics.md（中文）](history/p88_metrics.md) | v0-PH-88 metrics and sharp edges: 76 kind slices in the emitter, lines/time/emitted C lines, fixpoint 2/3 rounds, comparison with the v0-PH-85 spike | Review v0-PH-88 or the next slice batch |
| [history/v1-pre-evidence.md（中文）](history/v1-pre-evidence.md) | v1-pre evidence summary: per-phase conclusions for v0-PH-84…v0-PH-88, the follow-up target for literal `match` (`v1-PH-0`) and the residual list | Before entering v1.0 |
| [phases/v0-PH-20/card.md（中文）](phases/v0-PH-20/card.md) · [phases/v0-PH-21/card.md（中文）](phases/v0-PH-21/card.md) · [phases/v0-PH-24/card.md（中文）](phases/v0-PH-24/card.md) · [phases/v0-PH-25/card.md（中文）](phases/v0-PH-25/card.md) · [phases/v0-PH-26/card.md（中文）](phases/v0-PH-26/card.md) | Completed phase plans (Phase 20–26): package support / non-escaping stack closures / `loop` sugar / `loop(a..b)` ranges / array range initializers / closure arguments to static mapped calls / generic functions; phase17, phase18, phase19, phase22, phase23 and phase25–phase31 were archived to [history/design/（中文）](history/design/) per DOC-66 |
| [phases/v0-PH-27/card.md（中文）](phases/v0-PH-27/card.md) | Completed phase record (Phase 27): the `foreach` statement form (the array form is implemented; the container protocol was unfrozen by Phase 29; syntax, expansion rules and decision are in the body) |
| [phases/v0-PH-28/card.md（中文）](phases/v0-PH-28/card.md) | Completed phase record (Phase 28, first of two generic phases): generic functions with trait bounds and static dispatch (syntax, code generation, E28-1–E28-9 close-out checks and D28-1–D28-11 in the body; no bump) |
| [phases/v0-PH-29/card.md（中文）](phases/v0-PH-29/card.md) | Completed phase plan (Phase 29, second of two generic phases): generic structs + built-in `Vec`/`Map`, unfreezing the `foreach` container protocol (`Map` iteration is a hard criterion), `Vec`/`Map` moved from `ct-pkg/std` into `lib/std/` (the directory of that time; now `lib/core`, DOC-87 migration. The rest of std is untouched) (D29-1–D29-16 in the body) |
| [phases/v0-PH-30/card.md（中文）](phases/v0-PH-30/card.md) | Completed phase plan (Phase 30): receiver context block `<receiver> into { … }` — inside the block `.name` accesses receiver members/methods and `$` refers to the receiver itself; `into` is a postfix context keyword, the block still returns the receiver and can continue with a suffix chain or consecutive `into` blocks; statement form and value form (initializer / assignment / `return`, the result is the receiver itself); the receiver is evaluated once and promoted by value category; `.m.ct` type hosts (including shims) can be receivers and `$ =` can chain (D30-1–D30-19 in the body) |
| [phases/v0-PH-31/card.md（中文）](phases/v0-PH-31/card.md) | Completed phase plan (Phase 31): interface values into containers (`Vec<Show>` / `Map<char *, Show>`) with element lifetime and ownership in nested containers, `v[i]` / `m[k]` expanding only to `get`, `Vec` / `Map` brace initializers (E31-1–E31-23, L31-1–L31-21, D31-1–D31-17 in the body) |
| [phases/v0-PH-32/card.md（中文）](phases/v0-PH-32/card.md) – [phases/v0-PH-42/card.md（中文）](phases/v0-PH-42/card.md) | Phase drafts (Phase 32–42, all completed): type safety net / bounded generic structs / ecosystem usability / generic traits / generic Drop and `Str` / trait-signature hard errors and runtime contracts / `defer` / C ABI and library artefacts / `errdefer` error exits / atomic concurrency (`atomic T`) / `impl` method visibility; status follows [roadmap.md（中文）](roadmap.md) |
| [phases/v0-PH-43/card.md（中文）](phases/v0-PH-43/card.md) · [phases/v0-PH-44/card.md（中文）](phases/v0-PH-44/card.md) · [phases/v0-PH-45/card.md（中文）](phases/v0-PH-45/card.md) | Completed (Phase 43–45): 43 error-exit type contract / 44 `?` propagation / 45 closure `return` and pointer base-type criteria; close-out versions in [roadmap.md（中文）](roadmap.md); the uncharted-assessment conclusions and gate debts are in [planning/requirements-pool.md（中文）](planning/requirements-pool.md) |
| [design/phase46-52-plan.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/design/phase46-52-plan.md) | Staged plan (Phase 46–52; 46–52 closed): ordering rationale, inter-phase dependencies, hard blockers, decision status, what this wave does not cover; **§10 handoff, §11 defects and workarounds, §12 practical limits, §13 rulings and errata, §14 remote documentation debt** |
| [design/phase46-52-handoff.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/design/phase46-52-handoff.md) | Construction handbook (for external implementers; 45–52 closed, kept as a historical construction entry): construction order, per-card entry conditions and exit evidence, gate commands, prohibitions, the five close-out artefacts |
| [reviews/phase46-52-freeze-verdict.md（中文）](reviews/phase46-52-freeze-verdict.md) | Freeze ruling: four groups of measurements, per-item conclusions for 73 inputs (adopt 67 / partial 6 / reject 1), 5 signed on 2026-11-15 with the recommended values |
| [phases/v0-PH-46/card.md（中文）](phases/v0-PH-46/card.md) · [phases/v0-PH-47/card.md（中文）](phases/v0-PH-47/card.md) | Completed (Phase 46–47): 46 `Map` element integrity / 47 container key protocol (`Str` keys are deep-copied); close-out versions in [roadmap.md（中文）](roadmap.md) |
| [phases/v0-PH-48/card.md（中文）](phases/v0-PH-48/card.md) · [phases/v0-PH-49/card.md（中文）](phases/v0-PH-49/card.md) | Completed (Phase 48–49): 48 Drop semantics closed loop / 49 `own` ownership transfer; close-out versions in [roadmap.md（中文）](roadmap.md) |
| [phases/v0-PH-50/card.md（中文）](phases/v0-PH-50/card.md) · [phases/v0-PH-51/card.md（中文）](phases/v0-PH-51/card.md) · [phases/v0-PH-52/card.md（中文）](phases/v0-PH-52/card.md) | Completed (Phase 50–52, 0.50.0 to 0.53.0): container `has`·`at` / pointer-receiver `.` emission defect / custom subscript `[]` (plan A, claims only single-level string keys; `v[0]` argument-type matching in [REQ-JSACCESS-1（中文）](planning/requirements-pool.md)); status follows [roadmap.md（中文）](roadmap.md) |
| [phases/v0-PH-53/card.md（中文）](phases/v0-PH-53/card.md) | Completed (Phase 53, 0.53.0): optional chain `?.` accepts pointers / skips map values only on pointers/maps obtained by value; struct value receivers are rejected; tokenisation follows parser composition (`c?.5 : 1.0` stays a ternary); E53-1–E53-16 all green |
| [proposals/ct-bare-metal-proposal.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-bare-metal-proposal.md) | Bare-metal emission contract proposal (**adopted and delivered**): v0-PH-64 closed on this proposal (`--freestanding` / units on demand / `--alloc` / const vtable, see roadmap) | View the bare-metal emission contract proposal and its landing |
| [proposals/ct-pkg-index-proposal.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-pkg-index-proposal.md) | Index-repository proposal (**pending target-group assessment**): release dispatch + scheduled scan generation, signatures/pin, digest reuse, allowlist; no organisation scanning on the client side | View the package-index maintenance proposal |
| [proposals/ct-pkg-package-maintainer-rules.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-pkg-package-maintainer-rules.md) | Package-repository maintainer rules: `ct.pkg`, semver tag, release dispatch, digest, withdrawal and security; accompanies the index proposal | View package-repository release rules |
| [proposals/ct-max-funcs-growth.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-max-funcs-growth.md) | Capacity-slice proposal (**decided: dynamic growth, moved ahead to the current pre window**): initial 512, double on demand, safety valve 65536; fixed 512 is no longer a functional limit; L2 frozen-layer exception | View the capacity proposal |
| [proposals/ct-hardware-pilot-proposal.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-hardware-pilot-proposal.md) | Engineering-pilot proposal (**pending Ct-group assessment**): no new syntax; use a real MCU to validate upper-layer business/driver wrappers generated by Ct, cross-compilation, volatile/ISR/DMA/ABI/real-time/debugging; keep C/assembly at the bottom | View the hardware reference-project proposal |
| [proposals/ct-model-export-proposal.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-model-export-proposal.md) | Model export `--emit-model` proposal (Phase 59 basis) | View the compiler model-export design |
| [proposals/ct-str-char-conversion-proposal.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-str-char-conversion-proposal.md) | Language-side usage-feedback proposal (**pending project-group assessment**): `Str` → `char *` borrow view, implicit deep copies for `char *` → `Str` at three places, target type decides output and ownership; implementation approach and scheduling are ruled by the project group | View the string-interop proposal |
| [reviews/ct-str-char-conversion-battle.md（中文）](reviews/ct-str-char-conversion-battle.md) | One adversarial review round of that proposal: claimant criteria C1–C8, counter-case R1–R10 and costs, judge **partially accepted** (borrows may live in variables, deep copies limited to three places, failures become explicit-failure returns) | View the ruling and open items |
| [proposals/ct-str-builtin-type-proposal.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-str-builtin-type-proposal.md) | Language-side proposal (**pending project-group assessment**): built-in `Str` identity, P1/P2/P3, method mapping, borrows storable in variables with a read-only layout, no empty state, explicit-failure returns; once available on the language side, std keeps one MINOR compatibility shim before removal | View the `Str` built-in proposal |
| [reviews/ct-str-builtin-type-battle.md（中文）](reviews/ct-str-builtin-type-battle.md) | One adversarial review round and follow-up ruling for that proposal: claimant C1–C8, counter-case R1–R16, judge **partially accepted**; the owner ruled for the language layer, with the method layer as C-function mappings | View the ruling and open items |
| [reviews/ct-str-null-state-battle.md（中文）](reviews/ct-str-null-state-battle.md) | One adversarial review round of the `Str` empty-state question: three routes (no-value / represent-no-value / fallible construction); the judge **rejects empty state and silent conversion to an empty string**, `NULL` is handled explicitly only at construction points | View the empty-state ruling |
| [proposals/ct-pure-type-alias-proposal.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-pure-type-alias-proposal.md) | Language-side proposal (**pending project-group assessment**): assessment of the current `type` alias (partly sufficient) and opening plain `.ct` unit declarations; pure synonyms, no change to type equality or assignment, methods visible with the host, `own` consistent | View the pure type-alias proposal |
| [proposals/phase53-optional-chain-draft.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/phase53-optional-chain-draft.md) | Phase 53 design record (finalised as a construction card): `?.` semantics, tokenisation strategy, value-receiver ruling and battle conclusions; construction follows [phases/v0-PH-53/card.md（中文）](phases/v0-PH-53/card.md) |
| [proposals/user-index-operator.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/user-index-operator.md) | `REQ-INDEX-1` design draft (**merged into v0-PH-62**): completion of the user-type subscript operator — argument-type matching, borrow views, missing semantics, compound-assignment rejection list; includes four two-seat rounds and construction slices |
| [proposals/defect-namespaced-static-method.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/defect-namespaced-static-method.md) | Defect request (pending fix): a static inherent method in a unit with `namespace` reports `use of an undeclared variable`; two minimal reproductions, boundary table, name-resolution location, downstream workaround and N1–N5 criteria |
| [reviews/max-calls-limit.md（中文）](reviews/max-calls-limit.md) | Read-only check: the counting basis for `MAX_CALLS` 1024 (per resolved free-function call expression), why the table is fixed (no "dynamic allocation forbidden" evidence), the change surface for on-demand growth and external-package headroom measurements |
| [reviews/full-review-latest.md（中文）](reviews/full-review-latest.md) | Latest full review (after v1-pre close-out): 11 gates offline 11/11, check-ast 1575/0/5; five P1 items (SH-104/105, phase-ID, G1/G6, MAX_FUNCS headroom, E88-1 follow-up) and v1.0 readiness 4/10 | Pre-release general check |
| [proposals/ct-pkg-structured-data-access.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-pkg-structured-data-access.md) | Package proposal (**submitted to CTPKG**): `ct/data` read-only `Value` view + JSON / env / CLI same code for three sources; adds no language syntax; P1–P4, performance budget and acceptance commands | View the structured-data access package proposal |
| [reviews/2026-11-27-indexable-rfc-evaluation.md（中文）](reviews/2026-11-27-indexable-rfc-evaluation.md) | External RFC-0000 (Indexable) assessment: **conditionally accepted, not chartered as written** — about 55% is already Ct's status quo and 25% conflicts with existing tradeoffs; the real increment is split into constant-key folding (v1.3), interface-value subscript (v1.3+) and unified package-layer access | View the RFC ruling and split |
| [reviews/doc-freshness-2026-11-23.md（中文）](reviews/doc-freshness-2026-11-23.md) | README/documentation sample-freshness audit: the first screen still led with old features and pushed new ones into a quick-reference table; `examples/52_box_new` failed `ct build` while the compile gate let it through; P0 1 / P1 4 / P2 5, with a weekly automated audit task | Documentation pre-release check |
| [reviews/2026-11-27-str-print-api-review.md（中文）](reviews/2026-11-27-str-print-api-review.md) | REVIEW of the `Str`/`String` print-entry proposal: plan A accepted, but the `fwrite`/`stdout` C boundary and the "zero allocation" criterion are undecided, so it does not enter DEV yet | View the LANG-30 review |
| [reviews/naming-consistency-2026-11-24.md（中文）](reviews/naming-consistency-2026-11-24.md) | Language-name spelling consistency review: `Ct` as the prose name, `ct` as command/identifier; 28 bare `ct` occurrences (20 language names, 8 commands/baselines); AGENTS §1 conflicts with DOC-94; the generated block/`docs/spec` still has `CT`, needing an upstream CR | Naming-convention check |
| [reviews/full-review-latest-disposition.md（中文）](reviews/full-review-latest-disposition.md) | Disposition of that review: accepted items landed, disputed items decided by [battle/v1-readiness-1（中文）](../battle/v1-readiness-1/verdict.md), Tier 1/Tier 2 gates | View the disposition |
| [reviews/2026-11-21-v088-external-review-eval.md（中文）](reviews/2026-11-21-v088-external-review-eval.md) | External v0.88 review and idiom-card assessment: MAX_FUNCS/SH-104-105 errata, lib/core fixed as bugfix, SH-73 ruled a bug, per-item idiom-card corrections | View the external assessment |
| [reviews/2026-11-22-grokbot-architecture-assessment-eval.md（中文）](reviews/2026-11-22-grokbot-architecture-assessment-eval.md) | GrokBot external architecture assessment check: scale/tests/capacity/licence agree item by item; 3 factual errors (built-in layer budget, issues count, `atomic` classification); no new architecture items | View the external assessment |
| [reviews/2026-11-22-kimi-v088-review-eval.md（中文）](reviews/2026-11-22-kimi-v088-review-eval.md) | Kimi v0.88 review check: not a GrokBot review; D4/D5/D6 closed, D2 awaits SH-110; `MAX_FUNCS` 475/512 is the old number; CLI `warn` ruled to move ahead to the next v0.x (SH-115) | View the external assessment |
| [reviews/2026-11-22-four-external-guides-eval.md（中文）](reviews/2026-11-22-four-external-guides-eval.md) | Check of four external guides: the quick tour has 4 samples that do not run (ADT syntax/recursion/Box API/`#include`) and 3 layout-semantics errors; the memory/performance guides each need 4 fixes; the idiom card is archived and stale | View the external documentation assessment |
| [reviews/2026-11-22-arena-rename-proposal-eval.md（中文）](reviews/2026-11-22-arena-rename-proposal-eval.md) | Check of the `std::arena` rename proposal: the module/type naming premise does not hold; selfhost has zero `import std::`, so path B is not triggered; the real to-do is the arena contradiction between std-catalog and guide/battle | View the proposal assessment |
| [reviews/2026-11-22-kimi-opinion-on-grok-eval.md（中文）](reviews/2026-11-22-kimi-opinion-on-grok-eval.md) | Check of Kimi's meta-review of GrokBot: test/README already opened TEST-26; DOC-87 already covers `lib/core` + `core::*`; SH-110 "fix in progress" does not hold; positioning/GPL remain to be ruled | View the meta-review |
| [reviews/2026-11-22-lib-core-proposal-eval.md（中文）](reviews/2026-11-22-lib-core-proposal-eval.md) | lib/core proposal check: the body agrees with DOC-87 and was moved ahead to the pre window; AutoDrop is not a trait, there is a LANG-23 timing conflict, and `CT → Ct` needs a separate ADR | View the proposal assessment |
| [reviews/2026-11-23-json-v11-proposal-eval.md（中文）](reviews/2026-11-23-json-v11-proposal-eval.md) | JSON v1.1 proposal check: recursive ADT layout, ADT methods/glue, `map binding`, `match` expressions — 6 items do not hold; suggests arena/struct wrapping or the LANG-27 prerequisite first | View the proposal assessment |
| [reviews/2026-12-02-generated-c-quality-review.md（中文）](reviews/2026-12-02-generated-c-quality-review.md) | Generated-C quality review: G1–G4 measurements over 15 corpora, CQ-1…CQ-14 and EXP-1…6 experiments | Basis for TEST-30 / SH-130/131/132 |
| [reviews/2026-12-01-full-project-review.md（中文）](reviews/2026-12-01-full-project-review.md) | Full-project review: 24 findings (FR-01…FR-24) and their fix windows (the basis for the v1.2.x quality-gate and docs batch) | Source of this batch's cards |
| [reviews/2026-12-01-full-project-review-assessment.md（中文）](reviews/2026-12-01-full-project-review-assessment.md) | Disposition of that review: accepted / partial / rejected per item, with windows | View the ruling |
| [reviews/（中文）](reviews/) | Historical full reviews (v0.77): network hang, missing governance gates, unclosed ledger, phase-ID migration, documentation drift; the network hang and the C-boundary cwd were fixed before v0.88 | Trace back |
| [../issues/README.md（中文）](../issues/README.md) | Review-finding ledger (one file per item, with status and disposition) |
| [history/README.md（中文）](history/README.md) | Historical archive index: design records and review reports of closed phases |

Directory-level notes: [../selfhost/README.md（中文）](../selfhost/README.md) (four compiler generations and the gate scripts),
[../test/README.md（中文）](../test/README.md) (test layers), [../test/bindings/README.md（中文）](../test/bindings/README.md) (binding conventions).

## Documentation conventions (checked by `test/docs/check-docs.py`)

1. **Language**: Chinese is normative; the English text is a parallel mirror `X.en.md` next to
   each Chinese file (the root README keeps [README.en.md](../README.en.md), and this page's
   mirror is [README.en.md](README.en.md)), informative only; AI agents read Chinese only.
   An English file carries a `> English · [中文](X.md)` switch line at the top and no
   `## English` section in its body.
2. **Relative links must resolve and `#fragment` must hit**. Section anchors are compared by
   GitHub slug (Chinese preserved, punctuation dropped, duplicate headings get `-1` in order;
   inline code in the target heading participates in the slug); line anchors `#L10` /
   `#L10-L20` only check `1 <= a <= b <= line count`. `docs/history/**` is a frozen snapshot
   and is exempt as a whole; anchors written against the line numbers of their own date in
   historical issues / battles are registered one by one in `FRAGMENT_EXEMPT` in
   [check-docs.py（中文）](../test/docs/check-docs.py), and a new dead anchor still turns red.
   Path exemption: links under `docs/history/reports/**` to the then-existing, now-deleted
   `selfhost/ast/**` and `selfhost/src/**` (historical snapshots, the body is not rewritten).
3. **Version token**: every `vX.Y.Z` in `README.md` and this page must be the current version
   (taken from `CTC_VERSION` in `selfhost/ct-ast/main.ct`).
   Historical versions appear only in the version records of [history/phase-log.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md)
   and [history/（中文）](history/README.md).
4. **Hard-gate count**: the hard-gate count written in `README.md`, this page and
   [glossary.md（中文）](glossary.md) must equal the number `selfhost/check-all.sh` actually runs
   (currently 10 hard gates).
5. **Phase status**: the status line of `docs/design/phase*.md` (done / in progress / planned)
   must agree with the brief phase table in [roadmap.md（中文）](roadmap.md)
   (✅ / 🟨 / ⬜); detailed evidence is in [history/phase-log.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md).
6. **Roadmap and log**: [roadmap.md（中文）](roadmap.md) is only a brief index and carries no
   per-phase narrative; per-phase details, version records and full decisions are in
   [history/phase-log.md（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md).
7. **ADR and battle supersession**: the battle card's `superseded-by` and the ADR's
   `superseded-battles` must agree in both directions; a missing side is red (structured
   check, not free-text comparison).
8. **Briefing and spec sync**: the briefing in the appendix of `docs/idioms.md` is compressed
   second-hand fact; every numbered claim must cite a `§N` of `language-spec.md`, and that
   section number must exist in the spec body; a stale or missing section number is red.
   While `idioms.md` is not in the tree the checker skips this rule; it switches on as soon
   as the file lands.

The checker is [../test/docs/check-docs.py（中文）](../test/docs/check-docs.py), wired into `check-all.sh`. Run it with `python3 test/docs/check-docs.py`; `bash` returns rc=2 because of the interpreter mismatch.
