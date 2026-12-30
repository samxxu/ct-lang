#!/bin/sh
#
# check-ast.sh - the AST compiler's behavioural gate (Phase 9.1-9.7, 10.x, 11.x, 12.1).
#
# Builds the bootstrap chain (L0 -> L1 -> L2) as the regression oracle, builds
# ct-ast from the frozen seed bootstrap/ct-ast (D-022, v1-PH-0 S2), and runs
# every fixture under test/ast/*/:
#
#   prog.ct -> ct-ast -> <name>.c (+ <name>.h only for a .h.ct input)
#           -> cc (warning-free) -> run -> compare stdout with prog.expected.out
#
# D34 defines equivalence as exit status + a warning-free build + identical
# program output; diagnostics and warnings are not compared. The negative
# fixture under test/ast/errors/ must exit non-zero.
#
# 9.5a adds a module section: `ct-ast build` on test/modules fixtures (imports,
# `pub` routing, namespace + `--ns-root`, `-I` roots), compared on behaviour
# too, plus the two negative module cases.
#
# 9.5b adds the metadata section: `--emit-map` (stdout and file), `#line` in
# build mode (default on) and `--line` / `--no-line` in both modes.
#
# 9.6 adds the self-hosting section: the AST compiler compiles its own source,
# the result builds warning-free, and the rebuilt compiler reproduces the same
# output byte for byte (a fixpoint).
#
# 9.7 adds the corpus-equivalence section: every `test/cases/*.ct` and
# `examples/*/*.ct` is compiled by ct-ast, built and run, then compared with its
# `expected.out` (D34: exit status + build + output, not the generated text).
# A case without `expected.out` is judged compile-only; a dialect demo is first
# expanded by its `ct-dialects/` plugin, since the compiler never sees the DSL.
#
# 10.3 adds the memory section: AutoDrop (`own`) fixtures and the conservative
# leak warnings in text and JSON (compile and build mode), all byte-diffed
# against L2's diagnostics.
#
# 10.4 adds the recovery section: multi_error fixtures (compile and build) plus
# the MAX_ERRORS cap, byte-diffed against L2 and artifact-free.
#
# 10.5 adds the cache section: cold/warm builds, dependency invalidation and a
# missing artefact, with the keys byte-compared against L2's.
#
# 11.1 adds the map construct section: a `map` binding's wrapper + vtable, the
# `maps` field of the map JSON, and the MAX_MAPS cap.
#
# 11.2 wires a mapped global instance into dispatch: `test/ast/14_map_dispatch`
# uses it as a trait instance, and boxing it names the instance-level vtable.
#
# 11.3 hardens `map`: every trait method must be bound exactly once (an unbound
# slot is a null pointer, a duplicate binding redefines the wrapper), and a CALL
# argument may now be a bare visible name or a member path rooted at the
# instance (test/ast/15_map_args).
#
# 12.1 adds the bindings section: `test/bindings/mock-hal/` is a declarative binding
# to a fake HAL (pass-through include + mirrored trait / struct + a declared
# global instance + `map`), built end to end and compared with expected output.
# It also pins the fix that emits map wrappers in build mode.
#
# batch 3 adds the function-pointer forms: the typedef / array fixtures under
# test/ast/27_fnptr_forms, plus the two named diagnostics (a nested declarator
# and an array parameter).
#
# batch 7 adds `goto` and labels: test/ast/32_goto plus the four function-scoped
# diagnostics (an undefined target, a duplicate label, a declaration behind a
# label, and a label that guards nothing).
#
# batch 8 adds bit-fields: test/ast/33_bitfield plus four width/type diagnostics.
#
# batch 9 adds anonymous struct / union members: test/ast/34_anon_member plus
# the three promotion diagnostics.
#
# batch 10 adds `static` locals: test/ast/35_static_local plus the `own` and
# missing-declaration diagnostics.
#
# batch 11 adds compound literals: test/ast/36_compound_literal plus the
# pointer-type diagnostic.
#
# batch 12 adds the empty statement and `for`-init statics: test/ast/37_empty_stmt
# only (the batch adds no diagnostic).
# SH-118 adds the full-corpus B false-positive account (E-V1-5): every `.ct`
# under examples / test / lib is checked by `ct check --types`, with an
# explicit skip table for negatives and demos.
#
# batch 13 adds variadic functions: test/ast/38_variadic plus the two rejected
# shapes (no named parameter, a variadic impl method).
#
# batch 14 aligns the built-in type words with L2 and accepts `inline`:
# test/ast/39_builtin_types plus the `inline` diagnostic.
#
# batch 15 adds floating-point literals: test/ast/40_float_literal plus the
# case-label diagnostic that now also covers floats.
#
# batch 16 adds `case` ranges: test/ast/41_case_range plus the constant check
# that now covers both ends of a range.
#
# batch 17 adds `_Static_assert`: test/ast/42_static_assert plus the condition
# and message diagnostics.
#
# batch 18 allows several declarators in one field declaration:
# test/ast/43_multi_field (the batch adds no diagnostic).
#
# batch 19 accepts expressions as array lengths: test/ast/44_array_length (no new
# diagnostic either).
#
# batch 20 adds prefix `++` / `--`: test/ast/45_pre_incr (no new diagnostic).
#
# batch 21 lifts the 160-byte cap on a captured initialiser list:
# test/ast/46_long_init (no new diagnostic; an over-long list still reports
# `initializer is too long` rather than truncating).
#
# batch 22 lets a function-pointer declarator carry a variadic tail:
# test/ast/47_vararg_fnptr plus the two rejected shapes (`(...)` with nothing in
# front, and `(void, ...)`).
#
# batch 23 accepts a comma list where a full expression is expected (an
# expression statement and a `for` init / step): test/ast/48_comma (no new
# diagnostic).
#
# batch 24 also accepts a parenthesised comma list in a value position:
# test/ast/49_comma_value (no new diagnostic).
#
# batch 25 accepts a type name that only a header declares (`time_t`): in a
# declaration position an unknown name followed by its declarator is taken as
# the type: test/ast/50_header_type (no new diagnostic).
#
# batch 26 extends that to casts and `sizeof` (`(time_t)raw`, `sizeof(time_t)`),
# where the name must also close the parenthesis: test/ast/51_cast_header_type
# (no new diagnostic).
#
# batch 27 keeps the batch probes as a gate: ct-ast compiles `selfhost/l0/ctc.c`
# itself, the generated C is built, and the resulting compiler runs an example.
#
# batch 28 accepts an assignment used as a value (`(c = f())`, and in a
# condition): test/ast/52_assign_value plus the rejected `own` target.
#
# batch 29 adds the C11 forms `_Alignas` / `_Alignof` / `_Generic`:
# test/ast/53_c11_align_generic plus the three shape diagnostics.
#
# batch 30 lands the `.h.ct` rule: only a `.h.ct` unit writes a `.h` (build and
# compile mode), and only it can be imported; test/modules/* was renamed
# accordingly, and the split case pins the artefact set.
#
# batch 31 accepts GNU `__attribute__((…))` as a trailing pass-through:
# test/ast/54_attribute plus the two shape diagnostics.
#
# batch 32 closes the C compatibility list: integer suffixes (`U` / `L` / `UL` /
# `LL` / `ULL`, normalized), the `static_assert` alias, `_Noreturn` kept from the
# first declaration and GNU `__restrict`: test/ast/55_c_compat plus the two
# malformed-suffix diagnostics.
#
# batch 33 accepts the header-order spellings: `_Atomic(type)`, `_Alignas(…)`
# before the storage class, and GNU attributes before the declarator (globals,
# functions, locals): test/ast/56_header_compat plus four shape diagnostics.
#
# batch 34 fixes L2's incremental build: a recompiled unit now pulls in the
# whole dependency closure, because the shared symbol table must hold every
# imported unit's exports (a clean dependency can sit after the first dirty
# unit). The cache section pins the shape with a three-unit project.
#
# batch 35 adds no language feature: six design patterns are written with the
# existing traits / interface values / composition and run as fixtures under
# test/patterns/**, so an OO gap surfaces as a failing pattern, not a new
# feature.
#
# batch 36 lets a trait method carry a default body: an impl writes only the
# abstract methods, and a trait whose methods are all default needs no `impl`
# at all (`use` is the adoption). test/ast/57_trait_default covers the mixed
# shape (with one override) and 58_trait_all_default the `use`-only shape; the
# cycle, the missing abstract method and the per-struct expansion failure are
# pinned negatives.
#
# batch 38 adds `.m.ct` mapping units: a mapping-only unit publishes no artefact, and
# every bound call is expanded at the consumer's call site into a plain C call
# (no wrapper, no `_iface` / `_vtbl`, no vtable). test/modules/map_unit covers a
# namespace host and a type host, map_unit_type the array decay / pointer
# argument / compound literal / unused-receiver forms, and map_unit_cross a
# mapping shared by a `.h.ct` and a `.ct` consumer. The whitelist of a `.m.ct`
# unit, the static-trait restrictions and the recipe rules are pinned negatives.
#
# batch 39 adds the sibling C shim of a `.m.ct`: `<base>.shim.h` is included by
# the consumer's generated C and its directory joins the printed `cc` line as an
# include root, while an existing `<base>.shim.c` joins that line as a source.
# test/modules/map_unit_shim pins the wiring, the cold/warm cache and the
# touching of the shim header; test/bindings/posix-socket is the real-library demo
# (a header-only shim over socketpair / write / read / errno). A shim source
# without its header is rejected by name, a shim header that is not a regular
# file is rejected too, a shim header under any other base name is never
# included (pinned negative), a static map's JSON carries the shim files, and
# two mapping units that share a base name are an error rather than a silent pick.
#
# batch 40 adds raw pass-through (17.3): `#ct-raw` at column 1 opens a block
# whose lines are copied verbatim into the generated C (never tokenised), and
# `#ct-endraw` closes it; the emitted text is re-anchored with a `#line` on the
# line after the block. test/ast/65_raw pins the verbatim copy and the anchor,
# and four negatives pin the column-1 rule, the unclosed block, the stray
# `#ct-endraw` and trailing text. The cap is the formal TEXT_LIMIT (65536
# bytes; it was 32768 before S1a-0 C2a), and the compiler's own sources must
# stay free of raw blocks.
#
# batch 41 adds two things a static map can do that a real trait cannot: a
# method may end in `...` (the recipe forwards the actuals the named parameters
# left over, so `printf` and a reordering `snprintf` fit), and a namespace-host
# method may be called without its trait segment (`std::io::puts(...)` resolves
# to the one recipe bound on that host). test/modules/map_unit_varargs covers
# 0/1/3/6 forwarded actuals, the snprintf reorder and the bare call; the tail
# rules (last position, marker/signature agreement) and the ambiguous bare name
# are pinned negatives. A call with more actuals than a fixed recipe names is
# now an arity diagnostic instead of a silent drop.
#
# v1-PH-2 S3 adds the functor signature sugar `(A, B) => R` (D-029): the forms
# fixtures (`p3_functor_forms`, `p3_functor_header`) run in the ordinary loops,
# and `p3_functor.sh` pins the malformed shapes, the arity / return diagnostics,
# the sugar-vs-pointer byte identity and the LIR path.
#
# The unit-name lint keeps `selfhost/ct-ast/**` on the layout rule: a unit file
# is named after its main type, so every `.h.ct` declares a type or trait whose
# name matches its own basename (`main.ct` is the entry, not a unit).
#
# Usage:  bash selfhost/check-ast.sh
#         CC=gcc bash selfhost/check-ast.sh
#
# Exit code 0 means every assertion passed.

set -u

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root" || exit 1

# SH-181: a temp root inside the repo turns the probes' generated .ct files into
# strict corpus files (test/c-boundary-wrap.sh allows a temp copy only when it
# is outside the repo), so their historical C helpers are rejected as six false
# reds. Refuse the environment instead of blaming the compiler.
sh selfhost/tmp-outside.sh "$root" TMPDIR "${TMPDIR:-}" || exit 2
sh selfhost/tmp-outside.sh "$root" CT_SHORT_TMP "${CT_SHORT_TMP:-}" || exit 2

# v1-PH-2 S9 M4: the repo corpus is strict; only the registered C-interop rows
# (test/c-boundary-allow.tsv) get allow. The probe fixtures this gate copies
# into a temp dir are pre-PH-65 and keep their historical allow via
# CT_HARNESS_TEMP_ALLOW; the p65/p66 probes set CT_STRICT_BOUNDARY=1 to opt out.
export CT_HARNESS_TEMP_ALLOW=1

CC="${CC:-cc}"
work=$(mktemp -d "${CT_SHORT_TMP:-/tmp}/ctast.XXXXXX") || exit 1

rm -rf "$work"
mkdir -p "$work" || exit 1

pass=0
fail=0
skipped=0
ok()  { pass=$((pass + 1)); printf '  ok    %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf '  FAIL  %s: %s\n' "$1" "$2"; }
# A probe that cannot run on this host (no sanitizer runtime, no BSD libc) exits
# 77; it is reported, counted, and never silently green.
skip() { skipped=$((skipped + 1)); printf '  skip  %s: %s\n' "$1" "$2"; }

# SH-181: pin the temp-root refusal. The same helper ran before the build; this
# is the negative half (in-repo refused, outside/unset accepted).
if sh test/ast/sh181_tmp_outside.sh >"$work/sh181.out" 2>&1; then
    ok "$(cat "$work/sh181.out")"
else
    bad "sh181 temp guard" "$(tail -3 "$work/sh181.out" | tr '\n' ' ')"
fi

# PH-88 S88b (D-017 A1 / D88): the self-hosting fixpoint is parameterised by
# its round count. A daily run uses 2 rounds; a tag candidate uses 3. The
# count is the only parameter: round 1 emits the tree, every later round
# re-emits it with the compiler built from the previous round, and each round
# is compared with round 1 by the same `diff -r` -- one loop, one comparison,
# zero code fork. Returns non-zero on the first divergence; the reason goes to
# stderr.
FIXPOINT_ROUNDS="${CT_FIXPOINT_ROUNDS:-2}"
case "$FIXPOINT_ROUNDS" in
    2|3) ;;
    *) echo "check-ast: CT_FIXPOINT_ROUNDS must be 2 or 3 (got '$FIXPOINT_ROUNDS')" >&2; exit 2 ;;
esac

fixpoint_stage() {
    ct_in="$1"
    rounds="$2"
    r=1
    prev="$ct_in"
    while [ "$r" -le "$rounds" ]; do
        out="$work/self$r"
        rm -rf "$out"
        mkdir -p "$out" || return 1
        if ! "$prev" build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o "$out" \
                >"$work/self$r.out" 2>"$work/self$r.err"; then
            echo "round $r: the compiler could not emit its own tree" >&2
            return 1
        fi
        if [ "$r" -gt 1 ] \
           && ! diff -r -q -x .ctcache "$work/self1" "$out" >/dev/null 2>&1; then
            echo "round $r: the emitted tree differs from round 1" >&2
            return 1
        fi
        if [ "$r" -lt "$rounds" ]; then
            if ! "$CC" -Wall -Wextra -std=c99 -D_DEFAULT_SOURCE "$out"/*.c \
                    -o "$work/ct-ast-round$((r + 1))" 2>"$work/self$r.cc"; then
                echo "round $r: the emitted C did not build" >&2
                return 1
            fi
            prev="$work/ct-ast-round$((r + 1))"
        fi
        r=$((r + 1))
    done
    return 0
}

# Probe entry point (p88_fixpoint): run only the 9.6 stage against an existing
# compiler. It is the same function the ordinary gate calls; the probe does not
# re-implement the comparison.
if [ "${1:-}" = "--fixpoint-only" ]; then
    ct_only="${2:-}"
    if [ ! -x "$ct_only" ]; then
        echo "check-ast: --fixpoint-only needs an executable ct-ast" >&2
        exit 2
    fi
    if fixpoint_stage "$ct_only" "$FIXPOINT_ROUNDS" 2>"$work/fixpoint.err"; then
        echo "fixpoint: $FIXPOINT_ROUNDS rounds byte-identical"
        exit 0
    fi
    echo "fixpoint: FAILED" >&2
    cat "$work/fixpoint.err" >&2
    exit 1
fi
echo "cc: $CC"
echo
echo "== unit names (one main type per unit: selfhost/ct-ast + lib/core) =="
# SH-120: the lint now covers the built-in layer too, including
# `lib/core/utf16/`. A unit may carry auxiliary records (`ct_str_hdr` etc.) but
# only one main type; the negative fixture lives in test/ast/sh120_split.sh.
if sh selfhost/unit-name-lint.sh selfhost/ct-ast lib/core lib/core/utf16 \
        >"$work/unitnames.out" 2>"$work/unitnames.err"; then
    ok "$(cat "$work/unitnames.out")"
else
    bad "unit names" "$(cat "$work/unitnames.out" "$work/unitnames.err" | head -5)"
fi

# SH-94: `symbols/Limits.type.ct` is the one place a MAX_* cap value is
# chosen; every other unit's define is a mirror and must agree. The negative
# (a drifted mirror, a rogue cap, and the repair) is the tool's own selftest.
if python3 tools/limits_sync.py --check >"$work/limits.out" 2>"$work/limits.err" \
   && python3 tools/limits_sync.py --selftest >"$work/limits.st" 2>&1; then
    ok "cap authority ($(tail -1 "$work/limits.out"))"
else
    bad "cap authority" "$(cat "$work/limits.out" "$work/limits.err" "$work/limits.st" | head -5)"
fi

# TEST-19: C leaves argument evaluation order unspecified, so a fixture that
# prints `m.remove(k)` and `m.len()` in one call reads differently on GCC/x86-64
# (right to left) and clang/arm64 -- that was the ubuntu-gcc failure at v0.63.0.
# The scanner's self-test is the negative example: it must flag the old line.
if python3 test/ast/check_eval_order.py --self-test >"$work/evalorder.st" 2>&1 \
   && python3 test/ast/check_eval_order.py >"$work/evalorder.out" 2>"$work/evalorder.err"; then
    ok "eval-order lint ($(tail -1 "$work/evalorder.out"))"
else
    bad "eval-order lint" "$(cat "$work/evalorder.st" "$work/evalorder.err" | head -3)"
fi

echo
echo "== v1-PH-5 S2: the examples use the :: static-call form =="
# The phase hard-cuts `Type.name(...)`; the scan strips comments and string
# literals, and `tools/migration_scan.py` keeps the frozen documents out of
# the docs scope by path.  S2a starts with examples; S2b/S2c widen the scope
# as their sources migrate.
if python3 tools/migration_scan.py --dot --scope examples; then
    ok "examples use Type::name"
else
    bad "examples still use Type.name" \
        "$(python3 tools/migration_scan.py --dot --scope examples | head -3 | tr '\n' ' ')"
fi

echo
echo "== v1-PH-5 S2: the test corpus uses the :: static-call form =="
# S2b widens the S2a scan to `test/**/*.ct`; S4's three dot-form negatives are
# excluded by name in the tool, since they must keep the old spelling.
if python3 tools/migration_scan.py --dot --scope test; then
    ok "test corpus uses Type::name"
else
    bad "test corpus still uses Type.name" \
        "$(python3 tools/migration_scan.py --dot --scope test | head -3 | tr '\n' ' ')"
fi

echo
echo "== v1-PH-5 S2: the current-facing docs use the :: static-call form =="
# S2c closes the S2a/S2b scopes with `docs/*.md` + `lib/core/README(.en).md`
# + `examples/*/README*.md`.  Frozen cards, proposals and history stay out by
# path; §4.51 is S5a's normative rewrite and is skipped by the tool.
if python3 tools/migration_scan.py --dot --scope docs; then
    ok "docs use Type::name"
else
    bad "docs still use Type.name" \
        "$(python3 tools/migration_scan.py --dot --scope docs | head -3 | tr '\n' ' ')"
fi

echo
echo "== v1-PH-5 S3: selfhost calls the Arena methods, not the free functions =="
# S3c's migration surface: `ast::arena_node(...)` plus the four non-node free
# calls, with `ast/Arena.type.ct` excluded (it owns the definitions).  Comments
# and string literals are stripped, so a stale mention is not a finding.
if python3 tools/migration_scan.py --arena --scope selfhost; then
    ok "selfhost uses Arena::get / a->make_node / a->nnode / a->truncate / a->node"
else
    bad "selfhost still calls arena_*" \
        "$(python3 tools/migration_scan.py --arena --scope selfhost | head -3 | tr '\n' ' ')"
fi

echo
echo "== v1-PH-5 S3d: the fixtures use the Arena methods too =="
# The S3c scope is selfhost only; the ref1/two-instance fixtures that name the
# leaf are the S3d surface, so the same scan widens to examples/test/lib.
if python3 tools/migration_scan.py --arena --scope all; then
    ok "examples/test/lib use Arena::get / a->node"
else
    bad "fixtures still call arena_*" \
        "$(python3 tools/migration_scan.py --arena --scope all | head -3 | tr '\n' ' ')"
fi

echo
echo "== the AST compiler's own sources carry no raw blocks (17.3) =="
# ct-ast is built by L2, which does not know `#ct-raw`; a marker line here
# would break the bootstrap chain, so the marker is banned from this tree.
if grep -rq '^#ct-raw' selfhost/ct-ast; then
    bad "self-host guard" "selfhost/ct-ast must not use #ct-raw"
else
    ok "no #ct-raw in selfhost/ct-ast"
fi

echo
echo "== the compiler's own sources use no closure literals (21.7) =="
# Phase 21 S7 / M21-E2: until `v0.21.0` ships, `selfhost/**` source may *mention*
# the arrow token in comments or string literals (the lexer and parser have to),
# but it must not *use* it as a closure literal: L2 does not know the syntax and
# the bootstrap chain would stop building. Comments and string / character
# literals are stripped before counting, so a real use is the only thing that
# trips this. The test fixtures under `selfhost/check-semantics.sh` are inputs,
# not compiler source, and are not scanned here.
if [ -n "$(git tag -l v0.21.0 2>/dev/null)" ]; then
    ok "closure syntax in selfhost/** (allowed: v0.21.0 is tagged)"
elif ! cl_bad="$(python3 - selfhost <<'PY'
import os, sys

def strip(src):
    out = []
    i, n = 0, len(src)
    while i < n:
        c = src[i]
        if c == "/" and i + 1 < n and src[i + 1] == "*":
            j = src.find("*/", i + 2)
            i = n if j < 0 else j + 2
            out.append(" ")
        elif c == "/" and i + 1 < n and src[i + 1] == "/":
            j = src.find("\n", i + 2)
            i = n if j < 0 else j
            out.append(" ")
        elif c in "\"'":
            q = c
            i += 1
            while i < n:
                if src[i] == "\\":
                    i += 2
                    continue
                if src[i] == q:
                    i += 1
                    break
                i += 1
            out.append(" ")
        else:
            out.append(c)
            i += 1
    return "".join(out)

hits = []
for base, dirs, names in os.walk(sys.argv[1]):
    dirs.sort()
    for name in sorted(names):
        if not name.endswith((".ct", ".c", ".h")):
            continue
        path = os.path.join(base, name)
        with open(path, encoding="utf-8", errors="replace") as fh:
            if "=>" in strip(fh.read()):
                hits.append(path)
print(" ".join(hits))
PY
)"; then
    bad "self-host guard" "python3 could not scan selfhost/**"
elif [ -z "$cl_bad" ]; then
    ok "no closure literal in selfhost/** (the bootstrap uses pre-v0.21.0 syntax)"
else
    bad "self-host guard" "closure literal in: $cl_bad"
fi

echo
echo "== the compiler's own sources use no range initialisers (24.6) =="
# Phase 24: `int a[] = 0..n($ …)` is ct-ast syntax; L2, the driver that builds
# ct-ast, does not know it, so a range initialiser here would stop the bootstrap
# chain. Comments and string / character literals are stripped first, so the
# `"$"` the lexer compares against never counts. A bound is a literal, so the
# shape is anchored on `= <literal>..<literal>(` and `loop(0..n)` cannot match.
if [ -n "$(git tag -l v0.24.0 2>/dev/null)" ]; then
    ok "range initialisers in selfhost/** (allowed: v0.24.0 is tagged)"
elif ! ri_bad="$(python3 - selfhost <<'PY'
import os, re, sys

def strip(src):
    out = []
    i, n = 0, len(src)
    while i < n:
        c = src[i]
        if c == "/" and i + 1 < n and src[i + 1] == "*":
            j = src.find("*/", i + 2)
            i = n if j < 0 else j + 2
            out.append(" ")
        elif c == "/" and i + 1 < n and src[i + 1] == "/":
            j = src.find("\n", i + 2)
            i = n if j < 0 else j
            out.append(" ")
        elif c in "\"'":
            q = c
            i += 1
            while i < n:
                if src[i] == "\\":
                    i += 2
                    continue
                if src[i] == q:
                    i += 1
                    break
                i += 1
            out.append(" ")
        else:
            out.append(c)
            i += 1
    return "".join(out)

BOUND = r"-?\s*(?:0[xX][0-9a-fA-F]+|\d+)[uUlL]*"
PAT = re.compile(r"=" + BOUND + r"\s*\.\.\s*" + BOUND + r"\s*\(")

hits = []
for base, dirs, names in os.walk(sys.argv[1]):
    dirs.sort()
    for name in sorted(names):
        if not name.endswith((".ct", ".c", ".h")):
            continue
        path = os.path.join(base, name)
        with open(path, encoding="utf-8", errors="replace") as fh:
            if PAT.search(strip(fh.read())):
                hits.append(path)
print(" ".join(hits))
PY
)"; then
    bad "self-host guard" "python3 could not scan selfhost/**"
elif [ -z "$ri_bad" ]; then
    ok "no range initialiser in selfhost/** (the bootstrap predates Phase 24)"
else
    bad "self-host guard" "range initialiser in: $ri_bad"
fi

echo
echo "== build the AST compiler from the frozen seed =="
# ct-ast itself comes from the frozen seed (D-022 / v1-PH-0 S2): the same
# bootstrap/ct-ast/*.c that install.sh ships. The L0 -> L1 -> L2 chain above is
# built only as the regression oracle for gates 2/3/4/5 and for the
# differential checks below; it no longer compiles ct-ast.
seeddir="$root/bootstrap/ct-ast"
if [ ! -d "$seeddir" ]; then
    echo "  the frozen seed is missing: bootstrap/ct-ast (run selfhost/gen-seed.sh)"; exit 1
fi
# SH-157: validate the seed and compile the explicit verified list, never the
# `*.c` glob (a glob follows a symbolic link and hides dot files).
. "$root/selfhost/seed-files.sh" || {
    echo "  cannot load selfhost/seed-files.sh"; exit 1; }
if ! sh157_seed_list=$(seed_verify "$root" "bootstrap/ct-ast" "$root/bootstrap/MANIFEST.sha256" 2>"$work/seed.err"); then
    echo "  the seed is not trustworthy; refusing to build ct-ast:"
    sed 's/^/    /' "$work/seed.err"; exit 1
fi
sh157_seed_c=
while IFS= read -r sh157_n; do
    [ -n "$sh157_n" ] || continue
    case $sh157_n in
        *.c) sh157_seed_c="$sh157_seed_c $seeddir/$sh157_n" ;;
    esac
done <<SH157_SEED_EOF
$sh157_seed_list
SH157_SEED_EOF
# shellcheck disable=SC2086
if ! "$CC" -Wall -Wextra -std=c99 -D_DEFAULT_SOURCE -I "$seeddir" $sh157_seed_c -o "$work/ct-ast" 2>"$work/astb.log"; then
    echo "  the AST compiler did not build from the seed:"; sed 's/^/    /' "$work/astb.log"; exit 1
fi
ok "ct-ast builds from the frozen seed (L0/L1/L2 retired)"
# v1-PH-2 S9 M4: the default is strict. This wrapper adds --c-boundary=allow
# only for the C-interop rows in test/c-boundary-allow.tsv; the p65 probes
# still see strict because their temp fixtures are not registered.
sh "$root/test/make-ct-ast-wrapper.sh" "$work/ct-ast" "$root" || {
    echo "  could not install the C-boundary allow wrapper"; exit 1
}
# The white-box probes (p86 token/C API, TEST-25 unit slices) need the compiler's
# emitted C tree. That tree is exactly the frozen seed: gate 13 proves the seed
# rebuilds itself byte for byte, and the seed is what the compiler under test was
# compiled from. Copy it instead of asking L2 -- L2 no longer parses ADT/`match`
# (v1-PH-0 S2b). L2 above stays the regression oracle; it is just not this tree's
# emitter any more.
if ! sh "$root/selfhost/seed-ct.sh" astsrc "$work/astsrc" >"$work/ast.out" 2>&1; then
    echo "  could not materialise the seed tree (white-box probes):"; sed 's/^/    /' "$work/ast.out"; exit 1
fi

# TEST-28 FR-03: the `test/errors` corpus (61 pairs from the retired L0 suite)
# lost its driver with SH-119 S3. `test/errors/run.sh` drives the pairs that
# still pin a current rejection and reports the explicitly retired ones.
echo
echo "== negative corpus (test/errors) =="
if sh test/errors/run.sh "$work/ct-ast" >"$work/errors.out" 2>&1; then
    ok "negative corpus: $(grep 'active,' "$work/errors.out" | tail -1)"
else
    bad "test/errors" "$(grep -m3 'FAIL test/errors' "$work/errors.out" | tr '\n' ' ')"
fi
# G5: the driver must be able to fail; the selftest feeds it an accepted
# program and an absent pin.
if sh test/errors/selftest.sh "$work/ct-ast" >"$work/errors-self.out" 2>&1; then
    ok "negative corpus driver selftest (accepted/wrong-pin negatives red)"
else
    bad "test/errors selftest" "$(grep -m3 'FAIL test/errors' "$work/errors-self.out" | tr '\n' ' ')"
fi

# Phase 26 (SH-62 / SH-64): the systemic defence. A type parameter must be gone
# from an emitted instance -- an instance substitutes it -- so a residual `T`
# there is by definition an undeclared identifier that only `cc` would report.
# The scan is limited to the instance bodies (`<name>__ctN`), because a fixture
# may legitimately declare its own value named `T` outside a template; scanning
# the whole file would call that a leak (false positive). The only legal
# survivor inside an instance is a tag (`struct T` / `union T` / `enum T`).
# A build may pull generic declarations from imported `.h.ct` bodies, so every
# `.ct` file under the fixture contributes names -- not just the entry file.
# The scan also runs over every product of a build-mode fixture
# and every `.h` product is checked for instance bodies. `test/modules/p34_pub_*`
# products are scanned in the module section (P34 S3a); the remaining blind spots
# (`test/ast/errors/`, the corpus) are argued in docs/history/design/phase26.md §2.7.
fixture_sources() {
    find "$1" -name '*.ct' -type f | sort
}

# Usage: tparam_residue <product.c> <source.ct>...
tparam_residue() {
    product="$1"
    shift
    bodies=$(awk '/__ct[0-9]+\(.*\{/ { inb = 1 }
                  inb { print }
                  inb && /^\}/ { inb = 0 }' "$product")
    for tp in $(sed -n 's/^[A-Za-z_][A-Za-z0-9_ \t*]*<\([A-Za-z_][A-Za-z0-9_]*\)>[[:space:]]*(.*/\1/p' "$@" | sort -u); do
        total=$(printf '%s\n' "$bodies" | grep -oE "\b$tp\b" | wc -l | tr -d ' ')
        tags=$(printf '%s\n' "$bodies" | grep -oE "\b(struct|union|enum)[[:space:]]+$tp\b" | wc -l | tr -d ' ')
        if [ "$total" -gt "$tags" ]; then
            printf '%s(%s) ' "$tp" "$((total - tags))"
        fi
    done
}

# TEST-18: generic instances are `static` and belong to a `.c`
# product. An `<name>__ctN(...) {` inside a header can only be an emitter bug;
# a prototype (`...;`) is not an instance body and must not trip the check.
hdr_instances() {
    awk '/__ct[0-9]+\(/ { inb = 1 }
         inb && /\{/ { print; exit }
         inb && /;/ { inb = 0 }' "$1" 2>/dev/null
}

# TEST-18: a scanner that never fires is indistinguishable from a
# clean product, so feed it one dirty and one clean synthetic instance body.
# The generic lives in an imported unit, not in the entry file, so an
# entry-only scan stays silent: the pair is the red proof for `fixture_sources`.
selftest="$work/tparam-selftest"
rm -rf "$selftest"
mkdir -p "$selftest"
cat >"$selftest/src.ct" <<'CT'
int main(void)
{
    return 0;
}
CT
cat >"$selftest/lib.h.ct" <<'CT'
T twice<T>(T x)
{
    return x + x;
}
CT
cat >"$selftest/dirty.c" <<'C'
static int twice__ct1(int x) {
    T y = x;
    return y;
}
C
cat >"$selftest/clean.c" <<'C'
static int twice__ct1(int x) {
    return x + x;
}
C

echo
echo "== tparam_residue self-test (TEST-18) =="
if [ -n "$(tparam_residue "$selftest/dirty.c" "$selftest/src.ct" "$selftest/lib.h.ct")" ]; then
    ok "the scanner reports a leaked type parameter declared in another unit"
else
    bad "tparam_residue self-test" "the scanner stayed silent on a leaked type parameter"
fi
if [ -z "$(tparam_residue "$selftest/clean.c" "$selftest/src.ct" "$selftest/lib.h.ct")" ]; then
    ok "the scanner stays silent on a clean instance body"
else
    bad "tparam_residue self-test" "the scanner reported a clean instance body"
fi

echo
echo "== behavioural cases (compile -> cc -> run -> compare) =="
for d in test/ast/*/; do
    [ -d "$d" ] || continue
    d="${d%/}"
    name="$(basename "$d")"
    # Phase 37: this fixture deliberately dispatches a null iface; the
    # dedicated p37 runtime probe runs it with --runtime-checks.
    case "$name" in 219_runtime_guard|p41_cancel_flag|p41_refcount|sh153_str_live_race) continue;; esac
    src="$d/prog.ct"
    [ -f "$src" ] || continue
    out="$work/$name.c"
    exe="$work/$name.bin"

    # A fixture with more than one unit cannot use compile mode (`import` is a
    # build-mode feature), so a mapping unit or a header unit sends it through
    # `build`. A shim is found by base name, so every directory holding one is
    # an include root.
    if [ -n "$(find "$d" \( -name '*.m.ct' -o -name '*.h.ct' -o -name '*.type.ct' -o -name '*.trait.ct' \) -print -quit)" ]; then
        md="$work/$name.mod"
        incs=""
        rm -rf "$md"
        mkdir -p "$md"
        for h in $(find "$d" -name '*.shim.h'); do incs="$incs -I $(dirname "$h")"; done
        if ! "$work/ct-ast" build --emit-c "$src" -o "$md" >"$work/$name.out" 2>"$work/$name.err"; then
            bad "$name" "ct-ast build failed: $(cat "$work/$name.err")"
            continue
        fi
        if [ -f "$md/prog.h" ]; then
            bad "$name" "a plain .ct unit must not emit a header"
            continue
        fi
        tp_bad=""
        for pc in "$md"/*.c; do
            [ -f "$pc" ] || continue
            tp="$(tparam_residue "$pc" $(fixture_sources "$d"))"
            [ -n "$tp" ] && tp_bad="$tp_bad $(basename "$pc"):$tp"
        done
        if [ -n "$tp_bad" ]; then
            bad "$name" "a build product still names a declared type parameter:$tp_bad"
            continue
        fi
        hdr_bad=""
        for ph in "$md"/*.h; do
            [ -f "$ph" ] || continue
            hd="$(hdr_instances "$ph")"
            [ -n "$hd" ] && hdr_bad="$hdr_bad $(basename "$ph"):$hd"
        done
        if [ -n "$hdr_bad" ]; then
            bad "$name" "a header product carries an instance body:$hdr_bad"
            continue
        fi
        if ! "$CC" -Wall -Wextra -std=c99 $incs -I "$md" "$md"/*.c \
                $(find "$d" -name '*.shim.c') -o "$exe" 2>"$work/$name.cc"; then
            bad "$name" "generated C did not build warning-free: $(cat "$work/$name.cc")"
            continue
        fi
        if ! "$exe" >"$work/$name.stdout" 2>&1; then
            bad "$name" "the program exited non-zero"
            continue
        fi
        if ! cmp -s "$work/$name.stdout" "$d/prog.expected.out"; then
            bad "$name" "program output differs: $(cat "$work/$name.stdout")"
            continue
        fi
        ok "$name (build mode: every product scanned for leaked type parameters)"
        continue
    fi

    if ! "$work/ct-ast" "$src" -o "$out" >"$work/$name.out" 2>"$work/$name.err"; then
        bad "$name" "ct-ast failed: $(cat "$work/$name.err")"
        continue
    fi
    tp_bad="$(tparam_residue "$out" $(fixture_sources "$d"))"
    if [ -n "$tp_bad" ]; then
        bad "$name" "the generated C still names a declared type parameter: $tp_bad"
        continue
    fi
    if [ -f "$work/$name.h" ]; then
        bad "$name" "a plain .ct unit must not emit a header"
        continue
    fi
    if ! grep -q "Generated by ct v" "$out"; then
        bad "$name" "the banner is missing"
        continue
    fi
    if ! "$CC" -Wall -Wextra -std=c99 "$out" -o "$exe" 2>"$work/$name.cc"; then
        bad "$name" "generated C did not build warning-free: $(cat "$work/$name.cc")"
        continue
    fi
    if ! "$exe" >"$work/$name.stdout" 2>&1; then
        bad "$name" "the program exited non-zero"
        continue
    fi
    if ! cmp -s "$work/$name.stdout" "$d/prog.expected.out"; then
        bad "$name" "program output differs: $(cat "$work/$name.stdout")"
        continue
    fi
    ok "$name"
done

# P0 (REQ-HW-001/002): the vptr of an array element must come from the C
# initialiser, not from a constructor. The fixture loop above already proves the
# product builds and runs; these two probes pin the *shape* it must have.
p0src=test/ast/287_trait_array_vptr_init/prog.ct
if ! "$work/ct-ast" "$p0src" -o "$work/p0arr.c" >"$work/p0arr.out" 2>"$work/p0arr.err"; then
    bad "p0_trait_array_init" "ct-ast failed: $(cat "$work/p0arr.err")"
else
    if grep -q '__attribute__((constructor))' "$work/p0arr.c"; then
        bad "p0_trait_array_init" "an initialised array still emits a constructor"
    else
        ok "p0_trait_array_init (initialised arrays carry no constructor)"
    fi
    # five trait-carrying objects: ps[0], ps[1], lone, cs[0], deduced[0]
    n_vptr=$(grep -o '\.__greeter_vptr = &ct_Person_Greeter_vtable' "$work/p0arr.c" | wc -l | tr -d ' ')
    if [ "$n_vptr" = "5" ]; then
        ok "p0_trait_array_static_vptr (5 initialiser designators, one per object)"
    else
        bad "p0_trait_array_static_vptr" "expected 5 vptr designators, found $n_vptr"
    fi
fi
# The negative half: a shape the fix must reject rather than emit bad C.
if "$work/ct-ast" test/ast/errors/trait_array_multidim.ct -o "$work/p0md.c" \
        >"$work/p0md.out" 2>"$work/p0md.err"; then
    bad "p0_trait_array_multidim" "expected a non-zero exit"
elif grep -qF "trait_array_multidim.ct:18:1: error: a multi-dimensional array cannot hold trait-carrying values" "$work/p0md.err"; then
    ok "p0_trait_array_multidim (rejected in ct, with a position)"
else
    bad "p0_trait_array_multidim" "$(head -2 "$work/p0md.err")"
fi

# PH-64 T1: the vtable and every vptr pointing at it are `const` (so a bare-metal
# link can place them in .rodata); `sizeof` must not move.
if bash test/ast/p64_const_vtable.sh "$work/ct-ast" >"$work/p64cv.out" 2>"$work/p64cv.err"; then
    ok "ct_p64_const_vtable"
else
    bad "ct_p64_const_vtable" "$(cat "$work/p64cv.out" "$work/p64cv.err")"
fi

# PH-64 T5: `--freestanding` emits no constructor, so a file-scope trait array
# without an initialiser must be rejected in `ct` with a position.
if bash test/ast/p64_no_init_array.sh "$work/ct-ast" >"$work/p64nia.out" 2>"$work/p64nia.err"; then
    ok "p64_no_init_array"
else
    bad "p64_no_init_array" "$(cat "$work/p64nia.out" "$work/p64nia.err")"
fi

# PH-64 T2: the built-in layer is emitted on demand -- a bare program gets no
# container unit, `Option<int>` pulls `Option` and nothing else.
if bash test/ast/p64_on_demand.sh "$work/ct-ast" >"$work/p64od.out" 2>"$work/p64od.err"; then
    ok "p64_on_demand"
else
    bad "p64_on_demand" "$(cat "$work/p64od.out" "$work/p64od.err")"
fi

# PH-64 T4: the --freestanding symbol surface -- every unit compiles under
# -ffreestanding -nostdlib and its `nm -u` stays inside the allowed set.
if bash test/ast/p64_freestanding.sh "$work/ct-ast" >"$work/p64fs.out" 2>"$work/p64fs.err"; then
    ok "p64_freestanding"
else
    bad "p64_freestanding" "$(cat "$work/p64fs.out" "$work/p64fs.err")"
fi

# PH-65 R1 / v1-PH-2 S9: the C boundary policy resolves to the documented side
# for every input (global strict), package manifests and the command line.
if env -u CT_C_BOUNDARY CT_STRICT_BOUNDARY=1 bash test/ast/p65_policy.sh "$work/ct-ast" >"$work/p65pol.out" 2>"$work/p65pol.err"; then
    ok "p65/policy"
else
    bad "p65/policy" "$(cat "$work/p65pol.out" "$work/p65pol.err" | head -4)"
fi

# PH-65 R2: strict units may not include a system header; only their own shim.
if env -u CT_C_BOUNDARY CT_STRICT_BOUNDARY=1 bash test/ast/p65_include.sh "$work/ct-ast" >"$work/p65inc.out" 2>"$work/p65inc.err"; then
    ok "p65/include"
else
    bad "p65/include" "$(cat "$work/p65inc.out" "$work/p65inc.err" | head -4)"
fi

# PH-65 R3: strict also closes #ct-raw, extern and function-like macros.
if env -u CT_C_BOUNDARY CT_STRICT_BOUNDARY=1 bash test/ast/p65_raw_extern.sh "$work/ct-ast" >"$work/p65raw.out" 2>"$work/p65raw.err"; then
    ok "p65/raw-extern"
else
    bad "p65/raw-extern" "$(cat "$work/p65raw.out" "$work/p65raw.err" | head -4)"
fi

# PH-65 R4: a `.m.ct` is the boundary: include and object-like macros only.
if env -u CT_C_BOUNDARY CT_STRICT_BOUNDARY=1 bash test/ast/p65_map.sh "$work/ct-ast" >"$work/p65map.out" 2>"$work/p65map.err"; then
    ok "p65/map"
else
    bad "p65/map" "$(cat "$work/p65map.out" "$work/p65map.err" | head -4)"
fi

# PH-65 R5: a `.h.ct` shim is published and put on the `-I` set; a duplicate
# base name is a hard error.
if bash test/ast/p65_hdr_shim.sh "$work/ct-ast" >"$work/p65hdr.out" 2>"$work/p65hdr.err"; then
    ok "p65/hdr-shim"
else
    bad "p65/hdr-shim" "$(cat "$work/p65hdr.out" "$work/p65hdr.err" | head -4)"
fi

# PH-65 R6 / S9: the global strict default and an external project end to end.
if env -u CT_C_BOUNDARY CT_STRICT_BOUNDARY=1 bash test/ast/p65_regression.sh "$work/ct-ast" >"$work/p65reg.out" 2>"$work/p65reg.err"; then
    ok "p65/regression ($(tail -1 "$work/p65reg.out"))"
else
    bad "p65/regression" "$(cat "$work/p65reg.out" "$work/p65reg.err" | head -4)"
fi

# PH-65 R7: the boundary is documented in the spec, the package guide and README.
if bash test/ast/p65_docs.sh >"$work/p65doc.out" 2>"$work/p65doc.err"; then
    ok "p65/docs"
else
    bad "p65/docs" "$(cat "$work/p65doc.out" "$work/p65doc.err" | head -4)"
fi

# PH-66 R1: the libc I/O set is detected from direct calls only.
if env -u CT_C_BOUNDARY CT_STRICT_BOUNDARY=1 bash test/ast/p66_io_detect.sh "$work/ct-ast" >"$work/p66det.out" 2>"$work/p66det.err"; then
    ok "p66/io-detect"
else
    bad "p66/io-detect" "$(cat "$work/p66det.out" "$work/p66det.err" | head -4)"
fi

# PH-66 R2: the detected headers reach the product exactly once.
if env -u CT_C_BOUNDARY CT_STRICT_BOUNDARY=1 bash test/ast/p66_io_emit.sh "$work/ct-ast" >"$work/p66emi.out" 2>"$work/p66emi.err"; then
    ok "p66/io-emit"
else
    bad "p66/io-emit" "$(cat "$work/p66emi.out" "$work/p66emi.err" | head -4)"
fi

# PH-66 R3: an empty program carries no system header in either mode.
if env -u CT_C_BOUNDARY CT_STRICT_BOUNDARY=1 bash test/ast/p66_io_empty.sh "$work/ct-ast" >"$work/p66emp.out" 2>"$work/p66emp.err"; then
    ok "p66/io-empty"
else
    bad "p66/io-empty" "$(cat "$work/p66emp.out" "$work/p66emp.err" | head -4)"
fi

# PH-66 R4: the edges -- user-defined names, names outside the set, freestanding.
if env -u CT_C_BOUNDARY CT_STRICT_BOUNDARY=1 bash test/ast/p66_io_boundary.sh "$work/ct-ast" >"$work/p66bnd.out" 2>"$work/p66bnd.err"; then
    ok "p66/io-boundary"
else
    bad "p66/io-boundary" "$(cat "$work/p66bnd.out" "$work/p66bnd.err" | head -4)"
fi

# PH-66 R5: the I/O exception is documented in the spec, guide and README.
if bash test/ast/p66_io_docs.sh >"$work/p66doc.out" 2>"$work/p66doc.err"; then
    ok "p66/docs"
else
    bad "p66/docs" "$(cat "$work/p66doc.out" "$work/p66doc.err" | head -4)"
fi

# PH-84 S84a (E84-1 / E84-2): a payload-bearing `enum` is an ADT, the
# constructor is typed, and the C-enum form stays a C enum.
if bash test/ast/p84_syntax.sh "$work/ct-ast" >"$work/p84syn.out" 2>"$work/p84syn.err"; then
    ok "p84/syntax"
else
    bad "p84/syntax" "$(cat "$work/p84syn.out" "$work/p84syn.err" | head -5)"
fi

# PH-84 S84b (E84-3 / E84-4): the `match` statement -- exhaustive arms pass,
# a written `_` is the only fallback, and `ct check --types` lints a redundant
# one. The rejection half is p84_errors.
if bash test/ast/p84_match.sh "$work/ct-ast" >"$work/p84mat.out" 2>"$work/p84mat.err"; then
    ok "p84/match"
else
    bad "p84/match" "$(cat "$work/p84mat.out" "$work/p84mat.err" | head -5)"
fi
if bash test/ast/p84_errors.sh "$work/ct-ast" >"$work/p84err.out" 2>"$work/p84err.err"; then
    ok "p84/errors"
else
    bad "p84/errors" "$(cat "$work/p84err.out" "$work/p84err.err" | head -5)"
fi

# LANG-26 / D-020 (v1.1): the binding-site conversion's three safety nets that
# the behavioural fixtures above cannot see -- generated C identical to the
# explicit `as<T>()` call, the strict `to<T>()` result check, and the mapping
# trait's import/ambiguity diagnostics.
if bash test/ast/lang26_conv.sh "$work/ct-ast" >"$work/l26conv.out" 2>"$work/l26conv.err"; then
    ok "LANG-26 binding-site conversion (control / strict / mapping diagnostics)"
else
    bad "LANG-26 binding-site conversion" "$(cat "$work/l26conv.out" "$work/l26conv.err" | head -8)"
fi

# PH-84 S84c (E84-4 / E84-5): the tag+union layout, the emitted construction /
# match, the binding-is-a-copy and no-fallthrough semantics, and the pub ADT
# header ABI.
if bash test/ast/p84_layout.sh "$work/ct-ast" >"$work/p84lay.out" 2>"$work/p84lay.err"; then
    ok "p84/layout"
else
    bad "p84/layout" "$(cat "$work/p84lay.out" "$work/p84lay.err" | head -5)"
fi

# LANG-29 S1 (B1): an ADT whose payload names a concrete generic instance
# (`Vec<N>`, `Map<String, N>`) gets the instance shell pre-emitted before its
# layout; a by-value self / mutual reference and a nesting past the limit are
# refused. The positive fixture is 299_adt_recursive.
if bash test/ast/l29b1_recursive.sh "$work/ct-ast" >"$work/l29b1.out" 2>"$work/l29b1.err"; then
    ok "l29b1/adt-recursive"
else
    bad "l29b1/adt-recursive" "$(cat "$work/l29b1.out" "$work/l29b1.err" | head -8)"
fi

# LANG-29 S2 (B3): an owning ADT payload (String / container / Box / nested
# ADT) is retained by every copy and released once by the last value, so a
# factory return cannot free what it hands back. The positive fixture is
# 300_adt_payload_glue; the probe also pins the bare-`Str` rejection, the
# escape-from-an-arm case and the view-binding (not an owner) shape.
if bash test/ast/l29b3_glue.sh "$work/ct-ast" >"$work/l29b3.out" 2>"$work/l29b3.err"; then
    ok "l29b3/adt-payload-glue"
else
    bad "l29b3/adt-payload-glue" "$(cat "$work/l29b3.out" "$work/l29b3.err" | head -8)"
fi


# LANG-55 P0: a pub owning ADT's retain/release prototypes are external in the
# public header; a consumer that triggers release links and runs.
if bash test/ast/lang55_adt_export_link.sh "$work/ct-ast" >"$work/lang55.out" 2>"$work/lang55.err"; then
    ok "lang55/adt-export-link"
else
    bad "lang55/adt-export-link" "$(cat "$work/lang55.out" "$work/lang55.err" | head -8)"
fi

# LANG-56: every owning `match` payload binding (String / Vec / Map / Box /
# nested ADT) is a retained copy released at the arm tail, not only String.
# The recursive JsonNode fixture runs under ASan/UBSan; the probe pins the
# binding-escape, manual-release and temporary-subject cases.
if bash test/ast/l56_match_ownership.sh "$work/ct-ast" >"$work/l56.out" 2>"$work/l56.err"; then
    ok "l56/match-payload-ownership"
else
    bad "l56/match-payload-ownership" "$(cat "$work/l56.out" "$work/l56.err" | head -8)"
fi

# LANG-29 S3 (B2): an enum ADT takes inherent methods (`impl N { … }`, no
# trait), a custom subscript (`n[k]` / `n[k] = v`) and multi-level chains
# rooted at one. The positive fixture is 301_adt_methods; the probe pins the
# single-evaluation / no-pointer-arithmetic shape and the L52 negatives.
if bash test/ast/l29b2_methods.sh "$work/ct-ast" >"$work/l29b2.out" 2>"$work/l29b2.err"; then
    ok "l29b2/adt-methods"
else
    bad "l29b2/adt-methods" "$(cat "$work/l29b2.out" "$work/l29b2.err" | head -8)"
fi

# LANG-29 S4 (B5): `match` is also an expression (`yield` semantics) and
# coexists with the statement form. The positive fixture is 302_adt_match_expr;
# the probe pins the statement-expression lowering, single subject evaluation
# and the three `yield` negatives (missing / twice / mismatched type).
if bash test/ast/l29b5_match_expr.sh "$work/ct-ast" >"$work/l29b5.out" 2>"$work/l29b5.err"; then
    ok "l29b5/match-expression"
else
    bad "l29b5/match-expression" "$(cat "$work/l29b5.out" "$work/l29b5.err" | head -8)"
fi

# LANG-29 S4 (B4): a `map binding` registry is the third lookup source of the
# D-020 binding-site conversion, between the inherent `as` and an imported
# `map trait`. The positive fixture is 303_map_binding; the probe pins the
# lookup order, the import/ambiguity/one-hop negatives and zero cost when
# unused.
if bash test/ast/l29b4_binding.sh "$work/ct-ast" >"$work/l29b4.out" 2>"$work/l29b4.err"; then
    ok "l29b4/map-binding"
else
    bad "l29b4/map-binding" "$(cat "$work/l29b4.out" "$work/l29b4.err" | head -8)"
fi

# PH-84 S84d (E84-8): the ADT / `match` documentation is in the spec, the
# tutorial and the patterns rewrite sample, and the freeze list is registered.
if bash test/ast/p84_docs.sh >"$work/p84doc.out" 2>"$work/p84doc.err"; then
    ok "p84/docs"
else
    bad "p84/docs" "$(cat "$work/p84doc.out" "$work/p84doc.err" | head -5)"
fi

# PH-84 S84e (E84-9): the minimal documentation audit frozen by
# battle/doc-consistency-1 verdict B (required sections + fact/link fixes).
if bash test/ast/p84_docs_audit.sh >"$work/p84aud.out" 2>"$work/p84aud.err"; then
    ok "p84/docs-audit"
else
    bad "p84/docs-audit" "$(cat "$work/p84aud.out" "$work/p84aud.err" | head -5)"
fi

# PH-85 S85a (E85-1): the inventory document still matches the tree. The probe
# re-derives every unit row (lines / free functions / methods / imports /
# file-level state) and the import cycles with tools/p85_inventory.py.
if bash test/ast/p85_inventory.sh >"$work/p85inv.out" 2>"$work/p85inv.err"; then
    ok "p85/inventory (E85-1: units, state, imports, 0 cycles)"
else
    bad "p85/inventory" "$(cat "$work/p85inv.out" "$work/p85inv.err" | head -5)"
fi

# PH-85 S85b (E85-2): the lexer spike's evidence, its committed patch and the
# honest scope are on disk, and the level-1 corpus still matches the pinned
# pre-M0 sha256 manifest.
if bash test/ast/p85_spike.sh "$work/ct-ast" >"$work/p85spk.out" 2>"$work/p85spk.err"; then
    ok "p85/spike (E85-2: evidence, patch, corpus bytes)"
else
    bad "p85/spike" "$(cat "$work/p85spk.out" "$work/p85spk.err" | head -5)"
fi

# PH-85 S85c (E85-3/4/6): M0 is a pure move -- body-hash set preserved, product
# set = baseline + the six mapped units, no new import cycle, and the pinned
# test corpus still emits the same bytes.
if bash test/ast/p85_m0.sh "$work/ct-ast" >"$work/p85m0.out" 2>"$work/p85m0.err"; then
    ok "p85/m0 (E85-3/4: pure move, products, no cycle)"
else
    bad "p85/m0" "$(cat "$work/p85m0.out" "$work/p85m0.err" | head -5)"
fi

# v1-PH-2 S6: generic ADTs. The positive fixtures are 308..312; this probe pins
# the rejection half and the one-layout-per-instance promise.
if bash test/ast/p86_adt_generic.sh "$work/ct-ast" >"$work/p86adtg.out" 2>"$work/p86adtg.err"; then
    ok "p86/generic-adt (S6: instance identity, negatives)"
else
    bad "p86/generic-adt" "$(cat "$work/p86adtg.out" "$work/p86adtg.err" | head -8)"
fi

# PH-85 S85d (E85-5): the B checker on the build path with off / warn / error;
# `off` is byte-for-byte the pre-PH-85 build and the escape hatch. SH-115 made
# `warn` the default; v1-PH-1 S3 made `error` the default.
if bash test/ast/p85_a_wire.sh "$work/ct-ast" >"$work/p85a.out" 2>"$work/p85a.err"; then
    ok "p85/a-wire (E85-5: off/warn/error, default error since v1-PH-1 S3)"
else
    bad "p85/a-wire" "$(cat "$work/p85a.out" "$work/p85a.err" | head -5)"
fi

# SH-115: B+ strengthening -- function-pointer *field* call checking, struct
# brace-initializer item checking, and the pinned ADT / match / generic /
# const-volatile shapes. v1-PH-1 S3 makes `error` the CLI default; an explicit
# `--check-level=warn` keeps the warn-and-continue path, `off` the escape.
# Same finding text under `ct check --types` and `--check-level=warn`.
if bash test/ast/p115_bplus.sh "$work/ct-ast" >"$work/p115.out" 2>"$work/p115.err"; then
    ok "p115/b-plus (SH-115 + v1-PH-1 S3: default error, fnptr field, brace init)"
else
    bad "p115/b-plus" "$(cat "$work/p115.out" "$work/p115.err" | head -8)"
fi

# v1-PH-2 S7 / REQ-TYPE-1: the three §4.53 judgement classes on the default
# compile path, enabled one slice at a time (assignment -> return -> container).
# The default severity is `error`; `--check-level=warn/off` is the CLI knob and
# `ct check --types` keeps its own opt-in. A class that has not landed yet must
# stay silent, so the probe also pins the slice boundary.
if sh test/ast/p122_types_default.sh "$work/ct-ast" >"$work/p122td.out" 2>"$work/p122td.err"; then
    ok "p122/types-default (S7: compile default classes, sliced)"
else
    bad "p122/types-default" "$(cat "$work/p122td.out" "$work/p122td.err" | head -8)"
fi

# PH-86 S86a (E86-1): the current token is a zero-copy view of the source
# buffer (`TokView { ptr, len }`), not a 160-byte copy; the view is bounded by
# the buffer length, and the old buffer boundaries still produce the frozen
# long-token diagnostics.
if bash test/ast/p86_tokens.sh "$work/ct-ast" "$work/astsrc" >"$work/p86tok.out" 2>"$work/p86tok.err"; then
    ok "p86/tokens (E86-1: TokView, src view, boundaries, lifetime)"
else
    bad "p86/tokens" "$(cat "$work/p86tok.out" "$work/p86tok.err" | head -8)"
fi

# PH-86 S86b (E86-2): the NUL-related C API is migrated out of the token
# path -- length comparison, a caller-owned `tok_copy`, `tok_cstr` only as an
# immediate C-boundary argument, and `%.*s` in diagnostics.
if bash test/ast/p86_capi.sh "$work/ct-ast" "$work/astsrc" >"$work/p86capi.out" 2>"$work/p86capi.err"; then
    ok "p86/capi (E86-2: no toktext/strcmp/printf/strdup on token text)"
else
    bad "p86/capi" "$(cat "$work/p86capi.out" "$work/p86capi.err" | head -8)"
fi

# PH-86 S86c (E86-4): the token-view migration changes no diagnostic. Every
# fixture under test/ast/errors/ plus the eight lexical-boundary negatives is
# re-run and compared with the manifest frozen at baseline 1e2c30f7; the S86c
# scope decision and its L2 pass-through evidence are checked on disk too.
if bash test/ast/p86_errors.sh "$work/ct-ast" >"$work/p86err.out" 2>"$work/p86err.err"; then
    ok "p86/errors (E86-4: 343 diagnostics byte-identical, scope evidence)"
else
    bad "p86/errors" "$(cat "$work/p86err.out" "$work/p86err.err" | head -8)"
fi

# PH-86 S86d (E86-6/7): the spec/tutorial lexical boundary and the line/time
# report. The tutorial §19 snippet is compiled and run, not just grepped.
if bash test/ast/p86_docs.sh "$work/ct-ast" >"$work/p86doc.out" 2>"$work/p86doc.err"; then
    ok "p86/docs (E86-6/7: spec/tutorial boundary, metrics, runnable snippet)"
else
    bad "p86/docs" "$(cat "$work/p86doc.out" "$work/p86doc.err" | head -8)"
fi

# PH-87 S87a/S87b/S87c/S87d: the parser/checker dispatch slices, the typed-view
# feasibility + missing-arm negative, the A dogfood on the compiler's own tree,
# and the spec/tutorial/metrics sections.
for pr in parser checker dogfood docs; do
    if bash "test/ast/p87_${pr}.sh" "$work/ct-ast" >"$work/p87$pr.out" 2>"$work/p87$pr.err"; then
        ok "p87/${pr}"
    else
        bad "p87/${pr}" "$(cat "$work/p87$pr.out" "$work/p87$pr.err" | head -8)"
    fi
done

# PH-88 S88a-S88d: the emitter's 76 per-kind slices (inventory + missing-arm
# mutation + 66-file corpus), the parameterised self-hosting fixpoint (2/3
# rounds, same fixpoint_stage), the metrics report, and the spec/tutorial +
# v1-pre evidence summary.
for pr in emit helpers fixpoint metrics docs; do
    if bash "test/ast/p88_${pr}.sh" "$work/ct-ast" >"$work/p88$pr.out" 2>"$work/p88$pr.err"; then
        ok "p88/${pr}"
    else
        bad "p88/${pr}" "$(cat "$work/p88$pr.out" "$work/p88$pr.err" | head -8)"
    fi
done

# v1-PH-6 S1/S2: `import ... as` onto a whole-path unit (a `.m.ct` static trait
# whose unit file name is also the trait name) and the alias-call expansion. The
# probe pins both import layouts, the ambiguity rule and the fixed diagnostics.
if bash test/ast/p160_alias.sh "$work/ct-ast" >"$work/p160alias.out" 2>"$work/p160alias.err"; then
    ok "p160/alias ($(tail -1 "$work/p160alias.out"))"
else
    bad "p160/alias" "$(cat "$work/p160alias.out" "$work/p160alias.err" | head -8)"
fi

# v1-PH-6 S3/S4: the static mapping trait as a type class. Only a local
# declaration with an initializer is materialised (to the host type); every
# other position keeps a fixed diagnostic and the C ABI carries no CharStr.
if bash test/ast/p160_charstr.sh "$work/ct-ast" >"$work/p160char.out" 2>"$work/p160char.err"; then
    ok "p160/charstr ($(tail -1 "$work/p160char.out"))"
else
    bad "p160/charstr" "$(cat "$work/p160char.out" "$work/p160char.err" | head -8)"
fi

# SH-155: every core owning constructor must abort on allocation failure;
# the generated C is linked with an OOM-injection wrapper in the probe.
if sh test/memory/sh155_oom/run.sh "$work/ct-ast" >"$work/sh155oom.out" 2>"$work/sh155oom.err"; then
    ok "sh155/oom ($(tail -1 "$work/sh155oom.out"))"
else
    bad "sh155/oom" "$(cat "$work/sh155oom.out" "$work/sh155oom.err" | head -8)"
fi

# TEST-25: white-box unit tests for the pure slice helpers. ct-ast is Ct
# source, so the probe takes the emitted C tree and reaches the `static`
# `em_*` / `ctype_*` / `tc_expr_*` functions the same way test/unit reaches
# ctc's helpers: include the generated unit in a small C harness, link the
# other units normally. No gtest and no third-party framework.
if bash test/ast/test25_unit.sh "$work/astsrc" "$CC" >"$work/test25unit.out" 2>"$work/test25unit.err"; then
    ok "test25/unit ($(tail -1 "$work/test25unit.out"))"
else
    bad "test25/unit" "$(cat "$work/test25unit.out" "$work/test25unit.err" | head -8)"
fi

# v1-PH-2 S1a-0 C2n-0: the string-interning pool (`source::Intern`) and
# the `TypeAlias.name` / `.target` migration. The probe links the generated
# `Intern.c` with a C harness (dedup, a real malloc copy, pointer stability
# across growth, length/64K/65537 and reset), compiles 2000 aliases through the
# compiler under test, and re-runs the chain / cycle / cross-unit alias paths.
if bash test/ast/intern_pool.sh "$work/ct-ast" "$CC" >"$work/intern.out" 2>"$work/intern.err"; then
    ok "c2n/intern ($(tail -1 "$work/intern.out"))"
else
    bad "c2n/intern" "$(cat "$work/intern.out" "$work/intern.err" | head -8)"
fi

# v1-PH-2 S1a-0 C2o: the hard-coded lengths are gone. A 2000-byte identifier /
# string literal / import alias / offsetof field, a >128 export table, a
# >8-segment qualified path and a >160-byte namespace all compile and run; a
# token past TEXT_LIMIT is refused with the formal-limit diagnostic.
if bash test/ast/c2o_limits.sh "$work/ct-ast" >"$work/c2o.out" 2>"$work/c2o.err"; then
    ok "c2o/limits ($(tail -1 "$work/c2o.out"))"
else
    bad "c2o/limits" "$(cat "$work/c2o.out" "$work/c2o.err" | head -10)"
fi

# v1-PH-2 S1a-0 C2p: the remaining 160/159/128 one-shot scratches. The file
# grows one section per batch; C2p-1 covers a qualified path whose underscore
# form exceeds the old 160-byte qpath/cname buffer.
if bash test/ast/c2p_limits.sh "$work/ct-ast" >"$work/c2p.out" 2>"$work/c2p.err"; then
    ok "c2p/limits ($(tail -1 "$work/c2p.out"))"
else
    bad "c2p/limits" "$(cat "$work/c2p.out" "$work/c2p.err" | head -10)"
fi

# DOC-87 Stage 2: the built-in layer's source namespace `core`. The canonical
# `core::` spellings compile, the root spelling stays a compatibility alias, and
# both spellings emit byte-identical C (the C symbols stay in the root
# namespace for the window). Also checks the external `std::*` boundary.
if bash test/ast/doc87_core.sh "$work/ct-ast" >"$work/doc87core.out" 2>"$work/doc87core.err"; then
    ok "doc87/core"
else
    bad "doc87/core" "$(cat "$work/doc87core.out" "$work/doc87core.err" | head -8)"
fi

# LANG-23: `Drop` / `Handback` are reserved built-in traits with visible
# declarations in lib/core; no vtable/vptr, no MAX_TRAITS entry, and user code
# still may not redefine them. `AutoDrop` is a mechanism, not a trait.
if bash test/ast/lang23_builtin_traits.sh "$work/ct-ast" >"$work/lang23.out" 2>"$work/lang23.err"; then
    ok "lang23/traits"
else
    bad "lang23/traits" "$(cat "$work/lang23.out" "$work/lang23.err" | head -8)"
fi

# LANG-50: a `.h.ct` `pub struct` that uses a generic instance by value needs
# the instance's complete layout in the exported header (D-037's C rule). The
# five failing shapes (`Vec<String>` / `Vec<User>` / `Map<String,User>` /
# `Map<String,User *>` / `use Drop`) must fail in `ct build` with the fixed
# diagnostic before `cc`; `Vec<int>` / `Map<int,int>` / `Vec<User *>` /
# `Map<char *, User *>`, pointer fields and ordinary `.ct` stay green.
if bash test/ast/lang50_export_layout.sh "$work/ct-ast" >"$work/lang50.out" 2>"$work/lang50.err"; then
    ok "lang50/export-layout ($(tail -1 "$work/lang50.out"))"
else
    bad "lang50/export-layout" "$(cat "$work/lang50.out" "$work/lang50.err" | head -16)"
fi

# LANG-51 / D-037 direction C: exported `.h.ct` types are complete layout or
# opaque. The by-value instance layouts are emitted by one owner header
# (MapEntry before Map), mixed visibility types become tag + pointer API with a
# Ct by-value refusal (definition unit included), the recursive element shape
# gets a fixed diagnostic, the dual view is gone and the ABI header stays
# layout-free.
if bash test/ast/lang51_export_layout.sh "$work/ct-ast" >"$work/lang51.out" 2>"$work/lang51.err"; then
    ok "lang51/export-layout ($(tail -1 "$work/lang51.out"))"
else
    bad "lang51/export-layout" "$(cat "$work/lang51.out" "$work/lang51.err" | head -20)"
fi

# LANG-55 / P0: an exported ADT's retain / release glue keeps external linkage
# in its public header. A consumer of a non-recursive enum, a recursive
# JsonNode (`Vec` / `Map` payloads) and two nested exported headers builds,
# links and runs; each instance is still defined once; the ABI surface stays
# tag-only.
if bash test/ast/lang55_export_glue.sh "$work/ct-ast" >"$work/lang55.out" 2>"$work/lang55.err"; then
    ok "lang55/export-glue ($(tail -1 "$work/lang55.out"))"
else
    bad "lang55/export-glue" "$(cat "$work/lang55.out" "$work/lang55.err" | head -20)"
fi

# LANG-57: a non-pub ADT used by value in an exported `Vec<E>` / `Map<K,E>`
# (prototype or struct field) is refused in Ct with E-TYPE-003 instead of
# surfacing as a cc `-Wvisibility` / `incomplete type`; the `pub` variant
# builds, links and runs. `match (*ptr)` and a field chain rooted at a
# dereference infer their subject type; a conditional subject keeps the fixed
# E-TYPE-004 and the documented intermediate value compiles.
if bash test/ast/lang57_export_diag.sh "$work/ct-ast" >"$work/lang57.out" 2>"$work/lang57.err"; then
    ok "lang57/export-diag ($(tail -1 "$work/lang57.out"))"
else
    bad "lang57/export-diag" "$(cat "$work/lang57.out" "$work/lang57.err" | head -20)"
fi

# LANG-8: `5.foo()` keeps C's float lexing; the diagnostic names it instead of
# the generic `unexpected token`, and `5 . foo()` still reaches method lookup.
if bash test/ast/lang8_float_dot.sh "$work/ct-ast" >"$work/lang8.out" 2>"$work/lang8.err"; then
    ok "lang8/float-dot"
else
    bad "lang8/float-dot" "$(cat "$work/lang8.out" "$work/lang8.err" | head -8)"
fi

# LANG-22: a non-immortal `Str` view stored in a container / ADT / global is a
# warning in compile/build and an error under `ct check`; immortal and
# outliving owners stay silent.
if bash test/ast/lang22_str_store.sh "$work/ct-ast" >"$work/lang22.out" 2>"$work/lang22.err"; then
    ok "lang22/str-store"
else
    bad "lang22/str-store" "$(cat "$work/lang22.out" "$work/lang22.err" | head -8)"
fi

# LANG-30: `Str.print` / `Str.println` and the `String` forwarding pair are
# zero-allocation stdout exits: the emitted body is `fwrite` / `fputc` only,
# empty views write zero bytes, embedded NUL bytes are data, and both `ct
# compile` and `ct build` agree byte for byte.
if bash test/ast/lang30_print.sh "$work/ct-ast" >"$work/lang30.out" 2>"$work/lang30.err"; then
    ok "lang30/str-print"
else
    bad "lang30/str-print" "$(cat "$work/lang30.out" "$work/lang30.err" | head -8)"
fi

# LANG-32 S1 / D-035 D1: a string literal in receiver position falls back to a
# compile-time `Str` view only when no visible `char *` host offers the method,
# so `ct compile` accepts `"hello".println()` via a `Str` data view (keeping all
# bytes), while build/check keep D-036's NUL-terminated `CharStr` semantics
# (`"a\0b".print()` stays one byte on the `char *` path).
if bash test/ast/lang32_r2.sh "$work/ct-ast" >"$work/lang32r2.out" 2>"$work/lang32r2.err"; then
    ok "lang32/r2 literal receiver -> Str"
else
    bad "lang32/r2" "$(cat "$work/lang32r2.out" "$work/lang32r2.err" | head -12)"
fi

# LANG-32 S2 / D-035 D2: template literals -- `{ident}` / `{a.b.c}` segments,
# `{{` / `}}`, the D2.6 type table, the four compile-time error classes, the
# `<stdio.h>` registration for a synthesized printf, and mode agreement.
if bash test/ast/lang32_t.sh "$work/ct-ast" >"$work/lang32t.out" 2>"$work/lang32t.err"; then
    ok "lang32/t template literal"
else
    bad "lang32/t" "$(cat "$work/lang32t.out" "$work/lang32t.err" | head -12)"
fi

# LANG-32 S3 / D-035 D3: `...` on struct inherent methods and dynamic trait
# methods -- vtable slot, impl/default definitions, the `got >= nparams`
# exemption, D035-7 / D035-8 / D035-W1, and `.m.ct` forwarding unchanged.
if bash test/ast/lang32_v.sh "$work/ct-ast" >"$work/lang32v.out" 2>"$work/lang32v.err"; then
    ok "lang32/v variadic methods"
else
    bad "lang32/v" "$(cat "$work/lang32v.out" "$work/lang32v.err" | head -12)"
fi

# SH-113: pin the built-in-unit liveness boundary (text scan + symbol scan);
# group 6 records the known compile-mode lowercase-export miss rather than
# hiding it. The liveness algorithm itself is unchanged.
if bash test/ast/sh130_emit_modes.sh "$work/ct-ast" >"$work/sh130.out" 2>"$work/sh130.err"; then
    ok "sh130/emit-modes"
else
    bad "sh130/emit-modes" "$(cat "$work/sh130.out" "$work/sh130.err" | tail -n 12)"
fi

# CI-18 / SH-135: the keep-set may drop a built-in definition but must not keep
# its `static` prototype: a declaration without a definition in the same
# translation unit is GCC's `declared 'static' but never defined` warning
# (clang stays silent). The fixture fails on that shape compiler-independently,
# so it guards the `--emit-c` and default-build products on both hosts.
if bash test/ast/sh135_default_trim.sh "$work/ct-ast" >"$work/sh135.out" 2>"$work/sh135.err"; then
    ok "sh135/default-trim"
else
    bad "sh135/default-trim" "$(cat "$work/sh135.out" "$work/sh135.err" | tail -n 12)"
fi

if bash test/ast/sh113_builtin_live.sh "$work/ct-ast" >"$work/sh113.out" 2>"$work/sh113.err"; then
    ok "sh113/builtin-live"
else
    bad "sh113/builtin-live" "$(cat "$work/sh113.out" "$work/sh113.err" | head -8)"
fi

# SH-116: `ct build` must emit the Box built-in unit (`Box.c` / `Box.h`) for
# `Box<T>` / the `box<T>` alias / `new`, and keep the unit out for a
# user-declared `struct Box`. Compile mode is asserted alongside so the two
# paths cannot drift again.
if bash test/ast/sh116_build_box.sh "$work/ct-ast" >"$work/sh116.out" 2>"$work/sh116.err"; then
    ok "sh116/build Box unit"
else
    bad "sh116/build Box unit" "$(cat "$work/sh116.out" "$work/sh116.err" | head -12)"
fi

# SH-125 F2: the built-in layer is found by provenance (`CT_CORE_DIR` /
# legacy `CT_STD_DIR` / the repo default), so a copy of `lib/core` under a
# directory that does not end in `lib/core` builds and runs exactly like the
# repository's own. Also pins the missing-directory hard error, the repo
# default, explicit-key precedence and the legacy key's warning.
if bash test/ast/sh125_f2.sh "$work/ct-ast" >"$work/sh125f2.out" 2>"$work/sh125f2.err"; then
    ok "sh125/f2 builtin layer provenance (rename-safe)"
else
    bad "sh125/f2" "$(cat "$work/sh125f2.out" "$work/sh125f2.err" | head -12)"
fi

# LANG-33 / D-036: the built-in layer may carry its own `.m.ct` mapping unit
# (slot 8), `import core::<Unit>` is idempotent, an overlapping package map
# loses to the layer, an unused mapping stays byte-invisible, and
# `--freestanding` loads no layer. S1 uses a synthetic layer; S2/S3 add the
# real `CharStr`.
if bash test/ast/lang33_charstr.sh "$work/ct-ast" >"$work/lang33.out" 2>"$work/lang33.err"; then
    ok "lang33/charstr built-in mapping unit"
else
    bad "lang33/charstr" "$(cat "$work/lang33.out" "$work/lang33.err" | head -12)"
fi

# CORE-STR / SH-150: the core `Str` factories borrow (no allocation, no copy);
# `char *.to_str()` shares the same factory. The probe pins NULL / len<0
# normalisation, the embedded NUL, the emitted factory body, the SH-106 escape
# lint and an ASan stack-use-after-return negative for an escaped view.
if bash test/ast/core_str_factories.sh "$work/ct-ast" >"$work/corestr.out" 2>"$work/corestr.err"; then
    ok "core-str/Str factories (from_char_str / from_bytes / to_str)"
else
    bad "core-str/Str factories" "$(cat "$work/corestr.out" "$work/corestr.err" | tail -n 12)"
fi

# SH-225 (in progress): CharStr conversions and argument-position Str views.
if bash test/ast/sh225_c56.sh "$work/ct-ast" >"$work/sh225c56.out" 2>"$work/sh225c56.err"; then
    ok "SH-225 CharStr as_str/to_string/to_char_str"
else
    bad "SH-225 CharStr conversion" "$(cat "$work/sh225c56.out" "$work/sh225c56.err" | tail -n 12)"
fi
if bash test/ast/sh225_c8.sh "$work/ct-ast" >"$work/sh225c8.out" 2>"$work/sh225c8.err"; then
    ok "SH-225 argument Str view conversion (String/CharStr/Str)"
else
    bad "SH-225 C8 conversion" "$(cat "$work/sh225c8.out" "$work/sh225c8.err" | tail -n 12)"
fi

# SH-226: the standard-stream handles are callable under the strict C boundary
# (language-spec §4.82), and an undeclared C function is still refused.
if bash test/ast/sh226_stdout_handles.sh "$work/ct-ast" >"$work/sh226.out" 2>"$work/sh226.err"; then
    ok "SH-226 standard-stream handles under the strict C boundary"
else
    bad "SH-226 strict stream handles" "$(cat "$work/sh226.out" "$work/sh226.err" | tail -n 12)"
fi

# LANG-35 / C16: the three core string types share one variadic print path.
# S1 pins the `ct_str_emit` kernel (single vfprintf, format view, newline);
# S2/S3 pin the three variadic methods, their byte-identical matrix, `%`
# interpretation and the D035-W1 tail notice.
if bash test/ast/lang35_print.sh "$work/ct-ast" >"$work/lang35.out" 2>"$work/lang35.err"; then
    ok "lang35/data + printf split"
else
    bad "lang35/data + printf split" "$(cat "$work/lang35.out" "$work/lang35.err" | head -12)"
fi

# LANG-36 S1: a struct with an owning `String` field is a `Vec` / `Map`
# element (and so is `Option<String>`). The probe pins build + single-TU
# compile, the value and lifecycle behaviour, the field-wise element glue, and
# the recursive `Vec<JsonNode>` / `Map<String, JsonNode>` layout (LANG-28
# acceptance 1).
if bash test/ast/lang36_s1.sh "$work/ct-ast" >"$work/lang36s1.out" 2>"$work/lang36s1.err"; then
    ok "lang36/s1 owning aggregate container elements"
else
    bad "lang36/s1" "$(cat "$work/lang36s1.out" "$work/lang36s1.err" | head -12)"
fi

# LANG-36 S2: the declaration initialiser `N b = a;` is the same whole-struct
# copy as `b = a` and must be a hard error (E-LANG-001); the alias text names
# an executable fix, the built-in container exemption does not leak to user
# generics, and the allowed replacement is ASan-clean.
if bash test/ast/lang36_s2.sh "$work/ct-ast" >"$work/lang36s2.out" 2>"$work/lang36s2.err"; then
    ok "lang36/s2 declaration-initialiser guard"
else
    bad "lang36/s2" "$(cat "$work/lang36s2.out" "$work/lang36s2.err" | head -12)"
fi

# LANG-37: `.format()` is the only template entry; `print` / `println` are
# pass-through; `Str` / `String` `print_to` / `println_to` write raw bytes.
if bash test/ast/lang37_format.sh "$work/ct-ast" >"$work/lang37f.out" 2>"$work/lang37f.err"; then
    ok "lang37/format-only template entry"
else
    bad "lang37/format" "$(cat "$work/lang37f.out" "$work/lang37f.err" | head -12)"
fi

# LANG-38: `Str.concat` replaces `str_concat`; the three `str_` free functions
# are gone (zero word-boundary residues) and the two emit points write
# `ct_str_alloc(`.
if bash test/ast/lang38_concat.sh "$work/ct-ast" >"$work/lang38c.out" 2>"$work/lang38c.err"; then
    ok "lang38/Str.concat naming retirement"
else
    bad "lang38/concat" "$(cat "$work/lang38c.out" "$work/lang38c.err" | head -12)"
fi

# LANG-39: a trailing `defer`/`errdefer` block's `$` alias is the declared
# name's read-only alias on struct receivers too. The alias row must be in the
# symbol table while the block is parsed (that is when the method trait is
# resolved), so String / Vec / Map `$.method` resolve and the emitted C is
# byte-identical to the name form; the L40-10 / shadow guards do not move.
if bash test/ast/lang39_trailing_dollar_struct.sh "$work/ct-ast" >"$work/lang39.out" 2>"$work/lang39.err"; then
    ok "lang39/trailing \$ alias on struct receivers"
else
    bad "lang39/trailing \$" "$(cat "$work/lang39.out" "$work/lang39.err" | head -12)"
fi

# LANG-40 (REQ-STRVIEW): an argument-position `String` / string literal reaches
# a `Str` formal as the zero-copy borrowed view, on the free call, the bounded
# template, the trait and the static-recipe paths. The negatives (`Str` ->
# `String`, `String` -> `char *`, UTF-16, `out`, the variadic tail) do not move.
if bash test/ast/lang40_strview.sh "$work/ct-ast" >"$work/lang40.out" 2>"$work/lang40.err"; then
    ok "lang40/Str view at argument position"
else
    bad "lang40/Str view" "$(cat "$work/lang40.out" "$work/lang40.err" | head -12)"
fi

# LANG-41 (D34-8 档1): a by-value owning formal taking a pure expression
# temporary releases the caller's reference after the call. The fixture also
# pins the zero-collateral places (named / field / global) and the AST/LIR
# byte equality, and runs the J1 program under ASan when the host has it.
if bash test/ast/lang41_arg_temp.sh "$work/ct-ast" >"$work/lang41.out" 2>"$work/lang41.err"; then
    ok "lang41/argument temporary owner release"
else
    bad "lang41/argument temporary" "$(cat "$work/lang41.out" "$work/lang41.err" | head -14)"
fi

# LANG-42 (D34-8 档2): a "returns a borrowed view" function releases its local
# owners on the return edge -- after the `_ct_sretN` write, before the
# `return` -- on every exit and in both paths. The old placement printed the
# release after the return (unreachable).
if bash test/ast/lang42_release_order.sh "$work/ct-ast" >"$work/lang42.out" 2>"$work/lang42.err"; then
    ok "lang42/view-return release order"
else
    bad "lang42/release order" "$(cat "$work/lang42.out" "$work/lang42.err" | head -14)"
fi

# LANG-43 (D34-8 档3): an `Option` / `Result` value payload is released at the
# owning local's scope exit, `clear()` releases it once, an explicit `impl Drop`
# host does not stack a second release, and `unwrap()` returns a retained copy
# that outlives the owner (ASan on by default where the host has it).
if bash test/ast/lang43_payload_drop.sh "$work/ct-ast" >"$work/lang43.out" 2>"$work/lang43.err"; then
    ok "lang43/Option-Result payload autodrop"
else
    bad "lang43/payload autodrop" "$(cat "$work/lang43.out" "$work/lang43.err" | head -14)"
fi

# LANG-44 (D34-8 档4): a local `Vec` / `Map` / `Box` handle releases at its
# scope exit; a transferred handle (field, by-value pass, address, global) is
# conservatively not released (leak, never a second-release abort). The same
# fixture re-runs the LANG-27 cascade suite for zero regression.
if bash test/ast/lang44_local_container.sh "$work/ct-ast" >"$work/lang44.out" 2>"$work/lang44.err"; then
    ok "lang44/local container autodrop"
else
    bad "lang44/local container" "$(cat "$work/lang44.out" "$work/lang44.err" | head -14)"
fi

# LANG-45 S1 (b): a flat positional aggregate whose items are expressions --
# including a method call -- is parsed as structured field writes, so the
# ownership rules (place retain / fresh move / unwrap's own retain) and the
# LANG-43 autodrop apply. Unsupported forms stay E-TYPE-002.
if bash test/ast/lang45_agginit_call.sh "$work/ct-ast" >"$work/lang45.out" 2>"$work/lang45.err"; then
    ok "lang45/structured aggregate initializer"
else
    bad "lang45/structured aggregate" "$(cat "$work/lang45.out" "$work/lang45.err" | head -14)"
fi

# LANG-46: an interface value borrows its source; storing a block-scope local
# into a longer-lived container is a warning (an error under `ct check`).
if bash test/ast/lang46_iface_escape.sh "$work/ct-ast" >"$work/lang46.out" 2>"$work/lang46.err"; then
    ok "lang46/interface value escape"
else
    bad "lang46/interface value escape" "$(cat "$work/lang46.out" "$work/lang46.err" | head -14)"
fi

# TEST-20: the generated C must not only be symbol-clean, it must boot on a
# Cortex-M and take an interrupt. QEMU + arm-none-eabi-gcc are optional host
# tools: without them the probe says `skip`, it never pretends to pass.
bash test/baremetal-qemu/run.sh "$work/ct-ast" >"$work/bmq.out" 2>"$work/bmq.err"
bmq=$?
case "$bmq" in
    0) ok "baremetal_qemu (boot ok, SysTick ISR fires, clean exit)" ;;
    77) skip "baremetal_qemu" "$(sed -n '1p' "$work/bmq.err")" ;;
    *) bad "baremetal_qemu" "$(grep -m1 'FAIL' "$work/bmq.out" "$work/bmq.err" 2>/dev/null || sed -n '1,3p' "$work/bmq.err")" ;;
esac
if [ "$bmq" -ne 77 ]; then
    # Self-test: a compiler that cannot build must make the probe red, not green.
    sh test/baremetal-qemu/run.sh "$(command -v false)" >/dev/null 2>&1
    if [ $? -eq 1 ]; then
        ok "baremetal_qemu self-test (a broken compiler is red)"
    else
        bad "baremetal_qemu self-test" "run.sh accepted a failing compiler"
    fi
fi

# TEST-21: the same firmware contract on the STM32F4 memory map (Renode).
# Skipped unless a usable Renode is present (CI downloads the Linux portable
# build; macOS skips by default because it is known-slow here).
sh test/baremetal-renode/run.sh "$work/ct-ast" >"$work/bmr.out" 2>"$work/bmr.err"
bmr=$?
case "$bmr" in
    0) ok "baremetal_renode (STM32F4: boot, button, SysTick, UART)" ;;
    77) skip "baremetal_renode" "$(sed -n '1p' "$work/bmr.err")" ;;
    *) bad "baremetal_renode" "$(sed -n '1,14p' "$work/bmr.err")" ;;
esac

sh test/ast/p67_clock.sh "$work/ct-ast" >"$work/p67clock.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-67-R1 clock (PLL 168MHz, BRR derived)"
else
    bad "PH-67-R1 clock" "$(sed -n '1,3p' "$work/p67clock.out")"
fi

sh test/ast/p67_nrf52.sh "$work/ct-ast" >"$work/p67nrf.out" 2>&1
case $? in
    0) ok "PH-67-R2 nRF52840 (second vendor: flash 0x0, UART0)" ;;
    77) skip "PH-67-R2 nRF52840" "$(sed -n '1p' "$work/p67nrf.out")" ;;
    *) bad "PH-67-R2 nRF52840" "$(sed -n '1,30p' "$work/p67nrf.out")" ;;
esac

sh test/ast/p67_freertos.sh "$work/ct-ast" >"$work/p67rtos.out" 2>&1
case $? in
    0) ok "PH-67-R3 FreeRTOS (2 tasks, queue, SysTick/PendSV/SVC)" ;;
    77) skip "PH-67-R3 FreeRTOS" "$(sed -n '1p' "$work/p67rtos.out")" ;;
    *) bad "PH-67-R3 FreeRTOS" "$(sed -n '1,30p' "$work/p67rtos.out")" ;;
esac

sh test/ast/p67_dma.sh "$work/ct-ast" >"$work/p67dma.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-67-R4 DMA (Stream6 descriptor registers)"
else
    bad "PH-67-R4 DMA" "$(sed -n '1,6p' "$work/p67dma.out")"
fi

# TEST-22 / T22-S: the register probe above still never starts a transfer. The
# Renode STM32F4 model does execute DMA memory->peripheral copies, so this probe
# starts Stream6 and compares the USART2 file against the fixed bytes. It is
# software simulation, not board evidence: CHSEL, a real USART2 peer, TCIF and
# the error paths remain TEST-22/T22-H (HW-1). A missing Renode skips (77) here;
# the ubuntu-gcc workflow separately asserts that the "ok" line is present.
sh test/hardware/t22s/run.sh "$work/ct-ast" >"$work/t22s.out" 2>"$work/t22s.err"
t22s=$?
case "$t22s" in
    0) ok "t22s_dma_uart (Renode: DMA1 Stream6 -> USART2 bytes)" ;;
    77) skip "t22s_dma_uart" "$(sed -n '1p' "$work/t22s.err")" ;;
    *) bad "t22s_dma_uart" "$(sed -n '1,14p' "$work/t22s.err")" ;;
esac

sh test/ast/p67_gdb.sh "$work/ct-ast" >"$work/p67gdb.out" 2>&1
case $? in
    0) ok "PH-67-R5 GDB (breakpoint main)" ;;
    77) skip "PH-67-R5 GDB" "$(sed -n '1p' "$work/p67gdb.out")" ;;
    *) bad "PH-67-R5 GDB" "$(sed -n '1,20p' "$work/p67gdb.out")" ;;
esac

sh test/ast/p68_typebuf.sh "$work/ct-ast" >"$work/p68buf.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-68-R1 typebuf (array dimension survives the initializer check)"
else
    bad "PH-68-R1 typebuf" "$(sed -n '1,6p' "$work/p68buf.out")"
fi

sh test/ast/p68_exprtypes.sh "$work/ct-ast" >"$work/p68expr.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-68-R2 exprtypes (bin/unary/tern/cast typed)"
else
    bad "PH-68-R2 exprtypes" "$(sed -n '1,8p' "$work/p68expr.out")"
fi

sh test/ast/p68_positions.sh "$work/ct-ast" >"$work/p68pos.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-68-R3 positions (init/assign/return/container arg)"
else
    bad "PH-68-R3 positions" "$(sed -n '1,8p' "$work/p68pos.out")"
fi

sh test/ast/p68_fp.sh "$work/ct-ast" >"$work/p68fp.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-68-R4 fp (0 false positives, skip table)"
else
    bad "PH-68-R4 fp" "$(sed -n '1,8p' "$work/p68fp.out")"
fi

# SH-118 / E-V1-5: the full P-1.1 corpus (`examples test lib`, every `.ct`)
# must draw no B diagnostic from `ct check --types`. The skip table
# (test/ast/p118_skip.tsv) holds only negative fixtures, diagnostic demos and
# the pre-B p32 baseline probes; a legal fixture is never skipped, and a stale
# row fails. `--selftest` re-injects a known B diagnostic, so the judgement
# cannot silently stop detecting one.
sh test/ast/p118_fp_all.sh "$work/ct-ast" >"$work/p118fp.out" 2>&1
if [ $? -eq 0 ]; then
    ok "SH-118 E-V1-5 fp-all (0 B diagnostics over examples test lib)"
else
    bad "SH-118 E-V1-5 fp-all" "$(sed -n '1,14p' "$work/p118fp.out")"
fi
sh test/ast/p118_fp_all.sh "$work/ct-ast" --selftest >"$work/p118fpst.out" 2>&1
if [ $? -eq 0 ]; then
    ok "SH-118 E-V1-5 fp-all negative (injected B diagnostic turns red)"
else
    bad "SH-118 E-V1-5 fp-all negative" "$(sed -n '1,8p' "$work/p118fpst.out")"
fi

sh test/ast/p69_unitgraph.sh "$work/ct-ast" >"$work/p69ug.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-69-R1 unitgraph (multi-unit check, no artifacts)"
else
    bad "PH-69-R1 unitgraph" "$(sed -n '1,10p' "$work/p69ug.out")"
fi

sh test/ast/p69_traits.sh "$work/ct-ast" >"$work/p69tr.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-69-R3 traits (single + ambiguous dispatch)"
else
    bad "PH-69-R3 traits" "$(sed -n '1,8p' "$work/p69tr.out")"
fi

sh test/ast/p69_calls.sh "$work/ct-ast" >"$work/p69calls.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-69-R2 calls (fnptr prototype)"
else
    bad "PH-69-R2 calls" "$(sed -n '1,8p' "$work/p69calls.out")"
fi

sh test/ast/p69_containers.sh "$work/ct-ast" >"$work/p69ct.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-69-R4 containers (builtin container args)"
else
    bad "PH-69-R4 containers" "$(sed -n '1,8p' "$work/p69ct.out")"
fi

sh test/ast/p70_flow.sh "$work/ct-ast" >"$work/p70f.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-70-R1 flow (break/continue context)"
else
    bad "PH-70-R1 flow" "$(sed -n '1,8p' "$work/p70f.out")"
fi

sh test/ast/p70_switch.sh "$work/ct-ast" >"$work/p70s.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-70-R3 switch (duplicate case)"
else
    bad "PH-70-R3 switch" "$(sed -n '1,8p' "$work/p70s.out")"
fi

sh test/ast/p70_unreach.sh "$work/ct-ast" >"$work/p70u.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-70-R3 unreachable (after jump)"
else
    bad "PH-70-R3 unreachable" "$(sed -n '1,8p' "$work/p70u.out")"
fi

sh test/ast/p70_return.sh "$work/ct-ast" >"$work/p70r.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-70-R2 return (missing return)"
else
    bad "PH-70-R2 return" "$(sed -n '1,8p' "$work/p70r.out")"
fi

sh test/ast/p70_definite.sh "$work/ct-ast" >"$work/p70d.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-70-R2 definite (return + uninit)"
else
    bad "PH-70-R2 definite" "$(sed -n '1,8p' "$work/p70d.out")"
fi

sh test/ast/p70_uninit.sh "$work/ct-ast" >"$work/p70i.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-70-R2 uninit (uninitialized read)"
else
    bad "PH-70-R2 uninit" "$(sed -n '1,8p' "$work/p70i.out")"
fi

sh test/ast/p73_abi.sh "$work/ct-ast" >"$work/p73abi.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-73-R2 abi (duplicate struct refused)"
else
    bad "PH-73-R2 abi" "$(sed -n '1,8p' "$work/p73abi.out")"
fi

# v1-PH-4 S4: the trait-method C ABI adapter (`--lib`): A/B fixtures, the
# ABI-pub reuse, a cross-unit definition, and the D-055 D8 negative set. The
# probe compiles, links and runs each C consumer against the archive.
sh test/ast/abi_adapter.sh "$work/ct-ast" >"$work/abiadapter.out" 2>&1
if [ $? -eq 0 ]; then
    ok "v1-PH-4 S4 abi adapter (A/B, pub, cross-unit, negatives)"
else
    bad "v1-PH-4 S4 abi adapter" "$(tail -n 8 "$work/abiadapter.out" | tr '\n' ' ')"
fi

sh test/ast/p73_docs.sh "$work/ct-ast" >"$work/p73docs.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-73-R3 docs (field visibility)"
else
    bad "PH-73-R3 docs" "$(sed -n '1,8p' "$work/p73docs.out")"
fi

sh test/ast/p74_model.sh "$work/ct-ast" >"$work/p74m.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-74-R1/R2 model (J11 loc + entry unit)"
else
    bad "PH-74-R1/R2 model" "$(sed -n '1,8p' "$work/p74m.out")"
fi

sh test/ast/p76_chain.sh "$work/ct-ast" >"$work/p76c.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-76 chain (\$name materialise)"
else
    bad "PH-76 chain" "$(sed -n '1,8p' "$work/p76c.out")"
fi

# PH-77 (post-pin): package identity without a built-in pin table. S1 bare-name
# refusal, S2 output shape, S3 legacy-lock refusal; S0/S4 are documentation
# contracts. p77_external is offline now: it proves the no-pin contract with a
# local index fixture, so no probe here depends on the network.
sh test/ast/p77_bare.sh "$work/ct-ast" >"$work/p77bare.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-77-S1 bare (no pin table, qualified names)"
else
    bad "PH-77-S1 bare" "$(sed -n '1,8p' "$work/p77bare.out")"
fi
sh test/ast/p77_output.sh "$work/ct-ast" >"$work/p77out.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-77-S2 output (url@version, tag, spec)"
else
    bad "PH-77-S2 output" "$(sed -n '1,8p' "$work/p77out.out")"
fi
sh test/ast/p77_migrate.sh "$work/ct-ast" >"$work/p77mig.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-77-S3 migrate (std/std refused, no rewrite)"
else
    bad "PH-77-S3 migrate" "$(sed -n '1,8p' "$work/p77mig.out")"
fi
sh test/ast/p77_docs.sh >"$work/p77doc.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-77-S0 docs (identity + no-pin contract)"
else
    bad "PH-77-S0 docs" "$(sed -n '1,8p' "$work/p77doc.out")"
fi
sh test/ast/p77_install.sh "$work/ct-ast" >"$work/p77inst.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-77-S4 install (documented command runs)"
else
    bad "PH-77-S4 install" "$(sed -n '1,8p' "$work/p77inst.out")"
fi
sh test/ast/p77_external.sh "$work/ct-ast" >"$work/p77ext.out" 2>"$work/p77ext.err"
p77ext=$?
case "$p77ext" in
    0)  ok "PH-77-S5 external (offline no-pin refusal + index row)" ;;
    77) skip "PH-77-S5 external" "$(sed -n '1p' "$work/p77ext.err")" ;;
    *)  bad "PH-77-S5 external" "$(sed -n '1,8p' "$work/p77ext.out")" ;;
esac

# CI-9: a git server that accepts the TCP connection but never answers must not
# hang `ct get` (and therefore this gate). Skips (77) where `timeout` is absent.
bash test/ast/p77_net_timeout.sh "$work/ct-ast" >"$work/p77net.out" 2>"$work/p77net.err"
p77net=$?
case "$p77net" in
    0)  ok "CI-9 net-timeout (stalled git server fails bounded)" ;;
    77) skip "CI-9 net-timeout" "$(sed -n '1p' "$work/p77net.err")" ;;
    *)  bad "CI-9 net-timeout" "$(sed -n '1,8p' "$work/p77net.out")" ;;
esac

# PKG-23: `ct get` git failures are diagnosable (network/proxy, auth, remote
# tag/object, corrupt cache) and `--refresh` rebuilds a damaged checkout. The
# probe is offline: local repositories, a closed loopback port and a git test
# double.
sh test/ast/pkg23_git_diag.sh "$work/ct-ast" >"$work/pkg23.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PKG-23 git diagnostics (fetch/checkout/refresh)"
else
    bad "PKG-23 git diagnostics" "$(sed -n '1,10p' "$work/pkg23.out")"
fi

# Phase 78: ref / out parameters (S2a free functions, S2b methods/traits,
# S2c types and docs). The probes build their own fixtures; they run from a temp
# dir and link the repo's lib/core so the built-in Vec/Map shapes resolve.
sh test/ast/p78_basic.sh "$work/ct-ast" >"$work/p78basic.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-78-S2a basic (E78-1…5 ref/out free functions)"
else
    bad "PH-78-S2a basic" "$(sed -n '1,10p' "$work/p78basic.out")"
fi

sh test/ast/p78_method.sh "$work/ct-ast" >"$work/p78method.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-78-S2b method (E78-6 methods/trait/default/inherent)"
else
    bad "PH-78-S2b method" "$(sed -n '1,10p' "$work/p78method.out")"
fi

sh test/ast/p78_types.sh "$work/ct-ast" >"$work/p78types.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-78-S2c types (base-type negatives, shapes, semantics)"
else
    bad "PH-78-S2c types" "$(sed -n '1,10p' "$work/p78types.out")"
fi

sh test/ast/p78_docs.sh >"$work/p78docs.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-78-S2c docs (spec + tutorial)"
else
    bad "PH-78-S2c docs" "$(sed -n '1,10p' "$work/p78docs.out")"
fi

# Phase 79: slices (S3). `p79_basic` covers construction, the checked place,
# get, const, placement negatives, the T a[] warning, and the SH-99/100/101
# regression probes; the four stage probes keep S3b–S3e independently
# verifiable (TEST-24).
sh test/ast/p79_basic.sh "$work/ct-ast" >"$work/p79basic.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-79-S3 slices (E79-1…5 T[], place, get, const, migration)"
else
    bad "PH-79-S3 slices" "$(sed -n '1,10p' "$work/p79basic.out")"
fi

sh test/ast/p79_index.sh "$work/ct-ast" >"$work/p79index.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-79-S3b index (E79-3/4 checked place, trap, get, const)"
else
    bad "PH-79-S3b index" "$(sed -n '1,10p' "$work/p79index.out")"
fi

sh test/ast/p79_places.sh "$work/ct-ast" >"$work/p79places.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-79-S3c places (E79-5 whitelist, E79-6 escape lint)"
else
    bad "PH-79-S3c places" "$(sed -n '1,10p' "$work/p79places.out")"
fi

sh test/ast/p79_migrate.sh "$work/ct-ast" >"$work/p79migrate.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-79-S3d migrate (E79-1 T a[] warnings, inferred array)"
else
    bad "PH-79-S3d migrate" "$(sed -n '1,10p' "$work/p79migrate.out")"
fi

sh test/ast/p79_docs.sh >"$work/p79docs.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-79-S3e docs (spec 4.69 + package-guide 7.6)"
else
    bad "PH-79-S3e docs" "$(sed -n '1,10p' "$work/p79docs.out")"
fi

# SH-110 / SH-73: a method-call result is a legal next-hop receiver once it is
# materialised. The probe pins the three forms, one evaluation per hop,
# left-to-right order, and the forms that stay refused (compound literal,
# function pointer, array).
sh test/ast/p110_dispatch_chain.sh "$work/ct-ast" >"$work/p110chain.out" 2>&1
if [ $? -eq 0 ]; then
    ok "SH-110 dispatch chain (three forms, evaluation order, negatives)"
else
    bad "SH-110 dispatch chain" "$(sed -n '1,10p' "$work/p110chain.out")"
fi

# LANG-61 / v1-PH-7: a pointer-typed temporary receiver is materialised once at
# the statement head (`T * __ct_tmpN = <receiver>;`) in an argument, an `if`
# condition and a two-level hop; value receivers, `&f()`, `f().field` and a
# receiver to the right of an unmaterialised side effect keep E-LOWER-001.
sh test/ast/p161_ptrtmp.sh "$work/ct-ast" >"$work/p161ptrtmp.out" 2>&1
if [ $? -eq 0 ]; then
    ok "LANG-61 pointer temporary receiver (three forms, negatives, once per hop)"
else
    bad "LANG-61 pointer temporary receiver" "$(sed -n '1,12p' "$work/p161ptrtmp.out")"
fi

# SH-111: the lowering invariants the emitter may assume, asserted before the
# first byte. Five positive classes (return / break / continue / errdefer /
# receiver chain) plus one injected AST fault per mechanical rule I1-I4.
sh test/ast/p111_invariants.sh "$work/ct-ast" >"$work/p111inv.out" 2>&1
if [ $? -eq 0 ]; then
    ok "SH-111 lowering invariants (I1-I4, five positive classes, six negatives)"
else
    bad "SH-111 lowering invariants" "$(sed -n '1,12p' "$work/p111inv.out")"
fi

# LANG-25: the stable diagnostic-code registry. `--diag-codes` appends the
# code to text; JSON carries it in every record; the probe exercises parse /
# driver / lower / type / trait / name / mem / lang and text/JSON agreement.
sh test/ast/p_lang25.sh "$work/ct-ast" >"$work/plang25.out" 2>&1
if [ $? -eq 0 ]; then
    ok "LANG-25 diagnostic codes (registry, text, JSON, agreement)"
else
    bad "LANG-25 diagnostic codes" "$(sed -n '1,12p' "$work/plang25.out")"
fi

# F19a / SEC-21 + SEC-22: source-semantics and codegen fail-closed probes.
sh test/ast/p_sec19a.sh "$work/ct-ast" >"$work/psec19a.out" 2>&1
if [ $? -eq 0 ]; then
    ok "F19a source validation (NUL, comments, literals, reserved names)"
else
    bad "F19a source validation" "$(sed -n '1,12p' "$work/psec19a.out")"
fi

# SEC-22 (v1.2 plan B): the generated-C name registry. Every declaration-name
# introduction point rejects the GNU spellings, the reserved family warns, and
# two source names on one C name are E-PARSE-022 in one unit or across units.
sh test/ast/p_sec22.sh "$work/ct-ast" >"$work/psec22.out" 2>&1
if [ $? -eq 0 ]; then
    ok "SEC-22 generated-C name robustness (E-PARSE-021/022, W-NAME-002)"
else
    bad "SEC-22 generated-C name robustness" "$(sed -n '1,12p' "$work/psec22.out")"
fi

# LANG-45 S1a: a method call in an aggregate initializer is refused with
# E-TYPE-002 until the structured path lands; method-free forms keep working.
sh test/ast/p_lang45.sh "$work/ct-ast" >"$work/plang45.out" 2>&1
if [ $? -eq 0 ]; then
    ok "LANG-45 S1a aggregate initializer fail-closed"
else
    bad "LANG-45 S1a aggregate initializer fail-closed" "$(sed -n '1,12p' "$work/plang45.out")"
fi

# SH-61: form 5 (`Trait::method(recv, ...)`) must honour the trait method's
# variadic flag; a non-variadic form 5 still reports arity.
sh test/ast/sh61_form5.sh "$work/ct-ast" >"$work/p61form5.out" 2>&1
if [ $? -eq 0 ]; then
    ok "SH-61 form 5 variadic arity (variadic accepted, fixed rejected)"
else
    bad "SH-61 form 5 variadic arity" "$(sed -n '1,10p' "$work/p61form5.out")"
fi

# SH-108: a multi-dimensional array parameter's empty first dimension
# (`char x[][MAX]`) is legal C, not the deprecated `T a[]` slice spelling. A
# genuine single-dimension `int a[]` still warns, and ct-ast's own
# `--check-level=warn` run has 0 hits.
sh test/ast/p108_multidim_param.sh "$work/ct-ast" >"$work/p108multi.out" 2>&1
if [ $? -eq 0 ]; then
    ok "SH-108 multidim parameter is not T a[] (single-dim still warns)"
else
    bad "SH-108 multidim parameter" "$(sed -n '1,10p' "$work/p108multi.out")"
fi

# SH-114: a generic function template must be defined before its first
# instantiation (direction B). Both source orders are pinned; the forward use
# gets a dedicated diagnostic instead of "use of an undeclared variable".
sh test/ast/p114_generic_order.sh "$work/ct-ast" >"$work/p114order.out" 2>&1
if [ $? -eq 0 ]; then
    ok "SH-114 generic template order (both orders, dedicated diagnostic)"
else
    bad "SH-114 generic template order" "$(sed -n '1,10p' "$work/p114order.out")"
fi

# Phase 80: `String` / `Str` (S5a, D-013). Four behavioural probes keep the
# stage tasks independently verifiable (layout/refcount, literals, methods,
# C boundary), plus the migration/coexistence probe and the docs probe.
p80_probe() {
    tag=$1; label=$2
    shift 2
    if sh "$@" >"$work/p80$tag.out" 2>&1; then
        ok "$label"
    else
        bad "$label" "$(sed -n '1,10p' "$work/p80$tag.out")"
    fi
}
p80_probe layout "PH-80-S5a-1 layout (E80-1: 16-byte handle, 8-byte header, immortal, refcount trace)" \
    test/ast/p80_layout.sh "$work/ct-ast"
p80_probe literal "PH-80-S5a-2 literal (E80-2: L1 immortal, Str borrow, UTF-16 factories)" \
    test/ast/p80_literal.sh "$work/ct-ast"
p80_probe methods "PH-80-S5a-3 methods (E80-3/4/6: codepoint/byte API, U16 JS core, read-only s[i])" \
    test/ast/p80_methods.sh "$work/ct-ast"
p80_probe cstr "PH-80-S5a-4 cstr (E80-5: .data read-only, cstr() NUL, printf negative)" \
    test/ast/p80_cstr.sh "$work/ct-ast"
p80_probe migrate "PH-80-S5a/S5b migrate (E80-7: legacy deletion, consumer migration)" \
    test/ast/p80_migrate.sh "$work/ct-ast"
p80_probe docs "PH-80-S5b-2 docs (E80-8: spec 4.70, README, roadmap, card 7)" \
    test/ast/p80_docs.sh
p80_probe retain "PH-80-SH-102 retain (D-013 §3 automatic retain trace, ASan/UBSan, escapes)" \
    test/ast/p80_retain.sh "$work/ct-ast"

# LANG-47: `Str.ptr` is `const char *` (CQ-11). The borrowed view must not keep
# a writable alias: the emitted struct, the `ct_str_view` prototype and a `Str`
# literal's cast are all checked, plus the unchanged 16-byte layout.
if sh test/ast/lang47_str_const.sh "$work/ct-ast" >"$work/lang47.out" 2>&1; then
    ok "LANG-47 Str.ptr const ABI (String.ptr mutable, 16-byte layout)"
else
    bad "LANG-47 Str.ptr const ABI" "$(sed -n '1,10p' "$work/lang47.out")"
fi

# SH-120: the four-unit string split, the eight-slot built-in layer, on-demand
# liveness, the canonical `core::utf16::U16String` spelling and the
# one-main-type lint (including its two-main-type negative).
if bash test/ast/sh120_split.sh "$work/ct-ast" >"$work/sh120.out" 2>&1; then
    ok "SH-120 Str/String/U16 split (four units, eight slots, DAG, liveness, U16 namespace)"
else
    bad "SH-120 Str/String/U16 split" "$(sed -n '1,14p' "$work/sh120.out")"
fi

# SH-106: the borrowed `Str` view escape lint (the E79-6 `slice escape`
# counterpart for `String` / `Str`). The probe pins the two escape shapes, the
# local-binding propagation, `ct check`'s error severity and the six silent
# shapes (immortal literal, owner in scope, parameter, field, immortal owning
# local, `ct: allow-escape`).
if sh test/ast/p106_str_escape.sh "$work/ct-ast" >"$work/p106escape.out" 2>&1; then
    ok "SH-106 Str view escape (local / temporary owner, ct check severity, safe shapes)"
else
    bad "SH-106 Str view escape" "$(sed -n '1,14p' "$work/p106escape.out")"
fi

# Phase 81 / LANG-24: `Box<T>` / `new` (S1) plus the deprecated `box<T>` alias.
# new's named-struct boundary, static-type release, the borrowed at() view,
# the author-owned cycle, the negatives and the doc/version sync.
if sh test/ast/p81_box.sh "$work/ct-ast" >"$work/p81box.out" 2>&1; then
    ok "PH-81-S1 Box<T>/new (E81-1…6: layout, new, release, at(), cycle, alias, docs)"
else
    bad "PH-81-S1 Box<T>/new" "$(sed -n '1,14p' "$work/p81box.out")"
fi

# LANG-67 M2: Rc<T> source-spelling alias for Box<T> (same layout/symbols/ABI).
if sh test/ast/lang67_rc_alias.sh "$work/ct-ast" >"$work/lang67rc.out" 2>&1; then
    ok "LANG-67-M2 Rc<T> alias (A67-2/3/4/5/6)"
else
    bad "LANG-67-M2 Rc<T> alias" "$(sed -n '1,14p' "$work/lang67rc.out")"
fi

# LANG-72: `?` error edge owns one reference; value-context host Drop and
# field-host move/zero are covered, plus ASan/UBSan (M2 REV addendum).
if bash test/ast/lang72_try_owning.sh "$work/ct-ast" >"$work/lang72try.out" 2>&1; then
    ok "LANG-72 try owning payload (A1/A2/A4/A5)"
else
    bad "LANG-72 try owning payload" "$(sed -n '1,16p' "$work/lang72try.out")"
fi

# LANG-27: `Vec` / `Map` fields join the automatic Drop glue (container
# cascade). The probe pins the generated release shape, the explicit-impl and
# no-`use Drop` negatives, the build-mode instance-visibility guard, the
# zero-handle / out-of-range runtime traces, and the ASan/UBSan + leak check.
if sh test/ast/p_lang27_cascade.sh "$work/ct-ast" >"$work/p27cascade.out" 2>&1; then
    ok "LANG-27 container cascade (glue shape, negatives, runtime, ASan/UBSan, leaks)"
else
    bad "LANG-27 container cascade" "$(sed -n '1,14p' "$work/p27cascade.out")"
fi

# v1.4.1 (JSON P-4) Ct-side ownership fixes. Each probe owns one issue: it
# pins the generated shape, the fixture's runtime trace, the leak checker and
# (where the fix touches them) the neighbouring ownership regressions.
if sh test/ast/sh143_return_move.sh "$work/ct-ast" >"$work/sh143.out" 2>"$work/sh143.err"; then
    ok "SH-143 return-local-container move (D-056: shape, 0 live, leaks, cascade)"
else
    bad "SH-143 return-local-container move" "$(cat "$work/sh143.out" "$work/sh143.err" | tail -n 8 | tr '\n' ' ')"
fi
if sh test/ast/sh144_ptr_field_release.sh "$work/ct-ast" >"$work/sh144.out" 2>"$work/sh144.err"; then
    ok "SH-144 pointer/field overwrite release (sold shape, zero/self safe, leaks)"
else
    bad "SH-144 pointer/field overwrite release" "$(cat "$work/sh144.out" "$work/sh144.err" | tail -n 8 | tr '\n' ' ')"
fi
if sh test/ast/sh147_str_rvalue_receiver.sh "$work/ct-ast" >"$work/sh147.out" 2>"$work/sh147.err"; then
    ok "SH-147 Str-return rvalue receiver (four return types, shape, 0 leaks)"
else
    bad "SH-147 Str-return rvalue receiver" "$(cat "$work/sh147.out" "$work/sh147.err" | tail -n 8 | tr '\n' ' ')"
fi
if sh test/ast/sh145_adt_field_drop.sh "$work/ct-ast" >"$work/sh145.out" 2>"$work/sh145.err"; then
    ok "SH-145 use-Drop ADT field cascade (shape, explicit/no-Drop negatives, leaks)"
else
    bad "SH-145 use-Drop ADT field cascade" "$(cat "$work/sh145.out" "$work/sh145.err" | tail -n 8 | tr '\n' ' ')"
fi
if sh test/ast/sh156_struct_value_drop.sh "$work/ct-ast" >"$work/sh156.out" 2>"$work/sh156.err"; then
    ok "SH-156 local use-Drop struct auto-drop (field glue, move, 0 live, ASan)"
else
    bad "SH-156 local use-Drop struct auto-drop" "$(cat "$work/sh156.out" "$work/sh156.err" | tail -n 8 | tr '\n' ' ')"
fi
if sh test/ast/sh151_result_byvalue.sh "$work/ct-ast" >"$work/sh151.out" 2>"$work/sh151.err"; then
    ok "SH-151 Result static-generic by-value payload (four payloads, shape, 0 leaks)"
else
    bad "SH-151 Result static-generic by-value payload" "$(cat "$work/sh151.out" "$work/sh151.err" | tail -n 8 | tr '\n' ' ')"
fi
if sh test/ast/test35_result_local_release.sh "$work/ct-ast" >"$work/test35.out" 2>"$work/test35.err"; then
    ok "TEST-35 Result local release survives a scalar compound argument (shape, 0 live, ASan)"
else
    bad "TEST-35 Result local release" "$(cat "$work/test35.out" "$work/test35.err" | tail -n 10 | tr '\n' ' ')"
fi
# SH-182 P1 (inherent impl): an N_METHOD node is pre-registered before its body
# is parsed, so a method can call itself via `self->name()`. The probe builds and
# runs a self-recursive inherent method and keeps the local-receiver workaround
# pinned (no regression). Trait self-recursion is a separate batch.
if sh test/ast/sh182_inherent_selfrec.sh "$work/ct-ast" >"$work/sh182.out" 2>"$work/sh182.err"; then
    ok "SH-182 inherent self-recursion (build, run, local-receiver unchanged)"
else
    bad "SH-182 inherent self-recursion" "$(cat "$work/sh182.out" "$work/sh182.err" | tail -n 8 | tr '\n' ' ')"
fi
# SH-182 P3: a static method call that returns a pointer is an inline-legal
# receiver; the hoist pass materialises it once into a `_ct_tmpN` local (the
# v1-PH-7 argument-position shape extended to receivers). Template spellings
# (`<`) keep the old refusal so generic results never leak a free parameter.
if sh test/ast/sh181_tmp_outside.sh "$work/ct-ast" >"$work/sh181w.out" 2>&1; then
    ok "$(cat "$work/sh181w.out") (wrapper choke point)"
else
    bad "sh181 wrapper guard" "$(tail -3 "$work/sh181w.out" | tr '\n' ' ')"
fi
if sh test/ast/sh182_static_recv.sh "$work/ct-ast" >"$work/sh182p3.out" 2>"$work/sh182p3.err"; then
    ok "SH-182 static-call receiver materialised (single eval, runs)"
else
    bad "SH-182 static-call receiver" "$(cat "$work/sh182p3.out" "$work/sh182p3.err" | tail -n 8 | tr '\n' ' ')"
fi
# SH-169: `compile_unit` returns -1 for OOM / the warning cap / an
# over-TEXT_LIMIT path; `run` only tested ==1 and ==2, so it fell into `emit`
# with `prog == -1` (and `out == NULL` under `ct check`) and truncated the `-o`
# product before dying on `arena->node(-1)`. The probe drives the -1 with a
# >TEXT_LIMIT basename on both output shapes, keeps rc==1/rc==2 and the normal
# paths pinned, and checks that `-o` is left byte-identical.
if sh test/ast/sh169_driver_negative_rc.sh "$work/ct-ast" >"$work/sh169.out" 2>"$work/sh169.err"; then
    ok "SH-169 Driver::run rc<0 (long-path -1, no -o truncation, rc 1/2, normal paths)"
else
    bad "SH-169 Driver::run rc<0" "$(cat "$work/sh169.out" "$work/sh169.err" | tail -n 8 | tr '\n' ' ')"
fi

# Phase 82: leak guards (S82a–S82d, D-012). `leaks` warn/error, the direct
# `Box<X>` field cycle (depth 3, dedup), its allow-cycle suppression/negatives,
# and the written contract + version sync.
p82_probe() {
    tag=$1; label=$2
    shift 2
    if sh "$@" >"$work/p82$tag.out" 2>&1; then
        ok "$label"
    else
        bad "$label" "$(sed -n '1,12p' "$work/p82$tag.out")"
    fi
}
p82_probe config "PH-82-S82a leaks config (E82-1/2: warn/error, compile/build, JSON, c-boundary)" \
    test/ast/p82_config.sh "$work/ct-ast"
p82_probe cycle "PH-82-S82b direct cycle (E82-3/6: self/2/3-edge, depth 3, dedup, wording)" \
    test/ast/p82_cycle.sh "$work/ct-ast"
p82_probe allow "PH-82-S82c allow-cycle (E82-5: same-line marker, check note, error build)" \
    test/ast/p82_allow.sh "$work/ct-ast"
p82_probe errors "PH-82-S82c negatives (E82-4: Vec/generic/iface/typedef/indirect, corpus clean)" \
    test/ast/p82_errors.sh "$work/ct-ast"
p82_probe docs "PH-82-S82d docs (E82-6/7/8: spec 4.72, package-guide, patterns 5, v0.82.0)" \
    test/ast/p82_docs.sh "$work/ct-ast"

# SH-128 FR-13: the fixed cycle-graph window and the `own` ledger must report
# their caps instead of truncating silently. A normal graph keeps the old
# wording; the window/degree overflows are diagnostics (warning by default,
# error under `ct check` / `leaks = error`), and the own overflow names the fix.
if sh test/ast/p128_capacity.sh "$work/ct-ast" >"$work/p128cap.out" 2>&1; then
    ok "SH-128 FR-13 capacity (cycle row/degree windows, own ledger, normal graph unchanged)"
else
    bad "SH-128 FR-13 capacity" "$(sed -n '1,14p' "$work/p128cap.out")"
fi

# SH-129: the node pool used to allocate MAX_NODES (~24 MiB) on the first
# `grow_nodes`, even for a one-line program. The probe pins small-input peak
# RSS and keeps `CT_ARENA_INIT` as the documented override.
if sh test/ast/p129_arena.sh "$work/ct-ast" >"$work/p129arena.out" 2>&1; then
    ok "SH-129 small-input arena RSS ($(grep -c '^ok ' "$work/p129arena.out") readings)"
else
    bad "SH-129 small-input arena" "$(sed -n '1,14p' "$work/p129arena.out")"
fi

# SH-128 FR-12: the frontend/backend direction ledger is a ratchet. The probe
# re-derives the import graph: parse units may only reach Memory (budget 26
# after the two dead imports are removed), other frontend->backend lines must
# be the documented build-driver seam or carry an SH-128 marker, and
# backend->frontend may not exceed its 178-line budget.
if sh test/ast/p128_layering.sh >"$work/p128lay.out" 2>&1; then
    ok "SH-128 FR-12 layering (parse->Memory budget, driver seam, backend->frontend ratchet)"
else
    bad "SH-128 FR-12 layering" "$(sed -n '1,14p' "$work/p128lay.out")"
fi

# SH-209 DG-10: lir takes the parser's CallTemps rows through the lower
# config/entry, not through `import grammar::Parser`. The probe also pins
# `lir/module.toml` deps against the imports its units actually write.
if sh test/ast/p209_lir_deps.sh >"$work/p209deps.out" 2>&1; then
    ok "SH-209 DG-10 lir deps (no lir->grammar import; module.toml matches imports)"
else
    bad "SH-209 DG-10 lir deps" "$(sed -n '1,14p' "$work/p209deps.out")"
fi

# SH-209 DG-09: the string pool is an instance. `ast/StrPool.type.ct` used to
# hide its state behind a zero-field `StrPoolNs` (invisible to the naming gate's
# `ns_behavior=0`, pinned as source-audit H3). The probe pins the shape (no
# namespace, no `g_*` data global, the four entries are `impl StrPool`
# instance methods), the behaviour and the emitted pool unit.
if sh test/ast/p209_strpool_instance.sh "$work/ct-ast" >"$work/p209strpool.out" 2>&1; then
    ok "SH-209 DG-09 string pool instance (no StrPoolNs, no pool data global)"
else
    bad "SH-209 DG-09 string pool instance" "$(sed -n '1,14p' "$work/p209strpool.out")"
fi

# SH-209 DG-09 (2nd slice, D-116 A'): the run-scoped scratch pool is an
# instance. `source/Sh.h.ct` used to hide it behind a zero-field `ScratchNs`;
# the probe pins the shape (one impl block, instance methods including the
# private helpers, `get()` the only static) and the behaviour (#line anchoring
# runs through the pool).
if sh test/ast/p209_scratch_instance.sh "$work/ct-ast" >"$work/p209scratch.out" 2>&1; then
    ok "SH-209 DG-09b scratch pool instance (instance methods, no ScratchNs)"
else
    bad "SH-209 DG-09b scratch pool instance" "$(sed -n '1,14p' "$work/p209scratch.out")"
fi

# SH-209 DG-09 (3rd slice): the --lib ABI plan is an instance.
# `program/AbiPlan.type.ct` used to keep the rows in two file-scope globals
# behind a zero-field `AbiPlanNs`; the probe pins the shape and the ABI surface
# the plan drives (p39 r3/r8).
if sh test/ast/p209_abiplan_instance.sh "$work/ct-ast" >"$work/p209abiplan.out" 2>&1; then
    ok "SH-209 DG-09c ABI plan instance (instance methods, no AbiPlanNs)"
else
    bad "SH-209 DG-09c ABI plan instance" "$(sed -n '1,14p' "$work/p209abiplan.out")"
fi

# SH-209 DG-09 (4th slice): the LIR printer owns the range-initialiser cursor.
# `emit/LirPrint.type.ct` used to keep it in a file-scope `g_lir_range_k`; the
# probe pins the shape (no `g_*` data global, `int k` on `struct LirPrinter`,
# both ends reaching `self->p->k`) and the range behaviour (the range fixtures
# and `test/cases` stay byte-identical to the seed compiler).
if sh test/ast/p209_lirprint_instance.sh "$work/ct-ast" >"$work/p209lirprint.out" 2>&1; then
    ok "SH-209 DG-09d LirPrinter range cursor (instance field, no g_* global)"
else
    bad "SH-209 DG-09d LirPrinter range cursor" "$(sed -n '1,14p' "$work/p209lirprint.out")"
fi

# SH-209 DG-09 (5th slice): the slice-use flag is emitter state, not a file
# global. `emit/Emitter.h.ct` kept `static int *g_slice_used`; the probe pins
# the shape (no `g_*` file-scope data besides `g_emit`, `int *slice_used` on
# struct EmitModes, bind / writer-context injection / `_ct_slice_*` decision
# all reaching it) and the behaviour a slice programme needs (helpers printed
# and run, none without a slice, emitted C byte-identical to the seed
# compiler).
if sh test/ast/p209_emitbind_instance.sh "$work/ct-ast" >"$work/p209emitbind.out" 2>&1; then
    ok "SH-209 DG-09e slice-use flag on EmitModes (no g_slice_used global)"
else
    bad "SH-209 DG-09e slice-use flag on EmitModes" "$(sed -n '1,14p' "$work/p209emitbind.out")"
fi

# SH-209 DG-09 (6th slice, (a) 口径 per D-117): the `--deny-deprecated` run
# policy is `Diag` state, not a file global. `diag/Diag.h.ct` kept
# `static int g_deny_deprecated` (the one (a) value-shape definition left in
# the unit, the same family as `strict` / `leaks_error` / `codes`); the probe
# pins the shape (no file-scope data besides `g_diag`, `int deny_deprecated`
# on struct Diag, both readers gating on `self->deny_deprecated`, the setter
# writing `g_diag.deny_deprecated` from a `pub static` method) and the LANG-63
# behaviour (default warning / denied error for build and compile, JSON and
# `--diag-codes` records, ordinary warnings untouched, `ct check` unchanged,
# clean programmes byte-identical to the seed compiler).
if sh test/ast/p209_denydep_instance.sh "$work/ct-ast" >"$work/p209denydep.out" 2>&1; then
    ok "SH-209 DG-09f deny_deprecated on Diag (no g_deny_deprecated global)"
else
    bad "SH-209 DG-09f deny_deprecated on Diag" "$(sed -n '1,16p' "$work/p209denydep.out")"
fi

# SH-209 DG-09g: the ParseUnit session state (`g_pe_inited` + the `#c-name`
# scratch four) moved onto `PuCfg` in the singleton-instance shape of battle
# `sh209-dg09-ab` (B): the instance is `PuCfg::get()`'s function-local static,
# so the (a) rows go and no file-scope holding slot (and no (b) row) appears.
# The probe pins the shape (retired names only in comments, the file-scope set
# = the frozen (b) set, the four fields, the forward declaration + `get()`
# ahead of the pre-scan readers, every access through `PuCfg::get()`) and the
# `#c-name` behaviour the scratch feeds.
if sh test/ast/p209_pucfg_state.sh "$work/ct-ast" >"$work/p209pucfg.out" 2>&1; then
    ok "SH-209 DG-09g ParseUnit session state on PuCfg (no file-scope value, no new (b) row)"
else
    bad "SH-209 DG-09g ParseUnit session state on PuCfg" "$(sed -n '1,16p' "$work/p209pucfg.out")"
fi

# SH-209 DG-09h: the mem2 write-summary run tables (`mem2_args` / `mem2_calls`)
# moved onto `Mem2Writes` in the singleton-instance shape of battle
# `sh209-dg09-ab` (B): the instance is `Mem2Writes::get()`'s function-local
# static, so the two (a) rows go and no file-scope holding slot (and no (b)
# row) appears.  The probe pins the shape (retired names only in comments, no
# file-scope data, the two Vec fields next to `int unused`, `get()` ahead of
# `impl Mem2WritesNs`, the eight accesses through `Mem2Writes::get()`) and the
# mem2 write-summary behaviour the tables feed.
if sh test/ast/p209_mem2writes_state.sh "$work/ct-ast" >"$work/p209mem2.out" 2>&1; then
    ok "SH-209 DG-09h mem2 run tables on Mem2Writes (no file-scope value, no new (b) row)"
else
    bad "SH-209 DG-09h mem2 run tables on Mem2Writes" "$(sed -n '1,16p' "$work/p209mem2.out")"
fi

# SH-209 DG-09i: the intern pool state (the #c-name cursor and the four
# open-addressing table slots) moved onto `Intern` in the singleton-instance
# shape of battle `sh209-dg09-ab` (B): the instance is `Intern::get()`'s
# function-local static, so the five (a) rows go, no file-scope holding slot
# appears, and the (b) `g_ct_dir_cnames` table row stays put.  The probe pins
# the shape (retired names only in comments, six `Intern` fields, `get()`
# ahead of `ct_dir_cname_reset`, all accesses through `Intern::get()`, the
# public `InternNs` surface and the three free entries intact) and the #c-name
# behaviour those entries feed.
if sh test/ast/p209_intern_state.sh "$work/ct-ast" >"$work/p209intern.out" 2>&1; then
    ok "SH-209 DG-09i intern pool state on Intern (no file-scope value, no new (b) row)"
else
    bad "SH-209 DG-09i intern pool state on Intern" "$(sed -n '1,16p' "$work/p209intern.out")"
fi

# SH-209 DG-09 stage II: the EmitBoundary bound EntryWriter left the file
# scope.  `build/EmitBoundary.type.ct`'s D-117 (b) value `g_entry` is now a
# function-local `static` in a private static method on the existing
# `EmitBoundaryRun` companion, so the unit has no file-scope data and
# `--class b` drops 130 -> 129 with the register diff at 0.  The holder is
# not `EntryWriter::get()`: EntryWriter is pinned at 69 methods (type-cap,
# only-down), so the slice uses the equivalent function-scope holder allowed
# by its task and leaves the record's method face untouched.  The probe pins
# the shape, the DG-09 a/b/register numbers, the audit facts and the
# emit/entry behaviour fixtures.
if sh test/ast/p209_emitboundary_instance.sh "$work/ct-ast" >"$work/p209emitboundary.out" 2>&1; then
    ok "SH-209 DG-09 stage II EmitBoundary writer is function-scope (no g_entry file-scope value)"
else
    bad "SH-209 DG-09 stage II EmitBoundary writer is function-scope" "$(sed -n '1,16p' "$work/p209emitboundary.out")"
fi

# SH-209 DG-09 stage II: the StmtMatch host left the file scope.  The
# `grammar/StmtMatch.type.ct` (b) value `g_stmt_match` is now a function-local
# `static struct StmtMatchHost` in the existing `StmtMatchNs::host()`
# accessor (same signature, same cross-unit caller), so `--class b` drops
# 129 -> 128 with the register diff at 0.  The slice's other (b) value in the
# unit, `g_pat`, is left at file scope.  The probe pins the shape, the DG-09
# a/b/register numbers, the audit facts and the match statement/expression
# behaviour fixtures.
if sh test/ast/p209_stmtmatch_state.sh "$work/ct-ast" >"$work/p209stmtmatch.out" 2>&1; then
    ok "SH-209 DG-09 stage II StmtMatch host is function-scope (no g_stmt_match file-scope value)"
else
    bad "SH-209 DG-09 stage II StmtMatch host is function-scope" "$(sed -n '1,16p' "$work/p209stmtmatch.out")"
fi

# SH-209 DG-09 stage II: the TypeCheck session left the file scope.  The
# `semantics/TypeCheck.type.ct` (b) value `g_type` is now a function-local
# `static struct TypeCheck` in the existing `TypeCheck::type_get()` accessor
# (same signature, same cross-unit callers), so `--class b` drops 128 -> 127
# with the register diff at 0.  The unit had no other file-scope data and now
# scans to zero (a)/(b) rows.  The probe pins the shape, the DG-09
# a/b/register numbers, the audit facts and the type-pass behaviour fixtures.
if sh test/ast/p209_typecheck_state.sh "$work/ct-ast" >"$work/p209typecheck.out" 2>&1; then
    ok "SH-209 DG-09 stage II TypeCheck session is function-scope (no g_type file-scope value)"
else
    bad "SH-209 DG-09 stage II TypeCheck session is function-scope" "$(sed -n '1,16p' "$work/p209typecheck.out")"
fi

# SH-209 DG-09 stage II: the Arena session left the file scope.  The
# `ast/Arena.type.ct` (b) value `g_arena` is now a function-local
# `static struct Arena` in the existing `Arena::get()` accessor (same
# signature, same cross-unit callers), so `--class b` drops 127 -> 126 with
# the register diff at 0.  The unit had no other file-scope data and now
# scans to zero (a)/(b) rows.  The probe pins the shape, the DG-09
# a/b/register numbers, the audit facts and the arena behaviour fixtures.
if sh test/ast/p209_arena_state.sh "$work/ct-ast" >"$work/p209arena.out" 2>&1; then
    ok "SH-209 DG-09 stage II Arena session is function-scope (no g_arena file-scope value)"
else
    bad "SH-209 DG-09 stage II Arena session is function-scope" "$(sed -n '1,16p' "$work/p209arena.out")"
fi

# SH-209 DG-09 stage II: the LverNs1 session left the file scope.  The
# `lir/LirExpect.type.ct` (b) value `g_lver1_state` is now a function-local
# `static struct LverNs1` in the existing `LverNs1::get()` accessor (same
# signature, same cross-unit caller), so `--class b` drops 126 -> 125 with
# the register diff at 0.  The unit keeps its out-of-scope `g_lver2_view`
# owner view; the probe pins the shape, the DG-09 a/b/register numbers, the
# audit facts and the LIR verifier behaviour fixtures.
if sh test/ast/p209_lir_expect_state.sh "$work/ct-ast" >"$work/p209lirexpect.out" 2>&1; then
    ok "SH-209 DG-09 stage II LverNs1 session is function-scope (no g_lver1_state file-scope value)"
else
    bad "SH-209 DG-09 stage II LverNs1 session is function-scope" "$(sed -n '1,16p' "$work/p209lirexpect.out")"
fi

# SH-209 DG-09 stage II: the StmtDefer session left the file scope.  The
# `grammar/StmtDefer.type.ct` (b) value `g_stmt_defer` is now a function-local
# `static struct StmtDefer` in the existing `StmtDeferNs::host()` accessor
# (same signature, same cross-unit caller), so `--class b` drops 125 -> 124
# and `ns_stateful_types` drops 24 -> 23 with the register diff at 0.  The
# StmtDefer trait-vptr static initialiser is emitted into the function-local
# static through the same `emit_vptr_stmts` path as EmitBoundary/StmtMatch;
# the probe pins the shape, the DG-09 a/b/register numbers, the audit facts
# and the defer/errdefer behaviour fixtures.
if sh test/ast/p209_stmtdefer_state.sh "$work/ct-ast" >"$work/p209stmtdefer.out" 2>&1; then
    ok "SH-209 DG-09 stage II StmtDefer session is function-scope (no g_stmt_defer file-scope value)"
else
    bad "SH-209 DG-09 stage II StmtDefer session is function-scope" "$(sed -n '1,16p' "$work/p209stmtdefer.out")"
fi

# SH-209 DG-09 stage II: the StmtUninit host left the file scope.  The
# `grammar/StmtUninit.type.ct` (b) value `g_stmt_uninit` is now a function-local
# `static struct StmtUninitHost` in the existing `StmtUninitNs::host()`
# accessor (same signature, same cross-unit caller), so `--class b` drops
# 124 -> 123 and `ns_stateful_types` drops 23 -> 22 with the register diff at
# 0.  The trait-vptr static initialiser is emitted into the function-local
# static through the same `emit_vptr_stmts` path as EmitBoundary/StmtMatch;
# the probe pins the shape, the DG-09 a/b/register numbers, the audit facts
# and the uninitialised-variable behaviour fixtures.
if sh test/ast/p209_stmtuninit_state.sh "$work/ct-ast" >"$work/p209stmtuninit.out" 2>&1; then
    ok "SH-209 DG-09 stage II StmtUninit host is function-scope (no g_stmt_uninit file-scope value)"
else
    bad "SH-209 DG-09 stage II StmtUninit host is function-scope" "$(sed -n '1,16p' "$work/p209stmtuninit.out")"
fi

# SH-209 DG-09 stage II: the StmtControl host left the file scope.  The
# `grammar/StmtControl.type.ct` (b) value `g_stmt_control` is now a function-local
# `static struct StmtControlHost` in the existing `StmtControlNs::host()`
# accessor (same signature, same cross-unit caller), so `--class b` drops
# 123 -> 122 and `ns_stateful_types` drops 22 -> 21 with the register diff at
# 0.  The trait-vptr static initialiser is emitted into the function-local
# static through the same `emit_vptr_stmts` path as EmitBoundary/StmtMatch;
# the probe pins the shape, the DG-09 a/b/register numbers, the audit facts
# and the control-flow behaviour fixtures.
if sh test/ast/p209_stmtcontrol_state.sh "$work/ct-ast" >"$work/p209stmtcontrol.out" 2>&1; then
    ok "SH-209 DG-09 stage II StmtControl host is function-scope (no g_stmt_control file-scope value)"
else
    bad "SH-209 DG-09 stage II StmtControl host is function-scope" "$(sed -n '1,16p' "$work/p209stmtcontrol.out")"
fi

# SH-209 DG-09 stage II: the StmtLoop host left the file scope.  The
# `grammar/StmtLoop.type.ct` (b) value `g_stmt_loop` is now a function-local
# `static struct StmtLoopHost` in the existing `StmtLoopNs::host()`
# accessor (same signature, same cross-unit caller), so `--class b` drops
# 122 -> 121 and `ns_stateful_types` drops 21 -> 20 with the register diff at
# 0.  The trait-vptr static initialiser is emitted into the function-local
# static through the same `emit_vptr_stmts` path as EmitBoundary/StmtMatch;
# the probe pins the shape, the DG-09 a/b/register numbers, the audit facts
# and the loop/foreach/range behaviour fixtures.
if sh test/ast/p209_stmtloop_state.sh "$work/ct-ast" >"$work/p209stmtloop.out" 2>&1; then
    ok "SH-209 DG-09 stage II StmtLoop host is function-scope (no g_stmt_loop file-scope value)"
else
    bad "SH-209 DG-09 stage II StmtLoop host is function-scope" "$(sed -n '1,16p' "$work/p209stmtloop.out")"
fi

# SH-209 DG-09 stage II: the ExprClosure host left the file scope.  The
# `grammar/ExprClosure.type.ct` (b) value `g_expr_closure` is now a
# function-local `static struct ExprClosureHost` in the existing
# `ExprClosureHost::get()` accessor (same signature, same cross-unit caller),
# so `--class b` drops 121 -> 120 with the register diff at 0.  The trait-vptr
# static initialiser is emitted into the function-local static through the
# same `emit_vptr_stmts` path as EmitBoundary/StmtMatch; the probe pins the
# shape, the DG-09 a/b/register numbers, the audit facts and the closure
# behaviour fixtures.
if sh test/ast/p209_exprclosure_state.sh "$work/ct-ast" >"$work/p209exprclosure.out" 2>&1; then
    ok "SH-209 DG-09 stage II ExprClosure host is function-scope (no g_expr_closure file-scope value)"
else
    bad "SH-209 DG-09 stage II ExprClosure host is function-scope" "$(sed -n '1,16p' "$work/p209exprclosure.out")"
fi

# SH-209 DG-09 stage II: the ExprOptional host left the file scope.  The
# `grammar/ExprOptional.type.ct` (b) value `g_expr_optional` is now a
# function-local `static struct ExprOptionalHost` in the existing
# `ExprOptionalHost::get()` accessor (same signature, same cross-unit caller),
# so `--class b` drops 120 -> 119 with the register diff at 0.  The trait-vptr
# static initialiser is emitted into the function-local static through the
# same `emit_vptr_stmts` path as EmitBoundary/StmtMatch; the probe pins the
# shape, the DG-09 a/b/register numbers, the audit facts and the optional-chain
# behaviour fixtures.
if sh test/ast/p209_exproptional_state.sh "$work/ct-ast" >"$work/p209exproptional.out" 2>&1; then
    ok "SH-209 DG-09 stage II ExprOptional host is function-scope (no g_expr_optional file-scope value)"
else
    bad "SH-209 DG-09 stage II ExprOptional host is function-scope" "$(sed -n '1,16p' "$work/p209exproptional.out")"
fi

# SH-209 DG-09 stage II: the ExprCallCheck host left the file scope.  The
# `grammar/ExprCallCheck.type.ct` (b) value `g_expr_call_check` is now a
# function-local `static struct ExprCallCheck` in the existing
# `ExprCallCheck::get()` accessor (same signature, same cross-unit caller),
# so `--class b` drops 119 -> 118 with the register diff at 0.  The trait-vptr
# static initialiser is emitted into the function-local static through the
# same `emit_vptr_stmts` path as EmitBoundary/StmtMatch; the probe pins the
# shape, the DG-09 a/b/register numbers, the audit facts and the call /
# judgement / mutability behaviour fixtures.
if sh test/ast/p209_exprcallcheck_state.sh "$work/ct-ast" >"$work/p209exprcallcheck.out" 2>&1; then
    ok "SH-209 DG-09 stage II ExprCallCheck host is function-scope (no g_expr_call_check file-scope value)"
else
    bad "SH-209 DG-09 stage II ExprCallCheck host is function-scope" "$(sed -n '1,16p' "$work/p209exprcallcheck.out")"
fi

# SH-209 DG-09 stage II: the ExprInstantiateHost host left the file scope.  The
# `grammar/ExprInstantiate.type.ct` (b) value `g_expr_instantiate` is now a
# function-local `static struct ExprInstantiateHost` in the existing
# `ExprInstantiateHost::get()` accessor (same signature, same cross-unit
# caller), so `--class b` drops 118 -> 117 with the register diff at 0.  The
# type carries TWO trait impls, so both trait-vptr static initialisers are
# emitted into the function-local static through the same `emit_vptr_stmts`
# path as EmitBoundary/StmtMatch/ExprCallCheck; the probe pins the shape, the
# DG-09 a/b/register numbers, the audit facts and the generic instantiation
# behaviour fixtures.
if sh test/ast/p209_exprinstantiate_state.sh "$work/ct-ast" >"$work/p209exprinstantiate.out" 2>&1; then
    ok "SH-209 DG-09 stage II ExprInstantiateHost host is function-scope (no g_expr_instantiate file-scope value)"
else
    bad "SH-209 DG-09 stage II ExprInstantiateHost host is function-scope" "$(sed -n '1,16p' "$work/p209exprinstantiate.out")"
fi

# SH-209 DG-09 stage II: the ExprStaticTypeHost host left the file scope.  The
# `grammar/ExprStaticType.type.ct` (b) value `g_expr_static_type` is now a
# function-local `static struct ExprStaticTypeHost` in the existing
# `ExprStaticTypeNs::host()` accessor (same signature, same cross-unit caller),
# so `--class b` drops 117 -> 116 (and `ns_stateful_types` 20 -> 19, the
# namespace no longer reaches file-scope data) with the register diff at 0.
# The type carries THREE trait impls, so all three trait-vptr static
# initialisers are emitted into the function-local static through the same
# `emit_vptr_stmts` path as EmitBoundary/StmtMatch/ExprCallCheck/
# ExprInstantiateHost; the probe pins the shape, the DG-09 a/b/register
# numbers, the audit facts and the static-type / type-expression behaviour
# fixtures.
if sh test/ast/p209_exprstatictype_state.sh "$work/ct-ast" >"$work/p209exprstatictype.out" 2>&1; then
    ok "SH-209 DG-09 stage II ExprStaticTypeHost host is function-scope (no g_expr_static_type file-scope value)"
else
    bad "SH-209 DG-09 stage II ExprStaticTypeHost host is function-scope" "$(sed -n '1,16p' "$work/p209exprstatictype.out")"
fi

# SH-209 DG-09 stage II: the ExprSubscriptHost host left the file scope.  The
# `grammar/ExprSubscript.type.ct` (b) value `g_expr_subscript` is now a
# function-local `static struct ExprSubscriptHost` in the existing
# `ExprSubscriptNs::host()` accessor (same signature, same cross-unit caller),
# so `--class b` drops 116 -> 115 (and `ns_stateful_types` 19 -> 18, the
# namespace no longer reaches file-scope data) with the register diff at 0.
# The type carries ONE trait impl, so the trait-vptr static initialiser
# (`__grammar_exprsubscript_vptr`) is emitted into the function-local static
# through the same `emit_vptr_stmts` path as EmitBoundary/StmtMatch and the
# one/two/three-vptr stage II host slices; the probe pins the shape, the
# DG-09 a/b/register numbers, the audit facts and the user-type subscript /
# interface-index / builtin-container behaviour fixtures.
if sh test/ast/p209_exprsubscript_state.sh "$work/ct-ast" >"$work/p209exprsubscript.out" 2>&1; then
    ok "SH-209 DG-09 stage II ExprSubscriptHost host is function-scope (no g_expr_subscript file-scope value)"
else
    bad "SH-209 DG-09 stage II ExprSubscriptHost host is function-scope" "$(sed -n '1,16p' "$work/p209exprsubscript.out")"
fi

# SH-209 DG-09 stage II: the ExprTypeParseHost host left the file scope.  The
# `grammar/ExprTypeParse.type.ct` (b) value `g_expr_type_parse` is now a
# function-local `static struct ExprTypeParseHost` in the existing
# `ExprTypeParseNs::host()` accessor (same signature, same cross-unit caller),
# so `--class b` drops 115 -> 114 (and `ns_stateful_types` 18 -> 17, the
# namespace no longer reaches file-scope data) with the register diff at 0.
# The type carries ONE trait impl, so the trait-vptr static initialiser
# (`__grammar_exprtypeparse_vptr`) is emitted into the function-local static
# through the same `emit_vptr_stmts` path as EmitBoundary/StmtMatch and the
# one/two/three-vptr stage II host slices; the probe pins the shape, the
# DG-09 a/b/register numbers, the audit facts (including the one kept,
# out-of-scope `g_expr_inst_override` redirect) and the functor-sugar /
# fnptr / generic type-position / builtin-type / ref-out behaviour fixtures.
if sh test/ast/p209_exprtypeparse_state.sh "$work/ct-ast" >"$work/p209exprtypeparse.out" 2>&1; then
    ok "SH-209 DG-09 stage II ExprTypeParseHost host is function-scope (no g_expr_type_parse file-scope value)"
else
    bad "SH-209 DG-09 stage II ExprTypeParseHost host is function-scope" "$(sed -n '1,16p' "$work/p209exprtypeparse.out")"
fi

# SH-209 DG-09 stage II: the StmtSwitchHost host left the file scope.  The
# `grammar/StmtSwitch.type.ct` (b) value `g_stmt_switch` is now a
# function-local `static struct StmtSwitchHost` in the existing
# `StmtSwitchNs::host()` accessor (same signature, same cross-unit caller), so
# `--class b` drops 114 -> 113 (and `ns_stateful_types` 17 -> 16, the namespace
# no longer reaches file-scope data) with the register diff at 0.  The type
# carries ONE trait impl, so the trait-vptr static initialiser
# (`__grammar_stmtswitch_vptr`) is emitted into the function-local static
# through the same `emit_vptr_stmts` path as EmitBoundary/StmtMatch and the
# one/two/three-vptr stage II host slices; the probe pins the shape, the DG-09
# a/b/register numbers, the audit facts and the switch / case-range / label /
# goto behaviour fixtures.
if sh test/ast/p209_stmtswitch_state.sh "$work/ct-ast" >"$work/p209stmtswitch.out" 2>&1; then
    ok "SH-209 DG-09 stage II StmtSwitchHost host is function-scope (no g_stmt_switch file-scope value)"
else
    bad "SH-209 DG-09 stage II StmtSwitchHost host is function-scope" "$(sed -n '1,16p' "$work/p209stmtswitch.out")"
fi

# SH-209 DG-09 stage II: the Cache host left the file scope.  The
# `build/Cache.type.ct` (b) value `g_cache` is now a function-local
# `static struct Cache` in the existing `Cache::get()` factory (same
# signature, same cross-unit caller `main.ct:98`), so `--class b` drops
# 113 -> 112 with the register diff at 0.  The type carries ONE trait impl, so
# the trait-vptr static initialiser (`__build_cacheops_vptr`) is emitted into
# the function-local static through the same `emit_vptr_stmts` path as
# EmitBoundary/StmtMatch and the stage II host slices; the probe pins the
# shape, the DG-09 a/b/register numbers, the audit facts and the incremental
# cache behaviour fixtures (key spelling / reuse / long key / owned paths).
if sh test/ast/p209_cache_state.sh "$work/ct-ast" >"$work/p209cache.out" 2>&1; then
    ok "SH-209 DG-09 stage II Cache host is function-scope (no g_cache file-scope value)"
else
    bad "SH-209 DG-09 stage II Cache host is function-scope" "$(sed -n '1,16p' "$work/p209cache.out")"
fi


# SH-209 DG-09 stage II: the Memory host left the file scope.  The
# `semantics/Memory.type.ct` (b) value `g_memory` is now a function-local
# `static struct Memory` in the existing `Memory::get()` factory (same
# signature, same cross-unit caller `main.ct:107`), so `--class b` drops
# 112 -> 111 with the register diff at 0.  The type carries ONE trait impl, so
# the trait-vptr static initialiser (`__semantics_memoryops_vptr`) is emitted
# into the function-local static through the same `emit_vptr_stmts` path as
# EmitBoundary/StmtMatch, the stage II host slices and Cache; the probe pins
# the shape, the DG-09 a/b/register numbers, the audit facts and the
# ownership / drop / leak-analysis behaviour fixtures.
if sh test/ast/p209_memory_state.sh "$work/ct-ast" >"$work/p209memory.out" 2>&1; then
    ok "SH-209 DG-09 stage II Memory host is function-scope (no g_memory file-scope value)"
else
    bad "SH-209 DG-09 stage II Memory host is function-scope" "$(sed -n '1,16p' "$work/p209memory.out")"
fi

# SH-209 DG-09 stage II: the TypeInitRewriteNs host left the file scope.  The
# `semantics/TypeInitRewrite.type.ct` (b) value `g_ct_TypeInitRewriteNs` is now
# a function-local `static struct TypeInitRewriteNs` in the existing
# `TypeInitRewriteNs::get()` factory (same signature, same unit-internal
# caller `tc_needs_init`), so `--class b` drops 111 -> 110, the register diff
# stays 0 and `ns_stateful_types` drops 16 -> 15.  The type carries ONE trait
# impl, so the trait-vptr static initialiser is emitted into the
# function-local static through the same `emit_vptr_stmts` path as
# EmitBoundary/StmtMatch and the earlier stage II slices; the probe pins the
# shape, the DG-09 a/b/register numbers, the audit facts and the type-init
# rewrite behaviour fixtures.
if sh test/ast/p209_typeinitrewrite_state.sh "$work/ct-ast" >"$work/p209typeinitrewrite.out" 2>&1; then
    ok "SH-209 DG-09 stage II TypeInitRewriteNs host is function-scope (no g_ct_TypeInitRewriteNs file-scope value)"
else
    bad "SH-209 DG-09 stage II TypeInitRewriteNs host is function-scope" "$(sed -n '1,16p' "$work/p209typeinitrewrite.out")"
fi

# SH-209 DG-09 stage II: the OwnRows `StrRetain` host left the file scope.  The
# `semantics/OwnershipPlanner.type.ct` (b) value `g_own_rows` is now a
# function-local `static struct StrRetain` in the existing `OwnRows::own_obj()`
# accessor (same name/signature, same `OwnRows::own_state()` reader), so
# `--class b` drops 110 -> 109, the register diff stays 0 and the unit's other
# out-of-scope (b) row `g_own` is untouched (pinned in the probe).  The type is
# a plain 11-field record (no trait impl / vptr initialiser); the probe pins
# the shape, the DG-09 a/b/register numbers, the audit facts and the
# ownership / drop / borrow / leak behaviour fixtures.
if sh test/ast/p209_ownrows_state.sh "$work/ct-ast" >"$work/p209ownrows.out" 2>&1; then
    ok "SH-209 DG-09 stage II OwnRows StrRetain host is function-scope (no g_own_rows file-scope value)"
else
    bad "SH-209 DG-09 stage II OwnRows StrRetain host is function-scope" "$(sed -n '1,16p' "$work/p209ownrows.out")"
fi

# SH-209 DG-09 stage II: the OwnPlanner `OwnPlanner` host left the file scope.
# `semantics/OwnershipPlanner.type.ct`'s (b) value `g_own` is now a
# function-local `static struct OwnPlanner` in the existing `OwnPlanner::get()`
# accessor (same name/signature/visibility), and `OwnRows::own_obj()` reaches
# the planner through `get()` while keeping the previous slice's function-local
# `static struct StrRetain own_rows_session`.  `--class b` drops 109 -> 108 (107 with the parallel OwnPlanner slice) and
# the register diff stays 0; the unit has no mutable file-scope data left.
# `OwnPlanner` carries the `OwnRec` trait impl, so the function-local static's
# vptr initialisation goes through the existing `emit_vptr_stmts` path.  The
# probe pins the shape, the DG-09 a/b/register numbers, the audit facts and
# the ownership / drop / borrow / leak behaviour fixtures.
if sh test/ast/p209_ownplanner_state.sh "$work/ct-ast" >"$work/p209ownplanner.out" 2>&1; then
    ok "SH-209 DG-09 stage II OwnPlanner host is function-scope (no g_own file-scope value)"
else
    bad "SH-209 DG-09 stage II OwnPlanner host is function-scope" "$(sed -n '1,16p' "$work/p209ownplanner.out")"
fi

# SH-209 DG-09 stage II: the UnitGraphNsRec host left the file scope.  The
# `build/UnitGraph.type.ct` (b) value `g_ct_UnitGraphNsRec` is now a
# function-local `static struct UnitGraphNsRec` in the existing
# `UnitGraphNsRec::get()` factory (same signature, same in-unit caller
# `unitgraph_cache_order`), so `--class b` drops 109 -> 108 (107 with the parallel OwnPlanner slice), the register diff
# stays 0 and `ns_stateful_types` stays 15 (the type ends in `NsRec`, not
# `Ns`).  The type carries ONE trait impl, so the trait-vptr static
# initialiser (`__build_ct_unitgraphnsrecops_vptr`) is emitted into the
# function-local static through the same `emit_vptr_stmts` path as
# EmitBoundary/StmtMatch and the earlier stage II host slices; the probe pins
# the shape, the DG-09 a/b/register numbers, the audit facts and the
# unit-graph/build/cache behaviour fixtures.
if sh test/ast/p209_unitgraph_state.sh "$work/ct-ast" >"$work/p209unitgraph.out" 2>&1; then
    ok "SH-209 DG-09 stage II UnitGraphNsRec host is function-scope (no g_ct_UnitGraphNsRec file-scope value)"
else
    bad "SH-209 DG-09 stage II UnitGraphNsRec host is function-scope" "$(sed -n '1,16p' "$work/p209unitgraph.out")"
fi

# SH-209 DG-09 stage II Lexer host (D-117 (b)): the Lexer instance leaves the
# file scope for a function-local `static struct Lexer lexer_session` inside
# the existing `Lexer::get()` accessor; `get()`'s name/signature/visibility and
# the cross-unit `lex::Lexer::get()` call surface are unchanged and `impl Lexer`
# / `impl LexOps for Lexer` / `impl LexerNs` keep their member sets.  The
# probe pins the shape, the DG-09 a/b/register numbers, the audit facts and the
# token/C-boundary/docs/float-dot lexer behaviour fixtures.
if sh test/ast/p209_lexer_state.sh "$work/ct-ast" >"$work/p209lexer.out" 2>&1; then
    ok "SH-209 DG-09 stage II Lexer host is function-scope (no g_lexer file-scope value)"
else
    bad "SH-209 DG-09 stage II Lexer host is function-scope" "$(sed -n '1,16p' "$work/p209lexer.out")"
fi
# SH-209 DG-09 stage II: the ExprAdtCtor host left the file scope.  The
# `grammar/ExprAdtCtor.h.ct` (b) value `g_expr_adt_ctor` is now a
# function-local `static struct ExprAdtCtor expr_adt_ctor_session;` in the
# existing `ExprAdtCtor::get()` factory (same signature, same cross-unit
# caller `Expr.h.ct:7945`), so `--class b` drops (107 -> 106 on this branch,
# 106 -> 105 with the parallel Lexer slice), the register diff stays 0 and
# `ns_stateful_types` stays 15.  The type carries ONE trait impl
# (`impl ExprNew for ExprAdtCtor`, five instance methods), so the trait-vptr
# static initialiser (`__grammar_exprnew_vptr`) is emitted into the
# function-local static through the same `emit_vptr_stmts` path as
# EmitBoundary/StmtMatch and the earlier stage II host slices; the probe pins
# the shape, the DG-09 a/b/register numbers, the audit facts and the
# ADT-constructor behaviour fixtures.
if sh test/ast/p209_expradtctor_state.sh "$work/ct-ast" >"$work/p209expradtctor.out" 2>&1; then
    ok "SH-209 DG-09 stage II ExprAdtCtor host is function-scope (no g_expr_adt_ctor file-scope value)"
else
    bad "SH-209 DG-09 stage II ExprAdtCtor host is function-scope" "$(sed -n '1,16p' "$work/p209expradtctor.out")"
fi

# SH-209 DG-09 stage II: the ParseSupport host left the file scope.  The
# `grammar/ParseSupport.h.ct` (b) value `g_support` is now a function-local
# `static struct ParseSupport parse_support_session;` in the existing
# `ParseSupport::get()` accessor (same signature, same cross-unit callers
# `Parser.h.ct:7101` / `ParseUnit.h.ct:268`), so `--class b` drops
# 105 -> 104 on this branch, the register diff stays 0 and
# `ns_stateful_types` stays 15.  The type carries ONE trait impl
# (`impl SupportOps for ParseSupport`, five instance methods), so the
# trait-vptr static initialiser (`__grammar_supportops_vptr`) is emitted into
# the function-local static through the same `emit_vptr_stmts` path as
# EmitBoundary/StmtMatch and the earlier stage II host slices; the probe pins
# the shape, the DG-09 a/b/register numbers, the audit facts and the parser
# behaviour fixtures.
if sh test/ast/p209_parsesupport_state.sh "$work/ct-ast" >"$work/p209parsesupport.out" 2>&1; then
    ok "SH-209 DG-09 stage II ParseSupport host is function-scope (no g_support file-scope value)"
else
    bad "SH-209 DG-09 stage II ParseSupport host is function-scope" "$(sed -n '1,16p' "$work/p209parsesupport.out")"
fi
# SH-209 DG-09 stage II: the PkgShaNsRec host left the file scope.  The
# `pkg/PkgStore.type.ct` (b) value `g_ct_PkgShaNsRec` is now a function-local
# `static struct PkgShaNsRec pkg_sha_ns_rec_session;` in the existing
# `PkgShaNsRec::get()` accessor (same signature, same in-unit caller
# `struct PkgShaNsRec *ns = PkgShaNsRec::get();` in PkgShaNs::sha_collect), so
# `--class b` drops 105 -> 104, the register diff stays 0 and
# `ns_stateful_types` stays 15 (the type ends in `NsRec`, not `Ns`).  The
# unit's other (b) value `g_ct_PkgStoreNsRec` is migrated by the next slice
# (this probe pins the final unit shape, with no mutable file-scope data).
# The type carries `use ct_PkgShaNsRecOps`, so the trait-vptr
# static initialiser is emitted into the function-local static through the
# same `emit_vptr_stmts` path as EmitBoundary/StmtMatch and the earlier stage
# II host slices; the probe pins the shape, the DG-09 a/b/register numbers,
# the audit facts and the SHA/deep-path/rotate/pkg behaviour fixtures.
if sh test/ast/p209_pkgsha_state.sh "$work/ct-ast" >"$work/p209pkgsha.out" 2>&1; then
    ok "SH-209 DG-09 stage II PkgShaNsRec host is function-scope (no g_ct_PkgShaNsRec file-scope value)"
else
    bad "SH-209 DG-09 stage II PkgShaNsRec host is function-scope" "$(sed -n '1,16p' "$work/p209pkgsha.out")"
fi
# SH-209 DG-09 stage II: the TModule host left the file scope.  The
# `tir/TModule.type.ct` (b) value `g_tir` is now a function-local
# `static struct TModule t_module_session;` in the existing `TModule::get()`
# accessor (same signature, same four cross-unit callers TBuilder / LirExpect /
# Lower), so `--class b` drops 103 -> 102 on this branch, the register diff
# stays 0 and `ns_stateful_types` stays 15.  TModule has no trait impl here, so
# no vptr initialiser enters the local static; the probe pins the shape, the
# DG-09 a/b/register numbers, the audit facts and the emitter/LIR fixtures.
if sh test/ast/p209_tmodule_state.sh "$work/ct-ast" >"$work/p209tmodule.out" 2>&1; then
    ok "SH-209 DG-09 stage II TModule host is function-scope (no g_tir file-scope value)"
else
    bad "SH-209 DG-09 stage II TModule host is function-scope" "$(sed -n '1,16p' "$work/p209tmodule.out")"
fi

# SH-209 DG-09 stage II: the TirEntry host left the file scope.  The
# `tir/TBuilder.type.ct` (b) value `g_tirentry` is now a function-local
# `static struct TirEntry tirentry_session;` in the existing `TirEntry::get()`
# accessor (same signature, same four cross-unit callers Lower / LowerEntry /
# Driver), which still seeds `.tb = &g_tb` before returning its address, so
# `--class b` drops 101 -> 100 on this branch, the register diff stays 0 and
# `ns_stateful_types` stays 15.  The companion file-scope `g_tb` (the next
# slice's target), the TBuilder host and its two trait impls stay untouched.
# TirEntry has no trait impl here, so no vptr initialiser enters the local
# static; the probe pins the shape, the DG-09 a/b/register numbers, the audit
# facts and the emitter/LIR/TIR fixtures.
if sh test/ast/p209_tirentry_state.sh "$work/ct-ast" >"$work/p209tirentry.out" 2>&1; then
    ok "SH-209 DG-09 stage II TirEntry host is function-scope (no g_tirentry file-scope value)"
else
    bad "SH-209 DG-09 stage II TirEntry host is function-scope" "$(sed -n '1,16p' "$work/p209tirentry.out")"
fi

# SH-209 DG-09 stage II: the PkgStoreNsRec host left the file scope.  The
# `pkg/PkgStore.type.ct` (b) value `g_ct_PkgStoreNsRec` is now a function-local
# `static struct PkgStoreNsRec pkg_store_ns_rec_session;` in the existing
# `PkgStoreNsRec::get()` accessor (same signature, same in-unit caller
# `struct PkgStoreNsRec *ns = PkgStoreNsRec::get();` in
# PkgStoreNs::pkgo_copy_tree), so `--class b` drops 103 -> 102, the register
# diff stays 0 and `ns_stateful_types` stays 15 (the type ends in `NsRec`, not
# `Ns`).  After this slice the unit has no mutable file-scope data left, only
# the g_hexd/g_sha_k const tables.  The type carries
# `use ct_PkgStoreNsRecOps`, so the trait-vptr static initialiser is emitted
# into the function-local static through the same `emit_vptr_stmts` path as
# EmitBoundary/StmtMatch and the earlier stage II host slices; the probe pins
# the shape, the DG-09 a/b/register numbers, the audit facts and the
# copy-tree/deep-path/install/index/pkg behaviour fixtures.
if sh test/ast/p209_pkgstorenrec_state.sh "$work/ct-ast" >"$work/p209pkgstorenrec.out" 2>&1; then
    ok "SH-209 DG-09 stage II PkgStoreNsRec host is function-scope (no g_ct_PkgStoreNsRec file-scope value)"
else
    bad "SH-209 DG-09 stage II PkgStoreNsRec host is function-scope" "$(sed -n '1,16p' "$work/p209pkgstorenrec.out")"
fi

# SH-209 DG-09 stage II: the TypeInferHost host left the file scope.  The
# `semantics/TypeInfer.type.ct` (b) value `g_ti` is now a function-local
# `static struct TypeInferHost type_infer_session;` in the existing
# `TypeInferHost::of(struct TypeCheck *tc)` factory (same name/signature; it
# still updates `.ty = tc` on every call and returns its address, so all 8
# TypeInferQuery entry points keep their `TypeInferHost::of(h)` surface), so
# `--class b` drops 101 -> 100, the register diff stays 0 and
# `ns_stateful_types` stays 15.  The type carries `use TypeInferRec`, so the
# trait-vptr static initialiser is emitted into the function-local static
# through the same `emit_vptr_stmts` path as EmitBoundary/StmtMatch and the
# earlier stage II host slices; the probe pins the shape, the DG-09 a/b/register
# numbers, the audit facts and the expression-type/matching/default-judgement
# behaviour fixtures.
if sh test/ast/p209_typeinfer_state.sh "$work/ct-ast" >"$work/p209typeinfer.out" 2>&1; then
    ok "SH-209 DG-09 stage II TypeInferHost host is function-scope (no g_ti file-scope value)"
else
    bad "SH-209 DG-09 stage II TypeInferHost host is function-scope" "$(sed -n '1,16p' "$work/p209typeinfer.out")"
fi

# SH-209 DG-09 stage II bundle (D-119): the five `Expr` slice singletons
# `g_tmpl`/`g_conv`/`g_scan`/`g_atom`/`g_postfix` of
# `grammar/Expr.h.ct` are now function-local statics inside the existing
# `ct_expr_bind()` binder (same file, same host, <=5); `g_chain` and `g_expr`
# stay file-scope for later slices.  `--class b` drops 99 -> 94, the register
# diff stays 0 and `ns_stateful_types` stays 15; the probe pins the shape, the
# DG-09 a/b/register numbers, the audit facts and the expression behaviour
# fixtures (the five hosts' trait vptrs move through emit_vptr_stmts, gated by
# the two-round seed re-sign and check-seed).
if sh test/ast/p209_exprslices_state.sh "$work/ct-ast" >"$work/p209exprslices.out" 2>&1; then
    ok "SH-209 DG-09 stage II five Expr slice singletons are function-scope (no g_tmpl/g_conv/g_scan/g_atom/g_postfix file-scope values)"
else
    bad "SH-209 DG-09 stage II five Expr slice singletons are function-scope" "$(sed -n '1,16p' "$work/p209exprslices.out")"
fi
# SH-209 DG-09 stage II (D-119 bundle): Parser's five slice singletons
# (g_tr/g_gen/g_en/g_imp/g_body) left the file scope for function-local
# statics in ct_parse_bind(); `--class b` drops 99 -> 94, the register diff
# stays 0 and ns_stateful_types stays 15.  The five structs carry trait vptr
# initialisers through emit_vptr_stmts; the probe pins the shape, the DG-09
# a/b/register numbers, the audit facts and the parser behaviour fixtures.
if sh test/ast/p209_parserslices_state.sh "$work/ct-ast" >"$work/p209parserslices.out" 2>&1; then
    ok "SH-209 DG-09 stage II Parser slice singletons are function-scope (no g_tr/g_gen/g_en/g_imp/g_body file-scope values)"
else
    bad "SH-209 DG-09 stage II Parser slice singletons are function-scope" "$(sed -n '1,16p' "$work/p209parserslices.out")"
fi
# SH-209 DG-09 stage II (D-119 bundle): Stmt's five slice singletons
# (g_agg/g_own/g_brace/g_assign/g_special) left the file scope for
# function-local statics in ct_stmt_bind(); `--class b` drops 89 -> 84, the
# register diff stays 0 and ns_stateful_types stays 15.  The five structs
# carry trait vptr initialisers through emit_vptr_stmts; the probe pins the
# shape, the DG-09 a/b/register numbers, the audit facts and the statement
# behaviour fixtures.
if sh test/ast/p209_stmtslices_state.sh "$work/ct-ast" >"$work/p209stmtslices.out" 2>&1; then
    ok "SH-209 DG-09 stage II Stmt slice singletons are function-scope (no g_agg/g_own/g_brace/g_assign/g_special file-scope values)"
else
    bad "SH-209 DG-09 stage II Stmt slice singletons are function-scope" "$(sed -n '1,16p' "$work/p209stmtslices.out")"
fi
# SH-209 DG-09 stage II bundle (D-119): five `Emitter`-hosted slice singletons
# of `emit/EmitWriters.h.ct` (g_hoist/g_cond/g_init/g_expr/g_argtemp) are now
# function-local statics in the existing `writers_init()` binder.  The shared
# `g_slices` composition record stays file-scope (896 references, 876 outside
# writers_init; no reusable accessor), as do the other 14 slice stores.
# `--class b` drops 89 -> 84, the register stays at diff 0 and
# `ns_stateful_types` stays 15; the five hosts' trait vptrs move through
# emit_vptr_stmts, gated by the two-round seed re-sign and check-seed.
if sh test/ast/p209_emitslices_state.sh "$work/ct-ast" >"$work/p209emitslices.out" 2>&1; then
    ok "SH-209 DG-09 stage II EmitWriters slice singletons are function-scope (no g_hoist/g_cond/g_init/g_expr/g_argtemp file-scope values; g_slices stays file-scope)"
else
    bad "SH-209 DG-09 stage II EmitWriters slice singletons are function-scope" "$(sed -n '1,16p' "$work/p209emitslices.out")"
fi
# SH-209 DG-09 stage II bundle (D-119): five `PeEntry` hook tables of
# `semantics/ParseEntry.h.ct` (g_own/g_leak/g_probe/g_ty/g_extra) are now
# function-local statics in the existing `PeEntry::bind()` companion.  The
# aggregate `g_sem` stays file-scope for a later slice (it is what
# `PsSem::bind` receives).  `--class b` drops 79 -> 74, the register stays at
# diff 0 and `ns_stateful_types` stays 15; the five hosts are plain callback
# tables (no trait impl, no vptr), gated by the two-round seed re-sign and
# check-seed.
if sh test/ast/p209_peentry_state.sh "$work/ct-ast" >"$work/p209peentry.out" 2>&1; then
    ok "SH-209 DG-09 stage II PeEntry hook tables are function-scope (no g_own/g_leak/g_probe/g_ty/g_extra file-scope values; g_sem stays file-scope)"
else
    bad "SH-209 DG-09 stage II PeEntry hook tables are function-scope" "$(sed -n '1,16p' "$work/p209peentry.out")"
fi
# SH-209 DG-09 stage II bundle (D-119): five `Module` slice singletons of
# `build/Module.h.ct` (g_paths/g_scan/g_layout/g_modunits/g_cc) are now
# function-local statics in the existing `slices_init()` binder.  The shared
# `g_mslices` composition record stays file-scope (178 references, most of
# them outside slices_init()), as do the other four slice stores and
# `g_module`.  `--class b` drops 74 -> 69, the register stays at diff 0 and
# `ns_stateful_types` stays 15; the five hosts' trait vptrs move through
# emit_vptr_stmts, gated by the two-round seed re-sign and check-seed.
if sh test/ast/p209_moduleslices_state.sh "$work/ct-ast" >"$work/p209moduleslices.out" 2>&1; then
    ok "SH-209 DG-09 stage II Module slice singletons are function-scope (no g_paths/g_scan/g_layout/g_modunits/g_cc file-scope values; g_mslices stays file-scope)"
else
    bad "SH-209 DG-09 stage II Module slice singletons are function-scope" "$(sed -n '1,16p' "$work/p209moduleslices.out")"
fi
# SH-209 DG-09 stage II bundle (D-119 tail): the remaining four `Module` slice
# singletons of `build/Module.h.ct` (g_options/g_build/g_load/g_finish) are now
# function-local statics in the existing `slices_init()` binder; together with
# dg09at all nine slice hosts are function-local and only g_mslices/g_module
# stay file-scope.  `--class b` drops 69 -> 65, the register stays at diff 0
# and `ns_stateful_types` stays 15.
if sh test/ast/p209_moduleslices2_state.sh "$work/ct-ast" >"$work/p209moduleslices2.out" 2>&1; then
    ok "SH-209 DG-09 stage II remaining Module slice singletons are function-scope (no g_options/g_build/g_load/g_finish file-scope values; g_mslices/g_module stay file-scope)"
else
    bad "SH-209 DG-09 stage II remaining Module slice singletons are function-scope" "$(sed -n '1,16p' "$work/p209moduleslices2.out")"
fi
# SH-209 DG-09 stage II bundle (D-119): five `Symbols` template singletons of
# `symbols/Symbols.type.ct` (g_symbols_template/g_tmpl_reg_template/
# g_inst_reg_template/g_impl_reg_template/g_adt_reg_template) are now
# function-local statics in `Symbols::new()`; the three remaining (b)
# definitions stay file-scope.  `--class b` drops 65 -> 60, the register stays
# at diff 0 and `ns_stateful_types` stays 15.
if sh test/ast/p209_symbolstemplates_state.sh "$work/ct-ast" >"$work/p209symbolstemplates.out" 2>&1; then
    ok "SH-209 DG-09 stage II Symbols template singletons are function-scope (no g_symbols_template/g_tmpl_reg_template/g_inst_reg_template/g_impl_reg_template/g_adt_reg_template file-scope values)"
else
    bad "SH-209 DG-09 stage II Symbols template singletons are function-scope" "$(sed -n '1,16p' "$work/p209symbolstemplates.out")"
fi
# SH-209 DG-09 stage II bundle (D-119): the two `ExprTypes.h.ct` host
# singletons (g_expr_types/g_chk_host) are now function-local statics in
# `ExprTypesHost::get()`; the unit has no file-scope data definition left.
# `--class b` drops 61 -> 59, the register stays at diff 0 and
# `ns_stateful_types` stays 15.
if sh test/ast/p209_exprtypes_state.sh "$work/ct-ast" >"$work/p209exprtypes.out" 2>&1; then
    ok "SH-209 DG-09 stage II ExprTypes host singletons are function-scope (no g_expr_types/g_chk_host file-scope values)"
else
    bad "SH-209 DG-09 stage II ExprTypes host singletons are function-scope" "$(sed -n '1,16p' "$work/p209exprtypes.out")"
fi
# SH-209 DG-09 stage II bundle (D-119): the next five `Emitter` slice stores
# of `emit/EmitWriters.h.ct` (g_inl/g_exprkind/g_call/g_calltail/g_try) are now
# function-local statics in writers_init(); g_slices and the remaining nine
# stores stay file-scope.  `--class b` drops 59 -> 54.
if sh test/ast/p209_emitslices2_state.sh "$work/ct-ast" >"$work/p209emitslices2.out" 2>&1; then
    ok "SH-209 DG-09 stage II EmitWriters slice singletons (2nd bundle) are function-scope (no g_inl/g_exprkind/g_call/g_calltail/g_try file-scope values)"
else
    bad "SH-209 DG-09 stage II EmitWriters slice singletons (2nd bundle) are function-scope" "$(sed -n '1,16p' "$work/p209emitslices2.out")"
fi

# SH-209 DG-11: the nine Module helper hosts keep a typed
# `struct Module *m` back-pointer, with no cast at the bind or at each read.
if sh test/ast/p209_module_backptr.sh >"$work/p209backptr.out" 2>&1; then
    ok "SH-209 DG-11 Module helper back-pointers (struct Module *, no casts)"
else
    bad "SH-209 DG-11 Module helper back-pointers" "$(sed -n '1,14p' "$work/p209backptr.out")"
fi

# SH-209 DG-11: the nineteen emit helper hosts keep a typed
# `struct Emitter *e` back-pointer, with no cast at the bind or at each read.
if sh test/ast/p209_emit_backptr.sh >"$work/p209emitbackptr.out" 2>&1; then
    ok "SH-209 DG-11 emit helper back-pointers (struct Emitter *, no casts)"
else
    bad "SH-209 DG-11 emit helper back-pointers" "$(sed -n '1,14p' "$work/p209emitbackptr.out")"
fi

# SH-209 DG-11: `parse_match`'s covered scratch frees through one cleanup helper
# (one `free(covered)` in the unit, every post-allocation return routed through
# it), not a repeat-free ladder. The probe checks source shape only; match
# behaviour fixtures cover the diagnostics and return values.
if sh test/ast/p209_free_ladder.sh >"$work/p209freeladder.out" 2>&1; then
    ok "SH-209 DG-11 parse_match covered cleanup (single helper)"
else
    bad "SH-209 DG-11 parse_match covered cleanup" "$(sed -n '1,14p' "$work/p209freeladder.out")"
fi

# SH-209 DG-11: `ppa_struct_pattern`'s seen bitmap frees through one cleanup
# helper (one `free(seen)` in the unit, every post-allocation return routed
# through it), not a repeat-free ladder. The probe checks source shape only;
# match behaviour fixtures cover the diagnostics and return values.
if sh test/ast/p209_free_ladder_seen.sh >"$work/p209freeladderseen.out" 2>&1; then
    ok "SH-209 DG-11 ppa_struct_pattern seen cleanup (single helper)"
else
    bad "SH-209 DG-11 ppa_struct_pattern seen cleanup" "$(sed -n '1,14p' "$work/p209freeladderseen.out")"
fi

# SH-209 DG-11: PkgStoreNsRec::pkgo_copy_tree_rec's s/t path pair frees through
# one cleanup helper (no direct free() and at least 6 helper calls, one per
# former pair-free path). The probe checks source shape only; the package
# fixtures cover the diagnostics and generated output.
if sh test/ast/p209_free_ladder_pair.sh >"$work/p209freeladderpair.out" 2>&1; then
    ok "SH-209 DG-11 pkgo_copy_tree_rec s/t cleanup (single helper)"
else
    bad "SH-209 DG-11 pkgo_copy_tree_rec s/t cleanup" "$(sed -n '1,14p' "$work/p209freeladderpair.out")"
fi

# SH-209 DG-11: Stmt::parse_type_class_decl's owning spelling buffer uses the
# canonical `source::TextNs::release` helper (no direct free(), at least 9
# release sites). The probe checks source shape only; the declaration/type-class
# fixtures cover the diagnostics and generated output.
if sh test/ast/p209_free_ladder_release.sh >"$work/p209freeladderrelease.out" 2>&1; then
    ok "SH-209 DG-11 parse_type_class_decl spelling cleanup (canonical release)"
else
    bad "SH-209 DG-11 parse_type_class_decl spelling cleanup" "$(sed -n '1,14p' "$work/p209freeladderrelease.out")"
fi

# SH-209 DG-11: ExprAdtCtor::parse_new_expr's rewritten initializer buffer uses
# the canonical `source::TextNs::release` helper (no direct free(), at least 6
# release sites). The probe checks source shape only; the `new`/ADT fixtures
# cover the diagnostics and generated output.
if sh test/ast/p209_free_ladder_fixed.sh >"$work/p209freeladderfixed.out" 2>&1; then
    ok "SH-209 DG-11 parse_new_expr fixed cleanup (canonical release)"
else
    bad "SH-209 DG-11 parse_new_expr fixed cleanup" "$(sed -n '1,14p' "$work/p209freeladderfixed.out")"
fi

# SH-209 DG-11: ParseDecl::skip_import's rel/full/cnp/tgt text buffers use the
# canonical `source::TextNs::release` helper (no direct free(), 15 release
# sites, no new char * spelling). The probe checks source shape only; the import
# fixtures cover the diagnostics and generated output.
if sh test/ast/p209_free_ladder_import.sh >"$work/p209freeladderimport.out" 2>&1; then
    ok "SH-209 DG-11 skip_import text cleanup (canonical release)"
else
    bad "SH-209 DG-11 skip_import text cleanup" "$(sed -n '1,14p' "$work/p209freeladderimport.out")"
fi

# SH-209 DG-11: PkgShaNsRec::sha_collect_rec's full/r path pair uses the
# canonical source::TextNs::release helper (no direct free(), 5/4 release sites,
# no new char * spelling). The probe checks source shape only; the package-tree
# fixtures cover the diagnostics and generated output.
if sh test/ast/p209_free_ladder_sha.sh >"$work/p209freeladdersha.out" 2>&1; then
    ok "SH-209 DG-11 sha_collect_rec full/r cleanup (canonical release)"
else
    bad "SH-209 DG-11 sha_collect_rec full/r cleanup" "$(sed -n '1,14p' "$work/p209freeladdersha.out")"
fi

# SH-209 DG-11: pkg_index_verify's row-error buffer (`errs`, count `cerr`) uses
# the canonical `source::TextNs::release` helper (no direct free(), 4 release
# sites, no new char * spelling). The probe checks source shape only; the index
# verify fixtures cover the diagnostics and generated output.
if sh test/ast/p209_free_ladder_verify.sh >"$work/p209freeladderverify.out" 2>&1; then
    ok "SH-209 DG-11 pkg_index_verify errs cleanup (canonical release)"
else
    bad "SH-209 DG-11 pkg_index_verify errs cleanup" "$(sed -n '1,14p' "$work/p209freeladderverify.out")"
fi

# SH-209 DG-11: Expr::template_expand's flat template spelling uses the canonical
# `source::TextNs::release` helper (no direct free(), 5 release sites, no new
# char * spelling). The probe checks source shape only; the template-expansion
# fixtures cover the diagnostics and generated output.
if sh test/ast/p209_free_ladder_template.sh >"$work/p209freeladdertemplate.out" 2>&1; then
    ok "SH-209 DG-11 template_expand flat cleanup (canonical release)"
else
    bad "SH-209 DG-11 template_expand flat cleanup" "$(sed -n '1,14p' "$work/p209freeladdertemplate.out")"
fi

# SH-209 DG-11: pfun_global_var's rewritten initializer buffer uses the canonical
# `source::TextNs::release` helper (no direct free(), 3 release sites, no new
# char * spelling). The probe checks source shape only; the global initializer
# fixtures cover the diagnostics and generated output.
if sh test/ast/p209_free_ladder_pfun.sh >"$work/p209freeladderpfun.out" 2>&1; then
    ok "SH-209 DG-11 pfun_global_var fixed cleanup (canonical release)"
else
    bad "SH-209 DG-11 pfun_global_var fixed cleanup" "$(sed -n '1,14p' "$work/p209freeladderpfun.out")"
fi

# SH-209 DG-11: pdn_brace_init's rewritten aggregate-initializer buffer uses the
# canonical `source::TextNs::release` helper (no direct free(), 3 release sites,
# no new char * spelling). The probe checks source shape only; the aggregate
# initializer fixtures cover the diagnostics and generated output.
if sh test/ast/p209_free_ladder_brace.sh >"$work/p209freeladderbrace.out" 2>&1; then
    ok "SH-209 DG-11 pdn_brace_init fixed cleanup (canonical release)"
else
    bad "SH-209 DG-11 pdn_brace_init fixed cleanup" "$(sed -n '1,14p' "$work/p209freeladderbrace.out")"
fi

# SH-209 DG-11: stmt_type_class_probe's qualified-spelling buffer uses the
# canonical `source::TextNs::release` helper (no direct free(), 3 release sites,
# no new char * spelling). The probe checks source shape only; the type-class
# declaration fixtures cover the diagnostics and generated output.
if sh test/ast/p209_free_ladder_probe.sh >"$work/p209freeladderprobe.out" 2>&1; then
    ok "SH-209 DG-11 stmt_type_class_probe acc cleanup (canonical release)"
else
    bad "SH-209 DG-11 stmt_type_class_probe acc cleanup" "$(sed -n '1,14p' "$work/p209freeladderprobe.out")"
fi

# SH-209 DG-11: pkg_index_refresh's row-error and formatted-index buffers use the
# canonical `source::TextNs::release` helper (no direct free(), 2 errs + 1 buf
# release sites, no new char * spelling). The probe checks source shape only;
# the index refresh fixtures cover the diagnostics and generated output.
if sh test/ast/p209_free_ladder_refresh.sh >"$work/p209freeladderrefresh.out" 2>&1; then
    ok "SH-209 DG-11 pkg_index_refresh errs/buf cleanup (canonical release)"
else
    bad "SH-209 DG-11 pkg_index_refresh errs/buf cleanup" "$(sed -n '1,14p' "$work/p209freeladderrefresh.out")"
fi

# SH-209 DG-11: pir_load_rows' row-error buffer uses the canonical
# `source::TextNs::release` helper (no direct free(), 2 release sites, no new
# char * spelling). The probe checks source shape only; the index refresh
# fixtures cover the diagnostics and generated output.
if sh test/ast/p209_free_ladder_rows.sh >"$work/p209freeladderrows.out" 2>&1; then
    ok "SH-209 DG-11 pir_load_rows errs cleanup (canonical release)"
else
    bad "SH-209 DG-11 pir_load_rows errs cleanup" "$(sed -n '1,14p' "$work/p209freeladderrows.out")"
fi

# SH-209 DG-11: pkgo_dir_digest_mode's per-entry path buffer uses the canonical
# `source::TextNs::release` helper (no direct free(), 2 release sites, no new
# char * spelling). The probe checks source shape only; the package digest
# fixtures cover the output and diagnostics.
if sh test/ast/p209_free_ladder_digest.sh >"$work/p209freeladderdigest.out" 2>&1; then
    ok "SH-209 DG-11 pkgo_dir_digest_mode full cleanup (canonical release)"
else
    bad "SH-209 DG-11 pkgo_dir_digest_mode full cleanup" "$(sed -n '1,14p' "$work/p209freeladderdigest.out")"
fi

# SH-209 DG-11: parse_namespace's path/prefix buffers use the canonical
# `source::TextNs::release` helper (no direct free(), 1 path + 1 prefix release
# sites, no new char * spelling). The probe checks source shape only; the
# namespace declaration fixtures cover the diagnostics and generated output.
if sh test/ast/p209_free_ladder_namespace.sh >"$work/p209freeladdernamespace.out" 2>&1; then
    ok "SH-209 DG-11 parse_namespace path/prefix cleanup (canonical release)"
else
    bad "SH-209 DG-11 parse_namespace path/prefix cleanup" "$(sed -n '1,14p' "$work/p209freeladdernamespace.out")"
fi

# SH-209 DG-11: Cache::store's end-only hp/dir/kf cleanup uses the canonical
# `source::TextNs::release` helper (no direct free(), 1 hp + 1 dir + 1 kf
# release sites, no new char * spelling). The probe checks source shape only;
# the cache behaviour fixtures cover the output and diagnostics.
if sh test/ast/p209_free_ladder_store.sh >"$work/p209freeladderstore.out" 2>&1; then
    ok "SH-209 DG-11 Cache.store hp/dir/kf cleanup (canonical release)"
else
    bad "SH-209 DG-11 Cache.store hp/dir/kf cleanup" "$(sed -n '1,14p' "$work/p209freeladderstore.out")"
fi

# Phase 83: the package contract v1. `ct index verify` is read-only (zero
# network, zero subprocess, zero store/lock writes) and the legacy five-field
# row is a per-row hard error. The conformance and distribution probes join
# with their own stages.
p83_probe() {
    tag=$1; label=$2
    shift 2
    sh "$@" >"$work/p83$tag.out" 2>&1
    st=$?
    if [ "$st" -eq 0 ]; then
        ok "$label"
    elif [ "$st" -eq 77 ]; then
        skip "$label" "$(tail -1 "$work/p83$tag.out")"
    else
        bad "$label" "$(sed -n '1,12p' "$work/p83$tag.out")"
    fi
}
p83_probe verify "PH-83-S83b verify (E83-3/4: read-only, line numbers, JSON, 0/1/2)" \
    test/ast/p83_verify.sh "$work/ct-ast"
p83_probe legacy "PH-83-S83b legacy (E83-2: five-field hard error, per-row, six-field unaffected)" \
    test/ast/p83_legacy.sh "$work/ct-ast"
p83_probe rows "PKG-19/20 rows (selected row field-count / identity / tag before any git)" \
    test/ast/pkg19_20_rows.sh "$work/ct-ast"
p83_probe conformance "PH-83-S83c conformance (E83-5: shared data, CT vs shell, 3 digest vectors)" \
    test/ast/p83_conformance.sh "$work/ct-ast"
p83_probe dist "PH-83-S83d dist (E83-6: sha256, ELF x86-64, unpacked ct -v; 77 without dist)" \
    test/ast/p83_dist.sh "$work/ct-ast"

sh test/ast/p75_closure.sh "$work/ct-ast" >"$work/p75c.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-75-R1 closure (pair-form method argument)"
else
    bad "PH-75-R1 closure" "$(sed -n '1,8p' "$work/p75c.out")"
fi

sh test/ast/p75_closure_neg.sh "$work/ct-ast" >"$work/p75n.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-75-R2 closure-neg (literal + bound variable)"
else
    bad "PH-75-R2 closure-neg" "$(sed -n '1,8p' "$work/p75n.out")"
fi

sh test/ast/p74_map.sh "$work/ct-ast" >"$work/p74map.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-74-R3 map (lib facet + entry file)"
else
    bad "PH-74-R3 map" "$(sed -n '1,8p' "$work/p74map.out")"
fi

sh test/ast/p73_export.sh "$work/ct-ast" >"$work/p73ex.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-73-R1 export (pub field surface)"
else
    bad "PH-73-R1 export" "$(sed -n '1,8p' "$work/p73ex.out")"
fi

sh test/ast/p72_qualified.sh "$work/ct-ast" >"$work/p72q.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-72-R6 qualified (type + value positions)"
else
    bad "PH-72-R6 qualified" "$(sed -n '1,8p' "$work/p72q.out")"
fi

sh test/ast/static_colon.sh "$work/ct-ast" >"$work/sc.out" 2>&1
if [ $? -eq 0 ]; then
    ok "static_colon (Type::name, ns::Type::name, 3-segment host split)"
else
    bad "static_colon" "$(sed -n '1,8p' "$work/sc.out")"
fi

# v1-PH-5 S3b: Arena's five entries are inherent methods now; the fixture
# drives them through `struct Arena *` against `selfhost/ct-ast/ast/Arena.type.ct`.
if sh test/probes/v150_arena_methods.sh "$work/ct-ast" >"$work/am.out" 2>&1; then
    ok "v150_arena_methods ($(tail -1 "$work/am.out" | sed 's/^ok   //'))"
else
    bad "v150_arena_methods" "$(head -3 "$work/am.out" | tr '\n' ' ')"
fi

sh test/ast/p72_stdmissing.sh "$work/ct-ast" >"$work/p72sm.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-72-R5 stdmissing (builtin layer diagnostics)"
else
    bad "PH-72-R5 stdmissing" "$(sed -n '1,8p' "$work/p72sm.out")"
fi

sh test/ast/p72_diagpos.sh "$work/ct-ast" >"$work/p72dp.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-72-R4 diagpos (pp length + comment column)"
else
    bad "PH-72-R4 diagpos" "$(sed -n '1,8p' "$work/p72dp.out")"
fi

sh test/ast/p72_outputcollision.sh "$work/ct-ast" >"$work/p72col.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-72-R3 collision (same-base refused)"
else
    bad "PH-72-R3 collision" "$(sed -n '1,8p' "$work/p72col.out")"
fi

sh test/ast/p72_subscript.sh "$work/ct-ast" >"$work/p72sub.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-72-R2 subscript (key type)"
else
    bad "PH-72-R2 subscript" "$(sed -n '1,8p' "$work/p72sub.out")"
fi

sh test/ast/p72_maxcalls.sh "$work/ct-ast" >"$work/p72mc.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-72-R1 maxcalls (capacity + named limit)"
else
    bad "PH-72-R1 maxcalls" "$(sed -n '1,8p' "$work/p72mc.out")"
fi

# LANG-5: a custom-subscript result as a field receiver. A pointer-returning
# `get` and an interface value used to emit `Box_get(...).v` for the host cc to
# reject, while the method form had a diagnostic; the probe pins the hard error
# and keeps every value form (and its materialisation) working.
sh test/ast/p77_lang5_field.sh "$work/ct-ast" >"$work/p77l5.out" 2>&1
if [ $? -eq 0 ]; then
    ok "LANG-5 field (subscript result receiver)"
else
    bad "LANG-5 field (subscript result receiver)" "$(sed -n '1,8p' "$work/p77l5.out")"
fi

# LANG-7: a static call whose receiver is a type name (typedef / enum) used to
# report `use of an undeclared variable` at the dot; the probe pins the
# type-name diagnostic and the boundary (an unseen name is still undeclared).
sh test/ast/p77_lang7_static_type.sh "$work/ct-ast" >"$work/p77l7.out" 2>&1
if [ $? -eq 0 ]; then
    ok "LANG-7 static (type-name receiver)"
else
    bad "LANG-7 static (type-name receiver)" "$(sed -n '1,8p' "$work/p77l7.out")"
fi

sh test/ast/p71_own.sh "$work/ct-ast" >"$work/p71own.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-71-R1 own (double delete)"
else
    bad "PH-71-R1 own" "$(sed -n '1,8p' "$work/p71own.out")"
fi

sh test/ast/p71_drop.sh "$work/ct-ast" >"$work/p71drop.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-71-R2 drop (order + single release)"
else
    bad "PH-71-R2 drop" "$(sed -n '1,8p' "$work/p71drop.out")"
fi

sh test/ast/p71_pkgstrict.sh "$work/ct-ast" >"$work/p71pk.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-71-R3 pkgstrict (manifest opt-in)"
else
    bad "PH-71-R3 pkgstrict" "$(sed -n '1,8p' "$work/p71pk.out")"
fi

sh test/ast/p70_cfg.sh "$work/ct-ast" >"$work/p70c.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-70-R1 cfg (structured termination)"
else
    bad "PH-70-R1 cfg" "$(sed -n '1,8p' "$work/p70c.out")"
fi

sh test/ast/p69_fp.sh "$work/ct-ast" >"$work/p69fp.out" 2>&1
if [ $? -eq 0 ]; then
    ok "PH-69-E69-2 fp (import units clean)"
else
    bad "PH-69-E69-2 fp" "$(sed -n '1,8p' "$work/p69fp.out")"
fi

# PH-64 T3: --alloc maps the compiler's own heap calls and the source's
# malloc/free onto the target's allocator, so a -nostdlib link needs no libc.
if bash test/ast/p64_alloc.sh "$work/ct-ast" >"$work/p64al.out" 2>"$work/p64al.err"; then
    ok "p64_alloc"
else
    bad "p64_alloc" "$(cat "$work/p64al.out" "$work/p64al.err")"
fi

# E34-8 (P34 S7): a boxed interface payload keeps the layer's product shape.
cat >"$work/p34_opt_iface.expected" <<'P34IFACE'
struct Option_Show__iface {
    int has;
    struct Show_iface value;
};
P34IFACE
sed -n '/^struct Option_Show__iface {$/,/^};$/p' "$work/217_option_iface.c" \
    >"$work/p34_opt_iface.actual" 2>/dev/null
if cmp -s "$work/p34_opt_iface.expected" "$work/p34_opt_iface.actual"; then
    ok "p34_option_iface_shape (struct Option_Show__iface carries the interface by value)"
else
    bad "p34_option_iface_shape" "$(head -5 "$work/p34_opt_iface.actual" 2>/dev/null)"
fi

# The member decay stops at one dimension: `char names[2][8]` decays to
# `char (*)[8]`, which no host spells, so the receiver type stays unknown
# instead of silently becoming `char *` (which would print `strlen(names)`).
rm -rf "$work/tdim"
mkdir -p "$work/tdim"
if "$work/ct-ast" build --emit-c test/ast/66_type_host_literals/two_dim.ct \
        -o "$work/tdim" >"$work/tdim.out" 2>"$work/tdim.err"; then
    bad "type host two-dimensional field" "expected a non-zero exit"
elif grep -qF 'cannot resolve the method trait (unknown receiver type)' "$work/tdim.err"; then
    ok "type host (a two-dimensional field decays to no host at all)"
else
    bad "type host two-dimensional field" "$(head -2 "$work/tdim.err")"
fi

echo
echo "== design patterns (OO coverage) =="
# Each pattern is written with the language as it stands -- traits, impl,
# interface values / arrays / fields, composition, namespaces and `map` -- and
# is compiled, built warning-free and run like a behavioural case. Nothing is
# added to the language for them: a pattern that could not be written would be
# reported as a gap instead of being patched into a new feature.
for d in test/patterns/*/; do
    [ -d "$d" ] || continue
    d="${d%/}"
    name="$(basename "$d")"
    out="$work/pat_$name.c"
    exe="$work/pat_$name.bin"

    if ! "$work/ct-ast" "$d/prog.ct" -o "$out" >"$work/pat_$name.out" 2>"$work/pat_$name.err"; then
        bad "pattern/$name" "ct-ast failed: $(cat "$work/pat_$name.err")"
        continue
    fi
    if [ -f "$work/pat_$name.h" ]; then
        bad "pattern/$name" "a plain .ct unit must not emit a header"
        continue
    fi
    if ! "$CC" -Wall -Wextra -std=c99 "$out" -o "$exe" 2>"$work/pat_$name.cc"; then
        bad "pattern/$name" "generated C did not build warning-free: $(cat "$work/pat_$name.cc")"
        continue
    fi
    if ! "$exe" >"$work/pat_$name.stdout" 2>&1; then
        bad "pattern/$name" "the program exited non-zero"
        continue
    fi
    if ! cmp -s "$work/pat_$name.stdout" "$d/expected.out"; then
        bad "pattern/$name" "program output differs: $(cat "$work/pat_$name.stdout")"
        continue
    fi
    ok "pattern/$name"
done

echo
echo "== build-mode mirrors (compile / build parity) =="
# The compile path (`emit_program`) and the build path (`emit_unit` +
# `write_header`) are separate; these probes take an existing compile-mode
# fixture through `build` as a single unit and run it the same way, so a
# divergence in one path fails here.
for name in 28_switch 30_enum 31_union 33_bitfield 34_anon_member \
            35_static_local 36_compound_literal 54_attribute
do
    d="test/ast/$name"
    [ -f "$d/prog.ct" ] || continue
    mdir="$work/mirror-$name"
    rm -rf "$mdir"
    mkdir -p "$mdir"
    if ! "$work/ct-ast" build --emit-c "$d/prog.ct" -o "$mdir" >"$work/mirror-$name.out" \
            2>"$work/mirror-$name.err"; then
        bad "mirror/$name" "build failed: $(cat "$work/mirror-$name.err")"
        continue
    fi
    if ! "$CC" -Wall -Wextra -std=c99 "$mdir"/*.c -o "$work/mirror-$name.bin" \
            2>"$work/mirror-$name.cc"; then
        bad "mirror/$name" "generated C did not build warning-free: $(cat "$work/mirror-$name.cc")"
        continue
    fi
    if ! "$work/mirror-$name.bin" >"$work/mirror-$name.stdout" 2>&1; then
        bad "mirror/$name" "the program exited non-zero"
        continue
    fi
    if ! cmp -s "$work/mirror-$name.stdout" "$d/prog.expected.out"; then
        bad "mirror/$name" "program output differs: $(cat "$work/mirror-$name.stdout")"
        continue
    fi
    ok "mirror/$name"
done

echo
echo "== raw pass-through (17.3) =="
# A `#ct-raw` block is copied byte for byte -- the macro and the helper function
# below would not survive the parser/emitter pair -- and the text is re-anchored
# on the line after `#ct-endraw`. The plain behavioural loop above already runs
# the fixture; these probes pin the emitted text and the anchor.
rawd=test/ast/65_raw
if ! "$work/ct-ast" --line "$rawd/prog.ct" -o "$work/raw65.c" \
        >"$work/raw65.out" 2>"$work/raw65.err"; then
    bad "raw 65_raw" "ct-ast failed: $(cat "$work/raw65.err")"
elif ! grep -Fq '#define TRIPLE(x) ((x) * 3)' "$work/raw65.c"; then
    bad "raw 65_raw" "the macro was not copied verbatim"
elif ! grep -Fq 'static int raw_helper(int n)' "$work/raw65.c"; then
    bad "raw 65_raw" "the raw function was not copied verbatim"
elif ! grep -Fq '#line 12 "test/ast/65_raw/prog.ct"' "$work/raw65.c"; then
    bad "raw 65_raw" "the #line anchor after the block is missing"
else
    ok "raw (verbatim copy + #line anchor)"
fi

if ! "$work/ct-ast" --no-line "$rawd/prog.ct" -o "$work/raw65b.c" \
        >"$work/raw65b.out" 2>"$work/raw65b.err"; then
    bad "raw 65_raw (no-line)" "ct-ast failed: $(cat "$work/raw65b.err")"
elif ! grep -Fq '#define TRIPLE(x) ((x) * 3)' "$work/raw65b.c"; then
    bad "raw 65_raw (no-line)" "the macro was not copied verbatim"
elif grep -Fq '#line 12 "test/ast/65_raw/prog.ct"' "$work/raw65b.c"; then
    bad "raw 65_raw (no-line)" "--no-line still anchored the block"
else
    ok "raw (verbatim copy with --no-line)"
fi

rm -rf "$work/raw-build"
mkdir -p "$work/raw-build"
if ! "$work/ct-ast" build --emit-c "$rawd/prog.ct" -o "$work/raw-build" \
        >"$work/raw-build.out" 2>"$work/raw-build.err"; then
    bad "raw 65_raw (build)" "build failed: $(cat "$work/raw-build.err")"
elif ! grep -Fq '#define TRIPLE(x) ((x) * 3)' "$work/raw-build"/*.c; then
    bad "raw 65_raw (build)" "the macro was not copied verbatim"
elif ! grep -Fq '#line 12 "test/ast/65_raw/prog.ct"' "$work/raw-build"/*.c; then
    bad "raw 65_raw (build)" "the #line anchor after the block is missing"
else
    ok "raw (build mode mirrors the anchor)"
fi

# The formal text cap is TEXT_LIMIT (65536 bytes) for one block; one byte
# more is refused by name.
{
    printf '#include <stdio.h>\n\n#ct-raw\n'
    awk 'BEGIN { for (i = 0; i < 65537; i++) printf "x"; printf "\n" }'
    printf '#ct-endraw\n\nint main(void) { return 0; }\n'
} > "$work/raw-big.ct"
if "$work/ct-ast" "$work/raw-big.ct" -o "$work/raw-big.c" \
        >"$work/raw-big.out" 2>"$work/raw-big.err"; then
    bad "raw cap" "an over-long block was accepted"
elif grep -q "raw block exceeds 65536 bytes" "$work/raw-big.err"; then
    ok "raw (the 65536-byte formal cap)"
else
    bad "raw cap" "$(cat "$work/raw-big.err")"
fi

# The four raw diagnostics are pinned verbatim; the generic errors loop also
# sweeps them for the positioned shape.
for pair in \
    "raw_unclosed|unclosed #ct-raw (expected #ct-endraw)" \
    "raw_not_line_start|#ct-raw must start at column 1" \
    "raw_stray_endraw|#ct-endraw without #ct-raw" \
    "raw_end_trailing|unexpected text after #ct-endraw"
do
    cf="${pair%%|*}"
    cfmsg="${pair#*|}"
    if "$work/ct-ast" "test/ast/errors/$cf.ct" -o "$work/$cf.c" \
            >"$work/$cf.out" 2>"$work/$cf.err"; then
        bad "raw: $cf" "expected a non-zero exit"
    elif grep -Fq "$cfmsg" "$work/$cf.err"; then
        ok "raw ($cf)"
    else
        bad "raw: $cf" "$(cat "$work/$cf.err")"
    fi
done

echo
echo "== bindings (Phase 12: the fake HAL demo) =="
# A binding is plain CT - a pass-through include, a mirrored trait / struct, a
# declared global instance and a `map` - so no language feature is involved.
# Build mode must emit the wrappers and the vtable into the unit that declares
# the map (12.1 fixed a gap where they were only emitted in compile mode).
bd=test/bindings/mock-hal
rm -rf "$work/bind"
mkdir -p "$work/bind"
if ! "$work/ct-ast" build --emit-c "$bd/demo.ct" -o "$work/bind" >"$work/bind.out" 2>"$work/bind.err"; then
    bad "test/bindings/mock-hal" "ct-ast failed: $(cat "$work/bind.err")"
elif ! grep -q "ct_uart1_Controller_vtable" "$work/bind/uart.c"; then
    bad "test/bindings/mock-hal" "the map vtable was not emitted into the declaring unit"
elif ! "$CC" -Wall -Wextra -std=c99 -I "$bd" "$work/bind"/*.c "$bd/mock_hal_impl.c" \
        -o "$work/bind.bin" 2>"$work/bind.cc"; then
    bad "test/bindings/mock-hal" "generated C did not build warning-free: $(cat "$work/bind.cc")"
elif ! "$work/bind.bin" >"$work/bind.stdout" 2>&1; then
    bad "test/bindings/mock-hal" "the program exited non-zero"
elif ! cmp -s "$work/bind.stdout" "$bd/demo.expected.out"; then
    bad "test/bindings/mock-hal" "program output differs: $(cat "$work/bind.stdout")"
else
    ok "test/bindings/mock-hal"
fi

echo
echo "== corpus equivalence (9.7: test/cases + examples) =="
# D34: exit status + a warning-free build + identical program output. Golden
# `.c` / `.h` files are not compared; a case without `expected.out` is judged
# compile-only (`03_passthrough` / `04_signatures` have no `main`). A dialect
# demo is expanded by its plugins first: ct-ast, like ct, never sees the DSL.
# A file may mix several dialects, so every distinct marker is routed in
# first-appearance order (each plugin passes foreign blocks through).
#
# A plugin is an ordinary executable, not necessarily a shell script: the
# contract promises "any language", so the gate must not wrap it in `sh`. An
# executable file is run directly (the kernel applies its shebang); otherwise
# its shebang line names the interpreter; only a file with neither falls back
# to POSIX sh.
run_plugin() {
    _plugin=$1
    _input=$2
    if [ -x "$_plugin" ]; then
        "$_plugin" "$_input"
        return
    fi
    _interp=$(sed -n '1s/^#![[:space:]]*//p' "$_plugin")
    if [ -z "$_interp" ]; then
        _interp=sh
    fi
    # A shebang names an interpreter plus optional arguments (`/usr/bin/env
    # python3`), so splitting on whitespace is intended.
    # shellcheck disable=SC2086
    $_interp "$_plugin" "$_input"
}

ci=0
for ct in test/cases/*.ct examples/*/*.ct; do
    dir=$(dirname "$ct")
    name=$(basename "$ct" .ct)
    ci=$((ci + 1))
    label="$ct"
    src="$ct"
    exp_out="$dir/$name.expected.out"

    if [ -d "$dir/ct-dialects" ]; then
        dialects=$(sed -n 's|^//@ct-dialect:[[:space:]]*||p' "$ct" | tr -d ' ' | awk '!seen[$0]++')
        cp "$ct" "$work/corp-$ci.ct"
        src="$work/corp-$ci.ct"
        broken=0
        for dialect in $dialects; do
            base="$dir/ct-dialects/$(printf '%s' "$dialect" | tr / -)"
            plugin="$base.sh"
            if [ ! -f "$plugin" ]; then
                # `<name>.sh` stays the convention; any other `<name>.*` is
                # accepted so a plugin can carry its language's suffix.
                for cand in "$base".*; do
                    if [ -f "$cand" ]; then plugin=$cand; fi
                    break
                done
            fi
            if [ -z "$dialect" ] || [ ! -f "$plugin" ]; then
                bad "$label" "no plugin for dialect '$dialect' (expected $base.sh or $base.*)"
                broken=1
                break
            fi
            if ! run_plugin "$plugin" "$src" >"$work/corp-$ci.step.ct" 2>"$work/corp-$ci.err"; then
                bad "$label" "the expander for '$dialect' failed: $(cat "$work/corp-$ci.err")"
                broken=1
                break
            fi
            mv "$work/corp-$ci.step.ct" "$src"
        done
        if [ "$broken" -ne 0 ]; then continue; fi
    fi
    if ! "$work/ct-ast" "$src" -o "$work/corp-$ci.c" \
            >"$work/corp-$ci.out" 2>"$work/corp-$ci.err"; then
        bad "$label" "ct-ast failed: $(cat "$work/corp-$ci.err")"
        continue
    fi
    if ! "$CC" -Wall -Wextra -std=c99 -c "$work/corp-$ci.c" -o "$work/corp-$ci.o" \
            2>"$work/corp-$ci.cc"; then
        bad "$label" "the generated C does not compile: $(cat "$work/corp-$ci.cc")"
        continue
    fi
    if [ ! -f "$exp_out" ]; then
        ok "$label (compile only)"
        continue
    fi
    if ! "$CC" -Wall -Wextra -std=c99 "$work/corp-$ci.c" -o "$work/corp-$ci.bin" \
            2>"$work/corp-$ci.cc2"; then
        bad "$label" "the generated C does not link: $(cat "$work/corp-$ci.cc2")"
        continue
    fi
    if ! "$work/corp-$ci.bin" >"$work/corp-$ci.stdout" 2>&1; then
        bad "$label" "the program exited non-zero"
        continue
    fi
    if ! cmp -s "$work/corp-$ci.stdout" "$exp_out"; then
        bad "$label" "program output differs from $exp_out"
        continue
    fi
    ok "$label"
done

echo
echo "== TIR typed shadow (S1b-S1: V1-V4, byte-identical) =="
if bash test/ir/run.sh "$work/ct-ast" >"$work/ir.out" 2>"$work/ir.err"; then
    ok "S1b-S1 TIR shadow ($(tail -1 "$work/ir.out"))"
else
    bad "S1b-S1 TIR shadow" \
        "$(tail -6 "$work/ir.out" "$work/ir.err" 2>/dev/null | tr '\n' ' ')"
    sed 's/^/    /' "$work/ir.out" "$work/ir.err" 2>/dev/null | head -20
fi

echo
echo "== module cases (build -> cc -> run -> compare) =="
mod="$work/mod"
rm -rf "$mod-split"
mkdir -p "$mod-split"
if "$work/ct-ast" build --emit-c test/modules/split/main.ct -o "$mod-split" \
        >"$work/msplit.out" 2>"$work/msplit.err" \
   && [ -f "$mod-split/shapes.h" ] && [ -f "$mod-split/impl_dog.h" ] \
   && [ ! -f "$mod-split/main.h" ] \
   && "$CC" -Wall -Wextra -std=c99 "$mod-split"/*.c -o "$work/msplit.bin" 2>"$work/msplit.cc" \
   && "$work/msplit.bin" >"$work/msplit.stdout" 2>&1 \
   && cmp -s "$work/msplit.stdout" test/modules/split/expected.out; then
    ok "split (import + pub routing + cross-unit dispatch; only .h.ct units write a header)"
else
    bad "split" "$(cat "$work/msplit.err" "$work/msplit.cc" "$work/msplit.stdout")"
fi

# E34-4 (P34 S5b): a `pub struct` with a non-generic inherent impl. The owner
# defines `ct_Counter_get` once with external linkage; the consumer carries only
# an undefined reference and takes the prototype from the owner's header.
rm -rf "$mod-inh"
mkdir -p "$mod-inh"
if "$work/ct-ast" build --emit-c test/modules/p34_inherent/main.ct -o "$mod-inh" \
        >"$work/minh.out" 2>"$work/minh.err" \
   && "$CC" -Wall -Wextra -std=c99 "$mod-inh"/*.c -o "$work/minh.bin" 2>"$work/minh.cc" \
   && "$work/minh.bin" >"$work/minh.stdout" 2>&1 \
   && cmp -s "$work/minh.stdout" test/modules/p34_inherent/expected.out; then
    ok "p34_inherent (cross-unit inherent methods run)"
else
    bad "p34_inherent" "$(cat "$work/minh.err" "$work/minh.cc" "$work/minh.stdout" 2>/dev/null)"
fi
if "$CC" -std=c99 -I "$mod-inh" -c "$mod-inh/lib.c" -o "$work/minh-lib.o" 2>"$work/minh-lib.cc" \
   && "$CC" -std=c99 -I "$mod-inh" -c "$mod-inh/main.c" -o "$work/minh-main.o" 2>>"$work/minh-lib.cc"; then
    n="$(nm "$work/minh-lib.o" 2>/dev/null | awk '$0 ~ /^[0-9a-fA-F]+ T _?ct_Counter_get$/ { c++ } END { print c + 0 }')"
    [ "$n" = 1 ] && ok "p34_inherent_nm_owner (ct_Counter_get defined once, external)" \
        || bad "p34_inherent_nm_owner" "$(nm "$work/minh-lib.o" 2>/dev/null | grep -i counter | head -3)"
    n="$(nm "$work/minh-main.o" 2>/dev/null | awk '$0 ~ /^[[:space:]]+U _?ct_Counter_get$/ { c++ } END { print c + 0 }')"
    [ "$n" = 1 ] && ok "p34_inherent_nm_consumer (the consumer calls by symbol)" \
        || bad "p34_inherent_nm_consumer" "$(nm "$work/minh-main.o" 2>/dev/null | grep -i counter | head -3)"
    n="$(grep -c '^int ct_Counter_get(struct Counter \*);$' "$mod-inh/lib.h" 2>/dev/null)"
    [ "$n" = 1 ] && ok "p34_inherent_proto (the header spells struct Counter *)" \
        || bad "p34_inherent_proto" "$(grep 'ct_Counter_get' "$mod-inh/lib.h" 2>/dev/null | head -2)"
else
    bad "p34_inherent_objects" "$(head -3 "$work/minh-lib.cc")"
fi

# E34-7 (P34 S8): `Point` lives in the consumer unit, so the `Option<Point>`
# layout and its methods move there too; the layer's header keeps a forward
# declaration only (the field would be incomplete there).
rm -rf "$mod-optp"
mkdir -p "$mod-optp"
if "$work/ct-ast" build --emit-c test/modules/p34_option_point/main.ct -o "$mod-optp" \
        >"$work/moptp.out" 2>"$work/moptp.err" \
   && "$CC" -Wall -Wextra -std=c99 -I "$mod-optp" "$mod-optp"/*.c -o "$work/moptp.bin" \
        2>"$work/moptp.cc" \
   && "$work/moptp.bin" >"$work/moptp.stdout" 2>&1 \
   && cmp -s "$work/moptp.stdout" test/modules/p34_option_point/expected.out; then
    ok "p34_option_point (Option<Point> cross-unit run)"
else
    bad "p34_option_point" "$(cat "$work/moptp.err" "$work/moptp.cc" "$work/moptp.stdout" 2>/dev/null)"
fi
n="$(grep -c '^struct Option_Point {$' "$mod-optp/main.c" 2>/dev/null)"
[ "$n" = 1 ] && ok "p34_option_point_product (struct Option_Point in the consumer)" \
    || bad "p34_option_point_product" "$(grep 'Option_Point' "$mod-optp"/*.c "$mod-optp"/*.h 2>/dev/null | head -3)"
n="$(grep -c '^struct Option_Point {$' "$mod-optp/ct_runtime.h" 2>/dev/null)"
[ "$n" = 0 ] && ok "p34_option_point_layer (the layer header keeps only the forward declaration)" \
    || bad "p34_option_point_layer" "the layer header defines the instance layout"

# v1-PH-2 S6b: unit-scoped shadowing of the built-in `Option` / `Result`.
# `optlib.h.ct` declares `pub enum Option<T>` and `legacy.h.ct` keeps the
# built-in `Option<int>` / `Result<int, char *>`; both live in one program.
# The C tags must stay apart (`ct_adt_Option_int` vs `Option_int`) and the run
# must see the user's constructor/pattern/method in `main` and the built-in
# layout in `legacy`.
rm -rf "$mod-s6bshadow"
mkdir -p "$mod-s6bshadow"
if "$work/ct-ast" build --emit-c test/modules/s6b_shadow/main.ct -o "$mod-s6bshadow" \
        >"$work/m6bs.out" 2>"$work/m6bs.err" \
   && "$CC" -Wall -Wextra -std=c99 -I "$mod-s6bshadow" "$mod-s6bshadow"/*.c \
        -o "$work/m6bs.bin" 2>"$work/m6bs.cc" \
   && "$work/m6bs.bin" >"$work/m6bs.stdout" 2>&1 \
   && cmp -s "$work/m6bs.stdout" test/modules/s6b_shadow/expected.out; then
    ok "s6b_shadow (unit-scoped Option/Result shadowing, cross-unit)"
else
    bad "s6b_shadow" "$(cat "$work/m6bs.err" "$work/m6bs.cc" "$work/m6bs.stdout" 2>/dev/null)"
fi
n="$(grep -c '^struct ct_adt_Option_int {$' "$mod-s6bshadow/optlib.h" 2>/dev/null)"
[ "$n" = 1 ] && ok "s6b_shadow_user_tag (user ADT layout is ct_adt_Option_int)" \
    || bad "s6b_shadow_user_tag" "$(grep 'ct_adt_Option_int' "$mod-s6bshadow"/*.h 2>/dev/null | head -3)"
n="$(grep -c '^struct Option_int {$' "$mod-s6bshadow/ct_runtime.h" 2>/dev/null)"
[ "$n" = 1 ] && ok "s6b_shadow_builtin_tag (built-in layout keeps Option_int)" \
    || bad "s6b_shadow_builtin_tag" "$(grep 'struct Option_int' "$mod-s6bshadow"/Option.h 2>/dev/null | head -3)"
n="$(grep -c 'ct_adt_Option_int_get_or' "$mod-s6bshadow/main.c" 2>/dev/null)"
[ "$n" = 1 ] && ok "s6b_shadow_user_method (main calls the user ADT method)" \
    || bad "s6b_shadow_user_method" "$(grep 'get_or' "$mod-s6bshadow/main.c" 2>/dev/null | head -3)"
n="$(grep -c '^struct ct_adt_Option_int {' "$mod-s6bshadow/legacy.c" 2>/dev/null)"
[ "$n" = 0 ] && ok "s6b_shadow_legacy_builtin (legacy.c stays on the built-in layout)" \
    || bad "s6b_shadow_legacy_builtin" "legacy.c defined the user ADT layout"

# E34-11 (P34 S6): the generated header carries types and declarations only, a
# generic instance is defined once per object, and the cache key is
# directional -- two clean builds of the same source agree byte for byte, while
# touching an imported header changes the consumer's key.
rm -rf "$work/cache-src" "$mod-cache-a" "$mod-cache-b"
mkdir -p "$work/cache-src" "$mod-cache-a" "$mod-cache-b"
cp test/modules/p34_inherent/main.ct test/modules/p34_inherent/lib.h.ct \
   test/modules/p34_inherent/expected.out "$work/cache-src/"
if "$work/ct-ast" build --emit-c "$work/cache-src/main.ct" -o "$mod-cache-a" \
        >"$work/mcache-a.out" 2>"$work/mcache-a.err" \
   && "$work/ct-ast" build --emit-c "$work/cache-src/main.ct" -o "$mod-cache-b" \
        >"$work/mcache-b.out" 2>"$work/mcache-b.err"; then
    if cmp -s "$mod-cache-a/.ctcache/main.c.key" "$mod-cache-b/.ctcache/main.c.key" \
       && cmp -s "$mod-cache-a/.ctcache/lib.c.key" "$mod-cache-b/.ctcache/lib.c.key"; then
        ok "p34_cache_same (two clean builds share every key)"
    else
        bad "p34_cache_same" "keys differ: $(diff "$mod-cache-a/.ctcache/main.c.key" "$mod-cache-b/.ctcache/main.c.key" 2>/dev/null | head -2)"
    fi
    hdr_bad="$(grep -nE '^[a-z][a-z ]*[a-z0-9_]+\(.*\) \{$' "$mod-cache-a/lib.h" 2>/dev/null | head -2)"
    if grep -q '^struct Counter {$' "$mod-cache-a/lib.h" 2>/dev/null && [ -z "$hdr_bad" ]; then
        ok "p34_cache_header (the header carries types and declarations only)"
    else
        bad "p34_cache_header" "$hdr_bad"
    fi
    before="$(stat -c %Y "$work/cache-src/lib.h.ct" 2>/dev/null || stat -f %m "$work/cache-src/lib.h.ct")"
    touch -m -t 203001010000 "$work/cache-src/lib.h.ct"
    after="$(stat -c %Y "$work/cache-src/lib.h.ct" 2>/dev/null || stat -f %m "$work/cache-src/lib.h.ct")"
    if [ "$before" != "$after" ]; then
        ok "p34_cache_mtime (touch moved the source stamp)"
    else
        bad "p34_cache_mtime" "$before"
    fi
    if "$work/ct-ast" build --emit-c "$work/cache-src/main.ct" -o "$mod-cache-b" \
            >"$work/mcache-b2.out" 2>"$work/mcache-b2.err"; then
        if ! cmp -s "$mod-cache-a/.ctcache/main.c.key" "$mod-cache-b/.ctcache/main.c.key"; then
            ok "p34_cache_dep (touching an imported header changes the consumer key)"
        else
            bad "p34_cache_dep" "$(cat "$mod-cache-a/.ctcache/main.c.key")"
        fi
        if cmp -s "$mod-cache-a/lib.c" "$mod-cache-b/lib.c"; then
            ok "p34_cache_stable (a re-keyed rebuild keeps the product bytes)"
        else
            bad "p34_cache_stable" "$(diff "$mod-cache-a/lib.c" "$mod-cache-b/lib.c" 2>/dev/null | head -3)"
        fi
    else
        bad "p34_cache_dep" "$(head -2 "$work/mcache-b2.err")"
    fi
else
    bad "p34_cache_same" "$(cat "$work/mcache-a.err" "$work/mcache-b.err" 2>/dev/null | head -2)"
fi
rm -rf "$mod-p34i-obj"
mkdir -p "$mod-p34i-obj"
if "$work/ct-ast" build --emit-c test/modules/p34_pub_generic/main.ct -o "$mod-p34i-obj" \
        >"$work/mp34i.out" 2>"$work/mp34i.err" \
   && "$CC" -std=c99 -I "$mod-p34i-obj" -c "$mod-p34i-obj/lib.c" -o "$work/mp34i-lib.o" \
        >"$work/mp34i.cc" 2>&1 \
   && "$CC" -std=c99 -I "$mod-p34i-obj" -c "$mod-p34i-obj/main.c" -o "$work/mp34i-main.o" \
        >>"$work/mp34i.cc" 2>&1; then
    n="$(nm "$work/mp34i-lib.o" 2>/dev/null | awk '$0 ~ /^[0-9a-fA-F]+ t _?id__ct[0-9]+$/ { c++ } END { print c + 0 }')"
    [ "$n" = 1 ] && ok "p34_inst_once_lib (the owner defines one id instance)" \
        || bad "p34_inst_once_lib" "$(nm "$work/mp34i-lib.o" 2>/dev/null | grep 'id__ct' | head -3)"
    n="$(nm "$work/mp34i-main.o" 2>/dev/null | awk '$0 ~ /^[0-9a-fA-F]+ t _?id__ct[0-9]+$/ { c++ } END { print c + 0 }')"
    [ "$n" = 1 ] && ok "p34_inst_once_main (the consumer defines one id instance)" \
        || bad "p34_inst_once_main" "$(nm "$work/mp34i-main.o" 2>/dev/null | grep 'id__ct' | head -3)"
else
    bad "p34_inst_once" "$(cat "$work/mp34i.err" "$work/mp34i.cc" 2>/dev/null | head -3)"
fi


# E34-2a / TEST-18 (P34 S3a): the `pub` generic templates now live in `.h.ct`
# headers and are instantiated by a consumer, so a leaked type parameter would
# land in a module product -- a blind spot before this slice. Each fixture gets
# its own output directory; an empty directory fails as loudly as a leak,
# otherwise the scan would pass over nothing.
rm -rf "$mod-p34g" "$mod-p34b"
mkdir -p "$mod-p34g" "$mod-p34b"
if "$work/ct-ast" build --emit-c test/modules/p34_pub_generic/main.ct -o "$mod-p34g" \
        >"$work/mp34g.out" 2>"$work/mp34g.err" \
   && "$work/ct-ast" build --emit-c test/modules/p34_pub_bound/main.ct -o "$mod-p34b" \
        >"$work/mp34b.out" 2>"$work/mp34b.err"; then
    d="$mod-p34g"
    if ( set -- "$d"/*.c && [ -f "$1" ] ); then
        tp="$(for f in "$d"/*.c; do tparam_residue "$f" $(fixture_sources test/modules/p34_pub_generic); done)"
        [ -z "$tp" ] || bad p34_pub_generic "$tp"
    else
        bad p34_pub_generic "no product"
    fi
    d="$mod-p34b"
    if ( set -- "$d"/*.c && [ -f "$1" ] ); then
        tp="$(for f in "$d"/*.c; do tparam_residue "$f" $(fixture_sources test/modules/p34_pub_bound); done)"
        [ -z "$tp" ] || bad p34_pub_bound "$tp"
    else
        bad p34_pub_bound "no product"
    fi
else
    bad p34_pub_generic "$(cat "$work/mp34g.err" "$work/mp34b.err" 2>/dev/null | head -2)"
fi

# The positive pair only fires when the scanner works; a silent scanner looks
# exactly like clean products. A hand-written dirty instance body keeps that
# failure mode red (E34-2a): the scan must report the leaked `T`, and the
# `*)` branch keeps an empty or unexpected string from passing by accident.
tp="$(tparam_residue test/probes/p34_residue_dirty.c $(fixture_sources test/modules/p34_pub_generic))"
if [ -z "$tp" ]; then
    bad p34_residue_dirty "the scanner stayed silent on a hand-written leak"
else
    case "$tp" in
        *"T(1)"*) ok "p34_residue_dirty (a hand-written module leak is reported)" ;;
        *) bad p34_residue_dirty "$tp" ;;
    esac
fi

rm -rf "$mod-ns"
mkdir -p "$mod-ns"
if "$work/ct-ast" build --emit-c --ns-root test/modules/ns_dir/src \
        test/modules/ns_dir/src/main.ct test/modules/ns_dir/src/plain/extra.h.ct \
        -o "$mod-ns" >"$work/mns.out" 2>"$work/mns.err" \
   && "$CC" -Wall -Wextra -std=c99 "$mod-ns"/*.c -o "$work/mns.bin" 2>"$work/mns.cc" \
   && "$work/mns.bin" >"$work/mns.stdout" 2>&1 \
   && cmp -s "$work/mns.stdout" test/modules/ns_dir/expected.out; then
    ok "ns_dir (namespace + --ns-root + import a::b)"
else
    bad "ns_dir" "$(cat "$work/mns.err" "$work/mns.cc" "$work/mns.stdout")"
fi

rm -rf "$mod-alias"
mkdir -p "$mod-alias"
if "$work/ct-ast" build --emit-c --ns-root test/modules/alias/src \
        test/modules/alias/src/main.ct -o "$mod-alias" \
        >"$work/malias.out" 2>"$work/malias.err" \
   && "$CC" -Wall -Wextra -std=c99 "$mod-alias"/*.c -o "$work/malias.bin" 2>"$work/malias.cc" \
   && "$work/malias.bin" >"$work/malias.stdout" 2>&1 \
   && cmp -s "$work/malias.stdout" test/modules/alias/expected.out; then
    ok "alias (namespace A::B; + import a::b::C)"
else
    bad "alias" "$(cat "$work/malias.err" "$work/malias.cc" "$work/malias.stdout")"
fi

rm -rf "$work/mod-nsf"
mkdir -p "$work/mod-nsf"
if "$work/ct-ast" build --emit-c --ns-root test/modules/ns_funcs/src \
        test/modules/ns_funcs/src/main.ct -o "$work/mod-nsf" \
        >"$work/mnsf.out" 2>"$work/mnsf.err" \
   && "$CC" -Wall -Wextra -std=c99 "$work/mod-nsf"/*.c -o "$work/mnsf.bin" 2>"$work/mnsf.cc" \
   && "$work/mnsf.bin" >"$work/mnsf.stdout" 2>&1 \
   && cmp -s "$work/mnsf.stdout" test/modules/ns_funcs/expected.out; then
    ok "ns_funcs (pub functions mangled by namespace; a::size and b::size coexist)"
else
    bad "ns_funcs" "$(cat "$work/mnsf.err" "$work/mnsf.cc" "$work/mnsf.stdout")"
fi

rm -rf "$work/mod-nsq"
mkdir -p "$work/mod-nsq"
if "$work/ct-ast" build --emit-c --ns-root test/modules/ns_qual/src \
        test/modules/ns_qual/src/main.ct -o "$work/mod-nsq" \
        >"$work/mnsq.out" 2>"$work/mnsq.err" \
   && "$CC" -Wall -Wextra -std=c99 "$work/mod-nsq"/*.c -o "$work/mnsq.bin" 2>"$work/mnsq.cc" \
   && "$work/mnsq.bin" >"$work/mnsq.stdout" 2>&1 \
   && cmp -s "$work/mnsq.stdout" test/modules/ns_qual/expected.out; then
    ok "ns_qual (Point::size() and app::size() both reach app_size)"
else
    bad "ns_qual" "$(cat "$work/mnsq.err" "$work/mnsq.cc" "$work/mnsq.stdout")"
fi

rm -rf "$mod-inc"
mkdir -p "$mod-inc"
if "$work/ct-ast" build --emit-c test/modules/inc/main.ct -I test/modules/inc/extra \
        -o "$mod-inc" >"$work/minc.out" 2>"$work/minc.err" \
   && "$CC" -Wall -Wextra -std=c99 "$mod-inc"/*.c -o "$work/minc.bin" 2>"$work/minc.cc" \
   && "$work/minc.bin" >"$work/minc.stdout" 2>&1 \
   && cmp -s "$work/minc.stdout" test/modules/inc/expected.out; then
    ok "inc (-I import root)"
else
    bad "inc" "$(cat "$work/minc.err" "$work/minc.cc" "$work/minc.stdout")"
fi

# P20-03: a type-host mapped call is checked against the binding it expands to,
# in every position -- including a bare statement call, which never reaches the
# type pass. `ok.ct` must stay warning-free; the negatives pin both counts.
rm -rf "$mod-hta"
mkdir -p "$mod-hta"
if "$work/ct-ast" build --emit-c -I test/modules/map_unit_type \
        test/modules/p20_type_host_arity/ok.ct -o "$mod-hta" \
        >"$work/mhta.out" 2>"$work/mhta.err" \
   && ! grep -qF "arity mismatch" "$work/mhta.err" \
   && "$CC" -Wall -Wextra -std=c99 -I test/modules/map_unit_type/ctypes \
        "$mod-hta"/*.c -o "$work/mhta.bin" 2>"$work/mhta.cc" \
   && "$work/mhta.bin" >"$work/mhta.stdout" 2>&1 \
   && cmp -s "$work/mhta.stdout" test/modules/p20_type_host_arity/ok.expected.out; then
    ok "p20_type_host_arity_ok (statement, initialiser, condition, nested)"
else
    bad "p20_type_host_arity_ok" "$(cat "$work/mhta.err" "$work/mhta.cc" "$work/mhta.stdout" 2>/dev/null | head -5)"
fi

rm -rf "$mod-htf"
mkdir -p "$mod-htf"
# A shortage is already fatal when the recipe is expanded ("a map call has
# fewer arguments than its binding"), and a failed build drops the recorded
# warnings, so the build case pins that message rather than the warning.
# `--check-level=warn` keeps the type level out of this p20 assertion (the S3
# default `error` would otherwise report the arity record first).
if "$work/ct-ast" build --emit-c --check-level=warn -I test/modules/map_unit_type \
        test/modules/p20_type_host_arity/few.ct -o "$mod-htf" \
        >"$work/mhtf.out" 2>"$work/mhtf.err"; then
    bad "p20_type_host_arity_few" "expected a non-zero exit"
elif grep -qF "a map call has fewer arguments than its binding" "$work/mhtf.err"; then
    ok "p20_type_host_arity_few (a bare statement call one argument short)"
else
    bad "p20_type_host_arity_few" "$(head -2 "$work/mhtf.err")"
fi

rm -rf "$mod-htm"
mkdir -p "$mod-htm"
if "$work/ct-ast" build --emit-c --check-level=warn -I test/modules/map_unit_type \
        test/modules/p20_type_host_arity/more.ct -o "$mod-htm" \
        >"$work/mhtm.out" 2>"$work/mhtm.err" \
   && grep -qF "warning: arity mismatch: 'toLong' takes 1 argument(s), 2 given" "$work/mhtm.err"; then
    ok "p20_type_host_arity_more (one argument too many, nested in a call)"
else
    bad "p20_type_host_arity_more" "$(cat "$work/mhtm.err" 2>/dev/null | head -5)"
fi

# A type-host recipe expands as a straight textual substitution and names its
# receiver once, so a call result in an argument position is legal and must not
# be materialised into `_ct_tmpN`: `hoist_scan` used to reject it as a temporary
# receiver, although only dynamic dispatch needs a temporary there.
rm -rf "$mod-htc"
mkdir -p "$mod-htc"
if "$work/ct-ast" build --emit-c -I test/modules/map_unit_type \
        test/modules/p20_type_host_call_arg/ok.ct -o "$mod-htc" \
        >"$work/mhtc.out" 2>"$work/mhtc.err" \
   && grep -qF "atoi((ct_mkname()))" "$mod-htc"/*.c \
   && ! grep -qF "_ct_tmp" "$mod-htc"/*.c \
   && "$CC" -Wall -Wextra -std=c99 -I test/modules/map_unit_type/ctypes \
        "$mod-htc"/*.c -o "$work/mhtc.bin" 2>"$work/mhtc.cc" \
   && "$work/mhtc.bin" >"$work/mhtc.stdout" 2>&1 \
   && cmp -s "$work/mhtc.stdout" test/modules/p20_type_host_call_arg/ok.expected.out; then
    ok "p20_type_host_call_arg (a call result as receiver, no _ct_tmp)"
else
    bad "p20_type_host_call_arg" "$(cat "$work/mhtc.err" "$work/mhtc.cc" "$work/mhtc.stdout" 2>/dev/null | head -5)"
fi

# Phase 25.1 + SH-60: a static map's method signature is enforced at the call
# site in every form, not only by arity. `p25_static_argtype` binds one host per
# form -- `P` is a type host (`aux == 6` and `Trait::method(recv, ...)`), `Q` a
# namespace host (`ns::Trait::method` and `ns::method`). A compatible actual stays
# silent; a confident mismatch is a hard error (SH-60): the recipe splices the
# actual into the emitted call and `ct check` never sees an imported mapping
# unit, so a warning would let the bad call reach C or the runtime.
p25=test/modules/p25_static_argtype

rm -rf "$work/p25ok"
mkdir -p "$work/p25ok"
if "$work/ct-ast" build --emit-c -I "$p25" "$p25/ok.ct" -o "$work/p25ok" \
        >"$work/p25ok.out" 2>"$work/p25ok.err" \
   && ! grep -qF "type mismatch" "$work/p25ok.err"; then
    ok "p25_static_argtype_ok (all four forms, no false positive)"
else
    bad "p25_static_argtype_ok" "$(head -5 "$work/p25ok.err" 2>/dev/null)"
fi

# aux == 6: type-host dot call.
rm -rf "$work/p25a6"
mkdir -p "$work/p25a6"
if ! "$work/ct-ast" build --emit-c -I "$p25" "$p25/aux6.ct" -o "$work/p25a6" \
        >"$work/p25a6.out" 2>"$work/p25a6.err" \
   && grep -qF "error: type mismatch: 'probe_find' argument 1: expected 'char *', got 'int'" \
        "$work/p25a6.err"; then
    ok "p25_static_argtype_aux6 (type-host dot call compares its actual)"
else
    bad "p25_static_argtype_aux6" "$(head -5 "$work/p25a6.err" 2>/dev/null)"
fi

# qf == 3: `ns::Trait::method(...)`.
rm -rf "$work/p25q3"
mkdir -p "$work/p25q3"
if ! "$work/ct-ast" build --emit-c -I "$p25" "$p25/q3.ct" -o "$work/p25q3" \
        >"$work/p25q3.out" 2>"$work/p25q3.err" \
   && grep -qF "error: type mismatch: 'g' argument 1: expected 'char *', got 'int'" \
        "$work/p25q3.err"; then
    ok "p25_static_argtype_q3 (ns::Trait::method compares its actual)"
else
    bad "p25_static_argtype_q3" "$(head -5 "$work/p25q3.err" 2>/dev/null)"
fi

# qf == 4: `ns::method(...)` with the trait segment elided.
rm -rf "$work/p25q4"
mkdir -p "$work/p25q4"
if ! "$work/ct-ast" build --emit-c -I "$p25" "$p25/q4.ct" -o "$work/p25q4" \
        >"$work/p25q4.out" 2>"$work/p25q4.err" \
   && grep -qF "error: type mismatch: 'f' argument 1: expected 'char *', got 'int'" \
        "$work/p25q4.err"; then
    ok "p25_static_argtype_q4 (ns::method compares its actual)"
else
    bad "p25_static_argtype_q4" "$(head -5 "$work/p25q4.err" 2>/dev/null)"
fi

# qf == 5: `Trait::method(recv, ...)`; the receiver stays out of the comparison.
rm -rf "$work/p25q5"
mkdir -p "$work/p25q5"
if ! "$work/ct-ast" build --emit-c -I "$p25" "$p25/q5.ct" -o "$work/p25q5" \
        >"$work/p25q5.out" 2>"$work/p25q5.err" \
   && grep -qF "error: type mismatch: 'probe_find' argument 1: expected 'char *', got 'int'" \
        "$work/p25q5.err"; then
    ok "p25_static_argtype_q5 (Trait::method compares the tail, not the receiver)"
else
    bad "p25_static_argtype_q5" "$(head -5 "$work/p25q5.err" 2>/dev/null)"
fi

# SH-60 (2a) regression: the confident static mismatch stays a hard error at
# every --check-level (the recipe splices the actual into the generated call)
# and through `ct check`, which now walks the import graph. A later change
# that turns it back into a warning makes these assertions red.
for lvl in off warn error; do
    rm -rf "$work/sh60a_$lvl"
    mkdir -p "$work/sh60a_$lvl"
    if ! "$work/ct-ast" build --emit-c --check-level="$lvl" -I "$p25" "$p25/aux6.ct" \
            -o "$work/sh60a_$lvl" >"$work/sh60a_$lvl.out" 2>"$work/sh60a_$lvl.err" \
       && grep -qF "error: type mismatch: 'probe_find' argument 1: expected 'char *', got 'int'" \
            "$work/sh60a_$lvl.err"; then
        ok "sh60_2a_hard_at_check_level_$lvl (still an error, not a warning)"
    else
        bad "sh60_2a_hard_at_check_level_$lvl" "$(head -3 "$work/sh60a_$lvl.err" 2>/dev/null)"
    fi
done
if "$work/ct-ast" check "$p25/aux6.ct" >"$work/sh60a_chk.out" 2>"$work/sh60a_chk.err"; then
    bad "sh60_2a_check_entry" "expected a non-zero exit"
elif grep -qF "error: type mismatch: 'probe_find' argument 1: expected 'char *', got 'int'" \
        "$work/sh60a_chk.err"; then
    ok "sh60_2a_check_entry (\`ct check\` sees the imported mapping unit)"
else
    bad "sh60_2a_check_entry" "$(head -3 "$work/sh60a_chk.err" 2>/dev/null)"
fi

# SH-60 / D-60-1: a `mut` static method writes its receiver. A literal or a
# top-level const receiver is a warning in build mode and an error under
# `ct check`; a read method and a mutable buffer stay silent. `mut` is only
# valid on a `.m.ct` trait method and only postfix.
sh60=test/modules/sh60_recv_mut

rm -rf "$work/sh60ok"
mkdir -p "$work/sh60ok"
if "$work/ct-ast" build --emit-c -I "$sh60" "$sh60/ok.ct" -o "$work/sh60ok" \
        >"$work/sh60ok.out" 2>"$work/sh60ok.err" \
   && ! grep -qF "writes its receiver" "$work/sh60ok.err"; then
    ok "sh60_recv_ok (read on literal/const and write on a buffer stay silent)"
else
    bad "sh60_recv_ok" "$(cat "$work/sh60ok.err" 2>/dev/null | head -3)"
fi

rm -rf "$work/sh60lit"
mkdir -p "$work/sh60lit"
if "$work/ct-ast" build --emit-c -I "$sh60" "$sh60/bad_literal.ct" -o "$work/sh60lit" \
        >"$work/sh60lit.out" 2>"$work/sh60lit.err" \
   && grep -qF "warning: 'toUpper' writes its receiver, but the receiver is a literal" \
        "$work/sh60lit.err"; then
    ok "sh60_recv_literal_warns (build stays rc=0 and names the method)"
else
    bad "sh60_recv_literal_warns" "$(cat "$work/sh60lit.err" 2>/dev/null | head -3)"
fi
if "$work/ct-ast" check "$sh60/bad_literal.ct" >"$work/sh60litc.out" 2>"$work/sh60litc.err"; then
    bad "sh60_recv_literal_check" "expected a non-zero exit"
elif grep -qF "error: 'toUpper' writes its receiver, but the receiver is a literal" \
        "$work/sh60litc.err"; then
    ok "sh60_recv_literal_check (same record is an error under \`ct check\`)"
else
    bad "sh60_recv_literal_check" "$(head -3 "$work/sh60litc.err" 2>/dev/null)"
fi

if "$work/ct-ast" build --emit-c -I "$sh60" "$sh60/bad_const.ct" -o "$work/sh60lit" \
        >"$work/sh60const.out" 2>"$work/sh60const.err" \
   && grep -qF "warning: 'toUpper' writes its receiver, but the receiver is a top-level const value" \
        "$work/sh60const.err"; then
    ok "sh60_recv_const_warns (a top-level const receiver is named)"
else
    bad "sh60_recv_const_warns" "$(cat "$work/sh60const.err" 2>/dev/null | head -3)"
fi

if "$work/ct-ast" build --emit-c -I "$sh60" "$sh60/bad_qualified.ct" -o "$work/sh60lit" \
        >"$work/sh60qual.out" 2>"$work/sh60qual.err" \
   && grep -qF "warning: 'toUpper' writes its receiver, but the receiver is a literal" \
        "$work/sh60qual.err"; then
    ok "sh60_recv_qualified (Trait::method(recv, ...) checks the first actual)"
else
    bad "sh60_recv_qualified" "$(cat "$work/sh60qual.err" 2>/dev/null | head -3)"
fi

if "$work/ct-ast" check "$sh60/bad_hdr.ct" >"$work/sh60hdr.out" 2>"$work/sh60hdr.err"; then
    bad "sh60_mut_hdr_only" "expected a non-zero exit"
elif grep -qF "receiver mutability is only valid on a .m.ct trait method" "$work/sh60hdr.err"; then
    ok "sh60_mut_hdr_only (a dynamic trait method cannot carry mut)"
else
    bad "sh60_mut_hdr_only" "$(head -3 "$work/sh60hdr.err" 2>/dev/null)"
fi
if "$work/ct-ast" check "$sh60/bad_prefix.m.ct" >"$work/sh60pre.out" 2>"$work/sh60pre.err"; then
    bad "sh60_mut_prefix" "expected a non-zero exit"
elif grep -qF "receiver mutability is written after the parameter list" "$work/sh60pre.err"; then
    ok "sh60_mut_prefix (the prefix spelling names the postfix form)"
else
    bad "sh60_mut_prefix" "$(head -3 "$work/sh60pre.err" 2>/dev/null)"
fi

# SH-60 / D-60-2: a `.m.ct` trait signature's unknown bare type name is an
# error unless it has evidence: a C type word, a standard typedef whose home
# header the unit includes, or a `pub type` alias in the same unit. The
# `.m.ct` from the issue (`#include <string.h>` + `TotallyBogus *`) must fail;
# `size_t` / `FILE`, `time_t` with `<time.h>` and a project alias stay green.
sh60u=test/modules/sh60_unknown_type

if "$work/ct-ast" check "$sh60u/unknown/bad.m.ct" >"$work/sh60u1.out" 2>"$work/sh60u1.err"; then
    bad "sh60_unknown_param" "expected a non-zero exit"
elif grep -qF "error: unknown type 'TotallyBogus' in a .m.ct trait signature" "$work/sh60u1.err"; then
    ok "sh60_unknown_param (a bogus parameter type is refused)"
else
    bad "sh60_unknown_param" "$(head -3 "$work/sh60u1.err" 2>/dev/null)"
fi
if "$work/ct-ast" check "$sh60u/unknown/bad_const.m.ct" >"$work/sh60u2.out" 2>"$work/sh60u2.err"; then
    bad "sh60_unknown_const" "expected a non-zero exit"
elif grep -qF "error: unknown type 'TotallyBogus' in a .m.ct trait signature" "$work/sh60u2.err"; then
    ok "sh60_unknown_const (the rule also sees past qualifiers)"
else
    bad "sh60_unknown_const" "$(head -3 "$work/sh60u2.err" 2>/dev/null)"
fi
if "$work/ct-ast" check "$sh60u/unknown/bad_return.m.ct" >"$work/sh60u3.out" 2>"$work/sh60u3.err"; then
    bad "sh60_unknown_return" "expected a non-zero exit"
elif grep -qF "error: unknown type 'TotallyBogus' in a .m.ct trait signature" "$work/sh60u3.err"; then
    ok "sh60_unknown_return (the return type is checked too)"
else
    bad "sh60_unknown_return" "$(head -3 "$work/sh60u3.err" 2>/dev/null)"
fi
rm -rf "$work/sh60ub"
mkdir -p "$work/sh60ub"
if ! "$work/ct-ast" build --emit-c -I "$sh60u" "$sh60u/build_bad.ct" -o "$work/sh60ub" \
        >"$work/sh60ub.out" 2>"$work/sh60ub.err" \
   && grep -qF "error: unknown type 'TotallyBogus' in a .m.ct trait signature" \
        "$work/sh60ub.err"; then
    ok "sh60_unknown_build (an imported mapping unit's declaration is checked)"
else
    bad "sh60_unknown_build" "$(head -3 "$work/sh60ub.err" 2>/dev/null)"
fi

if "$work/ct-ast" check "$sh60u/ok_builtin.m.ct" >"$work/sh60u4.out" 2>"$work/sh60u4.err"; then
    ok "sh60_unknown_builtin (size_t / FILE are not false positives)"
else
    bad "sh60_unknown_builtin" "$(head -3 "$work/sh60u4.err" 2>/dev/null)"
fi
if "$work/ct-ast" check "$sh60u/ok_time.m.ct" >"$work/sh60u5.out" 2>"$work/sh60u5.err"; then
    ok "sh60_unknown_header (time_t is evidenced by #include <time.h>)"
else
    bad "sh60_unknown_header" "$(head -3 "$work/sh60u5.err" 2>/dev/null)"
fi
if "$work/ct-ast" check "$sh60u/ok_alias.m.ct" >"$work/sh60u6.out" 2>"$work/sh60u6.err"; then
    ok "sh60_unknown_alias (a pub type alias is the project's evidence)"
else
    bad "sh60_unknown_alias" "$(head -3 "$work/sh60u6.err" 2>/dev/null)"
fi
if "$work/ct-ast" check "$sh60u/bad_time.m.ct" >"$work/sh60u7.out" 2>"$work/sh60u7.err"; then
    bad "sh60_unknown_no_header" "expected a non-zero exit"
elif grep -qF "error: unknown type 'time_t' in a .m.ct trait signature" "$work/sh60u7.err"; then
    ok "sh60_unknown_no_header (a standard typedef needs its header included)"
else
    bad "sh60_unknown_no_header" "$(head -3 "$work/sh60u7.err" 2>/dev/null)"
fi

# L25-1: a closure actual may only fill a `(fn, env)` pair of the host method.
rm -rf "$work/p25cl"
mkdir -p "$work/p25cl"
if "$work/ct-ast" build --emit-c -I "$p25" "$p25/closure_slot.ct" -o "$work/p25cl" \
        >"$work/p25cl.out" 2>"$work/p25cl.err"; then
    bad "p25_static_closure_slot" "expected a non-zero exit"
elif grep -qF "a closure argument must fill a '(fn, env)' parameter pair (got 'char *')" \
        "$work/p25cl.err"; then
    ok "p25_static_closure_slot (L25-1 on a non-pair position)"
else
    bad "p25_static_closure_slot" "$(head -5 "$work/p25cl.err" 2>/dev/null)"
fi

# Phase 25.2 (SH-60 2b): a closure actual fills a static recipe's `(fn, env)`
# pair. The emitter used to count one slot per actual and failed with "a map
# call has fewer arguments than its binding"; now each form expands the pair in
# two slots. One fixture per call form, so a fix that only covers one path
# cannot pass: the generated call is asserted and then compiled and run.
p25c=test/modules/p25_static_closure
p25ci="$p25c/probe"

rm -rf "$work/p25c_a6"
mkdir -p "$work/p25c_a6"
if "$work/ct-ast" build --emit-c -I "$p25c" "$p25c/aux6.ct" -o "$work/p25c_a6" \
        >"$work/p25c_a6.out" 2>"$work/p25c_a6.err" \
   && ! grep -qF "fewer arguments" "$work/p25c_a6.err" \
   && grep -qF 'ct_probe_walk(("abc"), (_ct_cl_tramp_' "$work/p25c_a6"/*.c \
   && grep -qF '&(struct _ct_cl_env_' "$work/p25c_a6"/*.c \
   && "$CC" -Wall -Wextra -std=c99 -I "$p25ci" "$work/p25c_a6"/*.c \
        -o "$work/p25c_a6.bin" 2>"$work/p25c_a6.cc" \
   && [ "$("$work/p25c_a6.bin")" = "297" ]; then
    ok "p25_static_closure_aux6 (type-host dot call fills the pair)"
else
    bad "p25_static_closure_aux6" "$(cat "$work/p25c_a6.err" "$work/p25c_a6.cc" 2>/dev/null | head -5)"
fi

# qf == 5: `Trait::method(recv, ...)`; the receiver stays out of the tail.
rm -rf "$work/p25c_q5"
mkdir -p "$work/p25c_q5"
if "$work/ct-ast" build --emit-c -I "$p25c" "$p25c/q5.ct" -o "$work/p25c_q5" \
        >"$work/p25c_q5.out" 2>"$work/p25c_q5.err" \
   && ! grep -qF "fewer arguments" "$work/p25c_q5.err" \
   && grep -qF 'ct_probe_walk(("abc"), (_ct_cl_tramp_' "$work/p25c_q5"/*.c \
   && grep -qF '&(struct _ct_cl_env_' "$work/p25c_q5"/*.c \
   && "$CC" -Wall -Wextra -std=c99 -I "$p25ci" "$work/p25c_q5"/*.c \
        -o "$work/p25c_q5.bin" 2>"$work/p25c_q5.cc" \
   && [ "$("$work/p25c_q5.bin")" = "294" ]; then
    ok "p25_static_closure_q5 (Trait::method tail fills the pair)"
else
    bad "p25_static_closure_q5" "$(cat "$work/p25c_q5.err" "$work/p25c_q5.cc" 2>/dev/null | head -5)"
fi

# qf == 3: `ns::Trait::method(...)`.
rm -rf "$work/p25c_q3"
mkdir -p "$work/p25c_q3"
if "$work/ct-ast" build --emit-c -I "$p25c" "$p25c/q3.ct" -o "$work/p25c_q3" \
        >"$work/p25c_q3.out" 2>"$work/p25c_q3.err" \
   && ! grep -qF "fewer arguments" "$work/p25c_q3.err" \
   && grep -qF 'ct_probe_apply((3), (_ct_cl_tramp_' "$work/p25c_q3"/*.c \
   && grep -qF '&(struct _ct_cl_env_' "$work/p25c_q3"/*.c \
   && "$CC" -Wall -Wextra -std=c99 -I "$p25ci" "$work/p25c_q3"/*.c \
        -o "$work/p25c_q3.bin" 2>"$work/p25c_q3.cc" \
   && [ "$("$work/p25c_q3.bin")" = "6" ]; then
    ok "p25_static_closure_q3 (ns::Trait::method fills the pair)"
else
    bad "p25_static_closure_q3" "$(cat "$work/p25c_q3.err" "$work/p25c_q3.cc" 2>/dev/null | head -5)"
fi

# qf == 4: `ns::method(...)` with the trait segment elided.
rm -rf "$work/p25c_q4"
mkdir -p "$work/p25c_q4"
if "$work/ct-ast" build --emit-c -I "$p25c" "$p25c/q4.ct" -o "$work/p25c_q4" \
        >"$work/p25c_q4.out" 2>"$work/p25c_q4.err" \
   && ! grep -qF "fewer arguments" "$work/p25c_q4.err" \
   && grep -qF 'ct_probe_apply((3), (_ct_cl_tramp_' "$work/p25c_q4"/*.c \
   && grep -qF '&(struct _ct_cl_env_' "$work/p25c_q4"/*.c \
   && "$CC" -Wall -Wextra -std=c99 -I "$p25ci" "$work/p25c_q4"/*.c \
        -o "$work/p25c_q4.bin" 2>"$work/p25c_q4.cc" \
   && [ "$("$work/p25c_q4.bin")" = "18" ]; then
    ok "p25_static_closure_q4 (ns::method fills the pair)"
else
    bad "p25_static_closure_q4" "$(cat "$work/p25c_q4.err" "$work/p25c_q4.cc" 2>/dev/null | head -5)"
fi

# A declared binding: the second slot is the address of its own stack instance.
rm -rf "$work/p25c_var"
mkdir -p "$work/p25c_var"
if "$work/ct-ast" build --emit-c -I "$p25c" "$p25c/var.ct" -o "$work/p25c_var" \
        >"$work/p25c_var.out" 2>"$work/p25c_var.err" \
   && ! grep -qF "fewer arguments" "$work/p25c_var.err" \
   && grep -qF 'ct_probe_walk(("abc"), (_ct_cl_tramp_' "$work/p25c_var"/*.c \
   && grep -qF '(&_ct_cl_env_v_' "$work/p25c_var"/*.c \
   && "$CC" -Wall -Wextra -std=c99 -I "$p25ci" "$work/p25c_var"/*.c \
        -o "$work/p25c_var.bin" 2>"$work/p25c_var.cc" \
   && [ "$("$work/p25c_var.bin")" = "300" ]; then
    ok "p25_static_closure_var (a declared binding fills the pair)"
else
    bad "p25_static_closure_var" "$(cat "$work/p25c_var.err" "$work/p25c_var.cc" 2>/dev/null | head -5)"
fi

# Phase 25.4: the four diagnostics, each reached through its own recipe so one
# fix cannot make another pass. L25-1 (non-pair position) is asserted above on
# `p25_static_closure_slot`; the three below cover the repeat, the unpaired and
# the `...` tail.
p25neg=test/modules/p25_static_closure_neg

rm -rf "$work/p25n_twice"
mkdir -p "$work/p25n_twice"
if "$work/ct-ast" build --emit-c -I "$p25neg" "$p25neg/twice.ct" -o "$work/p25n_twice" \
        >"$work/p25n_twice.out" 2>"$work/p25n_twice.err"; then
    bad "p25_closure_twice" "expected a non-zero exit"
elif grep -qF "a map recipe must use a closure argument exactly once" "$work/p25n_twice.err"; then
    ok "p25_closure_twice (L25-2: a closure half is named once)"
else
    bad "p25_closure_twice" "$(head -5 "$work/p25n_twice.err" 2>/dev/null)"
fi

rm -rf "$work/p25n_unused"
mkdir -p "$work/p25n_unused"
if "$work/ct-ast" build --emit-c -I "$p25neg" "$p25neg/unused.ct" -o "$work/p25n_unused" \
        >"$work/p25n_unused.out" 2>"$work/p25n_unused.err"; then
    bad "p25_closure_unused" "expected a non-zero exit"
elif grep -qF "a map recipe must use both halves of a closure argument" "$work/p25n_unused.err"; then
    ok "p25_closure_unused (L25-4: both halves are named)"
else
    bad "p25_closure_unused" "$(head -5 "$work/p25n_unused.err" 2>/dev/null)"
fi

rm -rf "$work/p25n_vararg"
mkdir -p "$work/p25n_vararg"
if "$work/ct-ast" build --emit-c -I "$p25neg" "$p25neg/vararg.ct" -o "$work/p25n_vararg" \
        >"$work/p25n_vararg.out" 2>"$work/p25n_vararg.err"; then
    bad "p25_closure_vararg" "expected a non-zero exit"
elif grep -qF "a map recipe cannot pass a closure through '...'" "$work/p25n_vararg.err"; then
    ok "p25_closure_vararg (L25-3: no pair in the '...' tail)"
else
    bad "p25_closure_vararg" "$(head -5 "$work/p25n_vararg.err" 2>/dev/null)"
fi

# §6.3: 120's emitted call is byte-for-byte the hand-written one (indentation
# stripped), and 121 passes its declaration's instance rather than a literal.
p25pos=test/ast/120_map_each_closure
rm -rf "$work/p25p120"
mkdir -p "$work/p25p120"
if "$work/ct-ast" build --emit-c "$p25pos/prog.ct" -o "$work/p25p120" \
        >"$work/p25p120.out" 2>"$work/p25p120.err" \
   && [ "$(sed -n 's/^[[:space:]]*int r = \(.*\);$/\1/p' "$work/p25p120"/*.c)" \
        = 'ct_each_int((a), (4), (_ct_cl_tramp_0), (&(struct _ct_cl_env_0){ base }))' ]; then
    ok "p25_map_each_closure_120 (the pair is placed as if hand-written)"
else
    bad "p25_map_each_closure_120" "$(sed -n 's/^[[:space:]]*int r = \(.*\);$/\1/p' "$work/p25p120"/*.c 2>/dev/null | head -2)"
fi

rm -rf "$work/p25p121"
mkdir -p "$work/p25p121"
if "$work/ct-ast" build --emit-c "test/ast/121_map_each_closure_var/prog.ct" -o "$work/p25p121" \
        >"$work/p25p121.out" 2>"$work/p25p121.err" \
   && grep -qF '(&_ct_cl_env_v_' "$work/p25p121"/*.c \
   && ! grep -qF '&(struct _ct_cl_env_' "$work/p25p121"/*.c; then
    ok "p25_map_each_closure_121 (a declared binding passes its own instance)"
else
    bad "p25_map_each_closure_121" "$(cat "$work/p25p121.err" 2>/dev/null | head -5)"
fi

# Phase 26 (26.4): one template, two instances. The template itself is never a
# C symbol; each call site names a concrete instance, and both definitions are
# the same body with the type parameter replaced.
rm -rf "$work/p26g123"
mkdir -p "$work/p26g123"
if "$work/ct-ast" test/ast/123_generic_identity/prog.ct -o "$work/p26g123/prog.c" \
        >"$work/p26g123.out" 2>"$work/p26g123.err" \
   && cc -Wall -Wextra -std=c99 "$work/p26g123/prog.c" -o "$work/p26g123/prog" \
        >"$work/p26g123.cc" 2>&1 \
   && "$work/p26g123/prog" > "$work/p26g123.run" \
   && cmp -s "$work/p26g123.run" test/ast/123_generic_identity/prog.expected.out \
   && [ "$(grep -cE '^static .*__ct[0-9]+\(.*\);$' "$work/p26g123/prog.c")" -eq 2 ] \
   && ! grep -qE '\bT\b' "$work/p26g123/prog.c" \
   && grep -qF 'static __attribute__((unused)) int id__ct1(int);' "$work/p26g123/prog.c" \
   && grep -qF 'static __attribute__((unused)) char * id__ct2(char *);' "$work/p26g123/prog.c" \
   && grep -qF 'a = id__ct1(42);' "$work/p26g123/prog.c" \
   && grep -qF 'b = id__ct1(7);' "$work/p26g123/prog.c" \
   && [ "$(grep -cE '^static .*int id__ct1\(int x\) \{' "$work/p26g123/prog.c")" -eq 1 ] \
   && grep -qF 'q = id__ct2(p);' "$work/p26g123/prog.c" \
   && ! grep -qF 'id(' "$work/p26g123/prog.c"; then
    ok "p26_generic_identity (two instances, dedup, no template symbol, no residual T)"
else
    bad "p26_generic_identity" "$(cat "$work/p26g123.err" "$work/p26g123.cc" 2>/dev/null | head -5)"
fi

# §2.3: a struct spelling survives substitution intact (`struct Point` is one
# type word, not two).
rm -rf "$work/p26g124"
mkdir -p "$work/p26g124"
if "$work/ct-ast" test/ast/124_generic_struct/prog.ct -o "$work/p26g124/prog.c" \
        >"$work/p26g124.out" 2>"$work/p26g124.err" \
   && cc -Wall -Wextra -std=c99 "$work/p26g124/prog.c" -o "$work/p26g124/prog" \
        >"$work/p26g124.cc" 2>&1 \
   && "$work/p26g124/prog" > "$work/p26g124.run" \
   && cmp -s "$work/p26g124.run" test/ast/124_generic_struct/prog.expected.out \
   && grep -qF 'static __attribute__((unused)) struct Point pass__ct1(struct Point);' "$work/p26g124/prog.c" \
   && grep -qF 'b = pass__ct1(a);' "$work/p26g124/prog.c"; then
    ok "p26_generic_struct (a struct type argument is substituted)"
else
    bad "p26_generic_struct" "$(cat "$work/p26g124.err" "$work/p26g124.cc" 2>/dev/null | head -5)"
fi

# TEST-17: every type position inside a template body must be substituted.
# Before the SH-62 fix this fixture died at the cast; the emitted-C greps pin
# each form so a partially-substituted body cannot pass on runtime output alone.
rm -rf "$work/p26g125"
mkdir -p "$work/p26g125"
if "$work/ct-ast" test/ast/125_generic_type_positions/prog.ct -o "$work/p26g125/prog.c" \
        >"$work/p26g125.out" 2>"$work/p26g125.err" \
   && cc -Wall -Wextra -std=c99 "$work/p26g125/prog.c" -o "$work/p26g125/prog" \
        >"$work/p26g125.cc" 2>&1 \
   && "$work/p26g125/prog" > "$work/p26g125.run" \
   && cmp -s "$work/p26g125.run" test/ast/125_generic_type_positions/prog.expected.out \
   && grep -qF 'if (sizeof(int) > _Alignof(int))' "$work/p26g125/prog.c" \
   && grep -qF 'offsetof(struct Pair, y)' "$work/p26g125/prog.c" \
   && grep -qF 'va_arg(ap, int)' "$work/p26g125/prog.c" \
   && grep -qF 'v = (int)(a);' "$work/p26g125/prog.c" \
   && grep -qF 'int v;' "$work/p26g125/prog.c" \
   && [ "$(grep -cE '^static .*__ct[0-9]+\(.*\);$' "$work/p26g125/prog.c")" -eq 3 ] \
   && ! grep -qE '\bT\b' "$work/p26g125/prog.c"; then
    ok "p26_generic_type_positions (sizeof/_Alignof/offsetof/va_arg/cast/local/call arg)"
else
    bad "p26_generic_type_positions" "$(cat "$work/p26g125.err" "$work/p26g125.cc" 2>/dev/null | head -5)"
fi

# SH-63: a tag named like the type parameter stays a tag. On v0.26.0 this file
# exited 0 and emitted `static struct int getv__ct1(struct int *)`, which cc
# rejects; the generated grep plus the compile below make that red.
rm -rf "$work/p26g126"
mkdir -p "$work/p26g126"
if "$work/ct-ast" test/ast/126_generic_struct_tag/prog.ct -o "$work/p26g126/prog.c" \
        >"$work/p26g126.out" 2>"$work/p26g126.err" \
   && cc -Wall -Wextra -std=c99 "$work/p26g126/prog.c" -o "$work/p26g126/prog" \
        >"$work/p26g126.cc" 2>&1 \
   && "$work/p26g126/prog" > "$work/p26g126.run" \
   && cmp -s "$work/p26g126.run" test/ast/126_generic_struct_tag/prog.expected.out \
   && grep -qF 'static __attribute__((unused)) int getv__ct1(struct T *);' "$work/p26g126/prog.c" \
   && grep -qF '_Generic ( x , struct T : 1' "$work/p26g126/prog.c" \
   && ! grep -qF 'struct int' "$work/p26g126/prog.c"; then
    ok "p26_generic_struct_tag (tag T survives, bare T is the parameter)"
else
    bad "p26_generic_struct_tag" "$(cat "$work/p26g126.err" "$work/p26g126.cc" 2>/dev/null | head -5)"
fi

# R6: `id__ct1` is taken by a user function, so the instance must retry.
rm -rf "$work/p26g127"
mkdir -p "$work/p26g127"
if "$work/ct-ast" test/ast/127_generic_name_retry/prog.ct -o "$work/p26g127/prog.c" \
        >"$work/p26g127.out" 2>"$work/p26g127.err" \
   && cc -Wall -Wextra -std=c99 "$work/p26g127/prog.c" -o "$work/p26g127/prog" \
        >"$work/p26g127.cc" 2>&1 \
   && "$work/p26g127/prog" > "$work/p26g127.run" \
   && cmp -s "$work/p26g127.run" test/ast/127_generic_name_retry/prog.expected.out \
   && grep -qF 'static __attribute__((unused)) int id__ct1_1(int);' "$work/p26g127/prog.c" \
   && grep -qF 'id__ct1_1(2)' "$work/p26g127/prog.c"; then
    ok "p26_generic_name_retry (R6 collision falls back to id__ct1_1)"
else
    bad "p26_generic_name_retry" "$(cat "$work/p26g127.err" "$work/p26g127.cc" 2>/dev/null | head -5)"
fi

# SH-62 (reopened): a type operand needs no parentheses. v0.26.1 still parsed
# `sizeof T` as `sizeof` of an identifier and emitted `sizeof(T)`; `_Alignof T`
# failed outright. Each spelling is pinned in the generated C.
rm -rf "$work/p26g128"
mkdir -p "$work/p26g128"
if "$work/ct-ast" test/ast/128_generic_type_operands/prog.ct -o "$work/p26g128/prog.c" \
        >"$work/p26g128.out" 2>"$work/p26g128.err" \
   && cc -Wall -Wextra -std=c99 "$work/p26g128/prog.c" -o "$work/p26g128/prog" \
        >"$work/p26g128.cc" 2>&1 \
   && "$work/p26g128/prog" > "$work/p26g128.run" \
   && cmp -s "$work/p26g128.run" test/ast/128_generic_type_operands/prog.expected.out \
   && grep -qF 'sizeof(int)' "$work/p26g128/prog.c" \
   && grep -qF '_Alignof(int)' "$work/p26g128/prog.c" \
   && grep -qF 'alignof(int)' "$work/p26g128/prog.c" \
   && grep -qF 'sizeof(int)) * 2' "$work/p26g128/prog.c" \
   && grep -qF 'sizeof(int) + sizeof(int)' "$work/p26g128/prog.c"; then
    ok "p26_generic_type_operands (bare sizeof/_Alignof, alignof, sizeof T * 2)"
else
    bad "p26_generic_type_operands" "$(cat "$work/p26g128.err" "$work/p26g128.cc" 2>/dev/null | head -5)"
fi

# L26-1..L26-5: each diagnostic is pinned to its own line and column, so a
# message that drifts by one token is caught here rather than by prose.
p26_diag() {
    if "$work/ct-ast" "test/ast/errors/$1.ct" -o "$work/p26d.c" \
            >"$work/p26d.out" 2>"$work/p26d.err"; then
        bad "p26_diag_$1" "expected a non-zero exit"
    elif grep -qF "test/ast/errors/$1.ct:$2: error: $3" "$work/p26d.err"; then
        ok "p26_diag_$1"
    else
        bad "p26_diag_$1" "$(head -2 "$work/p26d.err")"
    fi
}
p26_diag generic_missing_arg 10:14 "generic function 'id' needs a type argument"
# P34 S1b: L26-2 lifted — `pub T id<T>(T x)` is now legal. The old generic_pub
# error fixture lives at test/ast/228_pub_generic_fn/prog.ct as a positive case.
p26_diag generic_two_params 2:9 "only one type parameter is supported"
p26_diag generic_void_arg 9:19 "'void' cannot be a generic type argument"
p26_diag generic_recursive 10:17 "recursive generic calls are not supported"

# L34-3 (E34-10): an enum has no monomorphisation axis; the parser names it
# instead of stopping at the `<` with an unexpected token.
p34_diag() {
    if "$work/ct-ast" "test/ast/errors/$1.ct" -o "$work/p34d.c" \
            >"$work/p34d.out" 2>"$work/p34d.err"; then
        bad "p34_diag_$1" "expected a non-zero exit"
    elif grep -qF "test/ast/errors/$1.ct:$2: error: $3" "$work/p34d.err"; then
        ok "p34_diag_$1"
    else
        bad "p34_diag_$1" "$(head -2 "$work/p34d.err")"
    fi
}
p34_diag generic_enum 2:11 "generic enums are not supported"
# S1a-0 C1: MAX_GENERIC_INSTS grows on demand, so the old 65th-instance hard
# error is gone; the growth case lives in test/ast/table_tables_grow.sh (`ginsts`).
# `_Generic` is copied verbatim; a type parameter inside it would leak into the
# emitted C. SH-62 requires a hard error, never an exit-0 bad product.
p26_diag generic_generic_selector 7:24 "type parameter cannot be used inside _Generic"
# SH-64: a type parameter is never a value. Each of the four identifier shapes
# used to exit 0 and emit the bare `T`; the guard sits at the shared entry of
# the identifier branch, so argument, return, `sizeof T * T` and
# `sizeof T + T` all report the same diagnostic and position.
p26_diag generic_tparam_value_return 6:13 "type parameter 'T' cannot be used as a value"
p26_diag generic_tparam_value_arg 11:15 "type parameter 'T' cannot be used as a value"
p26_diag generic_tparam_value_mul 6:30 "type parameter 'T' cannot be used as a value"
p26_diag generic_tparam_value_add 6:30 "type parameter 'T' cannot be used as a value"
# SH-66: the two silent paths SH-62 / SH-64 left open. An array dimension is
# copied verbatim, so it is not a substitution point either; and a template has
# no C symbol, so a bare template name is never a value.
p26_diag generic_tparam_array_dim 6:8 "type parameter 'T' cannot be used in an array dimension"
p26_diag generic_template_value 10:23 "generic function 'id' needs a type argument"

# E8: `ct check` shares the parser diagnostics, so the same fixtures fail
# in check mode with the same wording (no separate check channel).
p26_chk() {
    if "$work/ct-ast" check "test/ast/errors/$1.ct" \
            >"$work/p26c.out" 2>"$work/p26c.err"; then
        bad "p26_check_$1" "expected a non-zero exit"
    elif grep -qF "$2" "$work/p26c.err"; then
        ok "p26_check_$1"
    else
        bad "p26_check_$1" "$(head -2 "$work/p26c.err")"
    fi
}
p26_chk generic_missing_arg "generic function 'id' needs a type argument"
# P34 S1b: L26-2 lifted — `pub T id<T>(T x)` is now legal.
p26_chk generic_two_params "only one type parameter is supported"
p26_chk generic_void_arg "'void' cannot be a generic type argument"
p26_chk generic_recursive "recursive generic calls are not supported"
p26_chk generic_generic_selector "type parameter cannot be used inside _Generic"
p26_chk generic_tparam_value_return "type parameter 'T' cannot be used as a value"
p26_chk generic_tparam_value_arg "type parameter 'T' cannot be used as a value"
p26_chk generic_tparam_value_mul "type parameter 'T' cannot be used as a value"
p26_chk generic_tparam_value_add "type parameter 'T' cannot be used as a value"
p26_chk generic_tparam_array_dim "type parameter 'T' cannot be used in an array dimension"
p26_chk generic_template_value "generic function 'id' needs a type argument"

# Phase 28 (28.1): one optional trait bound on a type parameter. The bound is
# resolved and validated while the declaration is parsed, before any instance
# exists, so the negatives run in compile mode and again through `ct check`
# (E28-3 / E28-7 share one wording).
p28_diag() {
    if "$work/ct-ast" "test/ast/errors/$1.ct" -o "$work/p28d.c" \
            >"$work/p28d.out" 2>"$work/p28d.err"; then
        bad "p28_diag_$1" "expected a non-zero exit"
    elif grep -qF "test/ast/errors/$1.ct:$2: error: $3" "$work/p28d.err"; then
        ok "p28_diag_$1"
    else
        bad "p28_diag_$1" "$(head -2 "$work/p28d.err")"
    fi
}
p28_diag generic_bound_unknown 6:11 "unknown trait 'Nope' in a generic bound"
p28_diag generic_bound_multi 10:19 "only one trait bound is supported"
p28_diag generic_bound_builtin 7:11 "trait 'Drop' cannot bound a type parameter"

p28_chk() {
    if "$work/ct-ast" check "test/ast/errors/$1.ct" \
            >"$work/p28c.out" 2>"$work/p28c.err"; then
        bad "p28_check_$1" "expected a non-zero exit"
    elif grep -qF "$2" "$work/p28c.err"; then
        ok "p28_check_$1"
    else
        bad "p28_check_$1" "$(head -2 "$work/p28c.err")"
    fi
}
p28_chk generic_bound_unknown "unknown trait 'Nope' in a generic bound"
p28_chk generic_bound_multi "only one trait bound is supported"
p28_chk generic_bound_builtin "trait 'Drop' cannot bound a type parameter"

p28_diag generic_bound_missing_impl 24:12 "type argument 'Point' does not implement trait 'Compare'"
p28_diag generic_bound_nonstruct 16:12 "type argument 'int' cannot satisfy trait 'Compare' (not a struct)"
p28_diag generic_bound_no_method 8:14 "trait 'Compare' has no method 'nope'"
p28_chk generic_bound_missing_impl "type argument 'Point' does not implement trait 'Compare'"
p28_chk generic_bound_nonstruct "type argument 'int' cannot satisfy trait 'Compare' (not a struct)"
p28_chk generic_bound_no_method "trait 'Compare' has no method 'nope'"

# A3's negative: the D21 closure rules are not relaxed inside a template. The
# same "cannot escape through 'return'" wording and position apply.
p28_diag generic_closure_escape 24:5 "a closure cannot escape through 'return'"
p28_chk generic_closure_escape "a closure cannot escape through 'return'"

# A `.m.ct` static trait has no vtable, so it cannot bound a type parameter;
# only build mode can declare one, hence a module fixture.
if "$work/ct-ast" build --emit-c test/modules/p28_bound_static/prog.ct \
        -o "$work/p28bs" >"$work/p28bs.out" 2>"$work/p28bs.err"; then
    bad "p28_static_trait_bound" "expected a non-zero exit"
elif grep -qF "test/modules/p28_bound_static/prog.ct:6:11: error: trait 'Fac' cannot bound a type parameter" \
        "$work/p28bs.err"; then
    ok "p28_static_trait_bound"
else
    bad "p28_static_trait_bound" "$(head -2 "$work/p28bs.err")"
fi

# E28-1: the two value instances each call their own vtable object, and the
# body carries no interface vptr read (D28/D28-3). E28-4: the instance body
# names neither the type parameter nor `__<trait>_vptr`.
rm -rf "$work/p28g136" "$work/p28g137"
mkdir -p "$work/p28g136" "$work/p28g137"
if "$work/ct-ast" test/ast/136_generic_bound/prog.ct -o "$work/p28g136/prog.c" \
        >"$work/p28g136.out" 2>"$work/p28g136.err" \
   && grep -qF 'static __attribute__((unused)) struct Point max2__ct1(struct Point, struct Point);' "$work/p28g136/prog.c" \
   && grep -qF 'static __attribute__((unused)) struct Range max2__ct2(struct Range, struct Range);' "$work/p28g136/prog.c" \
   && grep -qF 'ct_Point_Compare_vtable.cmp(&a, (&b))' "$work/p28g136/prog.c" \
   && grep -qF 'ct_Range_Compare_vtable.cmp(&a, (&b))' "$work/p28g136/prog.c" \
   && ! grep -qF '__ord_vptr' "$work/p28g136/prog.c" \
   && ! sed -n '/^static struct Point max2__ct1(struct Point a/,/^}/p' "$work/p28g136/prog.c" \
        | grep -qE '__[a-z]+_vptr'; then
    ok "p28_bound_value (two structs, one vtable slot each, no vptr read)"
else
    bad "p28_bound_value" "$(cat "$work/p28g136.err" 2>/dev/null | head -3)"
fi

rm -rf "$work/p28g137"
mkdir -p "$work/p28g137"
if "$work/ct-ast" test/ast/137_generic_bound_ptr/prog.ct -o "$work/p28g137/prog.c" \
        >"$work/p28g137.out" 2>"$work/p28g137.err" \
   && grep -qF 'ct_Point_Compare_vtable.cmp(a, b)' "$work/p28g137/prog.c" \
   && grep -qF 'ct_Point_Compare_vtable.cmp(&xs[i], (&xs[j]))' "$work/p28g137/prog.c" \
   && grep -qF 'ct_Point_Compare_vtable.label(&xs[i])' "$work/p28g137/prog.c" \
   && ! sed -n '/^static .*struct Point \* maxp__ct1/,/^}/p' "$work/p28g137/prog.c" \
        | grep -qE '__[a-z]+_vptr'; then
    ok "p28_bound_ptr (pointer receiver, array element, default method)"
else
    bad "p28_bound_ptr" "$(cat "$work/p28g137.err" 2>/dev/null | head -3)"
fi

# A5: the impl lives in the dependency unit, the template and its instance in
# the entry unit. The header exports the vtable object only (E28-2).
rm -rf "$work/p28xu"
mkdir -p "$work/p28xu"
if "$work/ct-ast" build --emit-c test/modules/p28_bound_cross_unit/prog.ct \
        -o "$work/p28xu" >"$work/p28xu.out" 2>"$work/p28xu.err" \
   && "$CC" -Wall -Wextra -std=c99 "$work/p28xu"/*.c -o "$work/p28xu/prog" \
        >"$work/p28xu.cc" 2>&1 \
   && "$work/p28xu/prog" > "$work/p28xu.run" \
   && cmp -s "$work/p28xu.run" test/modules/p28_bound_cross_unit/expected.out \
   && grep -qF 'extern const struct Compare_vtbl ct_Point_Compare_vtable;' "$work/p28xu/lib.h" \
   && grep -qF 'ct_Point_Compare_vtable.cmp(&a, (&b))' "$work/p28xu/prog.c"; then
    ok "p28_bound_cross_unit (impl in the dependency, instance in the entry)"
else
    bad "p28_bound_cross_unit" "$(cat "$work/p28xu.err" "$work/p28xu.cc" 2>/dev/null | head -5)"
fi

# P20-03 regression: the arity pre-check must fold integer aliases exactly as
# the emitter does. Each row is `host|receiver|alias-decl`: the `.m.ct` host
# spelling and the consumer's receiver spelling name the same integer type but
# differ by an alias fold (`unsigned` / `unsigned int`, `long` / `long int`,
# `signed long` / `long`, ...), or one side is a `pub type` synonym. `tnorm`
# used to skip the fold, so the recipe still expanded while the pre-check saw
# no host and a surplus actual was dropped with no diagnostic at all.
ha_cases=(
    'unsigned|unsigned int|'
    'unsigned int|unsigned|'
    'signed|int|'
    'signed int|int|'
    'long|long int|'
    'long int|long|'
    'unsigned long|unsigned long int|'
    'unsigned long int|unsigned long|'
    'long long|long long int|'
    'long long int|long long|'
    'unsigned long long|unsigned long long int|'
    'unsigned long long int|unsigned long long|'
    'short|short int|'
    'short int|short|'
    'unsigned short|unsigned short int|'
    'unsigned short int|unsigned short|'
    'signed short|short|'
    'signed long|long|'
    'signed long long|long long|'
    'MyU|unsigned int|pub type MyU = unsigned;'
    'unsigned|MyU|pub type MyU = unsigned;'
    'MyL|long int|pub type MyL = long;'
)
ha_i=0
for ha in "${ha_cases[@]}"; do
    ha_i=$((ha_i + 1))
    ha_host="${ha%%|*}"
    ha_rest="${ha#*|}"
    ha_recv="${ha_rest%%|*}"
    ha_decl="${ha_rest#*|}"
    ha="$work/ha$ha_i"
    rm -rf "$ha"
    mkdir -p "$ha/mout" "$ha/fout"
    {
        if [ -n "$ha_decl" ]; then printf '%s\n\n' "$ha_decl"; fi
        printf 'pub trait Num {\n    long long plus(int d);\n}\n\n'
        printf 'map trait Num for type %s {\n    plus(v, d) -> ct_add(v, d);\n}\n' "$ha_host"
    } >"$ha/num.m.ct"
    printf 'static inline long long ct_add(long long v, int d) { return v + d; }\n' >"$ha/num.shim.h"
    printf 'import num;\nint main(void) { %s x = 1; return (int)x.plus(2, 3); }\n' \
        "$ha_recv" >"$ha/more.ct"
    printf 'import num;\nint main(void) { %s x = 1; return (int)x.plus(); }\n' \
        "$ha_recv" >"$ha/few.ct"
    # `--check-level=warn` pins the p20 arity record as a warning; the S3
    # default `error` would pre-empt the recipe-shortage diagnostic below.
    if "$work/ct-ast" build --emit-c --check-level=warn -I "$ha" "$ha/more.ct" -o "$ha/mout" \
            >"$ha/more.out" 2>"$ha/more.err" \
       && grep -qF "warning: arity mismatch: 'plus' takes 1 argument(s), 2 given" "$ha/more.err"; then
        ok "p20_host_arity_int_more[$ha_i $ha_host/$ha_recv]"
    else
        bad "p20_host_arity_int_more[$ha_i $ha_host/$ha_recv]" "$(head -3 "$ha/more.err")"
    fi
    if "$work/ct-ast" build --emit-c --check-level=warn -I "$ha" "$ha/few.ct" -o "$ha/fout" \
            >"$ha/few.out" 2>"$ha/few.err"; then
        bad "p20_host_arity_int_few[$ha_i $ha_host/$ha_recv]" "expected a non-zero exit"
    elif grep -qF "a map call has fewer arguments than its binding" "$ha/few.err"; then
        ok "p20_host_arity_int_few[$ha_i $ha_host/$ha_recv]"
    else
        bad "p20_host_arity_int_few[$ha_i $ha_host/$ha_recv]" "$(head -3 "$ha/few.err")"
    fi
done

# The exact spelling still binds and runs, so the fold widened the pre-check
# rather than breaking the recipe.
rm -rf "$work/haok"
mkdir -p "$work/haok/out"
printf 'pub trait Num {\n    long long plus(int d);\n}\n\nmap trait Num for type unsigned {\n    plus(v, d) -> ct_add(v, d);\n}\n' >"$work/haok/num.m.ct"
printf 'static inline long long ct_add(long long v, int d) { return v + d; }\n' >"$work/haok/num.shim.h"
printf 'import num;\n#include <stdio.h>\nint main(void) { unsigned x = 1; printf("%%lld\\n", x.plus(2)); return 0; }\n' >"$work/haok/main.ct"
if "$work/ct-ast" build --emit-c -I "$work/haok" "$work/haok/main.ct" -o "$work/haok/out" \
        >"$work/haok.out" 2>"$work/haok.err" \
   && ! grep -qF "arity mismatch" "$work/haok.err" \
   && "$CC" -Wall -Wextra -std=c99 -I "$work/haok" "$work/haok/out"/*.c -o "$work/haok.bin" 2>"$work/haok.cc" \
   && [ "$("$work/haok.bin")" = "3" ]; then
    ok "p20_host_arity_int_exact (same spelling binds and runs)"
else
    bad "p20_host_arity_int_exact" "$(cat "$work/haok.err" "$work/haok.cc" 2>/dev/null | head -5)"
fi

# P20-06: `namespace = app` in a package's ct.pkg claims the first import
# segment, so `import app::model::Item` names model/Item.h.ct at the root; the
# doubled `app/legacy/Thing.h.ct` layout keeps resolving as the fallback.
rm -rf "$mod-pns"
mkdir -p "$mod-pns"
if "$work/ct-ast" build --emit-c -I test/modules/p20_pkg_namespace \
        test/modules/p20_pkg_namespace/main.ct -o "$mod-pns" \
        >"$work/mpns.out" 2>"$work/mpns.err" \
   && "$CC" -Wall -Wextra -std=c99 "$mod-pns"/*.c -o "$work/mpns.bin" 2>"$work/mpns.cc" \
   && "$work/mpns.bin" >"$work/mpns.stdout" 2>&1 \
   && cmp -s "$work/mpns.stdout" test/modules/p20_pkg_namespace/expected.out; then
    ok "p20_pkg_namespace (ct.pkg namespace = app; flat and doubled layouts)"
else
    bad "p20_pkg_namespace" "$(cat "$work/mpns.err" "$work/mpns.cc" "$work/mpns.stdout")"
fi

# One unit name in two `-I` roots is an error that names both, never a silent
# first-root win.
rm -rf "$mod-pdu"
mkdir -p "$mod-pdu"
if "$work/ct-ast" build --emit-c -I test/modules/p20_dup_unit/a \
        -I test/modules/p20_dup_unit/b test/modules/p20_dup_unit/main.ct \
        -o "$mod-pdu" >"$work/mpdu.out" 2>"$work/mpdu.err"; then
    bad "p20_dup_unit" "expected a non-zero exit"
elif grep -qF "unit 'Uart' exists in two import roots: 'test/modules/p20_dup_unit/a/Uart.h.ct' and 'test/modules/p20_dup_unit/b/Uart.h.ct'" \
        "$work/mpdu.err"; then
    ok "p20_dup_unit (one unit in two import roots names both)"
else
    bad "p20_dup_unit" "$(head -2 "$work/mpdu.err")"
fi

# Naming a package is not an exemption either: two plain `-I` roots (neither has
# a ct.pkg) that both ship the unit are reported the same way. Only an identical
# path, an identical root string, or a first hit in the importer's own directory
# are exempt.
rm -rf "$mod-pdp"
mkdir -p "$mod-pdp"
if "$work/ct-ast" build --emit-c -I test/modules/p20_dup_plain/a \
        -I test/modules/p20_dup_plain/b test/modules/p20_dup_plain/main.ct \
        -o "$mod-pdp" >"$work/mpdp.out" 2>"$work/mpdp.err"; then
    bad "p20_dup_plain" "expected a non-zero exit"
elif grep -qF "unit 'Uart' exists in two import roots: 'test/modules/p20_dup_plain/a/Uart.h.ct' and 'test/modules/p20_dup_plain/b/Uart.h.ct'" \
        "$work/mpdp.err"; then
    ok "p20_dup_plain (two plain -I roots, no ct.pkg, still a clash)"
else
    bad "p20_dup_plain" "$(head -2 "$work/mpdp.err")"
fi

# M1: one root spelled twice (`-I a -I ./a`) is one directory. The roots and the
# resolved units are compared after realpath, so the duplicate names one file
# instead of a phantom clash.
rm -rf "$mod-m1s"
mkdir -p "$mod-m1s"
if "$work/ct-ast" build --emit-c -I test/modules/p20_dup_samepath/a \
        -I ./test/modules/p20_dup_samepath/a \
        test/modules/p20_dup_samepath/main.ct -o "$mod-m1s" \
        >"$work/m1s.out" 2>"$work/m1s.err" \
   && "$CC" -Wall -Wextra -std=c99 "$mod-m1s"/*.c -o "$work/m1s.bin" 2>"$work/m1s.cc" \
   && "$work/m1s.bin" >"$work/m1s.stdout" 2>&1 \
   && cmp -s "$work/m1s.stdout" test/modules/p20_dup_samepath/expected.out; then
    ok "p20_dup_samepath (-I a -I ./a names one root)"
else
    bad "p20_dup_samepath" "$(cat "$work/m1s.err" "$work/m1s.cc" "$work/m1s.stdout")"
fi

# M1: the ct.pkg namespace check normalizes the same way -- one root spelled
# twice is one package, while two different roots claiming one namespace clash.
rm -rf "$mod-m1n"
mkdir -p "$mod-m1n"
if "$work/ct-ast" build --emit-c -I test/modules/p20_ns_clash/a \
        -I ./test/modules/p20_ns_clash/a \
        test/modules/p20_ns_clash/main.ct -o "$mod-m1n" \
        >"$work/m1n.out" 2>"$work/m1n.err"; then
    ok "p20_ns_samepath (one ct.pkg namespace, root spelled twice)"
else
    bad "p20_ns_samepath" "$(head -2 "$work/m1n.err")"
fi
if "$work/ct-ast" build --emit-c -I test/modules/p20_ns_clash/a \
        -I test/modules/p20_ns_clash/b \
        test/modules/p20_ns_clash/main.ct -o "$mod-m1n" \
        >"$work/m1nb.out" 2>"$work/m1nb.err"; then
    bad "p20_ns_clash" "expected a non-zero exit"
elif grep -qF "package namespace 'app' is declared by two import roots: 'test/modules/p20_ns_clash/a' and 'test/modules/p20_ns_clash/b'" \
        "$work/m1nb.err"; then
    ok "p20_ns_clash (two roots claiming one namespace)"
else
    bad "p20_ns_clash" "$(head -2 "$work/m1nb.err")"
fi

# M6: one import exists in the flat layout and in the doubled compatibility
# layout. The resolver must report the pair instead of silently taking the flat
# candidate.
rm -rf "$work/mod-m6"
mkdir -p "$work/mod-m6"
if "$work/ct-ast" build --emit-c -I test/modules/p20_pkg_layout_clash \
        test/modules/p20_pkg_layout_clash/main.ct -o "$work/mod-m6" \
        >"$work/m6.out" 2>"$work/m6.err"; then
    bad "p20_pkg_layout_clash" "expected a non-zero exit"
elif grep -qF "import 'app/model/Item' is ambiguous: both test/modules/p20_pkg_layout_clash/model/Item.h.ct and test/modules/p20_pkg_layout_clash/app/model/Item.h.ct exist" \
        "$work/m6.err"; then
    ok "p20_pkg_layout_clash (the flat and doubled layouts both hit)"
else
    bad "p20_pkg_layout_clash" "$(head -2 "$work/m6.err")"
fi

rm -rf "$mod-hdr"
mkdir -p "$mod-hdr"
if "$work/ct-ast" build --emit-c test/modules/hdr/main.h.ct -o "$mod-hdr" \
        >"$work/mhdr.out" 2>"$work/mhdr.err" \
   && grep -q '^#include <stdio.h>$' "$mod-hdr/main.h" \
   && [ -z "$(hdr_instances "$mod-hdr/main.h")" ] \
   && "$CC" -Wall -Wextra -std=c99 "$mod-hdr"/*.c -o "$work/mhdr.bin" 2>"$work/mhdr.cc" \
   && "$work/mhdr.bin" >"$work/mhdr.stdout" 2>&1 \
   && cmp -s "$work/mhdr.stdout" test/modules/hdr/expected.out; then
    ok "hdr (foo.h.ct header unit; the source's #include leads main.h)"
else
    bad "hdr" "$(cat "$work/mhdr.err" "$work/mhdr.cc" "$work/mhdr.stdout")"
fi

echo
echo "== static map units (batch 38) =="
# A `.m.ct` unit is a mapping, not an implementation: it writes no `.c` / `.h`,
# and every bound call is expanded at the consumer's call site. The generated C
# must therefore read like hand-written C -- no wrapper, no interface value.
rm -rf "$mod-mu"
mkdir -p "$mod-mu"
if "$work/ct-ast" build --emit-c test/modules/map_unit/main.ct -o "$mod-mu" \
        >"$work/mmu.out" 2>"$work/mmu.err" \
   && [ ! -f "$mod-mu/libc.c" ] && [ ! -f "$mod-mu/libc.h" ] \
   && grep -qF 'atoi((a))' "$mod-mu/main.c" \
   && grep -qF "memset((b), ('z'), (3))" "$mod-mu/main.c" \
   && grep -qF 'getenv(("HOME"))' "$mod-mu/main.c" \
   && ! grep -Eq '_iface|_vtbl|vtable|vt->|(void \*)0' "$mod-mu/main.c" \
   && grep -q '^#include <stdlib.h>' "$mod-mu/main.c" \
   && ! grep -q 'libc\.c' "$work/mmu.out" \
   && "$CC" -Wall -Wextra -std=c99 "$mod-mu"/*.c -o "$work/mmu.bin" 2>"$work/mmu.cc" \
   && "$work/mmu.bin" >"$work/mmu.stdout" 2>&1 \
   && cmp -s "$work/mmu.stdout" test/modules/map_unit/expected.out; then
    ok "map_unit (a namespace + type host expands inline; no artefact, no vtable)"
else
    bad "map_unit" "$(cat "$work/mmu.err" "$work/mmu.cc" "$work/mmu.stdout" 2>/dev/null | head -5)"
fi

rm -rf "$mod-mut"
mkdir -p "$mod-mut"
if "$work/ct-ast" build --emit-c test/modules/map_unit_type/main.ct -o "$mod-mut" \
        >"$work/mmut.out" 2>"$work/mmut.err" \
   && grep -qF 'strtol((a), &(char *){0}, 10)' "$mod-mut/main.c" \
   && grep -qF '((void)(a), ct_probe_void(""))' "$mod-mut/main.c" \
   && "$CC" -Wall -Wextra -std=c99 -I test/modules/map_unit_type/ctypes \
        "$mod-mut"/*.c -o "$work/mmut.bin" 2>"$work/mmut.cc" \
   && "$work/mmut.bin" >"$work/mmut.stdout" 2>&1 \
   && cmp -s "$work/mmut.stdout" test/modules/map_unit_type/expected.out; then
    ok "map_unit_type (array decay, pointer argument, compound literal, unused receiver)"
else
    bad "map_unit_type" "$(cat "$work/mmut.err" "$work/mmut.cc" "$work/mmut.stdout" 2>/dev/null | head -5)"
fi

# One mapping, two consumers (a `.h.ct` and a `.ct`): neither one gets a
# wrapper symbol, and the map JSON describes the static shape.
rm -rf "$mod-muc"
mkdir -p "$mod-muc"
if "$work/ct-ast" build --emit-c --emit-map "$work/mmuc.map" test/modules/map_unit_cross/main.ct \
        -o "$mod-muc" >"$work/mmuc.out" 2>"$work/mmuc.err" \
   && [ -f "$mod-muc/main.c" ] && [ -f "$mod-muc/parse.c" ] && [ -f "$mod-muc/parse.h" ] \
   && [ ! -f "$mod-muc/text.c" ] && [ ! -f "$mod-muc/text.h" ] \
   && grep -qF 'atoi((s))' "$mod-muc/parse.c" \
   && grep -q '^#include <stdlib.h>' "$mod-muc/parse.c" \
   && grep -q '^#include <stdlib.h>' "$mod-muc/main.c" \
   && grep -q '"static":true' "$work/mmuc.map" \
   && grep -q '"host":"type"' "$work/mmuc.map" \
   && grep -q '"type":"char \*"' "$work/mmuc.map" \
   && grep -q '"inline":true' "$work/mmuc.map" \
   && ! grep -q 'text\.c' "$work/mmuc.out" \
   && "$CC" -Wall -Wextra -std=c99 "$mod-muc"/*.c -o "$work/mmuc.bin" 2>"$work/mmuc.cc" \
   && "$work/mmuc.bin" >"$work/mmuc.stdout" 2>&1 \
   && cmp -s "$work/mmuc.stdout" test/modules/map_unit_cross/expected.out; then
    ok "map_unit_cross (one .m.ct shared by a .h.ct and a .ct consumer; both inline)"
else
    bad "map_unit_cross" "$(cat "$work/mmuc.err" "$work/mmuc.cc" "$work/mmuc.stdout" 2>/dev/null | head -5)"
fi

# SH-71 A-1: a mapping unit may import the `.h.ct` that owns the interface type
# its type host returns. The first hop ("str".method(...)) carries the trait
# signature's static type; the next hop is a variable, so dynamic dispatch
# applies (SH-72). The `.h.ct` emits `entry.c/.h`; the `.m.ct` emits nothing.
rm -rf "$mod-s71"
mkdir -p "$mod-s71"
if "$work/ct-ast" build --emit-c \
        test/modules/sh71_map_import_hdr/main.ct -o "$mod-s71" \
        >"$work/s71.out" 2>"$work/s71.err" \
   && [ -f "$mod-s71/entry.c" ] && [ -f "$mod-s71/entry.h" ] \
   && [ ! -f "$mod-s71/host.c" ] && [ ! -f "$mod-s71/host.h" ] \
   && grep -qF 'entry_new(' "$mod-s71/main.c" \
   && grep -qF 'r.vt->header(r.self' "$mod-s71/main.c" \
   && "$CC" -Wall -Wextra -std=c99 -I "$mod-s71" "$mod-s71"/*.c \
        -o "$work/s71.bin" 2>"$work/s71.cc" \
   && "$work/s71.bin" >"$work/s71.stdout" 2>&1 \
   && cmp -s "$work/s71.stdout" test/modules/sh71_map_import_hdr/expected.out; then
    ok "sh71_map_import_hdr (.m.ct imports the .h.ct; type host returns its interface)"
else
    bad "sh71_map_import_hdr" "$(cat "$work/s71.err" "$work/s71.cc" "$work/s71.stdout" 2>/dev/null | head -5)"
fi

# A chain of mapping units: `lib.m.ct` imports `base.m.ct`, so one consumer sees
# both maps and both prologues, and a change to the deeper unit still reaches
# the consumer's cache (the `.m` dependency digest follows the chain).
rm -rf "$work/mmch" "$work/mmchsrc"
mkdir -p "$work/mmch"
cp -r test/modules/map_unit_chain "$work/mmchsrc"
if "$work/ct-ast" build --emit-c "$work/mmchsrc/main.ct" -o "$work/mmch" \
        >"$work/mmch.out" 2>"$work/mmch.err" \
   && [ ! -f "$work/mmch/lib.c" ] && [ ! -f "$work/mmch/lib.h" ] \
   && [ ! -f "$work/mmch/base.c" ] && [ ! -f "$work/mmch/base.h" ] \
   && grep -q '^#include <stdlib.h>' "$work/mmch/main.c" \
   && grep -q '^#include <string.h>' "$work/mmch/main.c" \
   && ! grep -Eq '_iface|_vtbl|vtable|vt->|(void \*)0' "$work/mmch/main.c" \
   && ! grep -q 'lib\.c' "$work/mmch.out" \
   && "$CC" -Wall -Wextra -std=c99 "$work/mmch"/*.c -o "$work/mmch.bin" 2>"$work/mmch.cc" \
   && "$work/mmch.bin" >"$work/mmch.stdout" 2>&1 \
   && cmp -s "$work/mmch.stdout" test/modules/map_unit_chain/expected.out; then
    ok "map_unit_chain (a mapping unit imports another; both prologues reach the consumer)"
else
    bad "map_unit_chain" "$(cat "$work/mmch.err" "$work/mmch.cc" "$work/mmch.stdout" 2>/dev/null | head -5)"
fi

stamp() { stat -c %Y "$1" 2>/dev/null || stat -f %m "$1"; }
t0=$(stamp "$work/mmch/main.c")
"$work/ct-ast" build --emit-c "$work/mmchsrc/main.ct" -o "$work/mmch" >/dev/null 2>&1
if [ "$(stamp "$work/mmch/main.c")" = "$t0" ]; then
    ok "map_unit_chain cache: a warm build reuses the consumer"
else
    bad "map_unit_chain cache" "main.c was regenerated although nothing changed"
fi
sleep 1
touch "$work/mmchsrc/lib/base.m.ct"
"$work/ct-ast" build --emit-c "$work/mmchsrc/main.ct" -o "$work/mmch" >/dev/null 2>&1
if [ "$(stamp "$work/mmch/main.c")" != "$t0" ]; then
    ok "map_unit_chain cache: a transitive .m.ct change rebuilds the consumer"
else
    bad "map_unit_chain cache" "main.c was not rebuilt after the transitive .m.ct changed"
fi

# `sizeof p` is not an evaluation (spec §4.10): a side-effecting actual is still
# wrapped in the `(void)(…)` prefix, and two occurrences are not a duplicate use.
rm -rf "$work/mso"
mkdir -p "$work/mso/lib" "$work/mso/out"
printf '#include <stdlib.h>\nnamespace lib;\npub trait T { int sz(); }\nmap trait T for type char * { sz(s) -> pair(sizeof s, 0); }\npub trait U { int twice(); }\nmap trait U for type char * { twice(s) -> pair(sizeof s, sizeof s); }\n' >"$work/mso/lib/lib.m.ct"
printf 'import lib::lib;\n#include <stdio.h>\nstatic int hits;\nint pair(int a, int b) { return a + b; }\nchar *side(void) { hits++; return "x"; }\nint main(void)\n{\n    int n = side().sz();\n    int m = side().twice();\n    (void)n;\n    (void)m;\n    printf("%%d\\n", hits);\n    return 0;\n}\n' >"$work/mso/main.ct"
if "$work/ct-ast" build --emit-c "$work/mso/main.ct" -o "$work/mso/out" \
        >"$work/mso.out" 2>"$work/mso.err" \
   && grep -qF 'sizeof(char *)' "$work/mso/out/main.c" \
   && grep -qF 'sizeof(char *), sizeof(char *)' "$work/mso/out/main.c" \
   && grep -qF '(void)(' "$work/mso/out/main.c" \
   && "$CC" -Wall -Wextra -std=c99 "$work/mso/out"/*.c -o "$work/mso.bin" 2>"$work/mso.cc" \
   && "$work/mso.bin" >"$work/mso.stdout" 2>&1 \
   && [ "$(cat "$work/mso.stdout")" = "2" ]; then
    ok "static sizeof (not evaluated; the prefix keeps the side effect; duplicates allowed)"
else
    bad "static sizeof" "$(cat "$work/mso.err" "$work/mso.cc" "$work/mso.stdout" 2>/dev/null | head -5)"
fi

# A mapping unit may ship a sibling C shim (batch 39): `<base>.shim.h` declares
# what a recipe cannot spell (a global such as `errno`) and `<base>.shim.c`
# carries the implementation. The consumer's `.c` includes the header by base
# name, and the suggested `cc` line carries the include root and the shim source.
rm -rf "$work/mmsh" "$work/mmshsrc"
mkdir -p "$work/mmsh"
cp -r test/modules/map_unit_shim "$work/mmshsrc"
if "$work/ct-ast" build --emit-c "$work/mmshsrc/main.ct" -o "$work/mmsh" \
        >"$work/mmsh.out" 2>"$work/mmsh.err" \
   && [ ! -f "$work/mmsh/lib.c" ] && [ ! -f "$work/mmsh/lib.h" ] \
   && grep -qF '#include "lib.shim.h"' "$work/mmsh/main.c" \
   && grep -qF -- "-I '$work/mmshsrc/lib'" "$work/mmsh.out" \
   && grep -qF "$work/mmshsrc/lib/lib.shim.c" "$work/mmsh.out" \
   && "$CC" -Wall -Wextra -std=c99 -I "$work/mmshsrc/lib" "$work/mmsh"/*.c \
        "$work/mmshsrc/lib/lib.shim.c" -o "$work/mmsh.bin" 2>"$work/mmsh.cc" \
   && "$work/mmsh.bin" >"$work/mmsh.stdout" 2>&1 \
   && cmp -s "$work/mmsh.stdout" test/modules/map_unit_shim/expected.out; then
    ok "map_unit_shim (sibling shim header/source wired into the consumer)"
else
    bad "map_unit_shim" "$(cat "$work/mmsh.err" "$work/mmsh.cc" "$work/mmsh.stdout" 2>/dev/null | head -5)"
fi

t0=$(stamp "$work/mmsh/main.c")
"$work/ct-ast" build --emit-c "$work/mmshsrc/main.ct" -o "$work/mmsh" >/dev/null 2>&1
if [ "$(stamp "$work/mmsh/main.c")" = "$t0" ]; then
    ok "map_unit_shim cache: a warm build reuses the consumer"
else
    bad "map_unit_shim cache" "main.c was regenerated although nothing changed"
fi
sleep 1
touch "$work/mmshsrc/lib/lib.shim.h"
"$work/ct-ast" build --emit-c "$work/mmshsrc/main.ct" -o "$work/mmsh" >/dev/null 2>&1
if [ "$(stamp "$work/mmsh/main.c")" != "$t0" ]; then
    ok "map_unit_shim cache: a shim change rebuilds the consumer"
else
    bad "map_unit_shim cache" "main.c was not rebuilt after the shim header changed"
fi

# A static map's JSON names its shim, so a tool that consumes the map (an IDE,
# a packager) can carry the two C files; a map without one keeps the old shape.
rm -rf "$work/mmshmap" "$work/mnumap"
mkdir -p "$work/mmshmap" "$work/mnumap"
if "$work/ct-ast" build --emit-c --emit-map "$work/mmshmap/main.map" "$work/mmshsrc/main.ct" \
        -o "$work/mmshmap" >"$work/mmshmap.out" 2>"$work/mmshmap.err" \
   && grep -qF "\"shim\":{\"header\":\"$work/mmshsrc/lib/lib.shim.h\"" "$work/mmshmap/main.map" \
   && grep -qF "\"source\":\"$work/mmshsrc/lib/lib.shim.c\"" "$work/mmshmap/main.map" \
   && "$work/ct-ast" build --emit-c --emit-map "$work/mnumap/main.map" test/modules/map_unit/main.ct \
        -o "$work/mnumap" >/dev/null 2>&1 \
   && ! grep -qF '"shim"' "$work/mnumap/main.map"; then
    ok "map_unit_shim (--emit-map names the shim files; a plain map says nothing)"
else
    bad "map_unit_shim map JSON" "$(cat "$work/mmshmap.err" 2>/dev/null | head -5)"
fi

# A shim source without its header cannot declare anything for a recipe, so it
# is rejected by name rather than left for the linker.
rm -rf "$work/mbsc"
mkdir -p "$work/mbsc/lib" "$work/mbsc/out"
printf 'namespace lib;\npub trait T { int m(); }\nmap trait T for namespace lib { m() -> ct_x(); }\n' \
    >"$work/mbsc/lib/lib.m.ct"
printf 'int ct_x(void) { return 1; }\n' >"$work/mbsc/lib/lib.shim.c"
printf 'import lib::lib;\n\nint main(void) { return lib::T.m(); }\n' >"$work/mbsc/main.ct"
if "$work/ct-ast" build --emit-c "$work/mbsc/main.ct" -o "$work/mbsc/out" \
        >"$work/mbsc.out" 2>"$work/mbsc.err"; then
    bad "batch 39: shim_source_without_header" "expected a non-zero exit"
elif grep -qF 'a shim source needs a matching .shim.h' "$work/mbsc.err" \
     && grep -qF "$work/mbsc/lib/lib.shim.h" "$work/mbsc.err"; then
    ok "batch 39 (shim_source_without_header)"
else
    bad "batch 39: shim_source_without_header" "$(head -2 "$work/mbsc.err")"
fi

# A shim header must be a regular file: a directory with that name is rejected
# up front rather than left to the C compiler's include search.
rm -rf "$work/mbsd"
mkdir -p "$work/mbsd/lib" "$work/mbsd/out"
printf 'namespace lib;\npub trait T { int m(); }\nmap trait T for namespace lib { m() -> ct_x(); }\n' \
    >"$work/mbsd/lib/lib.m.ct"
mkdir "$work/mbsd/lib/lib.shim.h"
printf 'import lib::lib;\n\nint main(void) { return lib::T.m(); }\n' >"$work/mbsd/main.ct"
if "$work/ct-ast" build --emit-c "$work/mbsd/main.ct" -o "$work/mbsd/out" \
        >/dev/null 2>"$work/mbsd.err"; then
    bad "batch 39: shim_header_not_a_file" "expected a non-zero exit"
elif grep -qF 'a shim header is not a readable file' "$work/mbsd.err"; then
    ok "batch 39 (shim_header_not_a_file)"
else
    bad "batch 39: shim_header_not_a_file" "$(head -2 "$work/mbsd.err")"
fi

# Batch 40: a literal receiver reaches a type host, the shim beside the unit
# supplies what a recipe cannot spell, and two `toString()` calls in one
# expression take two ring slots -- a single static buffer would print `6 6`.
rm -rf "$work/mmlit"
mkdir -p "$work/mmlit"
if "$work/ct-ast" build --emit-c test/modules/map_unit_literals/main.ct -o "$work/mmlit" \
        >"$work/mmlit.out" 2>"$work/mmlit.err" \
   && [ ! -f "$work/mmlit/lit.c" ] && [ ! -f "$work/mmlit/lit.h" ] \
   && grep -qF '#include "lit.shim.h"' "$work/mmlit/main.c" \
   && grep -qF 'ct_lit_int((5))' "$work/mmlit/main.c" \
   && grep -qF 'ct_lit_str(("lit"))' "$work/mmlit/main.c" \
   && "$CC" -Wall -Wextra -std=c99 -I test/modules/map_unit_literals/lit "$work/mmlit"/*.c \
        -o "$work/mmlit.bin" 2>"$work/mmlit.cc" \
   && "$work/mmlit.bin" >"$work/mmlit.stdout" 2>&1 \
   && cmp -s "$work/mmlit.stdout" test/modules/map_unit_literals/expected.out; then
    ok "map_unit_literals (literal receivers, a sibling shim, two ring slots in one expression)"
else
    bad "map_unit_literals" "$(cat "$work/mmlit.err" "$work/mmlit.cc" "$work/mmlit.stdout" 2>/dev/null | head -5)"
fi

# `ct check` accepts a mapping unit (P0-3): a valid one exits 0, and a binding
# whose parameter count drifts from the trait's method is still an error.
if "$work/ct-ast" check test/modules/map_unit_literals/lit/lit.m.ct \
        >"$work/mchk.out" 2>"$work/mchk.err"; then
    ok "ct check (a valid .m.ct exits 0)"
else
    bad "ct check (valid .m.ct)" "$(head -2 "$work/mchk.err")"
fi
printf 'namespace drift;\npub trait T { int m(); }\nmap trait T for type char * { m(s, extra) -> strchr(s, extra); }\n' \
    >"$work/drift.m.ct"
if "$work/ct-ast" check "$work/drift.m.ct" >"$work/mchk2.out" 2>"$work/mchk2.err"; then
    bad "ct check (signature drift)" "expected a non-zero exit"
elif grep -qF "a type host binding has 2 parameters but method 'm' takes 0" "$work/mchk2.err"; then
    ok "ct check (a drifted .m.ct signature exits non-zero)"
else
    bad "ct check (signature drift)" "$(head -2 "$work/mchk2.err")"
fi

# Batch 41: a static map is expanded at the call site, so a method may end in
# `...` and the recipe forwards every actual the named parameters left over.
# The same fixture drops the trait segment (`std::io::puts`), which resolves to
# the one recipe bound on that namespace host.
rm -rf "$mod-mmv"
mkdir -p "$mod-mmv"
if "$work/ct-ast" build --emit-c test/modules/map_unit_varargs/main.ct -o "$mod-mmv" \
        >"$work/mmv.out" 2>"$work/mmv.err" \
   && [ ! -f "$mod-mmv/io.c" ] && [ ! -f "$mod-mmv/io.h" ] \
   && grep -qF 'puts(("ns-puts"))' "$mod-mmv/main.c" \
   && grep -qF 'printf(("ns-zero\n"))' "$mod-mmv/main.c" \
   && grep -qF 'printf(("ns-one %d\n"), (1))' "$mod-mmv/main.c" \
   && grep -qF 'printf(("ns-six %d %d %d %d %d %d\n"), (1), (2), (3), (4), (5), (6))' \
        "$mod-mmv/main.c" \
   && grep -qF 'snprintf((buf), (sizeof(buf)), ("%d/%d"), (7), (9))' "$mod-mmv/main.c" \
   && grep -qF 'printf((("type %d %d\n")) ? (("type %d %d\n")) : "", (4), (5))' \
        "$mod-mmv/main.c" \
   && ! grep -Eq '_iface|_vtbl|vtable|vt->' "$mod-mmv/main.c" \
   && "$CC" -Wall -Wextra -std=c99 "$mod-mmv"/*.c -o "$work/mmv.bin" 2>"$work/mmv.cc" \
   && "$work/mmv.bin" >"$work/mmv.stdout" 2>&1 \
   && cmp -s "$work/mmv.stdout" test/modules/map_unit_varargs/expected.out; then
    ok "map_unit_varargs (0/1/3/6 forwarded actuals, snprintf reorder, bare namespace call)"
else
    bad "map_unit_varargs" \
        "$(cat "$work/mmv.err" "$work/mmv.cc" "$work/mmv.stdout" 2>/dev/null | head -5)"
fi

# P20-01: two packages bind `len` to `char *`. A qualified call picks one map;
# the unqualified call still fails and names both qualified spellings.
rm -rf "$work/p20mm"
mkdir -p "$work/p20mm"
if "$work/ct-ast" build --emit-c test/modules/p20_two_pkg_same_method/main.ct -o "$work/p20mm" \
        >"$work/p20mm.out" 2>"$work/p20mm.err" \
   && grep -qF 'strlen((s))' "$work/p20mm/main.c" \
   && grep -qF 'strlen((buf))' "$work/p20mm/main.c" \
   && "$CC" -Wall -Wextra -std=c99 "$work/p20mm"/*.c -o "$work/p20mm.bin" 2>"$work/p20mm.cc" \
   && "$work/p20mm.bin" >"$work/p20mm.stdout" 2>&1 \
   && cmp -s "$work/p20mm.stdout" test/modules/p20_two_pkg_same_method/expected.out; then
    ok "p20_two_pkg_same_method (qualified call picks one of two char * len maps)"
else
    bad "p20_two_pkg_same_method" \
        "$(cat "$work/p20mm.err" "$work/p20mm.cc" "$work/p20mm.stdout" 2>/dev/null | head -5)"
fi
if "$work/ct-ast" build --emit-c test/modules/p20_two_pkg_same_method/ambig.ct -o "$work/p20mm" \
        >"$work/p20amb.out" 2>"$work/p20amb.err"; then
    bad "p20_two_pkg_ambiguous" "expected a non-zero exit"
elif grep -qF "use 'a_ALen::p20_len' or 'b_BLen::p20_len'" "$work/p20amb.err" \
     && grep -qF "ambiguous type-host map for method 'p20_len' on type 'char *'" "$work/p20amb.err"; then
    ok "p20_two_pkg_ambiguous (both qualified spellings in the hint)"
else
    bad "p20_two_pkg_ambiguous" "$(head -3 "$work/p20amb.err")"
fi

# P20-01 builds the qualified-call node itself (`aux == 6`), so it must still run
# the arity check the other static-recipe forms run; otherwise the recipe drops
# an extra actual with no diagnostic (the receiver is not one of the method's
# parameters).
rm -rf "$work/p20qa"
mkdir -p "$work/p20qa"
if "$work/ct-ast" build --emit-c test/modules/p20_qual_arity/ok.ct -o "$work/p20qa" \
        >"$work/p20qa.out" 2>"$work/p20qa.err" \
   && "$CC" -Wall -Wextra -std=c99 "$work/p20qa"/*.c -o "$work/p20qa.bin" 2>"$work/p20qa.cc" \
   && "$work/p20qa.bin" >"$work/p20qa.stdout" 2>&1 \
   && cmp -s "$work/p20qa.stdout" test/modules/p20_qual_arity/expected.out; then
    ok "p20_qual_arity_ok (qualified call with exactly the method's parameters)"
else
    bad "p20_qual_arity_ok" \
        "$(cat "$work/p20qa.err" "$work/p20qa.cc" "$work/p20qa.stdout" 2>/dev/null | head -5)"
fi
rm -rf "$work/p20qa2"
mkdir -p "$work/p20qa2"
if ! "$work/ct-ast" build --emit-c --check-level=warn \
        test/modules/p20_qual_arity/more.ct -o "$work/p20qa2" \
        >"$work/p20qa2.out" 2>"$work/p20qa2.err"; then
    bad "p20_qual_arity_more" "expected a build with an arity warning: $(head -2 "$work/p20qa2.err")"
elif grep -qF "warning: arity mismatch: 'len' takes 0 argument(s), 1 given" "$work/p20qa2.err"; then
    ok "p20_qual_arity_more (qualified call reports the extra actual)"
else
    bad "p20_qual_arity_more" "$(head -3 "$work/p20qa2.err")"
fi

# A shim is wired by its base name: the consumer includes `<base>.shim.h`, so a
# header under any other name is silently never included and the recipe's C
# helper stays undeclared. This is the negative for the naming rule the std
# mapping units rely on (`String.m.ct` needs `String.shim.h`, not `StrUtil.shim.h`).
rm -rf "$work/mbsn"
mkdir -p "$work/mbsn/lib" "$work/mbsn/out"
printf 'namespace lib;\npub trait T { int m(); }\nmap trait T for namespace lib { m() -> ct_x(); }\n' \
    >"$work/mbsn/lib/lib.m.ct"
printf 'static inline int ct_x(void) { return 1; }\n' >"$work/mbsn/lib/Wrong.shim.h"
printf 'import lib::lib;\n\nint main(void) { return lib::T.m(); }\n' >"$work/mbsn/main.ct"
"$work/ct-ast" build --emit-c "$work/mbsn/main.ct" -o "$work/mbsn/out" \
    >"$work/mbsn.out" 2>"$work/mbsn.err"
mbsn_ct=$?
if [ "$mbsn_ct" -eq 0 ] \
   && ! grep -qF 'Wrong.shim.h' "$work/mbsn/out/main.c" \
   && ! "$CC" -std=c99 "$work/mbsn/out/main.c" -o "$work/mbsn/main.bin" \
        >/dev/null 2>"$work/mbsn.cc"; then
    ok "batch 39 (a shim header must share the .m.ct base name)"
else
    bad "batch 39: shim_base_name_mismatch" \
        "$(cat "$work/mbsn.err" "$work/mbsn.cc" 2>/dev/null | head -2)"
fi

# Two mapping units in different directories may share a base name; both would
# become include roots for `<base>.shim.h`, so the build refuses to pick one.
rm -rf "$work/mdup"
mkdir -p "$work/mdup/a" "$work/mdup/b" "$work/mdup/out"
printf 'namespace a;\npub trait TA { int m(); }\nmap trait TA for namespace a { m() -> ct_a_x(); }\n' \
    >"$work/mdup/a/lib.m.ct"
printf 'static inline int ct_a_x(void) { return 1; }\n' >"$work/mdup/a/lib.shim.h"
printf 'namespace b;\npub trait TB { int m(); }\nmap trait TB for namespace b { m() -> ct_b_x(); }\n' \
    >"$work/mdup/b/lib.m.ct"
printf 'static inline int ct_b_x(void) { return 2; }\n' >"$work/mdup/b/lib.shim.h"
printf 'import a::lib;\nimport b::lib;\n\nint main(void) { return a::TA.m() + b::TB.m(); }\n' \
    >"$work/mdup/main.ct"
if "$work/ct-ast" build --emit-c "$work/mdup/main.ct" -o "$work/mdup/out" \
        >/dev/null 2>"$work/mdup.err"; then
    bad "batch 39: shim_base_ambiguous" "expected a non-zero exit"
elif grep -qF "shim base name 'lib' is ambiguous" "$work/mdup.err" \
     && grep -qF "$work/mdup/b" "$work/mdup.err" \
     && [ ! -f "$work/mdup/out/main.c" ]; then
    ok "batch 39 (shim_base_ambiguous, no artifacts)"
else
    bad "batch 39: shim_base_ambiguous" "$(head -2 "$work/mdup.err")"
fi

# The reference binding: a POSIX socket mapping whose shim holds the casts, the
# out-parameter and the `errno` accessor. Header-only, so no `.shim.c` is listed.
rm -rf "$work/mpsock"
mkdir -p "$work/mpsock"
if "$work/ct-ast" build --emit-c test/bindings/posix-socket/demo.ct -o "$work/mpsock" \
        >"$work/mpsock.out" 2>"$work/mpsock.err" \
   && grep -qF '#include "socket.shim.h"' "$work/mpsock/demo.c" \
   && grep -qF -- "-I 'test/bindings/posix-socket/posix'" "$work/mpsock.out" \
   && ! grep -qF '.shim.c' "$work/mpsock.out" \
   && "$CC" -Wall -Wextra -std=c99 -I test/bindings/posix-socket/posix "$work/mpsock"/*.c \
        -o "$work/mpsock.bin" 2>"$work/mpsock.cc" \
   && "$work/mpsock.bin" >"$work/mpsock.stdout" 2>&1 \
   && cmp -s "$work/mpsock.stdout" test/bindings/posix-socket/demo.expected.out; then
    ok "posix-socket binding (shim casts + errno accessor; header-only)"
else
    bad "posix-socket binding" "$(cat "$work/mpsock.err" "$work/mpsock.cc" "$work/mpsock.stdout" 2>/dev/null | head -5)"
fi

echo
echo "== header prologue (build mode copies the source's #include lines) =="
rm -rf "$mod-pro"
mkdir -p "$mod-pro"
if "$work/ct-ast" build --emit-c test/modules/hdr_prologue/main.h.ct -o "$mod-pro" \
        >"$work/mpro.out" 2>"$work/mpro.err" \
   && grep -q '^#include <stdio.h>$' "$mod-pro/main.h" \
   && ! grep -q 'PROLOGUE_MACRO' "$mod-pro/main.h" \
   && [ -z "$(hdr_instances "$mod-pro/main.h")" ] \
   && "$CC" -Wall -Wextra -std=c99 "$mod-pro"/*.c -o "$work/mpro.bin" 2>"$work/mpro.cc" \
   && "$work/mpro.bin" >"$work/mpro.stdout" 2>&1 \
   && cmp -s "$work/mpro.stdout" test/modules/hdr_prologue/expected.out; then
    ok "hdr_prologue (#include yes, #define no)"
else
    bad "hdr_prologue" "$(cat "$work/mpro.err" "$work/mpro.cc" "$work/mpro.stdout")"
fi

echo
echo "== cross-unit linking (Batch 2) =="
# A `pub` global is defined by its own unit and declared `extern` in that unit's
# header, so an importing unit sees the same object instead of a private copy.
rm -rf "$mod-pg"
mkdir -p "$mod-pg"
if "$work/ct-ast" build --emit-c test/modules/pub_global/main.ct -o "$mod-pg" \
        >"$work/mpg.out" 2>"$work/mpg.err" \
   && grep -q '^extern int g_counter;$' "$mod-pg/count.h" \
   && grep -q '^int g_counter = 5;$' "$mod-pg/count.c" \
   && "$CC" -Wall -Wextra -std=c99 "$mod-pg"/*.c -o "$work/mpg.bin" 2>"$work/mpg.cc" \
   && "$work/mpg.bin" >"$work/mpg.stdout" 2>&1 \
   && cmp -s "$work/mpg.stdout" test/modules/pub_global/expected.out; then
    ok "pub_global (the header declares, the owning unit defines)"
else
    bad "pub_global" "$(cat "$work/mpg.err" "$work/mpg.cc" "$work/mpg.stdout" 2>/dev/null)"
fi

# A `pub trait` implemented for a `pub struct` gives its vtable external
# linkage: the owning unit defines it, its header declares it `extern`, and
# another unit may box an instance of that struct. Three identical imports must
# still produce a single `#include`.
rm -rf "$mod-xb"
mkdir -p "$mod-xb"
if "$work/ct-ast" build --emit-c test/modules/xunit_box/main.ct -o "$mod-xb" \
        >"$work/mxb.out" 2>"$work/mxb.err" \
   && grep -q '^extern const struct Stream_vtbl ct_Conn_Stream_vtable;$' "$mod-xb/net.h" \
   && grep -q '^const struct Stream_vtbl ct_Conn_Stream_vtable = {$' "$mod-xb/net.c" \
   && [ "$(grep -c '#include "net.h"' "$mod-xb/main.c")" = "1" ] \
   && "$CC" -Wall -Wextra -std=c99 "$mod-xb"/*.c -o "$work/mxb.bin" 2>"$work/mxb.cc" \
   && "$work/mxb.bin" >"$work/mxb.stdout" 2>&1 \
   && cmp -s "$work/mxb.stdout" test/modules/xunit_box/expected.out; then
    ok "xunit_box (a public vtable crosses the unit boundary; imports dedupe)"
else
    bad "xunit_box" "$(cat "$work/mxb.err" "$work/mxb.cc" "$work/mxb.stdout" 2>/dev/null)"
fi

# An `extern` declaration names a symbol the C library owns: it lands in the
# header and defines nothing, so a hand-written C file can supply the object.
rm -rf "$mod-ex"
mkdir -p "$mod-ex"
if "$work/ct-ast" build --emit-c test/modules/extern_decl/main.ct -o "$mod-ex" \
        >"$work/mex.out" 2>"$work/mex.err" \
   && grep -q '^extern int lib_flag;$' "$mod-ex/lib.h" \
   && ! grep -Eq '^int lib_flag[ ;=]' "$mod-ex/lib.c" \
   && grep -q '^int lib_fn(int);$' "$mod-ex/lib.h" \
   && ! grep -q 'lib_fn(int x) {' "$mod-ex/lib.c" \
   && "$CC" -Wall -Wextra -std=c99 "$mod-ex"/*.c test/modules/extern_decl/lib_impl.c \
        -o "$work/mex.bin" 2>"$work/mex.cc" \
   && "$work/mex.bin" >"$work/mex.stdout" 2>&1 \
   && cmp -s "$work/mex.stdout" test/modules/extern_decl/expected.out; then
    ok "extern_decl (declaration only; the C library owns the symbol)"
else
    bad "extern_decl" "$(cat "$work/mex.err" "$work/mex.cc" "$work/mex.stdout" 2>/dev/null)"
fi

# 2b.3: a map instance may be spelled namespace-qualified. Globals carry their
# namespace in the C name, so the instance and everything named after it are
# mangled together.
rm -rf "$mod-mn"
mkdir -p "$mod-mn"
if "$work/ct-ast" build --emit-c test/modules/map_ns/main.ct -o "$mod-mn" \
        >"$work/mmn.out" 2>"$work/mmn.err" \
   && grep -q 'ct_hal_uart1_hal_Writer_vtable' "$mod-mn/uart.c" \
   && "$CC" -Wall -Wextra -std=c99 "$mod-mn"/*.c -o "$work/mmn.bin" 2>"$work/mmn.cc" \
   && "$work/mmn.bin" >"$work/mmn.stdout" 2>&1 \
   && cmp -s "$work/mmn.stdout" test/modules/map_ns/expected.out; then
    ok "map_ns (a qualified instance name resolves to the declared name)"
else
    bad "map_ns" "$(cat "$work/mmn.err" "$work/mmn.cc" "$work/mmn.stdout" 2>/dev/null)"
fi

# SH-20: a namespace host crosses units through the header. The provider
# defines the exported vtable, the wrapper stays static, and the consumer boxes
# NULL through `Trait::ns` (it declares no instance).
rm -rf "$mod-nh"
mkdir -p "$mod-nh"
if "$work/ct-ast" build --emit-c test/modules/ns_host/main.ct -o "$mod-nh" \
        >"$work/mnh4.out" 2>"$work/mnh4.err" \
   && grep -q '^extern const struct hal_Writer_vtbl ct_hal_Writer_vtable;$' "$mod-nh/writer.h" \
   && grep -q '^const struct hal_Writer_vtbl ct_hal_Writer_vtable = {' "$mod-nh/writer.c" \
   && grep -q '^static int ct_hal_Writer_write(void \*self' "$mod-nh/writer.c" \
   && grep -q '(void \*)0, &ct_hal_Writer_vtable' "$mod-nh/main.c" \
   && "$CC" -Wall -Wextra -std=c99 "$mod-nh"/*.c -o "$work/mnh4.bin" 2>"$work/mnh4.cc" \
   && "$work/mnh4.bin" >"$work/mnh4.stdout" 2>&1 \
   && cmp -s "$work/mnh4.stdout" test/modules/ns_host/expected.out; then
    ok "ns_host (a namespace host exports its vtable and boxes NULL cross-unit)"
else
    bad "ns_host" "$(cat "$work/mnh4.err" "$work/mnh4.cc" "$work/mnh4.stdout" 2>/dev/null)"
fi

# Globals are mangled by their namespace, so two units may each export `h`.
# The consumer reads and writes both through the qualified form.
rm -rf "$mod-ng"
mkdir -p "$mod-ng"
if "$work/ct-ast" build --emit-c test/modules/ns_globals/main.ct -o "$mod-ng" \
        >"$work/mng.out" 2>"$work/mng.err" \
   && grep -q '^extern int a_h;$' "$mod-ng/one.h" \
   && grep -q '^extern int b_h;$' "$mod-ng/two.h" \
   && grep -q '^int a_h = 1;$' "$mod-ng/one.c" \
   && grep -q '^int b_h = 10;$' "$mod-ng/two.c" \
   && "$CC" -Wall -Wextra -std=c99 "$mod-ng"/*.c -o "$work/mng.bin" 2>"$work/mng.cc" \
   && "$work/mng.bin" >"$work/mng.stdout" 2>&1 \
   && cmp -s "$work/mng.stdout" test/modules/ns_globals/expected.out; then
    ok "ns_globals (the namespace prefixes the C name; a::h names one object)"
else
    bad "ns_globals" "$(cat "$work/mng.err" "$work/mng.cc" "$work/mng.stdout" 2>/dev/null)"
fi

# Two imports exporting one source name: a bare reference is refused, and the
# diagnostic asks for the qualified form.
if "$work/ct-ast" build --emit-c test/modules/ambig_global/main.ct -o "$work/mod-bad" \
        >"$work/mag.out" 2>"$work/mag.err"; then
    bad "ambig_global" "expected a non-zero exit"
elif grep -q "variable 'h' is exported by more than one namespace" "$work/mag.err"; then
    ok "ambig_global (a bare name that two namespaces export is refused)"
else
    bad "ambig_global" "no ambiguity diagnostic: $(cat "$work/mag.err")"
fi

# M4: the same ambiguity inside a braced static initialiser, whose text is
# rewritten by name. It used to be emitted verbatim for `cc` to reject.
if "$work/ct-ast" build --emit-c test/modules/ambig_global/main_init.ct -o "$work/mod-bad" \
        >"$work/magi.out" 2>"$work/magi.err"; then
    bad "ambig_global_init" "expected a non-zero exit"
elif grep -qF "global 'h' is declared by more than one import and cannot be named in a static initializer" \
        "$work/magi.err"; then
    ok "ambig_global_init (an ambiguous global is diagnosed in a static initialiser)"
else
    bad "ambig_global_init" "no ambiguity diagnostic: $(cat "$work/magi.err")"
fi

# M4: two namespaces export `size`; a static initialiser cannot pick a C
# spelling, so the ambiguity is a diagnostic rather than a silent choice.
if "$work/ct-ast" build --emit-c test/modules/ambig_func_init/main.ct -o "$work/mod-bad" \
        >"$work/maf.out" 2>"$work/maf.err"; then
    bad "ambig_func_init" "expected a non-zero exit"
elif grep -qF "function 'size' is declared by more than one namespace and cannot be named in a static initializer" \
        "$work/maf.err"; then
    ok "ambig_func_init (an ambiguous function is diagnosed in a static initialiser)"
else
    bad "ambig_func_init" "no ambiguity diagnostic: $(cat "$work/maf.err")"
fi

# SH-18: an exported type in a namespace is reachable by its bare name, so a
# consumer need not alias-import it. `Uart` becomes `struct hal_Uart` and
# `Writer` becomes `struct hal_Writer_iface`.
rm -rf "$mod-nt"
mkdir -p "$mod-nt"
if "$work/ct-ast" build --emit-c test/modules/ns_types/main.ct -o "$mod-nt" \
        >"$work/mnt.out" 2>"$work/mnt.err" \
   && grep -q 'struct hal_Uart u' "$mod-nt/main.c" \
   && grep -q 'struct hal_Writer_iface w;' "$mod-nt/main.c" \
   && "$CC" -Wall -Wextra -std=c99 "$mod-nt"/*.c -o "$work/mnt.bin" 2>"$work/mnt.cc" \
   && "$work/mnt.bin" >"$work/mnt.stdout" 2>&1 \
   && cmp -s "$work/mnt.stdout" test/modules/ns_types/expected.out; then
    ok "ns_types (a bare exported type name resolves to its namespaced C name)"
else
    bad "ns_types" "$(cat "$work/mnt.err" "$work/mnt.cc" "$work/mnt.stdout" 2>/dev/null)"
fi

# Batch 5: a `pub enum` reaches the dependency's header and its members import
# as constants. The consumer writes `Level` (bare), `Mid` (bare member) and
# `app::High` (qualified member), and the compiler emits the owner's C names.
rm -rf "$mod-ne"
mkdir -p "$mod-ne"
if "$work/ct-ast" build --emit-c test/modules/enum_export/main.ct -o "$mod-ne" \
        >"$work/mne.out" 2>"$work/mne.err" \
   && grep -q 'enum app_Level {' "$mod-ne/kinds.h" \
   && grep -q 'enum app_Level l' "$mod-ne/main.c" \
   && "$CC" -Wall -Wextra -std=c99 "$mod-ne"/*.c -o "$work/mne.bin" 2>"$work/mne.cc" \
   && "$work/mne.bin" >"$work/mne.stdout" 2>&1 \
   && cmp -s "$work/mne.stdout" test/modules/enum_export/expected.out; then
    ok "enum_export (an exported enum reaches the header and its members import)"
else
    bad "enum_export" "$(cat "$work/mne.err" "$work/mne.cc" "$work/mne.stdout" 2>/dev/null)"
fi

# ... and an exported union travels the same route: the header carries the tag
# under its namespace prefix and a consumer reaches it by its bare name.
rm -rf "$mod-nu"
mkdir -p "$mod-nu"
if "$work/ct-ast" build --emit-c test/modules/union_export/main.ct -o "$mod-nu" \
        >"$work/mnu.out" 2>"$work/mnu.err" \
   && grep -q 'union app_Value {' "$mod-nu/kinds.h" \
   && grep -q 'union app_Value v' "$mod-nu/main.c" \
   && "$CC" -Wall -Wextra -std=c99 "$mod-nu"/*.c -o "$work/mnu.bin" 2>"$work/mnu.cc" \
   && "$work/mnu.bin" >"$work/mnu.stdout" 2>&1 \
   && cmp -s "$work/mnu.stdout" test/modules/union_export/expected.out; then
    ok "union_export (an exported union reaches the header and imports by bare name)"
else
    bad "union_export" "$(cat "$work/mnu.err" "$work/mnu.cc" "$work/mnu.stdout" 2>/dev/null)"
fi

# ... and a container element that lives in another unit is supported: the unit
# that names the instance writes private copies of the element helpers and the
# instance methods, so the element's definition is in scope (Phase 33 O3).
rm -rf "$mod-fx"
mkdir -p "$mod-fx"
if "$work/ct-ast" build --emit-c test/modules/p31_cross_unit_elem/main.ct -o "$mod-fx" \
        >"$work/mfx.out" 2>"$work/mfx.err" \
   && "$CC" -Wall -Wextra -std=c99 "$mod-fx"/*.c -o "$work/mfx.bin" 2>"$work/mfx.cc" \
   && "$work/mfx.bin" >"$work/mfx.stdout" 2>&1; then
    ok "p31_cross_unit_elem (an interface element from another unit is emitted in the consumer)"
else
    bad "p31_cross_unit_elem" "$(cat "$work/mfx.err" "$work/mfx.cc" "$work/mfx.stdout" 2>/dev/null)"
fi
# ... the same holds for an owning element (one that carries `retain` /
# `release`): the consumer writes its helper pair and method copies too.
rm -rf "$mod-fx"
mkdir -p "$mod-fx"
if "$work/ct-ast" build --emit-c test/modules/p31_cross_unit_owned/main.ct -o "$mod-fx" \
        >"$work/mfo.out" 2>"$work/mfo.err" \
   && "$CC" -Wall -Wextra -std=c99 "$mod-fx"/*.c -o "$work/mfo.bin" 2>"$work/mfo.cc" \
   && "$work/mfo.bin" >"$work/mfo.stdout" 2>&1; then
    ok "p31_cross_unit_owned (an owning element from another unit is emitted in the consumer)"
else
    bad "p31_cross_unit_owned" "$(cat "$work/mfo.err" "$work/mfo.cc" "$work/mfo.stdout" 2>/dev/null)"
fi

# Phase 33 O3 (E33-13/E33-14): the consumer's generated C carries private static
# copies of a foreign element's instance methods, the container header keeps the
# type only, and the program runs to its recorded output.
rm -rf "$work/cu-out"
mkdir -p "$work/cu-out"
# LANG-51 / D-037: a foreign plain-struct element (`Point`) moves the
# instance to its single owner header/unit (elem.h/elem.c) with external
# linkage and a published prototype; an interface element (`Show`) keeps the
# Phase-33 consumer static copy because its `X_iface` struct is generated in
# the consumer. No `Vec_<element>_*` copy is duplicated at link time.
if "$work/ct-ast" build --emit-c test/modules/cross_unit_elem/main.ct -o "$work/cu-out" \
        >"$work/cu.out" 2>"$work/cu.err" \
   && ! grep -q 'ct_Vec_Point_push\|ct_Vec_Show__iface_push\|__elem_retain' "$work/cu-out/ct_runtime.h" \
   && grep -q 'int ct_Vec_Point_push(' "$work/cu-out/elem.h" \
   && grep -q 'int ct_Vec_Point_push(' "$work/cu-out/elem.c" \
   && ! grep -q 'static .*ct_Vec_Point_push' "$work/cu-out/main.c" \
   && "$CC" -Wall -Wextra -std=c99 "$work/cu-out"/*.c -o "$work/cu.bin" 2>"$work/cu.cc" \
   && "$work/cu.bin" >"$work/cu.stdout" 2>&1 \
   && cmp -s "$work/cu.stdout" test/modules/cross_unit_elem/expected.out; then
    ok "p33_cross_unit (a foreign element runs; its owner publishes one layout/method set)"
else
    bad "p33_cross_unit" "$(cat "$work/cu.err" "$work/cu.cc" "$work/cu.stdout" 2>/dev/null)"
fi
# ... and the owner method is one global symbol; the interface copy stays a
# local symbol, so two consumers never collide at link time.
rm -rf "$work/cu-obj"
mkdir -p "$work/cu-obj"
cu_obj_ok=1
for cu_c in "$work/cu-out"/*.c; do
    if [ ! -f "$cu_c" ]; then cu_obj_ok=0; break; fi
    "$CC" -Wall -Wextra -std=c99 -c "$cu_c" \
        -o "$work/cu-obj/$(basename "$cu_c" .c).o" 2>/dev/null || cu_obj_ok=0
done
cu_point_t=$(nm "$work/cu-obj"/*.o 2>/dev/null | grep -Ec '^[0-9a-fA-F]+ T _?ct_Vec_Point_push$')
if [ "$cu_obj_ok" -eq 1 ] && [ "$cu_point_t" -eq 1 ] \
   && nm "$work/cu-obj/main.o" 2>/dev/null | grep -Eq ' t _?ct_Vec_Show__iface_push$'; then
    ok "p33_nm (one global owner method, consumer interface copy is local)"
else
    bad "p33_nm" "a copied method is not a local symbol, or a global duplicate appeared"
fi
# E33-15: the same block's second build, in its own directory: a bound trait the
# instantiating unit cannot see is one L33-6, never a silent pass.
rm -rf "$work/cu-bad"
mkdir -p "$work/cu-bad"
if "$work/ct-ast" build --emit-c test/modules/errors/bound_trait_invisible/main.ct \
        -o "$work/cu-bad" >"$work/cub.out" 2>"$work/cub.err"; then
    bad "p33_cross_unit (bound visibility)" "the build was accepted"
elif ! grep -q "unknown trait 'Show' in a generic bound" "$work/cub.err"; then
    bad "p33_cross_unit (bound visibility)" "$(cat "$work/cub.err")"
elif [ "$(grep -c 'error:' "$work/cub.err")" -ne 1 ]; then
    bad "p33_cross_unit (bound visibility)" "expected exactly one diagnostic: $(cat "$work/cub.err")"
else
    ok "p33_cross_unit (an invisible bound trait is one L33-6)"
fi
# E35-8: a generic trait instance must be created in the unit that owns the
# template; a consumer naming `Iter<int>` is one L35-4, never a silent pass.
rm -rf "$work/cu-p35"
mkdir -p "$work/cu-p35"
if "$work/ct-ast" build --emit-c test/modules/errors/p35_cross_unit/main.ct \
        -o "$work/cu-p35" >"$work/cu35.out" 2>"$work/cu35.err"; then
    bad "p35_cross_unit" "the build was accepted"
elif ! grep -q "a generic trait instance must be created in its owner unit" "$work/cu35.err"; then
    bad "p35_cross_unit" "$(cat "$work/cu35.err")"
elif [ "$(grep -c 'error:' "$work/cu35.err")" -ne 1 ]; then
    bad "p35_cross_unit" "expected exactly one diagnostic: $(cat "$work/cu35.err")"
else
    ok "p35_cross_unit (a foreign generic trait instance is one L35-4)"
fi
# ... and a bounded declaration with no instantiation is accepted. 208 has no
# `prog.ct` on purpose: it is driven here, not by the behavioural loop.
rm -rf "$work/cu-208"
mkdir -p "$work/cu-208"
if "$work/ct-ast" build --emit-c test/ast/208_bound_decl_only/decl.ct \
        -o "$work/cu-208" >"$work/cu208.out" 2>"$work/cu208.err"; then
    ok "p33_cross_unit (a bounded declaration alone is accepted)"
else
    bad "p33_cross_unit (declaration only)" "$(cat "$work/cu208.err")"
fi

# ... and two namespaces exporting one bare type name make it ambiguous.
if "$work/ct-ast" build --emit-c test/modules/ambig_type/main.ct -o "$work/mod-bad" \
        >"$work/mat.out" 2>"$work/mat.err"; then
    bad "ambig_type" "expected a non-zero exit"
elif grep -q "that type is exported by more than one namespace" "$work/mat.err"; then
    ok "ambig_type (a bare type name that two namespaces export is refused)"
else
    bad "ambig_type" "no ambiguity diagnostic: $(cat "$work/mat.err")"
fi

# SH-20: a map instance must be declared, and the diagnostic names the
# `void *` placeholder that serves as a host.
if "$work/ct-ast" test/ast/errors/map_no_instance.ct -o "$work/mni.c" \
        >"$work/mni.out" 2>"$work/mni.err"; then
    bad "map instance" "expected a non-zero exit"
elif grep -q "use 'void \*missing;' as its host" "$work/mni.err"; then
    ok "map (an undeclared instance names the void * placeholder)"
else
    bad "map instance" "$(cat "$work/mni.err")"
fi

# Nested function pointers and function-pointer array parameters are refused
# with a message of their own (batch 3: D-7 and the parameter rule), never with
# the generic "declarator has no name" / "unexpected token" fallback.
if "$work/ct-ast" test/ast/errors/fnptr_nested.ct -o "$work/fpn.c" \
        >"$work/fpn.out" 2>"$work/fpn.err"; then
    bad "fnptr nested" "expected a non-zero exit"
elif grep -q "nested function pointers are not supported" "$work/fpn.err"; then
    ok "fnptr (a nested declarator is refused by name)"
else
    bad "fnptr nested" "$(cat "$work/fpn.err")"
fi

if "$work/ct-ast" test/ast/errors/fnptr_array_param.ct -o "$work/fpa.c" \
        >"$work/fpa.out" 2>"$work/fpa.err"; then
    bad "fnptr array parameter" "expected a non-zero exit"
elif grep -q "function-pointer arrays are not supported as parameters" "$work/fpa.err"; then
    ok "fnptr (an array parameter is refused by name)"
else
    bad "fnptr array parameter" "$(cat "$work/fpa.err")"
fi

# An impl may ignore a parameter (the trait owns the signature). The casts that
# silence the warning must lead the body: a trailing `(void)_self;` would sit
# after the `return`, where it can never run.
if "$work/ct-ast" test/ast/23_impl_unused/prog.ct -o "$work/munused.c" \
        >"$work/munused.out" 2>"$work/munused.err" \
   && grep -q '    (void)mode;$' "$work/munused.c" \
   && awk '/\(void\)_self;/{u=NR} /return/{if(!r) r=NR} END{exit !(u>0 && r>0 && u<r)}' \
        "$work/munused.c"; then
    ok "impl (an unused parameter is silenced at the top of the body)"
else
    bad "impl unused parameter" "$(cat "$work/munused.err")"
fi

echo
echo "== metadata (map + #line) =="
if "$work/ct-ast" --emit-map - test/ast/11_map/prog.ct -o "$work/m11.c" \
        >"$work/m11.map" 2>"$work/m11.err" \
   && grep -q '"name":"Greeter"' "$work/m11.map" \
   && grep -q '"callee":"add"' "$work/m11.map" \
   && grep -q '"line":11' "$work/m11.map" \
   && grep -q '"symbol":"ct_Person_Greeter_greet"' "$work/m11.map"; then
    ok "--emit-map - (traits/structs/functions/impls/calls)"
else
    bad "map stdout" "$(cat "$work/m11.err")"
fi
if grep -q '^#line ' "$work/m11.c"; then
    bad "compile default" "an unexpected #line directive"
else
    ok "compile default (no #line)"
fi
if "$work/ct-ast" --line test/ast/11_map/prog.ct -o "$work/m11l.c" >/dev/null 2>&1 \
   && grep -q '^#line 1 "test/ast/11_map/prog.ct"' "$work/m11l.c"; then
    ok "--line (directive emitted)"
else
    bad "--line" "no directive in the generated C"
fi

rm -rf "$work/m11b"
mkdir -p "$work/m11b"
if "$work/ct-ast" build --emit-c --emit-map "$work/m11b/prog.map" test/ast/11_map/prog.ct \
        -o "$work/m11b" >"$work/m11b.out" 2>"$work/m11b.err" \
   && grep -q '^#line 1 "test/ast/11_map/prog.ct"' "$work/m11b/prog.c" \
   && grep -q '"compiler": "ct v' "$work/m11b/prog.map"; then
    ok "build default (#line on, map to a file)"
else
    bad "build metadata" "$(cat "$work/m11b.err")"
fi

rm -rf "$work/m11n"
mkdir -p "$work/m11n"
if "$work/ct-ast" build --emit-c --no-line test/ast/11_map/prog.ct -o "$work/m11n" \
        >"$work/m11n.out" 2>"$work/m11n.err" \
   && ! grep -q '^#line ' "$work/m11n/prog.c"; then
    ok "build --no-line (directive suppressed)"
else
    bad "build --no-line" "a directive survived"
fi

if "$work/ct-ast" --emit-map >"$work/mapa.out" 2>"$work/mapa.err"; then
    bad "--emit-map without an argument" "expected a non-zero exit"
elif grep -q "needs an argument" "$work/mapa.err"; then
    ok "--emit-map without an argument"
else
    bad "--emit-map without an argument" "no diagnostic on stderr"
fi
# the directory does not exist (and sits inside $work, so no sandbox rule is
# involved); the map write must fail with a diagnostic
if "$work/ct-ast" --emit-map "$work/no-such-dir/x.map" test/ast/11_map/prog.ct \
        -o "$work/m11u.c" >"$work/mapu.out" 2>"$work/mapu.err"; then
    bad "--emit-map to an unwritable path" "expected a non-zero exit"
elif grep -q "cannot write the map" "$work/mapu.err"; then
    ok "--emit-map to an unwritable path"
else
    bad "--emit-map to an unwritable path" "no diagnostic on stderr"
fi

echo
echo "== map construct (11.1-11.2) =="
# A `map` binding emits an instance-level wrapper plus a vtable, described by the
# `maps` field of the map JSON; 11.2 boxes the bound instance with that vtable.
if "$work/ct-ast" test/ast/13_map_instance/prog.ct -o "$work/mmap.c" \
        >"$work/mmap.out" 2>"$work/mmap.err" \
   && grep -q 'static int ct_uart1_Controller_send(void \*self' "$work/mmap.c" \
   && grep -q 'static const struct Controller_vtbl ct_uart1_Controller_vtable __attribute__((unused)) = {' "$work/mmap.c"; then
    ok "map (wrapper + vtable emitted)"
else
    bad "map emit" "$(cat "$work/mmap.err")"
fi
# `Controller c; c = uart1;` boxes the instance with `&ct_uart1_Controller_vtable`,
# not the struct-level `&ct_Uart_Controller_vtable` (which does not exist).
if "$work/ct-ast" test/ast/14_map_dispatch/prog.ct -o "$work/mmap2.c" \
        >"$work/mmap2.out" 2>"$work/mmap2.err" \
   && grep -q '(void \*)&uart1, &ct_uart1_Controller_vtable }' "$work/mmap2.c" \
   && ! grep -q 'ct_Uart_Controller_vtable' "$work/mmap2.c"; then
    ok "map (dispatch: the instance-level vtable boxes the instance)"
else
    bad "map dispatch" "$(cat "$work/mmap2.err")"
fi
if "$work/ct-ast" --emit-map - test/ast/13_map_instance/prog.ct -o "$work/mmapm.c" \
        >"$work/mmap.map" 2>"$work/mmapm.err" \
   && grep -Eq '"maps": *\[' "$work/mmap.map" \
   && grep -q '"instance":"uart1"' "$work/mmap.map" \
   && grep -q '"symbol":"ct_uart1_Controller_send"' "$work/mmap.map"; then
    ok "map (maps field in the map JSON)"
else
    bad "map JSON" "$(cat "$work/mmapm.err")"
fi
# S1a-0 C1: the map table grows on demand, so the 70th map (old MAX_MAPS = 64)
# is accepted and emits its wrapper and vtable. Each map needs its own instance
# because a duplicate (instance, trait) pair is refused before any cap matters.
mi=0
{
    printf 'trait Controller {\n    int send(char *buf, int len);\n}\n'
    printf 'struct Uart {\n    int fd;\n};\n'
    printf 'int mock_send(struct Uart *u, char *b, int n) {\n    (void)b;\n    return n + u->fd;\n}\n'
    while [ "$mi" -lt 70 ]; do
        printf 'struct Uart u%d;\n' "$mi"
        mi=$((mi + 1))
    done
    mi=0
    while [ "$mi" -lt 70 ]; do
        printf 'map trait Controller for instance u%d {\n    send(buf, len) -> mock_send(&u%d, buf, len);\n}\n' "$mi" "$mi"
        mi=$((mi + 1))
    done
    printf 'int main(void) { return 0; }\n'
} > "$work/map-many.ct"
if "$work/ct-ast" "$work/map-many.ct" -o "$work/map-many.c" \
        >"$work/map-many.out" 2>"$work/map-many.err" \
   && grep -q 'ct_u69_Controller_vtable' "$work/map-many.c"; then
    ok "map (table grows past MAX_MAPS)"
else
    bad "map cap" "$(cat "$work/map-many.err")"
fi
# 11.3: a map must bind every trait method; an unbound slot would be a null
# function pointer (calling it crashes at run time).
if "$work/ct-ast" test/ast/errors/map_partial.ct -o "$work/mmap3.c" \
        >"$work/mmap3.out" 2>"$work/mmap3.err"; then
    bad "map completeness" "expected a non-zero exit"
elif grep -q "is not bound by the map" "$work/mmap3.err"; then
    ok "map (every trait method must be bound)"
else
    bad "map completeness" "$(cat "$work/mmap3.err")"
fi
# 11.3: a CALL argument may be `&<another global>` or a member path on the
# instance. `15_map_args` also runs the boxed instance end to end.
if "$work/ct-ast" test/ast/15_map_args/prog.ct -o "$work/mmap4.c" \
        >"$work/mmap4.out" 2>"$work/mmap4.err" \
   && grep -q 'return ct_pick(&box_b, box_a.base);' "$work/mmap4.c"; then
    ok "map (CALL args: &other-global and instance member path)"
else
    bad "map args" "$(cat "$work/mmap4.err")"
fi
# 2b.1 / 2b.5: a bare name binds the C function itself - no wrapper is emitted,
# the slot points at the function, and the map JSON marks the binding.
if "$work/ct-ast" test/ast/22_map_direct/prog.ct -o "$work/mmd.c" \
        >"$work/mmd.out" 2>"$work/mmd.err" \
   && ! grep -q 'buf1_Sink_put' "$work/mmd.c" \
   && grep -q '^    \.put = ct_real_put$' "$work/mmd.c" \
   && "$work/ct-ast" --emit-map - test/ast/22_map_direct/prog.ct -o "$work/mmd2.c" \
        >"$work/mmd.map" 2>/dev/null \
   && grep -q '"symbol":"real_put","wrapper":false' "$work/mmd.map"; then
    ok "map (direct binding: no wrapper, JSON says wrapper:false)"
else
    bad "map direct" "$(cat "$work/mmd.err")"
fi
# A parenthesised CALL keeps its wrapper, and the JSON says so.
if "$work/ct-ast" --emit-map - test/ast/15_map_args/prog.ct -o "$work/mmd3.c" \
        >"$work/mmd3.map" 2>"$work/mmd3.err" \
   && grep -q '"symbol":"ct_box_a_Reader_read","wrapper":true' "$work/mmd3.map"; then
    ok "map (expression argument keeps the wrapper; JSON says wrapper:true)"
else
    bad "map wrapper flag" "$(cat "$work/mmd3.err")"
fi
# SH-20: a namespace host boxes NULL and names the vtable after the namespace
# (no object exists), and the map JSON says `"host":"namespace"`.
if "$work/ct-ast" --emit-map - test/ast/26_ns_host/prog.ct -o "$work/mnh.c" \
        >"$work/mnh.map" 2>"$work/mnh.err" \
   && grep -q '(void \*)0, &ct_hal_Writer_vtable' "$work/mnh.c" \
   && grep -q '^static int ct_hal_Writer_write(void \*self' "$work/mnh.c" \
   && grep -q '^const struct hal_Writer_vtbl ct_hal_Writer_vtable = {' "$work/mnh.c" \
   && grep -q '"host":"namespace"' "$work/mnh.map"; then
    ok "map (namespace host: NULL self, exported vtable, JSON host)"
else
    bad "map namespace host" "$(cat "$work/mnh.err")"
fi
if "$work/ct-ast" test/ast/errors/ns_host_no_map.ct -o "$work/mnh2.c" \
        >"$work/mnh2.out" 2>"$work/mnh2.err"; then
    bad "ns_host_no_map" "expected a non-zero exit"
elif grep -q "no map binds trait 'Writer' to namespace 'nosuch'" "$work/mnh2.err"; then
    ok "map (a namespace host with no map is refused at the box site)"
else
    bad "ns_host_no_map" "$(cat "$work/mnh2.err")"
fi
if "$work/ct-ast" test/ast/errors/ns_host_direct.ct -o "$work/mnh3.c" \
        >"$work/mnh3.out" 2>"$work/mnh3.err"; then
    bad "ns_host_direct" "expected a non-zero exit"
elif grep -q "a namespace host has no self: bind with a wrapper call" "$work/mnh3.err"; then
    ok "map (a namespace host refuses a direct binding)"
else
    bad "ns_host_direct" "$(cat "$work/mnh3.err")"
fi

echo
echo "== negative cases =="
rm -rf "$work/mod-bad"
mkdir -p "$work/mod-bad"
if "$work/ct-ast" build --emit-c --ns-root test/modules/ns_dir_mismatch \
        test/modules/ns_dir_mismatch/a/uart.ct -o "$work/mod-bad" \
        >"$work/mnbad.out" 2>"$work/mnbad.err"; then
    bad "ns_dir_mismatch" "expected a non-zero exit"
elif grep -q "^ctc: " "$work/mnbad.err"; then
    ok "ns_dir_mismatch (namespace/directory check)"
else
    bad "ns_dir_mismatch" "no diagnostic on stderr"
fi
if "$work/ct-ast" build --emit-c test/modules/inc_missing/main.ct -o "$work/mod-bad" \
        >"$work/mincm.out" 2>"$work/mincm.err"; then
    bad "inc_missing" "expected a non-zero exit"
elif grep -q "^ctc: " "$work/mincm.err"; then
    ok "inc_missing (unresolved import)"
else
    bad "inc_missing" "no diagnostic on stderr"
fi
# Only a `.h.ct` unit publishes an interface, so importing a plain `.ct` is a
# named error that also spells the fix.
rm -rf "$work/impbad"
mkdir -p "$work/impbad"
printf 'pub int helper(void);\nint helper(void) { return 1; }\n' >"$work/impbad/helper.ct"
printf 'import helper;\n\nint main(void) { return helper(); }\n' >"$work/impbad/main.ct"
if "$work/ct-ast" build --emit-c "$work/impbad/main.ct" -o "$work/mod-bad" \
        >"$work/mimpb.out" 2>"$work/mimpb.err"; then
    bad "import_plain_ct" "expected a non-zero exit"
elif grep -qF "only a .h.ct unit can be imported: rename 'helper.ct' to 'helper.h.ct'" "$work/mimpb.err"; then
    ok "import_plain_ct (a plain .ct unit is not importable)"
else
    bad "import_plain_ct" "no diagnostic: $(cat "$work/mimpb.err")"
fi
if "$work/ct-ast" build --emit-c --ns-root test/modules/alias_dup/src \
        test/modules/alias_dup/src/main.ct -o "$work/mod-bad" \
        >"$work/madup.out" 2>"$work/madup.err"; then
    bad "alias_dup" "expected a non-zero exit"
elif grep -q "one alias names two imports" "$work/madup.err"; then
    ok "alias_dup (one alias, two imports)"
else
    bad "alias_dup" "no alias diagnostic: $(cat "$work/madup.err")"
fi
if "$work/ct-ast" build --emit-c --ns-root test/modules/alias_missing/src \
        test/modules/alias_missing/src/main.ct -o "$work/mod-bad" \
        >"$work/mamiss.out" 2>"$work/mamiss.err"; then
    bad "alias_missing" "expected a non-zero exit"
elif grep -q "does not export that name" "$work/mamiss.err"; then
    ok "alias_missing (by-name import of an unknown name)"
else
    bad "alias_missing" "no alias diagnostic: $(cat "$work/mamiss.err")"
fi
if "$work/ct-ast" build --emit-c --ns-root test/modules/ns_scoped_mismatch/src \
        test/modules/ns_scoped_mismatch/src/app/unit.ct -o "$work/mod-bad" \
        >"$work/mnsm.out" 2>"$work/mnsm.err"; then
    bad "ns_scoped_mismatch" "expected a non-zero exit"
elif grep -q "does not match the directory" "$work/mnsm.err"; then
    ok "ns_scoped_mismatch (file-scoped namespace vs --ns-root)"
else
    bad "ns_scoped_mismatch" "no namespace diagnostic: $(cat "$work/mnsm.err")"
fi
if "$work/ct-ast" build --emit-c test/modules/ns_block/src/main.ct -o "$work/mod-bad" \
        >"$work/mnsb.out" 2>"$work/mnsb.err"; then
    bad "ns_block" "expected a non-zero exit"
elif grep -q "a namespace is file-scoped" "$work/mnsb.err"; then
    ok "ns_block (the block form is rejected)"
else
    bad "ns_block" "no namespace diagnostic: $(cat "$work/mnsb.err")"
fi
if "$work/ct-ast" build --emit-c --ns-root test/modules/ns_fn_ambiguous/src \
        test/modules/ns_fn_ambiguous/src/main.ct -o "$work/mod-bad" \
        >"$work/mnfa.out" 2>"$work/mnfa.err"; then
    bad "ns_fn_ambiguous" "expected a non-zero exit"
elif grep -q "exported by more than one namespace" "$work/mnfa.err"; then
    ok "ns_fn_ambiguous (an unqualified call to a doubly exported name is refused)"
else
    bad "ns_fn_ambiguous" "no ambiguity diagnostic: $(cat "$work/mnfa.err")"
fi

if "$work/ct-ast" build --emit-c --ns-root test/modules/ns_qual_missing/src \
        test/modules/ns_qual_missing/src/main.ct -o "$work/mod-bad" \
        >"$work/mnqm.out" 2>"$work/mnqm.err"; then
    bad "ns_qual_missing" "expected a non-zero exit"
elif grep -q "no function of that name in that namespace" "$work/mnqm.err"; then
    ok "ns_qual_missing (a qualified call to a missing function is refused)"
else
    bad "ns_qual_missing" "no qualified-call diagnostic: $(cat "$work/mnqm.err")"
fi

if "$work/ct-ast" build --emit-c --ns-root test/modules/ns_bare_call/src \
        test/modules/ns_bare_call/src/main.ct -o "$work/mod-bad" \
        >"$work/mnbc.out" 2>"$work/mnbc.err"; then
    bad "ns_bare_call" "expected a non-zero exit"
elif grep -q "lives in another namespace and needs a qualified call" "$work/mnbc.err"; then
    ok "ns_bare_call (reaching into another namespace takes a qualified call)"
else
    bad "ns_bare_call" "no unqualified-call diagnostic: $(cat "$work/mnbc.err")"
fi

# 2a.4: a second impl of the same (struct, trait) would define the same externally
# linked vtable twice, so it is refused and the first definition is named.
if "$work/ct-ast" build --emit-c test/modules/dup_impl/main.ct -o "$work/mod-bad" \
        >"$work/mdup.out" 2>"$work/mdup.err"; then
    bad "dup_impl" "expected a non-zero exit"
elif grep -q "duplicate impl of trait 'Speak' for struct 'Dog'" "$work/mdup.err" \
     && grep -q "first at .*a\.h\.ct:" "$work/mdup.err"; then
    ok "dup_impl (one impl per struct and trait, the first one is named)"
else
    bad "dup_impl" "no duplicate diagnostic: $(cat "$work/mdup.err")"
fi

echo
echo "== static map units: negatives (batch 38) =="
# Every `.m.ct` fixture is a two-unit tree: lib/lib.m.ct carries the construct
# under test, main.ct imports it. A shared header keeps the fixtures one
# construct apart.
mapbad() {
    label="$1"; body="$2"; want="$3"
    mainbody='import lib::lib;\nint main(void) { return 0; }\n'
    if [ $# -ge 4 ]; then mainbody="$4"; fi
    rm -rf "$work/mb"
    mkdir -p "$work/mb/lib" "$work/mb/out"
    printf '%b' "#include <stdlib.h>\nnamespace lib;\n$body" >"$work/mb/lib/lib.m.ct"
    printf '%b' "$mainbody" >"$work/mb/main.ct"
    if "$work/ct-ast" build --emit-c "$work/mb/main.ct" -o "$work/mb/out" \
            >"$work/mb/out.txt" 2>"$work/mb/err.txt"; then
        bad "${mapbad_batch:-batch 38}: $label" "expected a non-zero exit"
    elif grep -qF "$want" "$work/mb/err.txt"; then
        ok "${mapbad_batch:-batch 38} ($label)"
    else
        bad "${mapbad_batch:-batch 38}: $label" "$(head -2 "$work/mb/err.txt")"
    fi
}

mapbad funcs \
    'pub trait T { int m(); }\nmap trait T for namespace lib { m() -> rand(); }\nint helper(void) { return 1; }\n' \
    'a .m.ct unit cannot define a function'
mapbad proto \
    'pub trait T { int m(); }\nmap trait T for namespace lib { m() -> rand(); }\nint helper(void);\n' \
    'a .m.ct unit cannot declare a function'
mapbad global \
    'pub trait T { int m(); }\nmap trait T for namespace lib { m() -> rand(); }\nint g;\n' \
    'a .m.ct unit cannot declare a global variable'
mapbad type_decl \
    'pub trait T { int m(); }\nmap trait T for namespace lib { m() -> rand(); }\nstruct S { int v; };\n' \
    'a .m.ct unit cannot declare a type'
mapbad impl_unit \
    'pub trait T { int m(); }\nmap trait T for namespace lib { m() -> rand(); }\nimpl T for S { int m() { return 1; } }\n' \
    'a .m.ct unit cannot contain an impl'
mapbad instance_host \
    'pub trait T { int m(); }\nmap trait T for instance g { m() -> rand(); }\n' \
    'a .m.ct unit cannot bind a trait to an instance'
mapbad prologue_line \
    '#pragma once\npub trait T { int m(); }\nmap trait T for namespace lib { m() -> rand(); }\n' \
    'a .m.ct unit allows only #include and #define in its prologue; put the C implementation in <base>.shim.h'
mapbad nonpub \
    'trait T { int m(); }\nmap trait T for namespace lib { m() -> rand(); }\n' \
    "a trait in a .m.ct unit must be 'pub'"
mapbad default_body \
    'pub trait T { int m() { return 1; } }\nmap trait T for namespace lib { m() -> rand(); }\n' \
    'a .m.ct trait cannot carry a default body'
mapbad ns_host_mismatch \
    'pub trait T { int m(); }\nmap trait T for namespace other { m() -> rand(); }\n' \
    'a static trait for a namespace host must be declared in that namespace'
mapbad for_type_missing \
    'pub trait T { int m(); }\nmap trait T for type { m() -> rand(); }\n' \
    "expected a type after 'for type'"
mapbad for_type_array \
    'pub trait T { int m(); }\nmap trait T for type char[] { m(s) -> 0; }\n' \
    "expected a type after 'for type'"
mapbad type_arity \
    'pub trait T { int m(int a); }\nmap trait T for type char * { m(s) -> 1; }\n' \
    "a type host binding has 1 parameters but method 'm' takes 1"
mapbad recipe_name \
    'pub trait T { int m(); }\nmap trait T for type char * { m(s) -> strcmp(s, k); }\n' \
    "map recipe names 'k' but it is not a binding parameter"
mapbad recipe_modifies \
    'pub trait T { int m(); }\nmap trait T for type char * { m(s) -> strcmp(s = s, s); }\n' \
    "map recipe modifies binding parameter 's'"
mapbad recipe_not_call \
    'pub trait T { int m(); }\nmap trait T for type char * { m(s) -> atoi(s) + 1; }\n' \
    'a map recipe must be a single call'
mapbad no_type_hit \
    'pub trait T { int m(); }\nmap trait T for type char * { m(s) -> strlen(s); }\n' \
    "no method 'm' for type 'struct P'" \
    'import lib::lib;\nstruct P { int v; };\n\nint main(void)\n{\n    struct P p = { 1 };\n    int x = p.m();\n    (void)x;\n    return 0;\n}\n'
mapbad recipe_twice \
    'pub trait T { int m(); }\nmap trait T for type char * { m(s) -> strcmp(s, s); }\n' \
    "map recipe uses 's' more than once; bind the argument to a local first" \
    'import lib::lib;\nchar *mk(void) { return "x"; }\n\nint main(void)\n{\n    int x = mk().m();\n    (void)x;\n    return 0;\n}\n'
mapbad ambiguous_type_host \
    'pub trait T { int m(); }\npub trait U { int m(); }\nmap trait T for type char * { m(s) -> atoi(s); }\nmap trait U for type char * { m(s) -> strlen(s); }\n' \
    "ambiguous type-host map for method 'm' on type 'char *'" \
    'import lib::lib;\n\nint main(void)\n{\n    char *a = "1";\n    int x = a.m();\n    (void)x;\n    return 0;\n}\n'
# `sizeof s` is the declared type's size, so a parenthesised form would silently
# mean `sizeof((actual))`; the recipe must spell it without parentheses (§4.10).
mapbad sizeof_paren \
    'pub trait T { int m(); }\nmap trait T for type char * { m(s) -> malloc(sizeof(s)); }\n' \
    "map recipe takes 'sizeof s', not 'sizeof(s)'" \
    'import lib::lib;\n\nint main(void) { return 0; }\n'

# Batch 41: the forwarded tail is one marker, it must be last, and it has to
# agree with the signature on both sides -- a binding that drops it would throw
# the actuals away silently (the very bug the lower-bound check closes).
mapbad_batch='batch 41'
mapbad tail_not_last_param \
    'pub trait T { int m(char *f, ...); }\nmap trait T for namespace lib { m(..., f) -> printf(f); }\n' \
    "'...' must be the last binding parameter"
mapbad tail_not_last_recipe \
    'pub trait T { int m(char *f, ...); }\nmap trait T for namespace lib { m(f, ...) -> printf(..., f); }\n' \
    "'...' must be the last recipe argument"
mapbad tail_unbound \
    'pub trait T { int m(char *f); }\nmap trait T for namespace lib { m(f) -> printf(f, ...); }\n' \
    "a map recipe uses '...' but the binding has no variadic tail"
mapbad tail_missing \
    'pub trait T { int m(char *f, ...); }\nmap trait T for namespace lib { m(f) -> printf(f); }\n' \
    "a variadic trait method must forward '...' in its binding"
mapbad tail_undeclared \
    'pub trait T { int m(char *f); }\nmap trait T for namespace lib { m(f, ...) -> printf(f, ...); }\n' \
    "this binding forwards '...' but the trait method is not variadic"
mapbad tail_trait_impl \
    'pub trait T { int m(); }\nmap trait T for namespace lib { m() -> rand(); }\n' \
    "'m' is variadic in the trait but not in the impl (or the reverse)" \
    'import lib::lib;\ntrait P { int m(int a, ...); }\nstruct Q { int v; } use P;\nimpl P for Q { int m(int a) { return a + self->v; } }\nint main(void) { return 0; }\n'
# Two traits bound to one namespace host may both answer `get`; a bare
# `lib::get(...)` has no way to choose, so the message names both.
mapbad bare_ambiguous \
    'pub trait T { int get(char *n); }\npub trait U { int get(char *n); }\nmap trait T for namespace lib { get(n) -> atoi(n); }\nmap trait U for namespace lib { get(n) -> atoi(n); }\n' \
    "'get' is ambiguous on 'lib': bound by lib_T and lib_U" \
    'import lib::lib;\n\nint main(void) { return lib::get("1"); }\n'
mapbad_batch='batch 38'

mapbad_batch='batch 42'
# Type aliases in a `.m.ct` unit: `pub` is mandatory, and the declaration
# shares the type-name space with traits and with itself.
mapbad alias_nonpub \
    'type X = int;\npub trait T { int m(); }\nmap trait T for namespace lib { m() -> rand(); }\n' \
    "a type alias in a .m.ct unit must be 'pub'"
mapbad alias_duplicate \
    'pub type X = int;\npub type X = int;\npub trait T { int m(); }\nmap trait T for namespace lib { m() -> rand(); }\n' \
    "duplicate type alias 'X'"
mapbad alias_conflicts_trait \
    'pub trait T { int m(); }\npub type T = int;\nmap trait T for namespace lib { m() -> rand(); }\n' \
    "type alias 'T' conflicts with an existing type"
# The alias and the underlying spelling fold into one host key, so the two maps
# coexist at declaration time and only the call site reports the ambiguity.
mapbad alias_ambiguous \
    'pub type S = char *;\npub trait T { int m(); }\nmap trait T for type S { m(s) -> atoi(s); }\nmap trait T for type char * { m(s) -> strlen(s); }\n' \
    "ambiguous type-host map for method 'm' on type 'char *'" \
    'import lib::lib;\n\nint main(void)\n{\n    S a = "1";\n    int x = a.m();\n    (void)x;\n    return 0;\n}\n'
mapbad_batch='batch 38'

# A type host needs the `.m.ct` whitelist: a normal unit maps instances only.
rm -rf "$work/mbto"
mkdir -p "$work/mbto/lib" "$work/mbto/out"
printf '%b' '#include <stdlib.h>\nnamespace lib;\npub trait T { int m(); }\nmap trait T for type char * { m(s) -> atoi(s); }\n' \
    >"$work/mbto/lib/lib.h.ct"
printf 'import lib::lib;\n\nint main(void) { return 0; }\n' >"$work/mbto/main.ct"
if "$work/ct-ast" build --emit-c "$work/mbto/main.ct" -o "$work/mbto/out" \
        >"$work/mbto/out.txt" 2>"$work/mbto/err.txt"; then
    bad "batch 38: type_host_outside" "expected a non-zero exit"
elif grep -qF 'a type host is only allowed in a .m.ct unit' "$work/mbto/err.txt"; then
    ok "batch 38 (type_host_outside)"
else
    bad "batch 38: type_host_outside" "$(head -2 "$work/mbto/err.txt")"
fi

# An alias is only visible through the import closure. The declaring unit is in
# the build (so the compiler knows the name), but `main` neither imports it nor
# reaches it through another unit: the diagnostic must say so instead of
# silently treating `Text` as an opaque C type.
rm -rf "$work/mtani"
mkdir -p "$work/mtani/lib" "$work/mtani/out"
printf 'namespace lib;\n\npub type Text = char *;\n' >"$work/mtani/lib/lib.h.ct"
printf 'Text g;\n\nint main(void) { return 0; }\n' >"$work/mtani/main.ct"
if "$work/ct-ast" build --emit-c "$work/mtani/lib/lib.h.ct" "$work/mtani/main.ct" \
        -o "$work/mtani/out" >"$work/mtani/out.txt" 2>"$work/mtani/err.txt"; then
    bad "batch 42: alias_not_imported" "expected a non-zero exit"
elif grep -qF "type alias 'Text' is declared in" "$work/mtani/err.txt" \
        && grep -qF "but this unit does not import it" "$work/mtani/err.txt"; then
    ok "batch 42 (alias_not_imported)"
else
    bad "batch 42: alias_not_imported" "$(head -2 "$work/mtani/err.txt")"
fi

# A static trait is bound by its `map`, never implemented / adopted / boxed.
static_trait='pub trait T { int m(); }\nmap trait T for namespace lib { m() -> rand(); }\n'
mapbad impl_static "$static_trait" 'a static trait cannot be implemented' \
    'import lib::lib;\nstruct S { int v; }\nimpl T for S { int m() { return 1; } }\nint main(void) { return 0; }\n'
mapbad adopt_static "$static_trait" 'a static trait cannot be adopted' \
    'import lib::lib;\nstruct S { int v; } use T;\nint main(void) { return 0; }\n'
mapbad static_as_type "$static_trait" 'a static trait has no interface value' \
    'import lib::lib;\nint use(T t) { return 0; }\nint main(void) { return 0; }\n'
mapbad box_static "$static_trait" "call 'lib::T.<method>()'" \
    'import lib::lib;\nint main(void) { void *v = T::lib; (void)v; return 0; }\n'

# `ct compile` has no import closure, so a `.m.ct` input is refused outright.
if "$work/ct-ast" compile test/modules/map_unit/libc/libc.m.ct -o "$work/mc.c" \
        >"$work/mc.out" 2>"$work/mc.err"; then
    bad "batch 38: compile_map" "expected a non-zero exit"
elif grep -qF 'a .m.ct unit produces no output; import it from a .ct unit' "$work/mc.err"; then
    ok "batch 38 (compile_map)"
else
    bad "batch 38: compile_map" "$(head -2 "$work/mc.err")"
fi

# SH-71 A-1: a `.m.ct` unit may import a `.h.ct` unit. The header's `pub`
# declarations join the mapping unit's bare-name table (its type host can name
# them), and the header still emits its own `.c`/`.h`.
rm -rf "$work/mbimp"
mkdir -p "$work/mbimp/lib/x" "$work/mbimp/out"
printf 'pub int h(void);\nint h(void) { return 1; }\n' >"$work/mbimp/lib/x/plain.h.ct"
printf '%b' 'import x::plain;\n#include <stdlib.h>\nnamespace lib;\npub trait T { int m(); }\nmap trait T for namespace lib { m() -> rand(); }\n' \
    >"$work/mbimp/lib/lib.m.ct"
printf 'import lib::lib;\n\nint main(void) { return 0; }\n' >"$work/mbimp/main.ct"
if "$work/ct-ast" build --emit-c "$work/mbimp/main.ct" -o "$work/mbimp/out" \
        >"$work/mbimp/out.txt" 2>"$work/mbimp/err.txt" \
   && [ -f "$work/mbimp/out/plain.c" ] && [ -f "$work/mbimp/out/plain.h" ]; then
    ok "batch 38 (map_imports_hdr)"
else
    bad "batch 38: map_imports_hdr" "$(cat "$work/mbimp/err.txt" 2>/dev/null | head -2)"
fi

# A circular import must be a diagnostic, not a crash. A unit still on the
# depth-first stack has `prog == -1`; the dependency walk used to read the arena
# at that index and segfault (exit 139, empty stderr). The loader now names the
# two units that close the cycle. A diamond (two parents, one shared child) is
# not a cycle and must still build.
rm -rf "$work/cyc2"
mkdir -p "$work/cyc2/out"
printf 'import a;\n#include <stdio.h>\nint main(void) { return 0; }\n' >"$work/cyc2/main.ct"
printf 'import b;\nint a_v(void) { return 1; }\n' >"$work/cyc2/a.h.ct"
printf 'import a;\nint b_v(void) { return 1; }\n' >"$work/cyc2/b.h.ct"
"$work/ct-ast" build --emit-c -I "$work/cyc2" "$work/cyc2/main.ct" -o "$work/cyc2/out" \
    >"$work/cyc2.out" 2>"$work/cyc2.err"
circ_rc=$?
if [ "$circ_rc" -eq 0 ]; then
    bad "circular_import_2" "expected a non-zero exit"
elif [ "$circ_rc" -eq 139 ]; then
    bad "circular_import_2" "crashed with 139 instead of a diagnostic"
elif grep -Eq "circular import: '[^']+' imports '[^']+'" "$work/cyc2.err"; then
    ok "circular_import_2 (A<->B names the closing pair, exit $circ_rc)"
else
    bad "circular_import_2" "$(head -3 "$work/cyc2.err")"
fi

rm -rf "$work/cyc3"
mkdir -p "$work/cyc3/out"
printf 'import a;\n#include <stdio.h>\nint main(void) { return 0; }\n' >"$work/cyc3/main.ct"
printf 'import b;\nint a_v(void) { return 1; }\n' >"$work/cyc3/a.h.ct"
printf 'import c;\nint b_v(void) { return 1; }\n' >"$work/cyc3/b.h.ct"
printf 'import a;\nint c_v(void) { return 1; }\n' >"$work/cyc3/c.h.ct"
"$work/ct-ast" build --emit-c -I "$work/cyc3" "$work/cyc3/main.ct" -o "$work/cyc3/out" \
    >"$work/cyc3.out" 2>"$work/cyc3.err"
circ_rc=$?
if [ "$circ_rc" -eq 0 ]; then
    bad "circular_import_3" "expected a non-zero exit"
elif [ "$circ_rc" -eq 139 ]; then
    bad "circular_import_3" "crashed with 139 instead of a diagnostic"
elif grep -Eq "circular import: '[^']+' imports '[^']+'" "$work/cyc3.err"; then
    ok "circular_import_3 (A->B->C->A, exit $circ_rc)"
else
    bad "circular_import_3" "$(head -3 "$work/cyc3.err")"
fi

# SH-71 A-1 makes `m.ct -> h.ct` legal, so a cycle can now close through the
# new edge: a mapping unit imports a header unit that imports the mapping unit
# back. It must still be the named diagnostic, not a crash.
rm -rf "$work/cyc4"
mkdir -p "$work/cyc4/out" "$work/cyc4/x"
printf 'import x::host;\n#include <stdio.h>\nint main(void) { return 0; }\n' >"$work/cyc4/main.ct"
printf 'import x::user;\npub trait T { int m(); }\n' >"$work/cyc4/x/host.m.ct"
printf 'import x::host;\npub struct S { int n; }\n' >"$work/cyc4/x/user.h.ct"
"$work/ct-ast" build --emit-c -I "$work/cyc4" "$work/cyc4/main.ct" -o "$work/cyc4/out" \
    >"$work/cyc4.out" 2>"$work/cyc4.err"
circ_rc=$?
if [ "$circ_rc" -eq 0 ]; then
    bad "circular_import_m_h" "expected a non-zero exit"
elif [ "$circ_rc" -eq 139 ]; then
    bad "circular_import_m_h" "crashed with 139 instead of a diagnostic"
elif grep -Eq "circular import: '[^']+' imports '[^']+'" "$work/cyc4.err"; then
    ok "circular_import_m_h (.m.ct <-> .h.ct through the new edge, exit $circ_rc)"
else
    bad "circular_import_m_h" "$(head -3 "$work/cyc4.err")"
fi

rm -rf "$work/cycs"
mkdir -p "$work/cycs/out"
printf 'import a;\n#include <stdio.h>\nint main(void) { return 0; }\n' >"$work/cycs/main.ct"
printf 'import a;\nint a_v(void) { return 1; }\n' >"$work/cycs/a.h.ct"
"$work/ct-ast" build --emit-c -I "$work/cycs" "$work/cycs/main.ct" -o "$work/cycs/out" \
    >"$work/cycs.out" 2>"$work/cycs.err"
circ_rc=$?
if [ "$circ_rc" -eq 0 ]; then
    bad "circular_import_self" "expected a non-zero exit"
elif [ "$circ_rc" -eq 139 ]; then
    bad "circular_import_self" "crashed with 139 instead of a diagnostic"
elif grep -Eq "circular import: '[^']+' imports '[^']+'" "$work/cycs.err"; then
    ok "circular_import_self (a unit importing itself, exit $circ_rc)"
else
    bad "circular_import_self" "$(head -3 "$work/cycs.err")"
fi

rm -rf "$work/dia"
mkdir -p "$work/dia/out"
printf 'import left;\nimport right;\n#include <stdio.h>\nint main(void) { printf("%%d\\n", left_v() + right_v() + base_v()); return 0; }\n' >"$work/dia/main.ct"
printf 'import base;\npub int left_v(void);\nint left_v(void) { return base_v(); }\n' >"$work/dia/left.h.ct"
printf 'import base;\npub int right_v(void);\nint right_v(void) { return base_v() + 1; }\n' >"$work/dia/right.h.ct"
printf 'pub int base_v(void);\nint base_v(void) { return 10; }\n' >"$work/dia/base.h.ct"
if "$work/ct-ast" build -I "$work/dia" "$work/dia/main.ct" -o "$work/dia.bin" \
        >"$work/dia.out" 2>"$work/dia.err" \
   && [ "$("$work/dia.bin")" = "31" ]; then
    ok "diamond_import (two parents, one shared child, no false cycle)"
else
    bad "diamond_import" "$(cat "$work/dia.err" 2>/dev/null | head -3)"
fi

# Both importable suffixes in one root is an ambiguity, and the message names
# the two candidates.
rm -rf "$work/mbamb"
mkdir -p "$work/mbamb/foo" "$work/mbamb/out"
printf 'pub int helper(void);\n' >"$work/mbamb/foo/foo.h.ct"
printf '%b' '#include <stdlib.h>\nnamespace foo;\npub trait T { int m(); }\nmap trait T for namespace foo { m() -> rand(); }\n' \
    >"$work/mbamb/foo/foo.m.ct"
printf 'import foo::foo;\n\nint main(void) { return 0; }\n' >"$work/mbamb/main.ct"
if "$work/ct-ast" build --emit-c "$work/mbamb/main.ct" -o "$work/mbamb/out" \
        >"$work/mbamb/out.txt" 2>"$work/mbamb/err.txt"; then
    bad "batch 38: import_ambiguous" "expected a non-zero exit"
elif grep -qF "import 'foo/foo' is ambiguous: both" "$work/mbamb/err.txt"; then
    ok "batch 38 (import_ambiguous)"
else
    bad "batch 38: import_ambiguous" "$(head -2 "$work/mbamb/err.txt")"
fi

echo
echo "== p32 types (L32) =="

# Phase 32 S8 (L32-7): `--types` is an opt-in gate on `ct check` only. A
# non-check invocation names the rule instead of failing as an unknown option,
# and `check --types` stays silent on a legal program.
p32_cli_x="$work/p32_cli_x.ct"
printf 'int main(void) { return 0; }\n' >"$p32_cli_x"
p32_cli_reject() {
    if "$work/ct-ast" "$@" >"$work/p32cli.out" 2>"$work/p32cli.err"; then
        bad "p32 CLI ($*)" "expected a non-zero exit"
    elif [ "$(grep -cF "ctc: --types is only valid with 'ct check'" "$work/p32cli.err")" -ne 1 ]; then
        bad "p32 CLI ($*)" "$(head -2 "$work/p32cli.err")"
    elif grep -q ': error:' "$work/p32cli.err"; then
        bad "p32 CLI ($*)" "a source diagnostic leaked: $(head -2 "$work/p32cli.err")"
    else
        ok "p32 CLI ($*: refused by name)"
    fi
}
p32_cli_reject build --types "$p32_cli_x"
p32_cli_reject --types "$p32_cli_x"
if ! "$work/ct-ast" check --types "$p32_cli_x" \
        >"$work/p32cli.out" 2>"$work/p32cli.err"; then
    bad "p32 CLI (check --types)" "expected a zero exit: $(head -2 "$work/p32cli.err")"
elif [ -s "$work/p32cli.err" ]; then
    bad "p32 CLI (check --types)" "a legal program drew a diagnostic: $(head -2 "$work/p32cli.err")"
else
    ok "p32 CLI (check --types accepts a legal program)"
fi

# Phase 32 S10 (L32-1..L32-6): one fixture per shape, each judged on its own.
# A file's exit code alone would hide a second or a missing L32 line, so the
# first line's position and the exact wording are both pinned here.
p32_error() {
    p32_f="$1"
    p32_pos="$2"
    p32_want="$3"
    p32_out=$("$work/ct-ast" check --types "$p32_f" 2>&1)
    p32_rc=$?
    if [ "$p32_rc" -ne 1 ]; then
        bad "p32 $p32_f" "expected rc=1, got $p32_rc: $(printf '%s\n' "$p32_out" | head -1)"
    elif [ "$(printf '%s\n' "$p32_out" | grep -cF "$p32_want")" -ne 1 ]; then
        bad "p32 $p32_f" "expected exactly one '$p32_want': $p32_out"
    elif [ "$(printf '%s\n' "$p32_out" | grep -cE 'initializer:|assignment:|return:|argument [0-9]+:')" -ne 1 ]; then
        bad "p32 $p32_f" "expected exactly one L32 line: $p32_out"
    elif ! printf '%s\n' "$p32_out" | head -1 | grep -qF "$p32_f:$p32_pos: error: "; then
        bad "p32 $p32_f" "expected first line '$p32_f:$p32_pos: error: ...', got: $p32_out"
    else
        ok "p32 $p32_f ($p32_pos, one L32 line)"
    fi
}
p32_error test/ast/check_errors/check_init_ptr.ct 3:13 "initializer: expected 'int', got 'char *'"
p32_error test/ast/check_errors/check_assign_ptr.ct 4:9 "assignment: expected 'int', got 'char *'"
p32_error test/ast/check_errors/check_struct_assign.ct 7:9 "assignment: expected 'struct A', got 'struct B'"
p32_error test/ast/check_errors/check_return_ptr.ct 3:12 "return: expected 'int', got 'char *'"
p32_error test/ast/check_errors/check_return_struct.ct 6:12 "return: expected 'struct A', got 'struct B'"
p32_error test/ast/check_errors/check_return_missing.ct 3:5 "return: missing a value (function returns 'int')"
p32_error test/ast/check_errors/check_return_in_void.ct 3:12 "return: a value is not allowed in a void function"
p32_error test/ast/check_errors/check_container_push.ct 4:12 "argument 1: expected 'int', got 'char *'"
p32_error test/ast/check_errors/check_container_set.ct 4:14 "argument 2: expected 'int', got 'char *'"
p32_error test/ast/check_errors/check_container_put.ct 4:16 "argument 2: expected 'int', got 'char *'"
p32_error test/ast/check_errors/check_container_struct.ct 6:12 "argument 1: expected 'int', got 'struct A'"
p32_error test/ast/check_errors/check_generic_arg.ct 10:18 "argument 1: expected 'int', got 'struct A'"

# E32-10: the existing boxing diagnostic stays exactly one line, at the same
# position, with or without `--types`; the new gate must not add a second one.
p32_iface="test/ast/errors/check_iface_use.ct"
p32_iface_plain=$("$work/ct-ast" check "$p32_iface" 2>&1)
p32_iface_plain_rc=$?
p32_iface_typed=$("$work/ct-ast" check --types "$p32_iface" 2>&1)
p32_iface_typed_rc=$?
if [ "$p32_iface_plain_rc" -ne 1 ] || [ "$p32_iface_typed_rc" -ne 1 ]; then
    bad "p32 iface" "expected rc=1 in both modes ($p32_iface_plain_rc/$p32_iface_typed_rc)"
elif [ "$(printf '%s\n' "$p32_iface_plain" | grep -cF 'the struct does not use this trait')" -ne 1 ] \
    || [ "$(printf '%s\n' "$p32_iface_typed" | grep -cF 'the struct does not use this trait')" -ne 1 ]; then
    bad "p32 iface" "expected exactly one existing diagnostic in both modes"
elif ! printf '%s\n' "$p32_iface_typed" | head -1 | grep -qF "$p32_iface:7:16: error: the struct does not use this trait"; then
    bad "p32 iface" "expected the baseline position, got: $(printf '%s\n' "$p32_iface_typed" | head -1)"
elif [ "$(printf '%s\n' "$p32_iface_plain" | head -1)" != "$(printf '%s\n' "$p32_iface_typed" | head -1)" ]; then
    bad "p32 iface" "--types changed the positioned line"
else
    ok "p32 iface (existing diagnostic unchanged under --types)"
fi

# E32-12/E32-13: the legal corpus. `prog.ct` is judged twice (with and without
# `--types`); the `check_only/` forms only with the gate, since cc rejects or
# warns on them. Every one must stay silent.
p32_legal() {
    p32_f="$1"
    p32_out=$("$work/ct-ast" check "$p32_f" 2>&1)
    p32_rc=$?
    if [ "$p32_rc" -ne 0 ] || [ -n "$p32_out" ]; then
        bad "p32 legal $p32_f (check)" "expected rc=0 and no output: $p32_out"
        return
    fi
    p32_out=$("$work/ct-ast" check --types "$p32_f" 2>&1)
    p32_rc=$?
    if [ "$p32_rc" -ne 0 ] || [ -n "$p32_out" ]; then
        bad "p32 legal $p32_f (--types)" "expected rc=0 and no output: $p32_out"
        return
    fi
    ok "p32 legal $p32_f (silent with and without --types)"
}
p32_legal test/ast/209_valid_assignments/prog.ct
p32_legal test/ast/210_valid_skip_forms/prog.ct
for p32_f in test/ast/209_valid_assignments/check_only/*.ct \
             test/ast/210_valid_skip_forms/check_only/*.ct; do
    [ -f "$p32_f" ] || continue
    p32_out=$("$work/ct-ast" check --types "$p32_f" 2>&1)
    p32_rc=$?
    if [ "$p32_rc" -ne 0 ] || [ -n "$p32_out" ]; then
        bad "p32 skip $p32_f" "expected rc=0 and no output: $p32_out"
    else
        ok "p32 skip $p32_f"
    fi
done

# E32-18: the coverage matrix. The expectation below is the source of truth;
# `check_coverage.tsv` must equal it byte for byte, and each row is then
# executed. Closure actuals have no row: phase 21 refuses a closure
# expression at assign/return/container before L32 can run (deviation, §14).
cat >"$work/p32_coverage.expected.tsv" <<'P32COV'
position	formal_class	actual_class	result	fixture	expected
assign	arithmetic	pointer	L32-1	check_errors/check_init_ptr.ct	initializer: expected 'int', got 'char *'
assign	struct A	struct B	L32-2	check_errors/check_struct_assign.ct	assignment: expected 'struct A', got 'struct B'
return	arithmetic	pointer	L32-3	check_errors/check_return_ptr.ct	return: expected 'int', got 'char *'
return	struct A	struct B	L32-3	check_errors/check_return_struct.ct	return: expected 'struct A', got 'struct B'
return	void	arithmetic	L32-5	check_errors/check_return_in_void.ct	return: a value is not allowed in a void function
container	arithmetic	pointer	L32-6	check_errors/check_container_push.ct	argument 1: expected 'int', got 'char *'
container	arithmetic	struct A	L32-6	check_errors/check_container_struct.ct	argument 1: expected 'int', got 'struct A'
assign	interface	struct	ok	211_coverage_aux/prog.ct	-
assign	arithmetic	arithmetic	ok	211_coverage_aux/prog.ct	-
return	interface	struct	ok	211_coverage_aux/prog.ct	-
return	arithmetic	arithmetic	ok	211_coverage_aux/prog.ct	-
container	interface	struct	ok	211_coverage_aux/prog.ct	-
container	arithmetic	arithmetic	ok	211_coverage_aux/prog.ct	-
assign	arithmetic	void	skip	211_coverage_aux/check_only/void_actual.ct	-
container	arithmetic	void	skip	211_coverage_aux/check_only/void_actual.ct	-
assign	pointer	array	skip	211_coverage_aux/check_only/array_actual.ct	-
return	pointer	array	skip	211_coverage_aux/check_only/array_actual.ct	-
container	pointer	array	skip	211_coverage_aux/check_only/array_actual.ct	-
assign	arithmetic	fnptr	skip	211_coverage_aux/check_only/fnptr_actual.ct	-
return	arithmetic	fnptr	skip	211_coverage_aux/check_only/fnptr_actual.ct	-
container	arithmetic	fnptr	skip	211_coverage_aux/check_only/fnptr_actual.ct	-
P32COV
if ! cmp -s "$work/p32_coverage.expected.tsv" test/ast/check_coverage.tsv; then
    bad "p32 coverage (matrix)" "check_coverage.tsv differs from the hardcoded expectation"
else
    ok "p32 coverage (matrix matches its expected source)"
fi
p32_legal test/ast/211_coverage_aux/prog.ct
p32_cov_l=0
p32_cov_ok=0
p32_cov_skip=0
p32_cov_names=""
p32_tab="$(printf '\t')"
while IFS="$p32_tab" read -r p32_pos p32_fc p32_ac p32_res p32_fx p32_exp; do
    [ "$p32_pos" = "position" ] && continue
    [ -n "$p32_pos" ] || continue
    case "$p32_res" in
    L32-*)
        p32_cov_l=$((p32_cov_l + 1))
        case "$p32_fx" in
        check_errors/check_init_ptr.ct) p32_at=3:13 ;;
        check_errors/check_struct_assign.ct) p32_at=7:9 ;;
        check_errors/check_return_ptr.ct) p32_at=3:12 ;;
        check_errors/check_return_struct.ct) p32_at=6:12 ;;
        check_errors/check_return_in_void.ct) p32_at=3:12 ;;
        check_errors/check_container_push.ct) p32_at=4:12 ;;
        check_errors/check_container_struct.ct) p32_at=6:12 ;;
        *) p32_at="" ;;
        esac
        p32_out=$("$work/ct-ast" check --types "test/ast/$p32_fx" 2>&1)
        p32_rc=$?
        if [ "$p32_rc" -ne 1 ] || [ "$(printf '%s\n' "$p32_out" | grep -cF "$p32_exp")" -ne 1 ]; then
            bad "p32 coverage ($p32_pos/$p32_fc<-$p32_ac)" "expected one '$p32_exp': $p32_out"
        elif [ -n "$p32_at" ] && ! printf '%s\n' "$p32_out" | head -1 | grep -qF "test/ast/$p32_fx:$p32_at: error: "; then
            bad "p32 coverage ($p32_pos/$p32_fc<-$p32_ac)" "wrong position: $(printf '%s\n' "$p32_out" | head -1)"
        else
            ok "p32 coverage ($p32_pos $p32_fc <- $p32_ac, $p32_res)"
        fi
        ;;
    ok)
        p32_cov_ok=$((p32_cov_ok + 1))
        p32_cov_names="$p32_cov_names $p32_pos/$p32_fc<-$p32_ac"
        ;;
    skip)
        p32_cov_skip=$((p32_cov_skip + 1))
        p32_out=$("$work/ct-ast" check --types "test/ast/$p32_fx" 2>&1)
        p32_rc=$?
        if [ "$p32_rc" -ne 0 ] || [ -n "$p32_out" ]; then
            bad "p32 coverage (skip $p32_pos/$p32_fc<-$p32_ac)" "$p32_out"
        else
            ok "p32 coverage (skip $p32_pos $p32_fc <- $p32_ac)"
        fi
        ;;
    esac
done <"$work/p32_coverage.expected.tsv"
p32_want_names=" assign/interface<-struct assign/arithmetic<-arithmetic return/interface<-struct return/arithmetic<-arithmetic container/interface<-struct container/arithmetic<-arithmetic"
if [ "$p32_cov_l" -ne 7 ] || [ "$p32_cov_ok" -ne 6 ] || [ "$p32_cov_skip" -ne 8 ] \
    || [ "$p32_cov_names" != "$p32_want_names" ]; then
    bad "p32 coverage (counts)" "got L=$p32_cov_l ok=$p32_cov_ok skip=$p32_cov_skip names=[$p32_cov_names]"
else
    ok "coverage: 21 rows, 7 L32-n, 6 ok, 8 skip, 0 n/a"
fi

# E32-15: the legal corpus is an explicit list. Each row records what the
# baseline `ct check` produced; `--types` must reproduce it exactly, so a new
# diagnostic on any listed file fails here. PH-69-R1 made import-bearing units
# checkable through the build graph, so their rows now record the real result
# instead of the old "requires multi-file mode" rejection.
p32_manifest_bad=0
p32_manifest_n=0
while IFS="$p32_tab" read -r p32_mp p32_mr p32_me; do
    [ "$p32_mp" = "path" ] && continue
    [ -n "$p32_mp" ] || continue
    p32_manifest_n=$((p32_manifest_n + 1))
    p32_out=$("$work/ct-ast" check --types "$p32_mp" 2>&1)
    p32_rc=$?
    p32_enc=${p32_out//$'\n'/\\n}
    if [ "$p32_rc" != "$p32_mr" ] || [ "$p32_enc" != "$p32_me" ]; then
        p32_manifest_bad=$((p32_manifest_bad + 1))
        bad "p32 legal manifest ($p32_mp)" "rc=$p32_rc expected $p32_mr; output [$p32_enc]"
    fi
done < test/probes/p32_legal_manifest.tsv
if [ "$p32_manifest_bad" -eq 0 ]; then
    ok "p32 legal manifest ($p32_manifest_n rows: --types reproduces the baseline)"
fi

echo
echo "== S7 REQ-MEM-2: intra-unit write summary =="
# The matrix lives in docs/planning/s7-evidence-baseline.md §5; the generic
# loops below cover P2-P6 (positive fixtures 315-319) and N1-N5
# (`test/ast/errors/mem2_*`). This probe adds D1, D2, the P1 note and the
# `--check-level` escape, which one compile cannot express.
if bash test/ast/s7_mem2_probe.sh "$work/ct-ast" >"$work/s7mem2.out" 2>"$work/s7mem2.err"; then
    ok "s7 mem2 probe ($(tail -1 "$work/s7mem2.out"))"
else
    bad "s7 mem2 probe" "$(cat "$work/s7mem2.out" "$work/s7mem2.err" | head -8)"
fi

echo
echo "== negative cases (test/ast/errors/*.ct) =="
# Every source diagnostic now carries the full position (`file:line:col: error:`);
# driver-level failures (an unreadable input, a limit) keep the `ctc:` prefix and
# are asserted where they are produced.
for f in test/ast/errors/*.ct; do
    [ -f "$f" ] || continue
    b="$(basename "$f" .ct)"
    # Phase 37: signature fixtures must exit 0 in compile mode (warning);
    # their build/check severity is asserted by the dedicated probe below.
    case "$b" in p37_sig_*) continue;; esac
    if "$work/ct-ast" "$f" -o "$work/bad-$b.c" \
            >"$work/bad-$b.out" 2>"$work/bad-$b.err"; then
        bad "$b" "expected a non-zero exit"
    elif grep -Eq '^[^:]+:[0-9]+:[0-9]+: error: ' "$work/bad-$b.err"; then
        ok "$b (rejected with a positioned diagnostic)"
    else
        bad "$b" "no positioned diagnostic on stderr: $(cat "$work/bad-$b.err")"
    fi
done

# TEST-28 FR-09: the positioned regex above proves *a* diagnostic; it does not
# pin which one. The probe re-runs the same corpus with `--diag-codes` and
# compares the appended code (and, for key diagnostics, the wording) against
# test/ast/errors/diag-codes.tsv, so a diagnostic-code drift is red instead of
# an invisible message change.
if sh test/ast/test28_diag_codes.sh "$work/ct-ast" >"$work/t28codes.out" 2>&1; then
    ok "TEST-28 diag codes ($(tail -1 "$work/t28codes.out"))"
else
    bad "TEST-28 diag codes" "$(head -8 "$work/t28codes.out")"
fi

# SH-124: a cast target is classified after the type reader -- scalar, pointer,
# enum and function-pointer typedefs stay legal; struct/union/array/function and
# unknown targets are refused at the cast's `(` in compile, check and
# `check --types` alike, and a failed compile writes no `.c`.
if sh test/ast/p124_cast.sh "$work/ct-ast" >"$work/p124.out" 2>"$work/p124.err"; then
    ok "SH-124 cast targets (three entries agree, no artifact)"
else
    bad "SH-124 cast targets" "$(cat "$work/p124.out" "$work/p124.err" | head -12)"
fi

# Phase 37: signature mismatch is a hard error for build/check and a warning
# for compile; the missing-method path stays a hard error (E37-1 / E37-2).
if bash test/ast/p37_probe.sh "$work/ct-ast" >"$work/p37.out" 2>"$work/p37.err"; then
    ok "p37 signature severity"
else
    bad "p37 signature severity" "$(cat "$work/p37.out" "$work/p37.err")"
fi

# Phase 37 example: --runtime-checks on a valid program keeps the output.
if "$work/ct-ast" build --runtime-checks --outdir "$work/p37ex" \
        examples/41_runtime_checks/prog.ct -o "$work/p37ex.bin" \
        >"$work/p37ex.out" 2>"$work/p37ex.err" \
   && "$work/p37ex.bin" >"$work/p37ex.stdout" 2>"$work/p37ex.run.err" \
   && cmp -s "$work/p37ex.stdout" examples/41_runtime_checks/prog.expected.out; then
    ok "p37 example (--runtime-checks keeps the valid path)"
else
    bad "p37 example" "$(cat "$work/p37ex.err" "$work/p37ex.run.err" 2>/dev/null)"
fi

# Phase 38: defer diagnostics and the first positive defer program.
if bash test/ast/p38_probe.sh "$work/ct-ast" >"$work/p38.out" 2>"$work/p38.err"; then
    ok "p38 defer probe"
else
    bad "p38 defer probe" "$(cat "$work/p38.out" "$work/p38.err")"
fi

# Phase 39 R1: --lib is build-only; empty root reports L39-2.
if bash test/modules/p39_lib/r1_probe.sh "$work/ct-ast" >"$work/p39r1.out" 2>"$work/p39r1.err"; then
    ok "p39 r1"
else
    bad "p39 r1" "$(cat "$work/p39r1.out" "$work/p39r1.err")"
fi

# Phase 39 R2: root export classification.
if bash test/modules/p39_lib/r2_probe.sh "$work/ct-ast" >"$work/p39r2.out" 2>"$work/p39r2.err"; then
    ok "p39 r2"
else
    bad "p39 r2" "$(cat "$work/p39r2.out" "$work/p39r2.err")"
fi

# Phase 39 R3: ABI header contract.
if bash test/modules/p39_lib/r3_probe.sh "$work/ct-ast" >"$work/p39r3.out" 2>"$work/p39r3.err"; then
    ok "p39 r3"
else
    bad "p39 r3" "$(cat "$work/p39r3.out" "$work/p39r3.err")"
fi

# Phase 39 R4: static non-exports, export visibility, hidden compile.
if bash test/modules/p39_lib/r4_probe.sh "$work/ct-ast" >"$work/p39r4.out" 2>"$work/p39r4.err"; then
    ok "p39 r4"
else
    bad "p39 r4" "$(cat "$work/p39r4.out" "$work/p39r4.err")"
fi

# Phase 39 R5: archive + nm surface.
if bash test/modules/p39_lib/r5_probe.sh "$work/ct-ast" >"$work/p39r5.out" 2>"$work/p39r5.err"; then
    ok "p39 r5"
else
    bad "p39 r5" "$(cat "$work/p39r5.out" "$work/p39r5.err")"
fi

# Phase 39 R6: C consumer link/run.
if bash test/modules/p39_lib/r6_probe.sh "$work/ct-ast" >"$work/p39r6.out" 2>"$work/p39r6.err"; then
    ok "p39 r6"
else
    bad "p39 r6" "$(cat "$work/p39r6.out" "$work/p39r6.err")"
fi

# Phase 39 R7: deterministic archive.
if bash test/modules/p39_lib/r7_probe.sh "$work/ct-ast" >"$work/p39r7.out" 2>"$work/p39r7.err"; then
    ok "p39 r7"
else
    bad "p39 r7" "$(cat "$work/p39r7.out" "$work/p39r7.err")"
fi

# Phase 39 R8: --emit-c zero regression against the S0 baseline.
if bash test/modules/p39_lib/r8_probe.sh "$work/ct-ast" >"$work/p39r8.out" 2>"$work/p39r8.err"; then
    ok "p39 r8"
else
    bad "p39 r8" "$(cat "$work/p39r8.out" "$work/p39r8.err")"
fi

if bash test/ast/abi_enum_union.sh "$work/ct-ast" >"$work/abieu.out" 2>"$work/abieu.err"; then
    ok "REQ-ABI-3/4 enum/union ABI forwards"
else
    bad "REQ-ABI-3/4 enum/union ABI forwards" "$(cat "$work/abieu.out" "$work/abieu.err" | head -6)"
fi

if bash test/ast/arena_grow.sh "$work/ct-ast" >"$work/arenag.out" 2>"$work/arenag.err"; then
    ok "S1a-0 node arena grows"
else
    bad "S1a-0 node arena grows" "$(cat "$work/arenag.out" "$work/arenag.err" | head -4)"
fi

if bash test/ast/diag_warn_grow.sh "$work/ct-ast" >"$work/warng.out" 2>"$work/warng.err"; then
    ok "S1a-0 warning store grows"
else
    bad "S1a-0 warning store grows" "$(cat "$work/warng.out" "$work/warng.err" | head -4)"
fi

if bash test/ast/trait_methods_grow.sh "$work/ct-ast" >"$work/methg.out" 2>"$work/methg.err"; then
    ok "S1a-0 trait methods grow"
else
    bad "S1a-0 trait methods grow" "$(cat "$work/methg.out" "$work/methg.err" | head -4)"
fi

if bash test/ast/vars_scope_grow.sh "$work/ct-ast" >"$work/vsg.out" 2>"$work/vsg.err"; then
    ok "S1a-0 vars grow"
else
    bad "S1a-0 vars grow" "$(cat "$work/vsg.out" "$work/vsg.err" | head -4)"
fi

if bash test/ast/types_grow.sh "$work/ct-ast" >"$work/tyg.out" 2>"$work/tyg.err"; then
    ok "S1a-0 types grow"
else
    bad "S1a-0 types grow" "$(cat "$work/tyg.out" "$work/tyg.err" | head -4)"
fi

if bash test/ast/decl_tables_grow.sh "$work/ct-ast" >"$work/dtg.out" 2>"$work/dtg.err"; then
    ok "S1a-0 structs and traits grow"
else
    bad "S1a-0 structs and traits grow" "$(cat "$work/dtg.out" "$work/dtg.err" | head -4)"
fi

if bash test/ast/fields_grow.sh "$work/ct-ast" >"$work/fldg.out" 2>"$work/fldg.err"; then
    ok "S1a-0 struct fields grow"
else
    bad "S1a-0 struct fields grow" "$(cat "$work/fldg.out" "$work/fldg.err" | head -4)"
fi

if bash test/ast/table_tables_grow.sh "$work/ct-ast" >"$work/ttg.out" 2>"$work/ttg.err"; then
    ok "S1a-0 remaining tables grow"
else
    bad "S1a-0 remaining tables grow" "$(cat "$work/ttg.out" "$work/ttg.err" | head -6)"
fi

if bash test/ast/cap_grow.sh "$work/ct-ast" >"$work/capg.out" 2>"$work/capg.err"; then
    ok "S1a-0 parser/emitter caps grow"
else
    bad "S1a-0 parser/emitter caps grow" "$(cat "$work/capg.out" "$work/capg.err" | head -6)"
fi

if bash test/ast/map_cap.sh "$work/ct-ast" >"$work/mapc.out" 2>"$work/mapc.err"; then
    ok "S1a-0 map table and binding parameters grow"
else
    bad "S1a-0 map table and binding parameters grow" "$(cat "$work/mapc.out" "$work/mapc.err" | head -6)"
fi

if bash test/ast/cap_adt.sh "$work/ct-ast" >"$work/adtc.out" 2>"$work/adtc.err"; then
    ok "S1a-0 ADT counts grow"
else
    bad "S1a-0 ADT counts grow" "$(cat "$work/adtc.out" "$work/adtc.err" | head -6)"
fi

if bash test/ast/cap_text.sh "$work/ct-ast" >"$work/capt.out" 2>"$work/capt.err"; then
    ok "S1a-0 C2 text caps"
else
    bad "S1a-0 C2 text caps" "$(cat "$work/capt.out" "$work/capt.err" | head -6)"
fi

if bash test/ast/cap_cmd.sh "$work/ct-ast" >"$work/capcmd.out" 2>"$work/capcmd.err"; then
    ok "S1a-0 C2 cc command text"
else
    bad "S1a-0 C2 cc command text" "$(cat "$work/capcmd.out" "$work/capcmd.err" | head -6)"
fi

if bash test/ast/cap_flags.sh "$work/ct-ast" >"$work/capflg.out" 2>"$work/capflg.err"; then
    ok "S1a-0 C2 flag text"
else
    bad "S1a-0 C2 flag text" "$(cat "$work/capflg.out" "$work/capflg.err" | head -6)"
fi

if bash test/ast/cap_path.sh "$work/ct-ast" >"$work/cappath.out" 2>"$work/cappath.err"; then
    ok "S1a-0 C2 diag/cache path text"
else
    bad "S1a-0 C2 diag/cache path text" "$(cat "$work/cappath.out" "$work/cappath.err" | head -6)"
fi

if bash test/ast/cap_path_real.sh "$work/ct-ast" >"$work/cappathr.out" 2>"$work/cappathr.err"; then
    if grep -q '^skip ' "$work/cappathr.out"; then
        skip "S1a-0 C2 real long paths" "$(cat "$work/cappathr.out")"
    else
        ok "S1a-0 C2 real long paths"
    fi
else
    bad "S1a-0 C2 real long paths" "$(cat "$work/cappathr.out" "$work/cappathr.err" | head -6)"
fi


# Phase 39 R9: the ABI guide is discoverable and states the nm caveat.
if grep -Fq -- '--lib' docs/package-guide.md && grep -Fq 'nm -g' docs/package-guide.md; then
    ok "p39 docs"
else
    bad "p39 docs" "docs/package-guide.md lacks --lib or the nm caveat"
fi

# Phase 40 R1: err: syntax and L40-1..4.
if bash test/ast/p40_err_syntax.sh "$work/ct-ast" >"$work/p40r1.out" 2>"$work/p40r1.err"; then
    ok "p40 r1"
else
    bad "p40 r1" "$(cat "$work/p40r1.out" "$work/p40r1.err")"
fi

# Phase 40 R2: errdefer scope/control/own/goto.
if bash test/ast/p40_errdefer_scope.sh "$work/ct-ast" >"$work/p40r2.out" 2>"$work/p40r2.err"; then
    ok "p40 r2"
else
    bad "p40 r2" "$(cat "$work/p40r2.out" "$work/p40r2.err")"
fi

# Phase 40 R4: defer/errdefer/own order and own conflict.
if bash test/ast/p40_order_own.sh "$work/ct-ast" >"$work/p40r4.out" 2>"$work/p40r4.err"; then
    ok "p40 r4"
else
    bad "p40 r4" "$(cat "$work/p40r4.out" "$work/p40r4.err")"
fi

# Phase 40 R5: trailing declaration binding.
if bash test/ast/p40_trailing.sh "$work/ct-ast" >"$work/p40r5.out" 2>"$work/p40r5.err"; then
    ok "p40 r5"

if bash test/ast/p41_runtime.sh "$work/ct-ast" "$CC" "$work"; then
    ok "p41/runtime"
else
    bad "p41/runtime" "threaded atomic fixtures failed"
fi
if bash test/ast/p41_errors.sh "$work/ct-ast"; then
    ok "p41/errors"
else
    bad "p41/errors" "L41 diagnostics failed"
fi
if bash test/ast/p42_pub.sh "$work/ct-ast"; then
    ok "p42/pub-syntax"
else
    bad "p42/pub-syntax" "pub syntax diagnostics failed"
fi
if bash test/ast/p42_private.sh "$work/ct-ast"; then
    ok "p42/private"
else
    bad "p42/private" "private method emission failed"
fi
if bash test/ast/p42_cross.sh "$work/ct-ast"; then
    ok "p42/cross-unit"
else
    bad "p42/cross-unit" "cross-unit private diagnostics failed"
fi
if bash test/ast/p42_generic.sh "$work/ct-ast"; then
    ok "p42/generic"
else
    bad "p42/generic" "generic visibility failed"
fi
if bash test/ast/p43_err_return_type.sh "$work/ct-ast"; then
    ok "p43/errors"
else
    bad "p43/errors" "err: payload contract failed"
fi
if bash test/ast/p44_try_syntax.sh "$work/ct-ast"; then
    ok "p44/syntax"
else
    bad "p44/syntax" "postfix '?' disambiguation failed"
fi
if bash test/ast/p44_try_errors.sh "$work/ct-ast"; then
    ok "p44/errors"
else
    bad "p44/errors" "postfix '?' diagnostics failed"
fi
bash test/ast/p44_try_drop.sh "$work/ct-ast" >"$work/p44drop.out" 2>&1
case $? in
    0) ok "p44/drop" ;;
    77) skip "p44/drop" "$(sed -n '1p' "$work/p44drop.out")" ;;
    *) bad "p44/drop" "$(grep -m1 'FAIL' "$work/p44drop.out" || echo "postfix '?' temporary lifetime failed")" ;;
esac
if bash test/ast/p45_contract.sh "$work/ct-ast"; then
    ok "p45/contract"
else
    bad "p45/contract" "type contract consistency failed"
fi
# Phase 46: a `Map<K, user struct>` keeps its `MapEntry_*` body in the unit
# that names it (E46-1 / E46-3 / E46-4).
if bash test/ast/p46_map.sh "$work/ct-ast" "$CC"; then
    ok "p46/map-user-struct"
else
    bad "p46/map-user-struct" "Map<K, user struct> ownership failed"
fi
# Phase 47: a `Str` key compares by len + bytes, owns a deep copy, releases it
# once, and keeps the older key blocks byte-identical (E47-1..E47-5).
if bash test/ast/p47_map.sh "$work/ct-ast" "$CC"; then
    ok "p47/map-str-key"
else
    bad "p47/map-str-key" "Map<Str, V> key protocol failed"
fi
# Phase 48: pointer-field Drop glue and the cross-unit Drop body (E48-1/2/5/6).
if bash test/ast/p48_drop.sh "$work/ct-ast" "$CC"; then
    ok "p48/drop"
else
    bad "p48/drop" "pointer-field Drop glue or cross-unit Drop body failed"
fi
# Phase 49: a factory call may initialise `own`, a zero owns nothing, and the
# return-position `own` / duplicate-binding diagnostics are pinned (E49-1..6).
if bash test/ast/p49_own.sh "$work/ct-ast" "$CC"; then
    ok "p49/own"
else
    bad "p49/own" "own factory initializer or diagnostics failed"
fi
# Phase 50: `Vec::has/at` and `Map::has` for the three key families; the 32-row
# consistency table and the borrowed-pointer ASAN probe are part of the harness.
bash test/ast/p50_has.sh "$work/ct-ast" "$CC" >"$work/p50has.out" 2>&1
case $? in
    0) ok "p50/has" ;;
    77) skip "p50/has" "$(sed -n '1p' "$work/p50has.out")" ;;
    *) bad "p50/has" "$(grep -m1 'FAIL' "$work/p50has.out" || echo "container has/at contract failed")" ;;
esac
# Phase 51: `.` on a pointer receiver is L51-1 (selection A); `->` and the
# legitimate value / interface-pointer receivers stay unchanged.
if bash test/ast/p51_dot.sh "$work/ct-ast" "$CC"; then
    ok "p51/dot"
else
    bad "p51/dot" "pointer-receiver dot diagnostic failed"
fi
# Phase 52: user-type `obj[k]` / `obj[k] = v` protocol (scheme A) plus the
# L52-1..L52-10 diagnostics and the C / Vec / Map passthrough.
if bash test/ast/p52_subscript.sh "$work/ct-ast" "$CC"; then
    ok "p52/subscript"
else
    bad "p52/subscript" "custom subscript protocol failed"
fi
# v1-PH-2 S2 / D-028: key-type dispatch, the borrow write and the frozen
# `+=` / `++` / `&x[k]` rejections. The positives are also ordinary fixtures
# (`test/ast/index_*`), so the generic loop has already compiled and run them;
# this probe pins the shapes, the new diagnostics and the negative labels.
if bash test/ast/p52_index.sh "$work/ct-ast" "$CC"; then
    ok "p52/index (D-028 key-type dispatch + borrow write + INDEX_L)"
else
    bad "p52/index" "index protocol (D-028) failed"
fi
# LANG-31 / D-031: a single string-literal key naming a struct field folds to
# the ordinary field access. Positives run under 320/321 in the generic loop;
# this probe pins the LIR/AST byte identity, the get fallback and the exact
# unknown-field / renamed / ambiguity diagnostics.
if bash test/ast/lang31_const_key.sh "$work/ct-ast" "$CC"; then
    ok "lang31/const-key (D-031 fold: LIR+AST, no get/temp, 5 negatives)"
else
    bad "lang31/const-key" "constant-key fold (D-031) failed"
fi
# D-034 / v1-PH-2 (I2-1): the `index` context modifier's syntax position. The
# marker is postfix only; a prefix, a repeat, a stray marker after `;`, an
# impl-side repeat, a duplicate key type and a non-void indexed `set` are the
# six frozen placement / declaration diagnostics, and `index` stays an ordinary
# identifier everywhere else.
if bash test/ast/i2_index_syntax.sh "$work/ct-ast" "$CC"; then
    ok "i2/syntax (D-034 index marker: position, duplicates, ident)"
else
    bad "i2/syntax" "index marker syntax (D-034) failed"
fi
# D-034 / v1-PH-2 (I2-2): an interface value's `o[k]` resolves against the
# trait declaration's indexed `get` by the key's static type and lands on the
# existing vtable slot, so the product is the explicit `o.get(k)` one. The
# probe pins the byte identity, the D-028 non-leak and the frozen D034
# diagnostics (no index / key mismatch / stage-one write / concrete-type use).
if bash test/ast/i2_index.sh "$work/ct-ast" "$CC"; then
    ok "i2/index (D-034 interface subscript: shape, keys, diagnostics)"
else
    bad "i2/index" "interface subscript (D-034 stage one) failed"
fi
# D-034 / v1-PH-2 (I2-4): the stage-two write. `s[k] = v` resolves the trait's
# indexed `set` by the write key and lands on the vtable slot, so the product is
# the explicit `s.set(k, v)` one; a missing / mismatched set is a compile-time
# error, and the ownership / compound-write refusals keep the L52 text.
if bash test/ast/i2_index_write.sh "$work/ct-ast" "$CC"; then
    ok "i2/write (D-034 indexed set: shape, keys, ownership)"
else
    bad "i2/write" "interface subscript write (D-034 stage two) failed"
fi
# v1-PH-2 S3 / D-029: `(A, B) => R` is the function-pointer type in another
# spelling. The forms fixture (`test/ast/p3_functor_forms`) and the pub-header
# fixture (`test/ast/p3_functor_header`) run in the generic loops above; this
# probe pins the malformed shapes, the arity / return diagnostics, the
# sugar-vs-pointer byte identity and the LIR path.
if bash test/ast/p3_functor.sh "$work/ct-ast"; then
    ok "p3/functor (D-029 sugar: diagnostics, zero cost, LIR)"
else
    bad "p3/functor" "functor signature sugar (D-029) failed"
fi
# Phase 53: parser-level `?.` / `?[` on pointer receivers (optional chain).
if bash test/ast/p53_optional.sh "$work/ct-ast" "$CC"; then
    ok "p53/optional"
else
    bad "p53/optional" "optional chain failed"
fi
else
    bad "p40 r5" "$(cat "$work/p40r5.out" "$work/p40r5.err")"
fi

# Phase 40 R6: docs/example/editor discoverability.
if grep -Fq 'errdefer' docs/language-spec.md    && grep -Fq 'errdefer' docs/tutorial.md    && [ -f examples/43_errdefer/prog.ct ] \
   && [ -f examples/43_errdefer/prog.expected.out ]; then
    ok "p40 docs"
else
    bad "p40 docs" "missing errdefer docs or examples/43_errdefer"
fi

# Phase 37 O2: --runtime-checks guards a null vtable; off is unchanged.
if bash test/ast/p37_rt_probe.sh "$work/ct-ast" >"$work/p37rt.out" 2>"$work/p37rt.err"; then
    ok "p37 runtime guard"
else
    bad "p37 runtime guard" "$(cat "$work/p37rt.out" "$work/p37rt.err")"
fi

# Phase 21 S4: closure escape / capture / arity diagnostics are stable text,
# and every one is followed by the tier-1 hint through the independent `note:`
# channel. The generic sweep above only proves *a* positioned diagnostic; pin
# the wording, position and note verbatim so a later refactor cannot drift it.
for pair in \
    "closure_escape_return|4:5|a closure cannot escape through 'return'" \
    "closure_store_global|5:5|a closure cannot be stored in 'g' (its scope outlives the closure)" \
    "closure_store_outer|6:9|a closure cannot be stored in 'd' (its scope outlives the closure)" \
    "closure_store_static|5:5|a closure cannot be stored in 's' (its scope outlives the closure)" \
    "closure_store_field|6:5|a closure cannot be stored in a field, an element or a container" \
    "closure_store_element|5:5|a closure cannot be stored in a field, an element or a container" \
    "closure_capture_own|8:1|a closure cannot capture 'b' (it is 'own' or 'borrow')" \
    "closure_capture_borrow|3:1|a closure cannot capture 'c' (it is 'own' or 'borrow')" \
    "closure_capture_closure|4:1|a closure cannot capture another closure" \
    "closure_copy_local|4:5|this closure is a binding, not a value (inline it or use a struct + trait)" \
    "closure_reassign|5:5|this closure is a binding, not a value (inline it or use a struct + trait)" \
    "closure_capture_write|3:1|a captured variable cannot be reassigned inside a closure" \
    "closure_capture_incr|3:1|a captured variable cannot be reassigned inside a closure" \
    "closure_capture_addassign|3:1|a captured variable cannot be reassigned inside a closure" \
    "closure_capture_addr|3:1|the address of a captured variable cannot be taken inside a closure" \
    "closure_capture_shadow|3:1|a local cannot shadow the captured 'n'" \
    "closure_plain_fnptr|5:12|a closure cannot be used where a plain function pointer is expected" \
    "closure_fnptr_void_ptr_tail|7:12|a closure cannot be used where a plain function pointer is expected" \
    "closure_not_a_pair|5:12|a closure argument must fill a '(fn, env)' parameter pair" \
    "closure_capture_array|4:1|a closure cannot capture the array 'arr' (capture a pointer to it instead)" \
    "closure_global_init|1:8|a closure cannot be stored in 'handler' (its scope outlives the closure)" \
    "closure_hdr_export.h|3:5|a closure cannot be stored in 'handler' (its scope outlives the closure)"
do
    cf="${pair%%|*}"
    rest="${pair#*|}"
    pos="${rest%%|*}"
    cfmsg="${rest#*|}"
    f="test/ast/errors/$cf.ct"
    if "$work/ct-ast" "$f" -o "$work/$cf.c" \
            >"$work/$cf.out" 2>"$work/$cf.err"; then
        bad "p21-s4: $cf" "expected a non-zero exit"
    elif ! grep -Fq "$f:$pos: error: $cfmsg" "$work/$cf.err"; then
        bad "p21-s4: $cf" "missing pinned error: $(cat "$work/$cf.err")"
    elif ! grep -Fq "$f:$pos: note: tier 1:" "$work/$cf.err"; then
        bad "p21-s4: $cf" "missing tier-1 note: $(cat "$work/$cf.err")"
    elif [ "$(grep -c 'error: ' "$work/$cf.err")" -ne 1 ]; then
        bad "p21-s4: $cf" "expected exactly one error: $(cat "$work/$cf.err")"
    elif ! grep -Fq 'ctc: 1 error(s) generated' "$work/$cf.err"; then
        bad "p21-s4: $cf" "the note changed the error count: $(cat "$work/$cf.err")"
    else
        ok "p21-s4 ($cf)"
    fi
done

# D21-1: CT has no type inference, so `auto` is not a type name. Rejecting it
# here keeps a closure's return type coming from the declaration on the left
# instead of letting `cc` read `auto` as a C99 storage class.
if "$work/ct-ast" test/ast/errors/auto_keyword.ct -o "$work/auto_keyword.c" \
        >"$work/auto_keyword.out" 2>"$work/auto_keyword.err"; then
    bad "p21-d21-1: auto_keyword" "expected a non-zero exit"
elif ! grep -Fq "test/ast/errors/auto_keyword.ct:3:5: error: 'auto' is not a type in CT (write the type explicitly)" "$work/auto_keyword.err"; then
    bad "p21-d21-1: auto_keyword" "$(cat "$work/auto_keyword.err")"
else
    ok "p21-d21-1 (auto_keyword)"
fi

# R10: `__ct_` is one predicate for every declaration category, so a function,
# global, struct or field name is refused with the same positioned message.
for cf in reserved_fn_name reserved_global_name reserved_type_name reserved_field_name; do
    if "$work/ct-ast" "test/ast/errors/$cf.ct" -o "$work/$cf.c" \
            >"$work/$cf.out" 2>"$work/$cf.err"; then
        bad "p21-r10: $cf" "expected a non-zero exit"
    elif ! grep -Fq "identifier '__ct_' is reserved for the compiler" "$work/$cf.err"; then
        bad "p21-r10: $cf" "$(cat "$work/$cf.err")"
    elif ! grep -Eq '^[^:]+:[0-9]+:[0-9]+: error: ' "$work/$cf.err"; then
        bad "p21-r10: $cf" "no positioned diagnostic: $(cat "$work/$cf.err")"
    else
        ok "p21-r10 ($cf)"
    fi
done

# The boundaries that need more than one assertion:
#  - E8 is a note, not a JSON key, and appears only when the callee is opaque;
#  - R03 lets a declared binding fill the pair, so its parameter tail must match
#    the host and the mismatch is a CT-level error, not a `cc` failure;
#  - arity counts the env slot, so a pair actual produces no "takes N
#    argument(s)" line.
if grep -Fq "note: the compiler cannot see whether the callee keeps the environment; the environment dies with this frame" \
        "$work/closure_not_a_pair.err"; then
    ok "p21-s4: E8 note wording"
else
    bad "p21-s4: E8 note" "$(cat "$work/closure_not_a_pair.err")"
fi
if "$work/ct-ast" test/ast/errors/closure_param_type_mismatch.ct -o "$work/cptm.c" \
        >"$work/cptm.out" 2>"$work/cptm.err"; then
    bad "p21-r03: binding pair type" "expected a non-zero exit"
elif ! grep -Fq "test/ast/errors/closure_param_type_mismatch.ct:4:1: error: this closure's parameter 1 is 'char *', but the expected type is 'int'" "$work/cptm.err"; then
    bad "p21-r03: binding pair type" "$(cat "$work/cptm.err")"
elif [ "$(grep -c 'error: ' "$work/cptm.err")" -ne 1 ]; then
    bad "p21-r03: binding pair type" "expected exactly one error: $(cat "$work/cptm.err")"
else
    ok "p21-r03: a declared binding's parameter tail must match the host pair"
fi
if "$work/ct-ast" test/ast/errors/closure_literal_arity.ct -o "$work/cla.c" \
        >"$work/cla.out" 2>"$work/cla.err"; then
    bad "p21-audit: literal arity" "expected a non-zero exit"
elif ! grep -Fq "test/ast/errors/closure_literal_arity.ct:5:1: error: this closure takes 2 parameters, but the expected type takes 1" "$work/cla.err"; then
    bad "p21-audit: literal arity" "$(cat "$work/cla.err")"
else
    ok "p21-audit: a literal's parameter count is compared with its hosting type"
fi
if "$work/ct-ast" test/ast/75_closure_param_pair/prog.ct -o "$work/clpair.c" \
        >"$work/clpair.out" 2>"$work/clpair.err" \
   && ! grep -q "takes [0-9]* argument(s)" "$work/clpair.err"; then
    ok "p21-s4: a closure actual counts as two arguments for arity, without a second wording"
else
    bad "p21-s4: arity counts env" "$(cat "$work/clpair.err")"
fi

# The note channel must not touch the JSON document, the severity field or the
# exit code. `check` stays strict; `compile` stays byte-identical on units with
# no closures.
"$work/ct-ast" check --diagnostics=json "test/ast/errors/closure_escape_return.ct" \
    >"$work/cl_json.out" 2>"$work/cl_json.err"
clrc=$?
if [ "$clrc" -eq 1 ] && [ ! -s "$work/cl_json.out" ] \
        && ! grep -q 'note' "$work/cl_json.out" \
        && grep -Fq 'note: tier 1:' "$work/cl_json.err"; then
    ok "p21-s4: a closure error is not in the JSON warnings and the note adds no key"
else
    bad "p21-s4: closure JSON" "exit $clrc; $(cat "$work/cl_json.out" "$work/cl_json.err")"
fi
cat > "$work/cl_arity.ct" <<'EOF'
int add(int a, int b) { return a + b; }
int main(void) { return add(1); }
EOF
"$work/ct-ast" check --diagnostics=json "$work/cl_arity.ct" \
    >"$work/cl_arity.json" 2>"$work/cl_arity.err"
clrc=$?
if [ "$clrc" -eq 1 ] \
        && grep -Fq '"severity":"error"' "$work/cl_arity.json" \
        && grep -Fq '"type":"arity_mismatch"' "$work/cl_arity.json"; then
    ok "p21-s4: the pre-existing severity field and top-level warnings key are unchanged"
else
    bad "p21-s4: JSON shape" "exit $clrc; $(cat "$work/cl_arity.json")"
fi

# Phase 21 S5: the argument form (D21-14) is for inline literals only; a literal
# in a plain function-pointer slot keeps the S4 wording and its tier-1 note.
if "$work/ct-ast" test/ast/errors/closure_literal_plain_fnptr.ct -o "$work/cllpf.c" \
        >"$work/cllpf.out" 2>"$work/cllpf.err"; then
    bad "p21-s5: literal plain fnptr" "expected a non-zero exit"
elif ! grep -Fq "test/ast/errors/closure_literal_plain_fnptr.ct:4:12: error: a closure cannot be used where a plain function pointer is expected" "$work/cllpf.err"; then
    bad "p21-s5: literal plain fnptr" "$(cat "$work/cllpf.err")"
elif ! grep -Fq 'note: tier 1:' "$work/cllpf.err"; then
    bad "p21-s5: literal plain fnptr note" "$(cat "$work/cllpf.err")"
else
    ok "p21-s5: a literal in a plain function-pointer slot keeps the S4 wording"
fi

# Phase 21 S5 probe 79: two implementation units, each with its own closure.
# Both generated .c files carry a `static` trampoline numbered from zero, which
# file scope keeps apart; a literal crosses the boundary as a `(fn, env)` pair.
rm -rf "$work/cl79"
mkdir -p "$work/cl79"
if ! "$work/ct-ast" build --emit-c test/ast/79_closure_two_units/main.ct -o "$work/cl79" \
        >"$work/cl79.out" 2>"$work/cl79.err"; then
    bad "p21-s5: two units" "build failed: $(cat "$work/cl79.err")"
elif ! grep -Fq '_ct_cl_tramp_' "$work/cl79/main.c" \
        || ! grep -Fq '_ct_cl_tramp_' "$work/cl79/dep.c"; then
    bad "p21-s5: two units" "a unit lost its static trampoline"
elif ! "$CC" -Wall -Wextra -std=c99 "$work/cl79"/*.c -o "$work/cl79.bin" 2>"$work/cl79.cc"; then
    bad "p21-s5: two units" "generated C did not build: $(cat "$work/cl79.cc")"
elif ! "$work/cl79.bin" >"$work/cl79.stdout" 2>&1; then
    bad "p21-s5: two units" "the program exited non-zero"
elif ! cmp -s "$work/cl79.stdout" test/ast/79_closure_two_units/expected.out; then
    bad "p21-s5: two units" "program output differs: $(cat "$work/cl79.stdout")"
else
    ok "p21-s5: two units (same static trampoline name; a literal crosses the boundary)"
fi

# Phase 21 exit criterion 4: the emitted shape itself, not just the behaviour.
# A bound literal is a stack struct plus a `static` trampoline -- never a heap
# allocation and never a vtable -- and the three spellings of one closure
# (`env` / `tramp` / `env_v`) share one id. Within a unit the ids are unique and
# ascending in allocation order (outer before inner), and a struct is complete
# before the trampoline that builds an instance of it.
cl_shape() {
    clf="$1"
    cltag="$2"
    clwant="$3"
    # P36 S4a1: `Str` is a concrete built-in unit, so compile mode splices its
    # `free`-bearing drop in front of every program. The predicate is unchanged;
    # the scan starts at the closure lowering output (`_ct_cl_env_*`), which is
    # what "no heap allocation, no vtable" is about.
    if sed -n '/^struct _ct_cl_env_[0-9][0-9]* {/,$p' "$clf" | grep -Eq 'malloc\(|free\(|vtable'; then
        bad "$cltag" "heap allocation or vtable in the generated C"
        return
    fi
    env="$(grep -o '^struct _ct_cl_env_[0-9][0-9]* {' "$clf" | grep -o '[0-9][0-9]*' | sort -n | uniq | tr '\n' ' ')"
    trm="$(grep -o '_ct_cl_tramp_[0-9][0-9]*' "$clf" | grep -o '[0-9][0-9]*' | sort -n | uniq | tr '\n' ' ')"
    # an instance is either a named local (`_ct_cl_env_v_N`) or, for an inline
    # actual, a compound literal (`&(struct _ct_cl_env_N){ … }`)
    ins="$({
        grep -o '_ct_cl_env_v_[0-9][0-9]*' "$clf" | grep -o '[0-9][0-9]*'
        grep -o '&(struct _ct_cl_env_[0-9][0-9]*){' "$clf" | grep -o '[0-9][0-9]*'
    } | sort -n | uniq | tr '\n' ' ')"
    if [ -z "$env" ] || [ "$env" != "$trm" ] || [ "$env" != "$ins" ]; then
        bad "$cltag" "env/tramp/instance ids differ: '$env' / '$trm' / '$ins'"
        return
    fi
    if [ -n "$clwant" ] && [ "$(printf '%s\n' $env | wc -l | tr -d ' ')" -ne "$clwant" ]; then
        bad "$cltag" "expected $clwant closures, saw '$env'"
        return
    fi
    # Ascending envelope structs: the parser hands out ids depth-first, so this
    # is also the outer-before-inner order.
    if ! awk '
        BEGIN { last = -1 }
        /^struct _ct_cl_env_[0-9]+ \{/ {
            s = $0; sub(/^struct _ct_cl_env_/, "", s); sub(/ .*/, "", s)
            if (s + 0 <= last) { print "not ascending: " s; exit 1 }
            last = s + 0
        }' "$clf" >"$work/clorder.txt" 2>&1; then
        bad "$cltag" "$(cat "$work/clorder.txt")"
        return
    fi
    # Every instance and trampoline follows a complete struct, and each id is
    # used exactly once (no reuse).
    if ! awk '
        /^struct _ct_cl_env_[0-9]+ \{/ {
            s = $0; sub(/^struct _ct_cl_env_/, "", s); sub(/ .*/, "", s)
            env[s] = NR; nenv++
        }
        /^static .*_ct_cl_tramp_[0-9]+\(void \*self/ && $0 !~ /\);/ {
            s = $0; sub(/.*_ct_cl_tramp_/, "", s); sub(/\(.*/, "", s)
            trm[s] = NR; ntrm++
        }
        /_ct_cl_env_v_[0-9]+ =/ {
            s = $0; sub(/.*_ct_cl_env_v_/, "", s); sub(/[^0-9].*/, "", s)
            ins[s] = NR; nins++
        }
        /&\(struct _ct_cl_env_[0-9]+\)\{/ {
            s = $0; sub(/.*&\(struct _ct_cl_env_/, "", s); sub(/\).*/, "", s)
            ins[s] = NR; nins++
        }
        END {
            bad = 0
            for (id in trm) {
                if (!(id in env)) { print "no struct for " id; bad = 1 }
                else if (env[id] > trm[id]) { print "struct after trampoline " id; bad = 1 }
                if (!(id in ins)) { print "no instance for " id; bad = 1 }
                else if (env[id] > ins[id]) { print "struct after instance " id; bad = 1 }
            }
            if (nenv != ntrm || nenv != nins) { print "counts differ"; bad = 1 }
            exit bad
        }' "$clf" >"$work/clorder.txt" 2>&1; then
        bad "$cltag" "$(cat "$work/clorder.txt")"
        return
    fi
    ok "$cltag (stack struct + static trampoline, one id per closure)"
}
cl_shape "$work/70_closure_basic.c" "p21-shape: 70" 3
cl_shape "$work/71_closure_nested_block.c" "p21-shape: 71" 3
cl_shape "$work/cl79/main.c" "p21-shape: 79 main" 1
cl_shape "$work/cl79/dep.c" "p21-shape: 79 dep" 1


# Phase 21 S5 probe 80: the debug mapping. `--line` anchors the struct and the
# trampoline at the literal's line; the closure-at comment appears either way.
if "$work/ct-ast" --line test/ast/80_closure_debug_line/main.ct -o "$work/cl80.c" \
        >"$work/cl80.out" 2>"$work/cl80.err" \
   && grep -Fq '/* closure at test/ast/80_closure_debug_line/main.ct:7 */' "$work/cl80.c" \
   && grep -Fq '#line 7 "test/ast/80_closure_debug_line/main.ct"' "$work/cl80.c"; then
    ok "p21-s5: the closure product carries a source anchor"
else
    bad "p21-s5: closure anchor" "$(cat "$work/cl80.err"; head -5 "$work/cl80.c")"
fi
rm -rf "$work/cl80n"
mkdir -p "$work/cl80n"
if "$work/ct-ast" build --emit-c --no-line test/ast/80_closure_debug_line/main.ct \
        -o "$work/cl80n" >"$work/cl80n.out" 2>"$work/cl80n.err" \
   && grep -Fq '/* closure at test/ast/80_closure_debug_line/main.ct:7 */' "$work/cl80n/main.c" \
   && ! grep -q '^#line ' "$work/cl80n/main.c"; then
    ok "p21-s5: --no-line drops the anchor but keeps the closure-at comment"
else
    bad "p21-s5: no-line closure anchor" "$(cat "$work/cl80n.err")"
fi

# P20-02: an import after the first declaration is rejected at the import line,
# with a message that names the fix. The generic loop above only checks for any
# positioned diagnostic; pin this text so it cannot drift into a parse error.
for cf in late_import_after_global late_import_after_fn; do
    if "$work/ct-ast" "test/ast/errors/$cf.ct" -o "$work/$cf.c" \
            >"$work/$cf.out" 2>"$work/$cf.err"; then
        bad "p20-02: $cf" "expected a non-zero exit"
    elif grep -qF "imports must be at the top of the file; move this import above the first declaration" "$work/$cf.err"; then
        ok "p20-02 ($cf)"
    else
        bad "p20-02: $cf" "$(cat "$work/$cf.err")"
    fi
done

# Batch 42: type-alias diagnostics that need no build tree. The message is
# pinned verbatim so a later refactor cannot drift it into a generic parse error.
for pair in \
    "ct|type_alias_plain|a type alias is only allowed in a .h.ct or .m.ct unit" \
    "h|type_alias_cycle|type alias cycle: 'B' -> 'A' -> 'B'" \
    "h|type_alias_use_before|type alias 'Text' must be declared before it is used" \
    "h|type_alias_conflict|type alias 'Thing' conflicts with an existing type" \
    "h|type_alias_duplicate|duplicate type alias 'Text'" \
    "h|type_alias_trait|type alias 'G' cannot name a trait"
do
    kind="${pair%%|*}"
    rest="${pair#*|}"
    cf="${rest%%|*}"
    cfmsg="${rest#*|}"
    if [ "$kind" = h ]; then cf="$cf.h"; fi
    if "$work/ct-ast" "test/ast/errors/$cf.ct" -o "$work/$cf.c" \
            >"$work/$cf.out" 2>"$work/$cf.err"; then
        bad "batch 42: $cf" "expected a non-zero exit"
    elif grep -qF "$cfmsg" "$work/$cf.err"; then
        ok "batch 42 ($cf)"
    else
        bad "batch 42: $cf" "$(cat "$work/$cf.err")"
    fi
done

# Batch 4: `switch` and `do-while` carry diagnostics of their own, so a mistake
# never falls through to the expression path's "undeclared variable" report.
# Each fixture is also swept by the loop above; the message is pinned here.
for pair in \
    "case_outside_switch|a case label is only allowed inside a switch" \
    "case_after_decl|a declaration cannot follow a case label; wrap it in a block" \
    "case_no_statement|a case label needs a statement" \
    "case_nonconstant|a case label must be an integer constant" \
    "do_missing_while|a do statement must be followed by while (...)" \
    "own_in_switch|own is not supported inside a switch"
do
    cf="${pair%%|*}"
    cfmsg="${pair#*|}"
    if "$work/ct-ast" "test/ast/errors/$cf.ct" -o "$work/$cf.c" \
            >"$work/$cf.out" 2>"$work/$cf.err"; then
        bad "control flow: $cf" "expected a non-zero exit"
    elif grep -q "$cfmsg" "$work/$cf.err"; then
        ok "control flow ($cf)"
    else
        bad "control flow: $cf" "$(cat "$work/$cf.err")"
    fi
done

# Batch 5: each enum / constant-expression / offsetof diagnostic is pinned
# verbatim. `case_nonconstant` is already covered above; the four below are new.
for pair in \
    "enum_duplicate|duplicate enum 'Color'" \
    "enum_bad_value|an enum value must be an integer constant" \
    "enum_no_name|expected an enum name" \
    "offsetof_bad_type|offsetof needs a struct type" \
    "offsetof_bad_field|struct 'S' has no field 'b'"
do
    cf="${pair%%|*}"
    cfmsg="${pair#*|}"
    if "$work/ct-ast" "test/ast/errors/$cf.ct" -o "$work/$cf.c" \
            >"$work/$cf.out" 2>"$work/$cf.err"; then
        bad "batch 5: $cf" "expected a non-zero exit"
    elif grep -q "$cfmsg" "$work/$cf.err"; then
        ok "batch 5 ($cf)"
    else
        bad "batch 5: $cf" "$(cat "$work/$cf.err")"
    fi
done

# Batch 6: a union is a record without a vptr, so it gets its own three
# diagnostics (a second body, a `use` clause, an `offsetof` on a bad member).
for pair in \
    "union_duplicate|duplicate union 'Value'" \
    "union_use|a union cannot use a trait" \
    "offsetof_union_field|union 'Value' has no field 'd'"
do
    cf="${pair%%|*}"
    cfmsg="${pair#*|}"
    if "$work/ct-ast" "test/ast/errors/$cf.ct" -o "$work/$cf.c" \
            >"$work/$cf.out" 2>"$work/$cf.err"; then
        bad "batch 6: $cf" "expected a non-zero exit"
    elif grep -q "$cfmsg" "$work/$cf.err"; then
        ok "batch 6 ($cf)"
    else
        bad "batch 6: $cf" "$(cat "$work/$cf.err")"
    fi
done

# Batch 7: labels are function-scoped, so the four goto diagnostics are judged
# without help from the C compiler (an undefined target, a duplicate, a
# declaration behind a label, and a label that guards nothing).
for pair in \
    "goto_undefined|label 'missing' is not defined" \
    "label_duplicate|duplicate label 'again'" \
    "label_decl|a declaration cannot follow a label; wrap it in a block" \
    "label_no_statement|a label needs a statement"
do
    cf="${pair%%|*}"
    cfmsg="${pair#*|}"
    if "$work/ct-ast" "test/ast/errors/$cf.ct" -o "$work/$cf.c" \
            >"$work/$cf.out" 2>"$work/$cf.err"; then
        bad "batch 7: $cf" "expected a non-zero exit"
    elif grep -q "$cfmsg" "$work/$cf.err"; then
        ok "batch 7 ($cf)"
    else
        bad "batch 7: $cf" "$(cat "$work/$cf.err")"
    fi
done

# Batch 8: a bit-field width is an integer constant expression and the field
# itself has to be a plain integer, so four shapes are refused up front.
for pair in \
    "bitfield_nonconstant|a bit-field width must be an integer constant" \
    "bitfield_missing_width|expected a bit-field width" \
    "bitfield_array|a bit-field cannot be an array" \
    "bitfield_pointer|a bit-field must have an integer type"
do
    cf="${pair%%|*}"
    cfmsg="${pair#*|}"
    if "$work/ct-ast" "test/ast/errors/$cf.ct" -o "$work/$cf.c" \
            >"$work/$cf.out" 2>"$work/$cf.err"; then
        bad "batch 8: $cf" "expected a non-zero exit"
    elif grep -q "$cfmsg" "$work/$cf.err"; then
        ok "batch 8 ($cf)"
    else
        bad "batch 8: $cf" "$(cat "$work/$cf.err")"
    fi
done

# Batch 9: an anonymous member promotes its names into the enclosing record, so
# the three rejected shapes are a named untagged member, a promoted name that
# collides, and a body with nothing to promote.
for pair in \
    "anon_member_name|an anonymous record member cannot have a name; tag the record instead" \
    "anon_member_dup|duplicate member 'i'" \
    "anon_member_empty|an anonymous record needs a member"
do
    cf="${pair%%|*}"
    cfmsg="${pair#*|}"
    if "$work/ct-ast" "test/ast/errors/$cf.ct" -o "$work/$cf.c" \
            >"$work/$cf.out" 2>"$work/$cf.err"; then
        bad "batch 9: $cf" "expected a non-zero exit"
    elif grep -q "$cfmsg" "$work/$cf.err"; then
        ok "batch 9 ($cf)"
    else
        bad "batch 9: $cf" "$(cat "$work/$cf.err")"
    fi
done

# Batch 10: a static local outlives its scope, so it cannot be `own`, and the
# keyword has to introduce a declaration.
for pair in \
    "static_own|a static local cannot be 'own'" \
    "static_no_decl|expected a declaration after 'static'"
do
    cf="${pair%%|*}"
    cfmsg="${pair#*|}"
    if "$work/ct-ast" "test/ast/errors/$cf.ct" -o "$work/$cf.c" \
            >"$work/$cf.out" 2>"$work/$cf.err"; then
        bad "batch 10: $cf" "expected a non-zero exit"
    elif grep -q "$cfmsg" "$work/$cf.err"; then
        ok "batch 10 ($cf)"
    else
        bad "batch 10: $cf" "$(cat "$work/$cf.err")"
    fi
done

# Batch 11: a compound literal builds an object, so a pointer type is refused.
for pair in \
    "compound_pointer|a compound literal needs an object type"
do
    cf="${pair%%|*}"
    cfmsg="${pair#*|}"
    if "$work/ct-ast" "test/ast/errors/$cf.ct" -o "$work/$cf.c" \
            >"$work/$cf.out" 2>"$work/$cf.err"; then
        bad "batch 11: $cf" "expected a non-zero exit"
    elif grep -q "$cfmsg" "$work/$cf.err"; then
        ok "batch 11 ($cf)"
    else
        bad "batch 11: $cf" "$(cat "$work/$cf.err")"
    fi
done

# Batch 13: `...` needs a named parameter in front of it (free functions and
# `static` methods; an instance method's `self` is the anchor), and the trait
# and the impl must agree on the tail (D035-7).
for pair in \
    "variadic_no_named|'...' needs a named parameter before it" \
    "variadic_impl|'show' is variadic in the trait but not in the impl (or the reverse)"
do
    cf="${pair%%|*}"
    cfmsg="${pair#*|}"
    if "$work/ct-ast" "test/ast/errors/$cf.ct" -o "$work/$cf.c" \
            >"$work/$cf.out" 2>"$work/$cf.err"; then
        bad "batch 13: $cf" "expected a non-zero exit"
    elif grep -q "$cfmsg" "$work/$cf.err"; then
        ok "batch 13 ($cf)"
    else
        bad "batch 13: $cf" "$(cat "$work/$cf.err")"
    fi
done

# Batch 14: `inline` is a function specifier, so a variable behind it is refused.
for pair in \
    "inline_var|'inline' can only declare a function"
do
    cf="${pair%%|*}"
    cfmsg="${pair#*|}"
    if "$work/ct-ast" "test/ast/errors/$cf.ct" -o "$work/$cf.c" \
            >"$work/$cf.out" 2>"$work/$cf.err"; then
        bad "batch 14: $cf" "expected a non-zero exit"
    elif grep -q "$cfmsg" "$work/$cf.err"; then
        ok "batch 14 ($cf)"
    else
        bad "batch 14: $cf" "$(cat "$work/$cf.err")"
    fi
done

# Batch 15: a floating literal is not an integer constant expression.
for pair in \
    "float_case|a case label must be an integer constant"
do
    cf="${pair%%|*}"
    cfmsg="${pair#*|}"
    if "$work/ct-ast" "test/ast/errors/$cf.ct" -o "$work/$cf.c" \
            >"$work/$cf.out" 2>"$work/$cf.err"; then
        bad "batch 15: $cf" "expected a non-zero exit"
    elif grep -q "$cfmsg" "$work/$cf.err"; then
        ok "batch 15 ($cf)"
    else
        bad "batch 15: $cf" "$(cat "$work/$cf.err")"
    fi
done

# Batch 16: a case range checks both ends, so a variable in the high end is
# refused exactly like one in a single value.
for pair in \
    "case_range_nonconstant|a case label must be an integer constant"
do
    cf="${pair%%|*}"
    cfmsg="${pair#*|}"
    if "$work/ct-ast" "test/ast/errors/$cf.ct" -o "$work/$cf.c" \
            >"$work/$cf.out" 2>"$work/$cf.err"; then
        bad "batch 16: $cf" "expected a non-zero exit"
    elif grep -q "$cfmsg" "$work/$cf.err"; then
        ok "batch 16 ($cf)"
    else
        bad "batch 16: $cf" "$(cat "$work/$cf.err")"
    fi
done

# Batch 17: a static assertion checks its two operands up front -- the condition
# must be constant and the message must be a string literal.
for pair in \
    "static_assert_nonconstant|a static assertion needs a constant condition" \
    "static_assert_msg|a static assertion message must be a string literal"
do
    cf="${pair%%|*}"
    cfmsg="${pair#*|}"
    if "$work/ct-ast" "test/ast/errors/$cf.ct" -o "$work/$cf.c" \
            >"$work/$cf.out" 2>"$work/$cf.err"; then
        bad "batch 17: $cf" "expected a non-zero exit"
    elif grep -q "$cfmsg" "$work/$cf.err"; then
        ok "batch 17 ($cf)"
    else
        bad "batch 17: $cf" "$(cat "$work/$cf.err")"
    fi
done

# Batch 22: a variadic tail in a function-pointer declarator needs a named
# parameter in front of it; `void` is the empty list, so it does not count.
for pair in \
    "vararg_fnptr_no_named|a variadic function pointer needs a named parameter before '...'" \
    "vararg_fnptr_void|a variadic function pointer needs a named parameter before '...'"
do
    cf="${pair%%|*}"
    cfmsg="${pair#*|}"
    if "$work/ct-ast" "test/ast/errors/$cf.ct" -o "$work/$cf.c" \
            >"$work/$cf.out" 2>"$work/$cf.err"; then
        bad "batch 22: $cf" "expected a non-zero exit"
    elif grep -q "$cfmsg" "$work/$cf.err"; then
        ok "batch 22 ($cf)"
    else
        bad "batch 22: $cf" "$(cat "$work/$cf.err")"
    fi
done

# Batch 28: an `own` variable is tracked by statement-level assignments, so a
# value-position assignment to one is refused by name.
for pair in \
    "assign_own_value|an 'own' variable can only be assigned in a statement"
do
    cf="${pair%%|*}"
    cfmsg="${pair#*|}"
    if "$work/ct-ast" "test/ast/errors/$cf.ct" -o "$work/$cf.c" \
            >"$work/$cf.out" 2>"$work/$cf.err"; then
        bad "batch 28: $cf" "expected a non-zero exit"
    elif grep -q "$cfmsg" "$work/$cf.err"; then
        ok "batch 28 ($cf)"
    else
        bad "batch 28: $cf" "$(cat "$work/$cf.err")"
    fi
done

# Batch 29: each C11 form must be followed by its parenthesized list, and the
# alignment query takes a type name only (`sizeof`'s operand form is not C11).
for pair in \
    "alignas_no_paren|expected '(' after _Alignas" \
    "alignof_operand|_Alignof needs a type in parentheses" \
    "generic_no_paren|expected '(' after _Generic"
do
    cf="${pair%%|*}"
    cfmsg="${pair#*|}"
    if "$work/ct-ast" "test/ast/errors/$cf.ct" -o "$work/$cf.c" \
            >"$work/$cf.out" 2>"$work/$cf.err"; then
        bad "batch 29: $cf" "expected a non-zero exit"
    elif grep -q "$cfmsg" "$work/$cf.err"; then
        ok "batch 29 ($cf)"
    else
        bad "batch 29: $cf" "$(cat "$work/$cf.err")"
    fi
done

# Batch 31: a GNU `__attribute__((…))` is captured verbatim and re-emitted; its
# list must close, and one declaration carries at most one captured group.
for pair in \
    "attribute_unterminated|unterminated __attribute__" \
    "attribute_duplicate|duplicate __attribute__ on one declaration"
do
    cf="${pair%%|*}"
    cfmsg="${pair#*|}"
    if "$work/ct-ast" "test/ast/errors/$cf.ct" -o "$work/$cf.c" \
            >"$work/$cf.out" 2>"$work/$cf.err"; then
        bad "batch 31: $cf" "expected a non-zero exit"
    elif grep -q "$cfmsg" "$work/$cf.err"; then
        ok "batch 31 ($cf)"
    else
        bad "batch 31: $cf" "$(cat "$work/$cf.err")"
    fi
done

# Batch 32: an integer suffix is U at most once and L at most twice; any other
# run is refused with one message.
for cf in integer_suffix_lll integer_suffix_uu
do
    if "$work/ct-ast" "test/ast/errors/$cf.ct" -o "$work/$cf.c" \
            >"$work/$cf.out" 2>"$work/$cf.err"; then
        bad "batch 32: $cf" "expected a non-zero exit"
    elif grep -q "an integer suffix may be U, L or LL" "$work/$cf.err"; then
        ok "batch 32 ($cf)"
    else
        bad "batch 32: $cf" "$(cat "$work/$cf.err")"
    fi
done

# Batch 33: the header-order forms. Each malformed shape has one message.
for pair in \
    "atomic_unterminated|unterminated _Atomic" \
    "attribute_misplaced|an attribute must prefix a declaration" \
    "attribute_duplicate_local|duplicate __attribute__ on one declaration" \
    "alignas_duplicate|duplicate _Alignas on one declaration"
do
    cf="${pair%%|*}"
    cfmsg="${pair#*|}"
    if "$work/ct-ast" "test/ast/errors/$cf.ct" -o "$work/$cf.c" \
            >"$work/$cf.out" 2>"$work/$cf.err"; then
        bad "batch 33: $cf" "expected a non-zero exit"
    elif grep -q "$cfmsg" "$work/$cf.err"; then
        ok "batch 33 ($cf)"
    else
        bad "batch 33: $cf" "$(cat "$work/$cf.err")"
    fi
done

# Batch 37 pins the message text of the twelve negatives that only asserted a
# position, and covers the identifier-length guard (a name longer than the
# token buffer used to be truncated silently).
for pair in \
    "assign_target|assignment target is not assignable" \
    "bitops_assign_target|assignment target is not assignable" \
    "extern_function|an extern declaration cannot define a function" \
    "map_bad_arg|map argument 'free_name' is not allowed" \
    "map_bad_arity|map binding for 'm' takes 0 parameter(s), the trait declares 1" \
    "map_bad_method|'nope' is not a method of trait 'T'" \
    "map_dup|duplicate binding for method 'm'" \
    "map_unknown_arg|map argument 'missing' is not allowed" \
    "map_unknown_trait|map of an unknown trait" \
    "missing_semi|unexpected token" \
    "undeclared_var|use of an undeclared variable" \
    "unknown_trait|impl of an unknown trait" \
    "identifier_too_long|identifier is too long"
do
    cf="${pair%%|*}"
    cfmsg="${pair#*|}"
    if "$work/ct-ast" "test/ast/errors/$cf.ct" -o "$work/$cf.c" \
            >"$work/$cf.out" 2>"$work/$cf.err"; then
        bad "batch 37: $cf" "expected a non-zero exit"
    elif grep -q "$cfmsg" "$work/$cf.err"; then
        ok "batch 37 ($cf)"
    else
        bad "batch 37: $cf" "$(cat "$work/$cf.err")"
    fi
done

# SH-8: a missing impl method must be reported the way L0/L2 report it, and no
# artifact may be left behind (a NULL vtable slot would crash at run time).
if "$work/ct-ast" test/ast/errors/null_vtable_slot.ct -o "$work/mmethod.c" \
        >"$work/mmethod.out" 2>"$work/mmethod.err"; then
    bad "impl completeness" "expected a non-zero exit"
elif grep -q "trait method 'b' is not implemented for struct 'P'" "$work/mmethod.err" \
        && [ ! -f "$work/mmethod.c" ]; then
    ok "impl (every trait method must be implemented)"
else
    bad "impl completeness" "$(cat "$work/mmethod.err")"
fi

# Batch 36 (trait default methods): a cycle among default bodies, an abstract
# method that only `use` leaves missing, and a default body that cannot expand
# for one struct are pinned verbatim. Each fixture is also swept by the
# test/ast/errors loop above.
for pair in \
    "default_cycle|trait 'T' has no non-default method to break the cycle" \
    "abstract_missing|trait method 'write' is not implemented for struct 'S'" \
    "default_bad_field|cannot be expanded for struct S: no field 'fd'"
do
    cf="${pair%%|*}"
    cfmsg="${pair#*|}"
    if "$work/ct-ast" "test/ast/errors/$cf.ct" -o "$work/$cf.c" \
            >"$work/$cf.out" 2>"$work/$cf.err"; then
        bad "batch 36: $cf" "expected a non-zero exit"
    elif grep -q "$cfmsg" "$work/$cf.err"; then
        ok "batch 36 ($cf)"
    else
        bad "batch 36: $cf" "$(cat "$work/$cf.err")"
    fi
done

# SH-11: an rvalue receiver below the statement's expression root has no point to
# hoist to without reordering evaluation, so it is rejected. The position must be
# the node's own line (the lexer sits at EOF during emission), and the `.c` is
# opened before emission, so the failure must not leave a truncated artefact.
cat > "$work/hoist-mid.ct" <<'HOISTEOF'
#include <stdio.h>

trait G { int m(); }
struct P { int v; } use G;

impl G for P {
    int m() { return self->v; }
}

int gi = 0;

struct P mk(void)
{
    struct P p = { .v = 1 };
    return p;
}

int main(void)
{
    int x = 0;
    x = (gi++) + mk().m();
    printf("%d\n", x);
    return 0;
}
HOISTEOF
if "$work/ct-ast" "$work/hoist-mid.ct" -o "$work/hoist-mid.c" \
        >"$work/hoist-mid.out" 2>"$work/hoist-mid.err"; then
    bad "rvalue hoist" "expected a non-zero exit"
elif grep -q "hoist-mid.ct:21:1: error: a method call on a temporary" "$work/hoist-mid.err" \
        && [ ! -f "$work/hoist-mid.c" ]; then
    ok "rvalue hoist (mid-expression receiver rejected at its own line)"
else
    bad "rvalue hoist" "$(cat "$work/hoist-mid.err")"
fi

echo
echo "== output contract =="
# Only a `.h.ct` source publishes a header: a plain `.ct` input writes just the
# `.c`, and a header unit's `.c` never includes its own header (it is a
# standalone type artifact).
if "$work/ct-ast" compile test/ast/02_expr/prog.ct -o "$work/contract.c" \
        >"$work/contract.out" 2>"$work/contract.err" \
   && [ ! -f "$work/contract.h" ]; then
    ok "compile mode: a .ct input emits no header"
else
    bad "output contract" "a plain .ct input emitted a header: $(cat "$work/contract.err")"
fi
cp test/ast/02_expr/prog.ct "$work/contract.h.ct"
if "$work/ct-ast" compile "$work/contract.h.ct" -o "$work/contract2.c" \
        >"$work/contract2.out" 2>"$work/contract2.err" \
   && [ -f "$work/contract2.h" ] \
   && ! grep -q '^#include "contract2.h"' "$work/contract2.c"; then
    ok "compile mode: a .h.ct input emits a header the .c does not include"
else
    bad "output contract" "the .h.ct header is missing, or the .c includes it: $(cat "$work/contract2.err")"
fi

echo
echo "== CLI and identity (10.1) =="
# D44: `-v`/usage derive the program name from argv[0]; the `ct-ast` name stays
# for the development binary, while `ct` and `ctc` are the shipped names.
ln -sf "$work/ct-ast" "$work/ct"
ln -sf "$work/ct-ast" "$work/ctc"
devv="$("$work/ct-ast" -v 2>/dev/null)"
ctv="$("$work/ct" -v 2>/dev/null)"
ctcv="$("$work/ctc" -v 2>/dev/null)"
case "$devv" in
    "ct-ast v"*) ok "identity: the development binary prints 'ct-ast'" ;;
    *) bad "identity dev" "got '$devv'" ;;
esac
case "$ctv" in
    "ct v"*) ok "identity: a binary named 'ct' prints 'ct'" ;;
    *) bad "identity ct" "got '$ctv'" ;;
esac
case "$ctcv" in
    "ctc v"*) ok "identity: a binary named 'ctc' prints 'ctc'" ;;
    *) bad "identity ctc" "got '$ctcv'" ;;
esac

if "$work/ct-ast" --diagnostics=text test/ast/02_expr/prog.ct -o "$work/cli-diag.c" \
        >"$work/cli-diag.out" 2>"$work/cli-diag.err"; then
    ok "compile accepts --diagnostics=text"
else
    bad "--diagnostics=text" "$(cat "$work/cli-diag.err")"
fi
if "$work/ct-ast" --diagnostics=bogus test/ast/02_expr/prog.ct -o "$work/cli-diag2.c" \
        >"$work/cli-diag2.out" 2>"$work/cli-diag2.err"; then
    bad "--diagnostics=bogus" "expected a non-zero exit"
elif grep -q "unknown diagnostics format" "$work/cli-diag2.err"; then
    ok "--diagnostics=bogus is rejected"
else
    bad "--diagnostics=bogus" "wrong diagnostic: $(cat "$work/cli-diag2.err")"
fi

if "$work/ct-ast" -I /tmp test/ast/02_expr/prog.ct -o "$work/cli-i.c" \
        >"$work/cli-i.out" 2>"$work/cli-i.err" \
   && grep -Fq "ctc: warning: -I is ignored by compile mode; imports require 'ct build'" \
        "$work/cli-i.err"; then
    ok "compile accepts -I and says it is ignored (SH-54)"
else
    bad "compile -I" "exit/diagnostic: $(cat "$work/cli-i.err")"
fi

rm -rf "$work/cli-b"
mkdir -p "$work/cli-b"
if "$work/ct-ast" build --emit-c --std=gnu99 test/ast/11_map/prog.ct -o "$work/cli-b" \
        >"$work/cli-b.out" 2>"$work/cli-b.err" \
   && grep -Fq -- "-std=gnu99" "$work/cli-b.out" && grep -Fq -- "'-o' 'a.out'" "$work/cli-b.out"; then
    ok "build suggests the target C standard"
else
    bad "build --std=gnu99" "$(cat "$work/cli-b.err") $(cat "$work/cli-b.out")"
fi
if "$work/ct-ast" --std=c17 test/ast/02_expr/prog.ct -o "$work/cli-std.c" \
        >"$work/cli-std.out" 2>"$work/cli-std.err"; then
    bad "--std=c17" "expected a non-zero exit"
elif grep -q "unknown C standard" "$work/cli-std.err"; then
    ok "--std=c17 is rejected"
else
    bad "--std=c17" "wrong diagnostic: $(cat "$work/cli-std.err")"
fi

# SH-126 B3: pin the printed `--emit-c` line token for token. The module layer
# selects the layer units and include roots; CcCommand owns the order and the
# quoting, and the executed link line goes through the same composition.
if bash test/ast/sh126_cc_stdout.sh "$work/ct-ast" >"$work/ccstdout.out" 2>"$work/ccstdout.err"; then
    ok "SH-126 CcCommand stdout ($(tail -1 "$work/ccstdout.out"))"
else
    bad "SH-126 CcCommand stdout" "$(cat "$work/ccstdout.err" | head -3 | tr '\n' ' ')"
fi

echo
echo "== capacity limits (generated) =="
# S1a-0 C4 / TEST-9: counting caps start at their initial value and grow, so the
# fixtures below assert growth past the old value; only formal limits
# (CAP_LIMIT / TEXT_LIMIT / NODE_LIMIT, OOM) and depth / error-recovery guards
# stay negative. Everything is generated (a 4097-line file is not worth
# checking in); the growth cases compile, the negative cases pin the message.
cap_check() {
    cap_name="$1"
    cap_msg="$2"
    cap_file="$3"
    if "$work/ct-ast" "$cap_file" -o "$work/cap-$cap_name.c" \
            >"$work/cap-$cap_name.out" 2>"$work/cap-$cap_name.err"; then
        bad "cap $cap_name" "expected a non-zero exit"
    elif grep -q "$cap_msg" "$work/cap-$cap_name.err"; then
        ok "cap $cap_name"
    else
        bad "cap $cap_name" "$(cat "$work/cap-$cap_name.err")"
    fi
}
# S1a-0 C1: the counting caps grow on demand, so the old "one past the cap"
# fixture must now compile instead of reporting. A fixed cap is only kept for
# the D-class depth guards (see `cap scopes` / `cap closure_bind` below).
cap_grows() {
    cap_name="$1"
    cap_file="$2"
    if "$work/ct-ast" "$cap_file" -o "$work/cap-$cap_name.c" \
            >"$work/cap-$cap_name.out" 2>"$work/cap-$cap_name.err"; then
        ok "cap $cap_name (grows past the initial capacity)"
    else
        bad "cap $cap_name (grows past the initial capacity)" \
            "$(cat "$work/cap-$cap_name.err")"
    fi
}
{
    printf 'int f(int a0'
    i=1
    while [ "$i" -lt 17 ]; do printf ', int a%d' "$i"; i=$((i + 1)); done
    printf ');\nint main(void) { return 0; }\n'
} >"$work/cap_params.ct"
cap_grows params "$work/cap_params.ct"
{
    printf 'trait T {\n'
    i=0
    while [ "$i" -lt 65 ]; do printf '    int m%d();\n' "$i"; i=$((i + 1)); done
    printf '}\nint main(void) { return 0; }\n'
} >"$work/cap_methods.ct"
cap_grows methods "$work/cap_methods.ct"
{
    i=0
    while [ "$i" -lt 1200 ]; do printf 'int f%d(void) { return 0; }\n' "$i"; i=$((i + 1)); done
    printf 'int main(void) { return 0; }\n'
} >"$work/cap_funcs.ct"
if "$work/ct-ast" "$work/cap_funcs.ct" -o "$work/cap-funcs.c" \
        >"$work/cap-funcs.out" 2>"$work/cap-funcs.err"; then
    ok "cap funcs (1200 functions grow past the initial 512)"
else
    bad "cap funcs (1200 functions grow past the initial 512)" "$(cat "$work/cap-funcs.err")"
fi
# The initial table is 512 rows but the budget now grows on demand (SH-109);
# the safety valve is CAP_LIMIT (65536). The old 512 hard-fail is gone.
{
    i=0
    while [ "$i" -lt 511 ]; do printf 'int f%d(void) { return 0; }\n' "$i"; i=$((i + 1)); done
    printf 'int main(void) { return 0; }\n'
} >"$work/cap_funcs_max.ct"
if "$work/ct-ast" "$work/cap_funcs_max.ct" -o "$work/cap-funcs-max.c" \
        >"$work/cap-funcs-max.out" 2>"$work/cap-funcs-max.err"; then
    ok "cap funcs (512 accepted)"
else
    bad "cap funcs (512 accepted)" "$(cat "$work/cap-funcs-max.err")"
fi
{
    printf 'int main(void)\n'
    i=0
    while [ "$i" -lt 257 ]; do printf '{'; i=$((i + 1)); done
    printf '\nreturn 0;\n'
    i=0
    while [ "$i" -lt 257 ]; do printf '}'; i=$((i + 1)); done
    printf '\n}\n'
} >"$work/cap_scopes.ct"
# MAX_SCOPE's symbol stack is dynamic, but 257 nested blocks hit the parser's
# recursive-descent depth guard first (D class; 360 blocks overflow the C stack,
# so the guard is correct and stays). The message is pinned so the guard cannot
# silently disappear.
cap_check scopes "blocks are nested too deeply" "$work/cap_scopes.ct"
{
    printf 'int main(void) {\n'
    i=0
    while [ "$i" -lt 4097 ]; do printf '    int v%d = 0;\n' "$i"; i=$((i + 1)); done
    printf '    return 0;\n}\n'
} >"$work/cap_vars.ct"
cap_grows vars "$work/cap_vars.ct"
{
    printf 'struct Big {\n'
    i=0
    while [ "$i" -lt 65 ]; do printf '    int f%d;\n' "$i"; i=$((i + 1)); done
    printf '};\nint main(void) { return 0; }\n'
} >"$work/cap_fields.ct"
cap_grows fields "$work/cap_fields.ct"
{
    i=0
    while [ "$i" -lt 129 ]; do printf 'struct S%d { int x; };\n' "$i"; i=$((i + 1)); done
    printf 'int main(void) { return 0; }\n'
} >"$work/cap_structs.ct"
cap_grows structs "$work/cap_structs.ct"
# R09 / S1a-0 C1: the closure table grows; the emitter's per-frame binding
# table is still a fixed 64 (its own slice), so one frame keeps failing loudly.
{
    i=0
    while [ "$i" -lt 65 ]; do
        printf 'int c%d(void)\n{\n    int n = 1;\n    int (*c)(void) = () => n;\n    return c();\n}\n' "$i"
        i=$((i + 1))
    done
    printf 'int main(void) { return c64(); }\n'
} >"$work/cap_closures.ct"
cap_grows closures "$work/cap_closures.ct"
{
    printf 'int main(void)\n{\n    int n = 1;\n'
    i=0
    while [ "$i" -lt 65 ]; do
        printf '    int (*c%d)(int) = (int x) => x + n;\n' "$i"
        i=$((i + 1))
    done
    printf '    return c0(0);\n}\n'
} >"$work/cap_closure_bind.ct"
cap_check closure_bind "too many closure bindings in one frame" "$work/cap_closure_bind.ct"
{
    printf 'int main(void)\n{\n    int n = 1;\n'
    i=0
    while [ "$i" -lt 16 ]; do
        printf '    int (*c%d)(int) = (int x) => {\n' "$i"
        i=$((i + 1))
    done
    printf '    int (*c16)(int) = (int x) => x + n;\n'
    i=15
    while [ "$i" -ge 0 ]; do
        printf '    };\n'
        i=$((i - 1))
    done
    printf '    return 0;\n}\n'
} >"$work/cap_closure_nest.ct"
cap_check closure_nest "a closure is nested too deeply (limit 16)" "$work/cap_closure_nest.ct"

# TEST-25: the distinct-call table (`io_names[4096]`) had no boundary fixture.
# One generated file with 4096 different callees must pass; one more must fail
# loudly, naming the unit and the limit instead of the old bare "too many
# distinct calls". Declarations are enough: the table counts source names, not
# resolved bodies, so the fixture stays cheap to compile. The capacity doubled
# in v1-PH-2 S5 (the pattern scratch's DNF/guard helpers) and again in R6-DOD
# (the `->sup->` entry-ization adds ~62 callees); the boundary moves with it so
# the negative still exercises the real edge.
gen_io_names() {
    cap_n="$1"
    cap_out="$2"
    {
        i=0
        while [ "$i" -lt "$cap_n" ]; do printf 'int f%d(void);\n' "$i"; i=$((i + 1)); done
        printf 'int main(void)\n{\n'
        i=0
        while [ "$i" -lt "$cap_n" ]; do printf '    f%d();\n' "$i"; i=$((i + 1)); done
        printf '    return 0;\n}\n'
    } >"$cap_out"
}
gen_io_names 4096 "$work/cap_io_names_max.ct"
if "$work/ct-ast" "$work/cap_io_names_max.ct" -o "$work/cap-io-names-max.c" \
        >"$work/cap-io-names-max.out" 2>"$work/cap-io-names-max.err"; then
    ok "cap io_names (4096 distinct calls accepted)"
else
    bad "cap io_names (4096 distinct calls accepted)" "$(cat "$work/cap-io-names-max.err")"
fi
gen_io_names 4097 "$work/cap_io_names.ct"
cap_check io_names "too many distinct calls in unit 'cap_io_names.ct' (limit 4096)" "$work/cap_io_names.ct"

# A struct whose body opens on the line after its name makes the parser look
# ahead across a newline. The lookahead has to restore the lexer's line state
# with the cursor, or every later diagnostic in the file shifts by one; the
# duplicate member on line 4 is the witness.
{
    printf 'struct Foo\n{\n    int a;\n    int a;\n};\nint main(void) { return 0; }\n'
} >"$work/lahead.ct"
if "$work/ct-ast" "$work/lahead.ct" -o "$work/lahead.c" \
        >"$work/lahead.out" 2>"$work/lahead.err"; then
    bad "struct lookahead line" "expected a non-zero exit"
elif grep -q ":4:1: error: duplicate member 'a'" "$work/lahead.err"; then
    ok "struct lookahead restores the line state"
else
    bad "struct lookahead line" "wrong line: $(cat "$work/lahead.err")"
fi

# A multi-line brace initializer is scanned raw (ps_init_raw); it must still
# advance the lexer's line state, or every later diagnostic reports earlier
# lines. The witness is the duplicate member on line 8.
{
    printf 'int g[] = {\n    1,\n    2,\n    3\n};\nstruct Foo {\n    int a;\n    int a;\n};\nint main(void) { return 0; }\n'
} >"$work/initline.ct"
if "$work/ct-ast" "$work/initline.ct" -o "$work/initline.c" \
        >"$work/initline.out" 2>"$work/initline.err"; then
    bad "raw initializer line" "expected a non-zero exit"
elif grep -q ":8:1: error: duplicate member 'a'" "$work/initline.err"; then
    ok "raw initializer advances the line state"
else
    bad "raw initializer line" "wrong line: $(cat "$work/initline.err")"
fi

# The remaining driver branches (Phase 9 review §3.2-1): help, missing
# option arguments, unknown options, an unreadable input, an unwritable
# output, `import` in compile mode and a build without `-o`.
if "$work/ct-ast" -h >"$work/cli-h.out" 2>"$work/cli-h.err" \
   && grep -q '^usage: ' "$work/cli-h.out" \
   && grep -q ' get <' "$work/cli-h.out" \
   && grep -q ' install$' "$work/cli-h.out"; then
    ok "-h lists usage and the get/install subcommands"
else
    bad "-h" "$(cat "$work/cli-h.out") $(cat "$work/cli-h.err")"
fi
if "$work/ct-ast" >"$work/cli-none.out" 2>"$work/cli-none.err"; then
    bad "compile with no input" "expected a non-zero exit"
elif grep -q '^usage: ' "$work/cli-none.err"; then
    ok "compile with no input prints usage"
else
    bad "compile with no input" "wrong diagnostic: $(cat "$work/cli-none.err")"
fi
if "$work/ct-ast" test/ast/02_expr/prog.ct test/ast/02_expr/prog.ct \
        -o "$work/cli-two.c" >"$work/cli-two.out" 2>"$work/cli-two.err"; then
    bad "compile with two inputs" "expected a non-zero exit"
elif grep -q "compile mode takes one input" "$work/cli-two.err"; then
    ok "compile mode refuses a second input"
else
    bad "compile with two inputs" "wrong diagnostic: $(cat "$work/cli-two.err")"
fi
if "$work/ct-ast" -o >"$work/cli-o.out" 2>"$work/cli-o.err"; then
    bad "-o needs an argument" "expected a non-zero exit"
elif grep -q -- "-o needs an argument" "$work/cli-o.err"; then
    ok "-o without an argument is rejected"
else
    bad "-o needs an argument" "wrong diagnostic: $(cat "$work/cli-o.err")"
fi
if "$work/ct-ast" -I >"$work/cli-iarg.out" 2>"$work/cli-iarg.err"; then
    bad "-I needs an argument" "expected a non-zero exit"
elif grep -q -- "-I needs an argument" "$work/cli-iarg.err"; then
    ok "-I without an argument is rejected"
else
    bad "-I needs an argument" "wrong diagnostic: $(cat "$work/cli-iarg.err")"
fi
if "$work/ct-ast" build --emit-c test/ast/02_expr/prog.ct --ns-root \
        >"$work/cli-ns.out" 2>"$work/cli-ns.err"; then
    bad "--ns-root needs an argument" "expected a non-zero exit"
elif grep -q -- "--ns-root needs an argument" "$work/cli-ns.err"; then
    ok "build: --ns-root without an argument is rejected"
else
    bad "--ns-root needs an argument" "wrong diagnostic: $(cat "$work/cli-ns.err")"
fi
if "$work/ct-ast" --bogus test/ast/02_expr/prog.ct -o "$work/cli-u.c" \
        >"$work/cli-u.out" 2>"$work/cli-u.err"; then
    bad "unknown option" "expected a non-zero exit"
elif grep -q "unknown option '--bogus'" "$work/cli-u.err"; then
    ok "an unknown option is rejected"
else
    bad "unknown option" "wrong diagnostic: $(cat "$work/cli-u.err")"
fi
if "$work/ct-ast" "$work/no-such.ct" -o "$work/cli-co.c" \
        >"$work/cli-co.out" 2>"$work/cli-co.err"; then
    bad "cannot open input" "expected a non-zero exit"
elif grep -q "cannot open the input file" "$work/cli-co.err"; then
    ok "an unreadable input is reported"
else
    bad "cannot open input" "wrong diagnostic: $(cat "$work/cli-co.err")"
fi
if "$work/ct-ast" test/ast/02_expr/prog.ct -o "$work" \
        >"$work/cli-cw.out" 2>"$work/cli-cw.err"; then
    bad "cannot write output" "expected a non-zero exit"
elif grep -q "cannot write" "$work/cli-cw.err"; then
    ok "an unwritable output is reported"
else
    bad "cannot write output" "wrong diagnostic: $(cat "$work/cli-cw.err")"
fi
if "$work/ct-ast" test/modules/inc/main.ct -o "$work/cli-im.c" \
        >"$work/cli-im.out" 2>"$work/cli-im.err"; then
    bad "import in compile mode" "expected a non-zero exit"
elif grep -Fq "'import' requires multi-file mode: use 'ct build'" "$work/cli-im.err" \
        && ! grep -Fq "ct check is single-unit" "$work/cli-im.err"; then
    ok "compile mode rejects 'import' and names the way out (SH-55)"
else
    bad "import in compile mode" "wrong diagnostic: $(cat "$work/cli-im.err")"
fi
if "$work/ct-ast" build --emit-c test/modules/split/main.ct \
        >"$work/cli-bo.out" 2>"$work/cli-bo.err"; then
    bad "build without -o" "expected a non-zero exit"
elif grep -q "build needs -o" "$work/cli-bo.err"; then
    ok "build without -o is rejected"
else
    bad "build without -o" "wrong diagnostic: $(cat "$work/cli-bo.err")"
fi
if "$work/ct-ast" build --emit-c -o >"$work/cli-boa.out" 2>"$work/cli-boa.err"; then
    bad "build: -o needs an argument" "expected a non-zero exit"
elif grep -q -- "-o needs an argument" "$work/cli-boa.err"; then
    ok "build: -o without an argument is rejected"
else
    bad "build: -o needs an argument" "wrong diagnostic: $(cat "$work/cli-boa.err")"
fi
if "$work/ct-ast" build --emit-c -I >"$work/cli-bia.out" 2>"$work/cli-bia.err"; then
    bad "build: -I needs an argument" "expected a non-zero exit"
elif grep -q -- "-I needs an argument" "$work/cli-bia.err"; then
    ok "build: -I without an argument is rejected"
else
    bad "build: -I needs an argument" "wrong diagnostic: $(cat "$work/cli-bia.err")"
fi
if "$work/ct-ast" build --emit-c --std=c17 test/ast/02_expr/prog.ct -o "$work/cli-bdir" \
        >"$work/cli-bstd.out" 2>"$work/cli-bstd.err"; then
    bad "build: --std=c17" "expected a non-zero exit"
elif grep -q "unknown C standard 'c17'" "$work/cli-bstd.err"; then
    ok "build: an unknown --std is rejected"
else
    bad "build: --std=c17" "wrong diagnostic: $(cat "$work/cli-bstd.err")"
fi
if "$work/ct-ast" build --emit-c --bogus test/ast/02_expr/prog.ct -o "$work/cli-bdir" \
        >"$work/cli-bu.out" 2>"$work/cli-bu.err"; then
    bad "build: unknown option" "expected a non-zero exit"
elif grep -q "unknown option '--bogus'" "$work/cli-bu.err"; then
    ok "build: an unknown option is rejected"
else
    bad "build: unknown option" "wrong diagnostic: $(cat "$work/cli-bu.err")"
fi
mkdir -p "$work/cli-bdir"
if "$work/ct-ast" build --emit-c -o "$work/cli-bdir" >"$work/cli-bnone.out" 2>"$work/cli-bnone.err"; then
    bad "build: no input" "expected a non-zero exit"
elif grep -q "usage: .* build " "$work/cli-bnone.err"; then
    ok "build: no input prints usage"
else
    bad "build: no input" "wrong diagnostic: $(cat "$work/cli-bnone.err")"
fi
bargs="-I /tmp"
i=0
while [ "$i" -lt 17 ]; do bargs="$bargs -I /tmp"; i=$((i + 1)); done
if "$work/ct-ast" build --emit-c $bargs test/ast/02_expr/prog.ct -o "$work/cli-bdir" \
        >"$work/cli-binc.out" 2>"$work/cli-binc.err"; then
    ok "build: 17 -I roots are accepted"
else
    bad "build: 17 -I roots" "expected success: $(cat "$work/cli-binc.err")"
fi
bargs=""
i=0
while [ "$i" -lt 65 ]; do bargs="$bargs test/ast/02_expr/prog.ct"; i=$((i + 1)); done
if "$work/ct-ast" build --emit-c $bargs -o "$work/cli-bdir" \
        >"$work/cli-bin.out" 2>"$work/cli-bin.err"; then
    ok "build: 65 inputs are accepted"
else
    bad "build: 65 inputs" "expected success: $(cat "$work/cli-bin.err")"
fi

echo
echo "== one-step build (17.6) =="
# The default form emits the C into .ctbuild/ (or --outdir) and then runs the
# local cc; --emit-c keeps the old emit-only shape and must not spawn a compiler.
rm -rf "$work/cli-one"
mkdir -p "$work/cli-one"
if ( cd "$work/cli-one" && "$work/ct-ast" build "$root/test/ast/02_expr/prog.ct" -o prog ) \
        >"$work/cli-one.out" 2>"$work/cli-one.err" \
   && [ -f "$work/cli-one/.ctbuild/prog.c" ] && [ -x "$work/cli-one/prog" ] \
   && grep -q "prog.c" "$work/cli-one.out" \
   && "$work/cli-one/prog" >"$work/cli-one.stdout" 2>&1 \
   && cmp -s "$work/cli-one.stdout" test/ast/02_expr/prog.expected.out; then
    ok "build: the default form emits C into .ctbuild/ and produces a runnable binary"
else
    bad "build one-step" "$(cat "$work/cli-one.err" "$work/cli-one.stdout" 2>/dev/null)"
fi

rm -rf "$work/cli-oneout"
mkdir -p "$work/cli-oneout"
if ( cd "$work/cli-oneout" && "$work/ct-ast" build "$root/test/ast/02_expr/prog.ct" \
        --outdir gen -o prog ) >"$work/cli-oneout.out" 2>"$work/cli-oneout.err" \
   && [ -f "$work/cli-oneout/gen/prog.c" ] && [ -x "$work/cli-oneout/prog" ] \
   && "$work/cli-oneout/prog" >"$work/cli-oneout.stdout" 2>&1 \
   && cmp -s "$work/cli-oneout.stdout" test/ast/02_expr/prog.expected.out; then
    ok "build: --outdir keeps the C, -o names the binary"
else
    bad "build --outdir" "$(cat "$work/cli-oneout.err" "$work/cli-oneout.stdout" 2>/dev/null)"
fi

# CC pointing at a script that fails and leaves a marker: --emit-c must never
# call it, so a marker means the old contract (zero subprocesses) broke.
printf '#!/bin/sh\n: >"${FAKE_CC_MARK}"\nexit 1\n' >"$work/cli-fakecc"
chmod +x "$work/cli-fakecc"
rm -rf "$work/cli-emitc"
mkdir -p "$work/cli-emitc"
if CC="$work/cli-fakecc" FAKE_CC_MARK="$work/cli-emitc/mark" \
   "$work/ct-ast" build --emit-c test/ast/02_expr/prog.ct -o "$work/cli-emitc" \
        >"$work/cli-emitc.out" 2>"$work/cli-emitc.err" \
   && [ ! -e "$work/cli-emitc/mark" ] && [ -f "$work/cli-emitc/prog.c" ] \
   && grep -Fq -- "-std=c99" "$work/cli-emitc.out" && grep -Fq -- "'-o' 'a.out'" "$work/cli-emitc.out"; then
    ok "--emit-c emits only C and never invokes the compiler"
else
    bad "--emit-c no cc" "$(cat "$work/cli-emitc.err" "$work/cli-emitc.out")"
fi

rm -rf "$work/cli-badcc"
mkdir -p "$work/cli-badcc"
if ( cd "$work/cli-badcc" && "$work/ct-ast" build "$root/test/ast/02_expr/prog.ct" \
        -o prog --cc /nope/cc ) >"$work/cli-badcc.out" 2>"$work/cli-badcc.err"; then
    bad "build --cc missing" "expected a non-zero exit"
elif grep -q "cannot run '/nope/cc'" "$work/cli-badcc.err"; then
    ok "build: an unusable --cc is reported as 'cannot run'"
else
    bad "build --cc missing" "wrong diagnostic: $(cat "$work/cli-badcc.err")"
fi

# --cflags / --ldflags are pass-through: they land on the composed line, and a
# program that needs the math library still links.
{
    printf '#include <math.h>\n#include <stdio.h>\n\nint main(void)\n{\n'
    printf '    printf("%%.0f\\n", sqrt(4.0));\n    return 0;\n}\n'
} >"$work/cli-sqrt.ct"
rm -rf "$work/cli-flags"
mkdir -p "$work/cli-flags"
if ( cd "$work/cli-flags" && "$work/ct-ast" build "$work/cli-sqrt.ct" -o prog \
        --cflags "-O2 -Wall" --ldflags "-lm" ) >"$work/cli-flags.out" 2>"$work/cli-flags.err" \
   && grep -q -- "-O2" "$work/cli-flags.out" && grep -q -- "-Wall" "$work/cli-flags.out" \
   && grep -q -- "-lm" "$work/cli-flags.out" \
   && "$work/cli-flags/prog" >"$work/cli-flags.stdout" 2>&1 \
   && [ "$(cat "$work/cli-flags.stdout")" = "2" ]; then
    ok "build: --cflags / --ldflags pass through to the compiler"
else
    bad "build --cflags/--ldflags" "$(cat "$work/cli-flags.err" "$work/cli-flags.stdout" 2>/dev/null)"
fi

echo
echo "== semantic diagnostics (10.2) =="
# The module fixtures are staged like check-archive does: the compiler runs on
# `prog.ct` in a scratch directory, so the recorded path matches the goldens.
sem="$work/sem"
for c in dup_struct dup_trait; do
    rm -rf "$sem-$c"
    mkdir -p "$sem-$c"
    cp "test/modules/$c/prog.ct" "$sem-$c/"
    if ( cd "$sem-$c" && "$work/ct-ast" prog.ct -o prog.c ) >"$sem-$c.out" 2>"$sem-$c.err"; then
        bad "$c" "expected a non-zero exit"
    elif ! cmp -s "$sem-$c.err" "test/modules/$c/expected.stderr"; then
        bad "$c" "stderr differs from expected.stderr: $(cat "$sem-$c.err")"
    elif [ -f "$sem-$c/prog.c" ] || [ -f "$sem-$c/prog.h" ]; then
        bad "$c" "artifacts survived a failed compile"
    else
        ok "$c (L2-identical diagnostic, no artifacts)"
    fi
done

rm -rf "$sem-sig"
mkdir -p "$sem-sig"
cp test/modules/sig_mismatch/prog.ct "$sem-sig/"
if ( cd "$sem-sig" && "$work/ct-ast" prog.ct -o prog.c ) >"$sem-sig.out" 2>"$sem-sig.err" \
   && cmp -s "$sem-sig.err" test/modules/sig_mismatch/expected.stderr \
   && "$CC" "$sem-sig/prog.c" -o "$sem-sig.bin" 2>"$sem-sig.cc" \
   && "$sem-sig.bin" >"$sem-sig.stdout" 2>&1 \
   && cmp -s "$sem-sig.stdout" test/modules/sig_mismatch/expected.out; then
    ok "sig_mismatch (warning matches L2, the program runs)"
else
    bad "sig_mismatch" "$(cat "$sem-sig.err" "$sem-sig.stdout" 2>/dev/null)"
fi

# LANG-25: JSON records carry a shared `"code"` field. The archived L2 oracle
# predates it, so compare everything *except* that one additive field and
# assert the code separately; the message/fields stay byte-identical to L2.
strip_json_codes() {
    sed -E 's/"code":"[EW]-[A-Z]+-[0-9]{3}",//g' "$1"
}

rm -rf "$sem-json"
mkdir -p "$sem-json"
cp test/modules/sig_mismatch_json/prog.ct "$sem-json/"
if ( cd "$sem-json" && "$work/ct-ast" --diagnostics=json prog.ct -o prog.c ) \
        >"$sem-json.out" 2>"$sem-json.err" \
   && strip_json_codes "$sem-json.out" >"$sem-json.norm" \
   && cmp -s "$sem-json.norm" test/modules/sig_mismatch_json/expected.stdout \
   && grep -q '"code":"W-TRAIT-002"' "$sem-json.out"; then
    ok "sig_mismatch_json (JSON fields match L2; LANG-25 code present)"
else
    bad "sig_mismatch_json" "stdout differs: $(cat "$sem-json.out")"
fi

echo
echo "== call-site arity (19.1) =="
# A resolved signature owns the argument count: a function call and a trait
# method call are compared, while a function-pointer call, a C library name,
# a `map` recipe and a static type host stay unknown and pass. A mismatch is a
# warning in compile mode (D19-4 keeps `ct compile` / `ct build` exit codes
# unchanged); `ct check` (19.4) raises the same record to an error.
cat > "$work/arity_fn.ct" <<'AFEOF'
int add(int a, int b) { return a + b; }

int main(void)
{
    return add(1);
}
AFEOF
if "$work/ct-ast" "$work/arity_fn.ct" -o "$work/arity_fn.c" \
        >"$work/arity_fn.out" 2>"$work/arity_fn.err" \
   && grep -q "warning: arity mismatch: 'add' takes 2 argument(s), 1 given" "$work/arity_fn.err"; then
    ok "arity: a function call with a missing argument warns"
else
    bad "arity: function call" "$(cat "$work/arity_fn.err")"
fi

cat > "$work/arity_m.ct" <<'AMEOF'
trait Shape {
    int area(int scale);
}

struct Sq { int side; } use Shape;

impl Shape for Sq {
    int area(int scale) { return self->side * scale; }
}

int main(void)
{
    struct Sq s;
    s.side = 2;
    return s.area();
}
AMEOF
if "$work/ct-ast" "$work/arity_m.ct" -o "$work/arity_m.c" \
        >"$work/arity_m.out" 2>"$work/arity_m.err" \
   && grep -q "warning: arity mismatch: 'area' takes 1 argument(s), 0 given" "$work/arity_m.err"; then
    ok "arity: a trait method call with a missing argument warns"
else
    bad "arity: trait method" "$(cat "$work/arity_m.err")"
fi

cat > "$work/arity_ok.ct" <<'AKEOF'
int add(int a, int b) { return a + b; }
int total(int n, ...) { return n; }

int main(void)
{
    int (*p)(int, int) = add;
    return add(1, 2) + total(1, 2, 3) + p(4, 5);
}
AKEOF
if "$work/ct-ast" "$work/arity_ok.ct" -o "$work/arity_ok.c" \
        >"$work/arity_ok.out" 2>"$work/arity_ok.err" \
   && [ ! -s "$work/arity_ok.err" ]; then
    ok "arity: an exact call, a variadic tail and a function pointer stay quiet"
else
    bad "arity: known-good calls" "$(cat "$work/arity_ok.err")"
fi

echo
echo "== argument types (19.2) =="
# Coarse compatibility against the resolved signature: a struct pointer whose
# tag provably differs is reported, while numeric conversions, qualifiers,
# `void *`, arrays (decay), casts, string literals and interface formals all
# stay unknown and pass. Warning severity like 19.1 (D19-4).
cat > "$work/atype_fn.ct" <<'TFEOF'
struct P { int x; }
struct Q { int y; }
void setp(struct P *p) { p->x = 1; }

int main(void)
{
    struct Q q;
    setp(&q);
    return 0;
}
TFEOF
if "$work/ct-ast" "$work/atype_fn.ct" -o "$work/atype_fn.c" \
        >"$work/atype_fn.out" 2>"$work/atype_fn.err" \
   && grep -q "warning: type mismatch: 'setp' argument 1: expected 'struct P \*', got 'struct Q \*'" "$work/atype_fn.err"; then
    ok "argtype: a function call with a wrong struct pointer warns"
else
    bad "argtype: function call" "$(cat "$work/atype_fn.err")"
fi

cat > "$work/atype_m.ct" <<'TMEOF'
struct P { int x; }
struct Q { int y; }
trait Sink { void put(struct P *p); }
struct S { int v; } use Sink;
impl Sink for S { void put(struct P *p) { p->x = self->v; } }

int main(void)
{
    struct S s;
    struct Q q;
    s.put(&q);
    return 0;
}
TMEOF
if "$work/ct-ast" "$work/atype_m.ct" -o "$work/atype_m.c" \
        >"$work/atype_m.out" 2>"$work/atype_m.err" \
   && grep -q "warning: type mismatch: 'put' argument 1: expected 'struct P \*', got 'struct Q \*'" "$work/atype_m.err"; then
    ok "argtype: a trait method call with a wrong struct pointer warns"
else
    bad "argtype: trait method" "$(cat "$work/atype_m.err")"
fi

cat > "$work/atype_ok.ct" <<'TOEOF'
struct P { int x; }
trait Shape { int area(int scale); }
struct Sq { int side; } use Shape;
impl Shape for Sq { int area(int scale) { return self->side * scale; } }
void setp(struct P *p) { p->x = 1; }
void setl(long n) { (void)n; }
void setc(const char *s) { (void)s; }
void setv(void *p) { (void)p; }
int show(struct Shape_iface *s) { return s->area(2); }

int main(void)
{
    struct P p;
    struct Sq sq;
    char buf[8];
    char *s;
    int i;
    s = buf;
    i = 2;
    sq.side = 1;
    setp(&p);
    setl(i);
    setc(s);
    setc(buf);
    setc("lit");
    setv(s);
    setv(&p);
    setl((long)i);
    return show(&sq);
}
TOEOF
if "$work/ct-ast" "$work/atype_ok.ct" -o "$work/atype_ok.c" \
        >"$work/atype_ok.out" 2>"$work/atype_ok.err" \
   && [ ! -s "$work/atype_ok.err" ]; then
    ok "argtype: conversions, void *, arrays, casts, literals and interface formals stay quiet"
else
    bad "argtype: known-good calls" "$(cat "$work/atype_ok.err")"
fi

echo
echo "== trait-method ambiguity and cross-unit signatures (19.3) =="
# SH-46: a bare call two traits of the receiver both declare keeps the first
# match in `use` order (the spec pins that resolution) and now names both
# traits in a warning. A method only one trait declares and a call through an
# interface variable are unambiguous and stay quiet. Warning severity (D19-4).
cat > "$work/amb.ct" <<'AMBEOF'
trait A { void f(); }
trait B { void f(); }
struct S { int n; } use A, B;
impl A for S { void f() {} }
impl B for S { void f() {} }

int main(void)
{
    struct S s;
    s.n = 1;
    s.f();
    return 0;
}
AMBEOF
if "$work/ct-ast" "$work/amb.ct" -o "$work/amb.c" \
        >"$work/amb.out" 2>"$work/amb.err" \
   && grep -q "warning: ambiguous method: 'f' declared by 'A' and 'B'; 'A' is used" "$work/amb.err"; then
    ok "ambiguity: a bare call two traits declare warns and names both"
else
    bad "ambiguity: two-trait bare call" "$(cat "$work/amb.err")"
fi

cat > "$work/amb_ok.ct" <<'AOEOF'
trait A { void f(); void only_a(); }
trait B { void f(); void only_b(); }
struct S { int n; } use A, B;
impl A for S { void f() {} void only_a() {} }
impl B for S { void f() {} void only_b() {} }
int show(struct A_iface *a) { a->f(); return 0; }

int main(void)
{
    struct S s;
    s.n = 1;
    s.only_a();
    s.only_b();
    return show(&s);
}
AOEOF
if "$work/ct-ast" "$work/amb_ok.ct" -o "$work/amb_ok.c" \
        >"$work/amb_ok.out" 2>"$work/amb_ok.err" \
   && [ ! -s "$work/amb_ok.err" ]; then
    ok "ambiguity: single-trait methods and interface dispatch stay quiet"
else
    bad "ambiguity: known-good calls" "$(cat "$work/amb_ok.err")"
fi

# Cross-unit signature drift: an imported unit's exported trait signature is
# checked against the local impl beyond the return type and the parameter
# count -- the parameter types themselves, with the coarse 19.2 rules. The
# mismatch here is one cc would reject on the vtable initialiser; the matching
# impl stays quiet.
mkdir -p "$work/xu"
cat > "$work/xu/W.h.ct" <<'XWEOF'
namespace xu;
pub trait W { int put(int v); }
XWEOF
# the entry sits outside the namespace directory: the namespace check anchors
# at the entry's root, and $work/xu must stay the namespace's own directory
cat > "$work/xu_main.ct" <<'XMEOF'
import xu::W;
struct P { int n; } use W;
impl W for P { int put(struct P *v) { (void)v; return 0; } }

int main(void)
{
    struct P p;
    p.n = 1;
    return p.put(1);
}
XMEOF
mkdir -p "$work/xu-out"
if "$work/ct-ast" build --emit-c -I "$work" "$work/xu_main.ct" -o "$work/xu-out" \
        >"$work/xu.out" 2>"$work/xu.err"; then
    bad "cross-unit: impl drift" "expected a hard error; got success"
elif grep -q "error: signature mismatch: 'put' in impl of 'xu_W' for 'P': parameter 1 type 'struct P \*' does not match the trait's 'int'" "$work/xu.err"; then
    ok "cross-unit: a local impl drifting from an imported trait's parameter type is a hard error"
else
    bad "cross-unit: impl drift" "$(cat "$work/xu.err")"
fi

cat > "$work/xu_main.ct" <<'XOEOF'
import xu::W;
struct P { int n; } use W;
impl W for P { int put(int v) { return v + self->n; } }

int main(void)
{
    struct P p;
    p.n = 1;
    return p.put(1);
}
XOEOF
rm -rf "$work/xu-out"
mkdir -p "$work/xu-out"
if "$work/ct-ast" build --emit-c -I "$work" "$work/xu_main.ct" -o "$work/xu-out" \
        >"$work/xu_ok.out" 2>"$work/xu_ok.err" \
   && [ ! -s "$work/xu_ok.err" ]; then
    ok "cross-unit: a matching impl of an imported trait stays quiet"
else
    bad "cross-unit: known-good impl" "$(cat "$work/xu_ok.err")"
fi

echo
echo "== memory: auto-drop and leak warnings (10.3) =="
# AutoDrop releases every `own` object at its scope exit, in reverse order; the
# three negative fixtures pin the layout / Drop / scope diagnostics. Every
# warning is byte-diffed against L2's, since D39 keeps diagnostics identical.
mem="$work/mem"
for c in autodrop autodrop_layout autodrop_nodrop autodrop_scope; do
    rm -rf "$mem-$c"
    mkdir -p "$mem-$c"
    cp "test/modules/$c/prog.ct" "$mem-$c/"
    args=$(cat "test/modules/$c/compile.args")
    if ( cd "$mem-$c" && "$work/ct-ast" $args ) \
            >"$mem-$c.out" 2>"$mem-$c.err"; then
        if [ -f "test/modules/$c/expected.err" ]; then
            bad "$c" "expected a non-zero exit"
        elif "$CC" -Wall -Wextra -std=c99 "$mem-$c/prog.c" -o "$mem-$c.bin" \
                2>"$mem-$c.cc" \
             && "$mem-$c.bin" >"$mem-$c.stdout" 2>&1 \
             && cmp -s "$mem-$c.stdout" "test/modules/$c/expected.out"; then
            ok "$c (auto-drop releases at scope exit)"
        else
            bad "$c" "$(cat "$mem-$c.cc" "$mem-$c.stdout" 2>/dev/null | head -5)"
        fi
    elif [ -f "test/modules/$c/expected.err" ] \
         && cmp -s "$mem-$c.err" "test/modules/$c/expected.err"; then
        ok "$c (L2-identical diagnostic)"
    else
        bad "$c" "unexpected result: $(cat "$mem-$c.err")"
    fi
done

# SH-33: an `own` object is released on the `return` path, before the value
# leaves. In the 61 fixture every return in `pick` / `pick2` is directly
# preceded by its release, and the pointer is nulled afterwards; a release
# emitted after the return (the defect) fails the first check, because the
# preceding line is then no longer the release.
"$work/ct-ast" test/ast/61_autodrop_return/prog.ct -o "$work/sh33.c" \
    >"$work/sh33.out" 2>"$work/sh33.err"
if [ $? -ne 0 ]; then
    bad "sh33" "ct-ast failed: $(cat "$work/sh33.err")"
else
    for fn in pick pick2; do
        # the definition, not the prototype: the prototype line ends with `;`
        awk -v fn="$fn" '
            !inb && $0 ~ ("^.*int ct_" fn "\\(") && index($0, "{") { inb = 1 }
            inb { print }
            inb && /^}/ { exit }
        ' "$work/sh33.c" >"$work/sh33-$fn.body"
        if [ ! -s "$work/sh33-$fn.body" ]; then
            bad "sh33 $fn" "could not extract the function body"
        elif ! awk 'prev !~ /ct_Box_Drop_drop/ && /^ *return/ { bad = 1 } { prev = $0 } END { exit bad }' \
                "$work/sh33-$fn.body"; then
            bad "sh33 $fn" "a return is not preceded by its release"
        elif ! grep -q 'b = 0;' "$work/sh33-$fn.body"; then
            bad "sh33 $fn" "the release does not null the pointer"
        else
            ok "sh33 $fn (release runs before the return, then nulls)"
        fi
    done
fi

for c in leak leak_path leak_call leak_method; do
    rm -rf "$mem-$c"
    mkdir -p "$mem-$c"
    cp "test/modules/$c/prog.ct" "$mem-$c/"
    args=$(cat "test/modules/$c/compile.args")
    if ( cd "$mem-$c" && "$work/ct-ast" $args ) \
            >"$mem-$c.out" 2>"$mem-$c.err" \
       && cmp -s "$mem-$c.err" "test/modules/$c/expected.stderr" \
       && "$CC" -Wall -Wextra -std=c99 "$mem-$c/prog.c" -o "$mem-$c.bin" \
            2>"$mem-$c.cc" \
       && "$mem-$c.bin" >"$mem-$c.stdout" 2>&1 \
       && cmp -s "$mem-$c.stdout" "test/modules/$c/expected.out"; then
        ok "$c (leak warning matches L2, the program runs)"
    else
        bad "$c" "$(cat "$mem-$c.err" "$mem-$c.cc" 2>/dev/null | head -5)"
    fi
done

for c in leak_json leak_path_json; do
    rm -rf "$mem-$c"
    mkdir -p "$mem-$c"
    cp "test/modules/$c/prog.ct" "$mem-$c/"
    args=$(cat "test/modules/$c/compile.args")
    if ( cd "$mem-$c" && "$work/ct-ast" $args ) \
            >"$mem-$c.out" 2>"$mem-$c.err" \
       && strip_json_codes "$mem-$c.out" >"$mem-$c.norm" \
       && cmp -s "$mem-$c.norm" "test/modules/$c/expected.stdout" \
       && grep -q '"code":"W-MEM-00[12]"' "$mem-$c.out"; then
        ok "$c (JSON fields match L2; LANG-25 code present)"
    else
        bad "$c" "stdout differs: $(cat "$mem-$c.out")"
    fi
done

# build mode: the JSON document goes to stderr (stdout carries the cc hint) and
# the recorded path is the one given on the command line.
rm -rf "$mem-leak_build"
mkdir -p "$mem-leak_build"
if "$work/ct-ast" build --emit-c --diagnostics=json test/modules/leak_build/prog.ct \
        -o "$mem-leak_build" >"$mem-leak_build.out" 2>"$mem-leak_build.err" \
   && strip_json_codes "$mem-leak_build.err" >"$mem-leak_build.norm" \
   && cmp -s "$mem-leak_build.norm" test/modules/leak_build/expected.stderr \
   && grep -q '"code":"W-MEM-001"' "$mem-leak_build.err" \
   && "$CC" -Wall -Wextra -std=c99 "$mem-leak_build/prog.c" \
        -o "$mem-leak_build.bin" 2>"$mem-leak_build.cc" \
   && "$mem-leak_build.bin" >"$mem-leak_build.stdout" 2>&1 \
   && cmp -s "$mem-leak_build.stdout" test/modules/leak_build/expected.out; then
    ok "leak_build (build-mode JSON on stderr, the program runs)"
else
    bad "leak_build" "$(cat "$mem-leak_build.err" "$mem-leak_build.cc" 2>/dev/null | head -5)"
fi

echo
echo "== borrow parameter annotations (stage one) =="
# A `borrow` annotation is a lifetime hint, not a code-generation switch: the
# same function compiled with and without it must produce the same C text.
# The banner names the input path, so it is dropped before the comparison.
rm -rf "$work/bw-a" "$work/bw-b"
mkdir -p "$work/bw-a" "$work/bw-b"
cat > "$work/bw-a/prog.ct" <<'BWEOF'
#include <stdio.h>

struct Req { int n; };

void render(struct Req *r)
{
    printf("%d\n", r->n);
}

int main(void)
{
    struct Req q;
    q.n = 7;
    render(&q);
    return 0;
}
BWEOF
cat > "$work/bw-b/prog.ct" <<'BWEOF'
#include <stdio.h>

struct Req { int n; };

void render(borrow struct Req *r)
{
    printf("%d\n", r->n);
}

int main(void)
{
    struct Req q;
    q.n = 7;
    render(&q);
    return 0;
}
BWEOF
if ( cd "$work/bw-a" && "$work/ct-ast" prog.ct -o prog.c ) >"$work/bw-a.out" 2>"$work/bw-a.err" \
   && ( cd "$work/bw-b" && "$work/ct-ast" prog.ct -o prog.c ) >"$work/bw-b.out" 2>"$work/bw-b.err" \
   && tail -n +2 "$work/bw-a/prog.c" >"$work/bw-a.body" \
   && tail -n +2 "$work/bw-b/prog.c" >"$work/bw-b.body" \
   && cmp -s "$work/bw-a.body" "$work/bw-b.body" \
   && "$CC" -Wall -Wextra -std=c99 "$work/bw-b/prog.c" -o "$work/bw-b.bin" 2>"$work/bw-b.cc" \
   && printf '7\n' >"$work/bw-b.want" \
   && "$work/bw-b.bin" >"$work/bw-b.run" 2>&1 \
   && cmp -s "$work/bw-b.run" "$work/bw-b.want"; then
    ok "borrow annotation leaves the generated C unchanged (the program runs)"
else
    bad "borrow annotation" "$(cat "$work/bw-a.err" "$work/bw-b.err" "$work/bw-b.cc" 2>/dev/null | head -5)"
fi

# The four refusals. Each fixture is compiled and its stderr grepped for the
# exact message the design fixes.
bw_neg() {
    bw_name="$1"
    bw_msg="$2"
    bw_src="$3"
    printf '%s' "$bw_src" >"$work/$bw_name.ct"
    if "$work/ct-ast" "$work/$bw_name.ct" -o "$work/$bw_name.c" \
            >"$work/$bw_name.out" 2>"$work/$bw_name.err"; then
        bad "borrow $bw_name" "expected a non-zero exit"
    elif grep -qF "$bw_msg" "$work/$bw_name.err"; then
        ok "borrow $bw_name"
    else
        bad "borrow $bw_name" "$(cat "$work/$bw_name.err")"
    fi
}
bw_neg non_struct_ptr "'borrow' requires a struct pointer parameter" \
'#include <stdio.h>
void f(borrow int *p)
{
    (void)p;
}
int main(void) { return 0; }
'
bw_neg array_param "'borrow' requires a struct pointer parameter" \
'#include <stdio.h>
struct Req { int n; };
void f(borrow struct Req *r[])
{
    (void)r;
}
int main(void) { return 0; }
'
bw_neg delete_borrow "a borrowed pointer cannot be deleted" \
'#include <stdio.h>
struct Req { int n; };
void f(borrow struct Req *r)
{
    delete r;
}
int main(void) { return 0; }
'
bw_neg store_global "a borrowed pointer cannot be stored in 'g' (its scope outlives the borrow)" \
'#include <stdio.h>
struct Req { int n; };
struct Req *g;
void f(borrow struct Req *r)
{
    g = r;
}
int main(void) { return 0; }
'

# Stage two: a `borrow` declaration hands the object back at scope exit.
# The 62 fixture is the behavioural proof (reverse order, one handback each,
# and the program's own output); the generated C is checked here for the
# shape design 5 fixes: handback plus nulling, never `free`.
"$work/ct-ast" test/ast/62_borrow_handback/prog.ct -o "$work/bh62.c" \
    >"$work/bh62.out" 2>"$work/bh62.err"
if [ $? -ne 0 ]; then
    bad "borrow handback" "ct-ast failed: $(cat "$work/bh62.err")"
elif ! grep -q 'if (a) { ct_Conn_Handback_handback(a); a = 0; }' "$work/bh62.c"; then
    bad "borrow handback" "the exit does not hand back and null"
elif ! grep -q 'if (b) { ct_Conn_Handback_handback(b); b = 0; }' "$work/bh62.c"; then
    bad "borrow handback" "the second exit does not hand back and null"
elif grep -q 'free(a)' "$work/bh62.c" || grep -q 'free(b)' "$work/bh62.c"; then
    bad "borrow handback" "a borrow is freed instead of handed back"
elif grep -q 'Handback_vtbl' "$work/bh62.c" || grep -q '__Handback_vptr' "$work/bh62.c"; then
    bad "borrow handback" "Handback must not carry a vptr or a vtable"
else
    ok "borrow handback (exit hands back and nulls, never frees)"
fi

# The refusals and the escape warning. Fixtures are inline; the messages are
# the ones design 6 lists.
bw_neg no_handback "struct 'Conn' does not use trait 'Handback'" \
'#include <stdio.h>
struct Conn { int fd; int in_use; };
static struct Conn g;
int main(void)
{
    borrow struct Conn *c = &g;
    c->in_use = 1;
    return 0;
}
'
bw_neg no_impl "struct 'Conn' uses trait 'Handback' but this unit has no impl" \
'#include <stdio.h>
struct Conn { int fd; int in_use; } use Handback;
static struct Conn g;
int main(void)
{
    borrow struct Conn *c = &g;
    c->in_use = 1;
    return 0;
}
'
bw_neg borrow_no_init "'borrow' requires an initialiser of struct pointer type" \
'#include <stdio.h>
struct Conn { int fd; int in_use; } use Handback;
impl Handback for Conn {
    void handback() { self->in_use = 0; }
}
int main(void)
{
    borrow struct Conn *c;
    (void)c;
    return 0;
}
'
bw_neg borrow_array "'borrow' does not support arrays" \
'#include <stdio.h>
struct Conn { int fd; int in_use; } use Handback;
impl Handback for Conn {
    void handback() { self->in_use = 0; }
}
static struct Conn g[2];
int main(void)
{
    borrow struct Conn *a[2];
    a[0] = &g[0];
    return 0;
}
'
bw_neg borrow_static "a static local cannot be 'borrow'" \
'#include <stdio.h>
struct Conn { int fd; int in_use; } use Handback;
impl Handback for Conn {
    void handback() { self->in_use = 0; }
}
static struct Conn g;
int main(void)
{
    static borrow struct Conn *c = &g;
    c->in_use = 1;
    return 0;
}
'
bw_neg borrow_switch "'borrow' is not supported inside a switch" \
'#include <stdio.h>
struct Conn { int fd; int in_use; } use Handback;
impl Handback for Conn {
    void handback() { self->in_use = 0; }
}
static struct Conn g;
int main(void)
{
    int n = 1;
    switch (n) {
    case 1:
        borrow struct Conn *c = &g;
        c->in_use = 1;
        break;
    }
    return 0;
}
'

# `return c;` on a local borrow: a warning, and the handout injection is cancelled
# (returning the object to the pool while the caller still reads the slot would
# be worse than leaking it).
cat >"$work/bw_escape.ct" <<'BWEOF'
#include <stdio.h>

struct Conn { int fd; int in_use; } use Handback;

impl Handback for Conn {
    void handback() { self->in_use = 0; }
}

static struct Conn g_slot;

static struct Conn *get(void)
{
    borrow struct Conn *c = &g_slot;
    return c;
}

int main(void)
{
    struct Conn *p = get();
    printf("%d\n", p->fd);
    return 0;
}
BWEOF
if "$work/ct-ast" "$work/bw_escape.ct" -o "$work/bw_escape.c" \
        >"$work/bw_escape.out" 2>"$work/bw_escape.err"; then
    if grep -q "warning: a borrowed pointer escapes through 'return'" "$work/bw_escape.err" \
       && ! grep -q 'Handback_handback(c)' "$work/bw_escape.c"; then
        ok "borrow escape (warns and cancels the handback)"
    else
        bad "borrow escape" "$(cat "$work/bw_escape.err")"
    fi
else
    bad "borrow escape" "expected generation to succeed with a warning: $(cat "$work/bw_escape.err")"
fi

# `borrow` is a block-scope keyword: a file-scope declaration is refused rather
# than silently parsed as a plain pointer.
bw_neg borrow_file_scope "'borrow' is only allowed inside a function body" \
'struct Conn { int fd; } use Handback;
impl Handback for Conn { void handback() { self->fd = 0; } }
borrow struct Conn *g = 0;
int main(void) { return 0; }
'

# A borrowed handle may not be stored where the borrow cannot see it end: a
# `static` block-scope local outlives the block exactly as a global does.
bw_neg store_static "a borrowed pointer cannot be stored in 's' (its scope outlives the borrow)" \
'struct Conn { int fd; } use Handback;
impl Handback for Conn { void handback() { self->fd = 0; } }
static struct Conn g_c;
static struct Conn *acq(void) { return &g_c; }
void f(void) {
    static struct Conn *s;
    borrow struct Conn *c = acq();
    s = c;
}
int main(void) { return 0; }
'

# Rebinding a borrowed handle would drop the old object's handback without
# handing it back, so the assignment is refused instead of leaking it silently.
bw_neg borrow_reassign "a borrowed pointer cannot be reassigned" \
'struct Conn { int fd; } use Handback;
impl Handback for Conn { void handback() { self->fd = 0; } }
static struct Conn g_c;
static struct Conn *acq(int k) { g_c.fd = k; return &g_c; }
int main(void) {
    borrow struct Conn *c = acq(1);
    c = acq(2);
    return 0;
}
'

# A same-scope copy (`struct Conn *q = c;`) is allowed: its lifetime ends with
# the borrow, so the handback at the exit must survive that copy (it used to be
# cancelled by the copy's own leak bookkeeping).
cat >"$work/bw_copy.ct" <<'BWEOF'
#include <stdio.h>
struct Conn { int fd; int in_use; } use Handback;
impl Handback for Conn { void handback() { self->in_use = 0; } }
static struct Conn g_c;
static struct Conn *acq(void) { g_c.fd = 1; g_c.in_use = 1; return &g_c; }
int main(void)
{
    borrow struct Conn *c = acq();
    struct Conn *q = c;
    printf("%d\n", q->fd);
    return 0;
}
BWEOF
if "$work/ct-ast" "$work/bw_copy.ct" -o "$work/bw_copy.c" \
        >"$work/bw_copy.out" 2>"$work/bw_copy.err" \
   && grep -q 'if (c) { ct_Conn_Handback_handback(c); c = 0; }' "$work/bw_copy.c"; then
    ok "borrow same-scope copy keeps the handback"
else
    bad "borrow same-scope copy" "$(cat "$work/bw_copy.err")"
fi

# A `return` hands back the object it actually owns: `return c->fd;` releases
# nothing, so the borrow's handback (and the `own`'s drop) must still run first.
cat >"$work/bw_ret.ct" <<'BWEOF'
#include <stdlib.h>
struct Conn { int fd; int in_use; } use Handback;
impl Handback for Conn { void handback() { self->in_use = 0; } }
struct Box { int n; } use Drop;
impl Drop for Box { void drop() { } }
static struct Conn g_c;
static struct Conn *acq(void) { g_c.fd = 9; g_c.in_use = 1; return &g_c; }
int from_field(void)
{
    borrow struct Conn *c = acq();
    return c->fd;
}
int drop_field(void)
{
    own Box *b = malloc(sizeof(struct Box));
    b->n = 7;
    return b->n;
}
int main(void) { return from_field() + drop_field(); }
BWEOF
if "$work/ct-ast" "$work/bw_ret.ct" -o "$work/bw_ret.c" \
        >"$work/bw_ret.out" 2>"$work/bw_ret.err" \
   && grep -q 'if (c) { ct_Conn_Handback_handback(c); c = 0; }' "$work/bw_ret.c" \
   && grep -q 'if (b) { ct_Box_Drop_drop(b); free(b); b = 0; }' "$work/bw_ret.c" \
   && "$CC" -Wall -Wextra -std=c99 -c "$work/bw_ret.c" -o "$work/bw_ret.o" 2>"$work/bw_ret.cc"; then
    ok "return of a member still releases the borrow / own object"
else
    bad "return of a member" "$(cat "$work/bw_ret.err" "$work/bw_ret.cc" 2>/dev/null | head -5)"
fi

# `delete` only nulls an assignable operand: `delete get();` must stay a plain
# `if (get()) { free(get()); }` (a call is not an lvalue).
cat >"$work/bw_delete.ct" <<'BWEOF'
#include <stdlib.h>
static int *get(void) { return 0; }
int main(void)
{
    delete get();
    return 0;
}
BWEOF
if "$work/ct-ast" "$work/bw_delete.ct" -o "$work/bw_delete.c" \
        >"$work/bw_delete.out" 2>"$work/bw_delete.err" \
   && ! grep -q 'get() = 0' "$work/bw_delete.c" \
   && "$CC" -Wall -Wextra -std=c99 -c "$work/bw_delete.c" -o "$work/bw_delete.o" 2>"$work/bw_delete.cc"; then
    ok "delete of a call does not assign to it"
else
    bad "delete of a call" "$(cat "$work/bw_delete.err" "$work/bw_delete.cc" 2>/dev/null | head -5)"
fi

# A `return` that hands an `own` object back is a transfer, not a leak: no
# `potential leak` may be reported for it.
cat >"$work/bw_handoff.ct" <<'BWEOF'
#include <stdlib.h>
struct Box { int n; } use Drop;
impl Drop for Box { void drop() { } }
struct Box *make(void)
{
    own Box *b = malloc(sizeof(struct Box));
    b->n = 5;
    return b;
}
int main(void) { struct Box *p = make(); return p->n; }
BWEOF
if "$work/ct-ast" "$work/bw_handoff.ct" -o "$work/bw_handoff.c" \
        >"$work/bw_handoff.out" 2>"$work/bw_handoff.err" \
   && ! grep -q 'potential leak' "$work/bw_handoff.err"; then
    ok "returning an own object is a handoff, not a leak"
else
    bad "returning an own object" "$(cat "$work/bw_handoff.err" | head -5)"
fi

echo
echo "== multi-error recovery (10.4) =="
# A bad construct must not hide the rest of the file: every error is reported and
# the run closes with the summary. Both fixtures are byte-diffed against L2 and
# must leave no .c/.h behind.
rec="$work/rec"
rm -rf "$rec-multi_err"
mkdir -p "$rec-multi_err"
cp test/modules/multi_err/prog.ct "$rec-multi_err/"
if ( cd "$rec-multi_err" && "$work/ct-ast" prog.ct -o prog.c ) \
        >"$rec-multi_err.out" 2>"$rec-multi_err.err"; then
    bad "multi_err" "expected a non-zero exit"
elif ! cmp -s "$rec-multi_err.err" test/modules/multi_err/expected.stderr; then
    bad "multi_err" "stderr differs: $(cat "$rec-multi_err.err")"
elif [ -f "$rec-multi_err/prog.c" ] || [ -f "$rec-multi_err/prog.h" ]; then
    bad "multi_err" "artifacts survived a failed compile"
else
    ok "multi_err (three errors, L2-identical, no artifacts)"
fi

rm -rf "$rec-multi_err_build"
mkdir -p "$rec-multi_err_build"
if "$work/ct-ast" build --emit-c test/modules/multi_err_build/prog.ct -o "$rec-multi_err_build" \
        >"$rec-multi_err_build.out" 2>"$rec-multi_err_build.err"; then
    bad "multi_err_build" "expected a non-zero exit"
elif ! cmp -s "$rec-multi_err_build.err" test/modules/multi_err_build/expected.stderr; then
    bad "multi_err_build" "stderr differs: $(cat "$rec-multi_err_build.err")"
elif [ -n "$(ls -A "$rec-multi_err_build" 2>/dev/null)" ]; then
    bad "multi_err_build" "artifacts survived a failed build"
else
    ok "multi_err_build (build reports every error, no artifacts)"
fi

# Past MAX_ERRORS both compilers stop with the same line instead of a summary.
rm -rf "$rec-cap"
mkdir -p "$rec-cap"
i=1
{
    echo 'trait T { void f(); }'
    while [ "$i" -le 25 ]; do
        echo "impl T for M$i { void f() { } }"
        i=$((i + 1))
    done
} >"$rec-cap/cap.ct"
if ( cd "$rec-cap" && "$work/ct-ast" cap.ct -o ast.c ) >/dev/null 2>"$rec-cap/ast.err"; then
    bad "max_errors" "expected a non-zero exit"
elif ! grep -q '^ctc: too many errors, stopping$' "$rec-cap/ast.err"; then
    bad "max_errors" "the cap line is missing"
else
    ok "max_errors (cap and report)"
fi

echo
echo "== incremental cache (10.5) =="
# The key is a pure function of the source stamp, the run's options and the
# dependency digests, so a warm build must leave the artefacts alone while a
# dependency change or a deleted artefact must rebuild. The key spelling is
# byte-compared with L2's (D41).
cac="$work/cache"
mtime() { stat -c %Y "$1" 2>/dev/null || stat -f %m "$1"; }
rm -rf "$cac"
mkdir -p "$cac/src" "$cac/ast" "$cac/l2"
cp test/modules/split/*.ct "$cac/src/"
if "$work/ct-ast" build --emit-c "$cac/src/main.ct" -o "$cac/ast" >/dev/null 2>"$cac/ast.err" \
   && [ -f "$cac/ast/.ctcache/main.c.key" ]; then
    ok "cache: a cold build stamps every unit"
else
    bad "cache" "cold build failed: $(cat "$cac/ast.err")"
fi
touch -t 200001010000 "$cac/ast/main.c" "$cac/ast/shapes.c" "$cac/ast/impl_dog.c"
cached=$(mtime "$cac/ast/main.c")
"$work/ct-ast" build --emit-c "$cac/src/main.ct" -o "$cac/ast" >/dev/null 2>&1
if [ "$(mtime "$cac/ast/main.c")" = "$cached" ]; then
    ok "cache: a warm build reuses unchanged units"
else
    bad "cache warm" "main.c was regenerated although nothing changed"
fi
touch -t 201001010000 "$cac/src/shapes.h.ct"
"$work/ct-ast" build --emit-c "$cac/src/main.ct" -o "$cac/ast" >/dev/null 2>&1
if [ "$(mtime "$cac/ast/main.c")" != "$cached" ] \
   && [ "$(mtime "$cac/ast/impl_dog.c")" != "$cached" ]; then
    ok "cache: a dependency change invalidates downstream units"
else
    bad "cache dep" "main.c/impl_dog.c were not rebuilt after shapes changed"
fi
rm -f "$cac/ast/shapes.c"
"$work/ct-ast" build --emit-c "$cac/src/main.ct" -o "$cac/ast" >/dev/null 2>&1
if [ -f "$cac/ast/shapes.c" ]; then
    ok "cache: a missing artefact is regenerated"
else
    bad "cache artifact" "shapes.c was not restored"
fi
# L2's build shares one symbol table across the units it compiles, so a unit it
# recompiles needs every imported unit compiled too -- including a clean
# dependency that sits *after* the first dirty unit in the order. The shape:
# A (dirty) -> B (clean) -> C (dirty, imports both).
inc="$work/incremental"
rm -rf "$inc"
mkdir -p "$inc/pa" "$inc/cache" "$inc/m" "$inc/out"
cat > "$inc/pa/A.h.ct" <<'INCEOF'
namespace pa;
pub struct A {
    int x;
};
INCEOF
cat > "$inc/cache/B.h.ct" <<'INCEOF'
namespace cache;
pub struct B {
    int y;
};
INCEOF
cat > "$inc/m/C.h.ct" <<'INCEOF'
import pa::A;
import cache::B;
namespace m;
pub struct C {
    struct A *a;
    struct B *b;
};
INCEOF
cat > "$inc/main.ct" <<'INCEOF'
import pa::A;
import m::C;
int main(void)
{
    struct A *a = 0;
    struct C *c = 0;
    return (a != 0) || (c != 0);
}
INCEOF
if "$work/ct-ast" build --emit-c -I "$inc" --ns-root "$inc" "$inc/main.ct" -o "$inc/out" \
        >/dev/null 2>"$inc/1.err" \
   && grep -q "struct cache_B" "$inc/out/C.h"; then
    ok "cache: cold build resolves imported types"
else
    bad "cache: cold build" "$(cat "$inc/1.err" "$inc/out/C.h" 2>/dev/null)"
fi
printf '\n/* changed */\n' >> "$inc/pa/A.h.ct"
if "$work/ct-ast" build --emit-c -I "$inc" --ns-root "$inc" "$inc/main.ct" -o "$inc/out" \
        >/dev/null 2>"$inc/2.err" \
   && grep -q "struct cache_B" "$inc/out/C.h" \
   && "$CC" -Wall -Wextra -std=c99 "$inc/out"/*.c -o "$inc/bin" >/dev/null 2>"$inc/cc.err"; then
    ok "cache: recompiles the dependency closure of a dirty unit"
else
    bad "cache: dependency closure" "$(cat "$inc/2.err" "$inc/cc.err" 2>/dev/null)"
fi

echo
echo "== self-hosting (9.6) =="
# The AST compiler builds its own source; the result must compile warning-free,
# and the rebuilt compiler must reproduce the same output byte for byte (a
# fixpoint: the compiler agrees with itself on its own subset). The source is a
# multi-unit tree now, so the build mode drives both halves and the whole output
# directory is compared. PH-88 S88b: the round count comes from
# CT_FIXPOINT_ROUNDS (daily 2, tag candidate 3); `fixpoint_stage` is the one
# implementation both use.
if fixpoint_stage "$work/ct-ast" "$FIXPOINT_ROUNDS" 2>"$work/selfhost.err"; then
    ok "self-compile (fixpoint: $FIXPOINT_ROUNDS rounds byte-identical)"
else
    bad "self-compile" "$(cat "$work/selfhost.err" "$work/self1.err" "$work/self1.cc" "$work/self2.err" "$work/self2.cc" 2>/dev/null | head -5)"
fi

echo
echo "== LANG-63 deprecation policy (source-built compiler) =="
# The frozen seed predates --deny-deprecated. The fixpoint above already built
# a source compiler (`ct-ast-round2`); run the 12-case gate against that
# product, never the seed.
if [ -x "$work/ct-ast-round2" ] \
   && sh test/ast/lang63_deny_deprecated.sh "$work/ct-ast-round2" >"$work/lang63.out" 2>&1; then
    ok "LANG-63 --deny-deprecated (source-built compiler)"
else
    bad "LANG-63 --deny-deprecated" "$(sed -n '1,12p' "$work/lang63.out" 2>/dev/null)"
fi

echo
echo "== SH-127 giant-function ratchet (FR-01) =="
# The debt SH-127 pays is a function that grows until no reviewer can hold it
# in one pass. `tools/fn_size.py` enforces the cap the split produced
# (`parse_postfix` and every `pf_*` piece <= 400 lines) and reports the three
# functions the issue defers to a later slice. Its selftest proves an
# oversized function still turns it red.
if python3 tools/fn_size.py --check >"$work/fnsize.out" 2>"$work/fnsize.err" \
   && python3 tools/fn_size.py --selftest >"$work/fnsize.st" 2>&1; then
    ok "SH-127 function sizes ($(grep -m1 'parse_postfix' "$work/fnsize.out"); $(grep -m1 'lw_one_stmt' "$work/fnsize.out"))"
else
    bad "SH-127 function sizes" "$(cat "$work/fnsize.err" 2>/dev/null | head -3 | tr '\n' ' ')"
fi

echo
echo "== SH-126 B0 unit layout (declaration placement) =="
# B0 moves the TIR/LIR object-model structs into `*Types.h.ct`. A re-inline
# into the behaviour unit or a consumer import pointed back at the host would
# compile and change no output, so `tools/unit_layout_check.py` re-derives the
# placement from the tree; its selftest proves each violation turns it red.
if python3 tools/unit_layout_check.py --check >"$work/unitlayout.out" 2>"$work/unitlayout.err" \
   && python3 tools/unit_layout_check.py --selftest >"$work/unitlayout.st" 2>&1; then
    ok "SH-126 declaration placement ($(grep -m1 'tir:' "$work/unitlayout.out"); $(grep -m1 'lir:' "$work/unitlayout.out"))"
else
    bad "SH-126 declaration placement" "$(cat "$work/unitlayout.err" 2>/dev/null | head -3 | tr '\n' ' ')"
fi

echo
echo "== SH-126 B1 Pkg de-trait (component-split prerequisite) =="
# `trait PkgOps`/`impl PkgOps` cannot be spread over units (the emitter keeps
# each impl's vtable static), so B1 removes the trait before moving the bodies.
# `tools/pkg_layout_check.py` re-derives the removal and the 45 renamed free
# functions; its selftest proves a re-added trait, a leftover `self->method`
# call and a dropped method each turn it red.
if python3 tools/pkg_layout_check.py --check >"$work/pkglayout.out" 2>"$work/pkglayout.err" \
   && python3 tools/pkg_layout_check.py --selftest >"$work/pkglayout.st" 2>&1; then
    ok "SH-126 Pkg de-trait ($(cat "$work/pkglayout.out"))"
else
    bad "SH-126 Pkg de-trait" "$(cat "$work/pkglayout.err" 2>/dev/null | head -3 | tr '\n' ' ')"
fi

echo
echo "== SH-126 B2 responsibility split =="
# B2 peels the code table out of `Diag`, the std typedefs out of
# `ParseSupport`, the source scanner out of `Driver`, and inference / init
# rewriting out of `TypeCheck`. A re-inlined helper or a consumer pointed back
# at the host unit compiles and changes no output, so
# `tools/b2_layout_check.py` re-derives the placement from the tree; its
# selftest proves each violation turns it red.
if python3 tools/b2_layout_check.py --check >"$work/b2layout.out" 2>"$work/b2layout.err" \
   && python3 tools/b2_layout_check.py --selftest >"$work/b2layout.st" 2>&1; then
    ok "SH-126 B2 split ($(cat "$work/b2layout.out"))"
else
    bad "SH-126 B2 split" "$(cat "$work/b2layout.err" 2>/dev/null | head -3 | tr '\n' ' ')"
fi

echo
echo "== SH-126 B3 BuildContext / responsibility split =="
# B3 injects TBuilder's collaborator bundle as a field and (later in the
# batch) splits Module/Symbols by responsibility. A re-added zero-argument
# global accessor or a dropped context compiles and changes no output, so
# `tools/b3_layout_check.py` re-derives the shape from the tree; its selftest
# proves each violation turns it red.
if python3 tools/b3_layout_check.py --check >"$work/b3layout.out" 2>"$work/b3layout.err" \
   && python3 tools/b3_layout_check.py --selftest >"$work/b3layout.st" 2>&1; then
    ok "SH-126 B3 split ($(cat "$work/b3layout.out"))"
else
    bad "SH-126 B3 split" "$(cat "$work/b3layout.err" 2>/dev/null | head -3 | tr '\n' ' ')"
fi

echo
echo "== SH-126 B4 primary form split (parse_primary) =="
# SH-126 B4 turns `Expr::parse_primary` into a dispatcher over one helper per
# leading-token form, rewrites the moved diagnostics to `ct_internf`, and
# narrows the emitter's ownership bookkeeping (`g_sb`) behind the EmitExpr
# `sb_begin` / `sb_clear` / `sb_reset` entry so the shell / decl / host units
# no longer name it. A re-inlined helper, a fixed `char msg[N]` + `snprintf`,
# or a re-named `g_sb` compiles and can print the same text, so
# `tools/b4_layout_check.py` re-derives the shapes and its selftest proves
# each violation turns it red.
if python3 tools/b4_layout_check.py --check >"$work/b4layout.out" 2>"$work/b4layout.err" \
   && python3 tools/b4_layout_check.py --selftest >"$work/b4layout.st" 2>&1; then
    ok "SH-126 B4 primary/emit split ($(cat "$work/b4layout.out"))"
else
    bad "SH-126 B4 primary/emit split" "$(cat "$work/b4layout.err" 2>/dev/null | head -3 | tr '\n' ' ')"
fi

echo
echo "== SH-126 B4 Lower rows and session =="
# B4 replaces Lower's eight parallel fixed-length arrays with row records and
# `Vec` tables, so a function past the old 64-row bound still lowers end to
# end, and moves the run state from the shared `g_lower` to one `LowerSession`
# owned by its LModule. A re-introduced fixed array or singleton compiles and
# behaves the same until the boundary / a second session, so
# `tools/lower_layout_check.py` re-derives both shapes and the probe compiles
# a 70-owning-local function with `--ir=on`; its selftest proves each
# violation turns it red.
if python3 tools/lower_layout_check.py --check >"$work/lowerlayout.out" 2>"$work/lowerlayout.err" \
   && python3 tools/lower_layout_check.py --selftest >"$work/lowerlayout.st" 2>&1 \
   && sh test/ast/sh126_lower_caps.sh "$work/ct-ast" >"$work/lowercaps.out" 2>"$work/lowercaps.err"; then
    ok "SH-126 B4 Lower rows/session ($(cat "$work/lowerlayout.out"); $(cat "$work/lowercaps.out"))"
else
    bad "SH-126 B4 Lower rows/session" "$(cat "$work/lowerlayout.err" "$work/lowercaps.err" 2>/dev/null | head -3 | tr '\n' ' ')"
fi

echo
echo "== SH-126 B4 Lower kind views =="
# The two Lower dispatchers use the exhaustive `match` the rest of the tree
# uses; its typed view (`TStmtKind` / `TExprKind`) must not drift from the
# `TS_*` / `TK_*` numbering. `tools/lower_kind_check.py` re-derives the
# variant list from the macros (one per value, `UNUSED<n>` for a gap) and its
# selftest proves each violation turns it red.
if python3 tools/lower_kind_check.py --check >"$work/lowerkind.out" 2>"$work/lowerkind.err" \
   && python3 tools/lower_kind_check.py --selftest >"$work/lowerkind.st" 2>&1; then
    ok "SH-126 B4 Lower kind views ($(cat "$work/lowerkind.out"))"
else
    bad "SH-126 B4 Lower kind views" "$(cat "$work/lowerkind.err" 2>/dev/null | head -3 | tr '\n' ' ')"
fi

echo
echo "== SH-126 S11 dogfooding ratchet =="
# S11 pins the per-domain L2-feature / C-style counts: a batch may not move a
# C idiom up or an L2 feature down. `tools/dogfood_metrics.py --write-baseline`
# refreshes the pin when a batch changes a domain by design; its selftest
# proves both directions turn the ratchet red.
if python3 tools/dogfood_metrics.py --check >"$work/dogfood.out" 2>"$work/dogfood.err" \
   && python3 tools/dogfood_metrics.py --selftest >"$work/dogfood.st" 2>&1; then
    ok "SH-126 S11 dogfood metrics ($(cat "$work/dogfood.out"))"
else
    bad "SH-126 S11 dogfood metrics" "$(cat "$work/dogfood.err" 2>/dev/null | head -3 | tr '\n' ' ')"
fi

echo
echo "== SH-230 ADT/match quality signals =="
# D-78 Wave 3: the five ADT/match signals (`dogfood_metrics --print`) carry
# their own pin (tools/gates/dogfood-adt-baseline.json) and judge, decoupled
# from the SH-194 libc ratchet: three C-style signals only go down, the two
# payload signals only go up. The selftest proves both directions turn red.
if python3 tools/gates/dogfood_adt_check.py . >"$work/adt.out" 2>"$work/adt.err" \
   && python3 tools/gates/dogfood_adt_check.py --selftest >"$work/adt.st" 2>&1; then
    ok "SH-230 ADT/match signals ($(cat "$work/adt.out"))"
else
    bad "SH-230 ADT/match signals" "$(cat "$work/adt.err" 2>/dev/null | head -3 | tr '\n' ' ')"
fi

echo
echo "== SH-126 B3 Symbols narrow entries =="
# Symbols keeps one state object and narrows its cross-unit surface to four
# `pub` entry families (`sym_type_*` / `sym_fn_*` / `sym_scope_*` / `sym_adt_*`).
# A consumer pointed back at `sym->method(...)` compiles and changes no output,
# so `tools/sym_layout_check.py` re-derives the grouping and the call sites from
# the tree; its selftest proves each violation turns it red.
if python3 tools/sym_layout_check.py --check >"$work/symlayout.out" 2>"$work/symlayout.err" \
   && python3 tools/sym_layout_check.py --selftest >"$work/symlayout.st" 2>&1; then
    ok "SH-126 Symbols narrow entries ($(cat "$work/symlayout.out"))"
else
    bad "SH-126 Symbols narrow entries" "$(cat "$work/symlayout.err" 2>/dev/null | head -3 | tr '\n' ' ')"
fi

echo
echo "== Phase 22: loop(n), the countable shorthand =="
# `loop(<count>) { … }` is pure sugar for the native `for` it prints. Every
# probe prints both spellings, so "equivalent" is executable. `loop` is a
# contextual keyword (D22-4): only `loop(` in statement position is special.

# 1) The three header diagnostics are pinned verbatim; the generic errors sweep
#    only checks the positioned shape.
for pair in \
    "loop_missing_count|loop needs a count expression" \
    "loop_non_block|loop body must be a block" \
    "loop_two_counts|loop takes exactly one count; use a native for to name the counter"
do
    cf="${pair%%|*}"
    cfmsg="${pair#*|}"
    if "$work/ct-ast" "test/ast/errors/$cf.ct" -o "$work/$cf.c" \
            >"$work/$cf.out" 2>"$work/$cf.err"; then
        bad "loop: $cf" "expected a non-zero exit"
    elif grep -Fq "$cfmsg" "$work/$cf.err"; then
        ok "loop ($cf)"
    else
        bad "loop: $cf" "$(cat "$work/$cf.err")"
    fi
done

# 2) A closure cannot escape the body; the existing escape wording is reused.
if "$work/ct-ast" test/ast/errors/loop_closure_escape.ct -o "$work/lce.c" \
        >"$work/lce.out" 2>"$work/lce.err"; then
    bad "loop: closure escape" "expected a non-zero exit"
elif grep -Fq "a closure cannot be stored in 'f' (its scope outlives the closure)" "$work/lce.err"; then
    ok "loop (a closure cannot escape the body)"
else
    bad "loop: closure escape" "$(cat "$work/lce.err")"
fi

# 3) L22-5: a statically known non-integer count compiles with one warning and
#    still runs; `ct check` raises the same record to an error.
if "$work/ct-ast" test/ast/loop_count_type/prog.ct -o "$work/lct.c" \
        >"$work/lct.out" 2>"$work/lct.err"; then
    if grep -Fq "warning: type mismatch: 'loop' count must be an integer (got 'double'); the value is converted to int" "$work/lct.err" \
       && grep -Fq '_ct_loop_n_' "$work/lct.c"; then
        ok "loop (L22-5 warns in compile mode and still emits a for)"
    else
        bad "loop: L22-5 compile" "$(cat "$work/lct.err")"
    fi
else
    bad "loop: L22-5 compile" "expected exit 0; $(cat "$work/lct.err")"
fi
"$work/ct-ast" check --diagnostics=json test/ast/loop_count_type/prog.ct \
    >"$work/lct.json" 2>"$work/lct.json.err"
lrc=$?
if [ "$lrc" -eq 1 ] \
        && grep -Fq '"severity":"error"' "$work/lct.json" \
        && grep -Fq '"type":"type_mismatch"' "$work/lct.json" \
        && grep -Fq 'count must be an integer' "$work/lct.json"; then
    ok "loop (L22-5 is an error under ct check)"
else
    bad "loop: L22-5 check" "exit $lrc; $(cat "$work/lct.json")"
fi

# 4) L22-4: nested `loop` warns in compile mode and becomes a `loop_shadow`
#    finding under `ct check`. Only loop-in-loop is reported.
if "$work/ct-ast" test/ast/97_loop_nested_shadow/prog.ct -o "$work/lsh.c" \
        >"$work/lsh.out" 2>"$work/lsh.err"; then
    if grep -Fq "warning: loop shadows the outer 'i'; use a native for to name the inner counter" "$work/lsh.err"; then
        ok "loop (nested loop warns in compile mode)"
    else
        bad "loop: nested warning" "$(cat "$work/lsh.err")"
    fi
else
    bad "loop: nested warning" "expected exit 0; $(cat "$work/lsh.err")"
fi
"$work/ct-ast" check --diagnostics=json test/ast/97_loop_nested_shadow/prog.ct \
    >"$work/lsh.json" 2>"$work/lsh.json.err"
lrc=$?
if [ "$lrc" -eq 1 ] \
        && grep -Fq '"type":"loop_shadow"' "$work/lsh.json" \
        && grep -Fq '"severity":"error"' "$work/lsh.json"; then
    ok "loop (nested loop is loop_shadow, an error under ct check)"
else
    bad "loop: nested JSON" "exit $lrc; $(cat "$work/lsh.json")"
fi

# A hand-written `int i` in the body is ordinary C shadowing: no warning.
cat > "$work/l_own_i.ct" <<'LIEOF'
#include <stdio.h>

int main(void)
{
    loop(2) {
        int i = 7;

        printf("%d\n", i);
    }
    return 0;
}
LIEOF
"$work/ct-ast" "$work/l_own_i.ct" -o "$work/l_own_i.c" \
    >"$work/l_own_i.out" 2>"$work/l_own_i.err"
if [ -s "$work/l_own_i.err" ]; then
    bad "loop: a hand-written int i" "$(cat "$work/l_own_i.err")"
else
    ok "loop (a hand-written int i in the body stays silent)"
fi

# 5) The lowering is exactly one native `for`: the count is bound once in a
#    private temporary and the test reads that temporary, never the expression.
#    (The byte-level golden check lives in the L0-seed section above; ct-ast's
#    formatting is its own and is covered by the behavioural cases.)
if "$work/ct-ast" test/ast/92_loop_basic/prog.ct -o "$work/l92c.c" \
        >"$work/l92c.out" 2>"$work/l92c.err" \
   && grep -Fq 'for (int i = 0, _ct_loop_n_' "$work/l92c.c" \
   && ! grep -Fq 'i < (' "$work/l92c.c"; then
    ok "loop (lowers to one for with a once-evaluated bound)"
else
    bad "loop: lowering shape" "$(cat "$work/l92c.err")"
fi

echo
echo "== Phase 23: loop(a..b), the half-open range =="
# `loop(<start>..<stop>) { … }` is sugar for
# `for (int i = <start>; i < <stop>; i++) { … }`. `..` is now one token, so the
# diagnostics below are pinned with columns: before the lexer change `1..2` split
# into `1.` and `.2`, and every reported position moved.

# 1) A one-sided range and a chained range are syntax errors.
for pair in \
    "loop_range_missing_low|a loop range needs both bounds" \
    "loop_range_missing_high|a loop range needs both bounds" \
    "loop_range_chained|unexpected token"
do
    cf="${pair%%|*}"
    cfmsg="${pair#*|}"
    if "$work/ct-ast" "test/ast/errors/$cf.ct" -o "$work/$cf.c" \
            >"$work/$cf.out" 2>"$work/$cf.err"; then
        bad "range: $cf" "expected a non-zero exit"
    elif grep -Fq "$cfmsg" "$work/$cf.err"; then
        ok "range ($cf)"
    else
        bad "range: $cf" "$(cat "$work/$cf.err")"
    fi
done

# The column proves `..` is a single token: `1..2..3` reaches the second `..`
# (column 14) instead of stopping at the dot that used to follow the number.
if "$work/ct-ast" test/ast/errors/loop_range_chained.ct -o "$work/lrc.c" \
        >"$work/lrc.out" 2>"$work/lrc.err"; then
    bad "range: chained column" "expected a non-zero exit"
elif grep -Fq "loop_range_chained.ct:3:14: error: unexpected token" "$work/lrc.err"; then
    ok "range (a second '..' is one token, reported at column 14)"
else
    bad "range: chained column" "$(cat "$work/lrc.err")"
fi

# 2) D23-8: an address-shaped or aggregate bound is a hard error. The array case
#    used to be silent -- its type string is indistinguishable from a pointer's,
#    so only the symbol table can see it.
for pair in \
    "loop_range_pointer|a loop bound must be an integer (got 'int *')" \
    "loop_range_struct|a loop bound must be an integer (got 'struct Pair')" \
    "loop_range_array|a loop bound must be an integer (got the array 'a')" \
    "loop_range_array_member|a loop bound must be an integer (got 'int[2][3]')"
do
    cf="${pair%%|*}"
    cfmsg="${pair#*|}"
    if "$work/ct-ast" "test/ast/errors/$cf.ct" -o "$work/$cf.c" \
            >"$work/$cf.out" 2>"$work/$cf.err"; then
        bad "range: $cf" "expected a non-zero exit"
    elif grep -Fq "$cfmsg" "$work/$cf.err"; then
        ok "range ($cf)"
    else
        bad "range: $cf" "$(cat "$work/$cf.err")"
    fi
done

# 3) D23-2: `loop(0..b)` is `loop(b)`. The lowering must be identical, banner
#    aside -- line 1 names the input file, so it cannot match.
cat > "$work/lr_count.ct" <<'LREOF'
int main(void)
{
    int n = 3;

    loop(n) {
        n = n + i;
    }
    return n;
}
LREOF
cat > "$work/lr_range.ct" <<'LREOF'
int main(void)
{
    int n = 3;

    loop(0..n) {
        n = n + i;
    }
    return n;
}
LREOF
if "$work/ct-ast" "$work/lr_count.ct" -o "$work/lr_count.c" \
        >"$work/lr_count.out" 2>"$work/lr_count.err" \
   && "$work/ct-ast" "$work/lr_range.ct" -o "$work/lr_range.c" \
        >"$work/lr_range.out" 2>"$work/lr_range.err" \
   && tail -n +2 "$work/lr_count.c" > "$work/lr_count.tail" \
   && tail -n +2 "$work/lr_range.c" > "$work/lr_range.tail" \
   && cmp -s "$work/lr_count.tail" "$work/lr_range.tail"; then
    ok "range (loop(0..n) lowers exactly like loop(n))"
else
    bad "range: 0..n normalisation" \
        "$(cat "$work/lr_count.err" "$work/lr_range.err"; diff -u "$work/lr_count.tail" "$work/lr_range.tail" 2>/dev/null | head -6)"
fi

# 4) The shape: one native `for`, both bounds snapshotted once into private
#    temporaries, and the lower one assigned before the upper one inside `i`'s
#    single initializer -- the comma operator sequences them (C99 §6.5.17)
#    instead of relying on declarator-initializer order (§6.7.8). It must never
#    print as `i < (<expr>)`, which would re-evaluate the bound every round.
if "$work/ct-ast" test/ast/102_loop_range_basic/prog.ct -o "$work/l102c.c" \
        >"$work/l102c.out" 2>"$work/l102c.err" \
   && grep -Fq 'for (int _ct_loop_n_' "$work/l102c.c" \
   && grep -Fq ', i = ((_ct_loop_n_' "$work/l102c.c" \
   && grep -Fq ')), (_ct_loop_hi_' "$work/l102c.c" \
   && grep -Fq ')), _ct_loop_n_' "$work/l102c.c" \
   && grep -Fq '; i < _ct_loop_hi_' "$work/l102c.c" \
   && ! grep -Fq 'i < (' "$work/l102c.c"; then
    ok "range (one for, both bounds assigned left to right by a comma expression)"
else
    bad "range: lowering shape" "$(cat "$work/l102c.err")"
fi

# 5) L22-4 is reused unchanged: a nested range loop shadows the outer `i`.
if "$work/ct-ast" test/ast/106_loop_range_nested/prog.ct -o "$work/lrn.c" \
        >"$work/lrn.out" 2>"$work/lrn.err"; then
    if grep -Fq "warning: loop shadows the outer 'i'; use a native for to name the inner counter" "$work/lrn.err"; then
        ok "range (nested range loop warns in compile mode)"
    else
        bad "range: nested warning" "$(cat "$work/lrn.err")"
    fi
else
    bad "range: nested warning" "expected exit 0; $(cat "$work/lrn.err")"
fi
"$work/ct-ast" check --diagnostics=json test/ast/106_loop_range_nested/prog.ct \
    >"$work/lrn.json" 2>"$work/lrn.json.err"
lrc=$?
if [ "$lrc" -eq 1 ] \
        && grep -Fq '"type":"loop_shadow"' "$work/lrn.json" \
        && grep -Fq '"severity":"error"' "$work/lrn.json"; then
    ok "range (nested range loop is loop_shadow, an error under ct check)"
else
    bad "range: nested JSON" "exit $lrc; $(cat "$work/lrn.json")"
fi

echo
echo "== Phase 24: array range initialisers =="

# 1) Shape: the expansion is a brace list on one line, with one `((int)k)` per
#    element and neither the loop form nor the range source left in it. The
#    fixture owns a hand-written `for` of its own, so the check is scoped to the
#    emitted declaration instead of the whole file.
if "$work/ct-ast" test/ast/109_range_init_basic/prog.ct -o "$work/r109.c" \
        >"$work/r109.out" 2>"$work/r109.err" \
   && grep 'int odd\[\] = {' "$work/r109.c" > "$work/r109.decl" \
   && grep -Fq '((int)1)' "$work/r109.decl" \
   && ! grep -Fq 'for' "$work/r109.decl" \
   && ! grep -Fq '$' "$work/r109.decl" \
   && ! grep -Fq '0..13' "$work/r109.decl"; then
    ok "range (brace list, no loop, no '\$', no '0..13')"
else
    bad "range: expansion shape" "$(cat "$work/r109.err")"
fi

# 2) One element per slot: the initialiser splits into exactly 13 items.
r109n=$(awk -F, '/int odd\[\] = \{/ { print NF }' "$work/r109.c")
if [ "$r109n" = "13" ]; then
    ok "range (13 elements: one per slot)"
else
    bad "range: element count" "counted '$r109n'"
fi

# 3) Byte layer: the expansion is the hand-written list and nothing else. The
#    manual fixture is a plain `{ … }` initialiser, which is copied verbatim, so
#    `cmp` on the declaration pins spacing, parentheses and all 13 `((int)k)`.
if "$work/ct-ast" test/ast/109_range_init_basic/manual.ct -o "$work/r109m.c" \
        >"$work/r109m.out" 2>"$work/r109m.err" \
   && grep 'int odd\[\] = {' "$work/r109.c" > "$work/r109.a" \
   && grep 'int odd\[\] = {' "$work/r109m.c" > "$work/r109.b" \
   && cmp -s "$work/r109.a" "$work/r109.b"; then
    ok "range (byte-identical to the hand-written 13-element list)"
else
    bad "range: byte equivalence" \
        "$(cat "$work/r109m.err"; diff -u "$work/r109.a" "$work/r109.b" 2>/dev/null | head -6)"
fi

# 4) Semantic layer: 109 and its literal twin run separately and print the same
#    bytes -- the values, not just the shape, are the claim.
if "$CC" -std=c99 "$work/r109.c" -o "$work/r109.bin" 2>"$work/r109.cc" \
   && "$work/ct-ast" test/ast/109_range_init_basic/literal.ct -o "$work/r109l.c" \
        >"$work/r109l.out" 2>"$work/r109l.err" \
   && "$CC" -std=c99 "$work/r109l.c" -o "$work/r109l.bin" 2>>"$work/r109.cc" \
   && "$work/r109.bin" >"$work/r109.run" \
   && "$work/r109l.bin" >"$work/r109l.run" \
   && cmp -s "$work/r109.run" "$work/r109l.run"; then
    ok "range (same output as the literal table, byte for byte)"
else
    bad "range: semantic equivalence" \
        "$(cat "$work/r109.cc" "$work/r109l.err"; diff -u "$work/r109.run" "$work/r109l.run" 2>/dev/null | head -6)"
fi

# 5) The payoff: a file-scope `static const` table is an initialiser, not a
#    statement, so it needs no function and no loop.
if "$work/ct-ast" test/ast/110_range_init_static_const/prog.ct -o "$work/r110.c" \
        >"$work/r110.out" 2>"$work/r110.err" \
   && grep -Eq '^static const int sq\[\] = \{ ' "$work/r110.c"; then
    ok "range (file-scope static const table)"
else
    bad "range: file scope" "$(cat "$work/r110.err")"
fi

# 6) `$` and the bound reader: every one of these must be a positioned
#    diagnostic, and none of them may fall back to "undeclared variable".
rng_neg() {
    if "$work/ct-ast" "test/ast/errors/$1.ct" -o "$work/rneg.c" \
            >"$work/rneg.out" 2>"$work/rneg.err"; then
        bad "range: $1" "expected a diagnostic, got exit 0"
    elif grep -Fq "$2" "$work/rneg.err" && ! grep -Fiq 'undeclared' "$work/rneg.err"; then
        ok "range ($1: $2)"
    else
        bad "range: $1" "$(cat "$work/rneg.err")"
    fi
}
rng_neg range_index_outside "unexpected token"
rng_neg range_index_in_dim "'\$' cannot be used in an array dimension"
rng_neg range_index_assigned "'\$' is read-only and only valid in the trailing block"
rng_neg range_index_address "the range index '\$' is not a variable"
rng_neg range_index_address_post "the range index '\$' is not a variable"
rng_neg range_index_address_pre "the range index '\$' is not a variable"
rng_neg range_init_missing_end "a range initializer needs both bounds"
rng_neg range_init_nonliteral_bound "a range bound must be an integer literal (got 'n')"
rng_neg range_init_nonliteral_bound_base "a range bound must be an integer literal (got 'BASE')"
rng_neg range_init_bad_hex "got '0x'"
rng_neg range_init_overflow "a range bound is out of range"
rng_neg range_init_empty "an empty range has no elements"
rng_neg range_init_too_many "too many range elements (limit 1024)"
rng_neg range_init_scalar_decl "a range initializer declares an array"
rng_neg range_init_element_struct "a range initializer cannot initialize 'struct Pair' elements"
rng_neg range_init_dim_mismatch "the array size '4' does not match the range (3 elements)"

# ---- Phase 27: `foreach` statement form ----
# E27-2: every non-iterable shape is refused with its own wording, never with a
# silent exit 0 and never as an `undeclared` fallback.
p27_diag() {
    if "$work/ct-ast" "test/ast/errors/$1.ct" -o "$work/p27.c" \
            >"$work/p27.out" 2>"$work/p27.err"; then
        bad "foreach: $1" "expected a diagnostic, got exit 0"
    elif grep -Fq "$2" "$work/p27.err"; then
        ok "foreach ($1: $2)"
    else
        bad "foreach: $1" "$(cat "$work/p27.err")"
    fi
}
p27_diag foreach_pointer "foreach needs an array or a Vec/Map; 'p' is not iterable"
p27_diag foreach_multidim "foreach does not support multidimensional arrays ('grid')"
p27_diag foreach_param "foreach cannot iterate the array parameter 'a' (its length is lost)"
p27_diag foreach_struct "foreach needs an array or a Vec/Map; 'p' is not iterable"
p27_diag foreach_member "foreach needs a plain array variable"
p27_diag foreach_unsized_global "foreach needs an array with a known length ('ext')"
p27_diag foreach_scope "use of an undeclared variable"
p27_diag foreach_empty "foreach needs a collection expression"
p27_diag foreach_non_block "foreach body must be a block"
p27_diag foreach_fnptr_array "its declarator is not a plain array"

# E27-3: the product is one plain `for`, and the length is read once from
# `sizeof`, so `T a[] = {…}` works without parsing the initialiser.
if "$work/ct-ast" test/ast/132_foreach_array_values/prog.ct -o "$work/p27c.c" \
        >"$work/p27c.out" 2>"$work/p27c.err"; then
    if grep -Fq 'int _ct_foreach_n_0 = (int)(sizeof(nums) / sizeof((nums)[0]));' "$work/p27c.c" \
       && grep -Fq 'for (int _ct_foreach_i_0 = 0; _ct_foreach_i_0 < _ct_foreach_n_0; _ct_foreach_i_0++) {' "$work/p27c.c" \
       && grep -Fq 'int item = (nums)[_ct_foreach_i_0];' "$work/p27c.c"; then
        ok "foreach (expands to one plain for over sizeof)"
    else
        bad "foreach: expansion" "$(grep -n '_ct_foreach' "$work/p27c.c" | head -4)"
    fi
else
    bad "foreach: expansion" "expected exit 0; $(cat "$work/p27c.err")"
fi

# E27-3: the lowered program and a hand-written `for` agree byte for byte.
cat > "$work/p27_twin.ct" <<'P27EOF'
#include <stdio.h>

int main(void)
{
    int nums[5] = {2, 4, 6, 8, 10};
    int s = 0;

    foreach (nums) {
        s = s + item;
    }
    printf("%d\n", s);
    return 0;
}
P27EOF
cat > "$work/p27_hand.ct" <<'P27EOF'
#include <stdio.h>

int main(void)
{
    int nums[5] = {2, 4, 6, 8, 10};
    int s = 0;

    for (int i = 0; i < 5; i++) {
        int item = nums[i];
        s = s + item;
    }
    printf("%d\n", s);
    return 0;
}
P27EOF
if "$work/ct-ast" build "$work/p27_twin.ct" -o "$work/p27_twin" >"$work/p27t.out" 2>"$work/p27t.err" \
   && "$work/ct-ast" build "$work/p27_hand.ct" -o "$work/p27_hand" >"$work/p27h.out" 2>"$work/p27h.err"; then
    if "$work/p27_twin" >"$work/p27_twin.out" && "$work/p27_hand" >"$work/p27_hand.out" \
       && cmp -s "$work/p27_twin.out" "$work/p27_hand.out"; then
        ok "foreach (runtime output matches a hand-written for)"
    else
        bad "foreach: equivalence" "$(cat "$work/p27_twin.out") vs $(cat "$work/p27_hand.out")"
    fi
else
    bad "foreach: equivalence" "$(cat "$work/p27t.err") $(cat "$work/p27h.err")"
fi

# E27-4: nested `foreach` warns in compile mode and becomes an error under
# `ct check`; the wording names `item`, not the loop counter.
if "$work/ct-ast" test/ast/134_foreach_nested_pointer/prog.ct -o "$work/p27n.c" \
        >"$work/p27n.out" 2>"$work/p27n.err"; then
    if grep -Fq "warning: foreach shadows the outer 'item'; use a native for to name the binding" "$work/p27n.err"; then
        ok "foreach (nested item warns in compile mode)"
    else
        bad "foreach: nested warning" "$(cat "$work/p27n.err")"
    fi
else
    bad "foreach: nested warning" "expected exit 0; $(cat "$work/p27n.err")"
fi
"$work/ct-ast" check --diagnostics=json test/ast/134_foreach_nested_pointer/prog.ct \
    >"$work/p27n.json" 2>"$work/p27n.json.err"
p27rc=$?
if [ "$p27rc" -eq 1 ] \
        && grep -Fq '"severity":"error"' "$work/p27n.json" \
        && grep -Fq "foreach shadows the outer 'item'" "$work/p27n.json"; then
    ok "foreach (nested item is an error under ct check)"
else
    bad "foreach: nested JSON" "exit $p27rc; $(cat "$work/p27n.json")"
fi

# ---------------------------------------------------------------------------
# Phase 29: generic structs, inherent impls and the built-in containers.
# The diagnostics are the ones docs/history/design/phase29.md 2.6 freezes; the shape
# assertions pin the C names (D29-7) and the container loop expansion (D29-13).
# ---------------------------------------------------------------------------
p29_diag() {
    # $1 fixture, $2 line:column, $3 frozen message (E29-7). The position and
    # the single-error rule are part of the criterion, so a message that drifts
    # by one token or a second diagnostic is caught here.
    if "$work/ct-ast" "test/ast/errors/$1.ct" -o "$work/p29e.c" \
            >"$work/p29e.out" 2>"$work/p29e.err"; then
        bad "p29: $1" "expected a diagnostic, got exit 0"
    elif ! grep -qF "test/ast/errors/$1.ct:$2: error: $3" "$work/p29e.err"; then
        bad "p29: $1" "missing pinned diagnostic: $(head -2 "$work/p29e.err")"
    elif [ "$(grep -c 'error: ' "$work/p29e.err")" -ne 1 ]; then
        bad "p29: $1" "expected exactly one error: $(cat "$work/p29e.err")"
    else
        ok "p29 ($1)"
    fi
}
p29_diag generic_struct_arity 10:25 "generic struct 'Pair' takes 2 type arguments, 3 given"
p29_diag generic_struct_void 5:13 "type argument 'void' cannot instantiate a generic struct"
p29_diag generic_struct_depth 9:25 "generic type arguments nest deeper than 4"
p29_diag builtin_type_redecl 3:1 "'Vec' is a built-in type and cannot be redeclared"
p29_diag foreach_container_element 7:5 "foreach cannot iterate a container of 'struct MapEntry_char_p_int' (interface, vptr-bearing or container element)"
p29_diag foreach_container_index_write 9:1 "the foreach index 'i' is read-only"
p29_diag foreach_container_redeclare 9:1 "cannot redeclare the foreach binding 'item'"
p29_diag foreach_container_map_i 11:1 "'i' has no meaning in a Map foreach; use item.key / item.value"
p29_diag container_copy 4:5 "a container is moved, not copied; use retain() or a function result"
p29_diag container_own 13:10 "a container cannot hold an 'own' or 'borrow' value"
# E29-12 / S1a-0 C3: the "at most two" language cap is gone. Over-arity is now
# the template's own arity mismatch, judged by the same path for a user template
# and a built-in container; the count in the message is the template's.
p29_diag generic_builtin_arity 5:19 "generic struct 'Vec' takes 1 type arguments, 2 given"
"$work/ct-ast" test/ast/errors/generic_builtin_arity.ct -o "$work/p29a1.c" \
    >"$work/p29a1.out" 2>"$work/p29a1.err"
p29a1_rc=$?
"$work/ct-ast" test/ast/errors/generic_struct_arity.ct -o "$work/p29a2.c" \
    >"$work/p29a2.out" 2>"$work/p29a2.err"
p29a2_rc=$?
if [ "$p29a1_rc" -eq 0 ] || [ "$p29a2_rc" -eq 0 ]; then
    bad "p29: E29-12 arity" "expected both over-arity fixtures to fail"
else
    sed 's/.*error: //' "$work/p29a1.err" | head -1 >"$work/p29a1.msg"
    sed 's/.*error: //' "$work/p29a2.err" | head -1 >"$work/p29a2.msg"
    if [ "$(cat "$work/p29a1.msg")" = "generic struct 'Vec' takes 1 type arguments, 2 given" ] \
       && [ "$(cat "$work/p29a2.msg")" = "generic struct 'Pair' takes 2 type arguments, 3 given" ]; then
        ok "p29 (E29-12 over-arity names the template's own count)"
    else
        bad "p29: E29-12 arity" "$(cat "$work/p29a1.msg" "$work/p29a2.msg" 2>/dev/null)"
    fi
fi

# E29-9: `ct check` and `ct build` report the same frozen diagnostic as the
# compile path. The three modes share the parser, so the first error line must
# be byte-identical.
for p29neg in container_copy container_own \
             generic_builtin_arity generic_struct_arity; do
    "$work/ct-ast" "test/ast/errors/$p29neg.ct" -o "$work/p29md.c" \
        >"$work/p29md1.out" 2>"$work/p29md1.err"
    "$work/ct-ast" check "test/ast/errors/$p29neg.ct" \
        >"$work/p29md2.out" 2>"$work/p29md2.err"
    "$work/ct-ast" build "test/ast/errors/$p29neg.ct" -o "$work/p29md" \
        --outdir "$work/p29mdd" >"$work/p29md3.out" 2>"$work/p29md3.err"
    grep 'error: ' "$work/p29md1.err" | head -1 >"$work/p29md1.msg"
    grep 'error: ' "$work/p29md2.err" | head -1 >"$work/p29md2.msg"
    grep 'error: ' "$work/p29md3.err" | head -1 >"$work/p29md3.msg"
    if cmp -s "$work/p29md1.msg" "$work/p29md2.msg" \
       && cmp -s "$work/p29md1.msg" "$work/p29md3.msg" \
       && [ -s "$work/p29md1.msg" ]; then
        ok "p29 (check/build agree on $p29neg)"
    else
        bad "p29: check/build $p29neg" "$(cat "$work/p29md1.msg" "$work/p29md2.msg" "$work/p29md3.msg" 2>/dev/null)"
    fi
done

# ---------------------------------------------------------------------------
# Phase 33 O1 (A block): bounded generic structs. The three diagnostics are the
# ones docs/design/phase33-draft.md 4 freezes (L33-1/2/3); the compile, check
# and build paths share the parser, so the first error line must agree (E33-20).
# ---------------------------------------------------------------------------
p33_diag() {
    if "$work/ct-ast" "test/ast/errors/$1.ct" -o "$work/p33e.c" \
            >"$work/p33e.out" 2>"$work/p33e.err"; then
        bad "p33: $1" "expected a diagnostic, got exit 0"
    elif ! grep -qF "test/ast/errors/$1.ct:$2: error: $3" "$work/p33e.err"; then
        bad "p33: $1" "missing pinned diagnostic: $(head -2 "$work/p33e.err")"
    elif [ "$(grep -c 'error: ' "$work/p33e.err")" -ne 1 ]; then
        bad "p33: $1" "expected exactly one error: $(cat "$work/p33e.err")"
    else
        ok "p33 ($1)"
    fi
}
p33_diag bound_unsatisfied 11:9 "instance argument 'int' does not satisfy the bound 'Show'"
p33_diag impl_bound_dup 9:9 "impl type parameter 'T' cannot repeat the bound 'Show'"
p33_diag multi_bound 8:17 "a struct type parameter cannot carry more than one bound"
for p33neg in bound_unsatisfied impl_bound_dup multi_bound; do
    "$work/ct-ast" "test/ast/errors/$p33neg.ct" -o "$work/p33md.c" \
        >"$work/p33md1.out" 2>"$work/p33md1.err"
    "$work/ct-ast" check "test/ast/errors/$p33neg.ct" \
        >"$work/p33md2.out" 2>"$work/p33md2.err"
    "$work/ct-ast" build "test/ast/errors/$p33neg.ct" -o "$work/p33mdd" \
        --outdir "$work/p33mdb" >"$work/p33md3.out" 2>"$work/p33md3.err"
    grep 'error: ' "$work/p33md1.err" | head -1 >"$work/p33md1.msg"
    grep 'error: ' "$work/p33md2.err" | head -1 >"$work/p33md2.msg"
    grep 'error: ' "$work/p33md3.err" | head -1 >"$work/p33md3.msg"
    if cmp -s "$work/p33md1.msg" "$work/p33md2.msg" \
       && cmp -s "$work/p33md1.msg" "$work/p33md3.msg" \
       && [ -s "$work/p33md1.msg" ]; then
        ok "p33 (check/build agree on $p33neg)"
    else
        bad "p33: check/build $p33neg" "$(cat "$work/p33md1.msg" "$work/p33md2.msg" "$work/p33md3.msg" 2>/dev/null)"
    fi
done

# E33-7..E33-12 (O2): the positive fixtures run in the behavioural loop above;
# here the negative texts are frozen, `ct check`/`build` must agree on each
# (E33-20), and the generated C must carry no pseudo instance (E33-10a) while
# keeping the measured nested encoding (E33-10b).
p33_diag nested_pattern_depth 3:32 "impl pattern nesting exceeds 4 levels"
# SH-168: 157 nested `<` bring `n` to 158 before the first `>`, so the old
# `>` branch passed `cap - n` as a huge size_t and wrote past the 160-byte
# heap row (ASan: heap-buffer-overflow at parse_pat_arg). The length guard
# must win over the (also true) L33-4 depth flag.
p33_diag impl_pattern_deep157 4:329 "an impl pattern is too long"
p33_diag nested_pattern_wild 5:13 "unsupported impl pattern '_'"
p33_diag nested_pattern_arr 5:13 "unsupported impl pattern 'T[2]'"
p33_diag nested_pattern_ptr 5:13 "unsupported impl pattern 'T*'"
p33_diag nested_pattern_fnptr 5:13 "unsupported impl pattern 'int(*)(int)'"
p33_diag nested_pattern_mismatch 16:1 "no method 'pick' for type 'struct Pair_char_p_Box__int'"
p33_diag nested_pattern_repeat_mismatch 17:1 "no method 'same' for type 'struct Pair_int_Box__long'"

for p33o2 in nested_pattern_depth nested_pattern_wild nested_pattern_arr \
             nested_pattern_ptr nested_pattern_fnptr; do
    "$work/ct-ast" "test/ast/errors/$p33o2.ct" -o "$work/p33o2m.c" \
        >"$work/p33o2m1.out" 2>"$work/p33o2m1.err"
    "$work/ct-ast" check "test/ast/errors/$p33o2.ct" \
        >"$work/p33o2m2.out" 2>"$work/p33o2m2.err"
    "$work/ct-ast" build "test/ast/errors/$p33o2.ct" -o "$work/p33o2md" \
        --outdir "$work/p33o2mb" >"$work/p33o2m3.out" 2>"$work/p33o2m3.err"
    grep 'error: ' "$work/p33o2m1.err" | head -1 >"$work/p33o2m1.msg"
    grep 'error: ' "$work/p33o2m2.err" | head -1 >"$work/p33o2m2.msg"
    grep 'error: ' "$work/p33o2m3.err" | head -1 >"$work/p33o2m3.msg"
    if cmp -s "$work/p33o2m1.msg" "$work/p33o2m2.msg" \
       && cmp -s "$work/p33o2m1.msg" "$work/p33o2m3.msg" \
       && [ -s "$work/p33o2m1.msg" ]; then
        ok "p33 (check/build agree on $p33o2)"
    else
        bad "p33: check/build $p33o2" \
            "$(cat "$work/p33o2m1.msg" "$work/p33o2m2.msg" "$work/p33o2m3.msg" 2>/dev/null)"
    fi
done

rm -rf "$work/p33o2"
mkdir -p "$work/p33o2"
p33o2_bad=""
for p33o2n in 203_nested_pattern 204_nested_pattern_mixed 205_nested_pattern_repeat \
              206_nested_pattern_depth3; do
    if ! "$work/ct-ast" "test/ast/$p33o2n/prog.ct" -o "$work/p33o2/$p33o2n.c" \
            >"$work/p33o2/$p33o2n.out" 2>"$work/p33o2/$p33o2n.err"; then
        p33o2_bad="$p33o2_bad $p33o2n:compile"
    elif grep -qF 'struct Box_T' "$work/p33o2/$p33o2n.c"; then
        p33o2_bad="$p33o2_bad $p33o2n:pseudo"
    fi
done
if [ -n "$p33o2_bad" ]; then
    bad "p33: E33-10a" "pseudo instance or build failure:$p33o2_bad"
else
    ok "p33 (E33-10a no pseudo instance)"
fi

if grep -qF 'Box_Box__int' "$work/p33o2/206_nested_pattern_depth3.c" \
   && ! grep -qF 'Box_Box_int' "$work/p33o2/206_nested_pattern_depth3.c"; then
    ok "p33 (E33-10b nested encoding)"
else
    bad "p33: E33-10b" \
        "$(grep -o 'Box_Box[A-Za-z_]*int' "$work/p33o2/206_nested_pattern_depth3.c" | sort -u | tr '\n' ' ')"
fi

if grep -qF 'Box_Box__Circle_depth' "$work/p33o2/203_nested_pattern.c"; then
    ok "p33 (E33-7 nested dispatch keeps the instance prefix)"
else
    bad "p33: E33-7" \
        "$(grep -o 'Box_Box_[A-Za-z_]*' "$work/p33o2/203_nested_pattern.c" | sort -u | tr '\n' ' ')"
fi

# E33-3: the literal `Box<Box<Circle>>` lives in ast/201_bounded_nested, whose
# runnable path also proves no vptr is needed; the same shape under `int` is
# L33-1 through `errors/bound_unsatisfied`'s single-argument form.

# E33-4: an inherited bound body names the vtable and never reads a vptr; the
# only allowed occurrence is an interface assignment, which this body has none
# of. Everything else in the extracted function fails the slice.
rm -rf "$work/p33o4"
mkdir -p "$work/p33o4"
if ! "$work/ct-ast" test/ast/202_bound_inherit/prog.ct -o "$work/p33o4/prog.c" \
        >"$work/p33o4/out" 2>"$work/p33o4/err"; then
    bad "p33: E33-4 body" "$(head -2 "$work/p33o4/err")"
else
    awk '/Box_Circle_show\(void \*self\)/ { inb = 1 } inb { print } inb && /^\}/ { exit }' \
        "$work/p33o4/prog.c" >"$work/p33o4/body"
    if ! grep -qF "ct_Circle_Show_vtable" "$work/p33o4/body"; then
        bad "p33: E33-4 body" "no static dispatch in: $(cat "$work/p33o4/body")"
    elif grep -v '\.__show_vptr =' "$work/p33o4/body" | grep -q '__show_vptr'; then
        bad "p33: E33-4 body" "a vptr is read: $(cat "$work/p33o4/body")"
    else
        ok "p33 (E33-4 static dispatch, no vptr)"
    fi
fi

# E29-5 / L29-W1: a project-local `vendor/std` is shadowed by the built-in
# layer, with one warning, and the decoy module inside it is never read.
repo_root=$(pwd)
( cd test/modules/p29_builtin_std \
  && CT_CORE_DIR="$repo_root/lib/core" "$work/ct-ast" main.ct -o "$work/p29w1.c" ) \
  >"$work/p29w1.out" 2>"$work/p29w1.err"
if [ $? -eq 0 ] \
   && grep -Fq "the built-in Vec/Map supersede a project-local 'vendor/std' (ignored)" "$work/p29w1.err" \
   && grep -Fq "struct Vec_int" "$work/p29w1.c"; then
    if cc -Wall -Wextra -std=c99 "$work/p29w1.c" -o "$work/p29w1" \
            >"$work/p29w1.cc.out" 2>"$work/p29w1.cc.err" \
       && "$work/p29w1" >"$work/p29w1.run" 2>&1 \
       && cmp -s "$work/p29w1.run" test/modules/p29_builtin_std/expected.out; then
        ok "p29 (builtin_std shadow warning)"
    else
        bad "p29: builtin_std" "$(head -2 "$work/p29w1.cc.err")"
    fi
else
    bad "p29: builtin_std" "$(head -2 "$work/p29w1.err")"
fi

# E29-5: the built-in layer is containers only -- `std::str` still needs
# `ct get std`, so an uninstalled module must not resolve.
if "$work/ct-ast" build test/modules/p29_builtin_std/needs_std.ct -o "$work/p29e5" \
        >"$work/p29e5.out" 2>"$work/p29e5.err"; then
    bad "p29: builtin_std scope" "expected a resolve failure for std::str"
elif grep -Fq "cannot resolve import 'std/str'" "$work/p29e5.err"; then
    ok "p29 (builtin_std is containers only)"
else
    bad "p29: builtin_std scope" "$(head -2 "$work/p29e5.err")"
fi

# E29-5 on the `ct build` path: the same fixture (no import, no `ct get`) must
# compile as a multi-unit build, link, run and warn about `vendor/std`.
( cd test/modules/p29_builtin_std \
  && CT_CORE_DIR="$repo_root/lib/core" "$work/ct-ast" build main.ct \
       -o "$work/p29w1b" --outdir "$work/p29w1bd" ) \
  >"$work/p29w1b.out" 2>"$work/p29w1b.err"
if [ $? -eq 0 ] \
   && grep -Fq "the built-in Vec/Map supersede a project-local 'vendor/std' (ignored)" "$work/p29w1b.err" \
   && grep -Fq "struct Vec_int" "$work/p29w1bd/Vec.h" \
   && "$work/p29w1b" >"$work/p29w1b.run" 2>&1 \
   && cmp -s "$work/p29w1b.run" test/modules/p29_builtin_std/expected.out; then
    ok "p29 (builtin_std in ct build)"
else
    bad "p29: builtin_std build" "$(head -3 "$work/p29w1b.err")"
fi

# E29-13 / B6: P34 S1b — L26-2 is lifted. A `pub` generic function in a `.h.ct`
# header now compiles, links and runs: the consumer emits its own `static`
# instance while the header unit writes none. The old negative fixture is gone
# and this positive case replaces it (E34-1).
rm -rf "$work/p34g"
if "$work/ct-ast" build test/modules/p34_pub_generic/main.ct -o "$work/p34g" \
        >"$work/p34g.out" 2>"$work/p34g.err" \
   && "$work/p34g" >"$work/p34g.stdout" 2>&1 \
   && cmp -s "$work/p34g.stdout" test/modules/p34_pub_generic/expected.out; then
    ok "p29→p34 (a pub generic function runs across units)"
else
    bad "p29→p34 pub generic" "$(cat "$work/p34g.err" "$work/p34g.stdout" 2>/dev/null)"
fi

# P34 S2b: each unit numbers its own static instances from one. The owner
# (lib.h.ct) instantiates id<long> and the consumer (main.ct) id<int>; both
# must spell their copy id__ct1. Before S2b the consumer leaked the global
# counter and got id__ct2.
rm -rf "$work/p34g-emit"
mkdir -p "$work/p34g-emit"
if "$work/ct-ast" build --emit-c test/modules/p34_pub_generic/main.ct \
        -o "$work/p34g-emit" >"$work/p34ge.out" 2>"$work/p34ge.err" \
   && grep -q 'id__ct1' "$work/p34g-emit/main.c" \
   && ! grep -q 'id__ct2' "$work/p34g-emit/main.c"; then
    ok "p34 S2b (consumer instance is id__ct1, per-owner numbering)"
else
    bad "p34 S2b per-owner numbering" \
        "$(cat "$work/p34ge.err" 2>/dev/null | head -2) :: $(grep -oE 'id__ct[0-9_]+' "$work/p34g-emit/main.c" 2>/dev/null | sort -u | tr '\n' ' ')"
fi

# 144: one C struct per instance, and an inherent method per instance.
"$work/ct-ast" test/ast/144_generic_struct_user/prog.ct -o "$work/p29s.c" \
    >"$work/p29s.out" 2>"$work/p29s.err"
if [ $? -ne 0 ]; then
    bad "p29: generic struct shape" "ct-ast failed: $(head -3 "$work/p29s.err")"
elif ! grep -q 'struct Stack_int {' "$work/p29s.c"; then
    bad "p29: generic struct shape" "no struct Stack_int"
elif ! grep -q 'struct Stack_char_p {' "$work/p29s.c"; then
    bad "p29: generic struct shape" "no struct Stack_char_p"
elif ! grep -q 'Stack_int_top(' "$work/p29s.c"; then
    bad "p29: generic struct shape" "inherent method is not <Instance>_<method>"
else
    ok "p29 (generic struct instances and inherent method names)"
fi

# E29-1: two instances of the same user template become two distinct C tags,
# each with its fields substituted (`Pair<int, char *>` and `Pair<int, int>`).
"$work/ct-ast" test/ast/138_generic_struct/prog.ct -o "$work/p29g.c" \
    >"$work/p29g.out" 2>"$work/p29g.err"
if [ $? -ne 0 ]; then
    bad "p29: pair tags" "ct-ast failed: $(head -3 "$work/p29g.err")"
elif ! grep -q 'struct Pair_int_char_p {' "$work/p29g.c"; then
    bad "p29: pair tags" "no struct Pair_int_char_p"
elif ! grep -q 'struct Pair_int_int {' "$work/p29g.c"; then
    bad "p29: pair tags" "no struct Pair_int_int"
else
    ok "p29 (two instances, two distinct tags)"
fi

# 147: a pattern argument narrows the impl; `use` keeps the trait/vptr path.
"$work/ct-ast" test/ast/147_generic_impl/prog.ct -o "$work/p29i.c" \
    >"$work/p29i.out" 2>"$work/p29i.err"
if [ $? -ne 0 ]; then
    bad "p29: generic impl" "ct-ast failed: $(head -3 "$work/p29i.err")"
elif ! grep -q 'Pair_int_int_second(' "$work/p29i.c"; then
    bad "p29: generic impl" "no Pair_int_int_second"
elif ! grep -q 'Stack_int_Show_show(' "$work/p29i.c"; then
    bad "p29: generic impl" "no Stack_int_Show_show"
elif ! grep -q 'ct_Stack_int_Show_vtable' "$work/p29i.c"; then
    bad "p29: generic impl" "the use block published no vtable"
else
    ok "p29 (impl pattern narrows, use keeps the vtable)"
fi

# 140/141: the container loop reads its length once and steps through the
# inherent getter; only an array or a `Vec` prints the `i` binding.
"$work/ct-ast" test/ast/140_foreach_vec/prog.ct -o "$work/p29v.c" \
    >"$work/p29v.out" 2>"$work/p29v.err"
if [ $? -ne 0 ]; then
    bad "p29: foreach Vec" "ct-ast failed: $(head -3 "$work/p29v.err")"
elif ! grep -q 'Vec_int_get(_ct_foreach_c_' "$work/p29v.c"; then
    bad "p29: foreach Vec" "the loop does not call Vec_int_get"
elif ! grep -q 'int i = _ct_foreach_i_' "$work/p29v.c"; then
    bad "p29: foreach Vec" "no i binding"
elif ! grep -q '_ct_foreach_n_' "$work/p29v.c"; then
    bad "p29: foreach Vec" "the length is not snapshotted before the loop"
elif ! grep -q '(void)i;' "$work/p29v.c"; then
    bad "p29: foreach Vec" "i is not voided"
else
    ok "p29 (foreach Vec walks get with an i binding)"
fi
"$work/ct-ast" test/ast/141_foreach_map/prog.ct -o "$work/p29m.c" \
    >"$work/p29m.out" 2>"$work/p29m.err"
if [ $? -ne 0 ]; then
    bad "p29: foreach Map" "ct-ast failed: $(head -3 "$work/p29m.err")"
elif ! grep -q 'Map_char_p_int_entry(_ct_foreach_c_' "$work/p29m.c"; then
    bad "p29: foreach Map" "the loop does not call Map_char_p_int_entry"
elif grep -q 'int i = _ct_foreach_i_' "$work/p29m.c"; then
    bad "p29: foreach Map" "a Map body must not bind i"
else
    ok "p29 (foreach Map walks entry without an index)"
fi
# E29-3: two compilations of the same input agree byte for byte, and two runs
# of the linked program print the same bytes (the Map keeps insertion order).
"$work/ct-ast" test/ast/141_foreach_map/prog.ct -o "$work/p29m2.c" \
    >"$work/p29m2.out" 2>"$work/p29m2.err" \
  && cc -Wall -Wextra -std=c99 "$work/p29m.c" -o "$work/p29m" \
    >"$work/p29mcc.out" 2>"$work/p29mcc.err" \
  && "$work/p29m" >"$work/p29mrun1.out" 2>&1 \
  && "$work/p29m" >"$work/p29mrun2.out" 2>&1
if [ $? -ne 0 ]; then
    bad "p29: Map determinism" "$(head -2 "$work/p29m2.err" "$work/p29mcc.err")"
elif ! cmp -s "$work/p29m.c" "$work/p29m2.c"; then
    bad "p29: Map determinism" "two compilations differ"
elif ! cmp -s "$work/p29mrun1.out" "$work/p29mrun2.out"; then
    bad "p29: Map determinism" "two runs differ"
else
    ok "p29 (Map: two builds and two runs agree)"
fi

# 139: `>>` closes two argument lists; the compressed name stays stable.
"$work/ct-ast" test/ast/139_generic_struct_two/prog.ct -o "$work/p29n.c" \
    >"$work/p29n.out" 2>"$work/p29n.err"
if [ $? -ne 0 ]; then
    bad "p29: nested arguments" "ct-ast failed: $(head -3 "$work/p29n.err")"
elif ! grep -q 'struct Box_Box__Box____int {' "$work/p29n.c"; then
    bad "p29: nested arguments" "no Box_Box__Box____int"
else
    ok "p29 (>> splits, nested instance name is stable)"
fi

# Cross-unit: the template's unit publishes the instance definitions, and a
# second unit that names the same instance does not redefine it (D29-9).
p29mod_src=test/modules/p29_generic_struct
rm -rf "$work/p29mod"
mkdir -p "$work/p29mod"
if ! "$work/ct-ast" build --emit-c -I "$p29mod_src" "$p29mod_src/main.ct" -o "$work/p29mod" \
        >"$work/p29mod.out" 2>"$work/p29mod.err"; then
    bad "p29: cross-unit instances" "$(head -3 "$work/p29mod.err")"
elif [ "$(grep -c 'struct Pair_int_int {' "$work/p29mod/shapes.h")" -ne 1 ]; then
    bad "p29: cross-unit instances" "shapes.h does not publish the instance once"
elif grep -q 'struct Pair_int_int {' "$work/p29mod/two.h"; then
    bad "p29: cross-unit instances" "two.h redefines the instance"
elif ! "$CC" -Wall -Wextra -std=c99 -I "$work/p29mod" "$work/p29mod"/*.c \
        -o "$work/p29mod.bin" 2>"$work/p29mod.cc"; then
    bad "p29: cross-unit instances" "$(head -3 "$work/p29mod.cc")"
elif ! "$work/p29mod.bin" >"$work/p29mod.stdout" 2>&1 \
        || ! cmp -s "$work/p29mod.stdout" "$p29mod_src/expected.out"; then
    bad "p29: cross-unit instances" "$(cat "$work/p29mod.stdout")"
else
    ok "p29 (the template's unit publishes the instance; a second unit reuses it)"
fi

# ---- Phase 29 P29: the range initialiser builds a `Vec<T>` ----
# P29-1/P29-3: `4..8 { $ * $ }` is pure lowering -- the emitter writes a
# composite literal and hands it to `Vec_<enc>_from`, and the container's fields
# never enter the compiler (the generated `.c` has no `->h` / `->data` here).
"$work/ct-ast" examples/26_range_vec/range_vec.ct -o "$work/p29rv.c" \
    >"$work/p29rv.out" 2>"$work/p29rv.err"
if [ $? -ne 0 ]; then
    bad "p29 P29-1: range Vec" "ct-ast failed: $(head -3 "$work/p29rv.err")"
elif ! grep -Fq 'Vec_int_from((int[4]){ ' "$work/p29rv.c"; then
    bad "p29 P29-1: range Vec" "no composite literal handed to Vec_int_from"
elif ! grep -Fq 'Vec_Str_from(' "$work/p29rv.c"; then
    bad "p29 P29-1: range Vec" "the static entry is not callable from source"
elif ! "$CC" -Wall -Wextra -std=c99 "$work/p29rv.c" -o "$work/p29rv.bin" \
        2>"$work/p29rv.cc" \
      || ! "$work/p29rv.bin" >"$work/p29rv.run" 2>&1; then
    bad "p29 P29-1: range Vec" "$(head -4 "$work/p29rv.cc")"
elif ! diff -u examples/26_range_vec/range_vec.expected.out "$work/p29rv.run" \
        >"$work/p29rv.diff"; then
    bad "p29 P29-1: range Vec" "$(head -6 "$work/p29rv.diff")"
else
    ok "p29 P29-1 (range initialiser builds a Vec through the entry)"
fi
# P29-2: `$` scope, empty range, the 1024 cap and a `Map` target each keep a
# single positioned diagnostic -- never an `undeclared` fallback.
# $1 fixture name, $2 expected wording, $3 its `line:col`. A negative fixture is
# only evidence when the diagnostic is the promised one, positioned, and the
# single error -- not an `undeclared` fallback or a cascade.
p29_neg() {
    if "$work/ct-ast" "test/ast/errors/$1.ct" -o "$work/p29neg.c" \
            >"$work/p29neg.out" 2>"$work/p29neg.err"; then
        bad "p29: $1" "expected a diagnostic, got exit 0"
    elif ! grep -Fq "$2" "$work/p29neg.err"; then
        bad "p29: $1" "$(cat "$work/p29neg.err")"
    elif grep -Fiq 'undeclared' "$work/p29neg.err"; then
        bad "p29: $1" "fell back to 'undeclared': $(cat "$work/p29neg.err")"
    elif [ "$(grep -c 'error:' "$work/p29neg.err")" -ne 1 ]; then
        bad "p29: $1" "expected exactly one diagnostic: $(cat "$work/p29neg.err")"
    elif ! grep -Fq "test/ast/errors/$1.ct:$3: error:" "$work/p29neg.err"; then
        bad "p29: $1" "expected the diagnostic at $3: $(cat "$work/p29neg.err")"
    else
        ok "p29 ($1: $2 at $3)"
    fi
}
p29_neg range_vec_index_scope "unexpected token" 8:9
p29_neg range_vec_empty "an empty range has no elements" 6:18
p29_neg range_vec_too_many "too many range elements (limit 1024)" 6:18
p29_neg range_vec_map_target "a range initializer declares an array" 6:26
p29_neg impl_static_trait "a static method cannot implement a trait" 13:5
p29_neg generic_impl_missing_method "no method 'nope' for type 'struct Pair_int_int'" 20:1
p29_neg container_vptr_struct "interface and vptr-bearing values cannot be stored in a container" 13:14
# ---- Phase 31 S11b: the `Vec` brace initializer's local boundaries ----
# Five boundaries keep one positioned diagnostic each: a known element type
# that does not fit (L31-6), an element whose type cannot be pinned (L31-7), a
# nested brace list (L31-9), a file-scope list (L31-10) and an assignment
# (L31-11). The 1024 cap (L31-8) is generated below so the fixture stays
# compact, and 1024 elements stay a positive case.
p29_neg L31_6_vec_elem_type "initializer element 1 has type 'char *', expected 'int'" 5:19
p29_neg L31_7_vec_elem_unknown "cannot determine the type of initializer element 1" 7:19
p29_neg L31_9_vec_nested_brace "a brace list cannot appear inside another brace initializer; build the inner container first" 5:24
p29_neg L31_10_vec_global_brace "a Vec brace initializer is only supported in a local declaration" 3:14
p29_neg L31_11_vec_brace_assign "a brace list is not an expression; use Vec<T>::from or push" 6:9
# Phase 31 O3 (E31-10): the five write forms of a subscript each report once,
# at the subscript's own position, with the read-only / address text.
p29_neg L31_3_vec_compound "a Vec subscript is read-only; use set(i, v)" 8:6
p29_neg L31_3_vec_inc "a Vec subscript is read-only; use set(i, v)" 7:6
p29_neg L31_3_vec_member_assign "a Vec subscript is read-only; use set(i, v)" 16:6
p29_neg L31_5_vec_addr "cannot take the address of a container subscript; bind it to a local first" 7:16
# S20b review: the instance tag is a C struct name, and a nested key is
# reported by that tag.
p29_neg L31_inst_tag_collision "the instance name 'Vec_int' collides with a declared struct" 11:14
p29_neg L31_nested_map_key "Map does not support key type 'struct Vec_int' (key types: int, long, char *, String)" 7:24
# ---- Phase 31 S23a: a borrowed view carries no ownership ----
# The bit lives on the local symbol and is set from `get` / `entry` / `foreach
# item` (and propagated through an assignment), so every release form below is
# refused at the method name rather than at a later C error.
p29_neg L31_14_borrowed_release "cannot release a borrowed container view; call retain() first" 11:7
p29_neg L31_14_copy_release "cannot release a borrowed container view; call retain() first" 14:7
p29_neg L31_14_copy_init "cannot release a borrowed container view; call retain() first" 12:7
p29_neg L31_14_assign "cannot release a borrowed container view; call retain() first" 12:7
p29_neg L31_13_foreach_release "cannot release a borrowed container view; call retain() first" 11:14
p29_neg L31_14_chain_release "cannot release a borrowed container view; call retain() first" 10:14
# ---- Phase 31 S23b: no mutation while iterating, no stale view ----
# Each fixture carries exactly one item, so the automatic sweep above and the
# pinned text below both see a single positioned diagnostic.
p29_neg L31_22_clear "cannot mutate the container being iterated; take a copy or collect the indices first" 8:12
p29_neg L31_22_remove "cannot mutate the container being iterated; take a copy or collect the indices first" 8:11
p29_neg L31_22_set "cannot mutate the container being iterated; take a copy or collect the indices first" 8:12
p29_neg L31_22_put "cannot mutate the container being iterated; take a copy or collect the indices first" 8:11
p29_neg L31_22_push "cannot mutate the container being iterated; take a copy or collect the indices first" 8:12
p29_neg L31_23_get_ptr "a borrowed view is invalidated by a later mutation of its container; copy it with retain() first" 9:21
p29_neg L31_23_entry "a borrowed view is invalidated by a later mutation of its container; copy it with retain() first" 11:13
# 1025 elements: the cap refuses the list before any element is materialised.
{
    printf 'int main(void)\n{\n    Vec<int> v = {'
    i=1
    while [ "$i" -le 1025 ]; do
        if [ "$i" -gt 1 ]; then printf ', '; fi
        printf '1'
        i=$((i + 1))
    done
    printf '};\n    return v.len();\n}\n'
} >"$work/p31b1025.ct"
if "$work/ct-ast" "$work/p31b1025.ct" -o "$work/p31b1025.c" \
        >"$work/p31b1025.out" 2>"$work/p31b1025.err"; then
    bad "p31 L31-8: 1025 elements" "expected a diagnostic, got exit 0"
elif ! grep -Fq 'too many initializer elements (limit 1024)' "$work/p31b1025.err"; then
    bad "p31 L31-8: 1025 elements" "$(cat "$work/p31b1025.err")"
elif [ "$(grep -c 'error:' "$work/p31b1025.err")" -ne 1 ]; then
    bad "p31 L31-8: 1025 elements" "expected exactly one diagnostic: $(cat "$work/p31b1025.err")"
else
    ok "p31 (L31-8: a 1025-element list is refused at the cap)"
fi
# 1024 elements remain a positive case and run.
{
    printf '#include <stdio.h>\n\nint main(void)\n{\n    Vec<int> v = {'
    i=1
    while [ "$i" -le 1024 ]; do
        if [ "$i" -gt 1 ]; then printf ', '; fi
        printf '1'
        i=$((i + 1))
    done
    printf '};\n    printf("%%d\\n", v.len());\n    v.release();\n    return 0;\n}\n'
} >"$work/p31b1024.ct"
"$work/ct-ast" "$work/p31b1024.ct" -o "$work/p31b1024.c" \
    >"$work/p31b1024.out" 2>"$work/p31b1024.err"
if [ $? -ne 0 ]; then
    bad "p31 1024 elements" "ct-ast failed: $(head -3 "$work/p31b1024.err")"
elif ! "$CC" -Wall -Wextra -std=c99 "$work/p31b1024.c" -o "$work/p31b1024.bin" \
        2>"$work/p31b1024.cc" \
      || ! "$work/p31b1024.bin" >"$work/p31b1024.run" 2>&1; then
    bad "p31 1024 elements" "$(head -4 "$work/p31b1024.cc")"
elif ! grep -qx '1024' "$work/p31b1024.run"; then
    bad "p31 1024 elements" "$(cat "$work/p31b1024.run")"
else
    ok "p31 (a 1024-element list builds and reports its length)"
fi

# ---- Phase 31 S16b: the `Map` literal's boundaries ----
# The key slot (L31-17), a file-scope list (L31-19) and an assignment (L31-20)
# each keep one positioned diagnostic. The 1024 cap (L31-18) is generated below
# so the fixture stays compact, and 1024 items stay a positive case.
p29_neg L31_17_map_key_type "initializer item 1 has key type 'int', expected 'char *'" 5:27
p29_neg L31_16_map_dup_enum "duplicate key 'RED' in a Map initializer (first at line 7)" 7:41
p29_neg L31_16_map_dup_int_fold "duplicate key '2' in a Map initializer (first at line 5)" 5:34
p29_neg L31_16_map_dup_str_escape "duplicate key 'a' in a Map initializer (first at line 5)" 5:38
p29_neg L31_16_map_dup_str_concat "duplicate key 'ab' in a Map initializer (first at line 5)" 5:39
p29_neg L31_19_map_global_brace "a Map brace initializer is only supported in a local declaration" 3:22
p29_neg L31_20_map_brace_assign "a brace list is not an expression; use Map<K, V>::from or put" 6:9
{
    printf 'int main(void)\n{\n    Map<int, int> m = {'
    i=1
    while [ "$i" -le 1025 ]; do
        if [ "$i" -gt 1 ]; then printf ', '; fi
        printf '%d: 1' "$i"
        i=$((i + 1))
    done
    printf '};\n    return m.len();\n}\n'
} >"$work/p31m1025.ct"
if "$work/ct-ast" "$work/p31m1025.ct" -o "$work/p31m1025.c" \
        >"$work/p31m1025.out" 2>"$work/p31m1025.err"; then
    bad "p31 L31-18: 1025 items" "expected a diagnostic, got exit 0"
elif ! grep -Fq 'too many initializer items (limit 1024)' "$work/p31m1025.err"; then
    bad "p31 L31-18: 1025 items" "$(cat "$work/p31m1025.err")"
elif [ "$(grep -c 'error:' "$work/p31m1025.err")" -ne 1 ]; then
    bad "p31 L31-18: 1025 items" "expected exactly one diagnostic: $(cat "$work/p31m1025.err")"
else
    ok "p31 (L31-18: a 1025-item map is refused at the cap)"
fi
{
    printf '#include <stdio.h>\n\nint main(void)\n{\n    Map<int, int> m = {'
    i=1
    while [ "$i" -le 1024 ]; do
        if [ "$i" -gt 1 ]; then printf ', '; fi
        printf '%d: 1' "$i"
        i=$((i + 1))
    done
    printf '};\n    printf("%%d\\n", m.len());\n    m.release();\n    return 0;\n}\n'
} >"$work/p31m1024.ct"
"$work/ct-ast" "$work/p31m1024.ct" -o "$work/p31m1024.c" \
    >"$work/p31m1024.out" 2>"$work/p31m1024.err"
if [ $? -ne 0 ]; then
    bad "p31 1024 map items" "ct-ast failed: $(head -3 "$work/p31m1024.err")"
elif ! "$CC" -Wall -Wextra -std=c99 "$work/p31m1024.c" -o "$work/p31m1024.bin" \
        2>"$work/p31m1024.cc" \
      || ! "$work/p31m1024.bin" >"$work/p31m1024.run" 2>&1; then
    bad "p31 1024 map items" "$(head -4 "$work/p31m1024.cc")"
elif ! grep -qx '1024' "$work/p31m1024.run"; then
    bad "p31 1024 map items" "$(cat "$work/p31m1024.run")"
else
    ok "p31 (a 1024-item map builds and reports its length)"
fi

# ---- Phase 29 V29-1: separate key blocks, no `sizeof` guess ----
# A `long` key is as wide as a pointer on LP64, so the generic block compares it
# by bytes; the `char *` block declared first owns `put` / `get` / `remove` for
# string keys and the emitter skips the shadowed duplicates.
cat >"$work/p29ml.ct" <<'EOF'
int main(void)
{
    Map<long, int> m;
    m.h = 0;
    return m.put(1L, 2) - 1;
}
EOF
"$work/ct-ast" "$work/p29ml.ct" -o "$work/p29ml.c" >"$work/p29ml.out" 2>"$work/p29ml.err"
if [ $? -ne 0 ]; then
    bad "p29 V29-1: Map<long>" "ct-ast failed: $(head -3 "$work/p29ml.err")"
elif [ "$(grep -c 'Map_long_int_put(void \*self' "$work/p29ml.c")" -ne 1 ]; then
    bad "p29 V29-1: Map<long>" "expected exactly one definition of Map_long_int_put"
elif grep -q 'strcmp' "$work/p29ml.c"; then
    bad "p29 V29-1: Map<long>" "the generated C still compares a long key with strcmp"
elif ! grep -q 'memcmp' "$work/p29ml.c"; then
    bad "p29 V29-1: Map<long>" "the generated C does not compare the long key by bytes"
else
    ok "p29 V29-1 (a long key takes the byte comparison; no strcmp in the product)"
fi
# The `char *` key block is a dedicated impl, so its probe uses a local
# fixture: LANG-30 moved example 27 to `Map<String, int>` and the example is
# no longer the place where the char-pointer block is exercised.
cat >"$work/p29mk.ct" <<'EOF'
int main(void)
{
    Map<char *, int> m;
    m.h = 0;
    m.put("a", 1);
    return *m.get("a") - 1;
}
EOF
"$work/ct-ast" "$work/p29mk.ct" -o "$work/p29mk.c" \
    >"$work/p29mk.out" 2>"$work/p29mk.err"
if [ $? -ne 0 ]; then
    bad "p29 V29-1: Map keys" "ct-ast failed: $(head -3 "$work/p29mk.err")"
elif [ "$(grep -c 'Map_char_p_int_put(void \*self' "$work/p29mk.c")" -ne 1 ]; then
    bad "p29 V29-1: Map keys" "the string and the generic block both emitted Map_char_p_int_put"
elif [ "$(grep -c 'Map_char_p_int_get(void \*self' "$work/p29mk.c")" -ne 1 ]; then
    bad "p29 V29-1: Map keys" "the string and the generic block both emitted Map_char_p_int_get"
else
    ok "p29 V29-1 (int / long / char * keys: one definition each)"
fi
"$work/ct-ast" examples/27_map_keys/map_keys.ct -o "$work/p29mk2.c" \
    >"$work/p29mk2.out" 2>"$work/p29mk2.err"
if [ $? -ne 0 ]; then
    bad "p29 V29-1: Map keys example" "ct-ast failed: $(head -3 "$work/p29mk2.err")"
elif [ "$(grep -c 'Map_String_int_put(void \*self' "$work/p29mk2.c")" -ne 1 ]; then
    bad "p29 V29-1: Map keys example" "expected exactly one Map_String_int_put definition"
elif ! "$CC" -Wall -Wextra -std=c99 "$work/p29mk2.c" -o "$work/p29mk2.bin" \
        2>"$work/p29mk2.cc" \
      || ! "$work/p29mk2.bin" >"$work/p29mk2.run" 2>&1; then
    bad "p29 V29-1: Map keys example" "$(head -4 "$work/p29mk2.cc")"
elif ! diff -u examples/27_map_keys/map_keys.expected.out "$work/p29mk2.run" \
        >"$work/p29mk2.diff"; then
    bad "p29 V29-1: Map keys example" "$(head -6 "$work/p29mk2.diff")"
else
    ok "p29 V29-1 (String key block: one definition, expected output)"
fi
p29_neg map_key_bad "Map does not support key type 'char' (key types: int, long, char *, String)" 6:20

# ---- Phase 29 V29-2: a released handle cannot be released twice ----
# `v.retain()` makes a second handle; releasing `v` twice must not decrement the
# count the sibling still owns (that freed the buffer while `w` was live).
cat >"$work/p29dr.ct" <<'EOF'
#include <stdio.h>

int main(void)
{
    Vec<int> v;
    Vec<int> w;
    v.h = 0;
    v.push(41);
    w = v.retain();
    v.release();
    printf("sibling %d\n", w.len());
    fflush(stdout);
    v.release();
    printf("unreachable\n");
    return 0;
}
EOF
if ! "$work/ct-ast" "$work/p29dr.ct" -o "$work/p29dr.c" >"$work/p29dr.out" 2>"$work/p29dr.err"; then
    bad "p29 V29-2: double release" "ct-ast failed: $(head -3 "$work/p29dr.err")"
elif ! "$CC" -Wall -Wextra -std=c99 "$work/p29dr.c" -o "$work/p29dr.bin" \
        2>"$work/p29dr.cc"; then
    bad "p29 V29-2: double release" "$(head -4 "$work/p29dr.cc")"
else
    { "$work/p29dr.bin" >"$work/p29dr.run" 2>"$work/p29dr.stderr"; p29dr_rc=$?; } 2>/dev/null
    if [ "$p29dr_rc" -eq 0 ]; then
        bad "p29 V29-2: double release" "a second release on a released handle exited 0"
    elif ! grep -Fq 'sibling 1' "$work/p29dr.run"; then
        bad "p29 V29-2: double release" "the retained sibling was not readable: $(cat "$work/p29dr.run")"
    elif ! grep -Fq 'Vec: release on a released handle' "$work/p29dr.stderr"; then
        bad "p29 V29-2: double release" "$(cat "$work/p29dr.stderr")"
    else
        ok "p29 V29-2 (a second release aborts; the retained sibling stays readable)"
    fi
fi

# ---- Phase 30: the receiver-context block (`expr into { … }`) ----
p30_neg() {
    if "$work/ct-ast" "test/ast/errors/$1.ct" -o "$work/p30neg.c" \
            >"$work/p30neg.out" 2>"$work/p30neg.err"; then
        bad "p30: $1" "expected a diagnostic, got exit 0"
    elif ! grep -Fq "$2" "$work/p30neg.err"; then
        bad "p30: $1" "$(cat "$work/p30neg.err")"
    elif grep -Fiq 'undeclared' "$work/p30neg.err"; then
        bad "p30: $1" "fell back to 'undeclared': $(cat "$work/p30neg.err")"
    elif [ "$(grep -c 'error:' "$work/p30neg.err")" -ne 1 ]; then
        bad "p30: $1" "expected exactly one diagnostic: $(cat "$work/p30neg.err")"
    elif ! grep -Fq "test/ast/errors/$1.ct:$3: error:" "$work/p30neg.err"; then
        bad "p30: $1" "expected the diagnostic at $3: $(cat "$work/p30neg.err")"
    else
        ok "p30 ($1: $2 at $3)"
    fi
}
p30_neg into_not_allowed "'into' block is not allowed here" 12:12
p30_neg into_bad_left "'into' needs a variable, field or call on its left" 11:11
p30_neg into_unknown_type "cannot determine the receiver type of this 'into' block" 6:10
p30_neg into_iface "'into' cannot take an interface or 'own' receiver" 13:7
p30_neg into_own "'into' cannot take an interface or 'own' receiver" 15:7
p30_neg into_missing_member "no member 'nope' on the 'into' receiver" 9:15
p30_neg into_rvalue_stmt "an 'into' statement needs a writable receiver" 16:12
p30_neg into_nested "nested 'into' blocks are not supported" 11:11
p30_neg into_recv_reserved "identifier '__ct_' is reserved for the compiler" 4:16

# E30-6: `ct check` shares the parser diagnostics, so every negative fails in
# check mode with the same wording and position.
p30_chk() {
    if "$work/ct-ast" check "test/ast/errors/$1.ct" \
            >"$work/p30chk.out" 2>"$work/p30chk.err"; then
        bad "p30 check: $1" "expected a non-zero exit"
    elif ! grep -Fq "test/ast/errors/$1.ct:$2: error: $3" "$work/p30chk.err"; then
        bad "p30 check: $1" "$(head -2 "$work/p30chk.err")"
    else
        ok "p30 check ($1: same wording under ct check)"
    fi
}
p30_chk into_not_allowed 12:12 "'into' block is not allowed here"
p30_chk into_bad_left 11:11 "'into' needs a variable, field or call on its left"
p30_chk into_unknown_type 6:10 "cannot determine the receiver type of this 'into' block"
p30_chk into_iface 13:7 "'into' cannot take an interface or 'own' receiver"
p30_chk into_own 15:7 "'into' cannot take an interface or 'own' receiver"
p30_chk into_missing_member 9:15 "no member 'nope' on the 'into' receiver"
p30_chk into_rvalue_stmt 16:12 "an 'into' statement needs a writable receiver"
p30_chk into_nested 11:11 "nested 'into' blocks are not supported"
p30_chk into_recv_reserved 4:16 "identifier '__ct_' is reserved for the compiler"

# E30-8: a static-map type host expands at the use site, so the program unit
# names the recipe's C function and carries no wrapper, vtable or boxed value.
p30_bare() {
    d="test/ast/$1"
    rm -rf "$work/p30bare"
    mkdir -p "$work/p30bare"
    incs=""
    for h in $(find "$d" -name '*.shim.h'); do incs="$incs -I $(dirname "$h")"; done
    if ! "$work/ct-ast" build --emit-c "$d/prog.ct" $incs -o "$work/p30bare" \
            >"$work/p30bare.log" 2>&1; then
        bad "p30 E30-8 ($1)" "build failed: $(head -3 "$work/p30bare.log")"
    elif ! grep -Fq "$2" "$work/p30bare/prog.c"; then
        bad "p30 E30-8 ($1)" "the product does not call $2 directly"
    elif grep -Eq '_vtable|_iface|_vtbl' "$work/p30bare/prog.c"; then
        bad "p30 E30-8 ($1)" "the product carries a wrapper or vtable: $(grep -E '_vtable|_iface|_vtbl' "$work/p30bare/prog.c" | head -2)"
    else
        ok "p30 E30-8 ($1: bare C call, no wrapper or vtable)"
    fi
}
p30_bare 153_into_type_host ct_file_write
p30_bare 155_into_value_host builder_add
p30_bare 156_into_scalar ct_twice

# E30-2: the receiver is evaluated exactly once, and the product contains
# neither `$` nor an `into {` block.
cat >"$work/p30rc.ct" <<'EOF'
#include <stdio.h>

int calls = 0;

struct Box { int n; };

struct Box build_box(void)
{
    struct Box b;
    b.n = 1;
    calls = calls + 1;
    return b;
}

int main(void)
{
    struct Box v = build_box() into {
        .n = 4;
    };
    printf("%d %d\n", v.n, calls);
    return 0;
}
EOF
if ! "$work/ct-ast" "$work/p30rc.ct" -o "$work/p30rc.c" \
        >"$work/p30rc.out" 2>"$work/p30rc.err"; then
    bad "p30 E30-2" "ct-ast failed: $(head -3 "$work/p30rc.err")"
elif [ "$(grep -c 'build_box()' "$work/p30rc.c")" -ne 1 ]; then
    bad "p30 E30-2" "the receiver expression was emitted $(grep -c 'build_box()' "$work/p30rc.c") times"
elif [ "$(grep -c '\$' "$work/p30rc.c")" -ne 0 ]; then
    bad "p30 E30-2" "the generated C still contains '\$'"
elif [ "$(grep -c 'into {' "$work/p30rc.c")" -ne 0 ]; then
    bad "p30 E30-2" "the generated C still contains 'into {'"
elif ! "$CC" -Wall -Wextra -std=c99 "$work/p30rc.c" -o "$work/p30rc.bin" \
        2>"$work/p30rc.cc" \
      || ! "$work/p30rc.bin" >"$work/p30rc.run" 2>&1; then
    bad "p30 E30-2" "$(head -4 "$work/p30rc.cc")"
elif [ "$(cat "$work/p30rc.run")" != "4 1" ]; then
    bad "p30 E30-2" "expected '4 1', got '$(cat "$work/p30rc.run")'"
else
    ok "p30 E30-2 (one evaluation, no '\$', no 'into {' in the product)"
fi

# E30-2 (fixture 159): each statement's receiver expression is emitted exactly
# once -- two statements, so exactly two `make_box()` calls in the product --
# and the product contains neither `$` nor an `into {` block.
if ! "$work/ct-ast" test/ast/159_into_once/prog.ct -o "$work/p159.c" \
        >"$work/p159.out" 2>"$work/p159.err"; then
    bad "p30 E30-2 (159)" "ct-ast failed: $(head -3 "$work/p159.err")"
elif [ "$(grep -c 'make_box()' "$work/p159.c")" -ne 2 ]; then
    bad "p30 E30-2 (159)" "the receiver was emitted $(grep -c 'make_box()' "$work/p159.c") times, expected 2"
elif [ "$(grep -c '\$' "$work/p159.c")" -ne 0 ]; then
    bad "p30 E30-2 (159)" "the generated C still contains '\$'"
elif [ "$(grep -c 'into {' "$work/p159.c")" -ne 0 ]; then
    bad "p30 E30-2 (159)" "the generated C still contains 'into {'"
else
    ok "p30 E30-2 (159: one evaluation per statement, no '\$', no 'into {')"
fi

# E30-9: the comparison groups of §3.1. A group is two sources -- the `into`
# version (`prog.ct`) and the hand-written one (`hand.ct`) -- that must compile,
# run to the same output, and emit byte-identical C after the frozen
# normalisation: drop the banner, drop `#line`, fold `_ct_recv<N>` to
# `_ct_recvN`.
p30_cmp() {
    d="test/ast/$1"
    # A group whose sources import a mapping or a header unit cannot use
    # compile mode; each side is built on its own and the main unit's product
    # is the one that must match.
    if [ -n "$(find "$d" \( -name '*.m.ct' -o -name '*.h.ct' \) -print -quit)" ]; then
        incs=""
        for h in $(find "$d" -name '*.shim.h'); do incs="$incs -I $(dirname "$h")"; done
        rm -rf "$work/p30$1.pd" "$work/p30$1.hd"
        mkdir -p "$work/p30$1.pd" "$work/p30$1.hd"
        if ! "$work/ct-ast" build --emit-c "$d/prog.ct" $incs \
                -o "$work/p30$1.pd" >"$work/p30$1.po" 2>&1; then
            bad "p30 E30-9 ($1)" "build failed on prog.ct: $(head -3 "$work/p30$1.po")"
            return
        elif ! "$work/ct-ast" build --emit-c "$d/hand.ct" $incs \
                -o "$work/p30$1.hd" >"$work/p30$1.ho" 2>&1; then
            bad "p30 E30-9 ($1)" "build failed on hand.ct: $(head -3 "$work/p30$1.ho")"
            return
        fi
        pc="$work/p30$1.pd/prog.c"
        hc="$work/p30$1.hd/hand.c"
        if ! "$CC" -Wall -Wextra -std=c99 $incs -I "$work/p30$1.pd" \
                "$work/p30$1.pd"/*.c $(find "$d" -name '*.shim.c') \
                -o "$work/p30$1.pb" 2>"$work/p30$1.pc" \
                || ! "$work/p30$1.pb" >"$work/p30$1.pr" 2>&1; then
            bad "p30 E30-9 ($1)" "the into side did not run: $(head -4 "$work/p30$1.pc")"
            return
        elif ! "$CC" -Wall -Wextra -std=c99 $incs -I "$work/p30$1.hd" \
                "$work/p30$1.hd"/*.c $(find "$d" -name '*.shim.c') \
                -o "$work/p30$1.hb" 2>"$work/p30$1.hc" \
                || ! "$work/p30$1.hb" >"$work/p30$1.hr" 2>&1; then
            bad "p30 E30-9 ($1)" "the hand side did not run: $(head -4 "$work/p30$1.hc")"
            return
        fi
    else
        pc="$work/p30$1.prog.c"
        hc="$work/p30$1.hand.c"
        if ! "$work/ct-ast" "$d/prog.ct" -o "$pc" >"$work/p30$1.po" 2>&1; then
            bad "p30 E30-9 ($1)" "ct-ast failed on prog.ct: $(head -3 "$work/p30$1.po")"
            return
        elif ! "$work/ct-ast" "$d/hand.ct" -o "$hc" >"$work/p30$1.ho" 2>&1; then
            bad "p30 E30-9 ($1)" "ct-ast failed on hand.ct: $(head -3 "$work/p30$1.ho")"
            return
        elif ! "$CC" -Wall -Wextra -std=c99 "$pc" -o "$work/p30$1.pb" \
                2>"$work/p30$1.pc" || ! "$work/p30$1.pb" >"$work/p30$1.pr" 2>&1; then
            bad "p30 E30-9 ($1)" "the into side did not run: $(head -4 "$work/p30$1.pc")"
            return
        elif ! "$CC" -Wall -Wextra -std=c99 "$hc" -o "$work/p30$1.hb" \
                2>"$work/p30$1.hc" || ! "$work/p30$1.hb" >"$work/p30$1.hr" 2>&1; then
            bad "p30 E30-9 ($1)" "the hand side did not run: $(head -4 "$work/p30$1.hc")"
            return
        fi
    fi
    if ! cmp -s "$work/p30$1.pr" "$d/prog.expected.out" \
        || ! cmp -s "$work/p30$1.hr" "$d/prog.expected.out"; then
        bad "p30 E30-9 ($1)" "output mismatch: into '$(cat "$work/p30$1.pr")', hand '$(cat "$work/p30$1.hr")'"
    elif ! sed -E -e '/^\/\* Generated by /d' -e '/^#line /d' -e '/^\/\* .*:[0-9][0-9]* \*\/$/d' \
            -e 's/_ct_recv[0-9]+/_ct_recvN/g' \
            -e 's/recv_demo[0-9]+/_ct_recvN/g' "$pc" >"$work/p30$1.prog.n" \
        || ! sed -E -e '/^\/\* Generated by /d' -e '/^#line /d' -e '/^\/\* .*:[0-9][0-9]* \*\/$/d' \
            -e 's/_ct_recv[0-9]+/_ct_recvN/g' \
            -e 's/recv_demo[0-9]+/_ct_recvN/g' "$hc" >"$work/p30$1.hand.n" \
        || ! cmp -s "$work/p30$1.prog.n" "$work/p30$1.hand.n"; then
        bad "p30 E30-9 ($1)" "the normalised products differ: $(diff "$work/p30$1.hand.n" "$work/p30$1.prog.n" | head -4)"
    else
        ok "p30 E30-9 ($1: same output, byte-identical after normalisation)"
    fi
}
for g in 160_group_a 161_group_b 162_group_c 163_group_d; do p30_cmp "$g"; done

# Phase 31 O3 (E31-24): a chained receiver is an rvalue, so the product must
# name it in a temporary instead of taking the address of the call. The fixture
# output check above already proves the chain runs; this one inspects the C.
if ! "$work/ct-ast" test/ast/190_chain_access/prog.ct -o "$work/p31chain.c" \
        >"$work/p31chain.log" 2>&1; then
    bad "p31 E31-24 (chain product)" "ct-ast failed: $(head -3 "$work/p31chain.log")"
elif grep -Eq '&(Vec|Map)_[A-Za-z0-9_]*_get\(' "$work/p31chain.c"; then
    bad "p31 E31-24 (chain product)" "a product still takes the address of a get call"
elif ! grep -q "_ct_tmp" "$work/p31chain.c"; then
    bad "p31 E31-24 (chain product)" "no receiver temporary appears in the product"
else
    ok "p31 E31-24 (chain product: receivers named, no address of a call)"
fi

# Phase 31 S20b: a nested container value in a Map literal has one spelling.
# Every `MapEntry_*` the product names must be defined, and no argument may
# still be encoded from a source spelling (`Vec_lint_r` was that bug).
if ! "$work/ct-ast" test/ast/200_map_container_value/prog.ct -o "$work/p31map.c" \
        >"$work/p31map.log" 2>&1; then
    bad "p31 S20b (nested Map value product)" "ct-ast failed: $(head -3 "$work/p31map.log")"
else
    missing=""
    for n in $(grep -o 'MapEntry_[A-Za-z0-9_]*' "$work/p31map.c" | sort -u); do
        grep -q "struct $n {" "$work/p31map.c" || missing="$missing $n"
    done
    if [ -n "$missing" ]; then
        bad "p31 S20b (nested Map value product)" "entry names without a definition:$missing"
    elif grep -q '_lint_r' "$work/p31map.c"; then
        bad "p31 S20b (nested Map value product)" "an argument is still encoded from its source spelling"
    else
        ok "p31 S20b (nested Map value: one spelling, every entry defined)"
    fi
fi

# Phase 31 S24 (E31-27): a capacity failure aborts before any element is
# retained. Each emitted body runs to its closing brace; SH-155 made the
# growth failure abort instead of returning 0/partial m.
p31_order() {
    fn=$1; ret=$2; tag=$3
    sed -n "/^[^[:space:]].*${fn}(/,/^}/p" "$work/p31own.c" >"$work/p31fn.c"
    r=$(grep -n "$ret" "$work/p31fn.c" | head -1 | cut -d: -f1)
    t=$(grep -n '__elem_retain' "$work/p31fn.c" | head -1 | cut -d: -f1)
    if [ -z "$r" ] || [ -z "$t" ]; then
        bad "p31 E31-27 ($fn)" "missing '$ret' or a retain call in the body"
    elif [ "$r" -ge "$t" ]; then
        bad "p31 E31-27 ($fn)" "retain at $t is not after '$ret' at $r"
    else
        ok "p31 E31-27 ($tag: $fn leaves before retaining)"
    fi
}
p31_from_order() {
    fn=$1
    sed -n "/^[^[:space:]].*${fn}(/,/^}/p" "$work/p31own.c" >"$work/p31fn.c"
    rl=$(grep -n 'realloc(' "$work/p31fn.c" | head -1 | cut -d: -f1)
    r=$(grep -n 'abort();' "$work/p31fn.c" | cut -d: -f1 | awk -v R="$rl" '$1 > R { print; exit }')
    if [ -z "$rl" ] || [ -z "$r" ]; then
        bad "p31 E31-27 ($fn)" "no realloc / abort in the body"
    elif sed -n "${rl},${r}p" "$work/p31fn.c" | grep -q '__elem_retain'; then
        bad "p31 E31-27 ($fn)" "the failure branch retains before aborting"
    else
        ok "p31 E31-27 (from capacity: $fn aborts before retaining)"
    fi
}
if ! "$work/ct-ast" test/ast/191_alloc_order/prog.ct -o "$work/p31own.c" \
        >"$work/p31own.log" 2>&1; then
    bad "p31 E31-27 (ownership product)" "ct-ast failed: $(head -3 "$work/p31own.log")"
else
    p31_order Vec_int_push 'abort();' 'push capacity'
    p31_order Map_char_p_int_put 'abort();' 'put capacity'
    p31_from_order Map_char_p_int_from
fi

# Phase 31 S24 (E31-29): the OOM contract. Every `malloc(` in a `from` body must
# reach `abort()` within two lines, `from` never frees, and each of the header
# and growth allocations aborts. SH-155 unified the growth failures to abort,
# so `push` / `put` / `Map::from` now hold two aborts (one per allocation).
p31_oom() {
    fn=$1; body="$work/p31oom.c"
    sed -n "/^[^[:space:]].*${fn}(/,/^}/p" "$body" >"$work/p31fn.c"
    m=$(grep -c 'malloc(' "$work/p31fn.c")
    a=$(grep -c 'abort();' "$work/p31fn.c")
    miss=""
    for l in $(grep -n 'malloc(' "$work/p31fn.c" | cut -d: -f1); do
        sed -n "${l},$((l + 2))p" "$work/p31fn.c" | grep -q 'abort();' || miss="$miss $l"
    done
    if [ -n "$miss" ]; then
        bad "p31 E31-29 ($fn)" "malloc lines without abort: $miss"
    elif [ "$m" -gt "$a" ]; then
        bad "p31 E31-29 ($fn)" "$m mallocs but only $a aborts"
    elif grep -q 'free(' "$work/p31fn.c"; then
        bad "p31 E31-29 ($fn)" "from still frees on the failure path"
    else
        ok "p31 E31-29 ($fn: every allocation aborts, no free)"
    fi
}
p31_hdr() {
    fn=$1; want=${2:-2}; body="$work/p31oom.c"
    sed -n "/^[^[:space:]].*${fn}(/,/^}/p" "$body" >"$work/p31fn.c"
    l=$(grep -n 'malloc(sizeof(struct Buf))' "$work/p31fn.c" | head -1 | cut -d: -f1)
    a=$(grep -c 'abort();' "$work/p31fn.c")
    if [ -z "$l" ]; then
        bad "p31 E31-29 ($fn)" "no header allocation in the body"
    elif ! sed -n "${l},$((l + 2))p" "$work/p31fn.c" | grep -q 'abort();'; then
        bad "p31 E31-29 ($fn)" "the header allocation does not abort"
    elif [ "$a" -ne "$want" ]; then
        bad "p31 E31-29 ($fn)" "the body holds $a aborts, expected $want"
    else
        ok "p31 E31-29 ($fn: header and growth allocation abort)"
    fi
}
if ! "$work/ct-ast" test/ast/193_alloc_contract/prog.ct -o "$work/p31oom.c" \
        >"$work/p31oom.log" 2>&1; then
    bad "p31 E31-29 (OOM product)" "ct-ast failed: $(head -3 "$work/p31oom.log")"
else
    for f in $(grep -oE 'Vec_[A-Za-z0-9_]*_from\(' "$work/p31oom.c" | sed 's/($//' | sort -u); do
        p31_oom "$f"
    done
    p31_hdr Vec_int_push 2
    p31_hdr Map_char_p_int_put 2
    p31_hdr Map_int_int_put 2
    p31_hdr Map_char_p_int_from 4
    p31_hdr Map_int_int_from 4
fi

# Phase 31 S28 (E31-30): the H-A layout. Every `Vec_*` / `Map_*` instance is a
# bare `Buf *` handle (no data pointer beside `h`), and `Vec_*_get` reads
# through `h->data`, so a sibling's growth cannot leave a stale pointer behind.
p31_ha() {
    f=$1; badv=""
    for s in $(grep -oE '^struct (Vec|Map)_[A-Za-z0-9_]* \{' "$f" | sed 's/^struct //; s/ {$//'); do
        body="$(sed -n "/^struct $s {/,/^};/{/^struct /d;/^};/d;p;}" "$f")"
        if [ "$(printf '%s\n' "$body" | grep -c ';')" -ne 1 ] \
           || [ "$body" != "    struct Buf * h;" ]; then
            badv="$badv $s"
        fi
    done
    if [ -n "$badv" ]; then
        bad "p31 E31-30 (H-A layout)" "handles that are not a bare ct_buf pointer:$badv"
    else
        ok "p31 E31-30 (H-A layout: every container handle is one h pointer)"
    fi
}
if ! "$work/ct-ast" test/ast/194_handle_alias/prog.ct -o "$work/p31ha.c" \
        >"$work/p31ha.log" 2>&1 \
   || ! "$work/ct-ast" test/ast/195_map_value_alias/prog.ct -o "$work/p31ha2.c" \
        >>"$work/p31ha.log" 2>&1; then
    bad "p31 E31-30 (H-A product)" "ct-ast failed: $(head -3 "$work/p31ha.log")"
else
    p31_ha "$work/p31ha.c"
    p31_ha "$work/p31ha2.c"
    if ! sed -n '/^[^[:space:]].*Vec_int_get(/,/^}/p' "$work/p31ha.c" | grep -q -- '->h->data'; then
        bad "p31 E31-30 (H-A get)" "Vec_int_get does not read through h->data"
    else
        ok "p31 E31-30 (H-A get: Vec_int_get reads through h->data)"
    fi
fi

# Phase 36 S4a1 (E36-8, migrated to String by PH-80 S5b): `own String *` +
# `delete` reuses the existing AutoDrop path. The explicit `impl Drop for
# String` releases the refcounted buffer; `delete` frees the struct and nulls
# the pointer. The drop must not free the struct handle itself.
if ! "$work/ct-ast" test/ast/232_str_own_pointer/prog.ct -o "$work/p36s4a1.c" \
        >"$work/p36s4a1.log" 2>&1; then
    bad "p36 E36-8 (own Str product)" "ct-ast failed: $(head -3 "$work/p36s4a1.log")"
else
    body="$(sed -n '/^static .*String_Drop_drop(void \*self) {/,/^}/p' "$work/p36s4a1.c")"
    if printf '%s\n' "$body" | grep -q 'free(h);' \
       && printf '%s\n' "$body" | grep -q '_self->ptr = 0;' \
       && printf '%s\n' "$body" | grep -q '_self->len = 0;' \
       && ! printf '%s\n' "$body" | grep -q 'free(_self);'; then
        ok "p36 E36-8 (String_Drop_drop releases the buffer, not the struct)"
    else
        bad "p36 E36-8 (String_Drop_drop body)" "$(printf '%s\n' "$body" | head -6)"
    fi
    if grep -q 'String_Drop_drop(p); free(p); p = 0;' "$work/p36s4a1.c"; then
        ok "p36 E36-8 (delete runs the drop, frees the struct, nulls the pointer)"
    else
        bad "p36 E36-8 (delete shape)" "$(grep 'String_Drop_drop' "$work/p36s4a1.c" | head -3)"
    fi
fi

# Phase 36 S1b (L36-1): a `drop` body may not `release()` the same `self`
# field twice. The diagnostic names the offending field and points at the
# second call.
p36_diag() {
    if "$work/ct-ast" "test/ast/errors/$1.ct" -o "$work/p36d.c" \
            >"$work/p36d.out" 2>"$work/p36d.err"; then
        bad "p36_diag_$1" "expected a non-zero exit"
    elif grep -qF "test/ast/errors/$1.ct:$2: error: $3" "$work/p36d.err"; then
        ok "p36_diag_$1"
    else
        bad "p36_diag_$1" "$(head -2 "$work/p36d.err")"
    fi
}
p36_diag double_drop 14:0 "field 'p' is released more than once in drop()"

# Phase 36 S1a (E36-1): an explicit `impl<T> Drop for Box<T>` is instantiated
# per concrete type: one `<S>_Drop_drop` definition per instance, no template
# `Box_Drop_drop` and no vtable. The explicit body owns the drop; no field glue.
if ! "$work/ct-ast" test/ast/225_generic_drop/prog.ct -o "$work/p36s1a.c" \
        >"$work/p36s1a.log" 2>&1; then
    bad "p36 E36-1 (generic Drop product)" "ct-ast failed: $(head -3 "$work/p36s1a.log")"
else
    if ! "$CC" -o "$work/p36s1a.bin" "$work/p36s1a.c" 2>"$work/p36s1a.cc"; then
        bad "p36 E36-1 (build)" "$(cat "$work/p36s1a.cc")"
    else
        n="$(nm "$work/p36s1a.bin" 2>/dev/null | awk '$0 ~ /^[0-9a-fA-F]+ [Tt] _?ct_Box_int_Drop_drop$/ { c++ } END { print c + 0 }')"
        if [ "$n" = "1" ]; then
            ok "p36 E36-1 (Box_int_Drop_drop: one definition)"
        else
            bad "p36 E36-1 (Box_int_Drop_drop count)" "got $n"
        fi
        n="$(nm "$work/p36s1a.bin" 2>/dev/null | awk '$0 ~ /^[0-9a-fA-F]+ [Tt] _?ct_Box_String_Drop_drop$/ { c++ } END { print c + 0 }')"
        if [ "$n" = "1" ]; then
            ok "p36 E36-1 (Box_String_Drop_drop: one definition)"
        else
            bad "p36 E36-1 (Box_String_Drop_drop count)" "got $n"
        fi
        n="$(nm "$work/p36s1a.bin" 2>/dev/null | awk '$0 ~ /^[0-9a-fA-F]+ [Tt] _?Box_Drop_drop$/ { c++ } END { print c + 0 }')"
        if [ "$n" = "0" ]; then
            ok "p36 E36-1 (no template Box_Drop_drop)"
        else
            bad "p36 E36-1 (template Box_Drop_drop leaked)" "got $n"
        fi
        if nm "$work/p36s1a.bin" 2>/dev/null | grep -q '_Box_.*_vtable'; then
            bad "p36 E36-1 (Drop has no vtable)" "$(nm "$work/p36s1a.bin" | grep vtable | head -2)"
        else
            ok "p36 E36-1 (Drop emits no vtable)"
        fi
    fi
fi

# Phase 36 S1a (E36-2): without an explicit `impl Drop`, the glue drops fields
# in declaration order; a generic `impl<T> Drop` declared after the first use
# still binds. The fixture loop already checks the stdout order; here we pin
# that each instance owns exactly one drop definition (no duplicate glue).
if ! "$work/ct-ast" test/ast/226_drop_order/prog.ct -o "$work/p36s1a2.c" \
        >"$work/p36s1a2.log" 2>&1; then
    bad "p36 E36-2 (drop order product)" "ct-ast failed: $(head -3 "$work/p36s1a2.log")"
else
    if ! "$CC" -o "$work/p36s1a2.bin" "$work/p36s1a2.c" 2>"$work/p36s1a2.cc"; then
        bad "p36 E36-2 (build)" "$(cat "$work/p36s1a2.cc")"
    else
        n="$(nm "$work/p36s1a2.bin" 2>/dev/null | awk '$0 ~ /^[0-9a-fA-F]+ [Tt] _?ct_Box_int_Drop_drop$/ { c++ } END { print c + 0 }')"
        if [ "$n" = "1" ]; then
            ok "p36 E36-2 (Box_int drop: one definition, impl-after-use binds)"
        else
            bad "p36 E36-2 (Box_int drop count)" "got $n"
        fi
        n="$(nm "$work/p36s1a2.bin" 2>/dev/null | awk '$0 ~ /^[0-9a-fA-F]+ [Tt] _?ct_Pair_Probe_Drop_drop$/ { c++ } END { print c + 0 }')"
        if [ "$n" = "1" ]; then
            ok "p36 E36-2 (Pair_Probe glue: one definition)"
        else
            bad "p36 E36-2 (Pair_Probe drop count)" "got $n"
        fi
    fi
fi

# Phase 36 S1a (E36-3): a container whose element type has a lifecycle releases
# each live element. The fixture loop checks that `Vec<Probe>` calls
# `Probe_release` three times; here we pin that the `Vec<Str>` product binds the
# element helper to `Str_release` (not a no-op).
if ! "$work/ct-ast" test/ast/227_vec_element_release/prog.ct -o "$work/p36s1a3.c" \
        >"$work/p36s1a3.log" 2>&1; then
    bad "p36 E36-3 (element release product)" "ct-ast failed: $(head -3 "$work/p36s1a3.log")"
else
    if grep -q 'Vec_String__elem_release' "$work/p36s1a3.c" \
       && grep -q 'String_release' "$work/p36s1a3.c"; then
        ok "p36 E36-3 (Vec<String> element helper calls String_release)"
    else
        bad "p36 E36-3 (Vec<Str> element helper shape)" \
            "$(grep 'elem_release' "$work/p36s1a3.c" | head -3)"
    fi
fi

# Phase 36 S4c (E36-4): `Option<T> use Drop` makes the glue drop the payload.
# The fixture loop checks that both a present and a none Option drop the
# payload (none on the zero-initialised value); here we pin that the glue
# emits exactly one `Option_Probe_Drop_drop` definition and that it calls
# `Probe_Drop_drop` on the field (not a no-op).
if ! "$work/ct-ast" test/ast/233_option_probe_drop/prog.ct -o "$work/p36s4c.c" \
        >"$work/p36s4c.log" 2>&1; then
    bad "p36 E36-4 (Option drop product)" "ct-ast failed: $(head -3 "$work/p36s4c.log")"
else
    if ! "$CC" -o "$work/p36s4c.bin" "$work/p36s4c.c" 2>"$work/p36s4c.cc"; then
        bad "p36 E36-4 (build)" "$(cat "$work/p36s4c.cc")"
    else
        n="$(nm "$work/p36s4c.bin" 2>/dev/null | awk '$0 ~ /^[0-9a-fA-F]+ [Tt] _?ct_Option_Probe_Drop_drop$/ { c++ } END { print c + 0 }')"
        if [ "$n" = "1" ]; then
            ok "p36 E36-4 (Option_Probe_Drop_drop: one definition)"
        else
            bad "p36 E36-4 (Option_Probe_Drop_drop count)" "got $n"
        fi
        if grep -q 'ct_Probe_Drop_drop(&_self->value)' "$work/p36s4c.c"; then
            ok "p36 E36-4 (Option glue drops the payload field)"
        else
            bad "p36 E36-4 (Option glue shape)" \
                "$(grep 'ct_Option_Probe_Drop_drop' "$work/p36s4c.c" | head -3)"
        fi
    fi
fi

echo
echo "== LANG-53: generated-C cleanup (v1.3.1 stage 2) =="
# S1 / E3-9: the user section of an `--emit-c` product carries no `extern`
# declaration for a `ct_` symbol the product does not define. Run with the
# allow wrapper: the fixtures are test/ast/emit_size, not C-boundary rows.
if bash test/ast/lang53_u2.sh "$work/ct-ast" >"$work/lang53u2.out" 2>"$work/lang53u2.err"; then
    ok "lang53 S1: $(tail -n 1 "$work/lang53u2.out")"
else
    bad "lang53 S1 (U2 extern declarations)" \
        "$(grep -m3 'FAIL' "$work/lang53u2.err" | tr '\n' ' ')"
fi
# S2 / E3-10: the compile-mode single product carries only the layer bodies and
# shim helpers the program reaches, within the signed-off 150-line budget.
if bash test/ast/lang53_compile.sh "$work/ct-ast" >"$work/lang53c.out" 2>"$work/lang53c.err"; then
    ok "lang53 S2: $(tail -n 1 "$work/lang53c.out")"
else
    bad "lang53 S2 (compile-mode single trim)" \
        "$(grep -m3 'FAIL' "$work/lang53c.err" | tr '\n' ' ')"
fi
# S3 / E3-11: a user unit's unreachable private functions and methods are
# pruned from both `--emit-c` shapes and the default build; main, the pub
# surface, an address-taken callback, a raw block and a dispatched method stay.
if bash test/ast/lang53_dce.sh "$work/ct-ast" >"$work/lang53d.out" 2>"$work/lang53d.err"; then
    ok "lang53 S3: $(tail -n 1 "$work/lang53d.out")"
else
    bad "lang53 S3 (user-unit DCE)" \
        "$(grep -m3 'FAIL' "$work/lang53d.err" | tr '\n' ' ')"
fi
# S4 / E3-12: the keep-set digest enters the cache key; adding/removing a
# `println` keeps an incremental build byte-identical to a clean one, and the
# default build cannot reuse an `--emit-c` unit (or the reverse).
if bash test/ast/lang53_cache.sh "$work/ct-ast" >"$work/lang53k.out" 2>"$work/lang53k.err"; then
    ok "lang53 S4: $(tail -n 1 "$work/lang53k.out")"
else
    bad "lang53 S4 (cache keep-set digest)" \
        "$(grep -m3 'FAIL' "$work/lang53k.err" | tr '\n' ' ')"
fi


echo
echo "== LANG-73 file-type family: .type.ct / .trait.ct (urgent item 1) =="
if bash test/gates/lang73_file_types.sh "$work/ct-ast" >"$work/l73.out" 2>"$work/l73.err"; then
    ok "lang73 file types: $(tail -n 1 "$work/l73.out")"
else
    bad "lang73 file types" "$(grep -m3 'FAIL' "$work/l73.err" | tr '\n' ' ')"
fi

echo
echo "== SH-195: D3/D4 metric fixtures read the main table (--print-main) =="
if bash test/gates/sh195_metrics_consumers.sh "$root" >"$work/sh195m.out" 2>"$work/sh195m.err"; then
    ok "SH-195 metrics consumers: $(tail -n 1 "$work/sh195m.out")"
else
    bad "SH-195 metrics consumers" "$(tail -n 6 "$work/sh195m.out" "$work/sh195m.err" | tr '\n' ' ')"
fi
echo
echo "== SH-195 D2: ct-d2 site tags / hybrid libc-ratchet =="
if bash test/gates/sh195_d2_tags.sh "$root" >"$work/sh195d2.out" 2>"$work/sh195d2.err"; then
    ok "SH-195 D2 tags: $(tail -n 1 "$work/sh195d2.out")"
else
    bad "SH-195 D2 tags" "$(tail -n 6 "$work/sh195d2.out" "$work/sh195d2.err" | tr '\n' ' ')"
fi

echo
echo "== SH-195 D3: named output byte-identical (codegen goldens) =="
if bash test/gates/sh195_d3_named_output.sh "$work/ct-ast" >"$work/sh195d3.out" 2>"$work/sh195d3.err"; then
    ok "SH-195 D3 named output: $(tail -n 1 "$work/sh195d3.out")"
else
    bad "SH-195 D3 named output" "$(tail -n 6 "$work/sh195d3.out" "$work/sh195d3.err" | tr '\n' ' ')"
fi

echo
echo "== SH-209 DG-09 scope: (a) report + ratchet / (b) ratchet / register / selftest (D-117) =="
# D-117: unit = definition, not file. `--class a` is the exit target (0) but is
# NOT a hard gate here: 13 definitions are still open at this snapshot, so a
# hard zero would keep check-ast red for every unrelated change. Instead (a),
# (b) and ns_stateful_types all ratchet against the frozen snapshot in
# tools/gates/dg09-scope-baseline.tsv (a rise is red), the (b) register must
# equal the scan exactly, and the scanner's own regressions are pinned by the
# selftest. (a) reaching 0 is reported, never required.
if python3 tools/check-dg09-scope.py --selftest >"$work/dg09st.out" 2>&1; then
    ok "dg09 selftest ($(tail -n 1 "$work/dg09st.out"))"
else
    bad "dg09 selftest" "$(grep -m3 'FAIL' "$work/dg09st.out" | tr '\n' ' ')"
fi
# `--class a` exits 0 only at the DG-09 target (a=0) and 1 for a run that is
# over baseline OR merely non-zero; the two are told apart by the tool's own
# `VIOLATION` line, so a ratchet break is red and an open (a) is just reported.
python3 tools/check-dg09-scope.py --class a >"$work/dg09a.out" 2>&1
if [ $? -eq 0 ]; then
    ok "dg09 (a) a_mutable_defs=0: DG-09 exit E1 reached"
elif grep -q 'VIOLATION' "$work/dg09a.out"; then
    bad "dg09 (a) ratchet" "$(grep -m1 'VIOLATION' "$work/dg09a.out")"
else
    ok "dg09 (a) report: $(head -1 "$work/dg09a.out")"
fi
if python3 tools/check-dg09-scope.py --class b >"$work/dg09b.out" 2>&1; then
    ok "dg09 (b) ratchet: $(head -1 "$work/dg09b.out")"
else
    bad "dg09 (b) ratchet" "$(head -3 "$work/dg09b.out" | tr '\n' ' ')"
fi
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    ok "dg09 (b) register: $(head -1 "$work/dg09r.out")"
else
    bad "dg09 (b) register" "$(head -3 "$work/dg09r.out" | tr '\n' ' ')"
fi

echo
echo "== SOURCE-AUDIT S5: g1-source-audit (H ratchet + W report) =="
if bash test/audit/source_audit_gate.sh >"$work/sourceauditneg.out" 2>"$work/sourceauditneg.err"; then
    ok "SOURCE-AUDIT S5 wrapper negatives"
else
    bad "SOURCE-AUDIT S5 wrapper negatives" "$(tail -n 8 "$work/sourceauditneg.out" "$work/sourceauditneg.err" | tr '\n' ' ')"
fi
if CT_AUDIT_DIFF="${CT_AUDIT_DIFF:-HEAD}" \
   python3 tools/gates/source_audit_gate.py --ct "$work/ct-ast" >"$work/sourceaudit.out" 2>"$work/sourceaudit.err"; then
    ok "SOURCE-AUDIT S5: H over baseline 0 ($(tail -n 1 "$work/sourceaudit.out"))"
else
    bad "SOURCE-AUDIT S5 H ratchet" "$(tail -n 8 "$work/sourceaudit.out" "$work/sourceaudit.err" | tr '\n' ' ')"
fi
if sh test/audit/sh229_model_nodes.sh "$work/ct-ast" >"$work/sh229nodes.out" 2>"$work/sh229nodes.err"; then
    ok "SH-229: model nodes[] reach the model stream (not a closed emitter stream)"
else
    bad "SH-229 model nodes" "$(tail -n 3 "$work/sh229nodes.out" "$work/sh229nodes.err" | tr '\n' ' ')"
fi

echo
echo "== SH-167: ABI_HASH covers the signature; a shim cannot re-spell a C keyword =="
# SH-167 (checker-sh167 打回后补): the fixture existed but ran from no gate, so
# the regression that made `#define float double` accepted would have gone
# unnoticed again. It rides gate 8 with the binary the gate already built.
if bash test/ast/sh167_abi_hash_sig.sh "$work/ct-ast" >"$work/sh167.out" 2>"$work/sh167.err"; then
    ok "SH-167: $(tail -n 1 "$work/sh167.out")"
else
    bad "SH-167 ABI shim guard" "$(grep -m3 'FAIL' "$work/sh167.err" | tr '\n' ' ')"
fi

echo
echo "== SH-192: Pkg SHA-256 rotate is a private static inline helper =="
# The old `Pkg.shim.h` CT_ROR macro evaluated its argument twice and shifted
# by 32 at n == 0.  The helper now sits in PkgStore.type.ct (free_fn_check
# refuses function definitions in shims); the probe checks the emitted C
# helper's semantics and that the ten call sites use it.
if bash test/ast/p192_ct_ror.sh "$work/ct-ast" >"$work/p192.out" 2>"$work/p192.err"; then
    ok "SH-192: $(tail -n 1 "$work/p192.out")"
else
    bad "SH-192 Pkg rotate helper" \
        "$(grep -m3 'FAIL' "$work/p192.err" | tr '\n' ' ')"
fi

echo
echo "== SH-192: the vt trim does not double __attribute__((unused)) =="
# A definition the emitter already writes as `static __attribute__((unused))`
# was given the prefix a second time by the vt-only trim. The probe emits the
# compiler C and checks the real product; the attribute must stay once.
if bash test/ast/p192_no_dup_attr.sh "$work/ct-ast" >"$work/p192dup.out" 2>"$work/p192dup.err"; then
    ok "SH-192: $(tail -n 1 "$work/p192dup.out")"
else
    bad "SH-192 duplicated unused attribute" \
        "$(grep -m3 'FAIL' "$work/p192dup.err" | tr '\n' ' ')"
fi

echo
echo "== SH-192: generated C trims pre-declarations per unit =="
# Battle sh192-fwddecl / D-112 route A: a unit keeps a `struct/union X;` only
# when its .c/.h pair's final text references X. The probe checks the ratio,
# the 128/128 .c + 130/130 .h self-containment, the out-of-scope runtime/ABI
# products, and a focal union/vtable/unused-tag fixture.
if bash test/ast/p192_fwddecl.sh "$work/ct-ast" >"$work/p192fwd.out" 2>"$work/p192fwd.err"; then
    ok "SH-192: $(tail -n 1 "$work/p192fwd.out")"
else
    bad "SH-192 forward declaration trim" \
        "$(grep -m3 'FAIL' "$work/p192fwd.err" | tr '\n' ' ')"
fi

echo
echo "== summary: $pass passed, $fail failed, $skipped skipped =="
# Gate 12 (ct-ast static goldens) reuses this binary; opt-in so a standalone
# check-ast run keeps its old behaviour.
if [ -n "${CT_AST_KEEP:-}" ] && [ -x "$work/ct-ast" ]; then
    # S9 M4: `$work/ct-ast` is the allow wrapper; keep the real binary and a
    # wrapper that points at it so gate 12 can still honour the registry.
    cp "$work/ct-ast.real" "$CT_AST_KEEP" || echo "  warn: could not keep ct-ast at $CT_AST_KEEP" >&2
    sh "$root/test/make-ct-ast-wrapper.sh" "$CT_AST_KEEP" "$root" \
        || echo "  warn: could not install the kept ct-ast wrapper" >&2
fi
rm -rf "$work"
[ "$fail" -eq 0 ]
