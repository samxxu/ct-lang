#!/usr/bin/env bash
# M4 / LANG-62: local escape / lifetime diagnostics (D5 boundary).
#
# Pins the M4 acceptance additions on top of the SH-106 / LANG-22 / LANG-46
# probes:
#   - `goto` crossing out of or into a block that holds a recorded `own`
#     binding is a hard error (`a goto cannot cross a block with own`), in
#     compile and in `ct check` alike;
#   - same-block `goto`, a sibling block the jump never enters, and a `= 0`
#     `own` (no AutoDrop recorded) stay clean;
#   - cross-procedure lifetime is explicitly out of scope: a view returned
#     through a helper is not diagnosed (the negative half of the boundary);
#   - the `borrow` / `Handback` contract keeps its own `return` warning.
#
# The warning / error probes for local-owner views and non-immortal stores
# live in p106_str_escape.sh, lang22_str_store.sh and lang46_iface_escape.sh.
#
# Usage: bash test/ast/lang62_lifetime.sh <ct-ast>
set -u
export CT_C_BOUNDARY=allow
CT=${1:?usage: lang62_lifetime.sh <ct-ast>}
case "$CT" in
    /*) ;;
    *) CT=$(cd "$(dirname "$CT")" && pwd)/$(basename "$CT") ;;
esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
export CT_CORE_DIR="$root/lib/core"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lang62.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL lang62: %s\n' "$1" >&2; }

own_header() {
    cat <<'CT'
#include <stdlib.h>

struct P { int n; } use Drop;
impl Drop for P { void drop() {} }
CT
}

# emit_fixture <name> <body-file>: write one fixture into $tmp/<name>.ct
write_fixture() {
    local name=$1
    shift
    printf '%s\n' "$@" >"$tmp/$name.ct"
}

# expect_reject <name> <message>: compile and check both refuse the fixture.
expect_reject() {
    local name=$1 msg=$2 rc
    "$CT" "$tmp/$name.ct" -o "$tmp/$name.c" >"$tmp/$name.cmp" 2>&1
    rc=$?
    if [ "$rc" -ne 0 ] && grep -Fq "$msg" "$tmp/$name.cmp"; then
        ok "$name: compile rejects ($msg)"
    else
        bad "$name: compile (exit $rc): $(head -2 "$tmp/$name.cmp")"
    fi
    "$CT" check "$tmp/$name.ct" >"$tmp/$name.chk" 2>&1
    rc=$?
    if [ "$rc" -ne 0 ] && grep -Fq "$msg" "$tmp/$name.chk"; then
        ok "$name: ct check rejects"
    else
        bad "$name: ct check (exit $rc): $(head -2 "$tmp/$name.chk")"
    fi
}

# expect_clean <name>: compile and check succeed with no diagnostic output.
expect_clean() {
    local name=$1 rc
    "$CT" "$tmp/$name.ct" -o "$tmp/$name.c" >"$tmp/$name.cmp" 2>&1
    rc=$?
    if [ "$rc" -eq 0 ] && [ ! -s "$tmp/$name.cmp" ]; then
        ok "$name: compile is silent"
    else
        bad "$name: compile (exit $rc): $(head -2 "$tmp/$name.cmp")"
    fi
    "$CT" check "$tmp/$name.ct" >"$tmp/$name.chk" 2>&1
    rc=$?
    if [ "$rc" -eq 0 ] && [ ! -s "$tmp/$name.chk" ]; then
        ok "$name: ct check is silent"
    else
        bad "$name: ct check (exit $rc): $(head -2 "$tmp/$name.chk")"
    fi
}

# --- negatives: a goto crosses a block that holds `own` --------------------
write_fixture goto_own_out "$(own_header)" '
int main(void)
{
    int c = 1;
    {
        own P *p = malloc(sizeof(struct P));
        if (c) goto out;
    }
out:
    return 0;
}'
expect_reject goto_own_out "a goto cannot cross a block with own"

write_fixture goto_own_in "$(own_header)" '
int main(void)
{
    int c = 1;
    if (c) goto inside;
    {
        own P *p = malloc(sizeof(struct P));
inside:
        p->n = 1;
    }
    return 0;
}'
expect_reject goto_own_in "a goto cannot cross a block with own"

write_fixture goto_own_nested "$(own_header)" '
int main(void)
{
    int c = 1;
    {
        int k = 0;
        {
            own P *p = malloc(sizeof(struct P));
            p->n = k;
            if (c) goto out;
        }
    }
out:
    return 0;
}'
expect_reject goto_own_nested "a goto cannot cross a block with own"

# --- positives: the jump never crosses the `own` block ---------------------
write_fixture goto_own_same "$(own_header)" '
int main(void)
{
    own P *p = malloc(sizeof(struct P));
    int i = 0;
again:
    i = i + 1;
    if (i < 2) goto again;
    return p->n;
}'
expect_clean goto_own_same

write_fixture goto_own_sibling "$(own_header)" '
int main(void)
{
    int c = 1;
    if (c) goto out;
    {
        own P *p = malloc(sizeof(struct P));
    }
out:
    return 0;
}'
expect_clean goto_own_sibling

write_fixture goto_own_zero "$(own_header)" '
int main(void)
{
    int c = 1;
    {
        own P *p = 0;
        if (c) goto out;
    }
out:
    return 0;
}'
expect_clean goto_own_zero

# --- cross-procedure is explicitly not diagnosed ---------------------------
write_fixture xproc_helper '
Str passthrough(Str v)
{
    return v;
}

Str leak_through_helper(void)
{
    String a = "hello";
    String s = a.to_string();
    return passthrough(s.as_str());
}

int main(void)
{
    Str r = leak_through_helper();
    return r.len;
}'
expect_clean xproc_helper

# --- borrow / Handback keeps its return warning ----------------------------
write_fixture borrow_return '
struct Conn { int fd; int in_use; } use Handback;
impl Handback for Conn { void handback() { self->in_use = 0; } }
static struct Conn g_conn;
struct Conn *take(void)
{
    g_conn.fd = 1;
    g_conn.in_use = 1;
    return &g_conn;
}
struct Conn *leak_borrow(void)
{
    borrow struct Conn *c = take();
    return c;
}
int main(void)
{
    struct Conn *p = leak_borrow();
    return p == 0;
}'
"$CT" "$tmp/borrow_return.ct" -o "$tmp/borrow_return.c" >"$tmp/borrow_return.cmp" 2>&1
rc=$?
if [ "$rc" -eq 0 ] && grep -Fq "a borrowed pointer escapes through 'return'" "$tmp/borrow_return.cmp"; then
    ok "borrow_return: borrow escape warning preserved"
else
    bad "borrow_return: compile (exit $rc): $(head -2 "$tmp/borrow_return.cmp")"
fi

printf 'lang62_lifetime: %d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
