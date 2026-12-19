#!/usr/bin/env python3
"""S1b: classify annotated entry functions as D-070 kind `entry`."""
import sys


def apply(data):
    for unit in data.get("units", []):
        for fn in unit.get("functions", []):
            if fn.get("kind") != "free":
                continue
            anns = fn.get("annotations") or []
            if any(a.startswith("ct-free: entry") for a in anns):
                fn["kind"] = "entry"
    return data


if __name__ == "__main__":
    print("audit_function_entry: use apply() from ct_audit_all.py")
    sys.exit(0)
