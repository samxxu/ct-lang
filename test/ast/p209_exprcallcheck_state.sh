#!/bin/sh
# SH-209 DG-09 stage II: the ExprCallCheck host leaves the file scope.
#
# `grammar/ExprCallCheck.type.ct` kept its `ExprCallCheck` instance in the
# file-scope value definition `static struct ExprCallCheck g_expr_call_check;`
# (D-117 (b), register row
# `selfhost/ct-ast/grammar/ExprCallCheck.type.ct:217 g_expr_call_check`).  The
# slice deletes that definition and holds the same process-lifetime instance
# in a function-local `static struct ExprCallCheck` inside the existing
# `ExprCallCheck::get()` accessor.  `--class b` drops 119 -> 118 and the
# register diffs to 0.  `ns_stateful_types` stays 20: `ExprCallCheck` is not
# a zero-field `*Ns` type, and no namespace impl in the unit reached the
# retired global.
#
# `ExprCallCheck::get()` already is the host accessor (Expr.h.ct binds
# `g_expr.slices.call_check = ExprCallCheck::get();`); its name/signature/
# visibility is unchanged.  `ExprCallCheck` has a trait impl and the generated
# C carries a trait-vptr static initialiser: the function-local static is
# initialised through the same emitter `emit_vptr_stmts` path used by
# `EmitBoundary.c`'s `entry`, `StmtMatch.c`'s `match_host`, and the stage II
# host slices, verified by the two-round seed re-sign and `check-seed`.  No
# new get(), type, field, method, `char *` or goto is added; no static method
# through an instance handle (D-116); the ExprCallCheck type-cap row (host/2/9)
# and the 8 ExprBinding instance methods are untouched.
#
# The probe has four parts:
#   * the static shape (tools/exprcallcheck_state_check.py): no
#     g_expr_call_check, no file-scope data or type in the unit, exactly one
#     `ExprCallCheck::get()` returning its single function-local static, and
#     the 8 ExprBinding instance methods;
#   * the DG-09 gate: (a) 0, (b) 118 against the frozen 130 baseline, the
#     register lost only the g_expr_call_check row and still diffs to 0;
#   * the compiler's own audit facts: the unit has no file-scope global, get
#     is a static member, ExprCallCheck still has its 2 fields and no new
#     type;
#   * the behaviour: function-pointer call judgement, static-map argument
#     types, receiver mutability and type-host arity fixtures stay green.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_exprcallcheck_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209exprcall.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/exprcallcheck: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/exprcallcheck_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/exprcallcheck_state_check.py --check >"$work/check.out" 2>&1; then
    ok "ExprCallCheck has no g_expr_call_check file-scope value and get() returns a function-local static ($(tail -n 1 "$work/check.out"))"
else
    bad "ExprCallCheck shape" "$(sed -n '1,12p' "$work/check.out")"
fi
if grep -Fq 'g_expr.slices.call_check = ExprCallCheck::get();' selfhost/ct-ast/grammar/Expr.h.ct; then
    ok "the cross-unit ExprCallCheck::get() caller is unchanged"
else
    bad "cross-unit caller" "Expr.h.ct no longer binds g_expr.slices.call_check through ExprCallCheck::get()"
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
if awk -F '\t' '$1=="selfhost/ct-ast/grammar/ExprCallCheck.type.ct"{print $3}' tools/gates/dg09-b-register.tsv | grep -qx 'g_expr_call_check'; then
    bad "dg09 (b) register shape" "the retired g_expr_call_check row is still registered"
elif [ -n "$(awk -F '\t' '$1=="selfhost/ct-ast/grammar/ExprCallCheck.type.ct"' tools/gates/dg09-b-register.tsv)" ]; then
    bad "dg09 (b) register shape" "ExprCallCheck.type.ct still has a file-scope (b) row"
else
    ok "dg09 (b) register shape: ExprCallCheck.type.ct has no (b) row"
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
        echo; [ "$fail" -eq 0 ] && echo "p209_exprcallcheck: OK"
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
        if u["path"] == "selfhost/ct-ast/grammar/ExprCallCheck.type.ct"]
assert len(unit) == 1, "ExprCallCheck.type.ct not in the facts"
u = unit[0]
gnames = [g["name"] for g in u["globals"]]
assert gnames == [], "file-scope globals changed: %s" % gnames
fns = {f["name"]: f for f in u["functions"]}
assert "get" in fns, "ExprCallCheck::get() is gone"
assert fns["get"]["kind"] == "static", fns["get"]
assert "argtype_mismatch_text" in fns, "Expr::argtype_mismatch_text() is gone"
assert fns["argtype_mismatch_text"]["kind"] != "static", fns["argtype_mismatch_text"]
want = ["binding_convert", "arity_check", "map_arity", "argtype_mismatch",
        "argtype_check", "argtype_check_static", "record_call",
        "recv_mut_check"]
missing = [n for n in want if n not in fns]
assert not missing, "ExprCallCheck methods missing: %s" % missing
tys = {t["name"]: t for t in u["types"]}
assert sorted(tys) == [], "unit types changed: %s" % sorted(tys)
core = [x for x in d["units"]
        if x["path"] == "selfhost/ct-ast/grammar/ExprCore.type.ct"]
assert len(core) == 1, "ExprCore.type.ct not in the facts"
defs = [t for t in core[0]["types"] if t["name"].endswith("ExprCallCheck")]
assert len(defs) == 1, "expected one ExprCallCheck type, got %s" % [t["name"] for t in defs]
assert len(defs[0]["fields"]) == 2, \
    "ExprCallCheck field count changed: %s" % defs[0]["fields"]
print("audit facts: ExprCallCheck.type.ct has no file-scope global, get is a "
      "static member, the 8 ExprBinding methods and one ExprCallCheck "
      "two-field layout remain")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- call / judgement behaviour fixtures -------------------------------------
if sh test/ast/p69_calls.sh "$ct" >"$work/p69.out" 2>"$work/p69.err"; then
    ok "function-pointer call judgement probe stays green ($(tail -n 1 "$work/p69.out"))"
else
    bad "p69_calls fixture" "$(tail -8 "$work/p69.out" "$work/p69.err" 2>/dev/null)"
fi

p25=test/modules/p25_static_argtype
rm -rf "$work/p25ok"; mkdir -p "$work/p25ok"
if "$ct" build --emit-c -I "$p25" "$p25/ok.ct" -o "$work/p25ok" >"$work/p25ok.out" 2>"$work/p25ok.err" \
   && ! grep -qF "type mismatch" "$work/p25ok.err"; then
    ok "p25_static_argtype_ok (all four forms, no false positive)"
else
    bad "p25_static_argtype_ok" "$(head -5 "$work/p25ok.err" 2>/dev/null)"
fi
for pair in "aux6:probe_find" "q3:g" "q4:f"; do
    f=${pair%%:*}; fn=${pair##*:}
    rm -rf "$work/p25$f"; mkdir -p "$work/p25$f"
    if ! "$ct" build --emit-c -I "$p25" "$p25/$f.ct" -o "$work/p25$f" >"$work/p25$f.out" 2>"$work/p25$f.err" \
       && grep -qF "error: type mismatch: '$fn' argument 1: expected 'char *', got 'int'" "$work/p25$f.err"; then
        ok "p25_static_argtype_$f (call argument type compared)"
    else
        bad "p25_static_argtype_$f" "$(head -5 "$work/p25$f.err" 2>/dev/null)"
    fi
done

sh60=test/modules/sh60_recv_mut
rm -rf "$work/sh60ok"; mkdir -p "$work/sh60ok"
if "$ct" build --emit-c -I "$sh60" "$sh60/ok.ct" -o "$work/sh60ok" >"$work/sh60ok.out" 2>"$work/sh60ok.err" \
   && ! grep -qF "writes its receiver" "$work/sh60ok.err"; then
    ok "sh60_recv_ok (read on literal/const and write on a buffer stay silent)"
else
    bad "sh60_recv_ok" "$(head -3 "$work/sh60ok.err" 2>/dev/null)"
fi
for pair in "bad_literal:literal" "bad_const:top-level const value" "bad_qualified:literal"; do
    f=${pair%%:*}; why=${pair##*:}
    rm -rf "$work/sh60$f"; mkdir -p "$work/sh60$f"
    if "$ct" build --emit-c -I "$sh60" "$sh60/$f.ct" -o "$work/sh60$f" >"$work/sh60$f.out" 2>"$work/sh60$f.err" \
       && grep -qF "writes its receiver, but the receiver is a $why" "$work/sh60$f.err"; then
        ok "sh60_recv_$f warns on a $why receiver"
    else
        bad "sh60_recv_$f" "$(head -3 "$work/sh60$f.err" 2>/dev/null)"
    fi
done
if "$ct" check "$sh60/bad_literal.ct" >"$work/sh60litc.out" 2>"$work/sh60litc.err"; then
    bad "sh60_recv_literal_check" "expected a non-zero exit"
elif grep -qF "error: 'toUpper' writes its receiver, but the receiver is a literal" "$work/sh60litc.err"; then
    ok "sh60_recv_literal_check (same record is an error under check)"
else
    bad "sh60_recv_literal_check" "$(head -3 "$work/sh60litc.err" 2>/dev/null)"
fi
if "$ct" check "$sh60/bad_hdr.ct" >"$work/sh60hdr.out" 2>"$work/sh60hdr.err"; then
    bad "sh60_mut_hdr_only" "expected a non-zero exit"
elif grep -qF "receiver mutability is only valid on a .m.ct trait method" "$work/sh60hdr.err"; then
    ok "sh60_mut_hdr_only (a dynamic trait method cannot carry mut)"
else
    bad "sh60_mut_hdr_only" "$(head -3 "$work/sh60hdr.err" 2>/dev/null)"
fi
if "$ct" check "$sh60/bad_prefix.m.ct" >"$work/sh60pre.out" 2>"$work/sh60pre.err"; then
    bad "sh60_mut_prefix" "expected a non-zero exit"
elif grep -qF "receiver mutability is written after the parameter list" "$work/sh60pre.err"; then
    ok "sh60_mut_prefix (the prefix spelling names the postfix form)"
else
    bad "sh60_mut_prefix" "$(head -3 "$work/sh60pre.err" 2>/dev/null)"
fi

# --- type-host arity fixtures ------------------------------------------------
rm -rf "$work/mhta"; mkdir -p "$work/mhta"
if "$ct" build --emit-c -I test/modules/map_unit_type \
        test/modules/p20_type_host_arity/ok.ct -o "$work/mhta" \
        >"$work/mhta.out" 2>"$work/mhta.err" \
   && ! grep -qF "arity mismatch" "$work/mhta.err" \
   && cc -Wall -Wextra -std=c99 -I test/modules/map_unit_type/ctypes \
        "$work/mhta"/*.c -o "$work/mhta.bin" 2>"$work/mhta.cc" \
   && "$work/mhta.bin" >"$work/mhta.stdout" 2>&1 \
   && cmp -s "$work/mhta.stdout" test/modules/p20_type_host_arity/ok.expected.out; then
    ok "p20_type_host_arity_ok (statement, initialiser, condition, nested)"
else
    bad "p20_type_host_arity_ok" "$(cat "$work/mhta.err" "$work/mhta.cc" "$work/mhta.stdout" 2>/dev/null | head -5)"
fi
rm -rf "$work/mhtf"; mkdir -p "$work/mhtf"
if "$ct" build --emit-c --check-level=warn -I test/modules/map_unit_type \
        test/modules/p20_type_host_arity/few.ct -o "$work/mhtf" \
        >"$work/mhtf.out" 2>"$work/mhtf.err"; then
    bad "p20_type_host_arity_few" "expected a non-zero exit"
elif grep -qF "a map call has fewer arguments than its binding" "$work/mhtf.err"; then
    ok "p20_type_host_arity_few (a bare statement call one argument short)"
else
    bad "p20_type_host_arity_few" "$(head -2 "$work/mhtf.err")"
fi
rm -rf "$work/mhtm"; mkdir -p "$work/mhtm"
if "$ct" build --emit-c --check-level=warn -I test/modules/map_unit_type \
        test/modules/p20_type_host_arity/more.ct -o "$work/mhtm" \
        >"$work/mhtm.out" 2>"$work/mhtm.err" \
   && grep -qF "warning: arity mismatch: 'toLong' takes 1 argument(s), 2 given" "$work/mhtm.err"; then
    ok "p20_type_host_arity_more (one argument too many, nested in a call)"
else
    bad "p20_type_host_arity_more" "$(cat "$work/mhtm.err" 2>/dev/null | head -5)"
fi

[ "$fail" -eq 0 ] && echo "p209_exprcallcheck: OK"
exit "$fail"
