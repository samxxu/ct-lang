#!/bin/sh
# Gate 1 after SH-119 S3: the seed-built ct is the compiler under test.
#
# The L0 C suite (L0 internals, dialect plugins, ctc-specific CLI) retired with
# selfhost/l0; its corpus coverage is retained by gate 12 (static goldens) and
# gate 8 (check-ast). This gate keeps the shipping build honest: the frozen seed
# must build, report its version, compile every test/cases fixture and produce C
# that cc accepts, then run one end-to-end example.
set -u
cd "$(dirname "$0")/.." || exit 1
CC=${CC:-cc}
TMP=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/ctrun.XXXXXX") || exit 1
trap 'rm -rf "$TMP"' EXIT HUP INT TERM
pass=0; fail=0
ok()  { pass=$((pass+1)); printf '  ok    %s\n' "$1"; }
bad() { fail=$((fail+1)); printf '  FAIL  %s: %s\n' "$1" "$2"; }

echo "== build the seed ct =="
# The seed calls POSIX `lstat` (SEC-10 symlink refusal); glibc hides it under
# strict `-std=c99`, so ask for the default POSIX/BSD declarations explicitly.
# SH-157: build the manifest-verified explicit list, never `bootstrap/ct-ast/*.c`
# (a glob follows a symbolic link and skips dot files).
. ./selfhost/seed-files.sh || { echo "test/run: FAIL (missing selfhost/seed-files.sh)" >&2; exit 1; }
if ! seed_list=$(seed_verify "$PWD" "bootstrap/ct-ast" "bootstrap/MANIFEST.sha256" 2>"$TMP/seed.err"); then
    sed 's/^/    /' "$TMP/seed.err" >&2
    echo "test/run: FAIL (seed content invalid; no compile attempted)"
    exit 1
fi
seed_c=
while IFS= read -r seed_n; do
    [ -n "$seed_n" ] || continue
    case $seed_n in
        *.c) seed_c="$seed_c bootstrap/ct-ast/$seed_n" ;;
    esac
done <<SEED_LIST_EOF
$seed_list
SEED_LIST_EOF
# shellcheck disable=SC2086
if $CC -Wall -Wextra -std=c99 -D_DEFAULT_SOURCE -I bootstrap/ct-ast $seed_c -o "$TMP/ct" 2>"$TMP/build.log"; then
    [ -s "$TMP/build.log" ] && { cat "$TMP/build.log" >&2; bad build "warnings"; } || ok "build (warning-free)"
else
    cat "$TMP/build.log" >&2; bad build "the seed did not build"; echo "test/run: FAIL"; exit 1
fi

# v1-PH-2 S9 M4: strict by default; the C-interop corpus rows in
# test/c-boundary-allow.tsv get the explicit allow through the same wrapper the
# other gates use.
sh test/make-ct-ast-wrapper.sh "$TMP/ct" "$PWD" || {
    echo "  could not install the C-boundary allow wrapper"; exit 1
}

ver=$("$TMP/ct" -v | awk '{print $NF}')
case "$ver" in v[0-9]*.[0-9]*.[0-9]*) ok "version ($ver)" ;; *) bad version "$ver" ;; esac

echo "== compile test/cases =="
n=0
for f in test/cases/*.ct; do
    b=$(basename "$f" .ct)
    if ! "$TMP/ct" compile "$f" -o "$TMP/$b.c" >"$TMP/$b.log" 2>&1; then
        bad "$b" "$(head -1 "$TMP/$b.log")"; continue
    fi
    if ! $CC -std=c99 -c "$TMP/$b.c" -o "$TMP/$b.o" >"$TMP/$b.cc" 2>&1; then
        bad "$b" "generated C does not compile: $(head -1 "$TMP/$b.cc")"; continue
    fi
    n=$((n+1))
done
[ "$n" -eq 33 ] && ok "all 33 test/cases compile and pass cc" || bad "test/cases" "$n/33"

echo "== end-to-end example =="
if "$TMP/ct" build examples/01_greeter/greeter.ct -o "$TMP/greet" >"$TMP/greet.log" 2>&1 \
   && "$TMP/greet" >"$TMP/greet.out" 2>&1; then
    ok "examples/01_greeter runs"
else
    bad greeter "$(head -2 "$TMP/greet.log" "$TMP/greet.out" 2>/dev/null | tr '\n' ' ')"
fi

echo "test/run: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
