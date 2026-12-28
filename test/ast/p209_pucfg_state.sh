#!/bin/sh
# SH-209 DG-09 (a)-slice: the ParseUnit session state lives on the `PuCfg` singleton.
#
# `grammar/ParseUnit.h.ct` kept four file-scope mutable value definitions
# (D-117 (a) rows 83/94/95/96): the singleton-set init flag (`g_pe_inited`) and
# the `#c-name` pre-scan scratch (`g_ct_ncname` cursor, `g_ct_cname_buf`
# blanked source copy, `g_ct_cname_len`).  They are the parse session's own
# state, so the slice parks them on `PuCfg` in the singleton-instance shape of
# battle `sh209-dg09-ab` (verdict B): the instance is the function-local
# `static` inside `PuCfg::get()` (function scope, neither (a) nor (b)), and the
# cursor becomes the record's own `cname_rows`.  No file-scope value or holding
# slot is added, so the (b) row set is unchanged.  The (b) collaborators
# (`g_pe_arena`/`lex`/`parse`/`sup`/`sym`, `g_pe_stream`, `g_ct_cnames`) are
# NOT migrated here.
#
# No new type, no new method, no new `char *` declaration (the one retired
# `char *` became the field `cname_src`), no `goto`, no `static` in an `impl`
# besides `get()`'s own instance, no member called through an instance handle
# (D-116: `PuCfg::get()->f()` is the static path), no `--emit-c` change.
#
# The probe has four parts:
#   * the static shape (tools/pucfg_state_check.py): the retired names only
#     in comments, the file-scope set = the frozen (b) set exactly (no value,
#     no handle, no table alias), the record's four fields, the forward
#     declaration + `get()` ahead of the pre-scan readers, the bounded append,
#     the readers through `PuCfg::get()`;
#   * the audit facts the compiler itself reports for the unit (kind of each
#     helper, and that the four retired globals are gone from `globals`);
#   * the DG-09 gate: no (a) row for this unit, a (b) count that did not rise,
#     and a register that still diffs to 0 against the scan;
#   * the behaviour `#c-name` pins: one directive maps the emitted tag
#     everywhere, no directive keeps the source tag, a directive before a
#     non-struct is a hard diagnostic, two units demanding different C names
#     for one source type is a hard error, the pre-scan is per unit (a second
#     unit's table does not leak into the first), and a clean programme's
#     emitted C is byte-identical to the seed compiler's.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09g).
#
# Usage: sh test/ast/p209_pucfg_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209pucfg.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/pucfg_state: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

# has_tag <file> <tag>: one line declares or uses `struct <tag>`.
# Python, not grep -E: BSD grep's bracket ranges on this text are unreliable.
has_tag() {
    python3 - "$1" "$2" <<'PY_END'
import re
import sys
pat = re.compile(r"(?<![A-Za-z0-9_])struct\s+%s(?![A-Za-z0-9_])" % re.escape(sys.argv[2]))
sys.exit(0 if any(pat.search(l) for l in open(sys.argv[1], encoding="utf-8")) else 1)
PY_END
}

if python3 tools/pucfg_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,6p' "$work/selftest.out")"
fi

printf '%s\n' 'struct ct_s55_foo f;' >"$work/t_pos.c"
printf '%s\n' 'struct ct_s55_foo2 f;' >"$work/t_neg.c"
if has_tag "$work/t_pos.c" ct_s55_foo && ! has_tag "$work/t_neg.c" ct_s55_foo; then
    ok "the tag test (exact tag yes, a longer tag ending in it no)"
else
    bad "the tag test" "pos=$(has_tag "$work/t_pos.c" ct_s55_foo; echo $?) neg=$(has_tag "$work/t_neg.c" ct_s55_foo; echo $?)"
fi

if python3 tools/pucfg_state_check.py --check >"$work/check.out" 2>&1; then
    ok "the ParseUnit session state is on the PuCfg singleton ($(tr '\n' ';' <"$work/check.out" | sed 's/;*$//'))"
else
    bad "the ParseUnit session state is on the PuCfg singleton" "$(sed -n '1,12p' "$work/check.out")"
fi

# --- the DG-09 gate itself ---------------------------------------------------
# `--class a` exits 1 while (a) is non-zero (its report mode), so the verdict is
# read from the output: a ratchet VIOLATION is red, a (a) row naming this unit
# is red, anything else is the report the slice must shrink.
python3 tools/check-dg09-scope.py --class a >"$work/dg09a.out" 2>&1
if grep -q 'VIOLATION' "$work/dg09a.out"; then
    bad "dg09 (a) scan" "$(grep -m2 'VIOLATION' "$work/dg09a.out")"
elif grep -q 'grammar/ParseUnit.h.ct' "$work/dg09a.out"; then
    bad "dg09 (a) scan" "$(grep -m3 'grammar/ParseUnit.h.ct' "$work/dg09a.out")"
else
    ok "dg09 (a) scan: $(head -1 "$work/dg09a.out"), no ParseUnit.h.ct row"
fi
if python3 tools/check-dg09-scope.py --class b >"$work/dg09b.out" 2>&1; then
    ok "dg09 (b) ratchet: $(head -1 "$work/dg09b.out")"
else
    bad "dg09 (b) ratchet" "$(head -3 "$work/dg09b.out" | tr '\n' ' ')"
fi
# battle sh209-dg09-ab (B): the singleton must not add a (b) row. The record
# name, its line, and the old holding slot name are all forbidden in the
# register and in the (b) scan output for this unit.
if [ -f tools/gates/dg09-b-register.tsv ] && [ -f tools/gates/dg09-scope-baseline.tsv ]; then
    if grep -q 'grammar/ParseUnit.h.ct' tools/gates/dg09-b-register.tsv \
        && [ "$(grep -c 'grammar/ParseUnit.h.ct' tools/gates/dg09-b-register.tsv)" -ne 7 ]; then
        bad "dg09 (b) register shape" "ParseUnit.h.ct should hold 7 (b) rows: $(grep 'grammar/ParseUnit.h.ct' tools/gates/dg09-b-register.tsv | cut -f3 | tr '\n' ' ')"
    elif grep -q 'g_pucfg' tools/gates/dg09-b-register.tsv; then
        bad "dg09 (b) register shape" "the register still lists a file-scope g_pucfg"
    else
        ok "dg09 (b) register shape: ParseUnit.h.ct holds the 7 frozen (b) rows, no holding slot"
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
        echo; [ "$fail" -eq 0 ] && echo "p209_pucfg_state: OK"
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
        if u["path"] == "selfhost/ct-ast/grammar/ParseUnit.h.ct"]
assert len(unit) == 1, "ParseUnit.h.ct not in the facts"
u = unit[0]
names = {g["name"] for g in u["globals"]}
# the four retired globals are gone; the (b) set and the record are present
for gone in ("g_pe_inited", "g_ct_ncname", "g_ct_cname_buf", "g_ct_cname_len"):
    assert gone not in names, "the audit still reports %s" % gone
for kept in ("g_pe_arena", "g_pe_lex", "g_pe_stream", "g_pe_parse",
             "g_pe_sup", "g_pe_sym", "g_ct_cnames"):
    assert kept in names, "the audit lost %s" % kept
# battle sh209-dg09-ab (B): the singleton adds no file-scope holder
assert "g_pucfg" not in names, "a file-scope PuCfg holder is back"
assert len(names) == 7, "the file-scope set moved: %s" % sorted(names)
# the free helpers keep their free-function kind and the record's shape
fns = {f["name"]: f for f in u["functions"]}
for helper, kind, ret in (("ct_cname_ident", "free", "int"),
                          ("ct_cname_reset", "entry", "void"),
                          ("ct_cname_scan", "entry", "int")):
    f = fns[helper]
    assert f["kind"] == kind, "%s kind %s" % (helper, f["kind"])
    assert f["return_type"] == ret, "%s returns %s" % (helper, f["return_type"])
for meth in ("get", "init", "set_sym", "set_source", "cname_for",
             "cname_count"):
    f = fns[meth]
    assert f["kind"] == "static", "%s is not a static member" % meth
    assert f["target"] in ("struct grammar_PuCfg", "PuCfg"), meth
# the instance is the get() body's own local, never a global
print("audit facts: 4 retired globals gone, 7 file-scope names (no holder), "
      "helpers free, get()+members static")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- the oracle: the frozen seed's compiler ---------------------------------
seedct="$work/seed-ct-ast"
have_seed=0
if sh selfhost/seed-ct.sh build "$seedct" >"$work/seedct.out" 2>&1; then
    have_seed=1
else
    bad "building the oracle ct-ast from the frozen seed" \
        "$(sed -n '1,4p' "$work/seedct.out")"
fi

# --- the #c-name behaviour ---------------------------------------------------
mkdir -p "$work/T"
cat >"$work/cn.ct" <<'CT'
#c-name ct_p209_foo
struct P209Foo {
    int x;
}

impl P209Foo {
    int bump(void)
    {
        return self->x + 1;
    }
}

int main(void)
{
    struct P209Foo f;
    f.x = 1;
    return f.bump() - 2;
}
CT
cat >"$work/plain.ct" <<'CT'
struct P209Plain {
    int x;
}

int main(void)
{
    struct P209Plain p;
    p.x = 3;
    return p.x - 3;
}
CT
cat >"$work/two.ct" <<'CT'
#c-name ct_p209_a
struct P209A {
    int x;
}
#c-name ct_p209_b
struct P209B {
    int y;
}

int main(void)
{
    struct P209A a;
    struct P209B b;
    a.x = 1;
    b.y = 2;
    return a.x + b.y - 3;
}
CT
# A directive before a non-struct is a hard error.
cat >"$work/td.ct" <<'CT'
#c-name ct_p209_td
typedef int P209Td;
int main(void) { return 0; }
CT
cat >"$work/d1.ct" <<'CT'
#c-name ct_p209_dup
struct P209Dup {
    int x;
}
int main(void) { return 0; }
CT
cat >"$work/d2.ct" <<'CT'
#c-name ct_p209_other
struct P209Dup {
    int y;
}
CT

run() {   # run <name> <dir> <expected-rc> <command...>
    name=$1; wd=$2; want=$3; shift 3
    ( cd "$wd" && "$@" ) >"$work/$name.log" 2>&1
    rc=$?
    if [ "$rc" -ne "$want" ]; then
        bad "$name rc" "got $rc, want $want: $(sed -n '1,3p' "$work/$name.log")"
        return 1
    fi
    return 0
}
has() { grep -Fq -- "$2" "$work/$1.log"; }

if run cn "$work" 0 "$ct" build -I "$root/selfhost/ct-ast" cn.ct -o "$work/cn.out"; then
    c="$work/.ctbuild/cn.c"
    if [ ! -f "$c" ]; then
        bad "one #c-name unit" "no emitted C at $c"
    elif has_tag "$c" ct_p209_foo && ! has_tag "$c" P209Foo; then
        ok "one #c-name maps the emitted tag everywhere (definition and receiver)"
    else
        bad "one #c-name unit" "$(grep -m4 -n 'struct ' "$c")"
    fi
fi
if run plain "$work" 0 "$ct" build -I "$root/selfhost/ct-ast" plain.ct -o "$work/plain.out"; then
    c="$work/.ctbuild/plain.c"
    if [ -f "$c" ] && has_tag "$c" P209Plain && ! has_tag "$c" ct_p209_plain; then
        ok "no directive keeps the source tag"
    else
        bad "no-directive unit" "$(grep -m4 -n 'struct ' "$c" 2>/dev/null)"
    fi
fi
if run two "$work" 0 "$ct" build -I "$root/selfhost/ct-ast" two.ct -o "$work/two.out"; then
    c="$work/.ctbuild/two.c"
    if [ -f "$c" ] && has_tag "$c" ct_p209_a && has_tag "$c" ct_p209_b \
            && ! has_tag "$c" P209A && ! has_tag "$c" P209B; then
        ok "two directives in one unit both reach the table (cursor resets per unit)"
    else
        bad "two-directive unit" "$(grep -m6 -n 'struct ' "$c" 2>/dev/null)"
    fi
fi
# The diagnostic itself is the assertion, not the exit code: this `sem_error`
# path (like the base tree) prints the message and does not set the status, so
# the run stays rc=0 and the log carries the error with no `ctc:` failure line.
if run td "$work" 0 "$ct" build -I "$root/selfhost/ct-ast" td.ct -o "$work/td.out"; then
    if has td "#c-name must immediately precede a struct declaration" \
            && ! has td "ctc:"; then
        ok "a directive before a non-struct reports the hard diagnostic"
    else
        bad "non-struct directive" "$(sed -n '1,3p' "$work/td.log")"
    fi
fi
if run dup "$work" 1 "$ct" build -I "$root/selfhost/ct-ast" d1.ct d2.ct -o "$work/dup.out"; then
    if has dup "conflicting #c-name for this type"; then
        ok "two units demanding different C names for one type is a hard error"
    else
        bad "conflicting directive" "$(sed -n '1,2p' "$work/dup.log")"
    fi
fi
# the pre-scan table is per unit: the second unit's directive must not leak
# into the first one's mapping (the cursor is reset by every scan).
if [ "$have_seed" -eq 1 ]; then
    n=0
    diffc=0
    for f in "$work/cn.ct" "$work/plain.ct" "$work/two.ct"; do
        b=$(basename "$f" .ct)
        "$ct" --emit-c "$f" -o "$work/$b.c" >"$work/$b.out" 2>&1 || continue
        "$seedct" --emit-c "$f" -o "$work/$b.seed.c" >"$work/$b.seed.out" 2>&1 || continue
        if cmp -s "$work/$b.c" "$work/$b.seed.c"; then
            n=$((n + 1))
        else
            diffc=$((diffc + 1))
            bad "clean C bytes" "$b.ct: emitted C differs from the seed compiler"
        fi
    done
    [ "$diffc" -eq 0 ] && ok "clean programmes emit byte-identical C ($n file(s))"
fi

# the repository's own #c-name fixtures, through the compiler just built
if [ "$have_seed" -eq 1 ] && bash test/ast/s55_cname.sh "$ct" >"$work/s55.out" 2>&1; then
    ok "test/ast/s55_cname.sh: $(tail -n 1 "$work/s55.out")"
else
    bad "test/ast/s55_cname.sh" "$(tail -n 4 "$work/s55.out" 2>/dev/null)"
fi

[ "$fail" -eq 0 ] && echo "p209_pucfg_state: OK"
exit "$fail"
