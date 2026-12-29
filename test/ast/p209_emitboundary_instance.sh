#!/bin/sh
# SH-209 DG-09 stage II: the bound EntryWriter leaves the file scope.
#
# `build/EmitBoundary.type.ct` kept the one bound writer in the file-scope
# value definition `static struct EntryWriter g_entry;` (D-117 (b), register
# row `build/EmitBoundary.type.ct:40 g_entry`).  Stage II moves the holding
# slot into a function-local `static struct EntryWriter` in a private helper
# (`EmitBoundaryRun::entry_writer()`); the unit now has no file-scope data definition
# at all.  `--class b` drops 130 -> 129 at this slice (and later DG-09
# stage II slices lower it further: the live pin below tracks the tree),
# `--class a` stays 0, and the (b) register loses the row with diff=0.
#
# The shape is the "equivalent function-scope holder" allowed by the slice:
# adding `EntryWriter::get()` would be method 70 on the pinned `EntryWriter`
# (type-cap baseline 69 methods, only-down), so the holder is a private
# static method on the existing `EmitBoundaryRun` companion (a `.type.ct`
# unit cannot define a free function) and the record's public method face is
# untouched.  No new
# type, no new `char *`, no goto, no static method through an instance handle
# (D-116), no change to the EmitBoundary function names/signatures.
#
# The probe has four parts:
#   * the static shape (tools/emitboundary_state_check.py): no file-scope
#     data, no g_entry name, one private holder, 27 forwarders bound through
#     it;
#   * the DG-09 gate: (a) 0, (b) 128 against the frozen 130 baseline
#     (129 at this slice; advanced by the StmtMatch slice), the
#     register lost the EmitBoundary row and still diffs to 0;
#   * the compiler's own audit facts: the unit has no globals and the holder
#     is a private static method;
#   * the behaviour: the emit helper back-pointer fixture, the emit realloc
#     ratchet and p88_emit (the emitter corpus) stay green.  (The historical
#     test/ref1/check_emit_entry.py and check_o75_emit.py already fail at
#     HEAD on their old ct_-prefixed companion names, so they are not used
#     as pass evidence for this slice.)
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_emitboundary_instance.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209emitboundary.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/emitboundary: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/emitboundary_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,6p' "$work/selftest.out")"
fi
if python3 tools/emitboundary_state_check.py --check >"$work/check.out" 2>&1; then
    ok "EmitBoundary has no file-scope data and binds the writer through a function-local static ($(tail -n 1 "$work/check.out"))"
else
    bad "EmitBoundary shape" "$(sed -n '1,12p' "$work/check.out")"
fi

# --- the DG-09 gate itself ---------------------------------------------------
python3 tools/check-dg09-scope.py --class a >"$work/dg09a.out" 2>&1
if grep -q 'VIOLATION' "$work/dg09a.out"; then
    bad "dg09 (a) scan" "$(grep -m2 'VIOLATION' "$work/dg09a.out")"
elif grep -q 'EmitBoundary.type.ct' "$work/dg09a.out"; then
    bad "dg09 (a) scan" "$(grep -m3 'EmitBoundary.type.ct' "$work/dg09a.out")"
else
    ok "dg09 (a) scan: $(head -1 "$work/dg09a.out")"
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
if [ -f tools/gates/dg09-b-register.tsv ]; then
    if awk -F '\t' '$1=="selfhost/ct-ast/build/EmitBoundary.type.ct"{print $3}' tools/gates/dg09-b-register.tsv | grep -qx 'g_entry'; then
        bad "dg09 (b) register shape" "the retired g_entry row is still registered"
    else
        ok "dg09 (b) register shape: EmitBoundary.type.ct has no row"
    fi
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
        echo; [ "$fail" -eq 0 ] && echo "p209_emitboundary: OK"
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
        if u["path"] == "selfhost/ct-ast/build/EmitBoundary.type.ct"]
assert len(unit) == 1, "EmitBoundary.type.ct not in the facts"
u = unit[0]
assert u["globals"] == [], "file-scope globals remain: %s" % u["globals"]
fns = {f["name"]: f for f in u["functions"]}
assert "entry_writer" in fns, "the function-scope holder is gone"
assert fns["entry_writer"]["kind"] == "static", fns["entry_writer"]
for meth in ("bind", "plan_reset", "plan_program", "plan_abi", "plan_map",
             "plan_model", "unit_needs_layer", "unit_dead_builtin",
             "inst_layout_owner", "program", "header", "map", "model", "unit",
             "unit_header", "last_error", "error_line", "error_col",
             "set_path", "bind_units", "bind_io_mask", "clear_builtins",
             "add_builtin", "no_write", "ntmp", "set_user_trim",
             "set_lir_body_hook"):
    assert meth in fns, "%s is gone" % meth
print("audit facts: no file-scope globals, entry_writer is a static "
      "member, all 27 boundary forwarders remain")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- the emit/entry behaviour fixtures ---------------------------------------
if sh test/ast/p209_emit_backptr.sh >"$work/backptr.out" 2>"$work/backptr.err"; then
    ok "p209_emit_backptr.sh: $(tail -n 1 "$work/backptr.out")"
else
    bad "p209_emit_backptr.sh" "$(cat "$work/backptr.out" "$work/backptr.err" | head -8)"
fi
if sh test/gates/d2_emit_realloc.sh "$root" >"$work/d2.out" 2>"$work/d2.err"; then
    ok "d2_emit_realloc.sh: $(tail -n 1 "$work/d2.out")"
else
    bad "d2_emit_realloc.sh" "$(cat "$work/d2.out" "$work/d2.err" | head -8)"
fi
if bash test/ast/p88_emit.sh "$ct" >"$work/p88.out" 2>"$work/p88.err"; then
    ok "p88_emit.sh: $(tail -n 1 "$work/p88.out")"
else
    bad "p88_emit.sh" "$(cat "$work/p88.out" "$work/p88.err" | head -8)"
fi

[ "$fail" -eq 0 ] && echo "p209_emitboundary: OK"
exit "$fail"
