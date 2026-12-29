#!/bin/sh
# SH-209 DG-09 stage II: the ParseSupport host leaves the file scope.
#
# `grammar/ParseSupport.h.ct` kept its `ParseSupport` instance in the file-scope
# value definition `static struct ParseSupport g_support;` (D-117 (b), register
# row `selfhost/ct-ast/grammar/ParseSupport.h.ct:234 g_support`).  The slice
# deletes that definition and holds the same process-lifetime instance in a
# function-local `static struct ParseSupport parse_support_session;` inside the
# existing `ParseSupport::get()` accessor.  `--class b` drops 105 -> 104 and
# the register diffs to 0.  `ns_stateful_types` stays 15.
#
# `ParseSupport::get()` already is the accessor (`Parser.h.ct:7101` and
# `ParseUnit.h.ct:268`); its name, signature and visibility are unchanged, and
# get() stays the only static member of `impl ParseSupport` (no new get() or
# method is added).  `ParseSupport` is the large parser support host: 3 fields
# (struct PsWire wire; struct PsDiag diag; struct PsFlags flags) and 82
# instance methods (77 inherent ps_* plus the 5 SupportOps trait methods).  It
# has ONE trait impl (`impl SupportOps for ParseSupport`), so the generated C
# carries the `__grammar_supportops_vptr` trait-vptr static initialiser: the
# function-local static is initialised through the same emitter
# `emit_vptr_stmts` path used by `EmitBoundary.c`'s `entry`, `StmtMatch.c`'s
# `match_host` and the earlier stage II host slices, verified by the two-round
# seed re-sign, `check-seed` and the parser behaviour fixtures.  No new type,
# field, method, `char *` or goto is added; no static method through an
# instance handle (D-116); the trait instance methods and the type layout are
# untouched.  The scope-out file-scope data `g_sem` (PsSem cluster) and
# `g_unit_path` stay in the unit.  `g_pkg` / `g_pat` are not touched.
#
# The probe has four parts:
#   * the static shape (tools/parsesupport_state_check.py): no g_support, the
#     unit still has exactly g_sem/g_unit_path as file-scope data, exactly one
#     `ParseSupport::get()` returning its single function-local static,
#     `impl ParseSupport` with get() as its only static and 77 ps_* instance
#     members, `impl SupportOps for ParseSupport` with the 5 trait instance
#     methods, the SupportOps declarations, the 3-field host layout and the
#     pinned file-scope type set;
#   * the DG-09 gate: (a) 0, (b) 104 against the frozen 130 baseline, the
#     register lost the g_support row and still diffs to 0;
#   * the compiler's own audit facts: g_support is gone from the unit's
#     globals, get() stays static, the 5 SupportOps trait methods stay
#     instance methods, and the ParseSupport layout / SupportOps trait
#     declaration are unchanged;
#   * the behaviour: the parser probes (p38_probe, p84_syntax, p86_tokens,
#     p69_calls, p70_switch, p122_types_default, p86_docs, p84_docs) stay
#     green.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_parsesupport_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209parsesupport.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/parsesupport: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/parsesupport_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/parsesupport_state_check.py --check >"$work/check.out" 2>&1; then
    ok "ParseSupport has no g_support file-scope value and get() returns a function-local static ($(tail -n 1 "$work/check.out"))"
else
    bad "ParseSupport shape" "$(sed -n '1,12p' "$work/check.out")"
fi
if grep -Fq 'g_parse.wire.sup = ParseSupport::get();' selfhost/ct-ast/grammar/Parser.h.ct; then
    ok "the cross-unit Parser.h.ct ParseSupport::get() call surface is unchanged"
else
    bad "cross-unit caller" "Parser.h.ct no longer assigns g_parse.wire.sup = ParseSupport::get()"
fi
if grep -Fq 'g_pe_sup = ParseSupport::get();' selfhost/ct-ast/grammar/ParseUnit.h.ct; then
    ok "the cross-unit ParseUnit.h.ct ParseSupport::get() call surface is unchanged"
else
    bad "cross-unit caller" "ParseUnit.h.ct no longer assigns g_pe_sup = ParseSupport::get()"
fi
if grep -q 'static struct ParseSupport g_support' selfhost/ct-ast/grammar/ParseSupport.h.ct; then
    bad "retired definition" "the file-scope g_support definition is still in the unit"
else
    ok "the file-scope g_support definition is gone"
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
        *b_mutable_defs=104*baseline=130*ns_stateful_types=15*\ baseline=26*) ok "dg09 (b) ratchet: $first" ;;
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
if awk -F '\t' '$1=="selfhost/ct-ast/grammar/ParseSupport.h.ct"{print $3}' tools/gates/dg09-b-register.tsv | grep -qx 'g_support'; then
    bad "dg09 (b) register shape" "the retired g_support row is still registered"
else
    ok "dg09 (b) register shape: ParseSupport.h.ct no longer registers g_support (g_sem row kept)"
fi
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    first=$(head -1 "$work/dg09r.out")
    case $first in
        *rows=104*scan=104*diff=0*) ok "dg09 (b) register: $first" ;;
        *) bad "dg09 (b) register numbers" "$first" ;;
    esac
else
    bad "dg09 (b) register" "$(head -4 "$work/dg09r.out" | tr '\n' ' ')"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_parsesupport: OK"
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
u = units["selfhost/ct-ast/grammar/ParseSupport.h.ct"]
gnames = sorted(g["name"] for g in u["globals"])
assert gnames == ["g_sem", "g_unit_path"], "file-scope globals changed: %s" % gnames
fns = {f["name"]: f for f in u["functions"]}
assert "get" in fns, "get() is gone"
assert fns["get"]["kind"] == "static", "get() is not static: %s" % fns["get"]
locs = [x for x in fns["get"].get("locals", [])
        if x["name"] == "parse_support_session"]
assert len(locs) == 1 and locs[0]["static"], \
    "get() lost its function-local static parse_support_session: %s" % fns["get"].get("locals")
for n in ("note_slice", "opaque_value_type", "ps_str_escape_class",
          "ps_str_escape_class_at", "ps_iface_src_local"):
    assert n in fns, "%s() is gone" % n
    assert fns[n]["kind"] != "static", "%s became static" % n
tys = {t["name"]: t for t in u["types"]}
rows_t = [n for n in tys if n.endswith("ParseSupport")]
assert len(rows_t) == 1, "ParseSupport type row changed: %s" % sorted(tys)
got = [f["name"] for f in tys[rows_t[0]]["fields"]]
assert got == ["wire", "diag", "flags"], "ParseSupport layout changed: %s" % got
rows_s = [n for n in tys if n.endswith("SupportOps")]
assert len(rows_s) == 1, "the SupportOps trait row changed: %s" % sorted(tys)
trait = tys[rows_s[0]]
assert trait["kind"] == "trait", "SupportOps is no longer a trait"
want = {"note_slice", "opaque_value_type", "ps_str_escape_class",
        "ps_str_escape_class_at", "ps_iface_src_local"}
have = {m["name"] for m in trait.get("methods", [])}
assert want <= have, "SupportOps trait methods changed: %s" % sorted(have)
print("audit facts: ParseSupport.h.ct has only g_sem/g_unit_path as file-scope "
      "globals, get() stays static, the 5 SupportOps trait methods stay "
      "instance, and the ParseSupport layout / SupportOps declaration are "
      "unchanged")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- parser behaviour: grammar, tokens, calls, switch, types, docs ---
behaviour_probe() { # <probe> <what it covers>
    if sh "test/ast/$1.sh" "$ct" >"$work/$1.out" 2>"$work/$1.err"; then
        ok "$1 ($2)"
    else
        bad "$1" "$(cat "$work/$1.out" "$work/$1.err" | tail -8)"
    fi
}
behaviour_probe p38_probe "probe/token-cursor primitive behaviour"
behaviour_probe p84_syntax "statement/expression grammar parsing"
behaviour_probe p86_tokens "token stream primitives"
behaviour_probe p69_calls "call/argument parsing and typing"
behaviour_probe p70_switch "switch/case parsing"
behaviour_probe p122_types_default "builtin type spelling defaults"
behaviour_probe p86_docs "parser docs/tutorial fixtures"
behaviour_probe p84_docs "ADT match/kind tutorial fixtures"

[ "$fail" -eq 0 ] && echo "p209_parsesupport: OK"
exit "$fail"
