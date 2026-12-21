#!/usr/bin/env bash
# CI-21: the secret scan must cover every tracked non-binary text file.
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
work=$(mktemp -d "${TMPDIR:-/tmp}/ci21.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL ci21: %s\n' "$1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; }

fake_ghp() { printf 'ghp_%s\n' "$(printf 'A%.0s' $(seq 1 36))"; }

mk() { # <name> <relative path> -> a git repo with one planted secret
    d="$work/$1"
    mkdir -p "$d/$(dirname "$2")"
    cd "$d" || exit 1
    git init -q . && git config user.email a@b && git config user.name a
    fake_ghp >"$d/$2"
    git add -A && git commit -qm x
    cd "$root" || exit 1
}
declare -a cases=(
    "env:.env"
    "pem:certs/server.pem"
    "key:keys/id_rsa.key"
    "pkg:vendor/pkg/ct.pkg"
    "nocase:notes/README"
)
for spec in "${cases[@]}"; do
    name=${spec%%:*}
    rel=${spec#*:}
    mk "$name" "$rel"
    if python3 tools/gates/secret_scan.py "$work/$name" >"$work/$name.log" 2>&1; then
        bad "a planted token in $rel is found" "0 hits"
    else
        ok "a planted token in $rel is found"
    fi
done

# 2. a genuinely large text file is reported, not silently skipped
big="$work/big"
mkdir -p "$big"
cd "$big" || exit 1
git init -q . && git config user.email a@b && git config user.name a
python3 - "$big/huge.txt" <<'PY'
import sys
with open(sys.argv[1], "w") as f:
    f.write("x" * (3 * 1024 * 1024))
    f.write("\nghp_" + "A" * 36 + "\n")
PY
git add -A && git commit -qm x
cd "$root" || exit 1
out=$(python3 tools/gates/secret_scan.py "$big" 2>&1)
if printf '%s' "$out" | grep -q "ghp\|github-token"; then
    ok "an oversized text file is still scanned"
elif printf '%s' "$out" | grep -qi "too large\|skipped\|oversized"; then
    ok "an oversized text file is reported"
else
    bad "an oversized text file is still scanned or reported" "$(printf '%s' "$out" | head -n 2 | tr '\n' ' ')"
fi

# 3. clean text does not trip the scan
clean="$work/clean"
mkdir -p "$clean/docs"
cd "$clean" || exit 1
git init -q . && git config user.email a@b && git config user.name a
mkdir -p pkg
printf 'name = ok\npublisher = ct\nversion = 0.1.0\nns-root = .\n' > pkg/ct.pkg
printf 'just documentation, no keys here\n' > docs/a.md
git add -A && git commit -qm x
cd "$root" || exit 1
if python3 tools/gates/secret_scan.py "$clean" >"$work/clean.log" 2>&1; then
    ok "clean text has no hits"
else
    bad "clean text has no hits" "$(head -n 2 "$work/clean.log" | tr '\n' ' ')"
fi

echo "ci21: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
