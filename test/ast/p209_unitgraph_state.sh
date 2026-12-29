#!/bin/sh
# SH-209 DG-09 stage II: the UnitGraphNsRec host leaves the file scope.
#
# `build/UnitGraph.type.ct` kept its `UnitGraphNsRec` instance in the
# file-scope value definition `static struct UnitGraphNsRec
# g_ct_UnitGraphNsRec;` (D-117 (b), register row
# `selfhost/ct-ast/build/UnitGraph.type.ct:88 g_ct_UnitGraphNsRec`).  The
# slice deletes that definition and holds the same process-lifetime instance
# in a function-local `static struct UnitGraphNsRec
# unit_graph_ns_rec_session;` inside the existing `UnitGraphNsRec::get()`
# accessor.  `--class b` drops 109 -> 108 and the register diffs to 0.
# `ns_stateful_types` stays 15: the type's name ends in `NsRec` (not `Ns`), so
# the audit unit never counted the unit.
#
# `UnitGraphNsRec::get()` already is the accessor (`unitgraph_cache_order`
# calls `struct UnitGraphNsRec *ns = UnitGraphNsRec::get();`); its name,
# signature and visibility are unchanged, and get() stays the ONLY member of
# `impl UnitGraphNsRec` (no new get()/method is added).  `UnitGraphNsRec` is a
# zero-field type with ONE trait impl (`impl ct_UnitGraphNsRecOps for
# UnitGraphNsRec`, the single `unitgraph_cache_order_rec` instance method), so
# the generated C carries the `__build_ct_unitgraphnsrecops_vptr` trait-vptr
# static initialiser: the function-local static is initialised through the
# same emitter `emit_vptr_stmts` path used by `EmitBoundary.c`'s `entry`,
# `StmtMatch.c`'s `match_host` and the earlier stage II host slices, verified
# by the two-round seed re-sign, `check-seed` and the build/cache behaviour
# fixtures.  No new type, field, method, `char *` or goto is added; no static
# method through an instance handle (D-116); the trait instance method and the
# type layouts are untouched.  `g_pkg` / `g_pat` are not touched.
#
# The probe has four parts:
#   * the static shape (tools/unitgraph_state_check.py): no
#     g_ct_UnitGraphNsRec, no file-scope data left in the unit, exactly one
#     `UnitGraphNsRec::get()` returning its single function-local static, get()
#     the only `impl UnitGraphNsRec` member, the two `impl UnitGraph` static
#     queries, the one `ct_UnitGraphNsRecOps` trait-impl instance method, the
#     UnitGraph/UnitGraphNsRec layouts and the trait declaration;
#   * the DG-09 gate: (a) 0, (b) 108 against the frozen 130 baseline, the
#     register lost only the g_ct_UnitGraphNsRec row and still diffs to 0;
#   * the compiler's own audit facts: the unit has no file-scope global, get()
#     and the two graph queries are static members, the ct_UnitGraphNsRecOps
#     trait member stays an instance method, and the type layouts are unchanged;
#   * the behaviour: the multi-unit check (p69_unitgraph) and the incremental
#     build / cache fixtures (lang53_cache, sh183_cache_key_a0, cap_text,
#     cap_path_real) that walk the dependency-first unit order stay green.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_unitgraph_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209unitgraph.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/unitgraph: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/unitgraph_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/unitgraph_state_check.py --check >"$work/check.out" 2>&1; then
    ok "UnitGraphNsRec has no g_ct_UnitGraphNsRec file-scope value and get() returns a function-local static ($(tail -n 1 "$work/check.out"))"
else
    bad "UnitGraphNsRec shape" "$(sed -n '1,12p' "$work/check.out")"
fi
if grep -Fq 'UnitGraph::unitgraph_reaches(' selfhost/ct-ast/build/Module.h.ct \
    && grep -Fq 'UnitGraph::unitgraph_cache_order(' selfhost/ct-ast/build/Module.h.ct; then
    ok "the cross-unit UnitGraph query callers are unchanged"
else
    bad "cross-unit caller" "Module.h.ct no longer calls UnitGraph::unitgraph_reaches()/unitgraph_cache_order()"
fi
if grep -Fq 'struct UnitGraphNsRec *ns = UnitGraphNsRec::get();' selfhost/ct-ast/build/UnitGraph.type.ct; then
    ok "the in-unit UnitGraphNsRec::get() call surface is unchanged"
else
    bad "call surface" "UnitGraph.type.ct no longer reads through UnitGraphNsRec::get()"
fi
if grep -q 'static struct UnitGraphNsRec g_ct_UnitGraphNsRec' selfhost/ct-ast/build/UnitGraph.type.ct; then
    bad "retired definition" "the file-scope g_ct_UnitGraphNsRec definition is still in the unit"
else
    ok "the file-scope g_ct_UnitGraphNsRec definition is gone"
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
        *b_mutable_defs=101*baseline=130*ns_stateful_types=15*\ baseline=26*) ok "dg09 (b) ratchet: $first" ;;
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
if awk -F '\t' '$1=="selfhost/ct-ast/build/UnitGraph.type.ct"{print $3}' tools/gates/dg09-b-register.tsv | grep -qx 'g_ct_UnitGraphNsRec'; then
    bad "dg09 (b) register shape" "the retired g_ct_UnitGraphNsRec row is still registered"
elif [ -n "$(awk -F '\t' '$1=="selfhost/ct-ast/build/UnitGraph.type.ct"' tools/gates/dg09-b-register.tsv)" ]; then
    bad "dg09 (b) register shape" "UnitGraph.type.ct still has a file-scope (b) row"
else
    ok "dg09 (b) register shape: UnitGraph.type.ct has no (b) row"
fi
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    first=$(head -1 "$work/dg09r.out")
    case $first in
        *rows=101*scan=101*diff=0*) ok "dg09 (b) register: $first" ;;
        *) bad "dg09 (b) register numbers" "$first" ;;
    esac
else
    bad "dg09 (b) register" "$(head -4 "$work/dg09r.out" | tr '\n' ' ')"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_unitgraph: OK"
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
        if u["path"] == "selfhost/ct-ast/build/UnitGraph.type.ct"]
assert len(unit) == 1, "UnitGraph.type.ct not in the facts"
u = unit[0]
gnames = [g["name"] for g in u["globals"]]
assert gnames == [], "file-scope globals appeared: %s" % gnames
fns = {f["name"]: f for f in u["functions"]}
for n in ("get", "unitgraph_reaches", "unitgraph_cache_order"):
    assert n in fns, "%s() is gone" % n
    assert fns[n]["kind"] == "static", "%s() is not static: %s" % (n, fns[n])
assert "unitgraph_cache_order_rec" in fns, "the recursive trait method is gone"
assert fns["unitgraph_cache_order_rec"]["kind"] != "static", \
    "unitgraph_cache_order_rec became static"
tys = {t["name"]: t for t in u["types"]}
for name, want in (("UnitGraph", ["units", "n"]), ("UnitGraphNsRec", [])):
    rows = [n for n in tys if n.endswith(name)]
    assert len(rows) == 1, "unit %s rows changed: %s" % (name, sorted(tys))
    got = [f["name"] for f in tys[rows[0]]["fields"]]
    assert got == want, "%s layout changed: %s" % (name, got)
iface = [n for n in tys if n.endswith("ct_UnitGraphNsRecOps")]
assert len(iface) == 1, "the ct_UnitGraphNsRecOps trait row is gone: %s" % sorted(tys)
print("audit facts: UnitGraph.type.ct has no file-scope global, get() and the "
      "two graph queries stay static, the ct_UnitGraphNsRecOps trait method "
      "stays instance, and the UnitGraph/UnitGraphNsRec layouts are unchanged")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- unit-graph/build behaviour: multi-unit check, dependency order, cache ---
behaviour_probe() { # <probe> <what it covers>
    if sh "test/ast/$1.sh" "$ct" >"$work/$1.out" 2>"$work/$1.err"; then
        ok "$1 ($2)"
    else
        bad "$1" "$(cat "$work/$1.out" "$work/$1.err" | tail -8)"
    fi
}
behaviour_probe p69_unitgraph "multi-unit check reuses the build unit graph, writes nothing"
behaviour_probe lang53_cache "dependency-first order + incremental cache key shape"
behaviour_probe sh183_cache_key_a0 "cache key reuse and the A0 path"
behaviour_probe cap_text "build fingerprint/cache over unit text"
behaviour_probe cap_path_real "cache key under a long output directory"

[ "$fail" -eq 0 ] && echo "p209_unitgraph: OK"
exit "$fail"
