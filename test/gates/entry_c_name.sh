#!/usr/bin/env bash
# entry_c_name.sh - REQ-HW-026: the emitted-C entry symbol contract.
#
# The freestanding startup layer (stack stub, linker script, elf2image) is
# standard-C territory: it references the user program through the plain C
# symbol `main`, so the compiler must never rename, alias, prefix or privatise
# the entry. The emitter's rename rule (lw_export_c_name) passes `main`
# through verbatim -- this gate pins that behavior so it cannot drift.
#
# Green = the emitted C defines `int main(void)` verbatim: no `ct_main`,
# no `static`, no macro alias. Positive control = a non-entry user function
# IS renamed (`ct_helper`), proving the rename engine ran and the green is
# not vacuous. Red injection (E8-5 style) = the same assertions must reject a
# doctored output whose entry was renamed, proving the gate can go red.
#
# Usage: bash test/gates/entry_c_name.sh <ct-ast-binary>
# Exit: 0 pass, 1 fail, 2 usage error.
set -u
fail=0
ok()  { echo "ok   $1"; }
bad() { fail=$((fail + 1)); echo "FAIL entry-c-name: $1" >&2; }

ct="${1:-}"
if [ -z "$ct" ] || [ ! -x "$ct" ]; then
    echo "usage: $0 <ct-ast-binary>" >&2
    exit 2
fi

work=$(mktemp -d "${TMPDIR:-/tmp}/entry-name.XXXXXX")
trap 'rm -rf "$work"' EXIT HUP INT TERM

# The entry fixture: a standard-C main plus one non-entry function whose
# renaming proves the detector exercises the live rename rule.
cat > "$work/fixture.ct" <<'EOF'
int helper(void);
pub int main(void)
{
    int n = helper();
    return n;
}
int helper(void)
{
    return 1;
}
EOF

out="$work/fixture.c"
if ! "$ct" "$work/fixture.ct" -o "$out" >"$work/ct.out" 2>"$work/ct.err"; then
    bad "the compiler refused the entry fixture"
    sed 's/^/    /' "$work/ct.err" | head -5
    exit 1
fi

# --- REQ-HW-025 assertions -------------------------------------------------

if grep -q '^int main(void) {$' "$out"; then
    ok "main is defined verbatim: int main(void)"
else
    bad "main is not defined verbatim in the emitted C"
fi

if grep -q 'ct_main' "$out"; then
    bad "the emitted C renamed the entry (ct_main present)"
else
    ok "no ct_main rename in the emitted C"
fi

if grep -E 'static[^{]*\bmain\b' "$out" >/dev/null; then
    bad "the entry was emitted static"
else
    ok "main is not static"
fi

if grep -q '#define main' "$out"; then
    bad "the entry was aliased through a macro"
else
    ok "main is not macro-aliased"
fi

# --- positive control: the rename engine must be alive ----------------------

if grep -q 'ct_helper' "$out"; then
    ok "positive control: helper is renamed ct_helper (rename engine ran)"
else
    bad "positive control failed: the rename engine did not run (green would be vacuous)"
fi

# --- red injection: the assertions must be able to go red -------------------

sed 's/^int main(void) {/int ct_main(void) {/' "$out" > "$work/doctored.c"
red=0
grep -q '^int main(void) {$' "$work/doctored.c" || red=1
grep -q 'ct_main' "$work/doctored.c" && red=1
if [ "$red" -eq 1 ]; then
    ok "red injection: a renamed main is rejected by the assertions"
else
    bad "red injection: the assertions accepted a renamed main (gate cannot go red)"
fi

if [ "$fail" -eq 0 ]; then
    echo "entry-c-name: OK (REQ-HW-026)"
fi
exit "$fail"
