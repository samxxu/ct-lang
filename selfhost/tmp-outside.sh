#!/bin/sh
# SH-181: refuse a TMPDIR / CT_SHORT_TMP that lives inside the repository.
#
# test/c-boundary-wrap.sh treats every path under the repo as corpus, so a temp
# root inside the repo turns the probes' generated `.ct` files into strict
# corpus files. Their historical C helpers (`ct_str_stdout`, `malloc`, a
# prototype-only extern) are then rejected and check-ast reports six false
# reds. Check the temp roots before any build and fail with a usage error
# instead of blaming the compiler.
#
# Usage: sh selfhost/tmp-outside.sh <repo-root> <var-name> <value>
# Exit: 0 outside or unset; 2 inside the repo or not a directory.

set -u

root=${1:?usage: tmp-outside.sh <repo-root> <var-name> <value>}
name=${2:?usage: tmp-outside.sh <repo-root> <var-name> <value>}
value=${3:-}

[ -n "$value" ] || exit 0
case $value in
    /*) ;;
    *) value=$PWD/$value ;;
esac
if [ ! -d "$value" ]; then
    echo "check-ast: $name does not exist: $value" >&2
    exit 2
fi
real=$(cd "$value" && pwd -P) || exit 2
root_real=$(cd "$root" && pwd -P) || exit 2
case $real in
    "$root_real" | "$root_real"/*)
        echo "check-ast: $name is inside the repository: $real" >&2
        echo "  put it outside (e.g. /tmp/ctast): the C-boundary wrapper would" >&2
        echo "  treat the temp fixtures as repo corpus and report false reds." >&2
        exit 2
        ;;
esac
exit 0
