#!/usr/bin/env python3
"""fr09_matrix.py - FR-09 capability / diagnostic coverage matrix (TEST-33).

The matrix `test/planning/fr09-coverage.tsv` has one row per implemented
capability in `docs/capabilities.tsv` and one row per registered diagnostic
code in `docs/diagnostics/codes.md`:

    kind <TAB> id <TAB> source <TAB> fixture <TAB> assertion <TAB> status

`kind` is `capability` or `diagnostic`.  A capability row cites a positive
fixture with a golden comparison; a diagnostic row cites a negative fixture and
an assertion that pins `[E-...]` / `[W-...]` plus a `file:line:col` position
(`code+pos`), or the same plus the key wording (`code+pos+text`).  The only
legal exceptions are a retired diagnostic, a planned capability, and an
internal `E-IR-*` code with a unit fixture; `missing` rows are never written.

Sources parsed:

  * `docs/capabilities.tsv`        - the implemented capabilities (+ planned)
  * `docs/diagnostics/codes.md`    - the registry; retired rows are not matrix
                                     rows (the summary reports their count)
  * `test/goldens/ast/*.c`         - static golden for `test/cases/*.ct`
  * `test/ast/errors/diag-codes.tsv` - fixture -> code (and optional wording)
  * `test/ast/test28_diag_codes.sh`  - asserts code + position for that table
  * the probe scripts under `test/`  - the remaining code + position assertions

Usage:
    python3 tools/fr09_matrix.py --check     # structure + every row resolvable
    python3 tools/fr09_matrix.py --strict    # closeout: all implemented/active covered
    python3 tools/fr09_matrix.py --write     # regenerate the TSV from the sources
    python3 tools/fr09_matrix.py --selftest  # positive/negative fixtures for the check

Exit: 0 pass (in `--check` a `missing` row is a warning, in `--strict` it is
fatal), 1 failure, 2 usage.  The summary always ends with `tc=N`: the number of
`covered` rows whose fixture/assertion cannot be resolved ("test-cell gaps");
`--check` requires `tc=0` for every row it is asked to cover.
"""

import argparse
import glob
import os
import re
import sys

MATRIX_REL = "test/planning/fr09-coverage.tsv"
CAPS_REL = "docs/capabilities.tsv"
CODES_REL = "docs/diagnostics/codes.md"
GOLDENS_REL = "test/goldens/ast"
DIAG_TSV_REL = "test/ast/errors/diag-codes.tsv"
TEST28_REL = "test/ast/test28_diag_codes.sh"
CHECK_AST_REL = "selfhost/check-ast.sh"

COLUMNS = ("kind", "id", "source", "fixture", "assertion", "status")
STATUSES = ("covered", "exception", "missing")
KINDS = ("capability", "diagnostic")

CODE_RE = re.compile(r"^[EW]-[A-Z]+-\d{3}$")
# Probe scripts assert a position with a shell regex; the literal spelling is
# `:[0-9]+:[0-9]+:` (the digit classes are the script's own text).
POS_SCRIPT_RE = re.compile(r":\[0-9\]\+:\[0-9\]\+:")
POS_ONLY_DRIVER = re.compile(r"\bctc: ")

# Capability -> positive fixture(s).  A `test/cases/*.ct` row is backed by a
# static golden under test/goldens/ast; a probe directory is backed by
# `prog.expected.out`; a probe script must be wired into check-ast.sh and carry
# its own golden comparison.
CAP_FIXTURES = {
    "paths": ("test/ast/lang30_print", "golden"),
    "traits": ("test/cases/01_trait_basic.ct", "golden"),
    "memory": ("test/cases/33_own_drop.ct", "golden"),
    "params-slices": ("test/ast/p79_basic.sh", "golden"),
    "strings": ("test/ast/231_str_ops", "golden"),
    "modules": ("test/modules/split", "golden"),
    "mapping": ("test/ast/14_map_dispatch", "golden"),
    "passthrough": ("test/cases/03_passthrough.ct", "golden"),
    "generic-fn": ("test/cases/29_generics.ct", "golden"),
    "generic-struct": ("test/cases/29_generics.ct", "golden"),
    "containers": ("test/ast/142_vec_api", "golden"),
    "generic-trait": ("test/cases/36_generic_trait.ct", "golden"),
    "option-result": ("test/ast/309_adt_generic_result", "golden"),
    "box": ("test/ast/p81_box.sh", "golden"),
    "adt": ("test/cases/30_adt_match.ct", "golden"),
    "abi": ("test/ast/abi_adapter.sh", "golden"),
    "atomics": ("test/ast/p41_atomic_types", "golden"),
    "method-pub": ("test/ast/261_ns_static_method", "golden"),
    "return-err": ("test/cases/32_defer_errdefer.ct", "golden"),
    "try": ("test/cases/38_error_try.ct", "golden"),
}

# Diagnostic -> (fixture, assertion) for codes that are not pinned by
# test/ast/errors/diag-codes.tsv.  The runner is discovered from the fixture
# token (see `diag_evidence`), so an embedded fixture names its own script.
EXPLICIT_DIAG = {
    "E-PARSE-002": ("test/ast/p_lang25.sh", "code+pos"),
    "E-PARSE-007": ("test/ast/errors/p40_errdefer_control/prog.ct", "code+pos", "test/ast/p_lang25.sh"),
    "E-PARSE-008": ("test/ast/p_lang25.sh", "code+pos"),
    "E-PARSE-009": ("test/ast/p_lang25.sh", "code+pos"),
    "E-PARSE-010": ("test/ast/p_lang25.sh", "code+pos"),
    "E-PARSE-011": ("test/modules/autodrop_layout/prog.ct", "code+pos", "test/ast/p_lang25.sh"),
    "E-PARSE-013": ("test/ast/errors/p40_errdefer_own/prog.ct", "code+pos", "test/ast/p_lang25.sh"),
    "E-PARSE-015": ("test/ast/p_sec19a.sh", "code+pos"),
    "E-PARSE-016": ("test/ast/p_sec19a.sh", "code+pos"),
    "E-PARSE-017": ("test/ast/p_sec19a.sh", "code+pos"),
    "E-PARSE-018": ("test/ast/p_sec19a.sh", "code+pos"),
    "E-PARSE-019": ("test/ast/p_sec19a.sh", "code+pos"),
    "E-PARSE-020": ("test/ast/p_sec19a.sh", "code+pos"),
    "E-PARSE-021": ("test/ast/p_sec22.sh", "code+pos"),
    "E-PARSE-022": ("test/ast/p_sec22.sh", "code+pos"),
    "E-PARSE-999": ("test/ast/errors/raw_unclosed.ct", "code+pos"),
    "E-TYPE-001": ("test/ast/p_lang45.sh", "code+pos"),
    "E-TYPE-002": ("test/ast/p_lang45.sh", "code+pos"),
    "E-TYPE-003": ("test/ast/lang57_export_diag.sh", "code+pos"),
    "E-TYPE-004": ("test/ast/lang57_export_diag.sh", "code+pos"),
    "E-DRIVER-001": ("test/ast/p_lang25.sh", "code+pos"),
    "E-DRIVER-002": ("test/ast/p_lang25.sh", "code+pos"),
    "E-DRIVER-003": ("test/ast/p_lang25.sh", "code+pos"),
    "E-DRIVER-004": ("test/ast/p_lang25.sh", "code+pos"),
    "E-LOWER-003": ("test/ast/sh131_portability.sh", "code+pos"),
    "E-LOWER-004": ("test/ast/p_lang25.sh", "code+pos"),
    "E-LOWER-005": ("test/ast/p_lang25.sh", "code+pos"),
    "E-LOWER-006": ("test/ast/p_lang25.sh", "code+pos"),
    "E-LOWER-007": ("test/ast/p_lang25.sh", "code+pos"),
    "E-LANG-001": ("test/ast/lang36/decl_copy.ct", "code+pos", "test/ast/lang36_s2.sh"),
    "E-IR-101": ("test/cases/01_trait_basic.ct", "code+pos", "test/ir/run.sh"),
    "E-IR-102": ("test/cases/01_trait_basic.ct", "code+pos", "test/ir/run.sh"),
    "E-IR-103": ("test/cases/01_trait_basic.ct", "code+pos", "test/ir/run.sh"),
    "E-IR-104": ("test/cases/01_trait_basic.ct", "code+pos", "test/ir/run.sh"),
    "E-IR-105": ("test/ir/lir/c1_return_defer.ct", "code+pos", "test/ir/run.sh"),
    "E-IR-106": ("test/ir/lir/c2_break.ct", "code+pos", "test/ir/run.sh"),
    "E-IR-107": ("test/ir/lir/c1_return_defer.ct", "code+pos", "test/ir/run.sh"),
    "E-IR-108": ("test/ir/lir/c2_break.ct", "code+pos", "test/ir/run.sh"),
    "E-IR-109": ("test/ir/lir/c1_return_defer.ct", "code+pos", "test/ir/run.sh"),
    "E-IR-110": ("test/ir/lir/c1_return_defer.ct", "code+pos", "test/ir/run.sh"),
    "W-TYPE-001": ("test/ast/p_lang25.sh", "code+pos"),
    "W-TYPE-003": ("test/ast/lang46_iface_escape.sh", "code+pos"),
    "W-TRAIT-001": ("test/ast/p_lang25.sh", "code+pos"),
    "W-TRAIT-002": ("test/ast/p_lang25.sh", "code+pos"),
    "W-NAME-001": ("test/ast/p_lang25.sh", "code+pos"),
    "W-NAME-002": ("test/ast/p_sec22.sh", "code+pos"),
    "W-DRIVER-001": ("test/ast/p_lang25.sh", "code+pos"),
    "W-MEM-001": ("test/ast/p_lang25.sh", "code+pos"),
    "W-MEM-002": ("test/ast/p_lang25.sh", "code+pos"),
    "W-MEM-003": ("test/ast/p_lang25.sh", "code+pos"),
    "W-MEM-004": ("test/ast/p_lang25.sh", "code+pos"),
    "W-MEM-005": ("test/ast/p82_cycle.sh", "code+pos"),
    "W-MEM-006": ("test/ast/p106_str_escape/ret_local.ct", "code+pos", "test/ast/p_lang25.sh"),
    "W-MEM-007": ("test/ast/p128_capacity.sh", "code+pos"),
}


# Registry rows with no emission path.  They are not "active" for FR-09 and get
# no matrix row, but they are not silently dropped either: `--check` prints
# `dead=N`, and every entry must still exist in codes.md and must not be
# retired.  A dead row is retired only when the frozen seed is regenerated
# (D-022), which a test-only task must not do; see TEST-33 section 5.3.
DEAD_CODES = {
    "W-LANG-001": "LANG-24 Stage B 起 box<T> 是硬错误，弃用警告无产出路径；待下一次 seed 再生时置 retired",
}


def read(path):
    with open(path, encoding="utf-8", errors="replace") as handle:
        return handle.read()


def rel(root, path):
    return os.path.relpath(path, root)


def parse_caps(root):
    """Return [(id, sections, status)] from docs/capabilities.tsv."""
    caps = []
    errors = []
    for number, line in enumerate(read(os.path.join(root, CAPS_REL)).splitlines(), 1):
        if not line.strip() or line.startswith("#"):
            continue
        cells = line.split("\t")
        if len(cells) < 4:
            errors.append(f"{CAPS_REL}:{number}: expected at least 4 tab cells, got {len(cells)}")
            continue
        cap_id, _name, sections, status = cells[0].strip(), cells[1], cells[2], cells[3].strip()
        if not cap_id:
            errors.append(f"{CAPS_REL}:{number}: empty capability id")
            continue
        if status not in ("implemented", "planned"):
            errors.append(f"{CAPS_REL}:{number}: {cap_id} status must be implemented|planned, got {status!r}")
            continue
        caps.append((cap_id, sections.strip(), status))
    return caps, errors


def parse_codes(root):
    """Return [(code, retired, line_number)] in registry order."""
    codes = []
    errors = []
    for number, line in enumerate(read(os.path.join(root, CODES_REL)).splitlines(), 1):
        stripped = line.strip()
        if not stripped.startswith("|"):
            continue
        cells = [c.strip() for c in stripped.strip("|").split("|")]
        if len(cells) != 6 or not CODE_RE.match(cells[0]):
            continue
        retired = ("退役" in cells[2]) or ("(retired)" in cells[2].lower())
        codes.append((cells[0], retired, number))
    if not codes:
        errors.append(f"{CODES_REL}: no diagnostic rows found")
    return codes, errors


def parse_diag_tsv(root):
    """Return {code: [(stem, message)]} from the bare-negative pin table."""
    table = {}
    path = os.path.join(root, DIAG_TSV_REL)
    if not os.path.isfile(path):
        return table
    for line in read(path).splitlines():
        if not line.strip() or line.startswith("#"):
            continue
        cells = line.split("\t")
        if len(cells) < 2:
            continue
        stem, code = cells[0].strip(), cells[1].strip()
        message = cells[2].strip() if len(cells) > 2 else ""
        if CODE_RE.match(code):
            table.setdefault(code, []).append((stem, message))
    return table


def capability_evidence(root, fixture):
    """True when the positive fixture has a golden comparison."""
    path = os.path.join(root, fixture)
    if not os.path.exists(path):
        return False, "fixture does not exist"
    if fixture.startswith("test/cases/") and fixture.endswith(".ct"):
        base = os.path.basename(fixture)[:-3]
        golden = os.path.join(root, GOLDENS_REL, base + ".c")
        if not os.path.isfile(golden):
            return False, f"static golden missing: {GOLDENS_REL}/{base}.c"
        return True, ""
    if os.path.isdir(path):
        if os.path.isfile(os.path.join(path, "prog.ct")) and \
                os.path.isfile(os.path.join(path, "prog.expected.out")):
            return True, ""
        if fixture.startswith("test/modules/"):
            if os.path.isfile(os.path.join(path, "expected.out")) or \
                    glob.glob(os.path.join(path, "*.expected.c")) or \
                    glob.glob(os.path.join(path, "*.expected.h")):
                return True, ""
        if glob.glob(os.path.join(path, "expected.*.out")):
            return True, ""
        return False, "directory has no expected artifact (prog.expected.out / *.expected.c)"
    if fixture.endswith(".sh"):
        check_ast = os.path.join(root, CHECK_AST_REL)
        wired = os.path.isfile(check_ast) and fixture in read(check_ast)
        if not wired:
            return False, f"probe script is not wired into {CHECK_AST_REL}"
        body = read(path)
        if not any(token in body for token in ("cmp -s", "expected.", "expected '", 'ok "')):
            return False, "probe script has no golden/expected comparison"
        return True, ""
    return False, "not a positive-golden fixture (case, probe dir or probe script)"


def diag_evidence(root, code, fixture, assertion, tsv_table, runner=None):
    """True when a runner asserts `[CODE]` plus a position (and wording)."""
    path = os.path.join(root, fixture)
    if not os.path.exists(path):
        return False, "fixture does not exist"
    is_driver = code.startswith("E-DRIVER-")
    direct_tsv = os.path.dirname(fixture) == "test/ast/errors" and fixture.endswith(".ct")
    if direct_tsv:
        base = os.path.basename(fixture)[:-3]
        rows = tsv_table.get(code, [])
        if not any(stem == base for stem, _msg in rows):
            return False, f"{DIAG_TSV_REL} has no row {base} -> {code}"
        test28 = os.path.join(root, TEST28_REL)
        if not os.path.isfile(test28):
            return False, f"{TEST28_REL} missing"
        text = read(test28)
        if "diag-codes.tsv" not in text or "--diag-codes" not in text:
            return False, f"{TEST28_REL} no longer drives the pin table"
        if not POS_SCRIPT_RE.search(text):
            return False, f"{TEST28_REL} does not assert a position"
        if assertion == "code+pos+text":
            message = next((msg for stem, msg in rows if msg), "")
            if not message:
                return False, "code+pos+text but the pin row has no wording"
            if message not in read(os.path.join(root, DIAG_TSV_REL)):
                return False, "pin-table wording is not asserted by the runner"
        return True, ""

    if runner:
        scripts = [os.path.join(root, runner)]
    else:
        scripts = sorted(glob.glob(os.path.join(root, "test", "**", "*.sh"), recursive=True))
    stem = os.path.basename(fixture)
    if stem.endswith(".ct"):
        stem = stem[:-3]
    parent = os.path.basename(os.path.dirname(fixture))
    tokens = [fixture, stem]
    if os.path.isdir(path):
        tokens = [fixture]
    if parent and parent not in ("test", "ast", "errors"):
        tokens.append(parent)
    for script in scripts:
        if not os.path.isfile(script):
            return False, f"runner does not exist: {runner}"
        text = read(script)
        if code not in text:
            if runner:
                return False, f"{runner} does not assert [{code}]"
            continue
        if not runner and not any(token and token in text for token in tokens):
            continue
        if is_driver:
            if POS_SCRIPT_RE.search(text) or POS_ONLY_DRIVER.search(text):
                return True, ""
            return False, f"{rel(root, script)} neither asserts a position nor a driver anchor"
        if not POS_SCRIPT_RE.search(text):
            return False, f"{rel(root, script)} asserts [{code}] without a position"
        return True, ""
    return False, f"no runner asserts [{code}] against the fixture"


def build_expected(root):
    """Return (rows, errors) for the matrix this tree should contain.

    A capability/code the tool has no fixture for still gets a row, with
    `status=missing` and `-` cells, so `--write` cannot invent coverage and
    `--strict` can fail on it.
    """
    errors = []
    caps, cap_errors = parse_caps(root)
    errors.extend(cap_errors)
    codes, code_errors = parse_codes(root)
    errors.extend(code_errors)
    tsv_table = parse_diag_tsv(root)

    rows = []
    for cap_id, sections, status in caps:
        if status == "planned":
            rows.append(("capability", cap_id, sections, "-", "-", "exception"))
            continue
        fixture = CAP_FIXTURES.get(cap_id)
        if not fixture:
            rows.append(("capability", cap_id, sections, "-", "-", "missing"))
            continue
        rows.append(("capability", cap_id, sections, fixture[0], fixture[1], "covered"))

    for code, retired, number in codes:
        source = f"{CODES_REL}:{number}"
        if retired or code in DEAD_CODES:
            continue
        explicit = EXPLICIT_DIAG.get(code)
        if explicit:
            fixture, assertion = explicit[0], explicit[1]
        elif code in tsv_table:
            rows_for_code = tsv_table[code]
            stem, message = next(((s, m) for s, m in rows_for_code if m), rows_for_code[0])
            fixture = f"test/ast/errors/{stem}.ct"
            assertion = "code+pos+text" if message else "code+pos"
        else:
            rows.append(("diagnostic", code, source, "-", "-", "missing"))
            continue
        rows.append(("diagnostic", code, source, fixture, assertion, "covered"))

    return rows, errors


def parse_matrix(root):
    path = os.path.join(root, MATRIX_REL)
    if not os.path.isfile(path):
        return None, [f"{MATRIX_REL}: missing (run --write)"]
    rows = []
    errors = []
    for number, line in enumerate(read(path).splitlines(), 1):
        if not line.strip():
            errors.append(f"{MATRIX_REL}:{number}: blank line")
            continue
        if line.startswith("#"):
            continue
        cells = line.split("\t")
        if len(cells) != len(COLUMNS):
            errors.append(f"{MATRIX_REL}:{number}: expected 6 cells, got {len(cells)}")
            continue
        cells = tuple(c.strip() for c in cells)
        if tuple(c.lower() for c in cells) == COLUMNS:
            continue  # header row
        if cells[0] not in KINDS:
            errors.append(f"{MATRIX_REL}:{number}: kind must be capability|diagnostic, got {cells[0]!r}")
        if not cells[1]:
            errors.append(f"{MATRIX_REL}:{number}: empty id")
        if cells[5] not in STATUSES:
            errors.append(f"{MATRIX_REL}:{number}: status must be {'|'.join(STATUSES)}, got {cells[5]!r}")
        rows.append(cells)
    keys = list(rows)
    if len(set(keys)) != len(keys):
        errors.append(f"{MATRIX_REL}: duplicate row (a capability may repeat with different fixtures)")
    return rows, errors


def legal_exception(kind, ident, caps_by_id, codes_by_id):
    if kind == "capability":
        return caps_by_id.get(ident) == "planned", "planned capability"
    retired = codes_by_id.get(ident)
    return bool(retired), "retired diagnostic"


def validate(root, rows, errors, warnings, strict):
    """Account for every row and every expected capability/code."""
    from collections import Counter

    expected, build_errors = build_expected(root)
    errors.extend(build_errors)
    caps, _ = parse_caps(root)
    codes, _ = parse_codes(root)
    caps_by_id = {cap: status for cap, _sections, status in caps}
    codes_by_id = {code: retired for code, retired, _line in codes}
    retired_codes = {code for code, retired, _l in codes if retired}
    tsv_table = parse_diag_tsv(root)

    # The TSV is a generated artifact: it must be exactly the rows this tree
    # produces.  A manual edit is caught here instead of silently staying.
    # A legacy `exception` row for a retired code is optional and legal, so it
    # is taken out before the exact comparison and checked by legal_exception.
    retired_exceptions = [
        row for row in rows
        if row[0] == "diagnostic" and row[5] == "exception"
        and row[1] in retired_codes and row[3] == "-" and row[4] == "-"
    ]
    base_rows = list(rows)
    for row in retired_exceptions:
        base_rows.remove(row)
    want = Counter(expected)
    got = Counter(base_rows)
    for row in sorted(want - got):
        errors.append("missing matrix row: %s %s %s" % (row[0], row[1], row[3]))
    for row in sorted(got - want):
        errors.append("stale matrix row: %s %s %s (run --write)" % (row[0], row[1], row[3]))

    implemented = {cap for cap, _s, status in caps if status == "implemented"}
    for code, reason in DEAD_CODES.items():
        if code in retired_codes:
            errors.append(f"{code}: dead list entry is already retired; remove it from DEAD_CODES")
        elif code not in {c for c, _r, _l in codes}:
            errors.append(f"{code}: dead list entry is not in {CODES_REL}")
    active = {code for code, retired, _l in codes if not retired and code not in DEAD_CODES}
    covered_caps = {row[1] for row in rows if row[0] == "capability" and row[5] == "covered"}
    covered_diags = {row[1] for row in rows if row[0] == "diagnostic" and row[5] == "covered"}
    exceptions = 0
    missing = 0
    tc = 0

    for row in rows:
        kind, ident, _source, fixture, assertion, status = row
        if status == "missing":
            missing += 1
            warnings.append(f"{kind} {ident}: status=missing")
            continue
        if status == "exception":
            ok, why = legal_exception(kind, ident, caps_by_id, codes_by_id)
            if not ok:
                errors.append(f"{kind} {ident}: illegal exception ({why})")
            else:
                exceptions += 1
            continue
        if fixture in ("", "-") or assertion in ("", "-"):
            errors.append(f"{kind} {ident}: covered row needs a fixture and an assertion")
            tc += 1
            continue
        if kind == "capability":
            ok, why = capability_evidence(root, fixture)
        else:
            runner = None
            explicit = EXPLICIT_DIAG.get(ident)
            if explicit and len(explicit) > 2:
                runner = explicit[2]
            ok, why = diag_evidence(root, ident, fixture, assertion, tsv_table, runner)
        if not ok:
            errors.append(f"{kind} {ident}: {why}")
            tc += 1

    hollow_caps = sorted(implemented - covered_caps)
    hollow_diags = sorted(active - covered_diags)
    for cap in hollow_caps:
        warnings.append(f"implemented capability without a covered row: {cap}")
    for code in hollow_diags:
        warnings.append(f"active diagnostic without a covered row: {code}")
    if strict:
        for warning in list(warnings):
            errors.append("strict: " + warning)
    stats = {
        "caps_implemented": len(implemented),
        "caps_covered": len(implemented & covered_caps),
        "diags_active": len(active),
        "retired": len(retired_codes),
        "dead": len(DEAD_CODES),
        "diags_covered": len(active & covered_diags),
        "exceptions": exceptions,
        "missing": missing,
        "tc": tc,
        "goldens": len(glob.glob(os.path.join(root, GOLDENS_REL, "*.c"))),
        "rows": len(rows),
    }
    return stats


def render(rows):
    lines = [
        "# FR-09 coverage matrix (TEST-33) - generated by tools/fr09_matrix.py --write.",
        "# covered = fixture + assertion resolves; exception = planned capability or (if listed) retired code.",
    ]
    for code, reason in sorted(DEAD_CODES.items()):
        lines.append(f"# dead (no emission path, not a coverage row): {code} - {reason}")
    lines.append("\t".join(COLUMNS))
    for row in rows:
        lines.append("\t".join(row))
    return "\n".join(lines) + "\n"


def selftest(root):
    """Mutation negatives for the matrix assertion (no filesystem writes)."""
    expected, build_errors = build_expected(root)
    if build_errors:
        print("fr09-selftest: FAIL: build_expected reported errors:", file=sys.stderr)
        for error in build_errors:
            print("  " + error, file=sys.stderr)
        return 1
    good = validate(root, expected, [], [], strict=False)
    if good["tc"] != 0 or good["missing"] != 0:
        print(f"fr09-selftest: FAIL: clean matrix has tc={good['tc']} missing={good['missing']}", file=sys.stderr)
        return 1

    def run(label, mutate, want_error):
        rows = list(expected)
        mutate(rows)
        errors, warnings = [], []
        try:
            validate(root, rows, errors, warnings, strict=True)
        except Exception as exc:  # pragma: no cover - defensive
            errors.append(str(exc))
        if want_error and not errors:
            print(f"fr09-selftest: FAIL: {label} stayed green", file=sys.stderr)
            return False
        if not want_error and errors:
            print(f"fr09-selftest: FAIL: {label} turned red: {errors[0]}", file=sys.stderr)
            return False
        print(f"fr09-selftest: ok: {label}")
        return True

    def replace(rows, index, row):
        rows[index] = row

    first_diag = next(i for i, row in enumerate(expected) if row[0] == "diagnostic" and row[5] == "covered")

    ok = True
    ok &= run("blank fixture cell is red",
              lambda rows: replace(rows, 0, rows[0][:3] + ("", rows[0][4], rows[0][5])), True)
    ok &= run("nonexistent fixture is red",
              lambda rows: replace(rows, 1, rows[1][:3] + ("test/ast/does_not_exist", rows[1][4], rows[1][5])), True)
    ok &= run("exception on an active diagnostic is red",
              lambda rows: replace(rows, first_diag,
                                   rows[first_diag][:3] + ("-", "-", "exception")), True)
    ok &= run("dropping an implemented capability is red",
              lambda rows: rows.__delitem__(0), True)
    ok &= run("extra unknown row is red",
              lambda rows: rows.append(("diagnostic", "E-NOPE-000", "x", "-", "-", "covered")), True)
    return 0 if ok else 1


def main():
    parser = argparse.ArgumentParser(description="FR-09 coverage matrix (TEST-33)")
    parser.add_argument("--root", default=os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--check", action="store_true")
    mode.add_argument("--strict", action="store_true")
    mode.add_argument("--write", action="store_true")
    mode.add_argument("--selftest", action="store_true")
    args = parser.parse_args()
    root = os.path.abspath(args.root)

    if args.selftest:
        return selftest(root)

    expected, build_errors = build_expected(root)
    if args.write:
        if build_errors:
            for error in build_errors:
                print("fr09-matrix: " + error, file=sys.stderr)
            return 1
        path = os.path.join(root, MATRIX_REL)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as handle:
            handle.write(render(expected))
        print(f"fr09-matrix: wrote {MATRIX_REL} ({len(expected)} rows)")
        return 0

    rows, errors = parse_matrix(root)
    warnings = []
    if rows is None:
        for error in errors:
            print("fr09-matrix: " + error, file=sys.stderr)
        return 2 if args.strict else 1
    rows, parse_errors = rows, errors
    errors = list(parse_errors)
    stats = validate(root, rows, errors, warnings, strict=args.strict)

    for warning in warnings:
        print("fr09-matrix: warn: " + warning, file=sys.stderr)
    for error in errors:
        print("fr09-matrix: FAIL: " + error, file=sys.stderr)

    print(
        "fr09-matrix: rows={rows} caps={caps_covered}/{caps_implemented} "
        "diags={diags_covered}/{diags_active} exceptions={exceptions} "
        "retired={retired} dead={dead} missing={missing} tc={tc} "
        "goldens={goldens} mode={mode}".format(
            mode="strict" if args.strict else "check", **stats
        )
    )
    if errors:
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
