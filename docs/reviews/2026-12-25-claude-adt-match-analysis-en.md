# ADT / `match` adoption in the self-hosted compiler — analysis report

> **Source**: Claude (external review). Baseline `HEAD` `e3d240ade` (`v1.9.0-121-ge3d240ade`).
> Archive copy — original `file:///` container links converted to repo-relative paths.
> Chinese translation: [2026-12-25-claude-adt-match-analysis-zh.md](2026-12-25-claude-adt-match-analysis-zh.md).

Scope: `selfhost/ct-ast/**/*.ct` at HEAD `e3d240ade` (compiler `ct-ast v1.9.0`, built from `bootstrap/ct-ast`).
Read-only analysis — no repository files were changed. Counts strip comments and string literals; they are regex approximations, good for order of magnitude.

## 1. Bottom line

The selfhost **does** use `match`, but only as an **exhaustive `switch` over C-style enums**. The part that makes ADTs worth having — **variants that carry payloads, destructured by patterns** — is used **0 times** in 118,654 lines. The compiler still encodes every real sum type by hand: an `int kind` plus generic slots (`a/b/c/d`, `target_a/target_b/target_key`) plus `#define` constants.

There are three root causes, from largest to smallest:
1. **A policy lock**: "don't turn the node pool / `kind` into an ADT" is listed as a non-goal, and the acceptance gates allow only like-for-like micro-replacements.
2. **A broken promise**: the Typed IR was supposed to become an ADT, but it was built as flat `int kind` rows too.
3. **Real language gaps**: the built-in `Option`/`Result` can't be matched, there are emitter sharp edges, and converting a "view" from `int` is unchecked.

## 2. Measurements

| Metric | Count |
| --- | ---: |
| `enum` ADT declarations | 7 |
| …variants **with payload** | **0** |
| ADT constructors with arguments (`T.V(x)`) | **0** |
| Match arms that bind payload values | **0** |
| Expression `match` (`yield`) | **0** |
| `match` statements total | 75 |
| …on an int→ADT "view" `(XKind){ .tag = k }` | 63 |
| …on a raw `int` with literal patterns | 12 |
| …with a `_` wildcard arm | 61 (~81%) |
| `.kind ==/!= X_*` comparisons | 443 |
| `k/nk/kind ==/!= X_*` comparisons | 1,127 |
| `else if` | 783 |
| Integer `#define` constants | 3,604 |
| …of which `#define N_*` (node kinds), spread over 48 files | 1,357 |
| Structs with an `int kind;` field | 35 |
| `return -1;` sentinels | 3,169 |

All 7 ADTs are payload-free tag lists: `NodeKind` ([Arena.type.ct:34](../../selfhost/ct-ast/ast/Arena.type.ct#L34)), `TExprKind`/`TStmtKind` ([TModuleTypes.type.ct](../../selfhost/ct-ast/tir/TModuleTypes.type.ct#L115)), `LExprKind`/`LStmtKind` ([LModule.type.ct:216](../../selfhost/ct-ast/lir/LModule.type.ct#L216)), and `OwnDecision`/`OwnPlaceKind` ([OwnershipPlanner.type.ct:137](../../selfhost/ct-ast/semantics/OwnershipPlanner.type.ct#L137)). By the language's own rule (D84-1), they only count as ADTs because of the empty `()` after each variant.

Where the matches are: `emit` 37, `semantics` 11, `tir` 9, `grammar` 8, `lir` 7, `diag` 2, `cli` 1. `grammar/` makes 205 `kind` comparisons but has only 8 matches.

## 3. What the code actually looks like

**Hand-rolled sum types are still the norm.** One clear example is the call target in TIR:

- [Texpr](../../selfhost/ct-ast/tir/TModuleTypes.type.ct#L85-L109) carries `target_kind`, `target_a`, `target_b` and `target_key`. Which fields mean something depends on `target_kind`. That is a payload ADT written out by hand: `Direct(int fn) | Var(int v) | Virtual(key, slot) | Builtin(…) | …`.
- The `RT_*` codes are `#define`d in three separate files ([LowerExpr.type.ct:96](../../selfhost/ct-ast/lir/LowerExpr.type.ct#L96-L102), [LowerTypes.type.ct:60](../../selfhost/ct-ast/lir/LowerTypes.type.ct#L60), [LirExpect.type.ct:72](../../selfhost/ct-ast/lir/LirExpect.type.ct#L72)).
- [TModule.type.ct:779](../../selfhost/ct-ast/tir/TModule.type.ct#L779) matches on the bare literals `0 … 8` and ends with `_ => { }`, so it gets neither names nor exhaustiveness.
- The AST `Node` ([Arena.type.ct:121](../../selfhost/ct-ast/ast/Arena.type.ct#L121)) works the same way: `int kind` plus untyped slots `a b c d aux num`, whose meaning per kind is documented only in comments "where the nodes are built".

**The "view" idiom.** A typical match ([Memory.type.ct:355](../../selfhost/ct-ast/semantics/Memory.type.ct#L355)) looks like this:

```ct
k = (*self->arena->node(e)).kind;          // must bind a local first (sharp edge)
match ((NodeKind){ .tag = k }) {
    NodeKind.NK_VAR() => { return 1; }
    NodeKind.NK_MEMBER() | NodeKind.NK_ARROW() => { … (*self->arena->node(e)).a … }
    _ => { }
}
```

Each arm then reaches back into the untyped `.a/.b/.text2` slots. Two things are lost: the type system never learns what the slots mean, and the `_` arm throws away exhaustiveness.

## 4. Hazards of the current idiom (verified)

1. **An out-of-range tag silently runs the last arm.** `match` is emitted as an `if/else` chain whose last arm is a bare `else`, because exhaustiveness was "proven" at parse time. A view built from an arbitrary `int` breaks that proof. I tested this with the seed-built compiler: `match ((K){ .tag = raw })` with variants `A, B, C`, and `raw = 99`, **returns C's value (2)**. There was no diagnostic and no trap.
2. **Three sources of truth.** Every kind exists as `#define N_*` (copied into each unit), as an ADT variant list, and as an external sync check (`p88_emit`, `tools/lower_kind_check.py`). The tag == number invariant is held together by tooling, not by the language.
3. **Wildcards cancel the main benefit.** About 81% of matches have `_`, so adding a node kind won't flag those sites. The opt-in `--types` lint (R84-2) only reports *unnecessary* wildcards. It does not warn about wildcards over view types.
4. **The workaround is still in the code.** In method bodies, `self` is not rewritten inside a compound literal, so the subject has to be bound to a local first. The comment at [Memory.type.ct:434](../../selfhost/ct-ast/semantics/Memory.type.ct#L434) records this.

As a control, the same probe with a payload ADT (`Tgt.Virtual("x", 3)` matched as an expression `match`) compiled and ran correctly. **The feature itself works; the selfhost just doesn't use it.**

## 5. Root causes

### 5.1 History: the bootstrap chain couldn't compile ADTs
Until the `v1-PH-0` seed cutover, the L2 bootstrap could not compile ADT/`match` (battle/p88-emit-match: "语法新特性在引导链支持前不得写进 ct-ast 源码"). So for the period in which the compiler's data model was settled (PH-84…88), ADTs were **forbidden** in selfhost source. PH-87/88 instead sliced the code into "one discriminant read + per-kind functions", designed so it could be "mechanically replaced" by `match` later. That is exactly what happened in v1-PH-0 S0.5, and the result is the payload-free view.

### 5.2 Policy: a non-goal resting on a weak anchor
- [dogfooding.md §2 D4 / §4](https://github.com/samxxu/ct-governance/blob/main/docs/planning/dogfooding.md#L42) and [s8b-remaining-construction.md](https://github.com/samxxu/ct-governance/blob/main/docs/design/s8b-remaining-construction.md#L14) say: "节点池 `kind` 不改 ADT（D32 布局契约不动）".
- "D32" is not a `D-xxx` decision ([D-032](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-032.md) is about C-boundary manifests). It traces back to a phase-9 review item ("节点表示（D32）: struct Node 池 + kind", see the [v0-PH-9 card](../phases/v0-PH-9/card.md)). A design choice from 2+ years ago is being cited as a frozen contract that was never re-decided once ADTs existed.
- D4 was then narrowed to "only same-subject `else if` chains with ≥3 arms". At most this can turn chains into views. It **cannot** introduce payloads.

### 5.3 Broken promise: the Typed IR was meant to be the ADT
[language-spec §4.75](../language-spec.md#475-发射器的判别式切片与自举不动点轮数v0-ph-88实现内部) says: "视图是过渡拼写，v1.2 的 Typed IR 把节点树本身改成 ADT 后可直接匹配。" Yet TIR/LIR (written later, from scratch) copied the flat-row design. `Texpr`/`Tstmt`/`Lexpr` use `int kind` + `kids[]` + generic `aux/num/text/target_*`, and `TExprKind` is again a "typed view" (S10/SH-126 B4 comment). TIR/LIR was **greenfield code** that the "D32" argument never covered, and the chance to use ADTs there was not taken.

### 5.4 The acceptance regime rewards micro-replacements
Every slice must keep user-corpus C byte-identical, pass a 2-round seed fixpoint, re-pin `p85`/`p88` and the emit-size budgets, and touch one domain per slice. The earlier analysis ([2026-11-30-selfhost-dogfooding-analysis.md §4.1](https://github.com/samxxu/ct-governance/blob/main/docs/design/2026-11-30-selfhost-dogfooding-analysis.md)) reached the same conclusion for containers and strings: "口径问题，不是执行问题". A payload ADT changes struct layouts and touches about 1,100 `.a/.b` access sites. Under these rules it is close to impossible to get through.

### 5.5 Language and implementation gaps that make ADTs less attractive
| Gap | Effect on selfhost |
| --- | --- |
| Built-in `Option`/`Result` are structs, **not matchable** (§4.73 S6 boundary) | The most common sum types in a compiler (lookup hit/miss, success/error) can't use `match`, so code falls back to `-1` sentinels (3,169) and `int *out` params |
| An int→ADT view has **no checked conversion** | The view idiom is unsafe (§4 item 1), and there is no `T.from_tag(k)` / `try_from` |
| `match` is emitted as an `if/else` chain, not `switch` | 84-arm dispatch in hot paths is a linear compare chain unless the C compiler converts it back; this also produces the silent last-arm fallthrough |
| Compound-literal `self` sharp edge; missing unit prefix in `return` compound literals | Extra friction; the subject must be bound to a local first |
| Patterns don't look through pointer payloads; or-patterns can bind non-integers only at the same offset; a guard sends the whole function back to the AST seam | Patterns over a pointer-heavy tree are weak |
| Owning payloads use retain/release "shallow sharing" | Perceived (unmeasured) cost for hot IR rows; no data either way |
| Expression `match` is ADT-only, with no `defer`/`own` in arms | Fewer places it fits |

## 6. Where a payload ADT would actually pay off (ranked)

| # | Candidate | Why | Risk |
| --- | --- | --- | --- |
| 1 | `Texpr` call target (`target_kind/a/b/key`, `RT_*` ×3 files) | A real sum type with per-variant fields, local to `tir`/`lir`; no effect on user goldens | Low |
| 2 | `OwnDecision` / ownership plan results | Decisions that need extra data (which var, which temp) are carried beside the enum | Low–medium |
| 3 | New TIR/LIR row kinds | Greenfield; this is where §4.75 said the ADT would go | Medium (layout, seed) |
| 4 | Fallible lookups (`-1` / `int *out`) | Needs built-in `Option`/`Result` to be matchable first (or a user-declared `Option<T>` shadowing them, S6b) | Medium |
| 5 | AST `Node` | Largest gain, but about 1,100 slot accesses plus the arena layout | High; only after the "D32" question is re-decided |

## 7. Recommendations (each needs your confirmation before any code change)

1. **Language first, cheap and safe.** (a) A checked conversion from an int to a view (an out-of-range tag traps or hits a `_` arm instead of the last variant). (b) Make built-in `Option`/`Result` matchable (`Some(v)`/`None()`, `Ok(v)`/`Err(e)`). (c) Fix the compound-literal `self` sharp edge. (d) Optionally emit `switch` for tag dispatch when no arm contains `break`/`continue` that targets an outer loop.
2. **Re-decide the "D32" non-goal** as a proper `D-xxx` decision: either confirm it with today's reasons (cache locality, arena indices, migration cost) or scope it to the AST pool only and explicitly allow payload ADTs in TIR/LIR.
3. **Pilot one payload ADT**: candidate #1 (call target). Measure LOC, the number of `#define`s removed, emitted-C size, and compile time. That gives real data for or against wider use.
4. **Ratchet:** add to the dogfood metrics `payload variants ≥ N`, plus a lint warning for `_` on view-type matches, so new kinds don't silently fall into wildcards.
5. **Rule for new code:** any new IR row "kind" must be declared as an ADT. No new `#define X_*` kind families.
