#!/usr/bin/env bash
# sh194_libc_ratchet.sh - SH-194: libc direct-call ratchet (Mode 3).
#
# Method bodies call libc directly (strcmp/strlen/snprintf/malloc/free/...).
# The count may only go down; the gate pins it per file in Mode 3 (comments and
# string/char literals stripped first, so `*_free(` / `vsnprintf(` inside a
# comment no longer inflate the number -- the verbatim grep had 206 false
# positives).
#
# Usage: bash test/gates/sh194_libc_ratchet.sh
# Exit: 0 pass, 1 fail.
set -u
root="$(cd -- "$(dirname -- "$0")/../.." && pwd)"
cd "$root" || exit 2
fail=0
ok()  { echo "ok   $1"; }
bad() { fail=$((fail + 1)); echo "FAIL sh194: $1" >&2; }

TOOL="python3 tools/gates/libc_ratchet_check.py"

if [ ! -f tools/gates/libc_ratchet_check.py ]; then
    bad "tools/gates/libc_ratchet_check.py does not exist"
    echo "sh194_libc_ratchet: $fail failure(s)" >&2; exit 1
fi
if [ ! -f tools/gates/libc-ratchet-baseline.tsv ]; then
    bad "tools/gates/libc-ratchet-baseline.tsv does not exist"
    echo "sh194_libc_ratchet: $fail failure(s)" >&2; exit 1
fi

# 1) the real tree is green against the pinned baseline
if $TOOL "$root" >/tmp/sh194.out 2>&1; then
    ok "libc ratchet green on the real tree: $(tail -1 /tmp/sh194.out)"
else
    bad "libc ratchet red: $(head -3 /tmp/sh194.out | tr '\n' ' ')"
fi

# 2) Mode 3: a comment or string does not count
tmp=$(mktemp -d "${TMPDIR:-/tmp}/sh194.XXXXXX")
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
mkdir -p "$tmp/selfhost/ct-ast/demo"
printf 'int f(void) { return 0; }\n' >"$tmp/selfhost/ct-ast/main.ct"
cat >"$tmp/selfhost/ct-ast/demo/Demo.h.ct" <<'CT'
// strcmp(a, b); snprintf(x, 1, "y");
/* _ct_free(p); malloc(8); */
const char *s = "strcmp(a,b) and snprintf(x) and free(p)";
int real(void) { return strcmp("a", "b"); }
CT
$TOOL "$tmp" --write-baseline >/dev/null 2>&1 || true
out=$($TOOL "$tmp" --report 2>&1)
if printf '%s\n' "$out" | awk -F'\t' '$1 ~ /demo\/Demo\.h\.ct$/ { exit !($2 == 1) }'; then
    ok "Mode 3 counts only the real call (demo/Demo.h.ct strcmp=1)"
else
    bad "Mode 3 miscounted: $(printf '%s\n' "$out" | grep -m1 Demo)"
fi

# 3) NEGATIVE: injecting one extra call must turn the gate red
printf 'int real2(void) { return strcmp("c", "d"); }\n' >>"$tmp/selfhost/ct-ast/demo/Demo.h.ct"
$TOOL "$tmp" --write-baseline >/dev/null 2>&1
printf 'int real3(void) { return strcmp("e", "f"); }\n' >>"$tmp/selfhost/ct-ast/demo/Demo.h.ct"
if $TOOL "$tmp" >"$tmp/neg.out" 2>&1; then
    bad "an injected strcmp did not turn the gate red"
elif grep -q "strcmp" "$tmp/neg.out"; then
    ok "an injected strcmp turns the gate red ($(head -1 "$tmp/neg.out"))"
else
    bad "the gate refused for the wrong reason: $(head -2 "$tmp/neg.out")"
fi

# 4) `--write-baseline` refuses to raise a count
$TOOL "$tmp" --write-baseline >/dev/null 2>&1
printf 'int real4(void) { return strcmp("g", "h"); }\n' >>"$tmp/selfhost/ct-ast/demo/Demo.h.ct"
if $TOOL "$tmp" --write-baseline >"$tmp/wb.out" 2>&1; then
    bad "--write-baseline raised a count"
else
    ok "--write-baseline refuses to raise a count"
fi

# 5) the gate is wired into tools/check.sh
if grep -q 'libc_ratchet_check' tools/check.sh; then
    ok "wired into tools/check.sh"
else
    bad "not wired into tools/check.sh"
fi

if [ "$fail" -eq 0 ]; then echo "sh194_libc_ratchet: OK"; exit 0; fi
echo "sh194_libc_ratchet: $fail failure(s)" >&2
exit 1
