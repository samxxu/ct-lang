#!/usr/bin/env bash
# tools/linux-verify.sh - reproduce the Linux CI dialect locally (D-44/D-45).
#
# The three CI reds of 2026-12-11..12-18 each had the same shape: the gate was
# green on macOS and red on the ubuntu runners, because the local shell /
# compiler / checkout path differs from the runner's:
#
#   * check-warnings: GCC-only warnings (-Wformat-truncation,
#     -Wimplicit-fallthrough) that Apple clang never prints;
#   * the C-boundary wrapper: `exec -a` is a bash builtin, and Ubuntu's
#     /bin/sh is dash while macOS's is bash;
#   * goldens: an absolute `#line` path is pinned at the checkout path, so a
#     different clone directory changes the bytes.
#
# `selfhost/check-all.sh` is the local authority and stays macOS-first; this
# script is the missing complement. It runs the two dialect-sensitive suites
# inside the same images the runners use, so "green locally" and "green in CI"
# stop being two different claims.
#
# Usage:
#   bash tools/linux-verify.sh [--quick] [--gcc-image IMG] [--ubuntu-image IMG]
#
#   --quick   run the dash wrapper probe only (one container, ~10s); the full
#             default also runs check-warnings under GCC 12 (~10 min).
#
# Exit: 0 both dialects agree with the runner, 1 a red, 2 no container runtime.
set -u

root="$(cd -- "$(dirname -- "$0")/.." && pwd)"
cd "$root" || exit 1

gcc_image="${GCC_IMAGE:-ct/gcc12-slim:12}"      # D-125 §2：debian:12-slim+gcc-12，与 gcc:12 逐位等价（774 ok 实测）
ubuntu_image="${UBUNTU_IMAGE:-debian:12-slim}"  # D-127 Debian-first：/bin/sh 同为 dash，方言等价；本地 Ubuntu 镜像退役
quick=0
while [ $# -gt 0 ]; do
    case "$1" in
        --quick) quick=1 ;;
        --gcc-image) gcc_image=${2:?--gcc-image needs a value}; shift ;;
        --ubuntu-image) ubuntu_image=${2:?--ubuntu-image needs a value}; shift ;;
        -h|--help) sed -n '2,30p' "$0"; exit 0 ;;
        *) echo "linux-verify: unknown argument: $1" >&2; exit 2 ;;
    esac
    shift
done

if command -v podman >/dev/null 2>&1; then
    rt=podman
elif command -v docker >/dev/null 2>&1; then
    rt=docker
else
    echo "linux-verify: FAIL: no container runtime (podman or docker) on PATH" >&2
    echo "  install one, or run the suites by hand on a Linux host." >&2
    exit 2
fi

work="$(mktemp -d "${TMPDIR:-/tmp}/ctlinux.XXXXXX")" || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL %s\n' "$1" >&2; }

# The images are amd64 on an arm64 host (and the reverse); the platform note
# podman prints on every run is noise, not a finding.
run_in() { # run_in <image> <shell command...>
    img=$1
    shift
    "$rt" run --rm -v "$root":/src -w /src "$img" "$@" 2>"$work/rt.err"
}

echo "== linux-verify: runner dialect =="
echo "runtime: $rt   gcc image: $gcc_image   ubuntu image: $ubuntu_image"

# --- 1. dash: the C-boundary wrapper must survive a non-bash /bin/sh --------
# CI-26. The wrapper re-execs itself under bash; the probe proves it here.
if out=$(run_in "$ubuntu_image" sh -c '
        set -e
        test "$(readlink /bin/sh)" = dash || { echo "skip: /bin/sh is not dash"; exit 77; }
        TMPDIR=/tmp CT_C_BOUNDARY=1 sh test/c-boundary-wrap.sh /bin/true test/ast/28_switch/prog.ct
    '); then
    ok "c-boundary wrapper survives /bin/sh=dash ($ubuntu_image)"
elif printf '%s' "${out:-}" | grep -q '^skip:'; then
    echo "skip dash probe: $ubuntu_image /bin/sh is not dash"
else
    bad "c-boundary wrapper fails under dash" "$(tail -n 3 "$work/rt.err" 2>/dev/null | tr '\n' ' ')"
fi

if [ "$quick" -eq 1 ]; then
    echo
    echo "linux-verify: --quick, skipped the GCC check-warnings suite"
else
    # --- 2. GCC: the generated-C warning gate, on the compiler CI uses ------
    # CI-25. Two fixtures warned under GCC only; the gate must be empty here.
    if out=$(run_in "$gcc_image" bash -c 'CC=gcc bash selfhost/check-warnings.sh'); then
        tail="$(printf '%s' "$out" | tail -n 1)"
        case "$tail" in
            *", 0 failed") ok "check-warnings under GCC ($gcc_image): $tail" ;;
            *) bad "check-warnings reported no clean total: $tail" ;;
        esac
    else
        bad "check-warnings is red under GCC" \
            "$(printf '%s' "$out" | grep -E '^  FAIL' | head -n 3 | tr '\n' ' ')"
    fi
fi

echo
if [ "$fail" -eq 0 ]; then
    echo "linux-verify: OK ($pass check(s)); the runner dialect agrees with the local tree"
    exit 0
fi
echo "linux-verify: FAIL ($pass passed, $fail failed)" >&2
exit 1
