#!/usr/bin/env bash
# SH-197: package-manager hardening structural probes.
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
fail=0
need() { # file pattern label
    if grep -qF "$2" "$1"; then :; else echo "FAIL sh197: $3 missing in $1" >&2; fail=1; fi
}
need selfhost/ct-ast/pkg/PkgMeta.type.ct 'IndexModelNs::index_name_ok(tok[2])' 'publisher whitelist'
need selfhost/ct-ast/pkg/PkgInstall.type.ct 'mkstemp(c->out)' 'unique out temp'
need selfhost/ct-ast/pkg/PkgInstall.type.ct 'mkstemp(self->err_path)' 'unique err temp'
need selfhost/ct-ast/pkg/PkgInstall.type.ct 'git -C %s checkout --quiet --detach %s --' 'checkout separator'
need selfhost/ct-ast/pkg/PkgInstall.type.ct 'if (PkgGitNs::pkgo_git_run(self_arena, self->err_path, cmd, NULL)' 'reset return check'
need selfhost/ct-ast/pkg/PkgGit.type.ct 'mkstemp(out)' 'unique tags temp'
need selfhost/ct-ast/source/Sh.h.ct 'O_NOFOLLOW' 'product_open nofollow'
need selfhost/ct-ast/source/Sh.h.ct 'fdopen(fd, mode)' 'product_open fdopen'
[ "$fail" -eq 0 ] && echo "ok   sh197 four hardening items present"
exit "$fail"
