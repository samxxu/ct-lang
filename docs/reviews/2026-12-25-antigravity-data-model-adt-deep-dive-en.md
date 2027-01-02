# Deep-Dive Analysis: Refactoring `selfhost/ct-ast`'s Core Data Model Toward Payload ADTs

> **Source**: antigravity (external deep-dive). Archive copy — original `file:///` container links converted to repo-relative paths.
> Chinese translation: [2026-12-25-antigravity-data-model-adt-deep-dive-zh.md](2026-12-25-antigravity-data-model-adt-deep-dive-zh.md).

> **Snapshot**: `HEAD` `d844ae0b0` (`v1.9.0-121+`, `2026-12-25`, post-`D-78`/`D-79` & `SH-230` landing)  
> **Scope**: Read-only architectural & empirical analysis of `selfhost/ct-ast/**` core data models — AST `Arena`/`Node`, TIR (`Texpr`/`Tstmt`/`Tdecl`), LIR (`Lexpr`/`Lstmt`/`Lblock`), and supporting row types — answering whether and how the legacy flat `int kind` data model can move to payload ADTs.  
> **Context**: Builds directly on [LANG-79](../../issues/lang/lang-79-adt-match-ergonomics-wave0.md), [SH-230](../../issues/selfhost/sh230-dogfood-metrics-adt-signals.md), [2026-12-25-claude-adt-adoption-proposal-en.md](2026-12-25-claude-adt-adoption-proposal-en.md), and [battle/d045-symbols-vec/verdict.md](../../battle/d045-symbols-vec/verdict.md).

---

## 1. Executive Answer

**Yes — partially and incrementally, with a sharp architectural dividing line between IR layers:**

1. **TIR and LIR core rows (`Texpr`, `Tstmt`, `Tdecl`, `Lexpr`, `Lstmt`, `Lblock`) CAN and SHOULD be refactored in place to a "Common Header + Embedded Payload ADT" data model.** Live measurements prove that TIR and LIR are **100% single-producer, cross-pass immutable IRs** (`0` downstream writes in `lir/` for TIR and `0` in `emit/` for LIR), have small constructor surfaces (`41` TIR / `84` LIR allocation sites), separate generic `kids[]` traversal from variant payload fields, and match **zero-copy by pointer** (`match (&s->body)`). On `struct Lstmt` (currently **`248 B`**, 42 flat fields), this refactor **cuts per-statement memory by 45–61%** while adding compile-time variant safety.
2. **AST `Arena` (`struct Node`, `96 B`, 84 variants) should NOT be converted into an 84-variant payload ADT today — nor behind a monolithic 84-variant by-value `Arena.view(n)` (`NodeView`).** Live measurements show `Node` is **3.4× larger in blast radius** than prior estimates (`4,969` direct `->node(...).FIELD` accesses, `3,752` slot accesses, `995` writes) AND is **mutated in place across 4 modules** — including **`61` in-place writes inside the legacy AST emitter (`EmitWriters.h.ct` / `EmitInvariant.type.ct`)**, 7 of which overwrite `Node.kind` in place! Meanwhile, a monolithic by-value `NodeView` incurs a hidden **~64 B value-copy + double 84-way dispatch** on every read while leaving all 995 writes untyped.
3. **The realistic adoption ceiling** without a v2.0 frontend rewrite is **~85–95% payload-ADT coverage in TIR/LIR/Diag/Ownership** (`14–18` payload ADT `enum`s, `~160–200` payload variants, `~250–350` payload-binding `match` arms, **`synthetic_match_cast: 63 → 0`**, **`tag_define_copies: 2,156 → 0`**), while keeping AST `Node` flat with a **strongly-typed `NodeKind` tag** (and narrow subset views/builders where helpful) until the legacy AST emitter retires behind LIR.

---

## 2. Load-Bearing Empirical Measurements (`d844ae0b0`)

### 2.1 Exact LP64 `sizeof` of Every Core Row Struct (Measured via `gcc` on `bootstrap/ct-ast/*.h`)

| Layer | Struct (`bootstrap/ct-ast`) | Source (`selfhost/ct-ast`) | Fields | Current `sizeof` | Estimated Embedded-ADT `sizeof` | Memory Delta |
| --- | --- | --- | ---: | ---: | ---: | --- |
| **LIR** | `struct lir_Lstmt` | [LModuleTypes.type.ct:54](../../selfhost/ct-ast/lir/LModuleTypes.type.ct#L54) | **42** | **`248 B`** | **`136 B`** *(or **`96 B`** w/ cold `DeclMeta`)* | **`−45%` to `−61%`** |
| **LIR** | `struct lir_Lblock` | [LModuleTypes.type.ct:99](../../selfhost/ct-ast/lir/LModuleTypes.type.ct#L99) | 23 | `120 B` | `~96 B` (term ADT `LBlockTerm`) | `−20%` |
| **TIR** | `struct tir_Tdecl` | [TModuleTypes.type.ct:48](../../selfhost/ct-ast/tir/TModuleTypes.type.ct#L48) | 21 | `112 B` | `~88 B` | `−21%` |
| **TIR** | `struct tir_Texpr` | [TModuleTypes.type.ct:85](../../selfhost/ct-ast/tir/TModuleTypes.type.ct#L85) | 18 | `104 B` | `~80–88 B` (`CallTarget` + `TExprBody`) | `−15%` to `−23%` |
| **AST** | `struct ast_Node` | [Arena.type.ct:121](../../selfhost/ct-ast/ast/Arena.type.ct#L121) | 16 | **`96 B`** | `~88 B` (if embedded) / `96 B` (typed tag only) | `0%` to `−8%` |
| **TIR** | `struct tir_Tstmt` | [TModuleTypes.type.ct:155](../../selfhost/ct-ast/tir/TModuleTypes.type.ct#L155) | 15 | `88 B` | `~72 B` | `−18%` |
| **LIR** | `struct lir_Lexpr` | [LModuleTypes.type.ct:39](../../selfhost/ct-ast/lir/LModuleTypes.type.ct#L39) | 12 | `80 B` | `~72 B` | `−10%` |
| **Small** | `Lrawc` / `Lcleanup` / `Tcleanup` / `Tedge` | `LModuleTypes` / `TModuleTypes` / `TGraph` | 5–6 | `32–40 B` | `24–32 B` | `−20%` |

### 2.2 The Architectural Asymmetry: Read/Write & Cross-Pass Mutation Matrix

This is the single most load-bearing measurement in the codebase. It explains *why* AST `Node` and TIR/LIR behave like two completely different problems:

| Core Model | Direct Accesses | Constructors | Producer Module Writes | Downstream Module Writes | Downstream Module Reads | Generic Child Model |
| --- | ---: | ---: | --- | --- | --- | --- |
| **AST `Node`** | **`4,969`** (`3,752` slot-only + `1,217` common) | **`182`** (`ps_new_node`) | `grammar`: `920` | **`emit`: `61`**, **`semantics`: `11`**, **`cli`: `3`** (**`75` cross-pass writes!**) | `emit`: `1,748`, `semantics`: `401`, `grammar`: `1,419` | **`14` uniform `a/b/c/d` walkers** + `next` intrusive list (`392` refs) |
| **TIR `Texpr`** | `671` | **`7`** (`tmod_new_expr`) | `tir`: `15` | **`0`** (`lir`: `0`!) | `lir`: **`610`** | Separate `kids[]`/`nkids` (`341` refs) |
| **TIR `Tstmt`** | `639` | **`26`** (`tmod_new_stmt`) | `tir`: `17` | **`0`** (`lir`: `0`!) | `lir`: **`598`** | Separate `kids[]`/`nkids` |
| **TIR `Tdecl`** | `101` | **`8`** (`tmod_new_decl`) | `tir`: `15` | **`0`** (`lir`: `0`!) | `lir`: **`70`** | Separate `params[]`/`traits[]` |
| **LIR `Lexpr`** | `534` | **`45`** (`lmod_new_expr`) | `lir`: `114` | **`0`** (`emit`: `0`!) | `emit`: **`307`** | Separate `kids[]`/`nkids` |
| **LIR `Lstmt`** | `475` | **`31`** (`lmod_new_stmt`) | `lir`: `123` | **`0`** (`emit`: `0`!) | `emit`: **`246`** | Separate `kids[]`/`nkids` + `cleanups[]` |
| **LIR `Lblock`** | `223` | **`8`** (`lmod_new_block`) | `lir`: `23` | **`0`** (`emit`: `0`!) | `emit`: **`50`** | Separate `stmts[]`/`cleanups[]` |

#### Key AST `Node` Cross-Pass Mutation Evidence (Why `Node` Is Not an Immutable Tree)
1. **In-place `Node.kind` rewriting during C emission (7 sites in legacy `EmitWriters.h.ct`)**:
   - [EmitWriters.h.ct:2219-2222](../../selfhost/ct-ast/emit/EmitWriters.h.ct#L2219-L2222) (`em_hoist_matches`), `:2596-2599`, `:6231-6298`, `:6519-6522` all **overwrite an arbitrary AST node in place into `N_VAR`** (`.kind = N_VAR; .text2 = mval; .text3 = ""; .aux = 0;`) so subsequent emission reads the hoisted temp name!
2. **Temporary linked-list splicing of `N_BLOCK` during emission**:
   - [EmitWriters.h.ct:7749-7763](../../selfhost/ct-ast/emit/EmitWriters.h.ct#L7749-L7763) (`emit_match_arm`) prepends binding `decl` nodes onto `(*node(b)).a` / `.next`, calls `emit_node(b)`, and then **restores `(*node(b)).a = save`**!
   - [EmitInvariant.type.ct:312-337](../../selfhost/ct-ast/emit/EmitInvariant.type.ct#L312-L337) rewrites `N_DEFER`/`N_BLOCK` `.b`/`.next` pointers in place.
3. **Semantic & CLI AST mutations**:
   - [TypeInfer.type.ct:559,1147-1313](../../selfhost/ct-ast/semantics/TypeInfer.type.ct#L1147-L1313) mutates `sflags`, `aux`, `a`, `text`, `text2` on `N_BOX` / binding-conversion nodes; [Driver.h.ct:469,473,1352](../../selfhost/ct-ast/cli/Driver.h.ct#L469-L473) concatenates unit ASTs via `prog.a` and `last.next`.
4. **Crucial observation**: **ALL 61 `emit/` mutations live in the legacy AST emitter (`EmitWriters` + `EmitInvariant`); `LirPrint.type.ct` has ZERO `Node` writes!** That means the AST's worst mutation barrier is tied directly to `--ir=off` (`EmitWriters`) staying alive as the oracle ([Driver.h.ct:1413](../../selfhost/ct-ast/cli/Driver.h.ct#L1413)).

---

## 3. Real Barriers: Separating Technical Limits from Policy Locks

### 3.1 Real Technical Barriers (Verified in Compiler Source)

| # | Technical Barrier | Evidence (`file:line`) | Blocks TIR/LIR? | Blocks AST `Node`? | Workaround / Fix |
| --- | --- | --- | --- | --- | --- |
| **T1** | **No mutable pattern bindings (`ref mut`) and no direct `.u` union access** | [adt-patterns.md §3](https://github.com/samxxu/ct-governance/blob/main/docs/design/adt-patterns.md#L56) (bindings are by-value copies), [ExprSubscript.type.ct:606](../../selfhost/ct-ast/grammar/ExprSubscript.type.ct#L606) (`.tag`/`.u` hidden) | **No** (TIR/LIR are write-once in 1 module!) | **Yes — Hard** (`75` cross-pass writes + `920` incremental parser writes) | Construct TIR/LIR variants once (or via named payload structs); for AST, wait or add `&mut` variant access |
| **T2** | **Positional-only ADT constructors (no named fields, no defaults)** | [ExprAdtCtor.h.ct:439,508](../../selfhost/ct-ast/grammar/ExprAdtCtor.h.ct#L439) (`'%s.%s' takes %d argument(s)`) | **Manageable** — wrap large variants (`LS_DECL` 12 fields) in a 1-field named `struct LDeclData`! | **Yes** (182 incremental `ps_new_node` sites setting 1–10 fields over 50–150 lines) | Pattern: `LStmtBody.Decl(struct LDeclData d)` lets callers build `d` with named fields (`d.name = ...; d.spelling = ...;`) and pass 1 arg! |
| **T3** | **By-value `Arena.view(n)` double-dispatch + ~64 B struct copy** | `Node` widest variants (`N_FUNC`, `N_MCALL`) use ~56 B → `sizeof(NodeView) ≈ 64 B` copied on every call + 84-way dispatch inside `view()` AND again at caller | **N/A** (TIR/LIR match **by pointer `match (&row->body)`** = 0-byte copy!) | **Affects `NodeView` (W3)** — hurts hot-path 1-kind checks (`939` `== N_*` guards!) | Prefer **pointer-to-ADT `match (&row->body)`** (already supported: [EmitWriters.h.ct:7609](../../selfhost/ct-ast/emit/EmitWriters.h.ct#L7609), [StmtMatch.type.ct:1957](../../selfhost/ct-ast/grammar/StmtMatch.type.ct#L1957)!) |
| **T4** | **Generic child traversal coupling** | AST: `14` generic `a/b/c/d` walkers ([EmitWriters.h.ct:2227](../../selfhost/ct-ast/emit/EmitWriters.h.ct#L2227), [Memory.type.ct:452](../../selfhost/ct-ast/semantics/Memory.type.ct#L452), [TBuilder.type.ct:1503](../../selfhost/ct-ast/tir/TBuilder.type.ct#L1503)) | **No** (TIR/LIR already keep `int *kids; int nkids;` outside variant fields!) | **Yes** (moving `a/b/c/d` into a union breaks all 14 generic walkers) | For TIR/LIR, keep `kids`/`nkids` in the common header! For AST, requires an `Arena::children(n, out[4])` helper |
| **T5** | **Bootstrap staging lag** | New syntax (`LANG-79` E1/E3/A1) cannot be used inside `selfhost/` until promoted into `bootstrap/ct-ast/` | One-time sequencing step | Same | Land `LANG-79` + seed refresh first; migrate selfhost second |

### 3.2 Non-Barriers (Confirmed Safe — Often Misperceived as Blockers!)

| Perceived Blocker | Verified Reality (`file:line`) |
| --- | --- |
| **`D-045` / `module_check --externals` header bloat** | **NOT a blocker for non-owning payload ADTs!** [DeclWriter.type.ct:816](../../selfhost/ct-ast/emit/DeclWriter.type.ct#L816) checks `adt_owns(...)` before emitting `_retain`/`_release`. ADTs carrying `int`, `long`, `const char *`, `int *`, or plain `struct`s emit **`0` extra `extern` functions** and **`0` retain/release calls** (verified on `bootstrap/ct-ast/{Arena,TModuleTypes}.h`). *(Only embedding owning `Vec<T>`/`String` inside an ADT triggers `D-045` externals!)* |
| **Compiler capacity limits (`MAX_ADT_VARIANTS` / `MAX_ADT_FIELDS`)** | **NOT a blocker!** [Symbols.type.ct:1092-1100,4280-4313](../../selfhost/ct-ast/symbols/Symbols.type.ct#L1092-L1100): `MAX_ADTS (64)`, `MAX_ADT_VARIANTS (96)`, `MAX_ADT_FIELDS (8)` are **initial capacities** that grow dynamically to `CAP_LIMIT = 65536`. |
| **Pointer-to-ADT `match` overhead** | **ZERO-COPY ALREADY WORKS!** [StmtMatch.type.ct:1957](../../selfhost/ct-ast/grammar/StmtMatch.type.ct#L1957) sets `is_ptr = 1` for `struct MyAdt *`, and [EmitWriters.h.ct:7609](../../selfhost/ct-ast/emit/EmitWriters.h.ct#L7609) emits `struct MyAdt *_ct_match0 = (&s->body);` (8-byte pointer, zero struct copy!). |

### 3.3 Pure Policy / Historical Barriers (Can Be Re-Decided by USER)

1. **"D32" (`docs/phases/v0-PH-9/card.md:61`)**: Originated in Phase 9 solely to work around L2's obsolete `MAX_STRUCT` cap (`typedef struct` didn't count against `MAX_STRUCT`). It was never a formal `D-xxx` decision and never applied to greenfield TIR/LIR (which [language-spec.md §4.75](../../docs/language-spec.md#475-发射器的判别式切片与自举不动点轮数v0-ph-88实现内部) originally promised would use ADTs!). Re-scoping D32 formally to *"AST `Arena` flat layout stays frozen while `EmitWriters` is live; TIR/LIR and non-arena rows are explicitly open to embedded payload ADTs"* removes the policy lock cleanly.
2. **Procedural `p88` / `check-seed` re-pinning**: `D-017` Layer 2 already permits compiler-internal C to change when user-corpus goldens (`33/33`) stay byte-identical and `check-seed` passes two rounds. Only one-slice-per-row discipline is needed.

---

## 4. Evaluating All 5 Architectural Paths & Middle-Ground Designs

| Path | Description | `Lstmt` / `Node` `sizeof` | Copy & Dispatch Cost | Write-Side Safety | Read-Side Safety | Blast Radius | Incremental? | Verdict |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **Path 0** | **Wave 0 (`LANG-79`) + Wave 1 small pilots only** (`Warn`, `Lrawc`, `Lcleanup`, `Tcleanup`, `Tedge`, `CallTarget`, `LowerConfig`) | `248 B` / `96 B` (unchanged) | Unchanged | Small rows only | Small rows only | Low (~6 slices) | Yes | Good **Stage 1**, but leaves ~95% of core IR sum types flat |
| **Path 1** | **Monolithic `Arena.view(n) -> NodeView`** (Claude W3 standby) | `96 B` storage + **`~64 B` stack copy/call** | **High**: double 84-way dispatch + 64 B copy per call | **None** (`995` writes stay raw `.a/.b`) | Good (only at callers that opt in) | Medium–High (`7–8` M slices across 4 domains) | Yes | **Weak ROI as an 84-variant monolith** — better replaced by Path 2 + narrow subset views |
| **Path 2 (Recommended)** | **Hybrid: "Common Header + Embedded Payload ADT" on Write-Once TIR & LIR + Typed Tag Enum on AST `Node`** | **`Lstmt`: `248 B → 136 B` (`−45%`)** or **`96 B` (`−61%`)**; `Node`: `96 B` | **Zero-copy `match (&s->body)`** + single `switch` (E2) | **Full** on TIR/LIR + small rows | **Full** on TIR/LIR; typed tag on AST | **Medium** (each TIR/LIR row isolated to 2 modules: `7–45` constructors/row!) | **100% incremental** (1 row type per slice!) | **Optimal Sweet Spot** |
| **Path 3** | **Split AST into Typed Sub-Arenas (`ExprPool`, `StmtPool`, `DeclPool`, `PatPool`)** (`rustc`/`zig` design) | `~40–56 B` per sub-pool | Zero-copy `match (&exprs[id])` | **Full** across entire compiler | **Full** across entire compiler | **Very High** (`4,969` Node sites, `182` constructors, `EmitWriters` rewrite) | Hard while `EmitWriters` is live | **Right v2.0 target**, ONLY *after* `EmitWriters` AST body-emitter retires behind LIR |
| **Path 4** | **Convert flat `struct Node` directly into one 84-variant payload ADT** (Claude Option B) | `~88 B` | Zero-copy `match (&node->body)` | Full, **but blocked by T1/T2/T4** | Full | **Extreme** (`4,969` sites + `75` cross-pass writes + `14` walkers + `182` ctors) | No (flag day) | **Reject** — maximum pain without fixing the 84-kind monolith |

---

## 5. Deep Design of the Recommended Middle Ground (Path 2)

### 5.1 Pattern A: "Common Header + Embedded Payload ADT + Named Struct for Large Variants" (for TIR & LIR)

Take `struct Lstmt` ([LModuleTypes.type.ct:54-97](../../selfhost/ct-ast/lir/LModuleTypes.type.ct#L54-L97), currently `248 B` / 42 fields) as the flagship design:

```ct
// Large variants (>4 fields) carry a named plain struct -> avoids positional-arg hell (T2)
// and keeps 0 externals / 0 retain-release (non-owning pointers/ints only)!
pub struct LDeclData {
    int type;
    int init_expr;
    const char *name;
    const char *dims;
    const char *spelling;
    const char *attr;
    const char *count;
    const char *vptr;
    int vptr_loop;
    int zero_init;
    int retain_rhs;
    const char *retain_pfx;
}

pub struct LAssignData {
    int expr;
    int rhs;
    int aux;
    int retain_rhs;
    const char *retain_pfx;
    int sold_temp;
    const char *value_type;
    int brace;
}

pub enum LStmtBody {
    Decl(struct LDeclData d),
    Assign(struct LAssignData a),
    Expr(int expr),
    Drop(int expr, int type, int aux, int assignable),
    If(int cond, int then_blk, int else_blk),
    While(int cond, int body_blk),
    For(int init_stmt, int cond, int step, int body_blk),
    Jump(int aux, int target, int err_edge),
    Goto(const char *label),
    Label(const char *label),
    Block(int body_blk),
    Foreach(int expr, int body_blk, int target, int loop_k, const char *item_type, const char *fname),
    Empty(),
    /* ... remaining LIR statement variants ... */
}

pub struct Lstmt {
    /* Common header (~48 B): untouched by variant, keeps uniform kids/cleanups traversal intact! */
    int id;
    int scope;
    int origin;
    struct Lspan span;
    int *kids;
    int nkids;
    int kcap;
    int *cleanups;
    int ncleanups;
    int ccap;
    /* Variant payload (~88 B, non-owning -> 0 externs, 0 retain/release): */
    enum LStmtBody body;
}
```

**Why this pattern beats every alternative**:
- **Zero-copy matching**: `LirPrint` matches by pointer — `match (&s->body) { .If(cond, tb, eb) => { ... } .Decl(d) => { ... d.spelling ... } }` — emits `struct lir_LStmtBody *_ct_match0 = (&s->body);` (8-byte pointer, **0 bytes copied**!) plus a single C `switch` (after `LANG-79` E2)!
- **Zero positional-constructor pain (solves T2)**: `LowerStmt` writes `struct LDeclData d = { 0 }; d.name = ...; d.spelling = ...; s->body = LStmtBody.Decl(d);` — readable, named, zero-initialized defaults!
- **Zero mutation pain (avoids T1)**: Because `Lstmt` is written ONLY in `lir/` (`31` `lmod_new_stmt` sites) and read-only in `emit/` (`246` reads, `0` writes), `LowerStmt` populates `d` and commits `s->body` once; `LirPrint` never mutates `s`.
- **Zero `D-045` / `module_check --externals` impact**: All payload fields are `int`/`const char *`/plain `struct` → `adt_owns == 0` → **`0` exported retain/release functions**!
- **Massive memory win**: `sizeof(struct lir_Lstmt)` drops from **`248 B` → `136 B` (`−45%`)** immediately, or **`96 B` (`−61%`)** if `LDeclData` lives in an indexed `LModule.decl_metas[]` side pool (`Decl(int decl_meta_id)` — shrinking the widest union arm from 80 B to 40 B)!

### 5.2 Incremental Migration Ladder (Ordered by Blast Radius × Value)

Each step touches **at most 2 adjacent modules**, is independently revertible, and stays 100% byte-identical on user goldens:

| Step | Target Row(s) | Producer → Consumer | Constructors | Read Refs | Expected Payoff |
| --- | --- | --- | ---: | ---: | --- |
| **M1** *(Wave 1)* | `CallTarget` (in `Texpr`), `Lrawc`, `Lcleanup`, `Tcleanup`, `Tedge`, `Warn`, `LowerConfig` | 1–2 modules each | ~15–25 total | ~80 | Proves real payload ADTs in selfhost (`payload_adt_enums: 0 → 7`); deletes `RT_*` ×3 copies |
| **M2** | `Lblock.term` (`enum LBlockTerm`) | `lir` → `emit` | `8` (`lmod_new_block`) | `29` `LT_*` | First core IR field-ADT; shrinks `Lblock` `120 B → ~96 B` |
| **M3** | `Lstmt.body` (`enum LStmtBody`) | `lir` → `emit` | `31` (`lmod_new_stmt`) | `246` | **Headline win**: shrinks `Lstmt` **`248 B → 136 B` (`−45%`)**; eliminates `LS_*` ×4 files + `12` synthetic casts |
| **M4** | `Lexpr.body` (`enum LExprBody`) | `lir` → `emit` | `45` (`lmod_new_expr`) | `321` | Eliminates `LE_*` ×4 files + `15` synthetic casts in `LirPrint` |
| **M5** | `Tstmt.body` + `Texpr.body` + `Tdecl.body` | `tir` → `lir` | `26 + 7 + 8 = 41` | `1,278` | Fulfils `language-spec §4.75` Typed-IR ADT promise; deletes `TK_*`/`TS_*`/`TD_*` mirrors |
| **M6** | **AST `Node.kind` typed enum** (`E6a` / `LANG-15`) | `ast` → all | `182` (mechanical) | `939` `N_*` | Deletes **`1,357` `#define N_*` copies** + **`29` synthetic `(NodeKind){ .tag = k }` casts** with **0 B layout change** (`96 B`)! |
| **M7** *(v2.0 gate)* | **Retire legacy `EmitWriters` AST body-emitter** → split AST into typed sub-arenas (`ExprPool`/`StmtPool`/`DeclPool`) | `grammar` → `semantics` → `tir` | After `EmitWriters` retires | Drops from `4,969` → `~2,700` | Removes all `61` `emit/` AST mutations and `1,748` `emit/` AST reads, unlocking true ADT AST |

### 5.3 What About `NodeView` (D-79 Standby W3)?
Our measurements suggest **re-evaluating D-79's standby `NodeView`/W3 before investing 7–8 M slices**:
- A **monolithic 84-variant by-value `NodeView`** pays ~64 B copy + double 84-way dispatch on every read, gives **0 write-side safety** (leaving all 995 `Node` writes untyped), and forces boilerplate on 939 simple `== N_*` guards.
- **Better middle ground for AST `Node` prior to M7**:
  1. **Typed `NodeKind` tag (M6)** eliminates all 29 synthetic casts and 1,357 `#define N_*` copies at **zero runtime cost**.
  2. **Typed `Arena` constructor helpers** (`arena->make_bin(op, lhs, rhs)`, `arena->make_var(name)`, `arena->make_mcall(...)`) centralize the **write side** (the part `NodeView` cannot protect!).
  3. **Targeted narrow views (only 16–24 B, 4–12 variants)** — e.g. `OwnExprView` in `semantics/OwnershipPlanner` or `LvalView` in `semantics/Memory` — ONLY where a consumer truly switches on a small subset of AST kinds, instead of an 84-variant monolith.

---

## 6. How Far Can Adoption Realistically Go?

| Milestone | `payload_adt_enums` | Payload Variants | `payload_match_arms` | `synthetic_match_cast` | `tag_define_copies` | `Lstmt` Size |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| **Today (`d844ae0b0`)** | `0` | `0` | `0` | `63` | `2,156` | `248 B` |
| **After `LANG-79` + M1 (Wave 1 Pilot)** | `7` | `~25` | `~55` | `~60` | `~2,100` | `248 B` |
| **After Path 2 (M2–M6: TIR/LIR ADTs + AST typed tag)** | **`14–18`** | **`~170–200`** | **`~260–350`** | **`0`** | **`0`** | **`96–136 B`** |
| **After v2.0 M7 (AST emitter retired → Sub-Arenas)** | `20+` | `~280+` | `~600+` | `0` | `0` | `96–136 B` |

---

## 7. Clear Recommendation Set for the USER

1. **Adopt Path 2 as the formal architecture decision (replacing the informal "D32" blanket non-goal)**:
   - Formalize `D-xxx`: **(a)** AST `Node` keeps flat storage while legacy `EmitWriters` remains live (`61` in-place writes + `1,748` reads); **(b)** **TIR and LIR are explicitly authorized for embedded non-owning payload ADTs** (`CommonHeader + enum Body`, matched zero-copy by pointer `&row->body`); **(c)** large variants (`>4` fields) use a **1-field named payload struct** (`LStmtBody.Decl(struct LDeclData d)`) to avoid positional-constructor friction.
2. **Re-prioritize `M2–M5` (TIR/LIR embedded payload ADTs, previously deferred as "W4/Wave 2") AHEAD of monolithic `NodeView` (W3)**:
   - **Why**: TIR/LIR are 100% write-once (`0` downstream writes), zero-copy (`match (&s->body)`), small-surface (`41` TIR / `84` LIR constructors), yield an immediate **`−45%` to `−61%` memory reduction on `Lstmt` (`248 B → 96–136 B`)**, and give **both read AND write type safety** — whereas monolithic 84-variant `NodeView` costs ~64 B/call + double dispatch for read-only partial safety.
3. **Replace monolithic 84-variant `NodeView` (W3) with three cheaper, safer AST measures**:
   - **(i)** Typed `NodeKind` tag (`E6a` / `LANG-15` → deletes `1,357` `#define N_*` copies and `29` synthetic casts at 0 runtime cost);
   - **(ii)** Typed `Arena` builder methods for the top ~15 AST kinds (secures the write side);
   - **(iii)** Small domain-local views (4–12 variants, 16–24 B) *only* where a pass genuinely dispatches on a tight subset.
4. **Gate full AST payload-ADT conversion (Path 3: `ExprPool`/`StmtPool`/`DeclPool`) strictly on retiring the legacy AST body-emitter (`EmitWriters.h.ct`)**:
   - Retiring `EmitWriters`'s AST body path removes **100% of `emit/`'s 61 AST mutations** and **35% of all AST accesses (`1,748 / 4,969`)**, turning an intractable 4-pass mutable-graph rewrite into a clean 2-stage (`grammar` → `tir`) frontend upgrade.
5. **Keep `LANG-79` Wave 0 as the prerequisite — and add one tiny check to E2 (`switch` emission)**:
   - Ensure `LANG-79` E2's `match_is_switchable` explicitly handles **pointer-to-ADT subjects** (`match (&s->body)` → `switch (_ct_match0->tag)`), so every Path-2 TIR/LIR consumer gets **both zero-copy pointer matching AND C `switch` jump-table emission** automatically!
