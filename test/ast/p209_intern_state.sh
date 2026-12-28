#!/bin/sh
# SH-209 DG-09 (a)-slice: the intern pool state lives on `Intern`.
#
# `source/Intern.h.ct` kept the five D-117 (a) value definitions of the unit:
# `static int g_ct_dir_ncname;` (L63, the #c-name cursor), `static char
# **g_iset;` (L100), `static int *g_ilen;` (L101), `static int g_icap;`
# (L102) and `static int g_icount;` (L103).  The sixth file-scope definition,
# `static struct CtDirCName g_ct_dir_cnames[CT_DIR_CNAME_MAX];` (L62), is
# D-117 (b); this slice leaves it alone and the (b) register must keep its row.
#
# The slice parks the cursor and the four pool slots on the existing `Intern`
# record in the singleton-instance shape of battle `sh209-dg09-ab` (verdict B,
# D-117 "形态优先"): the instance is the function-local `static` inside
# `Intern::get()` (function scope, neither (a) nor (b)).  No file-scope value
# and no holding slot are added; `--class b` stays 130 and `--register` diffs
# to 0.
#
# `InternNs` keeps its static method names/signatures and the 773 call-site
# surface; each helper reaches the state through `Intern::get()`.  The three
# free `ct_dir_cname_*` entries stay free functions and reach the cursor the
# same way.  No new type, no new `char *` declaration, no `goto`, no `static`
# method called through an instance handle (D-116), no `--emit-c` product-set
# change.
#
# The probe has four parts:
#   * the static shape (tools/intern_state_check.py): the five retired names
#     only in comments, the (b) table the only file-scope data definition, the
#     six `Intern` fields, `get()` ahead of `ct_dir_cname_reset`, all accesses
#     through `Intern::get()`/the typed `in` local, the write paths and the
#     public `InternNs` + free surface intact;
#   * the DG-09 gate: no (a) row for this unit, (b) stayed at 130, the register
#     still diffs to 0, its Intern.h.ct row is only the (b) table;
#   * the compiler's own audit facts: the file-scope set is only
#     `g_ct_dir_cnames` and `get()` is a static member of `struct source_Intern`;
#   * the behaviour: `s55_cname.sh`, `s55_cname_negatives.sh` and
#     `test/gates/entry_c_name.sh` pass, and a `#c-name` program emits the same
#     C as the frozen-seed compiler and runs to its expected result.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09i).
#
# Usage: sh test/ast/p209_intern_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209intern.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/intern_state: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/intern_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,6p' "$work/selftest.out")"
fi

if python3 tools/intern_state_check.py --check >"$work/check.out" 2>&1; then
    ok "the intern pool state is on the Intern singleton ($(tr '\n' ';' <"$work/check.out" | sed 's/;*$//'))"
else
    bad "the intern pool state is on the Intern singleton" "$(sed -n '1,12p' "$work/check.out")"
fi

# --- the DG-09 gate itself ---------------------------------------------------
python3 tools/check-dg09-scope.py --class a >"$work/dg09a.out" 2>&1
if grep -q 'VIOLATION' "$work/dg09a.out"; then
    bad "dg09 (a) scan" "$(grep -m2 'VIOLATION' "$work/dg09a.out")"
elif grep -q 'source/Intern.h.ct' "$work/dg09a.out"; then
    bad "dg09 (a) scan" "$(grep -m3 'source/Intern.h.ct' "$work/dg09a.out")"
else
    ok "dg09 (a) scan: $(head -1 "$work/dg09a.out"), no Intern.h.ct row"
fi
if python3 tools/check-dg09-scope.py --class b >"$work/dg09b.out" 2>&1; then
    ok "dg09 (b) ratchet: $(head -1 "$work/dg09b.out")"
else
    bad "dg09 (b) ratchet" "$(head -3 "$work/dg09b.out" | tr '\n' ' ')"
fi
if grep -q 'b_mutable_defs' tools/gates/dg09-scope-baseline.tsv \
    && awk -F '\t' '$1=="b_mutable_defs"{print $2}' tools/gates/dg09-scope-baseline.tsv | grep -qx 130 \
    && awk -F '\t' '$1=="ns_stateful_types"{print $2}' tools/gates/dg09-scope-baseline.tsv | grep -qx 26; then
    ok "dg09 baseline still b=130 / types=26 (no baseline raise)"
else
    bad "dg09 baseline" "the frozen b/types baseline moved"
fi
if [ -f tools/gates/dg09-b-register.tsv ]; then
    if grep -qE 'g_ct_dir_ncname|g_iset|g_ilen|g_icap|g_icount' tools/gates/dg09-b-register.tsv; then
        bad "dg09 (b) register shape" "the register still lists a retired (a) name"
    elif awk -F '\t' '$1=="selfhost/ct-ast/source/Intern.h.ct"{print $3}' tools/gates/dg09-b-register.tsv | grep -qx 'g_ct_dir_cnames'; then
        ok "dg09 (b) register shape: Intern.h.ct carries only the g_ct_dir_cnames row"
    else
        bad "dg09 (b) register shape" "the (b) g_ct_dir_cnames row is gone"
    fi
fi
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    ok "dg09 (b) register: $(head -1 "$work/dg09r.out")"
else
    bad "dg09 (b) register" "$(head -4 "$work/dg09r.out" | tr '\n' ' ')"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_intern_state: OK"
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
        if u["path"] == "selfhost/ct-ast/source/Intern.h.ct"]
assert len(unit) == 1, "Intern.h.ct not in the facts"
u = unit[0]
names = {g["name"] for g in u["globals"]}
assert names == {"g_ct_dir_cnames"}, "the file-scope set is not the (b) table: %s" % sorted(names)
fns = {f["name"]: f for f in u["functions"]}
g = fns["get"]
assert g["kind"] == "static", "get is not a static member: %s" % g["kind"]
assert g["target"] in ("struct source_Intern", "Intern"), g["target"]
for meth in ("hash", "grow", "put", "intern", "intern_len", "join", "reset"):
    f = fns[meth]
    assert f["kind"] == "static", "%s is not a static member" % meth
    assert f["target"] == "struct source_InternNs", "%s target %s" % (meth, f["target"])
for fn in ("ct_dir_cname_reset", "ct_dir_cname_add", "ct_dir_cname_for"):
    assert fn in fns, "%s is gone" % fn
print("audit facts: only g_ct_dir_cnames stays file-scope, get() is a static "
      "member of Intern, the InternNs statics and free entries remain")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- the cname behaviour fixtures --------------------------------------------
if sh test/ast/s55_cname.sh "$ct" >"$work/s55.out" 2>"$work/s55.err"; then
    ok "s55_cname.sh: $(tail -n 1 "$work/s55.out")"
else
    bad "s55_cname.sh" "$(cat "$work/s55.out" "$work/s55.err" | head -8)"
fi
if sh test/ast/s55_cname_negatives.sh "$ct" >"$work/s55neg.out" 2>"$work/s55neg.err"; then
    ok "s55_cname_negatives.sh: $(tail -n 1 "$work/s55neg.out")"
else
    bad "s55_cname_negatives.sh" "$(cat "$work/s55neg.out" "$work/s55neg.err" | head -8)"
fi
if bash test/gates/entry_c_name.sh "$ct" >"$work/entry.out" 2>"$work/entry.err"; then
    ok "entry_c_name.sh: $(tail -n 1 "$work/entry.out")"
else
    bad "entry_c_name.sh" "$(cat "$work/entry.out" "$work/entry.err" | head -8)"
fi

# --- the oracle: the frozen seed's compiler ---------------------------------
seedct="$work/seed-ct-ast"
if sh selfhost/seed-ct.sh build "$seedct" >"$work/seedct.out" 2>&1; then
    "$ct" --emit-c test/ast/s55_cname.ct -o "$work/cname.c" >"$work/cname.out" 2>"$work/cname.err"
    rc1=$?
    "$seedct" --emit-c test/ast/s55_cname.ct -o "$work/cname.seed.c" >"$work/cname.seed.out" 2>"$work/cname.seed.err"
    rc2=$?
    if [ "$rc1" -eq 0 ] && [ "$rc2" -eq 0 ] && cmp -s "$work/cname.c" "$work/cname.seed.c"; then
        ok "the #c-name fixture emits byte-identical C to the seed compiler"
    else
        bad "#c-name emitted C" "rc=$rc1/$rc2; $(sed -n '1,2p' "$work/cname.err" "$work/cname.seed.err")"
    fi
    if "$ct" build test/ast/s55_cname.ct -o "$work/cname.bin" >"$work/cname.build" 2>&1 \
        && "$work/cname.bin" >"$work/cname.run" 2>&1; then
        ok "the #c-name fixture builds and runs through the new compiler"
    else
        bad "#c-name fixture run" "$(sed -n '1,3p' "$work/cname.build")"
    fi
else
    bad "building the oracle ct-ast from the frozen seed" \
        "$(sed -n '1,4p' "$work/seedct.out")"
fi

[ "$fail" -eq 0 ] && echo "p209_intern_state: OK"
exit "$fail"
