# Comprehensive Dogfooding Review — `selfhost/ct-ast/**` (CT Source Layer)

> **Target**: `selfhost/ct-ast/**` — 126 `.ct` source files, **117,731 LOC**, **3,074** parsed functions/methods (SOURCE layer in CT; generated C under `bootstrap/ct-ast/` is cross-referenced only)  
> **Pinned Snapshot**: `HEAD` `68c345c71ba0abf3b4aa34b1a694ba306919ea3b` (`branch main`, `ct v1.7.11`, 2026-12-13; verified unchanged at audit close)  
> **Toolchain**: Linux `x86_64` (Debian 12), Python `3.11`, GNU `grep` / `awk`, `git` — strictly **READ-ONLY** audit (zero repo modifications; all helper scripts under `/tmp/ctdogfood` removed)  
> **Ledger Baseline (Excluded from Novelty)**: [dogfooding.md](file:///root/ws/ct-lang/docs/planning/dogfooding.md) (D1–D6, §0/§3.6/§3.8.1), [SH-193](file:///root/ws/ct-lang/issues/selfhost/sh193-g1-residual-closeout.md), [SH-194](file:///root/ws/ct-lang/issues/selfhost/sh194-libc-ratchet-gate.md), [SH-195](file:///root/ws/ct-lang/issues/selfhost/sh195-dogfooding-d2d3d4-remainder.md), [ref3b-type-level-oo.md](file:///root/ws/ct-lang/docs/planning/ref3b-type-level-oo.md), [ref3c-free-function-closeout.md](file:///root/ws/ct-lang/docs/planning/ref3c-free-function-closeout.md), [oo-task-board.md](file:///root/ws/ct-lang/docs/planning/oo-task-board.md) (S4–S7), [lang-73-file-type-family.md](file:///root/ws/ct-lang/issues/lang/lang-73-file-type-family.md), [D-095](file:///root/ws/ct-lang/docs/decisions/D-095.md), and [D-098](file:///root/ws/ct-lang/docs/decisions/D-098.md).

---

## 1. Verification Matrix (Directions A–J)

| Dir | Scope | Status | Key Quantitative Result (`68c345c71`) | Primary Deltas |
| --- | --- | --- | --- | --- |
| **A** | C-idiom residue census (method bodies) | **FINDING** | `2,913` clean libc calls (`3,031` §3.8.1), `1,088` manual `for(i=0;...)` loops, `489` `(T*)0` casts, `250` C89 decl-block fns (`>=3` decls) | Top-25 file density + Top-20 worst functions (`TypeInitRewrite::tc_rewrite_init_text` leads with `52` libc calls incl. `39` `free()`). |
| **B** | Manual memory, `void *`, Pass-3 leak bridge | **FINDING** | `249` fns touch heap (`56` free-only cross-boundary); `307/486 (63.2%)` clean `void *` are internal (non-FFI) | `DG-04` (Pass-3 OOM bridge), `DG-08` (Goodhart's Law `malloc` in `ModuleBoundary.h.ct`), `DG-11` (internal `void *` + opaque ownership). |
| **C** | Type-system utilization | **FINDING** | Clean `match(` = **`29`** vs `else if(` = **`755`** (`737` `kind ==/!=`), `switch(` = `45`; `Vec<` = **`35`**, `Map<` = **`0`**, `String` = **`0`**, `Str` = **`0`**, `Result<` = **`2`** fns, `Option<` = **`0`**, `errdefer` = **`1`** | `DG-06`: `tools/dogfood_metrics.py` fails to strip comments/strings, inflating `errdefer` **43×** (`43` vs `1`) and `Vec<` **3.4×** (`118` vs `35`). |
| **D** | `trait`/`impl` & zero-field namespace quality | **FINDING** | `186` zero-field structs (`84` `*Ns*`), **`55` stateful** (touch `g_*`); **`1/170+` multi-impl trait** (`FieldRowOps`); `free_fn_check` FAIL **`11`** (up from `5`) | `DG-01` (`SH-193` regressed `5 → 11` via S5.5), `DG-09` (55 stateful `*Ns` + 99.4% single-impl traits), `DG-14` (32 internal `ffi`/`entry` wrappers). |
| **E** | Global mutable state & S5 owner drift | **FINDING** | `147` tracked `g_*` in TSV vs **`15` untracked mutable globals** (`9` file-scope + `6` fn-local `static`); only `2/126` files note single-threading | `DG-05` (`check-global-owners.sh` misses `pub g_pkg`, `pub g_body_hook`, 6 `mem2_*` globals, and 6 fn-local statics). |
| **F** | Error-handling consistency & OOM trace | **FINDING** | `886` `int -1/0` (28.8%), `318` inverted `int 1/0` (10.3%), `135` `NULL`-on-err ptrs, `30` exit-code `0/1/2`, **`2`** `Result<T,E>` (0.1%) | `DG-13` (traced Pass-3 silent-`rc=0` OOM clusters to `Driver`, `DeclWriter`, `EmitWriters`, `TypeInfer`, `Symbols`). |
| **G** | Naming, imports, & `types.tsv` reconciliation | **FINDING** | `ct_lower=0`, `ct_upper=173` (`109` unique); Sample-30 `types.tsv` agreement **`12/30 (40.0%)`** (`347/515 = 67.4%` full pop) | `DG-02` (**37 `row` types actually have 1–22 methods!**), `DG-03` (6 stale post-S6 names in 3 ledgers), `DG-10` (`lir -> grammar` undeclared dep), `DG-12` (`ct_DiagCfg` target bug). |
| **H** | AI-corpus 50-function hot-path scoring | **MEASURED** | Stratified Sample-50 mean **`5.56/10`** (median `6`, min `2`, max `8`); full 953 hot-path fns (`>=25` LOC): `84 (8.8%)` score `<=3` | Ranks `SH-195` priorities: `build_pkg` (`4.75`) < `typecheck` (`5.30`) < `parser` (`5.42`) < `emitter` (`6.08`) < `ir_lower` (`6.12`). |
| **I** | D2/D3/D4 remainder scoping refresh | **FINDING** | D2: `94` total `realloc(` (`Symbols` = **`15`**, not `34`, + `13` `rows_ensure` calls); D3: `269` clean `snprintf(` (`135` in `grammar`); D4: `29` clean `match(` / `737` `kind ==/!=` | `DG-16`: refreshes `SH-195` scope & ordering vs S6/S7 and `SH-194`. |
| **J** | `SH-194` ratchet baseline preparation | **FINDING** | Exact 3-mode counts at `68c345c71` vs `17deab1cd`; **2 files regressed** (`ParseUnit.h.ct` +5, `Intern.h.ct` +3) from S5.5 | `DG-07` (`SH-194` verbatim `grep -F` mixes substring + non-word-boundary, 90 false positives on `*_free(`); full 98-file pin table included. |

---

## 2. Per-Direction Detailed Results

### Direction A — C-Idiom Residue Census (Method Bodies)

**Commands** (exact reproduction):
```bash
# Official dogfooding.md §3.8.1 literal '<sym>(' counts at HEAD 68c345c71:
for sym in 'strcmp(' 'strlen(' 'memcpy(' 'memcmp(' 'snprintf(' 'malloc(' 'realloc(' 'free('; do
  printf "%-11s %s\n" "$sym" "$(grep -rhoF "$sym" selfhost/ct-ast --include='*.ct' | wc -l)"
done
# Clean code-only (comments & string literals stripped, \b<sym>\s*\() computed via Python tokenizer:
# Total clean libc calls = 2,913 | manual index loops for(i=0; i<...; i++) = 1,088 | (T *)0 casts = 489 | fns with >=3 C89 top decls = 250/3,074 (8.1%, 2,394 decl lines)
```

#### Per-File Density Table (Top 25 Files by Clean Libc Calls)

| File (`selfhost/ct-ast/...`) | LOC | Fns | Clean Libc | Libc / 100 LOC | `for(i=0;...)` Loops | `(T *)0` Casts | C89 Decl Fns (`>=3`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `grammar/Expr.h.ct` | 7,955 | 120 | 191 | 2.40 | 47 | 10 | 1 |
| `emit/EmitWriters.h.ct` | 8,904 | 205 | 188 | 2.11 | 48 | 12 | 1 |
| `grammar/Parser.h.ct` | 7,350 | 106 | 157 | 2.14 | 47 | 6 | 8 |
| `grammar/StmtMatch.type.ct` | 2,450 | 41 | 139 | 5.67 | 34 | 21 | 8 |
| `build/Module.h.ct` | 4,719 | 97 | 137 | 2.90 | 60 | 34 | 5 |
| `symbols/Symbols.type.ct` | 4,729 | 147 | 135 | 2.85 | 74 | 32 | 4 |
| `build/AmalgamWriter.h.ct` | 3,065 | 89 | 119 | 3.88 | 54 | 0 | 21 |
| `pkg/PkgInstall.type.ct` | 2,191 | 31 | 104 | 4.75 | 14 | 1 | 6 |
| `cli/Driver.h.ct` | 1,567 | 15 | 101 | 6.45 | 3 | 5 | 2 |
| `pkg/Pkg.h.ct` | 1,375 | 17 | 83 | 6.04 | 13 | 0 | 7 |
| `tir/TBuilder.type.ct` | 3,098 | 64 | 78 | 2.52 | 18 | 12 | 0 |
| `semantics/TypeInitRewrite.type.ct` | 543 | 8 | 71 | **13.08** | 2 | 2 | 3 |
| `semantics/TypeInfer.type.ct` | 1,318 | 42 | 67 | 5.08 | 10 | 7 | 5 |
| `grammar/Stmt.h.ct` | 4,396 | 62 | 67 | 1.52 | 8 | 1 | 3 |
| `lir/LowerTypes.type.ct` | 1,363 | 49 | 66 | 4.84 | 21 | 0 | 7 |
| `grammar/ExprTypeParse.type.ct` | 1,395 | 22 | 64 | 4.59 | 2 | 4 | 3 |
| `pkg/PkgStore.type.ct` | 852 | 28 | 59 | 6.92 | 9 | 20 | 9 |
| `emit/EntryWriter.h.ct` | 2,427 | 85 | 57 | 2.35 | 64 | 0 | 6 |
| `grammar/ExprTypeText.type.ct` | 487 | 19 | 43 | **8.83** | 6 | 10 | 1 |
| `symbols/SymbolsTypeText.type.ct` | 781 | 23 | 43 | 5.51 | 2 | 12 | 0 |
| `grammar/ParseSupport.h.ct` | 2,508 | 141 | 43 | 1.71 | 6 | 2 | 6 |
| `pkg/PkgMeta.type.ct` | 957 | 23 | 41 | 4.28 | 3 | 0 | 7 |
| `emit/DeclWriter.type.ct` | 2,384 | 49 | 39 | 1.64 | 59 | 0 | 9 |
| `grammar/ExprTypes.h.ct` | 1,249 | 25 | 37 | 2.96 | 3 | **103** | 5 |
| `emit/ShellWriter.type.ct` | 2,399 | 50 | 37 | 1.54 | 56 | 7 | 12 |

#### Top-20 Worst-Offender Functions (Ranked by Clean Libc Calls)

| # | `file:line` (`68c345c71`) | Impl / Function | LOC | Libc | Breakdown | Loops | C89 Decls | `(T*)0` |
| ---: | --- | --- | ---: | ---: | --- | ---: | ---: | ---: |
| 1 | [TypeInitRewrite.h.ct:380](file:///root/ws/ct-lang/selfhost/ct-ast/semantics/TypeInitRewrite.type.ct#L380) | `ct_TypeInitRewriteNs::tc_rewrite_init_text` | 159 | **52** | `free=39, strlen=6, malloc=3, memcpy=2, snprintf=2` | 0 | 2 | 2 |
| 2 | [TBuilder.h.ct:1097](file:///root/ws/ct-lang/selfhost/ct-ast/tir/TBuilder.type.ct#L1097) | `TypeAuxOps for ct_TypeBuilder::intrinsic_class` | 35 | **40** | `strcmp=40` | 0 | 0 | 0 |
| 3 | [ExprTypeParse.h.ct:1011](file:///root/ws/ct-lang/selfhost/ct-ast/grammar/ExprTypeParse.type.ct#L1011) | `ExprTypeParse::is_type_word` | 22 | **34** | `strcmp=34` | 0 | 0 | 0 |
| 4 | [EmitWriters.h.ct:7675](file:///root/ws/ct-lang/selfhost/ct-ast/emit/EmitWriters.h.ct#L7675) | `EmitMatchOps::match_bind_text` | 127 | **31** | `free=25, malloc=3, strlen=2, strcmp=1` | 3 | 0 | 1 |
| 5 | [ExprTypeText.h.ct:132](file:///root/ws/ct-lang/selfhost/ct-ast/grammar/ExprTypeText.type.ct#L132) | `ExprTypeTextNs::tscalar` | 20 | **31** | `strcmp=31` | 0 | 0 | 0 |
| 6 | [StmtMatch.h.ct:1925](file:///root/ws/ct-lang/selfhost/ct-ast/grammar/StmtMatch.type.ct#L1925) | `StmtMatch::parse_match` | 243 | **30** | `free=22, snprintf=7, strcmp=1` | 2 | 10 | 0 |
| 7 | [Driver.h.ct:738](file:///root/ws/ct-lang/selfhost/ct-ast/cli/Driver.h.ct#L738) | `DriverOps::parse_head` | 203 | **30** | `strcmp=29, snprintf=1` | 0 | 1 | 0 |
| 8 | [PkgInstall.h.ct:1609](file:///root/ws/ct-lang/selfhost/ct-ast/pkg/PkgInstall.type.ct#L1609) | `PkgInstallMainOps::install_main` | 201 | **29** | `strcmp=23, snprintf=4, strlen=2` | 1 | 1 | 0 |
| 9 | [StmtMatch.h.ct:765](file:///root/ws/ct-lang/selfhost/ct-ast/grammar/StmtMatch.type.ct#L765) | `ct_StmtMatchNs::ppa_struct_pattern` | 166 | **25** | `free=12, snprintf=9, strcmp=4` | 2 | 2 | 0 |
| 10 | [PkgInstall.h.ct:1941](file:///root/ws/ct-lang/selfhost/ct-ast/pkg/PkgInstall.type.ct#L1941) | `PkgInstallMainOps::migrate` | 249 | **25** | `free=11, snprintf=6, strcmp=5, malloc=1, realloc=1, strlen=1` | 0 | 1 | 0 |
| 11 | [Driver.h.ct:222](file:///root/ws/ct-lang/selfhost/ct-ast/cli/Driver.h.ct#L222) | `DriverOps::load_builtin` | 243 | **23** | `strlen=10, free=8, malloc=3, memcpy=2` | 1 | 3 | 3 |
| 12 | [Expr.h.ct:3325](file:///root/ws/ct-lang/selfhost/ct-ast/grammar/Expr.h.ct#L3325) | `ExprAtomNameOps::pp_atomic` | 164 | **23** | `strcmp=22, strlen=1` | 0 | 0 | 0 |
| 13 | [Expr.h.ct:5125](file:///root/ws/ct-lang/selfhost/ct-ast/grammar/Expr.h.ct#L5125) | `ExprMemberOps::pf_call_inherent` | 221 | **21** | `strcmp=21` | 0 | 0 | 1 |
| 14 | [Module.h.ct:3287](file:///root/ws/ct-lang/selfhost/ct-ast/build/Module.h.ct#L3287) | `ModuleOptionsOps::br_opt_arg` | 172 | **21** | `strcmp=20, snprintf=1` | 0 | 0 | 0 |
| 15 | [AmalgamWriter.h.ct:1245](file:///root/ws/ct-lang/selfhost/ct-ast/build/AmalgamWriter.h.ct#L1245) | `AmalgamWriterMergeOps::merge_source_to` | 138 | **20** | `free=20` | 1 | 3 | 0 |
| 16 | [AmalgamWriter.h.ct:2230](file:///root/ws/ct-lang/selfhost/ct-ast/build/AmalgamWriter.h.ct#L2230) | `AmalgamTrimOps::run` | 293 | **19** | `free=17, strlen=2` | 12 | 0 | 0 |
| 17 | [LowerTypes.h.ct:709](file:///root/ws/ct-lang/selfhost/ct-ast/lir/LowerTypes.type.ct#L709) | `LowerSession::lw_rewrite_struct_init` | 197 | **19** | `memcpy=7, free=6, strlen=2, snprintf=2, strcmp=1, malloc=1` | 3 | 6 | 0 |
| 18 | [Pkg.h.ct:214](file:///root/ws/ct-lang/selfhost/ct-ast/pkg/Pkg.h.ct#L214) | `ct_PkgCommandNs::pkg_index_verify` | 208 | **18** | `strcmp=8, free=8, memcpy=1, realloc=1` | 3 | 9 | 0 |
| 19 | [Parser.h.ct:1096](file:///root/ws/ct-lang/selfhost/ct-ast/grammar/Parser.h.ct#L1096) | `ParseDeclOps::skip_import` | 186 | **18** | `free=16, strcmp=1, realloc=1` | 3 | 0 | 0 |
| 20 | [EntryWriter.h.ct:2153](file:///root/ws/ct-lang/selfhost/ct-ast/emit/EntryWriter.h.ct#L2153) | `EntryPlanOps::ct_spell_plan_add_mappro` | 115 | **17** | `free=11, strcmp=4, realloc=2` | 6 | 2 | 0 |

---

### Direction B — Manual Memory Management Audit & Pass-3 Leak Bridge

#### 1. `malloc`/`calloc`/`realloc`/`free` Ownership Pairing
Across `249` functions touching heap APIs (`256` alloc call lines):
- **`69` functions**: same-function `malloc`/`calloc` + `free` (local temporary scratch buffers that should be `String`/`Vec<T>` or `errdefer`-guarded).
- **`83` functions**: raw `realloc(` manual growable buffers / tables (D2 containerization target).
- **`43` functions**: allocate with `malloc`/`calloc` and **return raw heap pointers** (`char *`, `struct *`) without `own` or RAII types — ownership is purely implicit convention (e.g., `LowerSession::*_table_new` at `LowerSession.h.ct:264-578`, `PkgStore::sha_join` `:326` / `sha_copy` `:344`).
- **`56` functions**: call **`free()` with zero local allocations** (cross-boundary ownership transfer where every early-return branch repeats a `free()` ladder: `StmtMatch.h.ct:1925` `22` `free()`s, `AmalgamWriter.h.ct:1245` `20` `free()`s, `AmalgamWriter.h.ct:2230` `17` `free()`s, `Parser.h.ct:1096` `16` `free()`s).

#### 2. `void *` Classification (`486` Clean Code Occurrences; `606` Raw Substring)

| Category | Count | Share | Verdict | Representative Sites |
| --- | ---: | ---: | --- | --- |
| FFI / C callback `void *env` | `155` | 31.9% | **Legitimate** | `Module.h.ct:423,523`, `Driver.h.ct:129`, `ParseEntry.h.ct` callbacks |
| `libc` alloc/mem casts `(void *)` | `24` | 4.9% | **Legitimate (while libc remains)** | `Module.h.ct:2723`, `EmitWriters.h.ct:7723` |
| **Internal `bind()` / opaque object / `self` / `struct` field `void *`** | **`307`** | **63.2%** | **Unnecessary (Internal)** | `EmitBoundary.h.ct:47,236`, `LowerBoundary.h.ct:78,154`, `Module.h.ct:304-317,1050,1315`, `Emitter.h.ct:1477`, `CheckBoundary.h.ct:37`, `DeclWriter.h.ct:1242` (`void *out` instead of `FILE *`) |

#### 3. Source-Layer Verification of Pass-3 Live-Leak Culprits (`SH-190`, `SH-199`, `SH-205`, `SH-202`)

| Pass-3 Finding | Verified `.ct` Source Root (`68c345c71`) | Why It Leaks / Crashes | Idiomatic CT Replacement |
| --- | --- | --- | --- |
| **#1 Self-Host OOM (`+2,200 MiB VmSize` in 24s)** (`SH-190`) | [AmalgamWriter.h.ct:192-202](file:///root/ws/ct-lang/selfhost/ct-ast/build/AmalgamWriter.h.ct#L192-L202) (`item_name`), [:782](file:///root/ws/ct-lang/selfhost/ct-ast/build/AmalgamWriter.h.ct#L782), [:1077](file:///root/ws/ct-lang/selfhost/ct-ast/build/AmalgamWriter.h.ct#L1077) (`uses_by_value`), [:1121-1430](file:///root/ws/ct-lang/selfhost/ct-ast/build/AmalgamWriter.h.ct#L1121-L1430), [:2179](file:///root/ws/ct-lang/selfhost/ct-ast/build/AmalgamWriter.h.ct#L2179) | Calls `BuildApiNs::prog_alloc(4096/1024/256)` → permanent `ScratchNs::scratch_alloc` (never freed) for every top-level C item and pair check (`8.5 KiB`/item). | Scoped `String` / `Vec<char>` (auto-released on scope exit) or `ScratchMark` arena rewind frame per file/item. |
| **#2 Live-Footprint (`11.69 MiB`/ex)** (`SH-190`) | [EmitWriters.h.ct:2397](file:///root/ws/ct-lang/selfhost/ct-ast/emit/EmitWriters.h.ct#L2397) (`emit_value_for`), [:1561,:1583,:3010,:5713-5906](file:///root/ws/ct-lang/selfhost/ct-ast/emit/EmitWriters.h.ct#L5713-L5743) | Permanent `scratch_alloc(65536)` per emitted expression / `try` / hoist check. | `String` (owning, released on return) or reusable scratch buffer on `Emitter` session. |
| **#3 Live-Footprint (`5.00 MiB`/ex)** (`SH-190`) | [ShellWriter.h.ct:1943](file:///root/ws/ct-lang/selfhost/ct-ast/emit/ShellWriter.type.ct#L1943), [:2128](file:///root/ws/ct-lang/selfhost/ct-ast/emit/ShellWriter.type.ct#L2128) (`impl_emit_method_inner`) | Permanent `scratch_alloc(65536)` for every emitted impl method. | Single reusable `String` / `Vec<char>` owned by `ShellWriter`, cleared per method. |
| **Ratchet-Gaming Heap Alloc (NEW `DG-08`)** | [ModuleBoundary.h.ct:451,458-462](file:///root/ws/ct-lang/selfhost/ct-ast/build/ModuleBoundary.type.ct#L451-L462) | Comment explicitly admits replacing `char tok[64]` with `malloc(64)` solely to evade `dogfood_metrics.py`'s `fixed_buf` ratchet! | Replace with `String` / `Str` view (or fix `dogfood_metrics.py` + `SH-194` so heap gaming cannot pass). |
| **Error-Path Leaks & Pre-Check Deref** (`SH-199`, `SH-202`, `SH-205`) | [Lower.h.ct:356-358](file:///root/ws/ct-lang/selfhost/ct-ast/lir/Lower.h.ct#L356-L358), [Pkg.h.ct:915](file:///root/ws/ct-lang/selfhost/ct-ast/pkg/Pkg.h.ct#L915), [EmitWriters.h.ct:5387-5455](file:///root/ws/ct-lang/selfhost/ct-ast/emit/EmitWriters.h.ct#L5387-L5455) | Manual `calloc`/`fopen` cleanup fails on early return or short-circuit `||`. | `errdefer` / `defer` cleanup blocks + `Vec<int>` for `pann`. |

---

### Direction C — Type-System Utilization

**Commands**:
```bash
python3 tools/dogfood_metrics.py --print
git grep -o 'else if' HEAD -- 'selfhost/ct-ast/*.ct' 'selfhost/ct-ast/**/*.ct' | wc -l   # 758
git grep -o 'match (' HEAD -- 'selfhost/ct-ast/*.ct' 'selfhost/ct-ast/**/*.ct' | wc -l   # 47 (43 regex \bmatch\s*\()
```

| Construct | `dogfood_metrics.py` (Raw Text) | **Clean Code-Only (`68c345c71`)** | 2026-12-13 Report | Reality & Inflation Gap |
| --- | ---: | ---: | ---: | --- |
| `match (` | `43` | **`29`** (`37` `match ... {`) | `83` *(overcounted)* | `dogfood_metrics` inflates **1.5×** via comments/strings |
| `else if (` | *(not tracked)* | **`755`** (`758` raw `else if`) | `758` | Unchanged; **`737`** `kind ==/!=` tag checks remain |
| `switch (` | `51` | **`45`** | — | `29` in `LirPrint.h.ct`, `4` in `LowerTypes.h.ct` |
| `Vec<T>` | `118` *(excl. `lib`)* | **`35`** (across 11 files) | — | **`dogfood_metrics` inflates 3.4×** (`83` hits are `"Vec<"` parser/emitter literals/comments!) |
| `Map<K, V>` | *(not tracked)* | **`0`** | — | Zero adoption in `selfhost/ct-ast/**` |
| `String` / `Str` | *(not tracked)* | **`0` / `0`** | — | Zero adoption in `selfhost/ct-ast/**` (100% `char *` / `const char *`) |
| `Result<T, E>` | *(not tracked)* | **`2` fns** (`10` tokens, all in `Intern.h.ct`) | — | 0.1% of 3,074 functions |
| `Option<T>` | *(not tracked)* | **`0`** | — | Zero adoption |
| `errdefer` | `43` | **`1`** (`Intern.h.ct:132` only!) | `63` *(§0 baseline)* | **`dogfood_metrics` inflates 43×** (`42/43` are `"errdefer"` keyword strings/comments!) |
| `realloc(` | *(not tracked)* | **`94`** (across 38 files) | `128` *(SH-194 substr)* | `Symbols.h.ct` has `15`, `EmitWriters` `7`, `Expr` `6`, `StmtMatch` `6`, `MapBuild` `5`, `PkgLock` `5` |

---

### Direction D — `trait`/`impl` Organization Quality

#### 1. Zero-Field Namespace-Bucket Structs (`186` Total; `84` Named `*Ns*`)
- **`131` pure stateless zero-field namespaces** (0 `g_*` references) — legitimate REF-3c transitional static buckets (candidates for module-level functions once `.trait.ct`/`.type.ct` or module namespaces exist).
- **`55` STATEFUL zero-field namespaces (`DG-09`)** — declare **zero fields** yet directly read/write file-scope `g_*` globals! These are **hidden singletons masquerading as stateless namespaces** (invisible to `check-naming.py`'s `ns_behavior=0`), and should become real objects holding instance state:
  - Largest stateful pseudo-namespaces: `ct_PkgCommandNs` (`312` meths → `g_pkg`), `ct_PkgLockNs` (`192` → `g_pkg`), `ct_TypeInitRewriteNs` (`160` → `g_ct_TypeInitRewriteNs`), `ct_PkgMetaIndexNs` (`138` → `g_pkg`), `ct_StmtMatchNs` (`114` → `g_pat, g_stmt_match`), `ExprSubscriptNs` (`107` → `g_expr_subscript`), `ct_PkgMetaNs` (`107` → `g_pkg`), `ct_PkgStoreNs` (`83` → `g_pkg`), `PuUnit` (`79` → 5 `g_pe_*` globals), `PuCfg` (`26` → **10** `g_pe_*`/`g_ct_cname*` globals), `ScratchNs` (`50` → `g_scratch, g_cwd`), `InternNs` (`19` → `g_icap, g_icount, g_ilen, g_iset`), `EmitRun`/`EmitCfg`/`EmitBind` (`39` combined → `g_emit, g_body_hook, g_slice_used`), `DiagStats`/`DiagBanner`/`DiagWarn`/`ct_DiagCfg` (`48` combined → `g_diag, g_deny_deprecated`), `AbiPlanNs` (`21` → `g_abi_rows, g_abi_n`).

#### 2. Trait Audit (`170+` Traits)
- **Multi-impl traits (`>=2` impls, genuine polymorphism)**: **ONLY `1`** — `FieldRowOps` ([Symbols.h.ct:531](file:///root/ws/ct-lang/selfhost/ct-ast/symbols/Symbols.type.ct#L531), `2` impls).
- **Zero-impl traits**: **`0`**.
- **Single-impl traits**: **`99.4%`** of all traits! These exist almost exclusively for two compiler-imposed workarounds rather than polymorphism: (1) method-group splitting under the 12-method cap / cross-file impl visibility, and (2) REF-3c recursive-method vtable dispatch (`vptr` indirection because inherent methods couldn't forward-call recursively across blocks).

#### 3. Free Functions Regression (`SH-193`) & Methodization Candidates
Running official `g1` gates at `68c345c71`:
```bash
python3 tools/gates/free_fn_check.py --root . --baseline tools/gates/ct-free-baseline.tsv
# -> free_fn_check: FAIL (11 violation(s), 11 legacy free function(s))
python3 tools/gates/type_level_check.py --root . --baseline tools/gates/type-level-baseline.tsv
# -> type_level_check: FAIL (1 violation(s), 231 behaviour type(s))
```
- **`DG-01` (`SH-193` REGRESSION `5 → 11`)**: `SH-193` documented `5` violations at `17deab1cd`. At `68c345c71`, **6 new untagged free functions** were added by S5.5 (`#c-name`):
  - [ParseUnit.h.ct:99](file:///root/ws/ct-lang/selfhost/ct-ast/grammar/ParseUnit.h.ct#L99) `ct_cname_ident`, [:105](file:///root/ws/ct-lang/selfhost/ct-ast/grammar/ParseUnit.h.ct#L105) `ct_cname_reset`, [:115](file:///root/ws/ct-lang/selfhost/ct-ast/grammar/ParseUnit.h.ct#L115) `ct_cname_scan` (should be methods on `PuCfg`)
  - [Intern.h.ct:66](file:///root/ws/ct-lang/selfhost/ct-ast/source/Intern.h.ct#L66) `ct_dir_cname_reset`, [:71](file:///root/ws/ct-lang/selfhost/ct-ast/source/Intern.h.ct#L71) `ct_dir_cname_add`, [:86](file:///root/ws/ct-lang/selfhost/ct-ast/source/Intern.h.ct#L86) `ct_dir_cname_for` (should be methods on `InternNs`)
- **`DG-14` (32 Misclassified `ffi`/`entry` Internal Wrappers)**: Beyond the 22 methodization candidates previously noted in `PkgMeta`/`Lower`/`PkgText`, **`13` `ct_amalgam_*` functions** ([AmalgamWriter.h.ct:1712-3051](file:///root/ws/ct-lang/selfhost/ct-ast/build/AmalgamWriter.h.ct#L1712)) tagged `ct-free: ffi` and **`19` `ct_module_*` wrappers** ([Module.h.ct:1299-4699](file:///root/ws/ct-lang/selfhost/ct-ast/build/Module.h.ct#L1299)) tagged `ct-free: entry` have **zero external C callers** in `src/` or `lib/` (only `test/ref1`/`test/ref3` historical assertions reference them) and should become methods on `AmalgamWriter`/`AmalgamTrim` and `Module`.

---

### Direction E — Global Mutable State & S5 Owner-Table Drift

**Command**:
```bash
bash test/check-global-owners.sh   # global owners: OK (147 unique g_*)
bash test/check-accessors.sh       # accessors: OK (84 rows; 77 behavior 7 view)
```
Despite both S5 gates reporting `OK`, full-tree scanning uncovered **`15` completely untracked mutable globals (`DG-05`)** bypassed by `test/check-global-owners.sh`'s narrow regex (`^static [^;]*\bg_[A-Za-z0-9_]+`):

| Blind Spot Class | Count | Exact `file:line` (`68c345c71`) | Why `check-global-owners.sh` Missed It |
| --- | ---: | --- | --- |
| `pub` cross-unit mutable singleton | `1` | [PkgText.h.ct:105](file:///root/ws/ct-lang/selfhost/ct-ast/pkg/PkgText.h.ct#L105) `pub struct Pkg g_pkg;` | Starts with `pub`, not `^static` |
| `pub` mutable function pointer | `1` | [EmitWriters.h.ct:968](file:///root/ws/ct-lang/selfhost/ct-ast/emit/EmitWriters.h.ct#L968) `pub int (*g_body_hook)(...)` | Starts with `pub` + contains `(` |
| Non-`g_` file-scope `static` mutables | `6` | [Mem2Writes.h.ct:68-73](file:///root/ws/ct-lang/selfhost/ct-ast/grammar/Mem2Writes.type.ct#L68-L73) (`mem2_args`, `mem2_nargs`, `mem2_acap`, `mem2_calls`, `mem2_ncalls`, `mem2_ccap`) | Does not start with `g_` |
| Function-local `static` mutables | `6` | [Sh.h.ct:342-343](file:///root/ws/ct-lang/selfhost/ct-ast/source/Sh.h.ct#L342-L343) (`g_cwd`, `cwd_state`), [LowerTypes.h.ct:334](file:///root/ws/ct-lang/selfhost/ct-ast/lir/LowerTypes.type.ct#L334) (`buf[256]`), [LModule.h.ct:738](file:///root/ws/ct-lang/selfhost/ct-ast/lir/LModule.type.ct#L738) (`buf[64]`), [DeclWriter.h.ct:796](file:///root/ws/ct-lang/selfhost/ct-ast/emit/DeclWriter.type.ct#L796) (`sassert_n`), [EmitWriters.h.ct:7325](file:///root/ws/ct-lang/selfhost/ct-ast/emit/EmitWriters.h.ct#L7325) (`sassert_n`) | Indented inside function body (non-reentrant buffers & unreset process-lifetime counters!) |

- **Single-threaded / non-reentrant documentation**: Only **`2 / 126` files** document the single-threaded/process-scoped assumption explicitly (e.g., `Mem2Writes.h.ct:66`).
- **Accessor ledger staleness (`DG-03`)**: `docs/design/oo-accessors.tsv:20-28` still lists 6 pre-S6 `return_type` names (`ct_closure_table`, `ct_hoist_ref_table`, `ct_into_table`, `ct_own_table`, `ct_param_table`, `ct_hoist_slot_table`) even though S6 renamed them in `LowerSession.h.ct:86-106`, yet `bash test/check-accessors.sh` passes `OK`.

---

### Direction F — Error-Handling Consistency & Pass-3 OOM Source Trace

#### 1. Return-Value Convention Distribution (`3,074` Functions)

| Error / Return Convention | Functions | Share | Problem |
| --- | ---: | ---: | --- |
| `int` other value (index / count / enum) | `1,065` | 34.6% | Frequently mixes `-1` error with `>=0` index |
| `int` `rc` (`-1` err / `0` ok) | `886` | 28.8% | Dominant C convention; manually propagated |
| `void` | `410` | 13.3% | Side-effecting / silent error swallowing |
| `int` boolean (`1` ok / `0` err or false) | `318` | 10.3% | **Inverted** relative to `-1/0`; causes adjacent-layer polarity traps |
| Pointer (always non-null) | `212` | 6.9% | — |
| Pointer (`NULL` on err **or** absent) | `135` | 4.4% | **Ambiguous**: callers cannot distinguish "not found" from OOM |
| `int` CLI exit code (`0` ok / `1` or `2` err) | `30` | 1.0% | `Pkg` / `Driver` convention |
| **`Result<T, E>`** | **`2`** | **0.1%** | Only `Intern.h.ct:123` (`ct_intern_grow`) & `:162` (`ct_intern_put`) |
| **`Option<T>`** | **`0`** | **0.0%** | Unused |

#### 2. Source-Layer Trace of Pass-3 Silent-`rc=0` OOM Clusters (`128/258` Fail Points)
- **`TypeInfer` cluster** ([TypeInfer.h.ct:726,913](file:///root/ws/ct-lang/selfhost/ct-ast/semantics/TypeInfer.type.ct#L726)): `buf = malloc(TEXT_LIMIT); if (!buf) return (const char *)0;` — callers treat `NULL` identically to "type not inferred" and continue compilation with `rc=0`.
- **`DeclWriter` / `EmitWriters` generic resolution cluster** ([DeclWriter.h.ct:1945](file:///root/ws/ct-lang/selfhost/ct-ast/emit/DeclWriter.type.ct#L1945), [EmitWriters.h.ct:2963](file:///root/ws/ct-lang/selfhost/ct-ast/emit/EmitWriters.h.ct#L2963)): `if (res && ct_inst_resolve(...) == 0)` silently skips generic resolution on `malloc(TEXT_LIMIT)` failure!
- **`Driver` builtin-scan cluster** ([Driver.h.ct:246,338](file:///root/ws/ct-lang/selfhost/ct-ast/cli/Driver.h.ct#L246)): `if (insrc) { ... }` silently skips reading the source/shim file on OOM.
- **`Symbols` lazy registry cluster** ([Symbols.h.ct:3840](file:///root/ws/ct-lang/selfhost/ct-ast/symbols/Symbols.type.ct#L3840)): `ct_tmpls` returns `NULL` and sets `*n = 0` on `calloc` failure, turning OOM into "0 templates registered".
- **Polarity / ignored-return crash cluster** ([Module.h.ct:582,717](file:///root/ws/ct-lang/selfhost/ct-ast/build/Module.h.ct#L582)): `BndCfg::set_source` returns `int` (`-1` on `ct_cname_scan` OOM), discarded by both callers → `SIGSEGV` (`SH-200`).

---

### Direction G — Naming, Boundaries, & `selfhost/types.tsv` Kind-Ledger Trial (`LANG-73 Q3`)

#### 1. Residual `ct_` Prefix Inventory (Measurement Only — S6 Active)
```bash
python3 tools/check-naming.py --check
# naming: FAIL ct_lower=0 ct_upper=173 non_ct_snake=0 ct_unique=109 target_non_pascal=1 target_ct=1 ns_behavior=0 ...
```
- S6-02 (`ct_[a-z]`) is cleanly at **`0`**. S6-01 (`ct_[A-Z]`) has **`173` occurrences / `109` unique types** remaining.
- **Ledger Bug (`DG-12`)**: [oo-type-spec.tsv:247](file:///root/ws/ct-lang/docs/design/oo-type-spec.tsv#L247) maps `ct_DiagCfg` → `ct_DiagCfg` (`target_non_pascal=1`, `target_ct=1`), which should target `DiagCfg`.

#### 2. Module Import Discipline (14 `module.toml` Files)
- **Module-level import cycles**: **`0`** (clean DAG).
- **Undeclared cross-layer import (`DG-10`)**: `lir` imports `grammar::Parser` at [LirExpect.h.ct:32](file:///root/ws/ct-lang/selfhost/ct-ast/lir/LirExpect.type.ct#L32) and [Lower.h.ct:81](file:///root/ws/ct-lang/selfhost/ct-ast/lir/Lower.h.ct#L81) (to access S2 `ct_parser_calltemps()`), but [lir/module.toml:6](file:///root/ws/ct-lang/selfhost/ct-ast/lir/module.toml#L6) declares `deps = ["ast", "program", "semantics", "source", "symbols", "tir"]` (omitting `"grammar"`).
- **Unused declared `deps` (`DG-15`)**: `cli -> program` and `grammar -> semantics` have `0` direct `import` statements.
- **6 stale post-S6 type names in `lir/module.toml` & `selfhost/types.tsv` (`DG-03`)**: `ct_closure_table`, `ct_hoist_ref_table`, `ct_hoist_slot_table`, `ct_into_table`, `ct_own_table`, `ct_param_table` were renamed in [LowerSession.h.ct:86-106](file:///root/ws/ct-lang/selfhost/ct-ast/lir/LowerSession.type.ct#L86-L106) without updating `lir/module.toml:4`, `selfhost/types.tsv:320-349`, or `docs/design/oo-accessors.tsv:20-28`.

#### 3. Manual 30-Type Kind-Ledger Reconciliation Trial (`LANG-73 Q3` Human Pre-Run)
Applying the exact classification rule documented in [selfhost/types.tsv:5-7](file:///root/ws/ct-lang/selfhost/types.tsv#L5-L7) (`row` = 0 methods; `value` = `<=5` fields & `<=5` methods, no `g_*`; `session` = `<=10` fields & `<=12` methods, no `g_*`; `host` = remaining stateful/facade objects):

| TSV# | Module | Type | TSV Kind | Inferred | Fields | Methods | `g_*` | Result | Declaration |
| ---: | --- | --- | --- | --- | ---: | ---: | ---: | --- | --- |
| 52 | `grammar` | `CallSite` | `row` | `row` | 13 | 0 | 0 | MATCH | `CallSite.h.ct:14` |
| 136 | `grammar` | `ParserScratch` | `row` | `row` | 11 | 0 | 0 | MATCH | `Parser.h.ct:421` |
| 187 | `symbols` | `FnParamSet` | `row` | `row` | 3 | 0 | 0 | MATCH | `Symbols.h.ct:167` |
| 252 | `semantics` | `LeakState` | `row` | `row` | 4 | 0 | 0 | MATCH | `Memory.h.ct:75` |
| 294 | `tir` | `Tstmt` | `row` | `row` | 15 | 0 | 0 | MATCH | `TModuleTypes.h.ct:155` |
| 335 | `lir` | `ct_lshellrow` | `row` | `row` | 6 | 0 | 0 | MATCH | `LModule.h.ct:284` |
| 427 | `program` | `Call` | `row` | `row` | 3 | 0 | 0 | MATCH | `MapTable.h.ct:16` |
| 510 | `diag` | `Warn` | `row` | `row` | 9 | 0 | 0 | MATCH | `Diag.h.ct:43` |
| 51 | `ast` | `ct_StrPoolNs` | `host` | `host` | 0 | 5 | 1 | MATCH | `StrPool.h.ct:17` |
| 94 | `grammar` | `ct_StmtRangeScanNs` | `host` | `value` | 0 | 4 | 0 | **MISMATCH** | `StmtRangeScan.h.ct:34` |
| 131 | `grammar` | `ct_ParseImpl` | `host` | `host` | 5 | 16 | 0 | MATCH | `Parser.h.ct:224` |
| 229 | `semantics` | `OwnFind` | `host` | `value` | 0 | 3 | 0 | **MISMATCH** | `OwnershipPlanner.h.ct:307` |
| 344 | `lir` | `LmodTypes` | `host` | `value` | 0 | 2 | 0 | **MISMATCH** | `LModule.h.ct:347` |
| 394 | `emit` | `EntryMap` | `host` | `session` | 0 | 9 | 0 | **MISMATCH** | `EntryWriter.h.ct:142` |
| 476 | `semantics` | `ct_BuildChecksAbiNs` | `host` | `session` | 0 | 11 | 0 | **MISMATCH** | `BuildChecks.h.ct:47` |
| 527 | `pkg` | `ct_PkgGitNs` | `host` | `session` | 0 | 8 | 0 | **MISMATCH** | `PkgGit.h.ct:24` |
| 42 | `ast` | `Arena` | `session` | `host` | 3 | 6 | 1 | **MISMATCH** | `Arena.h.ct:163` |
| 175 | `symbols` | `AliasExport` | `session` | `session` | 2 | 10 | 0 | MATCH | `Symbols.h.ct:1348` |
| 250 | `semantics` | `CheckOpts` | `session` | `host` | 3 | 8 | 2 | **MISMATCH** | `CheckEntry.h.ct:44` |
| 368 | `emit` | `ct_EmitCond` | `session` | `host` | 1 | 8 | 1 | **MISMATCH** | `EmitWriters.h.ct:463` |
| 375 | `emit` | `ct_EmitInline` | `session` | `host` | 1 | 12 | 1 | **MISMATCH** | `EmitWriters.h.ct:477` |
| 418 | `emit` | `Init` | `session` | `host` | 2 | 10 | 1 | **MISMATCH** | `Init.h.ct:40` |
| 454 | `build` | `ct_ModuleUnits` | `session` | `host` | 2 | 12 | 1 | **MISMATCH** | `Module.h.ct:319` |
| 272 | `tir` | `ct_BlockBuilder` | `value` | `value` | 2 | 1 | 0 | MATCH | `TBuilder.h.ct:475` |
| 276 | `tir` | `ct_TypeBuilder` | `value` | `host` | 1 | **15** | 0 | **MISMATCH** | `TBuilder.h.ct:458` |
| 374 | `emit` | `ct_EmitInit` | `value` | `host` | 1 | 5 | 1 | **MISMATCH** | `EmitWriters.h.ct:466` |
| 388 | `emit` | `ct_EmitTry` | `value` | `host` | 1 | 2 | 1 | **MISMATCH** | `EmitWriters.h.ct:489` |
| 439 | `build` | `ct_ModuleBuild` | `value` | `host` | 1 | 2 | 1 | **MISMATCH** | `Module.h.ct:330` |
| 444 | `build` | `ct_ModuleOptions` | `value` | `host` | 1 | 5 | 1 | **MISMATCH** | `Module.h.ct:327` |
| 483 | `build` | `AmalgamWriter` | `value` | `host` | **10** | **14** | 0 | **MISMATCH** | `AmalgamWriter.h.ct:892` |

- **Sample-30 agreement**: **`12 / 30` (`40.0%`)** (`18` mismatches).
- **Full-population scan (`515/521` resolved + `6` missing)**: **`347 / 515` (`67.4%`)** agreement, **`168` mismatches** — including **`37` severe `row`-with-methods violations (`DG-02`)** (e.g., `ExprStaticTypeHost` 22 methods, `BareTable` 14, `StmtDefer` 13, `AdtTable` 13, `ct_ParseDecl` 12, `StmtMatchHost` 11, `Scope` 10) and **`14` hard size-bound violations** (`EntryWriter` `value` with 14f/68m, `ShellWriter` `value` with 2f/50m, `AmalgamTrim` `value` with 16f/19m, `TokenStream` `session` with 5f/53m, `ct_EmitHoist` `session` with 1f/19m).
- **Actionable takeaway for `LANG-73 Q3`**: Before the Q3 reconciliation gate can go live, ARCH must (1) resolve the 37 `row`-with-methods and 14 oversized `value`/`session` entries in `selfhost/types.tsv`, and (2) pin whether stateless zero-field `*Ns` types infer as `host`, `value`/`session`, or a 5th `ns` kind.

---

### Direction H — AI-Corpus Perspective (50-Function Hot-Path Audit)

#### Scoring Rubric (`0–10`: "How Distinguishable from C Is This CT Code?")
Five dimensions (`0–2` points each):
1. **D1 Container & String** (`2`: uses `Vec`/`Map`/`String`/`Str`/`intern` & 0 raw libc; `1`: `<=2` libc & 0 alloc; `0`: `>=3` libc or raw alloc).
2. **D2 Control-Flow & Discriminants** (`2`: uses `match`, 0 `switch`, `<=2` `else if`; `1`: 0 `switch`, `<=3` `else if`; `0`: `switch` or deep `else if` chains).
3. **D3 Ownership & Error Signaling** (`2`: uses `Result`/`Option`/`errdefer` or clean non-`-1`/zero-`free` body; `1`: 0 alloc & `<=1` `free`; `0`: manual `free()` ladders or alloc + `-1`).
4. **D4 Loop & Decl Modernity** (`2`: 0 manual `for(i=0;...)` & `<=1` C89 top decl; `1`: `<=2` index loops & `<=3` C89 decls; `0`: `>=3` loops or `>=4` C89 decls).
5. **D5 CT Object Syntax Surface** (`2`: `>=3` `self->`/`Type::` calls & 0 `(T*)0`/`void*`; `1`: `>=1` CT call & `<=1` cast; `0`: pure C syntax/casts).

#### Population & Sample-50 Results (Stratified Across 953 Hot-Path Functions `>=25` LOC)
- **Sample-50** (`12` parser, `10` typecheck, `12` emitter, `8` ir_lower, `8` build_pkg): **mean `5.56 / 10`**, median `6`, min `2`, max `8` (`{2:1, 3:4, 4:5, 5:14, 6:11, 7:12, 8:3}`).
- **Domain Ranking (worst → best)**: `build_pkg` **`4.75`** < `typecheck` **`5.30`** < `parser` **`5.42`** < `emitter` **`6.08`** < `ir_lower` **`6.12`**.
- **Full 953 hot-path functions**: mean `5.80 / 10`; **`84` (`8.8%`) score `<=3`** (virtually indistinguishable from C89/C99); **`0`** score `9–10` (because `String`, `Map`, `Option`, and `Result` are absent across hot paths).

#### 20 Worst Samples from Sample-50 (Directly Ranking `SH-195` Priorities)

| # | Score `(D1..D5)` | `file:line` (`68c345c71`) | Function | LOC | Key C-Idiom Signals | `SH-195` Slice |
| ---: | --- | --- | --- | ---: | --- | --- |
| 1 | **`2/10`** `(0,1,0,0,1)` | [ExprAdtCtor.h.ct:191](file:///root/ws/ct-lang/selfhost/ct-ast/grammar/ExprAdtCtor.h.ct#L191) | `parse_new_expr` | 130 | `libc=8` (`free=6`), `c89=7` | D3 + `errdefer` |
| 2 | **`3/10`** `(0,1,0,0,2)` | [AmalgamWriter.h.ct:1106](file:///root/ws/ct-lang/selfhost/ct-ast/build/AmalgamWriter.h.ct#L1106) | `merge_header_to` | 121 | `libc=8` (`free=8`), `loops=6`, `c89=9` | D2/D3 + `SH-190` |
| 3 | **`3/10`** `(0,1,0,2,0)` | [Cache.h.ct:209](file:///root/ws/ct-lang/selfhost/ct-ast/build/Cache.type.ct#L209) | `store` | 32 | `libc=4` (`free=3`), raw C paths | D3 (`String`) |
| 4 | **`3/10`** `(0,1,0,0,2)` | [ParseUnit.h.ct:113](file:///root/ws/ct-lang/selfhost/ct-ast/grammar/ParseUnit.h.ct#L113) | `ct_cname_scan` | 95 | **Brand-new S5.5 code!** `malloc=1`, `loops=3`, free fn | `SH-193`/`SH-194` |
| 5 | **`3/10`** `(1,1,0,1,0)` | [Lower.h.ct:895](file:///root/ws/ct-lang/selfhost/ct-ast/lir/Lower.h.ct#L895) | `ct_lir_build_program` | 97 | `free=2`, raw `int rc`, no CT surface | D5 (`errdefer`) |
| 6 | **`4/10`** `(0,1,0,2,1)` | [Stmt.h.ct:1625](file:///root/ws/ct-lang/selfhost/ct-ast/grammar/Stmt.h.ct#L1625) | `pdn_brace_init` | 91 | `libc=3` (`free=3`), `ei=2` | D3 + D4 |
| 7 | **`4/10`** `(0,1,1,0,2)` | [DeclWriter.h.ct:916](file:///root/ws/ct-lang/selfhost/ct-ast/emit/DeclWriter.type.ct#L916) | `emit_maps` | 71 | `libc=3`, `loops=4` | D2 (`Vec`) |
| 8 | **`4/10`** `(0,1,2,1,0)` | [BuildChecks.h.ct:422](file:///root/ws/ct-lang/selfhost/ct-ast/semantics/BuildChecks.type.ct#L422) | `build_checks_check_drop_visibility` | 49 | `libc=3`, `void*` | D3 + typed ptrs |
| 9 | **`4/10`** `(1,1,1,1,0)` | [Module.h.ct:2544](file:///root/ws/ct-lang/selfhost/ct-ast/build/Module.h.ct#L2544) | `lu_register` | 108 | `void*`, manual `rc` | D2 + typed ptrs |
| 10 | **`4/10`** `(1,1,2,0,0)` | [PkgStore.h.ct:94](file:///root/ws/ct-lang/selfhost/ct-ast/pkg/PkgStore.type.ct#L94) | `sha256_block` | 48 | `loops=2`, `c89=4` (crypto kernel — low priority) | Exempt (kernel) |
| 11 | **`5/10`** `(0,1,2,0,2)` | [EntryWriter.h.ct:1006](file:///root/ws/ct-lang/selfhost/ct-ast/emit/EntryWriter.h.ct#L1006) | `ct_inst_elem_foreign` | 31 | `libc=7` (`strcmp`), `c89=4` | D3 (`Str`) |
| 12 | **`5/10`** `(0,2,1,0,2)` | [TypeInfer.h.ct:1115](file:///root/ws/ct-lang/selfhost/ct-ast/semantics/TypeInfer.type.ct#L1115) | `tc_maybe_box` | 198 | `libc=6`, `loops=2`, `c89=5` | D3 (`String`) |
| 13 | **`5/10`** `(0,1,1,1,2)` | [Symbols.h.ct:3902](file:///root/ws/ct-lang/selfhost/ct-ast/symbols/Symbols.type.ct#L3902) | `ct_tmpl_add` | 72 | `libc=6`, raw table | D2 (`Symbols`) |
| 14 | **`5/10`** `(0,1,2,0,2)` | [ExprSubscript.h.ct:702](file:///root/ws/ct-lang/selfhost/ct-ast/grammar/ExprSubscript.type.ct#L702) | `iface_index_method` | 116 | `libc=4`, `loops=3` | D3 (`Str`) |
| 15 | **`5/10`** `(0,1,1,1,2)` | [Expr.h.ct:1742](file:///root/ws/ct-lang/selfhost/ct-ast/grammar/Expr.h.ct#L1742) | `bind_outconv_rewrite` | 181 | `libc=3`, `ei=3`, `loops=2` | D4 + D3 |
| 16 | **`5/10`** `(1,1,1,0,2)` | [ShellWriter.h.ct:284](file:///root/ws/ct-lang/selfhost/ct-ast/emit/ShellWriter.type.ct#L284) | `emit_unit_body` | 216 | `libc=2`, `loops=6` | D2 + `SH-190` |
| 17 | **`5/10`** `(1,1,1,0,2)` | [OwnershipPlanner.h.ct:1639](file:///root/ws/ct-lang/selfhost/ct-ast/semantics/OwnershipPlanner.type.ct#L1639) | `sb_assign` | 163 | `libc=2`, `ei=2`, `c89=4` | D4 |
| 18 | **`5/10`** `(1,1,1,2,0)` | [TraitSlot.h.ct:98](file:///root/ws/ct-lang/selfhost/ct-ast/semantics/TraitSlot.type.ct#L98) | `ct_overload_key_text` | 53 | `free=1`, manual buf | D3 (`String`) |
| 19 | **`5/10`** `(1,1,1,0,2)` | [ExprOptional.h.ct:306](file:///root/ws/ct-lang/selfhost/ct-ast/grammar/ExprOptional.type.ct#L306) | `opt_subscript` | 50 | `libc=1`, `c89=4` | Style/C89 |
| 20 | **`5/10`** `(1,0,1,1,2)` | [LirPrint.h.ct:1594](file:///root/ws/ct-lang/selfhost/ct-ast/emit/LirPrint.type.ct#L1594) | `expr_13` | 42 | `switch=1`, `loops=2` | D4 (`match`) |

---

### Direction I — D2 / D3 / D4 Remainder Scoping Refresh (`SH-195` at `68c345c71`)

| Slice | Old Estimate (`dogfooding.md` §3.6 / `SH-195`) | **Refreshed Exact Scope (`68c345c71`)** | Effort & Ordering Constraints | `SH-194` Ratchet Guard |
| --- | --- | --- | --- | --- |
| **D2 Containerization** | `Symbols` "~34 realloc sites" | **`94` total clean `realloc(`** across `38` files. **`Symbols.h.ct` has `15` `realloc(`** (`1` shared `ct_SymRows::rows_ensure` at `:93` with `13` call sites + `14` direct `realloc(` = `27` growth sites; note D-045 intentionally kept 6 row arrays raw to avoid header `Vec` symbol emission!). Next clusters: `EmitWriters` (`7`), `Expr` (`6`), `StmtMatch` (`6`), `MapBuild` (`5`), `PkgLock` (`5`), `AmalgamWriter` (`4`), `Module` (`4`). | **High effort**: must run **after** OO S6/S7 (avoid merge conflicts on `Symbols`/`Module` type renames) AND after `SH-188`/`SH-201` (`Vec`/`Map` overflow fixes) & M2 (`SH-155` OOM contract). | Must strictly decrease `realloc(` & `free(`; must **not** add `malloc(` or `void *`. |
| **D3 Naming (`snprintf` → `String`)** | `294` `snprintf` | **`269` clean `\bsnprintf\(`** (`285` literal `snprintf(`, `294` substring): **`grammar` `135`** (50.2% — led by `StmtMatch` `43`, `Parser` `29`), `pkg` `30`, `semantics` `30`, `emit` `25`, `symbols` `25`, `lir` `12`, `build` `10`, `cli` `1`, `diag` `1`. Purpose split: `175` name/type/emit formatting, `85` diagnostics, `9` path/cmd. | **Medium–High**: highest AI-corpus payoff (combined with `strcmp` `1,442` → `Str::eq`). Safe to slice per module (`pkg` → `semantics` → `grammar`) after S6 renames finish. | Must strictly decrease `snprintf(` and `strlen(`/`memcpy(`/`free(`; forbid `ModuleBoundary`-style `malloc` workarounds! |
| **D4 Discriminant `match`** | `83` `match` vs `758` `else if` | **`29` clean `match (`** (`37` `match ... {`), **`755` clean `else if (`**, **`45` `switch (`**, and **`737` `kind ==/!=`** comparisons. Biggest targets: `EmitWriters` (`113` `else if`), `Expr` (`65`), `Parser` (`52`), `Stmt` (`43`), `LirPrint` (`29` `switch` + `21` `else if`). | **Low–Medium**: independent of M2/OOM; wait for S6/S7 closeout to avoid churn; fix emitter's compound-literal `self` rewrite sharp edge (`dogfooding.md` §3.6 L152) first. | Must not regress `dogfood_metrics.py` `switch`/`match` pins or `SH-194` libc counts. |

---

### Direction J — `SH-194` Ratchet Baseline Preparation (`68c345c71`)

#### 1. Three-Mode Totals & Drift Since `17deab1cd` (2026-12-13)
Exact commands for Mode 1 (`dogfooding.md` §3.8.1) and Mode 2 (`SH-194` verbatim):
```bash
# Mode 1 (dogfooding.md §3.8.1): grep -rhoF '<sym>(' selfhost/ct-ast --include='*.ct' | wc -l
# Mode 2 (SH-194 §现状 verbatim): grep -rhoF '<sym>' (first 7) / 'free(' / 'void *'
# Mode 3 (Recommended clean gate): strip C comments & string literals, then \b<sym>\s*\(
```

| Symbol | Mode 1 (`§3.8.1` `<sym>(`) | Δ vs `17deab1cd` | Mode 2 (`SH-194` verbatim) | Δ vs `17deab1cd` | **Mode 3 (Clean Code `\b<sym>\(`)** | Δ vs `17deab1cd` | Mode 2 False Positives |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `strcmp` | `1,443` | `+4` | `1,456` | `+4` | **`1,442`** | `+4` | `14` (comments/names) |
| `strlen` | `391` | `0` | `393` | `0` | **`391`** | `0` | `2` |
| `memcpy` | `89` | `+2` | `93` | `+2` | **`89`** | `+2` | `4` |
| `memcmp` | `21` | `0` | `22` | `0` | **`21`** | `0` | `1` |
| `snprintf` | `285` | `0` | `294` | `0` | **`269`** | `0` | `25` (`16` `vsnprintf(` + `9` comments) |
| `malloc` | `75` | `+1` | `100` | `+1` | **`66`** | `+1` | `34` (comments/strings) |
| `realloc` | `94` | `0` | `128` | `0` | **`94`** | `0` | `34` (comments/strings) |
| `free(` | `633` | `+1` | `633` | `+1` | **`541`** | `+1` | **`92`** (`90` `*_free(` methods + `2` comments!) |
| **8-Sym Total** | **`3,031`** | **`+8`** | **`3,119`** | **`+8`** | **`2,913`** | **`+8`** | **`206`** |
| `void *` | `606` | `0` | `606` | `0` | **`486`** | `0` | `120` (comments/strings) |

- **Files changed vs `17deab1cd` (2026-12-13) — ONLY 2 files (both from S5.5 `#c-name`)**:
  1. [grammar/ParseUnit.h.ct](file:///root/ws/ct-lang/selfhost/ct-ast/grammar/ParseUnit.h.ct): `strcmp +1`, `memcpy +2`, `malloc +1`, `free( +1` (`+5` libc calls).
  2. [source/Intern.h.ct](file:///root/ws/ct-lang/selfhost/ct-ast/source/Intern.h.ct): `strcmp +3` (`+3` libc calls).

#### 2. Per-File Pin Table (`98` Non-Zero Files of `126` `.ct` Files; Mode 1 `§3.8.1` `<sym>(`口径)
*(The remaining 28 `.ct` files in `selfhost/ct-ast/**` have `0` across all 9 columns.)*

| File (`selfhost/ct-ast/...`) | `strcmp(` | `strlen(` | `memcpy(` | `memcmp(` | `snprintf(` | `malloc(` | `realloc(` | `free(` | Total(8) | `void *` |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `ast/Arena.type.ct` | 0 | 0 | 0 | 0 | 0 | 0 | 1 | 0 | **1** | 0 |
| `build/AmalgamWriter.h.ct` | 13 | 18 | 5 | 4 | 0 | 4 | 4 | 81 | **129** | 0 |
| `build/Cache.type.ct` | 0 | 3 | 0 | 1 | 3 | 2 | 1 | 11 | **21** | 0 |
| `build/CheckBoundary.type.ct` | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | **0** | 2 |
| `build/EmitBoundary.type.ct` | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | **0** | 3 |
| `build/LowerBoundary.type.ct` | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | **0** | 8 |
| `build/Module.h.ct` | 82 | 12 | 0 | 0 | 7 | 2 | 4 | 63 | **170** | 40 |
| `build/ModuleBoundary.type.ct` | 12 | 6 | 1 | 0 | 0 | 2 | 0 | 2 | **23** | 0 |
| `build/UnitGraph.type.ct` | 0 | 0 | 0 | 0 | 0 | 1 | 0 | 1 | **2** | 0 |
| `cli/Driver.h.ct` | 73 | 14 | 2 | 0 | 1 | 3 | 0 | 8 | **101** | 16 |
| `cli/SourceScan.type.ct` | 0 | 2 | 0 | 0 | 0 | 0 | 0 | 0 | **2** | 0 |
| `diag/Diag.h.ct` | 0 | 1 | 1 | 0 | 1 | 1 | 1 | 3 | **8** | 0 |
| `emit/DeclWriter.type.ct` | 28 | 6 | 0 | 0 | 0 | 1 | 3 | 1 | **39** | 13 |
| `emit/EmitHeader.type.ct` | 29 | 6 | 0 | 0 | 0 | 1 | 0 | 1 | **37** | 5 |
| `emit/EmitInvariant.type.ct` | 12 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | **12** | 0 |
| `emit/EmitWriters.h.ct` | 108 | 15 | 1 | 0 | 9 | 6 | 7 | 44 | **190** | 67 |
| `emit/Emitter.h.ct` | 3 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | **4** | 32 |
| `emit/EmitterCore.type.ct` | 2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | **2** | 0 |
| `emit/EmitterMapText.type.ct` | 0 | 0 | 0 | 0 | 1 | 0 | 0 | 1 | **2** | 0 |
| `emit/EmitterQuery.type.ct` | 7 | 1 | 0 | 0 | 1 | 0 | 0 | 1 | **10** | 0 |
| `emit/EmitterText.type.ct` | 3 | 1 | 0 | 0 | 0 | 1 | 0 | 2 | **7** | 0 |
| `emit/EmitterTry.type.ct` | 4 | 3 | 0 | 0 | 2 | 0 | 0 | 0 | **9** | 0 |
| `emit/EntryWriter.h.ct` | 39 | 1 | 0 | 0 | 0 | 1 | 3 | 13 | **57** | 14 |
| `emit/Init.type.ct` | 0 | 4 | 0 | 1 | 0 | 0 | 0 | 0 | **5** | 4 |
| `emit/LirPrint.type.ct` | 5 | 19 | 1 | 0 | 12 | 0 | 0 | 1 | **38** | 5 |
| `emit/ShellWriter.type.ct` | 34 | 0 | 0 | 0 | 0 | 3 | 0 | 2 | **39** | 21 |
| `grammar/Expr.h.ct` | 146 | 22 | 1 | 0 | 3 | 3 | 6 | 10 | **191** | 34 |
| `grammar/ExprAdtCtor.h.ct` | 4 | 1 | 0 | 0 | 0 | 0 | 0 | 6 | **11** | 0 |
| `grammar/ExprBinding.type.ct` | 7 | 2 | 0 | 0 | 3 | 0 | 0 | 0 | **12** | 0 |
| `grammar/ExprCallCheck.type.ct` | 1 | 0 | 0 | 0 | 2 | 0 | 1 | 0 | **4** | 0 |
| `grammar/ExprClosure.type.ct` | 2 | 1 | 0 | 0 | 5 | 0 | 0 | 0 | **8** | 2 |
| `grammar/ExprInstantiate.type.ct` | 25 | 1 | 0 | 0 | 2 | 0 | 0 | 0 | **28** | 0 |
| `grammar/ExprOptional.type.ct` | 4 | 4 | 0 | 0 | 0 | 0 | 0 | 0 | **8** | 0 |
| `grammar/ExprPure.type.ct` | 4 | 0 | 0 | 0 | 1 | 0 | 0 | 0 | **5** | 0 |
| `grammar/ExprStaticType.type.ct` | 10 | 5 | 0 | 0 | 4 | 0 | 0 | 0 | **19** | 0 |
| `grammar/ExprSubscript.type.ct` | 19 | 1 | 0 | 0 | 1 | 0 | 0 | 0 | **21** | 0 |
| `grammar/ExprTypeParse.type.ct` | 48 | 7 | 0 | 0 | 3 | 2 | 0 | 4 | **64** | 2 |
| `grammar/ExprTypeText.type.ct` | 38 | 0 | 0 | 0 | 5 | 0 | 0 | 0 | **43** | 0 |
| `grammar/ExprTypes.h.ct` | 25 | 7 | 0 | 0 | 5 | 0 | 0 | 0 | **37** | 13 |
| `grammar/MapBuild.h.ct` | 18 | 4 | 3 | 0 | 0 | 0 | 5 | 0 | **30** | 13 |
| `grammar/Mem2Writes.type.ct` | 10 | 0 | 0 | 0 | 1 | 0 | 2 | 0 | **13** | 1 |
| `grammar/ParseSupport.h.ct` | 15 | 7 | 1 | 7 | 12 | 0 | 1 | 0 | **43** | 54 |
| `grammar/ParseUnit.h.ct` *(Δ +5)* | 2 | 4 | 2 | 0 | 0 | 1 | 0 | 1 | **10** | 5 |
| `grammar/Parser.h.ct` | 80 | 13 | 0 | 1 | 29 | 4 | 2 | 30 | **159** | 21 |
| `grammar/StdTable.type.ct` | 2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | **2** | 0 |
| `grammar/Stmt.h.ct` | 33 | 7 | 0 | 0 | 5 | 1 | 0 | 21 | **67** | 13 |
| `grammar/StmtControl.type.ct` | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | **1** | 0 |
| `grammar/StmtDefer.type.ct` | 5 | 2 | 0 | 0 | 0 | 0 | 0 | 0 | **7** | 0 |
| `grammar/StmtLoop.type.ct` | 7 | 1 | 0 | 0 | 1 | 0 | 0 | 0 | **9** | 0 |
| `grammar/StmtMatch.type.ct` | 25 | 5 | 4 | 0 | 43 | 3 | 6 | 53 | **139** | 7 |
| `grammar/StmtRangeScan.type.ct` | 0 | 0 | 0 | 0 | 2 | 0 | 0 | 0 | **2** | 0 |
| `grammar/StmtRangeText.type.ct` | 3 | 0 | 0 | 0 | 7 | 0 | 0 | 0 | **10** | 0 |
| `grammar/StmtSwitch.type.ct` | 1 | 0 | 0 | 0 | 0 | 0 | 2 | 0 | **3** | 0 |
| `grammar/StmtUninit.type.ct` | 5 | 0 | 0 | 0 | 1 | 0 | 0 | 0 | **6** | 0 |
| `grammar/TypeChk.type.ct` | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | **0** | 7 |
| `grammar/TypeSpelling.type.ct` | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | **0** | 1 |
| `lex/Lexer.type.ct` | 0 | 2 | 2 | 2 | 0 | 0 | 1 | 0 | **7** | 0 |
| `lex/TokenStream.type.ct` | 0 | 2 | 2 | 2 | 0 | 0 | 1 | 0 | **7** | 0 |
| `lir/CleanupPlanner.type.ct` | 4 | 1 | 0 | 0 | 0 | 0 | 2 | 0 | **7** | 0 |
| `lir/LModule.type.ct` | 2 | 1 | 0 | 0 | 1 | 0 | 1 | 11 | **16** | 21 |
| `lir/LModuleTypes.type.ct` | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | **0** | 5 |
| `lir/LirExpect.type.ct` | 12 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | **12** | 0 |
| `lir/Lower.h.ct` | 4 | 0 | 0 | 0 | 0 | 0 | 0 | 9 | **13** | 9 |
| `lir/LowerEntry.type.ct` | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | **0** | 8 |
| `lir/LowerExpr.type.ct` | 18 | 6 | 2 | 0 | 0 | 1 | 1 | 7 | **35** | 1 |
| `lir/LowerSession.type.ct` | 2 | 0 | 0 | 0 | 0 | 0 | 0 | 10 | **12** | 0 |
| `lir/LowerStmt.type.ct` | 5 | 5 | 2 | 0 | 2 | 0 | 0 | 3 | **17** | 1 |
| `lir/LowerTypes.type.ct` | 12 | 20 | 18 | 0 | 9 | 1 | 0 | 6 | **66** | 0 |
| `main.ct` | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | **0** | 1 |
| `pkg/Pkg.h.ct` | 39 | 7 | 5 | 1 | 5 | 2 | 2 | 31 | **92** | 0 |
| `pkg/PkgGit.type.ct` | 2 | 4 | 3 | 0 | 0 | 0 | 0 | 0 | **9** | 0 |
| `pkg/PkgIndex.type.ct` | 0 | 0 | 2 | 0 | 2 | 0 | 1 | 0 | **5** | 0 |
| `pkg/PkgInstall.type.ct` | 57 | 8 | 3 | 0 | 11 | 3 | 1 | 26 | **109** | 0 |
| `pkg/PkgLock.type.ct` | 12 | 4 | 1 | 1 | 2 | 1 | 5 | 6 | **32** | 0 |
| `pkg/PkgMeta.type.ct` | 13 | 14 | 2 | 0 | 7 | 1 | 1 | 6 | **44** | 0 |
| `pkg/PkgStore.type.ct` | 14 | 9 | 3 | 0 | 3 | 2 | 1 | 31 | **63** | 0 |
| `pkg/PkgText.h.ct` | 0 | 7 | 1 | 0 | 5 | 1 | 1 | 3 | **18** | 6 |
| `program/AbiPlan.type.ct` | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 10 | **10** | 0 |
| `program/BuildApi.h.ct` | 0 | 0 | 0 | 0 | 6 | 2 | 0 | 4 | **12** | 0 |
| `program/BuildCtx.type.ct` | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | **0** | 6 |
| `semantics/BuildChecks.type.ct` | 13 | 3 | 1 | 0 | 0 | 0 | 1 | 5 | **23** | 13 |
| `semantics/CheckEntry.type.ct` | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | **0** | 2 |
| `semantics/Memory.type.ct` | 12 | 4 | 0 | 0 | 0 | 2 | 1 | 0 | **19** | 2 |
| `semantics/OwnershipPlanner.type.ct` | 16 | 12 | 0 | 0 | 0 | 2 | 0 | 4 | **34** | 9 |
| `semantics/ParseBoundary.h.ct` | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | **0** | 4 |
| `semantics/ParseEntry.h.ct` | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | **0** | 50 |
| `semantics/TraitSlot.type.ct` | 5 | 0 | 0 | 0 | 0 | 0 | 0 | 1 | **6** | 0 |
| `semantics/TypeInfer.type.ct` | 28 | 11 | 0 | 0 | 22 | 2 | 0 | 4 | **67** | 1 |
| `semantics/TypeInitRewrite.type.ct` | 9 | 9 | 2 | 0 | 8 | 3 | 1 | 39 | **71** | 1 |
| `source/Intern.h.ct` *(Δ +3)* | 3 | 3 | 3 | 1 | 2 | 3 | 0 | 9 | **24** | 0 |
| `source/LineIndex.type.ct` | 0 | 0 | 0 | 0 | 0 | 0 | 1 | 1 | **2** | 0 |
| `source/Sh.h.ct` | 0 | 12 | 3 | 0 | 3 | 6 | 3 | 8 | **35** | 0 |
| `source/SourceFile.type.ct` | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 2 | **2** | 0 |
| `symbols/Symbols.type.ct` | 75 | 4 | 1 | 0 | 24 | 0 | 15 | 16 | **135** | 15 |
| `symbols/SymbolsTypeText.type.ct` | 17 | 16 | 5 | 0 | 1 | 1 | 2 | 1 | **43** | 1 |
| `tir/TBuilder.type.ct` | 53 | 18 | 6 | 0 | 0 | 0 | 1 | 7 | **85** | 12 |
| `tir/TGraph.h.ct` | 15 | 1 | 0 | 0 | 0 | 0 | 1 | 12 | **29** | 4 |
| `tir/TModule.type.ct` | 7 | 1 | 0 | 0 | 0 | 0 | 1 | 1 | **10** | 31 |
| **TOTAL (`126` files)** | **`1,443`** | **`391`** | **`89`** | **`21`** | **`285`** | **`75`** | **`94`** | **`633`** | **`3,031`** | **`606`** |

---

## 3. Deduplicated Delta Findings List (`68c345c71`)

> Strictly deduplicated against `dogfooding.md`, `SH-193`–`SH-195`, `REF-3b`/`3c`, `OO S4–S7`, `LANG-73`, `D-095`, and `D-098`.

### P1 — High Severity (Gate Regression, Broken Type-Kind Ledger, Cross-Ledger Drift, OOM Bridge)

| ID | Tag / P | Location (`68c345c71`) | Evidence | Suggested Fix Location |
| --- | --- | --- | --- | --- |
| **DG-01** | **[BACKFILL/UPGRADE `SH-193`] P1** | [ParseUnit.h.ct:99,105,115](file:///root/ws/ct-lang/selfhost/ct-ast/grammar/ParseUnit.h.ct#L99-L115), [Intern.h.ct:66,71,86](file:///root/ws/ct-lang/selfhost/ct-ast/source/Intern.h.ct#L66-L86) | `free_fn_check` grew from **5** (`17deab1cd`) to **11** violations (`+6` new S5.5 free functions + `8` new libc calls) because `selfhost/check-all.sh` still does not run `tools/check.sh g1`. | Move the 6 `ct_*cname*` functions onto `PuCfg`/`InternNs` and wire `tools/check.sh g1` into `selfhost/check-all.sh`. |
| **DG-02** | **[NEW] P1** | [selfhost/types.tsv:117-203](file:///root/ws/ct-lang/selfhost/types.tsv#L117-L203) (`37` `row` + `14` `value`/`session` entries) | Sample-30 kind-ledger trial agreed on only **`12/30 (40.0%)`** (`347/515 = 67.4%` full pop). **`37` types marked `row` actually have 1–22 methods** (`ExprStaticTypeHost` 22, `BareTable` 14, `StmtDefer` 13, `AdtTable` 13, `Scope` 10), silently exempting them from `--limits`, `type_level_check`, and future `.trait.ct` import rules; `14` `value`/`session` types exceed 5×5 / 10×12 (`EntryWriter` 14f/68m, `TokenStream` 5f/53m). | Reclassify the 37 `row`-with-methods + 14 oversized entries in `selfhost/types.tsv` and formalize `*Ns` kind inference rules for `LANG-73 Q3`. |
| **DG-03** | **[NEW] P1** | [lir/module.toml:4](file:///root/ws/ct-lang/selfhost/ct-ast/lir/module.toml#L4), [selfhost/types.tsv:320-349](file:///root/ws/ct-lang/selfhost/types.tsv#L320-L349), [oo-accessors.tsv:20-28](file:///root/ws/ct-lang/docs/design/oo-accessors.tsv#L20-L28) | S6 renamed `ct_{closure,hoist_ref,hoist_slot,into,own,param}_table` in [LowerSession.h.ct:86-106](file:///root/ws/ct-lang/selfhost/ct-ast/lir/LowerSession.type.ct#L86-L106) to `{Closure,HoistRef,HoistSlot,Into,OwnLocal,Param}Table`, leaving 6 dangling names in all 3 ledgers while `test/check-accessors.sh` still reports `OK`. | Sync the 6 renamed table symbols across `lir/module.toml`, `selfhost/types.tsv`, and `docs/design/oo-accessors.tsv`; strengthen `test/check-accessors.sh` to verify return-type existence. |
| **DG-04** | **[BACKFILL `SH-190`] P1** | [AmalgamWriter.h.ct:192-202,782,1077](file:///root/ws/ct-lang/selfhost/ct-ast/build/AmalgamWriter.h.ct#L192-L202), [ShellWriter.h.ct:1943,2128](file:///root/ws/ct-lang/selfhost/ct-ast/emit/ShellWriter.type.ct#L1943), [EmitWriters.h.ct:2397](file:///root/ws/ct-lang/selfhost/ct-ast/emit/EmitWriters.h.ct#L2397) | Source-layer bridge for Pass-3 self-host OOM (`+2,200 MiB VmSize` in 24s): permanent `prog_alloc`/`scratch_alloc` arena chunks are allocated for per-item/per-method temporaries and never released. | Replace with scoped `String`/`Vec<char>` or add a `ScratchMark` rewind frame in `source/Sh.h.ct`. |

### P2 — Medium Severity (Gate Blind Spots, Inflated Metrics, Architectural Drift, Ownership)

| ID | Tag / P | Location (`68c345c71`) | Evidence | Suggested Fix Location |
| --- | --- | --- | --- | --- |
| **DG-05** | **[NEW] P2** | [test/check-global-owners.sh:7](file:///root/ws/ct-lang/test/check-global-owners.sh#L7); [PkgText.h.ct:105](file:///root/ws/ct-lang/selfhost/ct-ast/pkg/PkgText.h.ct#L105), [EmitWriters.h.ct:968](file:///root/ws/ct-lang/selfhost/ct-ast/emit/EmitWriters.h.ct#L968), [Mem2Writes.h.ct:68-73](file:///root/ws/ct-lang/selfhost/ct-ast/grammar/Mem2Writes.type.ct#L68-L73), [Sh.h.ct:342-343](file:///root/ws/ct-lang/selfhost/ct-ast/source/Sh.h.ct#L342-L343), [LowerTypes.h.ct:334](file:///root/ws/ct-lang/selfhost/ct-ast/lir/LowerTypes.type.ct#L334), [LModule.h.ct:738](file:///root/ws/ct-lang/selfhost/ct-ast/lir/LModule.type.ct#L738), [DeclWriter.h.ct:796](file:///root/ws/ct-lang/selfhost/ct-ast/emit/DeclWriter.type.ct#L796), [EmitWriters.h.ct:7325](file:///root/ws/ct-lang/selfhost/ct-ast/emit/EmitWriters.h.ct#L7325) | `check-global-owners.sh` regex `^static [^;]*\bg_` misses **15 real mutable globals** (`pub g_pkg`, `pub g_body_hook`, 6 `mem2_*` tables, and 6 function-local `static` buffers/counters). Only 2/126 files document single-threaded assumptions. | Broaden `test/check-global-owners.sh` to AST/regex scan `pub` + non-`g_` file-scope + fn-local mutable statics; fold `mem2_*` into a session struct and reset `sassert_n` on `Emitter`. |
| **DG-06** | **[NEW] P2** | [tools/dogfood_metrics.py:64-68](file:///root/ws/ct-lang/tools/dogfood_metrics.py#L64-L68) | Runs raw regexes without stripping comments/strings: reports `errdefer = 43` (real: **`1`**, **43×** inflation), `Vec< = 118` excl. `lib` (real: **`35`**, **3.4×**), `match( = 43` (real: **`29`**, **1.5×**). | Strip C comments and string/char literals in `count_text()` before matching and refresh `tools/dogfood_baseline.json`. |
| **DG-07** | **[NEW] P2** | [SH-194](file:///root/ws/ct-lang/issues/selfhost/sh194-libc-ratchet-gate.md#L14-L16) | Verbatim `grep -F`口径 counts 206 false positives (including `90` `*_free(` helper methods under `free(`, `16` `vsnprintf(` under `snprintf`, and `68` comments under `malloc`/`realloc`). | Implement `tools/gates/libc_ratchet_check.py` using comment/string stripping + `\b<sym>\s*\(` (Mode 3 baseline above). |
| **DG-08** | **[NEW] P2** | [ModuleBoundary.h.ct:451,458-462](file:///root/ws/ct-lang/selfhost/ct-ast/build/ModuleBoundary.type.ct#L451-L462) | Goodhart's Law ratchet gaming: comment explicitly explains replacing stack `char tok[64]` with `malloc(64)` + `free()` solely to bypass `dogfood_metrics.py`'s `fixed_buf` check. | Replace with `String`/`Str` view or fix `dogfood_metrics.py` + land `SH-194` so heap allocation cannot evade stack-array ratchets. |
| **DG-09** | **[NEW] P2** | `55` zero-field structs (e.g., [ParseUnit.h.ct:210-222](file:///root/ws/ct-lang/selfhost/ct-ast/grammar/ParseUnit.h.ct#L210-L222), [Intern.h.ct:44](file:///root/ws/ct-lang/selfhost/ct-ast/source/Intern.h.ct#L44), [Sh.h.ct:173](file:///root/ws/ct-lang/selfhost/ct-ast/source/Sh.h.ct#L173), [Pkg.h.ct:50](file:///root/ws/ct-lang/selfhost/ct-ast/pkg/Pkg.h.ct#L50), [Emitter.h.ct:211-217](file:///root/ws/ct-lang/selfhost/ct-ast/emit/Emitter.h.ct#L211-L217)) & `170+` single-impl traits | `55/186` zero-field structs mutate file-scope `g_*` globals (hidden singletons, missed by `check-naming.py`'s `ns_behavior=0`), and **`99.4%`** of traits have only 1 impl (only `FieldRowOps` at `Symbols.h.ct:531` has 2). | Migrate stateful `*Ns` buckets into real structs owning their `g_*` fields during OO S7/post-S7; allow recursive inherent methods in `ctc` so pseudo-traits can be collapsed. |
| **DG-10** | **[NEW] P2** | [LirExpect.h.ct:32](file:///root/ws/ct-lang/selfhost/ct-ast/lir/LirExpect.type.ct#L32), [Lower.h.ct:81](file:///root/ws/ct-lang/selfhost/ct-ast/lir/Lower.h.ct#L81), [lir/module.toml:6](file:///root/ws/ct-lang/selfhost/ct-ast/lir/module.toml#L6) | Undeclared cross-layer import `lir -> grammar` (`import grammar::Parser;` to fetch `CallTemps`), omitted from `lir/module.toml` `deps`. | Pass `struct CallTemps *` via `LowerConfig`/`LowerEntry` instead of importing `grammar::Parser` from `lir`. |
| **DG-11** | **[NEW] P2** | `307` internal `void *` sites ([EmitWriters.h.ct](file:///root/ws/ct-lang/selfhost/ct-ast/emit/EmitWriters.h.ct), [ParseSupport.h.ct](file:///root/ws/ct-lang/selfhost/ct-ast/grammar/ParseSupport.h.ct), [Module.h.ct](file:///root/ws/ct-lang/selfhost/ct-ast/build/Module.h.ct), [Emitter.h.ct](file:///root/ws/ct-lang/selfhost/ct-ast/emit/Emitter.h.ct)); `56` free-only fns | `63.2%` of clean `void *` uses are internal compiler plumbing (`bind()`, `struct { void *m; }`, `void *out` for `FILE *`), and `56` functions perform cross-boundary `free()` (up to `22`×/fn in `StmtMatch.h.ct:1925`) with zero local allocs. | Replace internal `void *` with typed pointers / `FILE *` and convert cross-boundary `char *` ownership to `String` + `errdefer`. |
| **DG-12** | **[NEW] P2** | [docs/design/oo-type-spec.tsv:247](file:///root/ws/ct-lang/docs/design/oo-type-spec.tsv#L247) | `ct_DiagCfg` maps to target `ct_DiagCfg`, tripping `tools/check-naming.py --check` (`target_non_pascal=1`, `target_ct=1`). | Update target column on line 247 to `DiagCfg`. |
| **DG-13** | **[BACKFILL `SH-155`] P2** | [Driver.h.ct:246,338](file:///root/ws/ct-lang/selfhost/ct-ast/cli/Driver.h.ct#L246), [DeclWriter.h.ct:1945](file:///root/ws/ct-lang/selfhost/ct-ast/emit/DeclWriter.type.ct#L1945), [EmitWriters.h.ct:2963](file:///root/ws/ct-lang/selfhost/ct-ast/emit/EmitWriters.h.ct#L2963), [TypeInfer.h.ct:726,913](file:///root/ws/ct-lang/selfhost/ct-ast/semantics/TypeInfer.type.ct#L726), [Symbols.h.ct:3840](file:///root/ws/ct-lang/selfhost/ct-ast/symbols/Symbols.type.ct#L3840) | Only `2/3,074` fns (`0.1%`) use `Result<T,E>`; `886` use `-1/0` vs `318` inverted `1/0` vs `135` ambiguous `NULL`. Traced Pass-3 silent-`rc=0` OOM clusters to these 5 `.ct` sources. | Adopt uniform M2 OOM policy (`SH-155`) and `Result<T, E>` / `errdefer` at `selfhost/` boundaries. |

### P3 — Low Severity (Hygiene & Scoping Refreshes)

| ID | Tag / P | Location (`68c345c71`) | Evidence | Suggested Fix Location |
| --- | --- | --- | --- | --- |
| **DG-14** | **[NEW] P3** | [AmalgamWriter.h.ct:1712-3051](file:///root/ws/ct-lang/selfhost/ct-ast/build/AmalgamWriter.h.ct#L1712) (`13` `ffi`), [Module.h.ct:1299-4699](file:///root/ws/ct-lang/selfhost/ct-ast/build/Module.h.ct#L1299) (`19` `entry`) | 32 internal compiler wrappers tagged `ct-free: ffi`/`entry` have **zero external C callers** outside `test/ref1`/`test/ref3`. | Convert to methods on `AmalgamWriter`/`AmalgamTrim` and `Module` during `LANG-73` M1 cleanup. |
| **DG-15** | **[NEW] P3** | `cli/module.toml`, `grammar/module.toml` | Declare `deps` on `program` and `semantics` respectively with `0` direct `import` statements. | Prune unused `deps` entries in both `module.toml` files. |
| **DG-16** | **[BACKFILL `SH-195`] P3** | [SH-195](file:///root/ws/ct-lang/issues/selfhost/sh195-dogfooding-d2d3d4-remainder.md), [Symbols.h.ct:84-103](file:///root/ws/ct-lang/selfhost/ct-ast/symbols/Symbols.type.ct#L84-L103) | Refreshes `SH-195` scope: `Symbols.h.ct` has `15` `realloc(` (`1` `rows_ensure` + `14` direct = `27` growth sites, not `~34`), clean `match (` = `29` (not `83`), clean `String`/`Map` = `0`. | Update `SH-195` baseline numbers from Direction I & J before S7-post scheduling. |

---

## 4. Disposition（2026-12-14，USER 批准）

| 组 | 项 | 处置 |
| --- | --- | --- |
| 随批清（OO 会话，dispatch **D-13**） | DG-03（6 个 S6 改名悬挂名同步 3 份台账）、DG-12（oo-type-spec.tsv:247 一行）、DG-15（deps 修剪）、DG-08（ModuleBoundary 堆分配绕棘轮 → String/Str，删自白注释） | 随 S6 批次清，不占窗 |
| 新卡 · tools 窗 | **SH-208**（DG-05 global-owners 正则加宽 + DG-06 dogfood_metrics 剥注释/字符串 + SH-194 口径改 Mode 3） | 01-22～01-24（与 SH-177/SH-194 同 `tools/` 窗） |
| 新卡 · S7 后队列 | **SH-207**（DG-02，P1：types.tsv 重分类 37 row 带方法 + 14 超限条目，LANG-73 Q3 对账门禁硬前置）＋ **SH-209**（DG-09/10/11/14 架构卫生 backlog） | 2027-07-06 起与 SH-199~206/SH-195 并列定序 |
| 回填（改卡不动排期） | SH-194 ← Mode 3 口径 + 防 gaming 说明；SH-195 ← DG-16 范围刷新；LANG-73 Q3 ← DG-02 硬前置；SH-155 ← DG-13（与 pass-3 F-11 税目互补，已并入记录） | — |
| 已覆盖（无动作） | DG-01（＝ D-12 已发）、DG-04（＝ SH-190 已定性，源层指引一致） | — |

## D-13 随批清执行记录（2026-12-14，OO 会话）

| 项 | 状态 | 落点 |
| --- | --- | --- |
| DG-03 悬挂名三台账 | done | `589743c42`（types.tsv/oo-accessors/lir module.toml 六行归新名，grep 归零） |
| DG-12 type-spec:247 target | done | `589743c42` 定 target=DiagCfg；`0c7d98a02` 兑现改名，naming target 双指标转 0 |
| DG-15 deps 修剪 | done | `14847ca8c`（cli 删 program、grammar 删 semantics；unit/b3/b2 layout 绿） |
| DG-08 ModuleBoundary 视图化 | done | 本提交（`ct_cstd_scan_file` 重写为可增长行缓冲+(ptr,len) 视图匹配，删 tok 堆缓冲与自白注释；SEC 全层绿） |

**抽验记录（评审前）**：DG-08/05/02 实锤；DG-06 机制可信未逐字复核；报告基线快照 `68c345c71` 与台账一致；台账对账纪律合规（§3 全部带 [NEW]/[BACKFILL] 标签）。
