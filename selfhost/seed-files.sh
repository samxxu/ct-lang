#!/bin/sh
#
# seed-files.sh - the one rule for what bootstrap/ct-ast may contain.
#
# D-022 freezes the seed: the C that the shipped ct-ast emits for itself.
# install.sh, check-seed.sh and every in-tree harness build the compiler from
# it, so the seed is the one place where a silent hand edit could change the
# compiler without changing any source. A shell glob is the wrong reader for
# that set: it FOLLOWS a symbolic link, and it HIDES dot files. SH-157 showed
# the consequence: `ln -s .hidden_payload zz.c` left every seeded byte and the
# manifest untouched, but `cc bootstrap/ct-ast/*.c` compiled the link's target.
#
# The rules below are deliberately narrow and fail closed:
#
#   * the seed directory is a real directory, not a symbolic link;
#   * every immediate entry is a regular file. A symbolic link, directory,
#     FIFO, socket or device is refused (CWE-59);
#   * the name is not hidden and is a safe `*.c` / `*.h` name
#     ([A-Za-z_][A-Za-z0-9_.]* before the extension), so an added file cannot
#     ride along and a name cannot break a caller's word splitting;
#   * the manifest lists exactly those files, once, under <dir-rel>, with the
#     matching sha256. A hand edit, an added file or a deleted file is red.
#
# Sourced by selfhost/check-seed.sh and selfhost/seed-ct.sh. install.sh carries
# the same rules inline because it also installs older refs that predate this
# file. The functions have no side effects apart from reading the tree and
# writing diagnostics to stderr; they return 1 on any violation. Internal
# variables carry a per-function prefix because POSIX sh has no `local`: a
# function must never clobber the caller's `root`, `manifest` or loop counter.
#
# Usage:
#   . selfhost/seed-files.sh
#   names=$(seed_names "$dir" ["$skip"])            # validated .c/.h names
#   names=$(seed_verify "$root" bootstrap/ct-ast ["$manifest"])  # + manifest
#
# `$skip` is one exact entry name (e.g. `.ctcache`) that a build-output tree
# may carry and the seed itself may not. Names are printed one per line (the
# last one without a trailing newline) and are only meaningful when the
# function returns 0.

seed_files_err() {
    printf 'seed-files: %s\n' "$*" >&2
}

# seed_name_ok <name>: the name may be seed content. Prints the reason and
# returns 1 otherwise.
seed_name_ok() {
    sno_n=$1
    case $sno_n in
        .*)
            seed_files_err "hidden entry is not seed content: $sno_n"
            return 1
            ;;
    esac
    case $sno_n in
        *.c|*.h) ;;
        *)
            seed_files_err "unexpected entry (only .c and .h are seed content): $sno_n"
            return 1
            ;;
    esac
    sno_stem=${sno_n%.*}
    case $sno_stem in
        ''|*[!A-Za-z0-9_.]*)
            seed_files_err "unsafe seed file name: $sno_n"
            return 1
            ;;
    esac
    case $sno_stem in
        .*|*..*|*.)
            seed_files_err "unsafe seed file name: $sno_n"
            return 1
            ;;
    esac
    return 0
}

# seed_names <dir> [<skip>]: print the validated `*.c` / `*.h` names under
# <dir>. Returns 1 if the directory is a link, or any entry is not a regular
# file, is hidden, or is not a safe .c/.h name.
seed_names() {
    sfn_dir=${1:-}
    sfn_skip=${2:-}
    [ -n "$sfn_dir" ] || { seed_files_err "seed_names: missing directory"; return 1; }
    if [ -L "$sfn_dir" ]; then
        seed_files_err "the seed directory is a symbolic link: $sfn_dir"
        return 1
    fi
    if [ ! -d "$sfn_dir" ]; then
        seed_files_err "the seed directory is missing or not a directory: $sfn_dir"
        return 1
    fi
    sfn_rc=0
    # `find` without -L reports a symbolic link as `-type l`, so anything that
    # is not `-type f` here is refused instead of silently skipped.
    sfn_nonreg=$(find "$sfn_dir" -mindepth 1 -maxdepth 1 ! -type f -print | LC_ALL=C sort) || sfn_rc=1
    if [ -n "$sfn_nonreg" ]; then
        sfn_oldifs=$IFS
        IFS='
'
        for sfn_p in $sfn_nonreg; do
            sfn_n=${sfn_p##*/}
            if [ -n "$sfn_skip" ] && [ "$sfn_n" = "$sfn_skip" ]; then
                continue
            fi
            seed_files_err "non-regular seed entry (symbolic links, directories, FIFOs, sockets and devices are refused): $sfn_p"
            sfn_rc=1
        done
        IFS=$sfn_oldifs
    fi
    sfn_regs=$(find "$sfn_dir" -mindepth 1 -maxdepth 1 -type f -print | LC_ALL=C sort) || sfn_rc=1
    sfn_names=""
    while IFS= read -r sfn_p; do
        [ -n "$sfn_p" ] || continue
        sfn_n=${sfn_p##*/}
        if [ -n "$sfn_skip" ] && [ "$sfn_n" = "$sfn_skip" ]; then
            continue
        fi
        if ! seed_name_ok "$sfn_n"; then
            sfn_rc=1
            continue
        fi
        sfn_names="${sfn_names}${sfn_n}
"
    done <<SEED_NAMES_EOF
$sfn_regs
SEED_NAMES_EOF
    if [ -z "$sfn_names" ]; then
        seed_files_err "no .c/.h files under $sfn_dir"
        sfn_rc=1
    fi
    printf '%s' "$sfn_names"
    return "$sfn_rc"
}

# _seed_sha256 <file>: the digest spelling used by bootstrap/MANIFEST.sha256.
_seed_sha256() {
    if command -v shasum >/dev/null 2>&1; then
        shasum -a 256 "$1" | awk '{print $1}'
    else
        sha256sum "$1" | awk '{print $1}'
    fi
}

# seed_verify <root> <dir-rel> [<manifest>]: validate <root>/<dir-rel> with
# seed_names and check that <manifest> (default bootstrap/MANIFEST.sha256)
# lists exactly those files with matching digests. Prints the validated names;
# returns 1 on any violation.
seed_verify() {
    sfv_root=${1:-}
    sfv_dirrel=${2:-}
    sfv_manifest=${3:-}
    [ -n "$sfv_root" ] && [ -n "$sfv_dirrel" ] || {
        seed_files_err "seed_verify: missing <root> or <dir-rel>"
        return 1
    }
    [ -n "$sfv_manifest" ] || sfv_manifest="$sfv_root/bootstrap/MANIFEST.sha256"
    sfv_rc=0
    sfv_names=$(seed_names "$sfv_root/$sfv_dirrel") || sfv_rc=1
    if [ -L "$sfv_manifest" ]; then
        seed_files_err "the seed manifest is a symbolic link: $sfv_manifest"
        sfv_rc=1
    elif [ ! -f "$sfv_manifest" ]; then
        seed_files_err "the seed manifest is missing: $sfv_manifest"
        sfv_rc=1
    else
        sfv_man_names=""
        while IFS= read -r sfv_line || [ -n "$sfv_line" ]; do
            if [ -z "$sfv_line" ]; then
                seed_files_err "blank line in $sfv_manifest"
                sfv_rc=1
                continue
            fi
            # `<sha256>  <dir-rel>/<name>`; no other field is allowed.
            set -- $sfv_line
            if [ $# -ne 2 ]; then
                seed_files_err "malformed manifest line: $sfv_line"
                sfv_rc=1
                continue
            fi
            sfv_digest=$1
            sfv_path=$2
            case $sfv_digest in
                ''|*[!0-9a-f]*)
                    seed_files_err "manifest digest is not lowercase hexadecimal: $sfv_digest"
                    sfv_rc=1
                    continue
                    ;;
            esac
            if [ ${#sfv_digest} -ne 64 ]; then
                seed_files_err "manifest digest is not 64 characters: $sfv_digest"
                sfv_rc=1
                continue
            fi
            case $sfv_path in
                "$sfv_dirrel"/*) sfv_n=${sfv_path#"$sfv_dirrel"/} ;;
                *)
                    seed_files_err "manifest path is outside $sfv_dirrel/: $sfv_path"
                    sfv_rc=1
                    continue
                    ;;
            esac
            if ! seed_name_ok "$sfv_n"; then
                sfv_rc=1
                continue
            fi
            if [ -L "$sfv_root/$sfv_path" ] || [ ! -f "$sfv_root/$sfv_path" ]; then
                seed_files_err "manifest names a missing or non-regular file: $sfv_path"
                sfv_rc=1
                continue
            fi
            sfv_got=$(_seed_sha256 "$sfv_root/$sfv_path")
            if [ "$sfv_got" != "$sfv_digest" ]; then
                seed_files_err "seed file was edited after freezing: $sfv_path"
                sfv_rc=1
            fi
            sfv_man_names="${sfv_man_names}${sfv_n}
"
        done <"$sfv_manifest"
        sfv_man_sorted=$(printf '%s' "$sfv_man_names" | LC_ALL=C sort)
        sfv_seed_sorted=$(printf '%s' "$sfv_names" | LC_ALL=C sort)
        sfv_dup=$(printf '%s' "$sfv_man_sorted" | uniq -d)
        if [ -n "$sfv_dup" ]; then
            seed_files_err "duplicate manifest entry: $(printf '%s' "$sfv_dup" | tr '\n' ' ')"
            sfv_rc=1
        fi
        if [ "$sfv_man_sorted" != "$sfv_seed_sorted" ]; then
            seed_files_err "the manifest does not list the seed files exactly (manifest and directory disagree)"
            sfv_rc=1
        fi
    fi
    printf '%s' "$sfv_names"
    return "$sfv_rc"
}
