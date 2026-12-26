#!/usr/bin/env python3
"""SH-194/SH-195 hybrid: libc direct-call ratchet + D2 site exceptions (Mode 3).

This is a hybrid gate.  It keeps the SH-194 per-unit libc direct-call ratchet
and, in the same run, enforces the SH-195/D2 site-exception ledger required by
battle `sh195-d2-tags` (A' verdict).

Part 1 -- libc direct-call ratchet.  Ct method bodies still call libc directly
(`strcmp`, `strlen`, `snprintf`, `malloc`, `free`, ...).  Removing them all is
D2/D3 work; this gate only stops the number from going UP while that work
happens.  Mode 3 counting (D-095 / SH-208): comments and string/char literals
are stripped first, then `\\b<sym>\\s*\\(` is counted.  The verbatim `grep -F`
caliber had 206 false positives (90 `*_free(` method names counted as `free(`,
16 `vsnprintf(` counted as `snprintf`, 68 comment/string hits), so it is not
used as the pin.  Every `.m.ct` unit is exempt (the FFI/C shim layer -- that is
where direct libc calls are the point); nothing else is exempt.  The per-unit
pins live in `tools/gates/libc-ratchet-baseline.tsv` and only shrink.

Part 2 -- D2 site exceptions.  The remaining clean `realloc(` sites are not
ordinary libc debt: D-83/B+C tagged them for later D2/D3 work.  Each such site
must carry exactly one label in the contiguous comment block directly above the
call (no blank line between label and call):

    /* ct-d2: B -- <reason at least 8 characters> */
    /* ct-d2: C -- <reason at least 8 characters> */

The category is exactly B or C.  The reason must be at least 8 Unicode
characters and must not contain TBD/TODO, `<`, `>`, a second `ct-d2:`, or the
substring `realloc(`.  Multiline block comments are accepted; the tag must be
on its own comment-only line and must be immediately above its site.  Comments
after code on a line and tags inside strings/char literals are not tags.
Every clean `realloc` must have exactly one legal tag, and every tag must
attach to exactly one clean `realloc`; orphan, missing, duplicate, illegal,
and string-only tags are all red.  Sites are counted only on the Mode 3 clean
body, in the same scan domain as part 1.

The B/C counts are pinned per unit in `tools/gates/d2-tags-baseline.tsv`
(`path<TAB>B<TAB>C`).  For every scanned unit the gate enforces:
  * actual B+C == actual clean `realloc` count;
  * B+C == that unit's libc-ratchet `realloc` pin;
  * the two pins agree, including the total (B=7, C=11, realloc=18 here).
Any pin rise, tag error, or pin/actual disagreement is red.

The only normal write path is `--write-baseline`: it rewrites
`libc-ratchet-baseline.tsv` and `d2-tags-baseline.tsv` together, refusing any
B/C or libc cell that would rise.  `--write-d2-baseline` is a synchronous alias
of the same pair.  There is deliberately no path that writes only one pin.  A
completely new unit may be onboarded by the write command (existing
libc-ratchet behaviour).  Once a unit is in the libc pin, a new d2 row for it
is refused and its B/C cells may only shrink; B/C reclassification or any
approved increase requires a new REQ+EDITOR decision and a manual pin edit,
never an automatic write.

Usage:
  libc_ratchet_check.py <repo-root>                  hybrid check against both pins
  libc_ratchet_check.py <repo-root> --report         print libc counts and D2 B/C
  libc_ratchet_check.py <repo-root> --write-baseline rewrite both pins (shrink only)
  libc_ratchet_check.py <repo-root> --write-d2-baseline
                                                      alias: rewrite both pins together
  libc_ratchet_check.py <repo-root> --selftest       libc + ct-d2 negative fixtures

Exit: 0 pass, 1 violation, 2 usage / environment error.
"""
import argparse
import os
import re
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))
from dogfood_metrics import strip_comments_and_literals  # noqa: E402

CT = os.path.join("selfhost", "ct-ast")
BASELINE = os.path.join("tools", "gates", "libc-ratchet-baseline.tsv")
D2_BASELINE = os.path.join("tools", "gates", "d2-tags-baseline.tsv")

# The pinned symbol set. `void *` is a type spelling, not a call, so it uses its
# own pattern; `free(` is pinned with the paren because the bare word collides
# with `_ct_free`-style names (the 90 false positives of the old caliber).
CALLS = ["strcmp", "strlen", "memcpy", "memcmp", "snprintf", "malloc", "realloc"]
SPECIAL = [("free", r"\bfree\s*\("), ("void *", r"\bvoid\s*\*")]
SYMS = CALLS + [s for s, _ in SPECIAL]

D2_CATEGORIES = ("B", "C")
D2_REALLOC_RE = re.compile(r"\brealloc\s*\(")
D2_TAG_PREFIX = "ct-d2:"


def patterns():
    out = [(s, re.compile(r"\b%s\s*\(" % re.escape(s))) for s in CALLS]
    out += [(name, re.compile(rx)) for name, rx in SPECIAL]
    return out


def count_text(text):
    body = strip_comments_and_literals(text)
    return {name: len(rx.findall(body)) for name, rx in patterns()}


def scan_sources(root):
    """rel-path -> source text; `.m.ct` units are exempt."""
    out = {}
    base = os.path.join(root, CT)
    for dirpath, _dirs, files in os.walk(base):
        for fname in sorted(files):
            if not fname.endswith(".ct") or fname.endswith(".m.ct"):
                continue
            path = os.path.join(dirpath, fname)
            rel = os.path.relpath(path, root).replace(os.sep, "/")
            with open(path, encoding="utf-8") as fh:
                out[rel] = fh.read()
    return out


def scan(root):
    return {rel: count_text(text) for rel, text in scan_sources(root).items()}


def totals(rows):
    out = {s: 0 for s in SYMS}
    for row in rows.values():
        for s in SYMS:
            out[s] += row[s]
    return out


def load_baseline(root):
    path = os.path.join(root, BASELINE)
    rows = {}
    if not os.path.isfile(path):
        return rows
    with open(path, encoding="utf-8") as fh:
        for line in fh:
            line = line.rstrip("\n")
            if not line or line.startswith("#"):
                continue
            parts = line.split("\t")
            if len(parts) < 2:
                continue
            rel, rest = parts[0], parts[1:]
            rows[rel] = {s: int(v) for s, v in zip(SYMS, rest) if v.strip().isdigit()}
    return rows


def _render_libc_baseline(rows):
    lines = [
        "# SH-194/SH-195 hybrid: libc direct-call ratchet (Mode 3) + D2 site exceptions.",
        "# One row per selfhost/ct-ast/**.ct unit (`.m.ct` exempt):",
        "# path<TAB>" + "<TAB>".join(SYMS),
        "# Only shrinks: raising any cell is refused.",
        "# Regenerate both pins atomically: python3 tools/gates/libc_ratchet_check.py <root> --write-baseline",
    ]
    for rel in sorted(rows):
        vals = [rows[rel].get(s, 0) for s in SYMS]
        lines.append(rel + "\t" + "\t".join(str(v) for v in vals))
    return "\n".join(lines) + "\n"


def _render_d2_baseline(rows):
    lines = [
        "# SH-195 D2 site-exception pin (battle sh195-d2-tags A'; hybrid libc-ratchet).",
        "# One row per unit with ct-d2-tagged clean realloc sites: path<TAB>B<TAB>C",
        "# Invariant: B+C == libc-ratchet realloc pin per unit; the totals are checked.",
        "# Only shrinks: raising any B/C cell is refused.",
        "# Regenerate both pins atomically: python3 tools/gates/libc_ratchet_check.py <root> --write-baseline",
    ]
    for rel in sorted(rows):
        b, c = rows[rel]
        lines.append("%s\t%d\t%d" % (rel, b, c))
    return "\n".join(lines) + "\n"


def _write_temp(path, text):
    dirname = os.path.dirname(path)
    os.makedirs(dirname, exist_ok=True)
    fd, tmp = tempfile.mkstemp(prefix=".pin.", dir=dirname, text=True)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as fh:
            fh.write(text)
    except Exception:
        try:
            os.unlink(tmp)
        except OSError:
            pass
        raise
    return tmp


def write_pins(root, rows, d2rows):
    """Write both pin files through one command path."""
    libc_path = os.path.join(root, BASELINE)
    d2_path = os.path.join(root, D2_BASELINE)
    libc_tmp = _write_temp(libc_path, _render_libc_baseline(rows))
    try:
        d2_tmp = _write_temp(d2_path, _render_d2_baseline(d2rows))
    except Exception:
        try:
            os.unlink(libc_tmp)
        except OSError:
            pass
        raise
    os.replace(libc_tmp, libc_path)
    os.replace(d2_tmp, d2_path)
    return libc_path, d2_path


def _normalize_comment_line(raw):
    """Strip comment markers from a comment-only source line."""
    s = raw.strip()
    s = re.sub(r"\s*\*+/\s*$", "", s)      # closing */ (one line or block)
    s = re.sub(r"^/\*+!?\s*", "", s)       # /*, /**, /*!
    s = re.sub(r"^//+!?\s*", "", s)        # //, ///, //!
    s = re.sub(r"^\*+\s*", "", s)          # decorative * inside a block
    return s.strip()


def _comment_only_lines(text):
    """Per line: normalized comment content if the line is comment-only.

    A line is comment-only when it carries at least one comment (`//` or
    `/* ... */`) and no non-whitespace character outside comments.  String and
    character literals are skipped while locating comments, so a tag-looking
    string is never a tag.  A raw blank line outside a comment returns None and
    therefore breaks the directly-above comment block.
    """
    n = len(text)
    spans = []
    i = 0
    while i < n:
        c = text[i]
        if c in "\"'":
            q = c
            i += 1
            while i < n:
                ch = text[i]
                if ch == "\\":
                    i += 2
                    continue
                if ch == q:
                    i += 1
                    break
                if ch == "\n":
                    break
                i += 1
            continue
        if c == "/" and i + 1 < n and text[i + 1] == "/":
            j = text.find("\n", i)
            if j < 0:
                j = n
            spans.append((i, j))
            i = j
            continue
        if c == "/" and i + 1 < n and text[i + 1] == "*":
            j = text.find("*/", i + 2)
            if j < 0:
                j = n
            else:
                j += 2
            spans.append((i, j))
            i = j
            continue
        i += 1
    in_comment = [False] * n
    for start, end in spans:
        for k in range(start, end):
            in_comment[k] = True
    lines = text.splitlines()
    has_comment = [False] * len(lines)
    has_code = [False] * len(lines)
    line = 0
    for pos, ch in enumerate(text):
        if line >= len(lines):
            break
        if in_comment[pos]:
            has_comment[line] = True
        elif not ch.isspace():
            has_code[line] = True
        if ch == "\n":
            line += 1
    # A tag must own its line's comments.  Count how many distinct comment
    # spans touch each line: an interior line of one block comment is one,
    # a single-line /* ... */ or // comment is one, while two comments on the
    # same line are two (so that line is comment-only but not tag-eligible).
    starts = [0]
    for i, ch in enumerate(text):
        if ch == "\n":
            starts.append(i + 1)
    span_count = [0] * len(lines)
    for start, end in spans:
        if end <= start:
            continue
        last = max(start, end - 1)
        lo = 0
        hi = len(starts)
        while lo < hi:
            mid = (lo + hi) // 2
            if starts[mid] <= start:
                lo = mid + 1
            else:
                hi = mid
        l0 = max(0, lo - 1)
        lo = 0
        hi = len(starts)
        while lo < hi:
            mid = (lo + hi) // 2
            if starts[mid] <= last:
                lo = mid + 1
            else:
                hi = mid
        l1 = max(0, lo - 1)
        for li in range(l0, min(l1, len(lines) - 1) + 1):
            span_count[li] += 1
    out = [None] * len(lines)
    for idx, raw in enumerate(lines):
        if has_comment[idx] and not has_code[idx]:
            if span_count[idx] == 1:
                out[idx] = _normalize_comment_line(raw)
            else:
                # Comment-only, but not a single comment on this line.  Keep
                # it as an empty comment line so the block remains contiguous,
                # while no tag on the line can be recognised.
                out[idx] = ""
    return out


def _parse_tag_line(rel, lineno, content):
    tag = {"path": rel, "line": lineno, "valid": False,
           "category": None, "reason": "", "error": None}
    if content.count(D2_TAG_PREFIX) != 1:
        tag["error"] = "comment line contains multiple ct-d2 tags (need exactly one)"
        return tag
    if "realloc(" in content:
        tag["error"] = "ct-d2 tag must not contain 'realloc('"
        return tag
    m = re.match(r"^ct-d2:\s*(\S+)\s*--\s*(.*)$", content)
    if not m:
        tag["error"] = "ct-d2 tag must be 'ct-d2: B|C -- reason'"
        return tag
    cat = m.group(1)
    reason = m.group(2).strip()
    tag["category"] = cat
    tag["reason"] = reason
    if cat not in D2_CATEGORIES:
        tag["error"] = "ct-d2 category %r is not one of B|C" % cat
    elif len(reason) < 8:
        tag["error"] = "ct-d2 reason is missing or shorter than 8 characters"
    elif "<" in reason or ">" in reason:
        tag["error"] = "ct-d2 reason contains a placeholder"
    elif "TBD" in reason.upper() or "TODO" in reason.upper():
        tag["error"] = "ct-d2 reason is a placeholder"
    else:
        tag["valid"] = True
    return tag


def _collect_tags(rel, text):
    comments = _comment_only_lines(text)
    tags = []
    for idx, content in enumerate(comments):
        if content is None or not content.startswith(D2_TAG_PREFIX):
            continue
        tags.append(_parse_tag_line(rel, idx + 1, content))
    return tags, comments


def analyze_d2(sources, rows):
    """Return (per-unit B/C counts, structural errors)."""
    actual = {}
    errors = []
    for rel in sorted(sources):
        text = sources[rel]
        tags, comments = _collect_tags(rel, text)
        body = strip_comments_and_literals(text)
        sites = []
        for idx, line in enumerate(body.splitlines(), 1):
            n = len(D2_REALLOC_RE.findall(line))
            if n:
                sites.append((idx, n))
        attached = set()
        counts = {"B": 0, "C": 0}
        for line_no, n in sites:
            block = set()
            j = line_no - 2
            while j >= 0 and comments[j] is not None:
                block.add(j + 1)
                j -= 1
            site_tags = [t for t in tags if t["line"] in block]
            for t in site_tags:
                attached.add(t["line"])
            if len(site_tags) != 1:
                errors.append("%s:%d: realloc site has %d ct-d2 tags (need exactly 1)"
                              % (rel, line_no, len(site_tags)))
            if n > 1:
                errors.append("%s:%d: %d clean realloc calls on one line; split them"
                              % (rel, line_no, n))
            for t in site_tags:
                if t["valid"]:
                    counts[t["category"]] += 1
        for t in tags:
            if t["line"] not in attached:
                errors.append("%s:%d: ct-d2 tag is not attached to a clean realloc site"
                              % (rel, t["line"]))
            if not t["valid"]:
                errors.append("%s:%d: %s" % (rel, t["line"], t["error"]))
        if counts["B"] + counts["C"] != rows[rel]["realloc"]:
            errors.append("%s: %d ct-d2 tags != %d clean realloc sites"
                          % (rel, counts["B"] + counts["C"], rows[rel]["realloc"]))
        actual[rel] = counts
    return actual, errors


def load_d2_baseline(root):
    """Return (rows or None if missing, malformed-line errors)."""
    path = os.path.join(root, D2_BASELINE)
    if not os.path.isfile(path):
        return None, []
    rows = {}
    errors = []
    with open(path, encoding="utf-8") as fh:
        for lineno, line in enumerate(fh, 1):
            line = line.rstrip("\n")
            if not line or line.startswith("#"):
                continue
            parts = line.split("\t")
            if len(parts) != 3:
                errors.append("%s:%d: expected path<TAB>B<TAB>C" % (D2_BASELINE, lineno))
                continue
            rel = parts[0]
            if rel in rows:
                errors.append("%s:%d: duplicate d2 pin row for %s" % (D2_BASELINE, lineno, rel))
                continue
            try:
                b = int(parts[1])
                c = int(parts[2])
            except ValueError:
                errors.append("%s:%d: B/C cells must be integers" % (D2_BASELINE, lineno))
                continue
            if b < 0 or c < 0:
                errors.append("%s:%d: B/C cells must be non-negative" % (D2_BASELINE, lineno))
                continue
            rows[rel] = (b, c)
    return rows, errors


def _d2_pin_errors(root, libc_pin, d2pin, actual, rows):
    d2_errors = []
    if d2pin is None:
        d2_errors.append("missing %s (the hybrid policy requires both pins)" % D2_BASELINE)
        return d2_errors
    for rel in sorted(actual):
        b, c = actual[rel]["B"], actual[rel]["C"]
        pin = d2pin.get(rel)
        if pin is None:
            if b or c:
                d2_errors.append("%s: missing d2 pin row (actual B=%d C=%d)" % (rel, b, c))
            continue
        if (pin[0], pin[1]) != (b, c):
            d2_errors.append("%s: d2 pin B=%d C=%d != actual B=%d C=%d"
                             % (rel, pin[0], pin[1], b, c))
        libc_realloc = libc_pin.get(rel, {}).get("realloc", 0)
        if pin[0] + pin[1] != libc_realloc:
            d2_errors.append("%s: d2 pin B+C=%d != libc realloc pin=%d"
                             % (rel, pin[0] + pin[1], libc_realloc))
    for rel in sorted(libc_pin):
        if libc_pin[rel].get("realloc", 0) > 0 and rel not in d2pin:
            d2_errors.append("%s: libc realloc pin=%d has no d2 pin row"
                             % (rel, libc_pin[rel].get("realloc", 0)))
    for rel in sorted(d2pin):
        if rel not in rows:
            d2_errors.append("%s: d2 pin row for a unit no longer in the tree" % rel)
            continue
        if rel not in libc_pin:
            d2_errors.append("%s: d2 pin row has no libc baseline row" % rel)
            continue
        libc_realloc = libc_pin[rel].get("realloc", 0)
        if d2pin[rel][0] + d2pin[rel][1] != libc_realloc:
            d2_errors.append("%s: d2 pin B+C=%d != libc realloc pin=%d"
                             % (rel, d2pin[rel][0] + d2pin[rel][1], libc_realloc))
    pin_total = sum(b + c for b, c in d2pin.values())
    libc_realloc_total = sum(r.get("realloc", 0) for r in libc_pin.values())
    if pin_total != libc_realloc_total:
        d2_errors.append("d2 pin total B+C=%d != libc realloc pin total=%d"
                         % (pin_total, libc_realloc_total))
    return d2_errors


def check(root, report=False, quiet=False):
    sources = scan_sources(root)
    rows = {rel: count_text(text) for rel, text in sources.items()}
    pin = load_baseline(root)
    errs = []
    for rel in sorted(rows):
        cur = rows[rel]
        want = pin.get(rel)
        if want is None:
            # a new unit is allowed to carry no libc calls; anything above zero
            # is new debt and must be split or pinned by an explicit decision.
            over = {s: cur[s] for s in SYMS if cur[s] > 0}
            if over:
                errs.append("%s: new unit carries libc calls %s; baseline has no "
                            "row (do not add one to land new debt)"
                            % (rel, ", ".join("%s=%d" % (s, n) for s, n in over.items())))
            continue
        for s in SYMS:
            if cur[s] > want.get(s, 0):
                errs.append("%s: %s %d > pinned %d (only-down)"
                            % (rel, s, cur[s], want.get(s, 0)))
    for rel in sorted(set(pin) - set(rows)):
        errs.append("%s: pinned but no longer in the tree; drop the row with "
                    "--write-baseline" % rel)
    actual, d2_errs = analyze_d2(sources, rows)
    d2pin, d2_load_errs = load_d2_baseline(root)
    d2_errs.extend(d2_load_errs)
    d2_errs.extend(_d2_pin_errors(root, pin, d2pin, actual, rows))
    if report:
        for rel in sorted(rows):
            print(rel + "\t" + "\t".join(str(rows[rel][s]) for s in SYMS))
        print("# total\t" + "\t".join(str(v) for v in totals(rows).values()))
        print("# d2-tags\tB\tC")
        for rel in sorted(actual):
            b, c = actual[rel]["B"], actual[rel]["C"]
            if b or c:
                print("%s\t%d\t%d" % (rel, b, c))
        print("# d2-total\t%d\t%d" % (sum(v["B"] for v in actual.values()),
                                        sum(v["C"] for v in actual.values())))
    if errs or d2_errs:
        for e in errs[:20]:
            print("libc-ratchet: %s" % e, file=sys.stderr)
        if len(errs) > 20:
            print("libc-ratchet: ... %d more" % (len(errs) - 20), file=sys.stderr)
        for e in d2_errs[:20]:
            print("d2-tags: %s" % e, file=sys.stderr)
        if len(d2_errs) > 20:
            print("d2-tags: ... %d more" % (len(d2_errs) - 20), file=sys.stderr)
        return 1
    if not quiet:
        t = totals(rows)
        print("libc-ratchet: OK (%d units, Mode 3; %s)"
              % (len(rows), " ".join("%s=%d" % (s, t[s]) for s in SYMS)))
        print("d2-tags: OK (B=%d C=%d)"
              % (sum(v["B"] for v in actual.values()),
                 sum(v["C"] for v in actual.values())))
    return 0


def write(root):
    """Re-pin both the libc and d2 pins, refusing any cell that would go UP."""
    sources = scan_sources(root)
    rows = {rel: count_text(text) for rel, text in sources.items()}
    pin = load_baseline(root)
    raised = []
    for rel, cur in rows.items():
        want = pin.get(rel)
        if want is None:
            continue
        for s in SYMS:
            if cur[s] > want.get(s, 0):
                raised.append("%s: %s %d > pinned %d"
                              % (rel, s, cur[s], want.get(s, 0)))
    actual, d2_errs = analyze_d2(sources, rows)
    old_d2, d2_pin_errs = load_d2_baseline(root)
    if old_d2 is None:
        old_d2 = {}
    d2_errs.extend(d2_pin_errs)
    raised_d2 = []
    for rel, counts in actual.items():
        old = old_d2.get(rel)
        if old is None:
            if (counts["B"] or counts["C"]) and rel in pin:
                raised_d2.append("%s: new d2 row for an already-pinned unit "
                                 "(B=%d C=%d)" % (rel, counts["B"], counts["C"]))
            continue
        if counts["B"] > old[0]:
            raised_d2.append("%s: B %d > pinned %d" % (rel, counts["B"], old[0]))
        if counts["C"] > old[1]:
            raised_d2.append("%s: C %d > pinned %d" % (rel, counts["C"], old[1]))
    if raised or raised_d2 or d2_errs:
        for r in raised[:10]:
            print("libc-ratchet: refusing to raise %s" % r, file=sys.stderr)
        for r in raised_d2[:10]:
            print("d2-tags: refusing to raise %s" % r, file=sys.stderr)
        for e in d2_errs[:20]:
            print("d2-tags: %s" % e, file=sys.stderr)
        return 1
    d2rows = {}
    for rel, counts in actual.items():
        b, c = counts["B"], counts["C"]
        if b or c:
            d2rows[rel] = (b, c)
    try:
        write_pins(root, rows, d2rows)
    except OSError as exc:
        print("libc-ratchet: cannot write both pins: %s" % exc, file=sys.stderr)
        return 1
    print("libc-ratchet: wrote %s (%d units)" % (os.path.join(root, BASELINE), len(rows)))
    print("d2-tags: wrote %s (%d units)" % (os.path.join(root, D2_BASELINE), len(d2rows)))
    return 0


def _selftest_d2(work):
    """The ct-d2 negative/positive matrix.  Returns the failure count."""
    bad = 0
    tool = os.path.abspath(__file__)
    unit_rel = "selfhost/ct-ast/demo/Demo.h.ct"
    b_tag = "    /* ct-d2: B -- M2-M5 ct-d2 selftest row reservoir */\n"
    c_tag = "    /* ct-d2: C -- D3/Str ct-d2 selftest byte buffer */\n"
    c_func = ("int grow_c(void)\n"
              "{\n"
              "    void *q;\n"
              + c_tag +
              "    q = realloc(0, 16);\n"
              "    return q != 0;\n"
              "}\n")

    def run(root, *extra):
        return subprocess.run(
            [sys.executable, tool, root] + list(extra),
            capture_output=True, text=True)

    def expect(name, proc, want_rc, needle=None):
        nonlocal bad
        text = proc.stdout + proc.stderr
        if proc.returncode != want_rc or (needle and needle not in text):
            print("libc_ratchet selftest: FAIL: ct-d2 %s (rc=%d, want %d)\n%s"
                  % (name, proc.returncode, want_rc, text))
            bad += 1

    def unit_path(root):
        return os.path.join(root, CT, "demo", "Demo.h.ct")

    def mutate(root, old, new):
        path = unit_path(root)
        with open(path, encoding="utf-8") as fh:
            text = fh.read()
        if old not in text:
            print("libc_ratchet selftest: FAIL: ct-d2 fixture text not found: %r" % old)
            return False
        with open(path, "w", encoding="utf-8") as fh:
            fh.write(text.replace(old, new, 1))
        return True

    def read_row(root, relpath, rel):
        path = os.path.join(root, relpath)
        with open(path, encoding="utf-8") as fh:
            for line in fh:
                if line.startswith(rel + "\t"):
                    return line.rstrip("\n").split("\t")
        return None

    def set_libc_cell(root, rel, sym, val):
        path = os.path.join(root, BASELINE)
        lines = open(path, encoding="utf-8").readlines()
        for i, line in enumerate(lines):
            if line.startswith(rel + "\t"):
                parts = line.rstrip("\n").split("\t")
                parts[1 + SYMS.index(sym)] = str(val)
                lines[i] = "\t".join(parts) + "\n"
                break
        with open(path, "w", encoding="utf-8") as fh:
            fh.writelines(lines)

    def set_d2_row(root, rel, b, c):
        path = os.path.join(root, D2_BASELINE)
        lines = open(path, encoding="utf-8").readlines()
        for i, line in enumerate(lines):
            if line.startswith(rel + "\t"):
                lines[i] = "%s\t%d\t%d\n" % (rel, b, c)
                break
        with open(path, "w", encoding="utf-8") as fh:
            fh.writelines(lines)

    def drop_d2_row(root, rel):
        path = os.path.join(root, D2_BASELINE)
        lines = [line for line in open(path, encoding="utf-8").readlines()
                 if not line.startswith(rel + "\t")]
        with open(path, "w", encoding="utf-8") as fh:
            fh.writelines(lines)

    base = os.path.join(work, "d2base")
    os.makedirs(os.path.join(base, CT, "demo"))
    with open(os.path.join(base, CT, "main.ct"), "w", encoding="utf-8") as fh:
        fh.write("int main(void)\n{\n    return 0;\n}\n")
    base_src = (
        "int grow_b(void)\n"
        "{\n"
        "    void *p;\n"
        + b_tag +
        "    p = realloc(0, 8);\n"
        "    return p != 0;\n"
        "}\n\n"
        + c_func
    )
    with open(unit_path(base), "w", encoding="utf-8") as fh:
        fh.write(base_src)
    expect("pin both write", run(base, "--write-baseline"), 0, "wrote")
    expect("legal B/C green", run(base), 0, "d2-tags: OK (B=1 C=1)")
    expect("report shows B/C", run(base, "--report"), 0, "# d2-total\t1\t1")

    def copy_case(name):
        dst = os.path.join(work, "d2case-" + name)
        shutil.copytree(base, dst)
        return dst

    d = copy_case("missing")
    mutate(d, b_tag, "")
    expect("missing tag", run(d), 1, "0 ct-d2 tags")

    d = copy_case("category")
    mutate(d, b_tag, b_tag.replace("ct-d2: B", "ct-d2: A"))
    expect("illegal category", run(d), 1, "not one of B|C")

    d = copy_case("short")
    mutate(d, b_tag, "    /* ct-d2: B -- ok */\n")
    expect("short reason", run(d), 1, "shorter than 8")

    d = copy_case("tbd")
    mutate(d, b_tag, "    /* ct-d2: B -- TBD placeholder */\n")
    expect("TBD reason", run(d), 1, "placeholder")

    d = copy_case("todo")
    mutate(d, b_tag, "    /* ct-d2: B -- TODO placeholder */\n")
    expect("TODO reason", run(d), 1, "placeholder")

    d = copy_case("angle")
    mutate(d, b_tag, "    /* ct-d2: B -- bad <placeholder> */\n")
    expect("angle-bracket reason", run(d), 1, "placeholder")

    d = copy_case("duplicate")
    mutate(d, b_tag, b_tag + "    /* ct-d2: B -- second legal tag */\n")
    expect("duplicate tag", run(d), 1, "has 2 ct-d2 tags")

    d = copy_case("orphan")
    mutate(d, "    return p != 0;\n}\n", "    return p != 0;\n}\n\n"
               "/* ct-d2: B -- orphan tag outside a site */\n")
    expect("orphan tag", run(d), 1, "not attached to a clean realloc site")

    d = copy_case("string")
    mutate(d, "    return p != 0;\n}\n", "    return p != 0;\n}\n\n"
               "const char *fake = \"/* ct-d2: B -- string fake label */\";\n")
    expect("string is not a tag", run(d), 0, "d2-tags: OK (B=1 C=1)")

    d = copy_case("string-only")
    mutate(d, b_tag, "    const char *fake = \"/* ct-d2: B -- string fake label */\";\n")
    expect("string cannot label a site", run(d), 1, "0 ct-d2 tags")

    d = copy_case("code-line")
    mutate(d, b_tag, "    int dummy = 0; /* ct-d2: B -- trailing comment tag */\n")
    expect("code-line comment is not a tag", run(d), 1, "0 ct-d2 tags")

    d = copy_case("double-tag")
    mutate(d, b_tag, "    /* ct-d2: B -- first ct-d2: C -- second */\n")
    expect("second tag in one comment", run(d), 1, "multiple ct-d2 tags")

    d = copy_case("realloc-in-reason")
    mutate(d, b_tag, "    /* ct-d2: B -- reason mentions realloc( here */\n")
    expect("realloc( inside reason", run(d), 1, "realloc(")

    d = copy_case("multiline")
    mutate(d, b_tag, "    /*\n"
                      "     * ct-d2: B -- multiline block comment legal reason\n"
                      "     */\n")
    expect("multiline block comment", run(d), 0, "d2-tags: OK (B=1 C=1)")

    d = copy_case("two-comments")
    mutate(d, b_tag, "    /* ct-d2: B -- tag with another comment */ /* trailing */\n")
    expect("tag sharing a line with another comment", run(d), 1, "0 ct-d2 tags")

    d = copy_case("blank")
    mutate(d, b_tag, b_tag + "\n")
    expect("blank line breaks the block", run(d), 1, "0 ct-d2 tags")

    d = copy_case("raise")
    mutate(d, b_tag, b_tag.replace("ct-d2: B", "ct-d2: C"))
    expect("write refuses a B/C raise", run(d, "--write-baseline"), 1,
           "refusing to raise")

    d = copy_case("shrink")
    mutate(d, c_func, "int grow_c(void)\n{\n    void *q = 0;\n    return q == 0;\n}\n")
    expect("sync shrink write", run(d, "--write-baseline"), 0, "wrote")
    expect("sync shrink check", run(d), 0, "d2-tags: OK (B=1 C=0)")
    lp = read_row(d, BASELINE, unit_rel)
    dp = read_row(d, D2_BASELINE, unit_rel)
    if not lp or int(lp[1 + SYMS.index("realloc")]) != 1:
        print("libc_ratchet selftest: FAIL: ct-d2 sync shrink libc pin: %r" % (lp,))
        bad += 1
    if not dp or dp[1] != "1" or dp[2] != "0":
        print("libc_ratchet selftest: FAIL: ct-d2 sync shrink d2 pin: %r" % (dp,))
        bad += 1

    d = copy_case("alias-raise")
    mutate(d, b_tag, b_tag.replace("ct-d2: B", "ct-d2: C"))
    expect("write-d2-baseline refuses a raise", run(d, "--write-d2-baseline"), 1,
           "refusing to raise")

    d = copy_case("alias-shrink")
    mutate(d, c_func, "int grow_c(void)\n{\n    void *q = 0;\n    return q == 0;\n}\n")
    expect("write-d2-baseline sync shrink", run(d, "--write-d2-baseline"), 0, "wrote")
    lp = read_row(d, BASELINE, unit_rel)
    dp = read_row(d, D2_BASELINE, unit_rel)
    if not lp or int(lp[1 + SYMS.index("realloc")]) != 1:
        print("libc_ratchet selftest: FAIL: ct-d2 alias shrink libc pin: %r" % (lp,))
        bad += 1
    if not dp or dp[1] != "1" or dp[2] != "0":
        print("libc_ratchet selftest: FAIL: ct-d2 alias shrink d2 pin: %r" % (dp,))
        bad += 1

    d = copy_case("new-d2-row")
    drop_d2_row(d, unit_rel)
    expect("new d2 row for a pinned unit", run(d, "--write-baseline"), 1,
           "new d2 row")

    d = copy_case("d2pin-mismatch")
    set_d2_row(d, unit_rel, 2, 1)
    expect("d2 pin vs actual red", run(d), 1, "d2 pin")

    d = copy_case("libcpin-mismatch")
    set_libc_cell(d, unit_rel, "realloc", 3)
    expect("libc pin vs d2 pin red", run(d), 1, "libc realloc pin")

    d = copy_case("missing-pin")
    os.remove(os.path.join(d, D2_BASELINE))
    expect("missing d2 pin file", run(d), 1, "missing")

    d = copy_case("multi-realloc")
    mutate(d, "int grow_b(void)\n", "int grow_b(void)\n")
    with open(unit_path(d), "a", encoding="utf-8") as fh:
        fh.write("\nvoid multi(void)\n{\n"
                 "    /* ct-d2: C -- D3/Str two calls on one line test buffer */\n"
                 "    void *a = realloc(0, 4); void *b = realloc(0, 8);\n"
                 "}\n")
    expect("two realloc calls on one line", run(d), 1, "split them")
    return bad


def selftest():
    work = tempfile.mkdtemp(prefix="libcratchet.")
    try:
        ct = os.path.join(work, CT)
        demo = os.path.join(ct, "demo")
        os.makedirs(demo)
        with open(os.path.join(ct, "main.ct"), "w", encoding="utf-8") as f:
            f.write("int main(void)\n{\n    return 0;\n}\n")
        unit = os.path.join(demo, "Demo.h.ct")

        def write_unit(body):
            with open(unit, "w", encoding="utf-8") as f:
                f.write(body)

        def run(*extra):
            return subprocess.run(
                [sys.executable, os.path.abspath(__file__), work] + list(extra),
                capture_output=True, text=True)

        bad = 0

        def expect(name, proc, want_rc, needle=None):
            nonlocal bad
            text = proc.stdout + proc.stderr
            if proc.returncode != want_rc or (needle and needle not in text):
                print("libc_ratchet selftest: FAIL: %s (rc=%d, want %d)\n%s"
                      % (name, proc.returncode, want_rc, text))
                bad += 1

        # Mode 3: comments and literals never count.
        write_unit('// strcmp(a,b)\n/* malloc(1); */\n'
                   'const char *s = "free(p) snprintf(x)";\n'
                   'int real(void) { return strcmp("a", "b"); }\n')
        rows = count_text(open(unit, encoding="utf-8").read())
        if rows["strcmp"] != 1 or rows["free"] != 0 or rows["snprintf"] != 0:
            print("libc_ratchet selftest: FAIL: Mode 3 miscount %s" % rows)
            bad += 1
        expect("baseline write", run("--write-baseline"), 0, "wrote")
        expect("green at baseline", run(), 0, "OK")
        write_unit('int real(void) { return strcmp("a", "b"); }\n'
                   'int real2(void) { return strcmp("c", "d"); }\n')
        expect("rising count red", run(), 1, "strcmp 2 > pinned 1")
        expect("write refuses to raise", run("--write-baseline"), 1,
               "refusing to raise")
        # `.m.ct` is exempt.
        with open(os.path.join(demo, "Shim.m.ct"), "w", encoding="utf-8") as f:
            f.write('int shim(void) { return strcmp("a", "b"); }\n')
        expect("`.m.ct` exempt", run(), 1, "strcmp 2 > pinned 1")
        # a shrinking tree re-pins cleanly (only-down), and is green after.
        write_unit('int real(void) { return strcmp("a", "b"); }\n')
        expect("write pins a smaller count", run("--write-baseline"), 0, "wrote")
        expect("green against the re-pin", run(), 0, "OK")
        bad += _selftest_d2(work)
        if bad:
            return 1
        print("libc_ratchet selftest: ok (6 libc cases + ct-d2 site-exception cases)")
        return 0
    finally:
        shutil.rmtree(work, ignore_errors=True)


def main(argv):
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("root", nargs="?", default=None)
    ap.add_argument("--report", action="store_true")
    ap.add_argument("--write-baseline", action="store_true")
    ap.add_argument("--write-d2-baseline", action="store_true",
                    help="alias of --write-baseline; rewrites libc and d2 pins together")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--quiet", action="store_true")
    a = ap.parse_args(argv)
    if a.selftest:
        return selftest()
    root = a.root or ROOT
    if not os.path.isdir(os.path.join(root, CT)):
        print("libc_ratchet_check: no %s under %s" % (CT, root), file=sys.stderr)
        return 2
    if a.write_baseline or a.write_d2_baseline:
        return write(root)
    return check(root, report=a.report, quiet=a.quiet)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
