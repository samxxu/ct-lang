#!/usr/bin/env bash
# s702_parser_wrappers.sh - S7-02 batch 2 (SH-178): the Parser method face.
#
# `grammar/Parser` carried 33 methods against a <=20 target. 16 of them were
# `ct_parse_*` pass-through wrappers inside a dedicated 88-line `impl Parser`
# block; every call site is a `struct Parser *p = Parser::get()` local that can
# call the target directly. Removing the wrappers takes the face to 17 and
# leaves the type-cap pin (33) strictly above the measured value.
#
# Usage: bash test/gates/s702_parser_wrappers.sh
# Exit: 0 pass, 1 fail.
set -u
root="$(cd -- "$(dirname -- "$0")/../.." && pwd)"
cd "$root" || exit 2
fail=0
bad() { fail=$((fail + 1)); echo "FAIL s702b2: $1" >&2; }
ok() { echo "ok   $1"; }

# 1) no ct_parse_* wrapper may remain on the Parser type.
n=$(grep -c '^    pub .*\bct_parse_[a-z_]*(' selfhost/ct-ast/grammar/Parser.h.ct || true)
if [ "${n:-0}" = "0" ]; then ok "no ct_parse_* wrapper left on Parser"; else bad "$n ct_parse_* wrapper(s) remain"; fi

# 2) no call site may still hop through them.
m=$(grep -rc -- '->ct_parse_' selfhost/ct-ast --include='*.ct' 2>/dev/null | awk -F: '{s+=$2} END{print s+0}')
if [ "${m:-0}" = "0" ]; then ok "no ->ct_parse_* call site left"; else bad "$m ->ct_parse_* call site(s) remain"; fi

# 3) the measured face is at most 20 and the pin is untouched at 33.
line=$(python3 tools/type_cap_report.py --type Parser 2>&1)
v=$(printf '%s\n' "$line" | sed -nE 's/.*methods=([0-9]+).*/\1/p')
if [ -n "$v" ] && [ "$v" -le 20 ]; then ok "Parser methods $v <= 20"; else bad "Parser methods ${v:-?} > 20 ($line)"; fi
if python3 tools/type_cap_report.py --check >/tmp/s702b2-cap.out 2>&1; then
    ok "type-cap --check green"
else
    bad "type-cap --check red: $(head -2 /tmp/s702b2-cap.out | tr '\n' ' ')"
fi

exit "$fail"
