#!/usr/bin/env bash
#
# check-seed.sh - gate 13: `bootstrap/ct-ast/` is a frozen, self-reproducing seed.
#
# D-022 / v1-PH-0 S0/S3. The seed is the C that the shipped ct-ast emits for
# itself; install.sh, check-ast.sh and ct-tour.sh build the shipped compiler from
# it instead of walking L0 -> L1 -> L2. That makes the seed the one place where a
# silent hand edit could change the compiler without changing any source, so this
# gate is the only judge of it:
#
#   0. no harness still builds ct-ast from the L1/L2 chain (v1-PH-0 S2b): the
#      path probe test/ast/seedpaths.sh scans the run scripts;
#   1. the seed is a frozen set of regular .c/.h files under bootstrap/ct-ast:
#      a symbolic link, directory, FIFO, socket or device, a hidden file, an
#      extra file, and any digest/hand edit is red (SH-157, seed-files.sh).
#      The compile list is the verified manifest list, never `"$dir"/*.c`;
#   2. a plain `cc` build of the seed is warning-free and the binary runs;
#   3. the seed binary rebuilds ct-ast from selfhost/ct-ast/** and the result is
#      byte-identical to the seed (round 1);
#   4. a binary built from round 1 rebuilds it again, also byte-identical
#      (round 2) -- so the round is a fixpoint, not one lucky emission;
#   5. a negative case: a copy of the seed with one legal comment appended is
#      rebuilt and must be rejected. If it is accepted the gate is broken;
#   6. content negatives: a symlink, FIFO, directory, hidden `.c` and extra
#      file are each refused, while a clean fixture is accepted.
#
# Nothing here reads selfhost/l0, selfhost/l1 or selfhost/l2: gate 13 stays
# independent of the chain that gates 2/3/4/5 keep as their oracle.
#
# Usage: bash selfhost/check-seed.sh
#        CC=clang bash selfhost/check-seed.sh
# Exit: 0 all seven checks pass, 1 any failure.
set -u

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root" || exit 1

CC="${CC:-cc}"
# The seed uses POSIX `lstat`; glibc hides it under strict -std=c99 without this.
CFLAGS="${CFLAGS:--Wall -Wextra -std=c99} -D_DEFAULT_SOURCE"

# CI-22 follow-up: gate 13 first ran on the Linux release runner here, where
# cc is GCC >= 8 and -Wformat-truncation/-Wimplicit-fallthrough fire on the
# frozen layers (AGENTS.md section 6). selfhost/check-all.sh wraps CC the same
# way; do it here too so the gate means the same thing everywhere without
# editing generated/frozen seed code.
if "${CC:-cc}" --version 2>/dev/null | grep -q 'Free Software Foundation'; then
    _seed_ccbin="$(command -v "${CC:-cc}")" || _seed_ccbin="${CC:-cc}"
    _seed_cctmp=$(mktemp -d "${TMPDIR:-/tmp}/seedcc.XXXXXX") || exit 1
    printf '#!/bin/sh\nexec "%s" -Wno-format-truncation -Wno-implicit-fallthrough "$@"\n' "$_seed_ccbin" > "$_seed_cctmp/cc-gcc"
    chmod +x "$_seed_cctmp/cc-gcc"
    CC="$_seed_cctmp/cc-gcc"; export CC
    printf 'check-seed: CC is GCC: wrapping with -Wno-format-truncation -Wno-implicit-fallthrough\n'
fi
seeddir="$root/bootstrap/ct-ast"
manifest="$root/bootstrap/MANIFEST.sha256"

work="$(mktemp -d "${CT_SHORT_TMP:-/tmp}/ctseedchk.XXXXXX")" || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { printf 'FAIL %s%s\n' "$1" "${2:+: $2}"; fail=$((fail + 1)); }

# SH-157: the seed's content rules live in one place, shared with seed-ct.sh.
if ! . "$root/selfhost/seed-files.sh"; then
    printf 'check-seed: FAIL (missing selfhost/seed-files.sh)\n'
    exit 1
fi

# ---------------------------------------------------------------------------
# 0. no harness still builds ct-ast from the L1/L2 chain (v1-PH-0 S2b)
# ---------------------------------------------------------------------------
# L2 predates ADT/`match`, so every harness must go through seed-ct.sh. The
# probe scans the run scripts; the only exceptions it accepts are this repo's
# gen-seed bootstrap fallback and the two historical J-6 evidence drivers,
# both of which carry an explicit `seedpaths: ... fallback` marker.
if bash test/ast/seedpaths.sh >"$work/seedpaths.log" 2>&1; then
    ok "no harness builds ct-ast from the L2 chain (seed-ct.sh is the only path)"
else
    bad "a harness still builds ct-ast from the L2 chain" \
        "$(tail -n 2 "$work/seedpaths.log" | tr '\n' ' ')"
    sed 's/^/    /' "$work/seedpaths.log"
fi

# compare_seed_tree <expected-dir> <got-dir> <label> [<expected-skip>]
# Every seeded .c/.h must exist in <got-dir> with identical bytes, and <got-dir>
# must not carry a .c/.h the seed does not have. Both sides are read through the
# shared validator, so a non-regular/hidden/extra entry in the rebuild is red
# instead of invisible. The rebuild side may carry `.ctcache/`; when the
# expected side is itself a rebuild (round 2 compares r1 with r2) it may too.
compare_seed_tree() {
    exp="$1"; got="$2"; label="$3"; exp_skip="${4:-}"; rc=0
    if ! exp_names=$(seed_names "$exp" "$exp_skip" 2>"$work/exp.err"); then
        bad "$label" "the seed side is not a valid seed: $(tail -n 1 "$work/exp.err")"
        return 1
    fi
    if ! got_names=$(seed_names "$got" .ctcache 2>"$work/got.err"); then
        bad "$label" "the rebuilt tree carries a non-seed entry: $(tail -n 1 "$work/got.err")"
        return 1
    fi
    if [ "$exp_names" != "$got_names" ]; then
        bad "$label" "the rebuilt set differs from the seed (expected $(printf '%s\n' "$exp_names" | grep -c .), got $(printf '%s\n' "$got_names" | grep -c .))"
        rc=1
    fi
    while IFS= read -r name; do
        [ -n "$name" ] || continue
        if [ ! -f "$got/$name" ]; then
            bad "$label" "the rebuild did not write $name"
            rc=1
        elif ! cmp -s "$exp/$name" "$got/$name"; then
            bad "$label" "$name differs from the seed"
            diff -u "$exp/$name" "$got/$name" | head -n 6 | sed 's/^/    /'
            rc=1
        fi
    done <<COMPARE_EOF
$exp_names
COMPARE_EOF
    return "$rc"
}

# rebuild <seed-dir> -> emits into <out-dir>; the caller owns exit status.
rebuild_from() { # seed-dir binary out-dir
    ( cd "$root" && "$2" build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o "$3" ) \
        >"$work/rebuild.log" 2>&1
}

# ---------------------------------------------------------------------------
# 1. the seed is a frozen set of regular files pinned by the manifest
# ---------------------------------------------------------------------------
# SH-157: the old reader used `find -type f` (a symbolic link is invisible) and
# the old build used `"$seeddir"/*.c` (a symbolic link is followed). The check
# now validates the whole directory first and returns the explicit, verified
# file list; nothing is compiled unless that list is trustworthy.
if [ ! -d "$seeddir" ]; then
    bad "bootstrap/ct-ast is missing (run: bash selfhost/gen-seed.sh)"
    printf 'check-seed: FAIL (no seed; gate 13 is red until S0 lands)\n'
    exit 1
fi
if [ ! -f "$manifest" ]; then
    bad "bootstrap/MANIFEST.sha256 is missing (run: bash selfhost/gen-seed.sh)"
    printf 'check-seed: FAIL (no manifest)\n'
    exit 1
fi

if ! seed_list=$(seed_verify "$root" "bootstrap/ct-ast" "$manifest" 2>"$work/seed.err"); then
    bad "bootstrap/ct-ast is not a trustworthy seed" "$(tail -n 2 "$work/seed.err" | tr '\n' ' ')"
    sed 's/^/    /' "$work/seed.err"
    printf 'check-seed: FAIL (seed content invalid; no compile attempted)\n'
    exit 1
fi
nseed=$(printf '%s\n' "$seed_list" | grep -c .)
nc=$(printf '%s\n' "$seed_list" | grep -c '\.c$')
nh=$(printf '%s\n' "$seed_list" | grep -c '\.h$')
if [ "$nseed" -eq 0 ]; then
    bad "bootstrap/ct-ast holds no .c/.h"
    printf 'check-seed: FAIL (empty seed)\n'
    exit 1
fi
ok "seed: only regular .c/.h files, no hidden/extra entry, $nc .c + $nh .h pinned by the manifest"

# The compile list is exactly the verified names -- never a glob (a glob
# follows a symbolic link and silently hides dot files).
seed_c=
while IFS= read -r n; do
    [ -n "$n" ] || continue
    case $n in
        *.c) seed_c="$seed_c $seeddir/$n" ;;
    esac
done <<SEED_LIST_EOF
$seed_list
SEED_LIST_EOF

# ---------------------------------------------------------------------------
# 2. a plain cc build of the seed is warning-free and runs
# ---------------------------------------------------------------------------
mkdir -p "$work/bin1"
# shellcheck disable=SC2086
if ! "$CC" $CFLAGS $seed_c -I "$seeddir" -o "$work/bin1/ct" 2>"$work/cc.log"; then
    bad "the seed does not build with $CC"
    sed 's/^/    /' "$work/cc.log" | head -n 8
elif [ -s "$work/cc.log" ]; then
    bad "the seed does not build warning-free"
    sed 's/^/    /' "$work/cc.log" | head -n 8
else
    ok "cc builds the seed warning-free ($nc .c + $nh .h)"
fi
if [ -x "$work/bin1/ct" ]; then
    if "$work/bin1/ct" -v >"$work/version.txt" 2>&1 && grep -Eq 'v[0-9]+\.[0-9]+\.[0-9]+' "$work/version.txt"; then
        ok "the seed binary runs ($(cat "$work/version.txt"))"
    else
        bad "the seed binary does not answer -v" "$(cat "$work/version.txt" 2>/dev/null)"
    fi
else
    bad "the seed produced no binary"
fi

# SH-217: check-seed's byte-identity cannot see a seed whose CTC_VERSION lags
# the source (both sides come from the same emitter). Compare the versions.
seed_ver=$(sed -n 's/^#define CTC_VERSION "\([^"]*\)".*/\1/p' "$seeddir/main.c" | head -n 1)
src_ver=$(sed -n 's/^#define CTC_VERSION "\([^"]*\)".*/\1/p' "$root/selfhost/ct-ast/main.ct" | head -n 1)
if [ -n "$seed_ver" ] && [ "$seed_ver" = "$src_ver" ]; then
    ok "the seed CTC_VERSION ($seed_ver) matches the source"
else
    bad "the seed CTC_VERSION (${seed_ver:-missing}) does not match the source (${src_ver:-missing})"
fi
if [ -x "$work/bin1/ct" ]; then
    seed_bin_ver=$("$work/bin1/ct" -v 2>/dev/null | awk '{print $NF}')
    if [ "v$src_ver" = "$seed_bin_ver" ]; then
        ok "the seed binary reports v$src_ver"
    else
        bad "the seed binary reports ${seed_bin_ver:-nothing}, source says v$src_ver"
    fi
fi
# negative: a seed main.c with a different CTC_VERSION must compare unequal
sed 's/^#define CTC_VERSION "\([^"]*\)".*/#define CTC_VERSION "0.0.0"/' "$seeddir/main.c" >"$work/badver_main.c"
bad_ver=$(sed -n 's/^#define CTC_VERSION "\([^"]*\)".*/\1/p' "$work/badver_main.c" | head -n 1)
if [ -n "$bad_ver" ] && [ "$bad_ver" = "$src_ver" ]; then
    bad "negative: a seed version mismatch was accepted"
else
    ok "negative: a seed version mismatch is rejected"
fi

# ---------------------------------------------------------------------------
# 3./4. round 1 and round 2: the seed rebuilds itself byte for byte
# ---------------------------------------------------------------------------
if [ -x "$work/bin1/ct" ]; then
    mkdir -p "$work/r1"
    if ! rebuild_from "$seeddir" "$work/bin1/ct" "$work/r1"; then
        bad "the seed could not rebuild ct-ast from selfhost/ct-ast/**"
        sed 's/^/    /' "$work/rebuild.log" | head -n 8
    elif compare_seed_tree "$seeddir" "$work/r1" "round 1"; then
        ok "round 1: the seed rebuilds ct-ast byte-identically"
    fi

    mkdir -p "$work/bin2" "$work/r2"
    r1_c=
    if ! r1_list=$(seed_names "$work/r1" .ctcache 2>"$work/r1.err"); then
        bad "round 1 output carries a non-seed entry" "$(tail -n 1 "$work/r1.err")"
    else
        while IFS= read -r n; do
            [ -n "$n" ] || continue
            case $n in
                *.c) r1_c="$r1_c $work/r1/$n" ;;
            esac
        done <<R1_LIST_EOF
$r1_list
R1_LIST_EOF
    fi
    # shellcheck disable=SC2086
    if [ -z "$r1_c" ]; then
        bad "round 1 output holds no .c to build round 2"
    elif ! "$CC" $CFLAGS $r1_c -I "$work/r1" -o "$work/bin2/ct" 2>"$work/cc2.log"; then
        bad "round 1 output does not build with $CC"
        sed 's/^/    /' "$work/cc2.log" | head -n 8
    elif ! rebuild_from "$work/r1" "$work/bin2/ct" "$work/r2"; then
        bad "round 2 could not rebuild ct-ast"
        sed 's/^/    /' "$work/rebuild.log" | head -n 8
    elif compare_seed_tree "$work/r1" "$work/r2" "round 2" .ctcache; then
        ok "round 2: the rebuild is a fixpoint (both rounds byte-identical)"
    fi
fi

# ---------------------------------------------------------------------------
# 5. negative case: one hand-edited byte in a copy of the seed must be red
# ---------------------------------------------------------------------------
# The mutation appends a legal comment to one .c: the copy still compiles, so a
# rejection can only come from the byte comparison -- exactly the hand-edit
# case the gate exists for. This is the gate's own negative fixture; the copy
# never touches bootstrap/.
first_c="$(printf '%s\n' "$seed_list" | grep '\.c$' | head -n 1)"
if [ -z "$first_c" ]; then
    bad "negative case" "no .c to mutate"
else
    cp -R "$seeddir" "$work/mut"
    printf '\n/* hand edit: gate 13 negative case */\n' >>"$work/mut/$first_c"
    mkdir -p "$work/mutbin" "$work/mutr"
    mut_c=
    if mut_list=$(seed_names "$work/mut" 2>"$work/mut.err"); then
        while IFS= read -r n; do
            [ -n "$n" ] || continue
            case $n in
                *.c) mut_c="$mut_c $work/mut/$n" ;;
            esac
        done <<MUT_LIST_EOF
$mut_list
MUT_LIST_EOF
    fi
    mut_red=0
    # shellcheck disable=SC2086
    if [ -z "$mut_c" ]; then
        mut_red=1       # a copy that is no longer a valid seed is still red
    elif "$CC" $CFLAGS $mut_c -I "$work/mut" -o "$work/mutbin/ct" 2>"$work/mutcc.log"; then
        if rebuild_from "$work/mut" "$work/mutbin/ct" "$work/mutr"; then
            # The comparison runs in a subshell so its `bad` calls cannot leak
            # into this gate's own failure count.
            if ( compare_seed_tree "$work/mut" "$work/mutr" "negative case" ) >"$work/neg.log" 2>&1; then
                mut_red=0
            else
                mut_red=1
            fi
        else
            mut_red=1   # a mutation that breaks the rebuild is still red
        fi
    else
        mut_red=1       # a mutation that breaks the build is still red
    fi
    if [ "$mut_red" -eq 1 ]; then
        ok "negative: a hand-edited seed copy is rejected"
    else
        bad "negative: a hand-edited seed copy was accepted (the gate no longer detects hand edits)"
        sed 's/^/    /' "$work/neg.log" | head -n 6
    fi
fi

# ---------------------------------------------------------------------------
# 6. negative cases: a non-regular, hidden or extra seed entry is red
# ---------------------------------------------------------------------------
# SH-157. Each fixture is a tiny valid seed (A.c + A.h + manifest) with one
# injected entry; the clean fixture is the positive control, so a validator
# that refuses everything cannot pass. The fixtures never touch bootstrap/.
neg_root="$work/negseed"
mkdir -p "$neg_root"
make_seed_fixture() { # <name> -> prints the fixture root
    f="$neg_root/$1"
    mkdir -p "$f/bootstrap/ct-ast" || return 1
    printf '/* A.c */\n' >"$f/bootstrap/ct-ast/A.c" || return 1
    printf '/* A.h */\n' >"$f/bootstrap/ct-ast/A.h" || return 1
    : >"$f/bootstrap/MANIFEST.sha256" || return 1
    for h in A.c A.h; do
        printf '%s  bootstrap/ct-ast/%s\n' "$(_seed_sha256 "$f/bootstrap/ct-ast/$h")" "$h" \
            >>"$f/bootstrap/MANIFEST.sha256" || return 1
    done
    printf '%s\n' "$f"
}
expect_refused() { # <label> <fixture-root>
    if seed_verify "$2" bootstrap/ct-ast "$2/bootstrap/MANIFEST.sha256" \
            >"$work/negseed.out" 2>"$work/negseed.err"; then
        bad "negative: $1" "the gate accepted it"
    else
        ok "negative: $1 is refused ($(tail -n 1 "$work/negseed.err"))"
    fi
}

neg_good="$(make_seed_fixture good)" || bad "negative fixtures" "cannot build the clean control"
if [ -n "${neg_good:-}" ]; then
    if seed_verify "$neg_good" bootstrap/ct-ast "$neg_good/bootstrap/MANIFEST.sha256" \
            >/dev/null 2>&1; then
        ok "negative control: the clean fixture is accepted"
    else
        bad "negative control" "the clean fixture was refused"
    fi
fi

printf 'int zz_payload(void) { return 0; }\n' >"$neg_root/payload.c"
make_bad_fixture() { # <name> -> prints the fixture root with one bad entry
    bf="$neg_root/$1"
    make_seed_fixture "$1" >/dev/null || return 1
    case $1 in
        symlink) ln -s "$neg_root/payload.c" "$bf/bootstrap/ct-ast/zz.c" ;;
        fifo) mkfifo "$bf/bootstrap/ct-ast/zz.c" ;;
        dir) mkdir "$bf/bootstrap/ct-ast/zz.c" ;;
        hidden) printf '/* hidden */\n' >"$bf/bootstrap/ct-ast/.zz.c" ;;
        extra) printf 'not seed content\n' >"$bf/bootstrap/ct-ast/notes.txt" ;;
        extra-c) printf '/* extra */\n' >"$bf/bootstrap/ct-ast/zz_extra.c" ;;
    esac || return 1
    printf '%s\n' "$bf"
}
for neg_name in symlink fifo dir hidden extra extra-c; do
    case $neg_name in
        symlink) neg_label="a symbolic link named zz.c" ;;
        fifo) neg_label="a FIFO named zz.c" ;;
        dir) neg_label="a directory named zz.c" ;;
        hidden) neg_label="a hidden file .zz.c" ;;
        extra) neg_label="an extra file notes.txt" ;;
        extra-c) neg_label="an extra file zz_extra.c" ;;
    esac
    if neg_case="$(make_bad_fixture "$neg_name")"; then
        expect_refused "$neg_label" "$neg_case"
    else
        bad "negative: $neg_label" "cannot build the fixture"
    fi
done

echo
if [ "$fail" -eq 0 ]; then
    printf 'check-seed: OK (%d .c + %d .h, two rebuild rounds byte-identical, hand-edit negative red)\n' "$nc" "$nh"
else
    printf 'check-seed: FAIL (%d failure(s))\n' "$fail"
fi
[ "$fail" -eq 0 ]
