#!/bin/sh
# SH-209 DG-09 stage II: the Memory host leaves the file scope.
#
# `semantics/Memory.type.ct` kept its `Memory` instance in the file-scope value
# definition `static struct Memory g_memory;` (D-117 (b), register row
# `selfhost/ct-ast/semantics/Memory.type.ct:731 g_memory`).  The slice deletes
# that definition (and its "the instance lives after the impls" comment, whose
# substance moves into the factory comment) and holds the same
# process-lifetime instance in a function-local `static struct Memory` inside
# the existing `Memory::get()` factory.  `--class b` drops 112 -> 111 and the
# register diffs to 0.  `ns_stateful_types` stays 16: `Memory` is not a
# zero-field `*Ns` type, so the audit unit never counted it.
#
# `Memory::get()` already is the accessor (`main.ct:107` binds
# `mem = semantics::Memory::get();`); its name, signature and visibility are
# unchanged, and get() stays the ONLY member of its `impl Memory` factory block
# (no new get()/method is added).  `Memory` has ONE trait impl
# (`impl MemoryOps for Memory`, 12 instance methods), so the generated C
# carries the `__semantics_memoryops_vptr` trait-vptr static initialiser: the
# function-local static is initialised through the same emitter
# `emit_vptr_stmts` path used by `EmitBoundary.c`'s `entry`, `StmtMatch.c`'s
# `match_host`, the seven stage II host slices and stage II's eighteenth slice
# (`Cache`), verified by the two-round seed re-sign, `check-seed` and the
# memory / ownership / leak fixtures.  No new type, field, method, `char *` or
# goto is added; no static method through an instance handle (D-116); the 12
# `MemoryOps` instance methods, the 30 inherent `impl Memory` methods, the
# `MemoryScanNs::mentions_live` helper and the 7-field layout (the
# `struct OwnTable own` / `struct LeakState leak` embeds) are untouched.
# `g_pkg` / `g_pat` are not touched.
#
# The probe has four parts:
#   * the static shape (tools/memory_state_check.py): no g_memory, no
#     file-scope data left in the unit, exactly one `Memory::get()` returning
#     its single function-local static, get() the only factory member, the 12
#     `MemoryOps` trait-impl instance methods, the 30 inherent instance
#     methods, the `MemoryScanNs` static helper and the 7-field layout;
#   * the DG-09 gate: (a) 0, (b) 111 against the frozen 130 baseline, the
#     register lost only the g_memory row and still diffs to 0;
#   * the compiler's own audit facts: the unit has no file-scope global,
#     get() is a static member, the MemoryOps trait members stay instance
#     methods, the inherent surface stays instance and the Memory row keeps
#     exactly 7 fields;
#   * the behaviour: the ownership / drop / leak-analysis fixtures -- the
#     factory and try-own cases that walk `own_factory_ok`, the defer/own
#     ordering case, the match ownership case, the flow/leak-diagnostic probe
#     (including its `leaks = error` escalation) and the uninit/definite
#     analyses -- stay green.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_memory_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209memory.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/memory: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/memory_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/memory_state_check.py --check >"$work/check.out" 2>&1; then
    ok "Memory has no g_memory file-scope value and get() returns a function-local static ($(tail -n 1 "$work/check.out"))"
else
    bad "Memory shape" "$(sed -n '1,12p' "$work/check.out")"
fi
if grep -Fq 'mem = semantics::Memory::get();' selfhost/ct-ast/main.ct; then
    ok "the cross-unit Memory::get() caller is unchanged"
else
    bad "cross-unit caller" "main.ct no longer binds the analysis state through Memory::get()"
fi
if grep -q 'static struct Memory g_memory' selfhost/ct-ast/semantics/Memory.type.ct; then
    bad "retired definition" "the file-scope g_memory definition is still in the unit"
else
    ok "the file-scope g_memory definition is gone"
fi

# --- the DG-09 gate itself ---------------------------------------------------
python3 tools/check-dg09-scope.py --class a >"$work/dg09a.out" 2>&1
if grep -q 'VIOLATION' "$work/dg09a.out"; then
    bad "dg09 (a) scan" "$(grep -m2 'VIOLATION' "$work/dg09a.out")"
elif awk -F '=' '/a_mutable_defs=/{split($2,a," "); print a[1]}' "$work/dg09a.out" | grep -qx 0; then
    ok "dg09 (a) scan: $(head -1 "$work/dg09a.out")"
else
    bad "dg09 (a) numbers" "$(head -2 "$work/dg09a.out" | tr '\n' ' ')"
fi
if python3 tools/check-dg09-scope.py --class b >"$work/dg09b.out" 2>&1; then
    first=$(head -1 "$work/dg09b.out")
    case $first in
        *b_mutable_defs=103*baseline=130*ns_stateful_types=15*\ baseline=26*) ok "dg09 (b) ratchet: $first" ;;
        *) bad "dg09 (b) numbers" "$first" ;;
    esac
else
    bad "dg09 (b) ratchet" "$(head -4 "$work/dg09b.out" | tr '\n' ' ')"
fi
if awk -F '\t' '$1=="b_mutable_defs"{print $2}' tools/gates/dg09-scope-baseline.tsv | grep -qx 130 \
    && awk -F '\t' '$1=="ns_stateful_types"{print $2}' tools/gates/dg09-scope-baseline.tsv | grep -qx 26; then
    ok "dg09 baseline still b=130 / types=26 (frozen snapshot, no raise)"
else
    bad "dg09 baseline" "the frozen b/types baseline moved"
fi
if awk -F '\t' '$1=="selfhost/ct-ast/semantics/Memory.type.ct"{print $3}' tools/gates/dg09-b-register.tsv | grep -qx 'g_memory'; then
    bad "dg09 (b) register shape" "the retired g_memory row is still registered"
elif [ -n "$(awk -F '\t' '$1=="selfhost/ct-ast/semantics/Memory.type.ct"' tools/gates/dg09-b-register.tsv)" ]; then
    bad "dg09 (b) register shape" "Memory.type.ct still has a file-scope (b) row"
else
    ok "dg09 (b) register shape: Memory.type.ct has no (b) row"
fi
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    first=$(head -1 "$work/dg09r.out")
    case $first in
        *rows=103*scan=103*diff=0*) ok "dg09 (b) register: $first" ;;
        *) bad "dg09 (b) register numbers" "$first" ;;
    esac
else
    bad "dg09 (b) register" "$(head -4 "$work/dg09r.out" | tr '\n' ' ')"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_memory: OK"
        exit "$fail"
    fi
    ct=$work/ct-ast
fi
case $ct in /*) ;; *) ct=$(pwd)/$ct ;; esac

# --- the compiler's own audit facts for the unit -----------------------------
if python3 tools/ct_audit_all.py --ct "$ct" --no-cache >"$work/facts.json" 2>"$work/facts.err"; then
    python3 - "$work/facts.json" >"$work/facts.out" 2>&1 <<'PY_END'
import json
import sys
d = json.load(open(sys.argv[1]))
unit = [u for u in d["units"]
        if u["path"] == "selfhost/ct-ast/semantics/Memory.type.ct"]
assert len(unit) == 1, "Memory.type.ct not in the facts"
u = unit[0]
gnames = [g["name"] for g in u["globals"]]
assert gnames == [], "file-scope globals appeared: %s" % gnames
fns = {f["name"]: f for f in u["functions"]}
assert "get" in fns, "Memory::get() is gone"
assert fns["get"]["kind"] == "static", fns["get"]
want = ["own_factory_ok", "expr_mentions", "expr_returns", "leak_decl",
        "leak_scope", "leak_assign", "leak_return", "leak_delete",
        "warn_leak", "fail", "last_error", "in_layer_file"]
missing = [n for n in want if n not in fns]
assert not missing, "MemoryOps methods missing: %s" % missing
static = [n for n in want if fns[n]["kind"] == "static"]
assert not static, "a MemoryOps trait member became static: %s" % static
inherent = ["expr_alloc", "ret_same_struct", "own_reserve", "mark_owned",
            "path", "set_path", "arena", "set_arena", "sym", "set_sym",
            "own_decl", "set_own_decl", "nowner", "set_nowner",
            "leak_active", "set_leak_active", "leak_frame", "set_leak_frame"]
missing = [n for n in inherent if n not in fns]
assert not missing, "inherent impl Memory methods missing: %s" % missing
static = [n for n in inherent if fns[n]["kind"] == "static"]
assert not static, "an inherent impl Memory method became static: %s" % static
assert "mentions_live" in fns, "MemoryScanNs::mentions_live is gone"
assert fns["mentions_live"]["kind"] == "static", fns["mentions_live"]
tys = {t["name"]: t for t in u["types"]}
mem = [n for n in tys if n.endswith("Memory")]
assert len(mem) == 1, "unit Memory rows changed: %s" % sorted(tys)
fields = tys[mem[0]]["fields"]
assert len(fields) == 7, "Memory field count changed: %s" % fields
assert [f["name"] for f in fields] == ["arena", "sym", "path",
                                       "in_builtin_layer", "own", "leak",
                                       "errmsg"], \
    "Memory layout changed: %s" % [f["name"] for f in fields]
iface = [n for n in tys if n.endswith("MemoryOps")]
assert len(iface) == 1, "the MemoryOps trait row is gone: %s" % sorted(tys)
print("audit facts: Memory.type.ct has no file-scope global, get() is a static "
      "member, the 12 MemoryOps trait methods stay instance methods, the "
      "inherent impl Memory methods and MemoryScanNs::mentions_live stay, the "
      "Memory row keeps its 7 declarators and the MemoryOps trait row remains")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- ownership / drop / leak-analysis behaviour -----------------------------
# Single-file fixtures go through `--emit-c`; the two cross-unit ones carry an
# `import` and so need `build` (multi-file mode), exactly as p48_drop / p49_own
# drive them.
for fixture in 245_own_factory 246_own_null 247_own_try 226_drop_order \
               63_own_return_field 202_borrow_owner_ok; do
    if "$ct" --emit-c "test/ast/$fixture/prog.ct" -o "$work/$fixture.c" >"$work/$fixture.out" 2>&1 \
       && cc -std=c99 -o "$work/$fixture" "$work/$fixture.c" >"$work/$fixture.cc" 2>&1 \
       && "$work/$fixture" >"$work/$fixture.run" 2>&1 \
       && cmp -s "$work/$fixture.run" "test/ast/$fixture/prog.expected.out"; then
        ok "ownership fixture $fixture runs to its pinned output"
    else
        bad "ownership fixture $fixture" "$(sed -n '1,8p' "$work/$fixture.out" "$work/$fixture.cc" "$work/$fixture.run" 2>/dev/null)"
    fi
done
for fixture in 248_own_factory_cross 244_cross_unit_drop; do
    mkdir -p "$work/$fixture.d"
    if "$ct" build --emit-c "test/ast/$fixture/prog.ct" -o "$work/$fixture.d" >"$work/$fixture.out" 2>&1 \
       && cc -std=c99 -I "$work/$fixture.d" "$work/$fixture.d"/*.c -o "$work/$fixture.bin" >"$work/$fixture.cc" 2>&1 \
       && "$work/$fixture.bin" >"$work/$fixture.run" 2>&1 \
       && cmp -s "$work/$fixture.run" "test/ast/$fixture/prog.expected.out"; then
        ok "cross-unit ownership fixture $fixture runs to its pinned output"
    else
        bad "cross-unit ownership fixture $fixture" "$(sed -n '1,8p' "$work/$fixture.out" "$work/$fixture.cc" "$work/$fixture.run" 2>/dev/null)"
    fi
done
behaviour_probe() { # <probe> <what it covers>
    if sh "test/ast/$1.sh" "$ct" >"$work/$1.out" 2>"$work/$1.err"; then
        ok "$1 ($2)"
    else
        bad "$1" "$(cat "$work/$1.out" "$work/$1.err" | tail -8)"
    fi
}
behaviour_probe p40_order_own "defer/errdefer run before own release"
behaviour_probe l56_match_ownership "match arms and ownership"
behaviour_probe p82_config "leak diagnostics + leaks = error escalation"
behaviour_probe p70_uninit "uninitialised-read analysis"
behaviour_probe p70_definite "definite-assignment analysis"

[ "$fail" -eq 0 ] && echo "p209_memory: OK"
exit "$fail"
