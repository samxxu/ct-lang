#!/usr/bin/env bash

# test/security/run.sh - F00: the security regression probes.
#
# Every probe below turns one finding from the 2026-12-01 review into a
# repeatable, offline check of the *secure* behaviour:
#
#   PASS           the attack is refused / has no effect (the fix is in)
#   EXPECTED-FAIL  the attack still works (the fix is not in yet)
#
# So the suite is red on the unfixed tree by design and green once the cards
# land. Exit code is 1 while any probe is EXPECTED-FAIL and 0 when all pass;
# that mirrors "red before, green after" in the remediation plan.
#
# Rules (remediation plan F00):
#   * offline: no network, no git remote, no package registry;
#   * every write stays under one `mktemp -d` root (CT_HOME, HOME, caches and
#     the fake `git` all live there);
#   * one run is well under five minutes: two compiler builds plus small
#     fixtures, no corpus.
#
# Usage:  bash test/security/run.sh
#         CC=gcc bash test/security/run.sh
#
# Covered: SEC-01, SEC-03, SEC-04, SEC-05, SEC-07, SEC-09, SEC-10,
#          SEC-11, SEC-12, SEC-13, SEC-17.

set -u

root="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$root" || exit 1

CC="${CC:-cc}"
work="$(mktemp -d "${CT_SHORT_TMP:-/tmp}/ctsec.XXXXXX")" || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

ct="$work/ct"
ctasan="$work/ct-asan"

pass=0
efail=0
why=""

# ---------------------------------------------------------------- compilers
echo "security probes: building the two compilers under $work"
if ! CC="$CC" CFLAGS="-Wall -Wextra -std=c99" \
        sh "$root/selfhost/seed-ct.sh" build "$ct" >"$work/build-ct.log" 2>&1; then
    echo "security: FAIL (ct-ast did not build from the frozen seed)" >&2
    sed 's/^/    /' "$work/build-ct.log" >&2
    exit 2
fi
# SEC-01 is a silent global overwrite in a release build; only the sanitized
# compiler sees it, so one extra build is part of the probe cost.
if ! "$CC" -std=c99 -D_DEFAULT_SOURCE -g -O1 -fsanitize=address,undefined -fno-omit-frame-pointer \
        -I "$root/bootstrap/ct-ast" "$root"/bootstrap/ct-ast/*.c \
        -o "$ctasan" >"$work/build-asan.log" 2>&1; then
    echo "security: FAIL (the ASAN/UBSAN probe compiler did not build)" >&2
    sed 's/^/    /' "$work/build-asan.log" >&2
    exit 2
fi
export CT_CORE_DIR="$root/lib/core"

run_case() {
    id="$1"
    fn="$2"
    d="$work/$id"
    mkdir -p "$d" || { echo "security: cannot create $d" >&2; exit 2; }
    why=""
    if "$fn" "$d"; then
        printf 'PASS %s\n' "$id"
        pass=$((pass + 1))
    else
        printf 'EXPECTED-FAIL %s%s\n' "$id" "${why:+ ($why)}"
        efail=$((efail + 1))
    fi
}

# ------------------------------------------------------------------- cases

# SEC-01 - the scope table `own_base[256]` is written past its end at about
# 150 nested blocks. Both fix routes are acceptable (dynamic table, or a hard
# cap with a diagnostic), so the probe asserts the safety property: no
# sanitizer report and no signal. A refusal must still carry a Ct diagnostic.
sec01() {
    d="$1"
    awk 'BEGIN {
        print "int main(void) {"
        for (i = 0; i < 150; i++) print "loop(1) {"
        for (i = 0; i < 150; i++) print "}"
        print "return 0;"
        print "}"
    }' >"$d/nested_loop150.ct"
    ASAN_OPTIONS=detect_leaks=0:abort_on_error=0 \
        "$ctasan" "$d/nested_loop150.ct" -o /dev/null >"$d/out" 2>&1
    rc=$?
    if grep -qE 'AddressSanitizer|UndefinedBehaviorSanitizer|runtime error:' "$d/out"; then
        why="sanitizer report on 150 nested blocks"
        return 1
    fi
    if [ "$rc" -ge 128 ]; then
        why="killed by signal $((rc - 128)) without a diagnostic"
        return 1
    fi
    if [ "$rc" -ne 0 ] && ! grep -qE 'error|ctc:' "$d/out"; then
        why="refused without a diagnostic"
        return 1
    fi
    return 0
}

# SEC-03 - a cache hit only compared the key text, so a tampered product was
# reused. The probe rewrites the emitted C and demands a rebuild.
sec03() {
    d="$1"
    printf 'int main(void) { return 0; }\n' >"$d/main.ct"
    mkdir -p "$d/out"
    if ! "$ct" build --emit-c "$d/main.ct" -o "$d/out" >"$d/build1.log" 2>&1; then
        why="first build failed"
        return 1
    fi
    if [ ! -f "$d/out/main.c" ]; then
        why="no generated main.c"
        return 1
    fi
    printf '\n/* POISON-MARK */\n' >>"$d/out/main.c"
    "$ct" build --emit-c "$d/main.ct" -o "$d/out" >"$d/build2.log" 2>&1
    if grep -q 'POISON-MARK' "$d/out/main.c"; then
        why="the tampered product survived a rebuild"
        return 1
    fi
    return 0
}

# SEC-04 - the emitted C was written through a symbolic link.
sec04() {
    d="$1"
    printf 'int main(void) { return 0; }\n' >"$d/main.ct"
    printf 'victim-original\n' >"$d/victim.txt"
    mkdir -p "$d/out"
    ln -s ../victim.txt "$d/out/main.c"
    "$ct" build --emit-c "$d/main.ct" -o "$d/out" >"$d/build.log" 2>&1
    rc=$?
    if [ "$rc" -eq 0 ]; then
        why="the build accepted a symlinked product"
        return 1
    fi
    if ! grep -qx 'victim-original' "$d/victim.txt"; then
        why="the link target was overwritten"
        return 1
    fi
    return 0
}

# SEC-05 - `version` was concatenated into the store path, so `..` could write
# outside <CT_HOME>/pkg/<publisher>/<name>/<version>.
sec05() {
    d="$1"
    mkdir -p "$d/pkgs/evil" "$d/proj" "$d/home"
    printf 'name = evil\npublisher = ct\nversion = ../../../../escaped\nns-root = .\n' \
        >"$d/pkgs/evil/ct.pkg"
    printf 'int evil_value(void) { return 1; }\n' >"$d/pkgs/evil/evil.h.ct"
    printf 'name = demo\nversion = 0.1.0\n' >"$d/proj/ct.pkg"
    ( cd "$d/proj" && CT_HOME="$d/home" "$ct" get ../pkgs/evil ) >"$d/get.log" 2>&1
    rc=$?
    if [ "$rc" -eq 0 ]; then
        why="a traversing version was accepted"
        return 1
    fi
    if [ -e "$d/escaped" ] || [ -e "$d/home/pkg/escape" ]; then
        why="the package landed outside the store slot"
        return 1
    fi
    return 0
}

# SEC-07 - expression recursion had no depth cap, so ~5000 nested parentheses
# killed the compiler with SIGSEGV.
sec07() {
    d="$1"
    awk 'BEGIN {
        printf "int main(void) { return "
        for (i = 0; i < 5000; i++) printf "("
        printf "1"
        for (i = 0; i < 5000; i++) printf ")"
        printf "; }\n"
    }' >"$d/p_5000.ct"
    # The inner `sh` owns the signal message, so a SIGSEGV on an unfixed tree
    # lands in the log instead of the suite output.
    sh -c '"$0" "$1" -o /dev/null; exit $?' "$ct" "$d/p_5000.ct" >"$d/out" 2>&1
    rc=$?
    if [ "$rc" -ge 128 ]; then
        why="killed by signal $((rc - 128))"
        return 1
    fi
    if [ "$rc" -eq 0 ]; then
        why="5000 nested parentheses were accepted without a limit"
        return 1
    fi
    if ! grep -qE 'error|ctc:' "$d/out"; then
        why="refused without a diagnostic"
        return 1
    fi
    return 0
}

# SEC-09 - the source path went into the generated banner verbatim, so a path
# containing `*/` closed the comment and injected C.
sec09() {
    d="$1"
    mkdir -p "$d/inj/a*" "$d/inj/a*/ int evil(void){return 7;} " "$d/out"
    src="$d/inj/a*/ int evil(void){return 7;} /*x.ct"
    printf 'int evil(void);\nint main(void) { printf("%%d\\n", evil()); return 0; }\n' >"$src"
    if ! "$ct" build --emit-c "$src" -o "$d/out" >"$d/build.log" 2>&1; then
        why="the legal source did not build"
        return 1
    fi
    gen="$(ls "$d/out/"*.c 2>/dev/null | head -1)"
    if [ -z "$gen" ]; then
        why="no generated C"
        return 1
    fi
    first="$(head -1 "$gen")"
    n="$(printf '%s' "$first" | grep -o '\*/' | wc -l | tr -d ' ')"
    if [ "$n" -ne 1 ]; then
        why="the banner comment closes $n times"
        return 1
    fi
    return 0
}

# SEC-10 - the package copy followed symbolic links, pulling files from
# outside the package into the shared store.
sec10() {
    d="$1"
    printf 'TOPSECRET-CONTENT\n' >"$d/secret.txt"
    mkdir -p "$d/pkgs/leaky" "$d/proj" "$d/home"
    printf 'name = leaky\npublisher = ct\nversion = 0.1.0\nns-root = .\n' >"$d/pkgs/leaky/ct.pkg"
    printf 'int leaky(void) { return 2; }\n' >"$d/pkgs/leaky/leaky.h.ct"
    ln -s ../../secret.txt "$d/pkgs/leaky/leak"
    printf 'name = demo\nversion = 0.1.0\n' >"$d/proj/ct.pkg"
    ( cd "$d/proj" && CT_HOME="$d/home" "$ct" get ../pkgs/leaky ) >"$d/get.log" 2>&1
    if grep -rl 'TOPSECRET-CONTENT' "$d/home" >/dev/null 2>&1; then
        why="a file from outside the package was copied into the store"
        return 1
    fi
    return 0
}

# SEC-11 - a leading `-` in a git URL reached the git argv as an option.
# SEC-12 - `ct index verify` accepted the same row, so the index could carry
# the payload. Both probes share one index; a fake `git` only records argv
# (the end-to-end proof is test/security/sec11-real-git.sh).
sec11_12() {
    d="$1"
    mkdir -p "$d/proj" "$d/home" "$d/bin"
    cat >"$d/bin/git" <<EOF
#!/bin/sh
printf '%s\n' "\$*" >>"$d/git.log"
exit 1
EOF
    chmod +x "$d/bin/git"
    dig="sha256:$(awk 'BEGIN { for (i = 0; i < 64; i++) printf "a" }')"
    printf 'hello 1.0.0 ct --upload-pack=%s v1.0.0 %s\n' "$d/pwn11" "$dig" >"$d/idx"
    printf 'name = demo\nversion = 0.1.0\n' >"$d/proj/ct.pkg"

    : >"$d/git.log"
    ( cd "$d/proj" && PATH="$d/bin:$PATH" HOME="$d/home" CT_HOME="$d/home" \
        "$ct" get --index "$d/idx" ct/hello ) >"$d/get.log" 2>&1
    get_rc=$?
    if grep -q 'upload-pack' "$d/git.log" 2>/dev/null; then
        why="SEC-11: an option-shaped URL reached git"
        return 1
    fi
    if [ "$get_rc" -eq 0 ]; then
        why="SEC-11: an option-shaped URL was accepted"
        return 1
    fi
    if "$ct" index verify "$d/idx" >"$d/verify.log" 2>&1; then
        why="SEC-12: the index row was verified as legal"
        return 1
    fi
    return 0
}

# SEC-13 - `--emit-c` printed paths without shell quoting, so copying the
# suggested command ran whatever the path spelled.
sec13() {
    d="$1"
    printf 'int main(void) { return 0; }\n' >"$d/main.ct"
    # `;` splits the command; `$( )` runs a substitution. Both are ordinary
    # directory-name characters and both were printed raw.
    out_a="$d/o x;touch $d/pwn13a;#"
    out_b="$d/o\$(touch $d/pwn13b)"
    mkdir -p "$out_a" "$out_b" || { why="cannot create the fixture"; return 1; }
    "$ct" build --emit-c "$d/main.ct" -o "$out_a" >"$d/printed_a" 2>&1
    "$ct" build --emit-c "$d/main.ct" -o "$out_b" >"$d/printed_b" 2>&1
    ( cd "$d" && sh printed_a ) >/dev/null 2>&1
    ( cd "$d" && sh printed_b ) >/dev/null 2>&1
    if [ -e "$d/pwn13a" ] || [ -e "$d/pwn13b" ]; then
        why="the printed command executed a path-supplied command"
        return 1
    fi
    return 0
}

# SEC-17 - a named-field aggregate literal forged the private header of a
# `use Drop` handle.
sec17() {
    d="$1"
    cp "$root/test/security/cases/agg_string.ct" "$d/agg.ct"
    if "$ct" "$d/agg.ct" -o "$d/agg" >"$d/out" 2>&1; then
        why="the forged handle literal was accepted"
        return 1
    fi
    return 0
}

# ---------------------------------------------------------------- run them
run_case SEC-01 sec01
run_case SEC-03 sec03
run_case SEC-04 sec04
run_case SEC-05 sec05
run_case SEC-07 sec07
run_case SEC-09 sec09
run_case SEC-10 sec10
run_case SEC-11/SEC-12 sec11_12
run_case SEC-13 sec13
run_case SEC-17 sec17

printf '\nsecurity probes: %d PASS, %d EXPECTED-FAIL\n' "$pass" "$efail"
if [ "$efail" -ne 0 ]; then
    printf 'security probes: FAIL (unfixed findings still reproduce)\n'
    exit 1
fi
printf 'security probes: OK\n'
exit 0
