#!/bin/sh
# tools/githooks/install.sh - point this clone at the tracked hooks (D-44).
#
# `core.hooksPath` is local configuration, so it cannot be committed; this
# script is the reproducible way to set it. It only ever writes the git config
# of the current clone.
#
# Usage: bash tools/githooks/install.sh [--uninstall]
set -u

root=$(git rev-parse --show-toplevel 2>/dev/null) || {
    echo "install: not inside a git working tree" >&2
    exit 1
}
cd "$root" || exit 1

case "${1:-}" in
    --uninstall)
        git config --unset core.hooksPath 2>/dev/null || true
        echo "install: core.hooksPath cleared"
        exit 0 ;;
    "")
        ;;
    *)
        echo "usage: bash tools/githooks/install.sh [--uninstall]" >&2
        exit 2 ;;
esac

chmod +x tools/githooks/pre-push 2>/dev/null || true
git config core.hooksPath tools/githooks
echo "install: core.hooksPath = $(git config --get core.hooksPath)"
echo "install: pre-push runs 'tools/linux-verify.sh --quick' (dash wrapper probe)"
echo "install: bypass one push with 'git push --no-verify'"
