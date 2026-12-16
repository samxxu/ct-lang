#!/usr/bin/env bash
# doc118_pin_table.sh - DOC-118: the AGENTS.md pin table must agree with the spec
# block header, and g9 must judge it.
#
# `g9` (tools/gates/spec_pin.py) reads the generated block header and compares
# its sha256 with the master spec / in-repo copy, but it never reads the pin
# table above the block. A stale pin table therefore passes silently (DOC-118).
#
# Usage: bash test/gates/doc118_pin_table.sh [repo-root]
# Exit: 0 pass, 1 fail.
set -u
root="${1:-$(cd -- "$(dirname -- "$0")/../.." && pwd)}"
cd "$root" || exit 2
fail=0
ok()  { echo "ok   $1"; }
bad() { fail=$((fail + 1)); echo "FAIL doc118: $1" >&2; }

pin_of() {  # pin_of <file> <spec-version|spec-sha256>
    awk -v k="\`$2\`" '$0 ~ /^> \| / { n = split($0, a, "|"); for (i = 1; i <= n; i++) if (a[i] ~ k) { gsub(/^ +| +$/, "", a[i+1]); gsub(/`/, "", a[i+1]); print a[i+1]; exit } }' "$1"
}
block_of() {  # block_of <file> <1=version, 2=sha>
    sed -n 's/^<!-- spec:begin version=\([^ ]*\) sha256=\([0-9a-f]*\) -->$/\1 \2/p' "$1" | head -1 | cut -d' ' -f"$2"
}

# 1) the real tree: pin table == block header.
bv=$(block_of AGENTS.md 1); bs=$(block_of AGENTS.md 2)
pv=$(pin_of AGENTS.md spec-version); ps=$(pin_of AGENTS.md spec-sha256)
if [ -n "$bv" ] && [ "$pv" = "$bv" ]; then ok "pin table spec-version $pv == block header"; else bad "pin table spec-version '$pv' != block header '$bv'"; fi
if [ -n "$bs" ] && [ "$ps" = "$bs" ]; then ok "pin table spec-sha256 matches block header"; else bad "pin table spec-sha256 '$ps' != block header '$bs'"; fi

# 2) g9 is green on the real tree.
if python3 tools/gates/spec_pin.py "$root" >/tmp/doc118.out 2>&1; then ok "g9 green"; else bad "g9 red: $(head -1 /tmp/doc118.out)"; fi

stage() {
    rm -rf "$1"; mkdir -p "$1"
    cp AGENTS.md "$1/AGENTS.md" || return 1
    cp -R docs "$1/docs" || return 1
}

# 3) NEGATIVE: a stale pin-table version must turn g9 red.
work=$(mktemp -d "${TMPDIR:-/tmp}/doc118.XXXXXX")
trap 'rm -rf "$work"' EXIT HUP INT TERM
stage "$work/a" || { bad "cannot stage fixture A"; exit 1; }
awk '/^> \| `spec-version`/{print "> | `spec-version` | `0.0.1` |"; next} {print}' "$work/a/AGENTS.md" >"$work/a/AGENTS.md.new" && mv "$work/a/AGENTS.md.new" "$work/a/AGENTS.md"
if python3 tools/gates/spec_pin.py "$work/a" >"$work/a/out" 2>&1; then
    bad "a stale pin-table version still passed g9 (DOC-118 blind spot)"
elif grep -q "pin table" "$work/a/out"; then
    ok "a stale pin-table version turns g9 red"
else
    bad "g9 refused for the wrong reason: $(head -1 "$work/a/out")"
fi

# 4) NEGATIVE: a stale pin-table sha must also turn g9 red.
stage "$work/b" || { bad "cannot stage fixture B"; exit 1; }
awk '/^> \| `spec-sha256`/{print "> | `spec-sha256` | `deadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeef` |"; next} {print}' "$work/b/AGENTS.md" >"$work/b/AGENTS.md.new" && mv "$work/b/AGENTS.md.new" "$work/b/AGENTS.md"
if python3 tools/gates/spec_pin.py "$work/b" >"$work/b/out" 2>&1; then
    bad "a stale pin-table sha still passed g9"
elif grep -q "pin table" "$work/b/out"; then
    ok "a stale pin-table sha turns g9 red"
else
    bad "g9 refused for the wrong reason: $(head -1 "$work/b/out")"
fi

if [ "$fail" -eq 0 ]; then echo "doc118_pin_table: OK"; exit 0; fi
echo "doc118_pin_table: $fail failure(s)" >&2
exit 1
