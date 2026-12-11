#!/bin/sh
# SEC-11 end-to-end attempt: can an option-shaped git URL reach `git clone`
# as an argument (`--upload-pack=sh -c "touch SENTINEL"`) and run a command?
#
# This is the real-git counterpart of the fake-git probe in run.sh: a real
# `git` binary sits on PATH, its argv is recorded, and a local bare repository
# stands in for the remote so the attempt needs no network.
#
# Exit 0: the injection was NOT proven (no sentinel, no `--upload-pack` in any
#         git argv, or the URL was refused before git ran).
# Exit 1: the injection was proven (sentinel created or the option reached
#         git's argv) - the caller must upgrade SEC-11 to S2.
#
# usage: sh test/security/sec11-real-git.sh /path/to/ct
set -eu
ct=$1
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT

git_real=$(command -v git) || { echo "sec11: no git on PATH"; exit 0; }
mkdir -p "$d/home" "$d/proj" "$d/bin"
"$git_real" init -q --bare "$d/remote.git"

# A recording shim, so the assertion can look at what git was actually given.
cat >"$d/bin/git" <<EOF
#!/bin/sh
printf '%s\n' "\$*" >>"$d/git.log"
exec "$git_real" "\$@"
EOF
chmod +x "$d/bin/git"

dig="sha256v2:$(awk 'BEGIN { for (i = 0; i < 64; i++) printf "a" }')"
printf 'hello 1.0.0 ct --upload-pack=sh -c "touch %s/sentinel" v1.0.0 %s\n' \
    "$d" "$dig" >"$d/idx"
printf 'name = demo\nversion = 0.1.0\n' >"$d/proj/ct.pkg"

: >"$d/git.log"
set +e
( cd "$d/proj" && PATH="$d/bin:$PATH" HOME="$d/home" CT_HOME="$d/home" \
    "$ct" get --index "$d/idx" ct/hello ) >"$d/get.log" 2>&1
rc=$?
set -e

if [ -e "$d/sentinel" ]; then
    echo "sec11: PROVEN - the payload ran (sentinel created)"
    exit 1
fi
if grep -q 'upload-pack' "$d/git.log" 2>/dev/null; then
    echo "sec11: PROVEN - an option-shaped URL reached git's argv"
    sed -n '1,3p' "$d/git.log"
    exit 1
fi
echo "sec11: NOT PROVEN - the option-shaped URL never reached git (get rc=$rc)"
exit 0
