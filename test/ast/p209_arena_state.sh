#!/bin/sh
# SH-209 DG-09 stage II: the Arena session leaves the file scope.
#
# `ast/Arena.type.ct` kept its one `Arena` instance in the file-scope value
# definition `static struct Arena g_arena;` (D-117 (b), register row
# `selfhost/ct-ast/ast/Arena.type.ct:177 g_arena`).  The slice deletes that
# definition and holds the same process-lifetime instance in a function-local
# `static struct Arena` inside the existing `Arena::get()` accessor.  The unit
# had no other file-scope data, so it now scans to zero (a) and zero (b) rows.
# `--class b` drops 127 -> 126 and the register diffs to 0.
#
# `get()` already is the one session accessor (main.ct, ParseUnit.h.ct,
# TBuilder.type.ct and others call it); its name/signature/visibility is
# unchanged.  No new type/field, no new `char *`, no goto, no static method
# through an instance handle (D-116).
#
# The probe has four parts:
#   * the static shape (tools/arena_state_check.py): no file-scope (a) or
#     (b) data, no g_arena name, exactly one `Arena::get()` that returns its
#     single function-local static, no extra get(), no instance-handle call;
#   * the DG-09 gate: (a) 0, (b) 126 against the frozen 130 baseline, the
#     register lost only the g_arena row and still diffs to 0;
#   * the compiler's own audit facts: the unit has no globals, get() is a
#     static member and the 3 Arena fields remain;
#   * the behaviour: the arena memory/growth fixtures stay green.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_arena_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209arena.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/arena: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/arena_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/arena_state_check.py --check >"$work/check.out" 2>&1; then
    ok "Arena has no file-scope data and get() returns a function-local static ($(tail -n 1 "$work/check.out"))"
else
    bad "Arena shape" "$(sed -n '1,12p' "$work/check.out")"
fi
if grep -Fq 'Arena::get()' selfhost/ct-ast/main.ct \
        && grep -Fq 'Arena::get()' selfhost/ct-ast/grammar/ParseUnit.h.ct \
        && grep -Fq 'Arena::get()' selfhost/ct-ast/tir/TBuilder.type.ct; then
    ok "the cross-unit Arena::get() callers are unchanged"
else
    bad "cross-unit callers" "main.ct, ParseUnit.h.ct or TBuilder.type.ct no longer calls Arena::get()"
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
        *b_mutable_defs=110*baseline=130*ns_stateful_types=15*\ baseline=26*) ok "dg09 (b) ratchet: $first" ;;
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
if awk -F '\t' '$1=="selfhost/ct-ast/ast/Arena.type.ct"{print $3}' tools/gates/dg09-b-register.tsv | grep -qx 'g_arena'; then
    bad "dg09 (b) register shape" "the retired g_arena row is still registered"
else
    ok "dg09 (b) register shape: Arena.type.ct has no row"
fi
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    first=$(head -1 "$work/dg09r.out")
    case $first in
        *rows=110*scan=110*diff=0*) ok "dg09 (b) register: $first" ;;
        *) bad "dg09 (b) register numbers" "$first" ;;
    esac
else
    bad "dg09 (b) register" "$(head -4 "$work/dg09r.out" | tr '\n' ' ')"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_arena: OK"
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
        if u["path"] == "selfhost/ct-ast/ast/Arena.type.ct"]
assert len(unit) == 1, "Arena.type.ct not in the facts"
u = unit[0]
assert u["globals"] == [], "file-scope globals remain: %s" % u["globals"]
fns = {f["name"]: f for f in u["functions"]}
assert "get" in fns, "Arena::get() is gone"
assert fns["get"]["kind"] == "static", fns["get"]
tys = {t["name"]: t for t in u["types"]}
ar = [t for name, t in tys.items() if name.endswith("Arena")]
assert len(ar) == 1, "expected one Arena type, got %s" % sorted(tys)
assert len(ar[0]["fields"]) == 3, "Arena field count changed: %s" % ar[0]["fields"]
print("audit facts: no file-scope globals, get is a static member, "
      "the 3 Arena fields remain")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- the arena behaviour fixtures --------------------------------------------
if sh test/ast/p129_arena.sh "$ct" >"$work/p129.out" 2>"$work/p129.err"; then
    ok "p129_arena.sh: $(tail -n 1 "$work/p129.out")"
else
    bad "p129_arena.sh" "$(cat "$work/p129.out" "$work/p129.err" | head -8)"
fi
if sh test/ast/arena_grow.sh "$ct" >"$work/grow.out" 2>"$work/grow.err"; then
    ok "arena_grow.sh: $(tail -n 1 "$work/grow.out")"
else
    bad "arena_grow.sh" "$(cat "$work/grow.out" "$work/grow.err" | head -8)"
fi

[ "$fail" -eq 0 ] && echo "p209_arena: OK"
exit "$fail"
