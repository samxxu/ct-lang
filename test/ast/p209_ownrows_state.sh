#!/bin/sh
# SH-209 DG-09 stage II: the OwnRows StrRetain host leaves the file scope.
#
# `semantics/OwnershipPlanner.type.ct` kept its `StrRetain` instance in the
# file-scope value definition `static struct StrRetain g_own_rows;` (D-117
# (b), register row
# `selfhost/ct-ast/semantics/OwnershipPlanner.type.ct:135 g_own_rows`).  The
# slice deletes that definition and holds the same process-lifetime instance
# in a function-local `static struct StrRetain own_rows_session;` inside the
# existing `OwnRows::own_obj()` accessor.
# `--class b` drops 110 -> 109 and the register diffs to 0.  The unit's OTHER
# file-scope (b) row, `static struct OwnPlanner g_own;` (line 271 -> 269),
# was out of the 21st slice; the next slice moved it into the existing
# `OwnPlanner::get()` as a function-local static, so this probe now pins the
# final shape: no mutable file-scope data at all, `own_obj()` reaching the
# planner through `OwnPlanner::get()`, and its own `own_rows_session` static
# unchanged.  `--class b` is 108, the register's `g_own` row is gone, and
# `ns_stateful_types` stays 15.
#
# `OwnRows::own_obj()` already is the accessor (`if (!o->rows) ...;
# return o;`); its name, `pub static` visibility and
# `struct OwnPlanner *` signature are unchanged, as are `OwnRows::own_state()`
# (the `(struct StrRetain *)OwnRows::own_obj()->rows` reader every row helper
# uses) and the whole `impl OwnRows` / `OwnRowsPush` / `OwnSession` /
# `OwnBlock` / `OwnText` / `OwnType` / `OwnRet` / `OwnFind` / `OwnClass` /
# `OwnHost` / `OwnRecHost` / `OwnRec` surface.  `StrRetain` is a plain
# 11-declarator record (no trait impl / vptr initialiser); no new type, field,
# method, `get()`, `char *` or goto is added, and no static method is called
# through an instance handle (D-116).  `g_pkg` / `g_pat` are untouched.
#
# The probe has four parts:
#   * the static shape (tools/ownrows_state_check.py): no g_own_rows AND no
#     g_own at file scope; OwnPlanner::get() holds a function-local
#     `static struct OwnPlanner own_planner_session`; own_obj() reaches it via
#     OwnPlanner::get() and seeds the planner's rows with its own function-local
#     static `own_rows_session`; own_state() unchanged, every impl member and
#     every `StrRetain` / `OwnPlanner` declarator pinned;
#   * the DG-09 gate: (a) 0, (b) 108 against the frozen 130 baseline, the
#     register lost both unit rows and still diffs to 0;
#   * the compiler's own audit facts: g_own_rows and g_own are gone from the
#     unit's globals, own_obj/own_state/get stay static and
#     own_decide/own_move_index stay instance methods, StrRetain keeps its 11
#     fields and OwnPlanner its 4;
#   * the behaviour: the ownership / drop / borrow / leak fixtures -- the
#     factory/try-own, drop-order, return-field, cross-unit drop and
#     borrow-owner cases plus the defer/own, match-ownership, leak-diagnostic
#     and uninit analyses -- stay green.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_ownrows_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209ownrows.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/ownrows: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/ownrows_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/ownrows_state_check.py --check >"$work/check.out" 2>&1; then
    ok "OwnRows has no g_own_rows/g_own file-scope value and own_obj() seeds its function-local static ($(tail -n 1 "$work/check.out"))"
else
    bad "OwnRows shape" "$(sed -n '1,12p' "$work/check.out")"
fi
if grep -Fq 'OwnRows::own_state()->' selfhost/ct-ast/semantics/OwnershipPlanner.type.ct; then
    ok "the own_state() call surface is unchanged"
else
    bad "call surface" "OwnershipPlanner.type.ct no longer reads through OwnRows::own_state()"
fi
if grep -q 'static struct StrRetain g_own_rows' selfhost/ct-ast/semantics/OwnershipPlanner.type.ct; then
    bad "retired definition" "the file-scope g_own_rows definition is still in the unit"
else
    ok "the file-scope g_own_rows definition is gone"
fi
if grep -q 'static struct OwnPlanner g_own;' selfhost/ct-ast/semantics/OwnershipPlanner.type.ct; then
    bad "g_own" "the file-scope g_own definition is still in the unit"
else
    ok "the file-scope g_own definition is gone"
fi
if grep -q 'static struct OwnPlanner own_planner_session;' selfhost/ct-ast/semantics/OwnershipPlanner.type.ct; then
    ok "OwnPlanner::get() holds its function-local static own_planner_session"
else
    bad "g_own holder" "OwnPlanner::get() lost its function-local static"
fi
if grep -q 'struct OwnPlanner \*o = OwnPlanner::get();' selfhost/ct-ast/semantics/OwnershipPlanner.type.ct; then
    ok "OwnRows::own_obj() takes the planner through OwnPlanner::get()"
else
    bad "own_obj holder" "own_obj() no longer goes through OwnPlanner::get()"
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
if awk -F '\t' '$1=="selfhost/ct-ast/semantics/OwnershipPlanner.type.ct"{print $3}' tools/gates/dg09-b-register.tsv | grep -qx 'g_own_rows'; then
    bad "dg09 (b) register shape" "the retired g_own_rows row is still registered"
elif awk -F '\t' '$1=="selfhost/ct-ast/semantics/OwnershipPlanner.type.ct"{print $3}' tools/gates/dg09-b-register.tsv | grep -qx 'g_own'; then
    bad "dg09 (b) register shape" "the retired g_own row is still registered"
else
    ok "dg09 (b) register shape: OwnershipPlanner.type.ct registers no (b) row"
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
        echo; [ "$fail" -eq 0 ] && echo "p209_ownrows: OK"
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
        if u["path"] == "selfhost/ct-ast/semantics/OwnershipPlanner.type.ct"]
assert len(unit) == 1, "OwnershipPlanner.type.ct not in the facts"
u = unit[0]
gnames = [g["name"] for g in u["globals"]]
assert "g_own_rows" not in gnames, "g_own_rows is still a global: %s" % gnames
assert "g_own" not in gnames, "g_own is still a global: %s" % gnames
fns = {f["name"]: f for f in u["functions"]}
for n in ("own_obj", "own_state", "get"):
    assert n in fns, "%s() is gone" % n
    assert fns[n]["kind"] == "static", "%s() is not static: %s" % (n, fns[n])
for n in ("own_decide", "own_move_index"):
    assert n in fns, "%s is gone" % n
    assert fns[n]["kind"] != "static", "%s became static" % n
tys = {t["name"]: t for t in u["types"]}
for name, want in (
        ("StrRetain", ["live", "blocks", "fields", "locals", "pending",
                       "loop_pending", "switch_pending", "branch_hold",
                       "hitparam", "method", "recv"]),
        ("OwnPlanner", ["rows", "host", "decision", "ret_move"])):
    rows = [n for n in tys if n.endswith(name)]
    assert len(rows) == 1, "unit %s rows changed: %s" % (name, sorted(tys))
    got = [f["name"] for f in tys[rows[0]]["fields"]]
    assert got == want, "%s layout changed: %s" % (name, got)
rows = [n for n in tys if n.endswith("OwnRows") and not n.endswith("OwnRowsPush")]
assert len(rows) == 1, "unit OwnRows rows changed: %s" % sorted(tys)
assert tys[rows[0]]["fields"] == [], "OwnRows gained fields"
print("audit facts: OwnershipPlanner.type.ct has no g_own_rows or g_own "
      "global, own_obj/own_state/get stay static, own_decide/"
      "own_move_index stay instance, StrRetain keeps its 11 declarators and "
      "OwnPlanner its 4")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- ownership / drop / borrow / leak-analysis behaviour ---------------------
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
behaviour_probe p49_own "own factory / zero initializer / return position"
behaviour_probe p71_own "owned object released once (delete diagnostics)"

[ "$fail" -eq 0 ] && echo "p209_ownrows: OK"
exit "$fail"
