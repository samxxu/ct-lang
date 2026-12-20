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
#          SEC-11, SEC-12, SEC-13, SEC-17, SEC-18, SEC-19, SEC-20.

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
# SH-157: the second build uses the same manifest-verified explicit list; a
# `*.c` glob would follow a symbolic link planted in the seed.
. "$root/selfhost/seed-files.sh" || {
    echo "security: FAIL (cannot load selfhost/seed-files.sh)" >&2; exit 2; }
if ! seed_list=$(seed_verify "$root" "bootstrap/ct-ast" "$root/bootstrap/MANIFEST.sha256" 2>"$work/seed.err"); then
    echo "security: FAIL (the seed is not trustworthy)" >&2
    sed 's/^/    /' "$work/seed.err" >&2
    exit 2
fi
seed_c=
while IFS= read -r seed_n; do
    [ -n "$seed_n" ] || continue
    case $seed_n in
        *.c) seed_c="$seed_c $root/bootstrap/ct-ast/$seed_n" ;;
    esac
done <<SEED_LIST_EOF
$seed_list
SEED_LIST_EOF
# SEC-01 is a silent global overwrite in a release build; only the sanitized
# compiler sees it, so one extra build is part of the probe cost.
# shellcheck disable=SC2086
if ! "$CC" -std=c99 -D_DEFAULT_SOURCE -g -O1 -fsanitize=address,undefined -fno-omit-frame-pointer \
        -I "$root/bootstrap/ct-ast" $seed_c \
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
    printf 'int evil(void) { return 7; }\nint main(void) { printf("%%d\\n", evil()); return 0; }\n' >"$src"
    if ! "$ct" build --emit-c "$src" -o "$d/out" >"$d/build.log" 2>&1; then
        why="the legal source did not build"
        return 1
    fi
    gen="$(find "$d/out" -maxdepth 1 -type f -name '*.c' ! -name 'ct_runtime.c' -print | LC_ALL=C sort | head -1)"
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
    dig="sha256v2:$(awk 'BEGIN { for (i = 0; i < 64; i++) printf "a" }')"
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

# SEC-18 (SH-164) - the source path went into every `#line` directive verbatim,
# so a path containing a quote and a newline closed the string literal and
# injected C. The payload below makes the generated product compile a
# constructor that runs before main. The fix escapes the path as a C string
# literal, so the malicious bytes stay inside the directive; an ordinary path
# must still be spelled byte for byte. A unit *base* also becomes
# `#include "<base>.h"`, where escaping is not possible, so an unsafe base is
# refused instead.
sec18() {
    d="$1"
    mkdir -p "$d/out" "$d/plain" "$d/hdr"

    # The positive half: an ordinary name keeps its `#line 1 "<name>"` spelling.
    printf 'int main(void) { return 0; }\n' >"$d/plain.ct"
    if ! "$ct" build --emit-c "$d/plain.ct" -o "$d/plain" >"$d/plain.log" 2>&1; then
        why="an ordinary path did not emit C"
        return 1
    fi
    if ! grep -q '^#line 1 "plain\.ct"$' "$d/plain/plain.c"; then
        why="the ordinary #line spelling changed"
        return 1
    fi

    # The negative half: the payload from the issue lives in a directory, so the
    # unit base (`main`) stays clean and the file is accepted. A relative
    # spelling is required: `stable_path` keeps a relative path but reduces an
    # absolute one to its clean base name.
    injdir='a"
#include <stdio.h>
__attribute__((constructor)) static void pwn(void){fprintf(stderr,"PWNED\n");}
#line 1 "b'
    if ! mkdir -p "$d/$injdir"; then
        why="cannot create the malicious directory"
        return 1
    fi
    printf 'int main(void) { return 0; }\n' >"$d/$injdir/main.ct" || {
        why="cannot create the malicious fixture"
        return 1
    }
    if ! ( cd "$d" && "$ct" build --emit-c "$injdir/main.ct" -o "$d/out" ) >"$d/build.log" 2>&1; then
        why="the legal source did not build"
        return 1
    fi
    gen="$d/out/main.c"
    if [ ! -f "$gen" ]; then
        why="no generated C"
        return 1
    fi
    if grep -qE '^__attribute__\(\(constructor\)\)' "$gen"; then
        why="the source path injected a top-level declaration"
        return 1
    fi
    if ! "$CC" -Wall -Wextra -std=c99 "$gen" -o "$d/out/pwn.bin" >"$d/cc.log" 2>&1; then
        why="the generated C no longer compiles"
        return 1
    fi
    if ! "$d/out/pwn.bin" >"$d/run.out" 2>"$d/run.err"; then
        why="the generated program exited non-zero"
        return 1
    fi
    if grep -q PWNED "$d/run.out" "$d/run.err"; then
        why="the source path injected a constructor that ran"
        return 1
    fi

    # A header unit's base is also `#include "<base>.h"`; a header name is not a
    # string literal, so the unsafe base is refused rather than emitted broken.
    cp "$root/test/modules/hdr/shapes.h.ct" "$d/z\".h.ct" || {
        why="cannot create the malicious header fixture"
        return 1
    }
    if "$ct" build --emit-c "$d/z\".h.ct" -o "$d/hdr" >"$d/hdr.log" 2>&1; then
        why="a header file name that cannot go into #include was accepted"
        return 1
    fi
    if grep -rq '#include "z"\.h"' "$d/hdr" 2>/dev/null; then
        why="a header file name broke the generated include"
        return 1
    fi
    return 0
}

# SEC-19 (SH-157) - bootstrap/ct-ast was enumerated with `find -type f`, which
# does not see a symbolic link, but compiled with a `*.c` glob, which follows
# one. `ln -s .hidden_payload zz.c` therefore compiled attacker C while every
# seeded byte and the manifest stayed untouched. The seed is a frozen set of
# regular files, so a symlink, directory, FIFO, hidden file or extra file must
# fail closed in every entry point, and only a clean seed may be built.
sec19() {
    d="$1"
    fx="$d/fx"
    rm -rf "$fx"
    mkdir -p "$fx" || { why="cannot create the fixture root"; return 1; }

    sha_of() {
        if command -v shasum >/dev/null 2>&1; then
            shasum -a 256 "$1" | awk '{print $1}'
        else
            sha256sum "$1" | awk '{print $1}'
        fi
    }
    # seed_fixture <case>: bootstrap/ct-ast/{A.c,A.h} plus the matching manifest.
    # Prints the fixture root. The manifest never names the injected entry.
    seed_fixture() {
        s19_case=$1
        s19_root="$fx/$s19_case"
        mkdir -p "$s19_root/bootstrap/ct-ast" || return 1
        printf '/* A.c */\n' >"$s19_root/bootstrap/ct-ast/A.c" || return 1
        printf '/* A.h */\n' >"$s19_root/bootstrap/ct-ast/A.h" || return 1
        : >"$s19_root/bootstrap/MANIFEST.sha256" || return 1
        for s19_f in A.c A.h; do
            printf '%s  bootstrap/ct-ast/%s\n' \
                "$(sha_of "$s19_root/bootstrap/ct-ast/$s19_f")" "$s19_f" \
                >>"$s19_root/bootstrap/MANIFEST.sha256" || return 1
        done
        printf '%s\n' "$s19_root"
    }

    for s19_case in good symlink fifo dir hidden extra extra-c; do
        seed_fixture "$s19_case" >/dev/null || { why="cannot build the $s19_case fixture"; return 1; }
    done
    printf 'int zz_payload(void) { return 0; }\n' >"$fx/payload.c"
    ln -s "$fx/payload.c" "$fx/symlink/bootstrap/ct-ast/zz.c" || { why="cannot create the symlink fixture"; return 1; }
    mkfifo "$fx/fifo/bootstrap/ct-ast/zz.c" 2>/dev/null || { why="cannot create the FIFO fixture"; return 1; }
    mkdir "$fx/dir/bootstrap/ct-ast/zz.c"
    printf '/* hidden */\n' >"$fx/hidden/bootstrap/ct-ast/.zz.c"
    printf 'not seed content\n' >"$fx/extra/bootstrap/ct-ast/notes.txt"
    printf '/* extra */\n' >"$fx/extra-c/bootstrap/ct-ast/zz_extra.c"

    # 1. materialising the seed must refuse the link instead of copying through it.
    #    (A fixed tree refuses before it writes; the output tree must stay clean.)
    if ( cd "$root" && SEED_CT_ROOT="$fx/symlink" \
            sh "$root/selfhost/seed-ct.sh" astsrc "$d/symlink-out" ) \
            >"$d/symlink-astsrc.log" 2>&1; then
        why="seed-ct.sh materialised a seed that contains a symbolic link"
        return 1
    fi
    if [ -e "$d/symlink-out/zz.c" ] || [ -L "$d/symlink-out/zz.c" ]; then
        why="seed-ct.sh copied the symbolic link into the output tree"
        return 1
    fi

    # 2. the installer must refuse it before it compiles anything. The stub
    #    seed builds cleanly, so a green install can only mean the link was
    #    accepted.
    s19_src="$fx/install-src"
    mkdir -p "$s19_src/bootstrap/ct-ast" "$s19_src/lib/core" "$d/prefix" || {
        why="cannot create the installer fixture"; return 1; }
    printf 'int main(void) { return 0; }\n' >"$s19_src/bootstrap/ct-ast/main.c"
    printf '/* A.h */\n' >"$s19_src/bootstrap/ct-ast/A.h"
    : >"$s19_src/bootstrap/MANIFEST.sha256"
    for s19_f in main.c A.h; do
        printf '%s  bootstrap/ct-ast/%s\n' \
            "$(sha_of "$s19_src/bootstrap/ct-ast/$s19_f")" "$s19_f" \
            >>"$s19_src/bootstrap/MANIFEST.sha256" || return 1
    done
    ln -s "$fx/payload.c" "$s19_src/bootstrap/ct-ast/zz.c"
    if ( cd "$d" && CT_SOURCE_DIR="$s19_src" CT_PREFIX="$d/prefix" \
            sh "$root/install.sh" ) >"$d/install.log" 2>&1; then
        why="install.sh built a seed that contains a symbolic link"
        return 1
    fi
    if ! grep -qE 'symbolic link|non-regular' "$d/install.log"; then
        why="install.sh refused for the wrong reason (no link/content diagnostic)"
        return 1
    fi

    # 3. the validator the seed entry points share: a clean fixture is accepted,
    #    every non-regular / hidden / extra entry is refused.
    s19_lib="$root/selfhost/seed-files.sh"
    if [ ! -f "$s19_lib" ]; then
        why="the shared seed validator is missing (selfhost/seed-files.sh)"
        return 1
    fi
    # shellcheck disable=SC1090
    . "$s19_lib" || { why="cannot source selfhost/seed-files.sh"; return 1; }
    if ! seed_verify "$fx/good" bootstrap/ct-ast \
            "$fx/good/bootstrap/MANIFEST.sha256" >/dev/null 2>"$d/good.err"; then
        why="the clean seed fixture was refused: $(head -n 1 "$d/good.err")"
        return 1
    fi
    for s19_case in symlink fifo dir hidden extra extra-c; do
        if seed_verify "$fx/$s19_case" bootstrap/ct-ast \
                "$fx/$s19_case/bootstrap/MANIFEST.sha256" >/dev/null 2>&1; then
            why="the $s19_case seed fixture was accepted"
            return 1
        fi
    done

    # 4. the shipped seed itself still validates; the rules do not reject it.
    if ! seed_verify "$root" bootstrap/ct-ast \
            "$root/bootstrap/MANIFEST.sha256" >/dev/null 2>&1; then
        why="the real bootstrap/ct-ast no longer validates"
        return 1
    fi
    return 0
}

# SEC-20 (SH-158) - the strict C boundary was checked with tok_prefix("#include")
# / "#define" on the raw directive line, so one space (`# include`, `# define`)
# skipped every rule. An object-like macro could carry `extern`, `__asm__` or
# `__attribute__((constructor))` into the output, and a bare C prototype or an
# implicit `system()` call passed as an ordinary Ct program. The strict policy
# must be an allow-list over a normalised directive line, object-like bodies
# must stay constants, a prototype without a definition is bare C, and a call
# with no declaration is refused while the legal include/define and forward
# declaration forms keep working.
sec20() {
    d="$1"
    fx="$d/fx"
    rm -rf "$fx"
    mkdir -p "$fx" || { why="cannot create the fixture root"; return 1; }

    # s20_bad <label> <file> <needle>: compile must exit 1 with the needle.
    s20_bad() {
        if ( cd "$fx" && env -u CT_C_BOUNDARY "$ct" "$2" -o "$d/out.c" ) \
                >"$d/o" 2>"$d/e"; then
            why="$1 was accepted"
            return 1
        fi
        if ! grep -qF "$3" "$d/e"; then
            why="$1 refused for the wrong reason: $(head -n 1 "$d/e")"
            return 1
        fi
        return 0
    }
    s20_ok() {
        if ! ( cd "$fx" && env -u CT_C_BOUNDARY "$ct" "$2" -o "$d/out.c" ) \
                >"$d/o" 2>"$d/e"; then
            why="$1 was rejected: $(head -n 1 "$d/e")"
            return 1
        fi
        return 0
    }
    s20_check_ok() {
        if ! ( cd "$fx" && env -u CT_C_BOUNDARY "$ct" check "$2" ) \
                >"$d/o" 2>"$d/e"; then
            why="$1 was rejected: $(head -n 1 "$d/e")"
            return 1
        fi
        return 0
    }

    # 1. the whitespace variants reach the same strict checks.
    cat >"$fx/space_include.ct" <<'CT'
# include <stdlib.h>
int main(void) { return 0; }
CT
    cat >"$fx/space_define.ct" <<'CT'
# define EVIL_ADD(a,b) ((a)+(b))
int main(void) { return 0; }
CT
    cat >"$fx/space_raw.ct" <<'CT'
# ct-raw
int side = 1;
# ct-endraw
int main(void) { return 0; }
CT
    # 2. an object-like body may not splice a declaration, attribute or asm.
    cat >"$fx/inject_extern.ct" <<'CT'
# define INJ extern int system(const char *cmd);
INJ
int main(void) { return system("true"); }
CT
    cat >"$fx/inject_asm.ct" <<'CT'
# define RAW_ASM __asm__ volatile("" ::: "memory")
int main(void) { RAW_ASM; return 0; }
CT
    cat >"$fx/inject_attr.ct" <<'CT'
# define CTOR __attribute__((constructor))
CTOR void init(void) { system("true"); }
int main(void) { return 0; }
CT
    cat >"$fx/inject_call.ct" <<'CT'
# define RUN system("true")
int main(void) { RUN; return 0; }
CT
    cat >"$fx/inject_paren_call.ct" <<'CT'
# define RUN (system)("true")
int main(void) { RUN; return 0; }
CT
    # 3. bare C: a prototype with no definition, and an implicit call.
    cat >"$fx/bare_proto.ct" <<'CT'
int abs(int x);
int main(void) { return abs(-1); }
CT
    cat >"$fx/implicit_call.ct" <<'CT'
int main(void) { system("true"); return 0; }
CT
    # 4. an unknown directive is outside the strict allow-list.
    cat >"$fx/pragma.ct" <<'CT'
# pragma once
int main(void) { return 0; }
CT
    # 5. legal forms: object-like constants, a forward declaration with its
    #    definition, the unit's own shim, and canonical `.m.ct` prologues.
    cat >"$fx/good.ct" <<'CT'
# define K 3
# define SLOTS (K * 2)
int add(int a, int b);
int add(int a, int b) { return a + b; }
int main(void) { printf("%d\n", add(K, SLOTS)); return 0; }
CT
    : >"$fx/own.shim.h"
    cat >"$fx/own.ct" <<'CT'
# include "own.shim.h"
int main(void) { return 0; }
CT
    cat >"$fx/ok.m.ct" <<'CT'
#	include <stdint.h>
# /* canonical */ define K 3
CT
    cat >"$fx/bad_fn.m.ct" <<'CT'
# define F(x) ((x) + 1)
CT
    cat >"$fx/bad_inj.m.ct" <<'CT'
# define INJ extern int system(const char *cmd);
CT
    cat >"$fx/bad_call.m.ct" <<'CT'
# define RUN system("true")
CT

    s20_bad "strict '# include'" space_include.ct "forbids '#include'" || return 1
    s20_bad "strict '# define F(x)'" space_define.ct "function-like '#define'" || return 1
    s20_bad "strict '# ct-raw'" space_raw.ct "forbids #ct-raw" || return 1
    s20_bad "object-like extern injection" inject_extern.ct "injects C declarations" || return 1
    s20_bad "object-like asm injection" inject_asm.ct "injects C declarations" || return 1
    s20_bad "object-like attribute injection" inject_attr.ct "injects C declarations" || return 1
    s20_bad "object-like call injection" inject_call.ct "injects C declarations" || return 1
    s20_bad "parenthesised call injection" inject_paren_call.ct "injects C declarations" || return 1
    s20_bad "bare C prototype" bare_proto.ct "prototype without a definition" || return 1
    s20_bad "implicit C call" implicit_call.ct "undeclared function 'system'" || return 1
    s20_bad "unknown strict directive" pragma.ct "allows only '#include'" || return 1
    s20_ok  "constant macros and a Ct forward declaration" good.ct || return 1
    s20_ok  "the unit's own shim include" own.ct || return 1
    s20_check_ok "canonical .m.ct prologue" ok.m.ct || return 1
    # The .m.ct prologue keeps the old prohibitions through the same reader.
    if ( cd "$fx" && env -u CT_C_BOUNDARY "$ct" check bad_fn.m.ct ) \
            >"$d/o" 2>"$d/e"; then
        why="a spaced function-like .m.ct macro was accepted"
        return 1
    fi
    if ! grep -qF "object-like macros only" "$d/e"; then
        why="the .m.ct function-like refusal is not through the shared reader: $(head -n 1 "$d/e")"
        return 1
    fi
    if ( cd "$fx" && env -u CT_C_BOUNDARY "$ct" check bad_inj.m.ct ) \
            >"$d/o" 2>"$d/e"; then
        why="a spaced object-like .m.ct injection was accepted"
        return 1
    fi
    if ! grep -qF "constant object-like macros" "$d/e"; then
        why="the .m.ct object-like refusal is missing: $(head -n 1 "$d/e")"
        return 1
    fi
    if ( cd "$fx" && env -u CT_C_BOUNDARY "$ct" check bad_call.m.ct ) \
            >"$d/o" 2>"$d/e"; then
        why="a call-like .m.ct macro was accepted"
        return 1
    fi
    if ! grep -qF "constant object-like macros" "$d/e"; then
        why="the .m.ct call-like refusal is missing: $(head -n 1 "$d/e")"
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
run_case SEC-18 sec18
run_case SEC-19 sec19
run_case SEC-20 sec20

printf '\nsecurity probes: %d PASS, %d EXPECTED-FAIL\n' "$pass" "$efail"
if [ "$efail" -ne 0 ]; then
    printf 'security probes: FAIL (unfixed findings still reproduce)\n'
    exit 1
fi
printf 'security probes: OK\n'
exit 0
