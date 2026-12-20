#!/bin/sh
#
# check_calltemps_elision.sh - REF-4 R4-2 sample: `ast/CallTemps.type.ct` keeps
# seven `pub` definitions and no duplicate `pub` declarations.
#
# The gate is behavioural end to end:
#   1. the source carries no top-level declaration for the seven names
#      (the property R4-2 introduces; red before the change);
#   2. the generated `CallTemps.h` still carries exactly seven prototypes,
#      in the source order, once each;
#   3. the generated `CallTemps.c` carries seven prototypes and seven
#      definitions (not a duplicate set);
#   4. a separate unit that imports only `ast::CallTemps` compiles warning-free
#      against the generated header, links and runs the entry points.
#
# Usage: sh test/ref4/check_calltemps_elision.sh <ct-ast>
# Exit:  0 all checks pass, 1 otherwise.
set -u

ctast=${1:?usage: check_calltemps_elision.sh <ct-ast>}
case "$ctast" in
    /*) ;;
    *) ctast=$(cd "$(dirname "$ctast")" && pwd)/$(basename "$ctast") ;;
esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/ref4ct.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

src="$root/selfhost/ct-ast/ast/CallTemps.type.ct"
fail=0
pass=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { printf 'FAIL calltemps: %s\n' "$1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=$((fail + 1)); }
cc=${CC:-cc}

names="calltemps_nargtemp calltemps_set_nargtemp calltemps_noutconv calltemps_set_noutconv calltemps_argtemp_at calltemps_outconv_at calltemps_reset"

# 1. no top-level declaration in the source --------------------------------
decls=
for n in $names; do
    if grep -qE "^pub[[:space:]].*[[:space:]*]$n[[:space:]]*\(.*\)[[:space:]]*;" "$src"; then
        decls="$decls $n"
    fi
done
if [ -z "$decls" ]; then
    ok "source keeps no duplicate pub declaration (7 definitions only)"
else
    bad "source still declares:$decls"
fi

# 2. build the consumer -----------------------------------------------------
mkdir -p "$work/out"
if "$ctast" build --emit-c -I "$root/selfhost/ct-ast" \
        "$root/test/ref4/calltemps_consumer.ct" -o "$work/out" \
        >"$work/build.log" 2>&1; then
    ok "consumer unit builds against ast::CallTemps"
else
    bad "consumer unit builds" "$(tail -n 5 "$work/build.log" | tr '\n' ' ')"
    printf 'calltemps: FAIL (%d failed, %d passed)\n' "$fail" "$pass" >&2
    exit 1
fi

hdr="$work/out/CallTemps.h"
csrc="$work/out/CallTemps.c"
if [ -f "$hdr" ] && [ -f "$csrc" ]; then
    ok "CallTemps.h and CallTemps.c emitted"
else
    bad "CallTemps.h/.c emitted"
    printf 'calltemps: FAIL (%d failed, %d passed)\n' "$fail" "$pass" >&2
    exit 1
fi

# 3. the generated header: 7 prototypes, once each, in source order ---------
cat >"$work/expected.h" <<'EOF'
int ct_ast_calltemps_nargtemp(void);
void ct_ast_calltemps_set_nargtemp(int);
int ct_ast_calltemps_noutconv(void);
void ct_ast_calltemps_set_noutconv(int);
struct ast_ct_ArgTemp * ct_ast_calltemps_argtemp_at(int);
struct ast_ct_OutConv * ct_ast_calltemps_outconv_at(int);
void ct_ast_calltemps_reset(void);
EOF
grep -E '^(int|void|struct) .*ct_ast_calltemps_' "$hdr" >"$work/got.h" || true
if cmp -s "$work/expected.h" "$work/got.h"; then
    ok "CallTemps.h has the seven prototypes once each, in source order"
else
    bad "CallTemps.h prototypes changed" "$(diff -u "$work/expected.h" "$work/got.h" | head -n 12 | tr '\n' ' ')"
fi
if [ "$(grep -c 'ct_ast_calltemps_' "$hdr")" -eq 7 ]; then
    ok "CallTemps.h carries exactly 7 calltemps lines"
else
    bad "CallTemps.h calltemps line count" "$(grep -c 'ct_ast_calltemps_' "$hdr")"
fi

# 4. the generated source: 7 prototypes + 7 definitions ---------------------
nproto=$(grep -cE '^(int|void|struct) .*ct_ast_calltemps_.*;$' "$csrc")
ndef=$(grep -cE '^(int|void|struct) .*ct_ast_calltemps_[a-z_]+\(.*\) \{' "$csrc")
if [ "$nproto" -eq 7 ] && [ "$ndef" -eq 7 ]; then
    ok "CallTemps.c has 7 prototypes and 7 definitions"
else
    bad "CallTemps.c protocol/definition count" "prototypes=$nproto definitions=$ndef"
fi

# 5. compile warning-free, link and run ------------------------------------
if "$cc" -Wall -Wextra -Werror -std=c99 -I "$work/out" \
        "$work/out/calltemps_consumer.c" "$csrc" "$work/out/ct_runtime.c" \
        -o "$work/out/consumer" >"$work/cc.log" 2>&1; then
    ok "consumer compiles warning-free (-Wall -Wextra -Werror)"
    if "$work/out/consumer"; then
        ok "consumer runs the seven entry points (exit 0)"
    else
        bad "consumer exit status" "rc=$?"
    fi
else
    bad "consumer compiles warning-free" "$(tail -n 6 "$work/cc.log" | tr '\n' ' ')"
fi

if [ "$fail" -eq 0 ]; then
    printf 'calltemps: OK (%d checks)\n' "$pass"
    exit 0
fi
printf 'calltemps: FAIL (%d failed, %d passed)\n' "$fail" "$pass" >&2
exit 1
