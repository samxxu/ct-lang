#!/usr/bin/env python3
"""ct fmt MVP (LANG-69): a conservative, idempotent Ct source normalizer.

The MVP deliberately changes only layout at line ends and EOF so that it is
safe to run over the compiler tree before the full formatter lock:

  * CRLF / CR line endings become LF;
  * trailing spaces and tabs are removed from every line;
  * trailing blank lines are removed and one final LF is written.

Indentation, comments, literals and all token text are preserved.  The
operation is idempotent: formatting a formatted file is byte-identical.

Usage:
  python3 tools/ct_fmt.py FILE...        print formatted source
  python3 tools/ct_fmt.py --write FILE...  format in place
  python3 tools/ct_fmt.py --check FILE...  exit 1 if any file needs formatting
"""
import argparse
import sys


def format_bytes(data: bytes) -> bytes:
    data = data.replace(b"\r\n", b"\n").replace(b"\r", b"\n")
    lines = [line.rstrip(b" \t") for line in data.split(b"\n")]
    while lines and lines[-1] == b"":
        lines.pop()
    if not lines:
        return b""
    return b"\n".join(lines) + b"\n"


def main(argv):
    ap = argparse.ArgumentParser(description="ct fmt MVP (tools-only)")
    mode = ap.add_mutually_exclusive_group()
    mode.add_argument("--write", action="store_true", help="format files in place")
    mode.add_argument("--check", action="store_true",
                      help="exit 1 when a file is not already formatted")
    ap.add_argument("files", nargs="+")
    args = ap.parse_args(argv)

    changed = False
    for path in args.files:
        with open(path, "rb") as f:
            original = f.read()
        formatted = format_bytes(original)
        changed = changed or (formatted != original)
        if args.check:
            continue
        if args.write:
            if formatted != original:
                with open(path, "wb") as f:
                    f.write(formatted)
        else:
            sys.stdout.buffer.write(formatted)
    if args.check and changed:
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
