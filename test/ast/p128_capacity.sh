#!/bin/sh
# SH-128 FR-13: the direct-cycle graph must cover every struct row.
#
#   - the old `g_cycle_adj[CYCLE_ROWS][CYCLE_DEGREE]` capped the analysis at
#     the first 256 struct rows without a word; v1.2.6 made the truncation
#     loud but `ct check` then rejected legal programs with more than 256
#     structs (the perf-sec08 regression). The graph now grows on demand, so
#     every row is analysed: a cycle beyond row 256 is found, and `ct check`
#     on a legal program with thousands of structs exits 0.
#   - the per-row 64-edge window is still a fixed budget; an excess edge is
#     reported as W-MEM-007 (warning by default, `error:` under `ct check` /
#     `leaks = error`) so the incomplete result is never silent.
#   - a normal graph keeps the old output byte for byte: the same cycle, the
#     same wording, no capacity diagnostic.
#   - `own_*[4096]` already failed, but the message was not actionable; the
#     new wording names the cap and the way out.
#
# Usage: sh test/ast/p128_capacity.sh <ct-ast>
set -u
export CT_C_BOUNDARY=allow
ctast=${1:?usage: p128_capacity.sh <ct-ast>}
case "$ctast" in
    /*) ;;
    *) ctast=$(cd -- "$(dirname -- "$ctast")" && pwd)/$(basename -- "$ctast") ;;
esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p128cap.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
CT_CORE_DIR="$root/lib/core"
export CT_CORE_DIR
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p128/capacity: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }
cd "$root" || exit 1

# A normal graph: the two-edge cycle is reported exactly as before.
cat >"$work/normal.ct" <<'CT'
struct A { Box<B> b; }
struct B { Box<A> a; }
int main(void) { return 0; }
CT

# 300 struct rows: S280 <-> S281 closes a two-edge cycle beyond the old
# 256-row window. The dynamic graph must find it.
awk 'BEGIN {
    for (i = 0; i < 300; i++) {
        if (i == 280) printf "struct S%d { Box<S%d> b; }\n", i, i + 1;
        else if (i == 281) printf "struct S%d { Box<S%d> b; }\n", i, i - 1;
        else printf "struct S%d { int n; }\n", i;
    }
    print "int main(void) { return 0; }";
}' >"$work/window.ct"

# 300 struct rows and no Box edge: a legal program. `ct check` must exit 0;
# v1.2.6 rejected it at the 256-row window even though there was no cycle.
awk 'BEGIN {
    for (i = 0; i < 300; i++) printf "struct W%d { int n; }\n", i;
    print "int main(void) { return 0; }";
}' >"$work/wide.ct"

# 65 distinct `Box<X>` edges on one struct; the only cycle closes through the
# 65th edge (B64 -> A), the one the 64-slot degree window drops.
awk 'BEGIN {
    print "struct B0 { int n; }";
    for (i = 1; i < 64; i++) printf "struct B%d { int n; }\n", i;
    printf "struct A {";
    for (i = 0; i < 64; i++) printf " Box<B%d> f%d;", i, i;
    print " Box<B64> f64; }";
    print "struct B64 { Box<A> a; }";
    print "int main(void) { return 0; }";
}' >"$work/degree.ct"

# 4097 `own`/`borrow` declarations in one unit cross the 4096-entry ledger.
{
    echo '#include <stdlib.h>'
    echo 'struct R { int x; } use Drop;'
    echo 'impl Drop for R { void drop() { } }'
    echo 'int main(void) {'
    i=0
    while [ "$i" -lt 4097 ]; do
        echo "    own struct R *p$i = malloc(sizeof(struct R));"
        i=$((i + 1))
    done
    echo '    return 0;'
    echo '}'
} >"$work/owncap.ct"

compile() {   # compile <name>; result in $work/<name>.log, exit in $rc
    "$ctast" "$work/$1.ct" -o "$work/$1.c" >"$work/$1.log" 2>&1
    rc=$?
}

# 1) a normal graph is untouched: same cycle, same wording, no capacity note.
compile normal
if [ "$rc" -eq 0 ] \
        && grep -Fq "potential reference cycle: A -> B -> A" "$work/normal.log" \
        && ! grep -Fq "direct-cycle analysis" "$work/normal.log"; then
    ok "normal two-edge cycle: reported as before, no capacity diagnostic"
else
    bad "normal graph regression" "exit $rc: $(head -2 "$work/normal.log")"
fi

# 2) a cycle beyond the old 256-row window is found, not just reported as
#    unanalysed; the wording of the cycle itself is unchanged.
compile window
if [ "$rc" -eq 0 ] \
        && grep -Fq "potential reference cycle: S280 -> S281 -> S280" "$work/window.log" \
        && ! grep -Fq "direct-cycle analysis" "$work/window.log"; then
    ok "row window: a cycle beyond row 256 is analysed and reported"
else
    bad "row window" "exit $rc: $(head -3 "$work/window.log")"
fi

# 2b) more than 256 struct rows is a legal input: `ct check` must not turn the
#     old window into a program error (the v1.2.6 perf-sec08 regression).
"$ctast" check --allow-c-boundary "$work/wide.ct" \
    >"$work/wide.check.out" 2>"$work/wide.check.err"
rc=$?
if [ "$rc" -eq 0 ] && ! grep -Fq "direct-cycle analysis" "$work/wide.check.err"; then
    ok "ct check: 300 struct rows with no cycle are legal (no window error)"
else
    bad "ct check wide" "exit $rc: $(head -3 "$work/wide.check.err")"
fi

# 3) the degree diagnostic is a registered warning code, so `--diag-codes`
#    names it. The row window no longer fires, so this uses the edge window.
"$ctast" --diag-codes "$work/degree.ct" -o "$work/degree2.c" >"$work/degree2.log" 2>&1
rc=$?
if [ "$rc" -eq 0 ] \
        && grep -Fq "warning: the direct-cycle analysis keeps at most 64 Box<X> edges per struct" "$work/degree2.log" \
        && grep -Fq "[W-MEM-007]" "$work/degree2.log"; then
    ok "degree window: warning carries the registered code W-MEM-007"
else
    bad "degree window code" "exit $rc: $(head -3 "$work/degree2.log")"
fi
# FR-09: compile-mode text keeps the legacy `file:line:` spelling; `ct check`
# upgrades the finding and carries a column.
"$ctast" check --allow-c-boundary --diag-codes "$work/degree.ct" \
    >"$work/degree.check.out" 2>"$work/degree.check.err"
if [ $? -eq 0 ] \
        || ! grep -Fq "[W-MEM-007]" "$work/degree.check.err" \
        || ! grep -Eq ':[0-9]+:[0-9]+: error: ' "$work/degree.check.err"; then
    bad "degree window position" "$(head -3 "$work/degree.check.err")"
else
    ok "degree window: ct check carries W-MEM-007 with a position"
fi

# 4) `ct check` is strict: the same excess-edge truncation is an error finding
#    with a JSON type, so a check-only pipeline cannot call it clean.
"$ctast" check --allow-c-boundary --diagnostics=json "$work/degree.ct" \
    >"$work/degree.json" 2>"$work/degree.check.err"
rc=$?
if [ "$rc" -eq 1 ] \
        && grep -Fq '"type":"cycle_analysis_limit"' "$work/degree.json" \
        && grep -Fq '"severity":"error"' "$work/degree.json"; then
    ok "ct check: truncation is an error finding (cycle_analysis_limit)"
else
    bad "ct check JSON" "exit $rc: $(head -2 "$work/degree.json" "$work/degree.check.err")"
fi
"$ctast" check --allow-c-boundary "$work/degree.ct" \
    >"$work/degree.check.out" 2>"$work/degree.check.err"
rc=$?
if [ "$rc" -eq 1 ] \
        && grep -Eq 'degree\.ct:[0-9]+:[0-9]+: error: the direct-cycle analysis keeps at most' "$work/degree.check.err"; then
    ok "ct check: text finding is file:line:col: error:"
else
    bad "ct check text" "exit $rc: $(head -2 "$work/degree.check.err")"
fi

# 5) the 64-edge degree window: the dropped-edge truncation is reported and
#    names the struct whose edges overflowed.
compile degree
if [ "$rc" -eq 0 ] \
        && grep -Fq "keeps at most 64 Box<X> edges per struct; 'A' has more, so a cycle through an excess edge is not reported" "$work/degree.log" \
        && ! grep -Fq "potential reference cycle" "$work/degree.log"; then
    ok "degree window: truncation reported and names struct A"
else
    bad "degree window" "exit $rc: $(head -3 "$work/degree.log")"
fi

# 6) `leaks = error` promises an authoritative leak/cycle analysis; a truncated
#    analysis fails the build before a product is written. The edge window is
#    the remaining truncation, so this uses the degree fixture.
mkdir -p "$work/errdir" "$work/errout"
cp "$work/degree.ct" "$work/errdir/prog.ct"
printf 'name = demo\nleaks = error\n' >"$work/errdir/ct.pkg"
"$ctast" build -I "$work/errdir" --emit-c -o "$work/errout" "$work/errdir/prog.ct" \
    >"$work/err.log" 2>&1
rc=$?
if [ "$rc" -eq 1 ] \
        && grep -Fq "error: the direct-cycle analysis keeps at most 64 Box<X> edges per struct" "$work/err.log" \
        && [ ! -e "$work/errout/prog.c" ]; then
    ok "leaks = error: the truncated analysis fails the build, no product written"
else
    bad "leaks = error" "exit $rc: $(head -3 "$work/err.log")"
fi

# 7) the `own` ledger overflow keeps failing, but the message names the cap and
#    the way out instead of a bare "too many owned variables".
compile owncap
if [ "$rc" -eq 1 ] \
        && grep -Fq "the ledger holds at most 4096 entries in one unit; split the unit into smaller files" "$work/owncap.log"; then
    ok "own ledger overflow: actionable error names the 4096 cap and the fix"
else
    bad "own ledger wording" "exit $rc: $(head -3 "$work/owncap.log")"
fi

[ "$fail" -eq 0 ] && echo "p128_capacity: OK"
exit "$fail"
