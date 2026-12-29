#!/bin/sh
# SH-209 DG-09 stage II: the ExprAdtCtor host leaves the file scope.
#
# `grammar/ExprAdtCtor.h.ct` kept its `ExprAdtCtor` instance in the file-scope
# value definition `static struct ExprAdtCtor g_expr_adt_ctor;` (D-117 (b),
# register row `selfhost/ct-ast/grammar/ExprAdtCtor.h.ct:48 g_expr_adt_ctor`).
# The slice deletes that definition and holds the same process-lifetime
# instance in a function-local `static struct ExprAdtCtor
# expr_adt_ctor_session;` inside the existing `ExprAdtCtor::get()` accessor.
# `--class b` drops 107 -> 106 and the register diffs to 0.
# `ns_stateful_types` stays 15: the unit has no zero-field `*Ns` type and the
# host's name ends in `ExprAdtCtor`, not `Ns`.
#
# `ExprAdtCtor::get()` already is the accessor (`Expr.h.ct:7945` —
# `g_expr.slices.adt_ctor = ExprAdtCtor::get();`); its name, signature and
# visibility are unchanged, and get() stays the ONLY member of
# `impl ExprAdtCtor` (no new get()/method is added).  `ExprAdtCtor` has one
# field (`struct Expr *e` in ExprCore.type.ct) and ONE trait impl
# (`impl ExprNew for ExprAdtCtor`, the five instance methods Box_member_deref,
# new_ahead, parse_new_expr, adt_ctor_ahead, parse_adt_ctor), so the generated
# C carries the `__grammar_exprnew_vptr` trait-vptr static initialiser: the
# function-local static is initialised through the same emitter
# `emit_vptr_stmts` path used by `EmitBoundary.c`'s `entry`, `StmtMatch.c`'s
# `match_host` and the earlier stage II host slices, verified by the two-round
# seed re-sign, `check-seed` and the ADT-constructor behaviour fixtures.  No
# new type, field, method, `char *` or goto is added; no static method through
# an instance handle (D-116); the trait instance methods and the type layout
# are untouched.  `g_pkg` / `g_pat` are not touched.
#
# The probe has four parts:
#   * the static shape (tools/expradtctor_state_check.py): no
#     g_expr_adt_ctor, no file-scope data left in the unit, exactly one
#     `ExprAdtCtor::get()` returning its single function-local static, get()
#     the only `impl ExprAdtCtor` member, the five `impl ExprNew` instance
#     methods, the one-field host struct and its `use ExprNew;`;
#   * the DG-09 gate: (a) 0, (b) 106 against the frozen 130 baseline, the
#     register lost only the g_expr_adt_ctor row and still diffs to 0;
#   * the compiler's own audit facts: the unit has no file-scope global, get()
#     stays static, the five ExprNew trait methods stay instance methods, and
#     the ExprAdtCtor layout / ExprNew trait declaration are unchanged;
#   * the behaviour: the ADT constructor grammar and typing probes
#     (p84_syntax, p84_docs, p86_adt_generic, lang55_adt_export_link, cap_adt,
#     p3_functor) stay green.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_expradtctor_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209expradtctor.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/expradtctor: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/expradtctor_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/expradtctor_state_check.py --check >"$work/check.out" 2>&1; then
    ok "ExprAdtCtor has no g_expr_adt_ctor file-scope value and get() returns a function-local static ($(tail -n 1 "$work/check.out"))"
else
    bad "ExprAdtCtor shape" "$(sed -n '1,12p' "$work/check.out")"
fi
if grep -Fq 'g_expr.slices.adt_ctor = ExprAdtCtor::get();' selfhost/ct-ast/grammar/Expr.h.ct; then
    ok "the cross-unit ExprAdtCtor::get() call surface is unchanged"
else
    bad "cross-unit caller" "Expr.h.ct no longer assigns g_expr.slices.adt_ctor = ExprAdtCtor::get()"
fi
if grep -q 'static struct ExprAdtCtor g_expr_adt_ctor' selfhost/ct-ast/grammar/ExprAdtCtor.h.ct; then
    bad "retired definition" "the file-scope g_expr_adt_ctor definition is still in the unit"
else
    ok "the file-scope g_expr_adt_ctor definition is gone"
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
        *b_mutable_defs=100*baseline=130*ns_stateful_types=15*\ baseline=26*) ok "dg09 (b) ratchet: $first" ;;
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
if awk -F '\t' '$1=="selfhost/ct-ast/grammar/ExprAdtCtor.h.ct"{print $3}' tools/gates/dg09-b-register.tsv | grep -qx 'g_expr_adt_ctor'; then
    bad "dg09 (b) register shape" "the retired g_expr_adt_ctor row is still registered"
elif [ -n "$(awk -F '\t' '$1=="selfhost/ct-ast/grammar/ExprAdtCtor.h.ct"' tools/gates/dg09-b-register.tsv)" ]; then
    bad "dg09 (b) register shape" "ExprAdtCtor.h.ct still has a file-scope (b) row"
else
    ok "dg09 (b) register shape: ExprAdtCtor.h.ct has no (b) row"
fi
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    first=$(head -1 "$work/dg09r.out")
    case $first in
        *rows=100*scan=100*diff=0*) ok "dg09 (b) register: $first" ;;
        *) bad "dg09 (b) register numbers" "$first" ;;
    esac
else
    bad "dg09 (b) register" "$(head -4 "$work/dg09r.out" | tr '\n' ' ')"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_expradtctor: OK"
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
units = {u["path"]: u for u in d["units"]}
u = units["selfhost/ct-ast/grammar/ExprAdtCtor.h.ct"]
gnames = [g["name"] for g in u["globals"]]
assert gnames == [], "file-scope globals appeared: %s" % gnames
fns = {f["name"]: f for f in u["functions"]}
assert "get" in fns, "get() is gone"
assert fns["get"]["kind"] == "static", "get() is not static: %s" % fns["get"]
for n in ("Box_member_deref", "new_ahead", "parse_new_expr",
          "adt_ctor_ahead", "parse_adt_ctor"):
    assert n in fns, "%s() is gone" % n
    assert fns[n]["kind"] != "static", "%s became static" % n
core = units["selfhost/ct-ast/grammar/ExprCore.type.ct"]
tys = {t["name"]: t for t in core["types"]}
rows = [n for n in tys if n.endswith("ExprAdtCtor")]
assert len(rows) == 1, "ExprAdtCtor rows changed: %s" % sorted(tys)
got = [f["name"] for f in tys[rows[0]]["fields"]]
assert got == ["e"], "ExprAdtCtor layout changed: %s" % got
iface = [n for n in tys if n.endswith("ExprNew")]
assert len(iface) == 1, "the ExprNew trait row is gone: %s" % sorted(tys)
trait = tys[iface[0]]
assert trait["kind"] == "trait", "ExprNew is no longer a trait"
want = {"new_ahead", "parse_new_expr", "adt_ctor_ahead", "parse_adt_ctor",
        "Box_member_deref"}
have = {m["name"] for m in trait.get("methods", [])}
assert want <= have, "ExprNew trait methods changed: %s" % sorted(have)
print("audit facts: ExprAdtCtor.h.ct has no file-scope global, get() stays "
      "static, the five ExprNew trait methods stay instance, and the "
      "ExprAdtCtor layout / ExprNew trait declaration are unchanged")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- ADT constructor behaviour: grammar, typing, generics, export, caps ---
behaviour_probe() { # <probe> <what it covers>
    if sh "test/ast/$1.sh" "$ct" >"$work/$1.out" 2>"$work/$1.err"; then
        ok "$1 ($2)"
    else
        bad "$1" "$(cat "$work/$1.out" "$work/$1.err" | tail -8)"
    fi
}
behaviour_probe p84_syntax "Type.Variant(args) constructor grammar and typing"
behaviour_probe p84_docs "ADT match/kind tutorial fixtures"
behaviour_probe p86_adt_generic "generic ADT constructors and instance identity"
behaviour_probe lang55_adt_export_link "owning ADT constructor export and link"
behaviour_probe cap_adt "ADT registry growth with constructor payloads"
behaviour_probe p3_functor "functor/ADT type forms"

[ "$fail" -eq 0 ] && echo "p209_expradtctor: OK"
exit "$fail"
