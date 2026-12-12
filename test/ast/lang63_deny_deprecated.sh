#!/bin/sh
# LANG-63: the `--deny-deprecated` mechanism.
#
# Contract (docs/planning/lang63-implementation.md):
#   - `ct build` / `ct compile` default: deprecated is a warning, rc=0;
#   - the same command with `--deny-deprecated`: error, rc=1;
#   - the deny form prints `error: deprecated:` and carries the stable
#     diagnostic code W-DEPRECATED under `--diag-codes`; the default warning
#     text and code stay unchanged;
#   - `ct check` keeps its existing severity and does not accept the flag;
#   - ordinary warnings and the C ABI do not change.
#
# This needs a source-built compiler (the frozen seed predates the flag).
# `selfhost/check-ast.sh` runs it against the fixpoint rebuild `ct-ast-round2`.
#
# Usage: sh test/ast/lang63_deny_deprecated.sh <ct-ast>
set -u
ctast=${1:?usage: lang63_deny_deprecated.sh <ct-ast>}
case "$ctast" in
    /*) ;;
    *) ctast=$(cd "$(dirname "$ctast")" && pwd)/$(basename "$ctast") ;;
esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/lang63.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL lang63: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

cat >"$work/old.ct" <<'EOF'
int total(int xs[], int n) { return n; }
int main(void) { return total(0, 0); }
EOF
cat >"$work/new.ct" <<'EOF'
int total(int[] xs) { return 0; }
int main(void) { int a[2]; a[0] = 0; a[1] = 0; return total(a); }
EOF
cat >"$work/leak.ct" <<'EOF'
#include <stdlib.h>
struct S { int n; };
int main(void) { S *p = malloc(sizeof(struct S)); return 0; }
EOF

# run <name> <expected-rc> <command...>; leaves output in $work/<name>.log
run() {
    name=$1
    want=$2
    shift 2
    ( cd "$work" && "$@" ) >"$work/$name.log" 2>&1
    rc=$?
    if [ "$rc" -ne "$want" ]; then
        bad "$name rc" "got $rc, want $want: $(sed -n '1,3p' "$work/$name.log")"
        return 1
    fi
    return 0
}
has() { grep -Fq -- "$2" "$work/$1.log"; }

# 1. default build: warning, rc=0, fixed prefix.
if run default-build 0 "$ctast" build old.ct -o old.bin; then
    if has default-build "warning: 'T a[]' is deprecated"; then
        ok "build default keeps the existing warning, rc=0"
    else
        bad "build default warning" "$(sed -n '1,2p' "$work/default-build.log")"
    fi
fi

# 2. the flag: error, rc=1.
if run deny-build 1 "$ctast" build --deny-deprecated old.ct -o old-deny.bin; then
    if has deny-build "error: deprecated: 'T a[]' is deprecated"; then
        ok "build --deny-deprecated turns it into an error"
    else
        bad "deny build prefix" "$(sed -n '1,2p' "$work/deny-build.log")"
    fi
fi

# 3. compile is the second host; the bare form shares parse_head.
if run deny-compile 1 "$ctast" compile --deny-deprecated old.ct -o old-deny.c; then
    if has deny-compile "error: deprecated:"; then
        ok "compile --deny-deprecated turns it into an error"
    else
        bad "deny compile prefix" "$(sed -n '1,2p' "$work/deny-compile.log")"
    fi
fi

# 4. --check-level is not the deprecation knob: it must not escalate.
if run check-level 0 "$ctast" build --check-level=error old.ct -o old-cl.bin; then
    if has check-level "warning: 'T a[]' is deprecated" && ! has check-level "error:"; then
        ok "--check-level=error does not change deprecation severity"
    else
        bad "check-level severity" "$(sed -n '1,2p' "$work/check-level.log")"
    fi
fi

# 5. new spellings are clean.
if run new-build 0 "$ctast" build new.ct -o new.bin; then
    if has new-build "deprecated:"; then
        bad "new spelling" "$(sed -n '1,3p' "$work/new-build.log")"
    else
        ok "T[] / T a[N] emit no deprecation"
    fi
fi

# 6. ct check keeps its existing severity and text (no deny prefix).
if run check-default 1 "$ctast" check old.ct; then
    if has check-default "error: 'T a[]' is deprecated" && ! has check-default "deprecated: 'T a[]'"; then
        ok "ct check keeps its existing error severity and text"
    else
        bad "check severity" "$(sed -n '1,2p' "$work/check-default.log")"
    fi
fi

# 7. ct check must reject the flag rather than silently accept or ignore it.
if run check-flag 1 "$ctast" check --deny-deprecated old.ct; then
    if has check-flag "--deny-deprecated is only valid with 'ct build' or 'ct compile'"; then
        ok "ct check rejects --deny-deprecated"
    else
        bad "check flag rejection" "$(sed -n '1,2p' "$work/check-flag.log")"
    fi
fi

# 8. stable diagnostic code on the denied form. The default kind-9 warning
# keeps its existing W-MEM-004 code; only kind 17 is W-DEPRECATED.
if run codes-warn 0 "$ctast" build --diag-codes old.ct -o old-codes.bin; then
    if has codes-warn "[W-MEM-004]" && ! has codes-warn "[W-DEPRECATED]"; then
        ok "default warning keeps its existing code"
    else
        bad "warning code" "$(sed -n '1,2p' "$work/codes-warn.log")"
    fi
fi
if run codes-deny 1 "$ctast" build --diag-codes --deny-deprecated old.ct -o old-codes-deny.bin; then
    if has codes-deny "[W-DEPRECATED]"; then
        ok "the denied form carries W-DEPRECATED"
    else
        bad "denied code" "$(sed -n '1,2p' "$work/codes-deny.log")"
    fi
fi

# 9. an ordinary warning is not escalated by the new flag.
if run ordinary-warn 0 "$ctast" build --deny-deprecated leak.ct -o leak.bin; then
    if has ordinary-warn "warning: potential leak" \
        && ! has ordinary-warn "error: potential leak"; then
        ok "--deny-deprecated leaves ordinary warnings alone"
    else
        bad "ordinary warning" "$(sed -n '1,2p' "$work/ordinary-warn.log")"
    fi
fi

# 10. JSON carries the same deny record.
if run json 1 "$ctast" build --diagnostics=json --deny-deprecated old.ct -o old-json.bin; then
    if has json '"type":"deprecated"' && has json '"code":"W-DEPRECATED"' \
        && has json '"severity":"error"'; then
        ok "deny JSON carries type=deprecated, code=W-DEPRECATED, severity=error"
    else
        bad "JSON record" "$(sed -n '1,2p' "$work/json.log")"
    fi
fi

# 11. the flag with no deprecation is a clean success.
if run deny-clean 0 "$ctast" build --deny-deprecated new.ct -o new-deny.bin; then
    ok "--deny-deprecated with no deprecation is rc=0"
fi

exit $fail
