#!/bin/sh
# SH-209 DG-09 stage II: the Lexer host leaves the file scope.
#
# `lex/Lexer.type.ct` kept its `Lexer` instance in the file-scope value
# definition `static struct Lexer g_lexer;` (D-117 (b), register row
# `selfhost/ct-ast/lex/Lexer.type.ct:249 g_lexer`).  The slice deletes that
# definition (with the vptr-order comment above it) and holds the same
# process-lifetime instance in a function-local `static struct Lexer
# lexer_session;` inside the existing `Lexer::get()` accessor, which returns
# its address.  `--class b` drops 107 -> 106 and the register diffs to 0.
#
# `Lexer::get()` keeps its name, `pub static` visibility and `struct Lexer *`
# signature; its cross-unit call surface (`main.ct:96` and
# `ParseUnit.h.ct:265`, both `lex::Lexer::get()`) is unchanged, and it stays
# the only static member of `impl Lexer`.  `impl Lexer` keeps the 10 inherent
# instance members (`view_ok`, `suffix`, `tok_view`, `sync`, `scan_digit`,
# `next_impl`, `next`, `init`, `peek`, `patch`), `impl LexOps for Lexer` keeps
# its 5 trait instance methods, and `LexerNs::num_accumulate` its static
# helper.  No new get(), type, field, method, `char *` or goto is added, and
# no static method is called through an instance handle (D-116).
#
# `Lexer` has an `impl LexOps for Lexer` trait impl, so the generated C
# carries the trait-vptr initialiser: the function-local static is initialised
# through the emitter's existing `emit_vptr_stmts` path, validated by the
# two-round seed re-sign, `check-seed` and the lexer behaviour fixtures.
# `g_pkg` / `g_pat` are untouched.
#
# The probe has four parts:
#   * the static shape (tools/lexer_state_check.py): no g_lexer and no
#     file-scope data left in the unit; Lexer::get() holds its function-local
#     `static struct Lexer lexer_session` and returns its address; the 6 type
#     layouts, impl Lexer (get only as a static, 10 instance members), impl
#     LexOps for Lexer (5 instance methods, no static), impl LexerNs
#     (num_accumulate only) and the 5 trait LexOps prototypes pinned;
#   * the DG-09 gate: (a) 0, (b) 106 against the frozen 130 baseline, the
#     register lost the g_lexer row and still diffs to 0;
#   * the compiler's own audit facts: g_lexer is gone from the unit's
#     globals, get() stays static, the 10 inherent and 5 trait methods stay
#     instance, the LexerNs helper stays static, and the layouts are
#     unchanged;
#   * the behaviour: the token-view / C-boundary / docs-and-tutorial and
#     float-dot lexer probes stay green.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_lexer_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209lexer.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/lexer: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/lexer_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/lexer_state_check.py --check >"$work/check.out" 2>&1; then
    ok "Lexer is held in get()'s function-local static ($(tail -n 1 "$work/check.out"))"
else
    bad "Lexer shape" "$(sed -n '1,12p' "$work/check.out")"
fi
if grep -q 'g_lexer' selfhost/ct-ast/lex/Lexer.type.ct; then
    bad "retired definition" "the retired g_lexer name is still in the unit"
else
    ok "the file-scope g_lexer definition and its name are gone"
fi
if grep -q 'static struct Lexer lexer_session;' selfhost/ct-ast/lex/Lexer.type.ct; then
    ok "Lexer::get() holds its function-local static lexer_session"
else
    bad "g_lexer holder" "Lexer::get() lost its function-local static"
fi
if grep -Fq 'lex::Lexer::get()' selfhost/ct-ast/main.ct \
    && grep -Fq 'lex::Lexer::get()' selfhost/ct-ast/grammar/ParseUnit.h.ct; then
    ok "the cross-unit Lexer::get() call surface is unchanged"
else
    bad "cross-unit caller" "main.ct / ParseUnit.h.ct no longer call lex::Lexer::get()"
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
        *b_mutable_defs=105*baseline=130*ns_stateful_types=15*\ baseline=26*) ok "dg09 (b) ratchet: $first" ;;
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
if awk -F '\t' '$1=="selfhost/ct-ast/lex/Lexer.type.ct"{print $3}' tools/gates/dg09-b-register.tsv | grep -qx 'g_lexer'; then
    bad "dg09 (b) register shape" "the retired g_lexer row is still registered"
elif [ -n "$(awk -F '\t' '$1=="selfhost/ct-ast/lex/Lexer.type.ct"' tools/gates/dg09-b-register.tsv)" ]; then
    bad "dg09 (b) register shape" "Lexer.type.ct still has a file-scope (b) row"
else
    ok "dg09 (b) register shape: Lexer.type.ct registers no (b) row"
fi
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    first=$(head -1 "$work/dg09r.out")
    case $first in
        *rows=105*scan=105*diff=0*) ok "dg09 (b) register: $first" ;;
        *) bad "dg09 (b) register numbers" "$first" ;;
    esac
else
    bad "dg09 (b) register" "$(head -4 "$work/dg09r.out" | tr '\n' ' ')"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_lexer: OK"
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
        if u["path"] == "selfhost/ct-ast/lex/Lexer.type.ct"]
assert len(unit) == 1, "Lexer.type.ct not in the facts"
u = unit[0]
gnames = [g["name"] for g in u["globals"]]
assert "g_lexer" not in gnames, "g_lexer is still a global: %s" % gnames
fns = {f["name"]: f for f in u["functions"]}
assert "get" in fns, "get() is gone"
assert fns["get"]["kind"] == "static", "get() is not static: %s" % fns["get"]
for n in ("view_ok", "suffix", "tok_view", "sync", "scan_digit",
          "next_impl", "next", "init", "peek", "patch",
          "tok_is", "tok_prefix", "tok_copy", "tok_cstr", "tok_first"):
    assert n in fns, "%s is gone" % n
    assert fns[n]["kind"] != "static", "%s became static" % n
assert "num_accumulate" in fns, "LexerNs::num_accumulate is gone"
assert fns["num_accumulate"]["kind"] == "static", \
    "num_accumulate is no longer static"
tys = {t["name"]: t for t in u["types"]}
for name, want in (
        ("Lexer", ["cursor", "token", "view", "cbuf"]),
        ("TokView", ["ptr", "len"]),
        ("LexView", ["src", "srclen", "pos", "bol", "line", "tokstart",
                     "lstart", "tok", "toknum", "tokline", "tokfloat",
                     "toktrunc", "tokovf", "text_ptr", "text_len",
                     "suffix_ptr", "suffix_len"]),
        ("LexCursor", ["src", "pos", "bol", "srclen", "line", "tokstart",
                       "lstart"]),
        ("LexToken", ["tok", "tokstr", "toknum", "toksuffix", "toktrunc",
                      "tokovf", "tokline", "tokfloat"])):
    rows = [n for n in tys if n.endswith(name)]
    assert len(rows) == 1, "unit %s rows changed: %s" % (name, sorted(tys))
    got = [f["name"] for f in tys[rows[0]]["fields"]]
    assert got == want, "%s layout changed: %s" % (name, got)
iface = [n for n in tys if n.endswith("LexOps")]
assert len(iface) == 1, "the LexOps trait row is gone: %s" % sorted(tys)
print("audit facts: Lexer.type.ct has no g_lexer global, get() stays static, "
      "the 10 inherent and 5 LexOps methods stay instance, the LexerNs helper "
      "stays static, and the Lexer/TokView/LexView/LexCursor/LexToken layouts "
      "are unchanged")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- lexer behaviour: token view, C boundary, docs/tutorial, float dot -------
behaviour_probe() { # <probe> <what it covers>
    if bash "test/ast/$1.sh" "$ct" >"$work/$1.out" 2>"$work/$1.err"; then
        ok "$1 ($2)"
    else
        bad "$1" "$(cat "$work/$1.out" "$work/$1.err" | tail -8)"
    fi
}
behaviour_probe p86_tokens "token text is a zero-copy source view (positive/negative limits)"
behaviour_probe p86_capi "NUL-related C API is gone from the token path"
behaviour_probe p86_docs "lexical-boundary docs + tutorial example + line pin"
behaviour_probe lang8_float_dot "float-dot literals vs spaced method calls"

[ "$fail" -eq 0 ] && echo "p209_lexer: OK"
exit "$fail"
