#!/bin/sh
# SH-226: the standard-stream handles ct_str_stdout() / ct_str_stderr() are
# callable from a strict unit without an include (language-spec §4.82), while
# an undeclared C function is still refused by the strict C boundary.
# Usage: sh test/ast/sh226_stdout_handles.sh <ct-ast>
set -u
ct=${1:?usage: sh226_stdout_handles.sh <ct-ast>}
case "$ct" in /*) ;; *) ct=$(cd "$(dirname "$ct")" && pwd)/$(basename "$ct") ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/sh226stdout.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
export CT_CORE_DIR="$root/lib/core"
# The harness wrapper allows temp fixtures by default (CT_HARNESS_TEMP_ALLOW);
# pin strict here so the probe always exercises the strict C boundary, in the
# gate and outside it alike.
export CT_C_BOUNDARY=strict
pass=0; fail=0
ok()  { pass=$((pass+1)); echo "ok   $1"; }
bad() { fail=$((fail+1)); echo "FAIL sh226: $1" >&2; }

cat >"$work/probe.ct" <<'CT'
int main(void) {
    int n = 1;
    String s = ("x {n}").format();
    s.println_to(ct_str_stdout());
    s.print_to(ct_str_stderr());
    s.release();
    return 0;
}
CT
if ( cd "$work" && "$ct" build probe.ct -o probe.bin ) >"$work/build.log" 2>&1; then
    out=$("$work/probe.bin" 2>"$work/probe.err")
    err=$(cat "$work/probe.err")
    if [ "$out" = "x 1" ] && [ "$err" = "x 1" ]; then
        ok "ct_str_stdout()/ct_str_stderr() compile and run under the strict boundary"
    else
        bad "the handles ran but printed '$out' on stdout / '$err' on stderr"
    fi
else
    bad "the strict boundary refused the standard-stream handles: $(head -3 "$work/build.log" | tr '\n' ' ')"
fi

# Negative: a call to an undeclared C function must still be refused, so the
# fix cannot be "turn the strict boundary off".
cat >"$work/neg.ct" <<'CT'
int main(void) {
    int n = ct_fake_stream();
    return n;
}
CT
if ( cd "$work" && "$ct" build neg.ct -o neg.bin ) >"$work/neg.log" 2>&1; then
    bad "an undeclared C function was accepted under the strict boundary"
elif grep -q "forbids a call to undeclared function 'ct_fake_stream'" "$work/neg.log"; then
    ok "an undeclared C function is still refused"
else
    bad "the negative probe failed for another reason: $(head -3 "$work/neg.log" | tr '\n' ' ')"
fi

echo "sh226_stdout_handles: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
