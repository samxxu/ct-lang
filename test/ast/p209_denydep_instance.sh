#!/bin/sh
# SH-209 DG-09 (a)-slice: `deny_deprecated` is `Diag` state, not a file global.
#
# `diag/Diag.h.ct` kept the LANG-63 run policy in a file-scope mutable global
# (`static int g_deny_deprecated;`, the one (a) value-shape definition left in
# the unit).  `DiagCfg::deny_deprecated(int)` turned it on for
# `ct build --deny-deprecated` / `ct compile --deny-deprecated`; `emit_json`
# and `emit` read it four times to reclassify a deprecation record (kind 9 ->
# 17) as an error.  It is the same family as the `strict` / `leaks_error` /
# `codes` run policies already on `struct Diag`, so the slice parks it there:
# the readers use `self->deny_deprecated` (the session that produced the
# record) and the writer uses `g_diag.deny_deprecated` (the default session).
#
# No new type, no new struct, no `get()` accessor, no new method, no `char *`,
# no `goto`, no `static` inside an `impl`, no other file-scope global.
#
# The probe has three parts:
#   * the static shape (tools/denydep_instance_check.py): no file-scope data
#     in the unit besides `g_diag`, the retired name only in comments,
#     `int deny_deprecated;` on `struct Diag`, both readers gating on
#     `self->deny_deprecated`, and the setter writing `g_diag.deny_deprecated`
#     from a `pub static` method;
#   * the emitted compiler: the seed's `Diag.c` carries no
#     `diag_g_deny_deprecated`, `struct diag_Diag` has the field, and the
#     setter writes `diag_g_diag.deny_deprecated`;
#   * the behaviour LANG-63 pins, through the deny path and the default path:
#     deprecation stays a warning by default and becomes `error: deprecated:`
#     (rc=1) under the flag, for build and for compile, with and without
#     `--diag-codes` / JSON; ordinary warnings are not escalated; `ct check`
#     neither changes nor accepts the flag; and the emitted C of a clean
#     programme is byte-identical to the seed compiler's.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09f).
#
# Usage: sh test/ast/p209_denydep_instance.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209denydep.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
# the leak fixture is a boundary programme (`#include`); the same exports
# `test/ast/lang63_deny_deprecated.sh` uses.
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/denydep_instance: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

# writes_default_session <file>: some line stores into the default session's
# field — the emitted store is `diag_g_diag.deny_deprecated = (on ? 1 : 0);`.
# Python, not grep/awk: BSD grep/sed mis-handle `[^A-Za-z]` ranges and BSD awk
# mis-answers index()/substr() on this text, so a text boundary test there
# would silently pass on the wrong name.
writes_default_session() {
    python3 - "$1" <<'PY_END'
import re
import sys
pat = re.compile(r"(?:(?<![A-Za-z0-9_])diag_g_diag\.deny_deprecated|dgs->deny_deprecated|ct_diag_DiagStats_get\(\)->deny_deprecated) = ")
sys.exit(0 if any(pat.search(l) for l in open(sys.argv[1], encoding="utf-8")) else 1)
PY_END
}

if python3 tools/denydep_instance_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest (field on Diag; global, prefixed reach, missing field, lost reader, lost writer, lost static)"
else
    bad "checker selftest" "$(sed -n '1,6p' "$work/selftest.out")"
fi

printf '%s\n' '    diag_g_diag.deny_deprecated = (on ? 1 : 0);' >"$work/w_pos.c"
printf '%s\n' '    xdiag_g_diag.deny_deprecated = (on ? 1 : 0);' >"$work/w_neg.c"
if writes_default_session "$work/w_pos.c" && ! writes_default_session "$work/w_neg.c"; then
    ok "the default-session write test (own field yes, a longer name ending in it no)"
else
    bad "the default-session write test" "pos=$(writes_default_session "$work/w_pos.c"; echo $?) neg=$(writes_default_session "$work/w_neg.c"; echo $?)"
fi

if python3 tools/denydep_instance_check.py --check >"$work/check.out" 2>&1; then
    ok "deny_deprecated is Diag state ($(tr '\n' ';' <"$work/check.out" | sed 's/;*$//'))"
else
    bad "deny_deprecated is Diag state" "$(sed -n '1,12p' "$work/check.out")"
fi

# --- the emitted compiler: the field is on the session -----------------------
src="$root/bootstrap/ct-ast/Diag.c"
hdr="$root/bootstrap/ct-ast/Diag.h"
if [ ! -f "$src" ] || [ ! -f "$hdr" ]; then
    bad "emitted diag unit" "bootstrap/ct-ast/Diag.{c,h} is missing"
elif grep -qE '\bg_deny_deprecated\b' "$src" "$hdr"; then
    bad "emitted diag unit" \
        "$(grep -nE '\bg_deny_deprecated\b' "$src" "$hdr" | head -3)"
elif ! awk '/^struct diag_Diag \{/,/^\};/' "$src" | grep -q 'int deny_deprecated;'; then
    bad "emitted diag unit" \
        "$(sed -n '/^struct diag_Diag {/,/^};/p' "$src" | tail -6)"
elif ! writes_default_session "$src"; then
    bad "emitted diag unit" "$(grep -n 'deny_deprecated' "$src" | head -5)"
else
    ok "emitted diag unit: deny_deprecated on struct diag_Diag, written through diag_g_diag, no global"
fi

# The DG-09 gate itself must see the slice: (a) must not regress and this
# definition must be gone from its list.
# `--class a` exits 1 while (a) is non-zero (its report mode), so the verdict
# is read from the output: a ratchet VIOLATION is red, a (a) entry for the
# retired name is red, anything else is the report the slice must shrink.
python3 tools/check-dg09-scope.py --class a >"$work/dg09a.out" 2>&1
if grep -q 'VIOLATION' "$work/dg09a.out"; then
    bad "dg09 (a) scan" "$(grep -m2 'VIOLATION' "$work/dg09a.out")"
elif grep -q 'g_deny_deprecated' "$work/dg09a.out"; then
    bad "dg09 (a) scan" "$(grep -m2 'g_deny_deprecated' "$work/dg09a.out")"
else
    ok "dg09 (a) scan: $(head -1 "$work/dg09a.out"), no g_deny_deprecated"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_denydep_instance: OK"
        exit "$fail"
    fi
    ct=$work/ct-ast
fi
case $ct in /*) ;; *) ct=$(pwd)/$ct ;; esac

# The oracle is the frozen seed's compiler: moving a policy onto the session
# must not move a byte of emitted C for a clean programme.
seedct="$work/seed-ct-ast"
have_seed=0
if sh selfhost/seed-ct.sh build "$seedct" >"$work/seedct.out" 2>&1; then
    have_seed=1
else
    bad "building the oracle ct-ast from the frozen seed" \
        "$(sed -n '1,4p' "$work/seedct.out")"
fi

cat >"$work/old.ct" <<'CT'
int total(int xs[], int n) { return n; }
int main(void) { return total(0, 0); }
CT
cat >"$work/new.ct" <<'CT'
int total(int[] xs) { return 0; }
int main(void)
{
    int a[2];
    a[0] = 0;
    a[1] = 0;
    return total(a);
}
CT
cat >"$work/leak.ct" <<'CT'
#include <stdlib.h>
struct S { int n; };
int main(void) { S *p = malloc(sizeof(struct S)); return 0; }
CT

# run <name> <expected-rc> <command...>; leaves output in $work/<name>.log
run() {
    name=$1
    want=$2
    shift 2
    ( cd "$work" && "$@" ) >"$work/$name.log" 2>&1
    rc=$?
    if [ "$rc" -ne "$want" ]; then
        bad "$name rc" "got $rc, want $want: $(sed -n '1,3p' "$work/$name.log")"
        return 1
    fi
    return 0
}
has() { grep -Fq -- "$2" "$work/$1.log"; }

# 1. default: the deprecation is still a warning (the policy stays off).
if run default 0 "$ct" build old.ct -o old.bin; then
    if has default "warning: 'T a[]' is deprecated" && ! has default "error:"; then
        ok "default build keeps the deprecation a warning, rc=0"
    else
        bad "default build" "$(sed -n '1,2p' "$work/default.log")"
    fi
fi

# 2. the policy reaches the session: build with the flag.
if run deny-build 1 "$ct" build --deny-deprecated old.ct -o old-deny.bin; then
    if has deny-build "error: deprecated: 'T a[]' is deprecated"; then
        ok "build --deny-deprecated escalates through the session field"
    else
        bad "deny build prefix" "$(sed -n '1,2p' "$work/deny-build.log")"
    fi
fi

# 3. compile is the second host: the same policy, the same session.
if run deny-compile 1 "$ct" compile --deny-deprecated old.ct -o old-deny.c; then
    if has deny-compile "error: deprecated:"; then
        ok "compile --deny-deprecated escalates through the session field"
    else
        bad "deny compile prefix" "$(sed -n '1,2p' "$work/deny-compile.log")"
    fi
fi

# 4. the JSON reader gates on the same field (`emit_json`).
if run deny-json 1 "$ct" build --diagnostics=json --deny-deprecated old.ct -o old-json.bin; then
    if has deny-json '"severity":"error"' && has deny-json '"code":"W-DEPRECATED"'; then
        ok "the JSON document carries the denied severity"
    else
        bad "deny JSON" "$(sed -n '1,2p' "$work/deny-json.log")"
    fi
fi

# 5. the default JSON document does not: the field is off, not merely unread.
if run json-default 0 "$ct" build --diagnostics=json old.ct -o old-jd.bin; then
    if has json-default '"code":"W-MEM-004"' && ! has json-default '"code":"W-DEPRECATED"'; then
        ok "default JSON keeps the warning code"
    else
        bad "default JSON" "$(sed -n '1,2p' "$work/json-default.log")"
    fi
fi

# 6. an ordinary warning is not escalated by the policy.
if run ordinary 0 "$ct" build --deny-deprecated leak.ct -o leak.bin; then
    if has ordinary "warning: potential leak" && ! has ordinary "error: potential leak"; then
        ok "--deny-deprecated leaves ordinary warnings alone"
    else
        bad "ordinary warning" "$(sed -n '1,2p' "$work/ordinary.log")"
    fi
fi

# 7. `ct check` keeps its own severity and rejects the flag.
if run check-default 1 "$ct" check old.ct; then
    if has check-default "error: 'T a[]' is deprecated"; then
        ok "ct check keeps its existing severity"
    else
        bad "ct check severity" "$(sed -n '1,2p' "$work/check-default.log")"
    fi
fi
if run check-flag 1 "$ct" check --deny-deprecated old.ct; then
    if has check-flag "--deny-deprecated is only valid with 'ct build' or 'ct compile'"; then
        ok "ct check still rejects --deny-deprecated"
    else
        bad "ct check flag" "$(sed -n '1,2p' "$work/check-flag.log")"
    fi
fi

# 8. the policy with nothing to deny is a clean success.
if run deny-clean 0 "$ct" build --deny-deprecated new.ct -o new-deny.bin; then
    ok "--deny-deprecated with no deprecation is rc=0"
fi

# 9. a clean programme's C does not move (the session grew one zeroed field).
if [ "$have_seed" -eq 1 ]; then
    n=0
    diffc=0
    for f in "$work/new.ct" "$work/leak.ct"; do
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

[ "$fail" -eq 0 ] && echo "p209_denydep_instance: OK"
exit "$fail"
