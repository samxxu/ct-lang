#!/usr/bin/env bash
# PKG-26 (P-001) A1 / A2 / A6: the default build's C standard follows the C11
# constructs in the C it generates and consumes.
#
# The fixture is `test/pkg/fixtures/pkg26_cstd`; every case stages its output
# under a throwaway directory, so the worktree is never written. `CT_AST` is
# required and an absent binary is an explicit failure (D-010-C).
#
#   A1  a shim header (`_Atomic`), a package `.shim.c`, a user unit
#       (`atomic int` -> `_Atomic(int)`), a generated public header and the
#       other C11 forms (`_Static_assert` / `_Alignas` / `_Generic`) each
#       lift the implicit `-std=c99` to `-std=c11` -- in the printed
#       `--emit-c` line and in the executed line.
#   A2  an explicit `--std=c99` / `--std=gnu99` that conflicts with a C11
#       construct is a deterministic diagnostic: non-zero, no `cc` line, and
#       a message that names the construct and the flags.
#   A6  a package with no C11 construct keeps `-std=c99`; its generated C and
#       its program output are unchanged.
#
# Usage:
#   CT_AST=/path/to/ct-ast bash test/pkg/pkg26_cstd.sh

set -u

root="$(cd "$(dirname "$0")/../.." && pwd)"
fix="$root/test/pkg/fixtures/pkg26_cstd"
ct="${CT_AST:-}"

if [ -z "$ct" ] || [ ! -x "$ct" ]; then
    printf 'pkg26-cstd: CT_AST must name an executable ct-ast (got %s)\n' "${ct:-<empty>}" >&2
    exit 1
fi

work="$(mktemp -d "${TMPDIR:-/tmp}/ct-pkg26cstd.XXXXXX")" || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

pass=0
fail=0
ok()  { pass=$((pass + 1)); printf '  ok    %s\n' "$*"; }
bad() { fail=$((fail + 1)); printf '  FAIL  %s\n' "$*"; }

# emit <case> <main.ct> [extra build args...]
# Runs `ct build --emit-c` in the throwaway cwd and records rc/stdout/stderr.
emit() {
    cname="$1"
    cmain="$2"
    shift 2
    mkdir -p "$work/$cname" || return 2
    ( cd "$work" && "$ct" build --emit-c -I "$fix/src" "$fix/src/$cmain" -o "$work/$cname" "$@" ) \
        >"$work/$cname.out" 2>"$work/$cname.err"
    return $?
}

std_of() {
    grep -o -- '-std=[A-Za-z0-9]*' "$1" 2>/dev/null | head -1
}

# expect_std <case> <want>
expect_std() {
    got="$(std_of "$work/$1.out")"
    if [ "$got" = "$2" ]; then
        ok "$1: cc line is $2"
    else
        bad "$1: cc line is ${got:-<none>} (want $2): $(head -1 "$work/$1.out" 2>/dev/null)"
    fi
}

# --- A1: each shape of C11-bearing C lifts the default ----------------------
for pair in \
    "flag_default|main_flag.ct|shim header (_Atomic)" \
    "raw_default|main_raw.ct|package .shim.c (_Atomic)" \
    "user_default|main_user.ct|user .c (atomic int -> _Atomic)" \
    "pub_default|main_pub.ct|generated public header (_Atomic)" \
    "forms_default|main_forms.ct|shim header (_Static_assert/_Alignas/_Generic)"
do
    cname="${pair%%|*}"
    rest="${pair#*|}"
    cmain="${rest%%|*}"
    what="${rest#*|}"
    if emit "$cname" "$cmain"; then
        expect_std "$cname" "-std=c11"
        ok "$cname: $what build succeeded"
    else
        bad "$cname: $what build failed: $(tail -2 "$work/$cname.err" | tr '\n' ' ')"
    fi
done

# The fixture really put the construct in the generated public header.
if grep -Fq '_Atomic(int) pub_g_pub' "$work/pub_default/pub.h" 2>/dev/null; then
    ok "pub_default: generated pub.h carries the C11 field"
else
    bad "pub_default: generated pub.h lost the C11 field"
fi

# --- A2: an explicit C99 standard is a hard, named conflict -----------------
if emit flag_explicit_c99 main_flag.ct --std=c99; then
    bad "flag_explicit_c99: the conflict was accepted silently"
else
    if grep -Fq "C11 construct '_Atomic'" "$work/flag_explicit_c99.err" \
       && grep -Fq "requires C11" "$work/flag_explicit_c99.err" \
       && grep -Fq "drop --std" "$work/flag_explicit_c99.err"; then
        ok "flag_explicit_c99: diagnostic names the construct and the escape"
    else
        bad "flag_explicit_c99: wrong diagnostic: $(cat "$work/flag_explicit_c99.err")"
    fi
    if [ -s "$work/flag_explicit_c99.out" ]; then
        bad "flag_explicit_c99: a cc line was printed despite the conflict"
    else
        ok "flag_explicit_c99: no cc line was printed"
    fi
fi

if emit flag_explicit_gnu99 main_flag.ct --std=gnu99; then
    bad "flag_explicit_gnu99: the conflict was accepted silently"
elif grep -Fq -- "-std=gnu99" "$work/flag_explicit_gnu99.err"; then
    ok "flag_explicit_gnu99: diagnostic names gnu99"
else
    bad "flag_explicit_gnu99: wrong diagnostic: $(cat "$work/flag_explicit_gnu99.err")"
fi

if emit flag_explicit_c11 main_flag.ct --std=c11; then
    expect_std flag_explicit_c11 "-std=c11"
    ok "flag_explicit_c11: the explicit C11 choice is honored"
else
    bad "flag_explicit_c11: --std=c11 should build: $(tail -2 "$work/flag_explicit_c11.err" | tr '\n' ' ')"
fi

if emit plain_explicit_c99 main_plain.ct --std=c99; then
    expect_std plain_explicit_c99 "-std=c99"
    ok "plain_explicit_c99: no construct, no conflict"
else
    bad "plain_explicit_c99: a C99-only package must keep --std=c99"
fi

# --- A6: no C11 construct anywhere -> the command and product are unchanged -
if emit plain_default main_plain.ct; then
    expect_std plain_default "-std=c99"
    if grep -Fq '_Atomic' "$work/plain_default/plain.c" 2>/dev/null; then
        bad "plain_default: generated C gained a C11 construct"
    else
        ok "plain_default: generated C stays C99-clean"
    fi
else
    bad "plain_default: the C99-only package failed to build: $(tail -2 "$work/plain_default.err" | tr '\n' ' ')"
fi

# --- A1 on the executed line (not only the printed suggestion) --------------
if ( cd "$work" && "$ct" build -I "$fix/src" "$fix/src/main_flag.ct" -o "$work/flag.exe" ) \
        >"$work/flag_build.out" 2>"$work/flag_build.err"; then
    got="$(std_of "$work/flag_build.out")"
    if [ "$got" = "-std=c11" ]; then
        ok "flag_build: executed line is -std=c11"
    else
        bad "flag_build: executed line is ${got:-<none>} (want -std=c11)"
    fi
    if out="$("$work/flag.exe")" && [ "$out" = "$(printf '2\n2')" ]; then
        ok "flag_build: the binary built from C11 runs"
    else
        bad "flag_build: unexpected program output: ${out:-<none>}"
    fi
else
    bad "flag_build: the default build failed: $(tail -2 "$work/flag_build.err" | tr '\n' ' ')"
fi

if ( cd "$work" && "$ct" build -I "$fix/src" "$fix/src/main_plain.ct" -o "$work/plain.exe" ) \
        >"$work/plain_build.out" 2>"$work/plain_build.err"; then
    got="$(std_of "$work/plain_build.out")"
    if [ "$got" = "-std=c99" ]; then
        ok "plain_build: executed line stays -std=c99"
    else
        bad "plain_build: executed line is ${got:-<none>} (want -std=c99)"
    fi
    if out="$("$work/plain.exe")" && [ "$out" = "42" ]; then
        ok "plain_build: the C99 binary runs"
    else
        bad "plain_build: unexpected program output: ${out:-<none>}"
    fi
else
    bad "plain_build: the default build failed: $(tail -2 "$work/plain_build.err" | tr '\n' ' ')"
fi

printf '\n'
if [ "$fail" -eq 0 ]; then
    printf 'pkg26-cstd: OK (%d assertion(s))\n' "$pass"
    exit 0
fi
printf 'pkg26-cstd: FAIL (%d of %d assertion(s))\n' "$fail" "$((pass + fail))"
exit 1
