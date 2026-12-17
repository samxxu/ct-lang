#!/usr/bin/env python3
"""S0 end-to-end demo: merge the model's structure with the scanner's visibility.

`ct build --emit-model <f>` gives structs and fields but reports every field's
visibility as `unknown`. `tools/field_visibility.py` reads the same field's
`pub` from source. This joins them by (struct, field) and emits one record --
that is the "mixed design" S0 has to demonstrate.

Inputs:
    --model <json>     the model file from `--emit-model`
    --source <file.ct> the unit whose fields are being audited

Usage:
    s0_join_demo.py --model m.json --source lib/s.h.ct
    s0_join_demo.py --model m.json --source lib/s.h.ct --json
"""
import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from field_visibility import scan  # noqa: E402


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", required=True)
    ap.add_argument("--source", required=True)
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args()

    model = json.load(open(args.model, encoding="utf-8"))
    by_name = {}
    for m in model.get("structs", []):
        by_name.setdefault(m["name"], []).append(m)

    src = scan(args.source)
    out = []
    for s in src:
        # The model prefixes a namespace ('lib_Conn' for `namespace lib; struct Conn`).
        cand = [m for m in model.get("structs", [])
                if m["name"] == s["struct"] or m["name"].endswith("_" + s["struct"])]
        mfields = {}
        for m in cand:
            for f in m.get("fields", []):
                mfields.setdefault(f["name"], f)
        rows = []
        for f in s["fields"]:
            mf = mfields.get(f["name"])
            rows.append({
                "name": f["name"],
                "type": f["type"],
                "public": f["public"],
                "model_visibility": mf["visibility"] if mf else None,
                "line": mf["loc"]["line"] if mf and mf.get("loc") else None,
            })
        out.append({
            "struct": s["struct"],
            "model_name": cand[0]["name"] if cand else None,
            "fields": rows,
        })

    if args.json:
        json.dump({"schema": "ct.audit", "schema_version": 0,
                   "unit": args.source, "structs": out}, sys.stdout, indent=2)
        sys.stdout.write("\n")
        return 0

    for st in out:
        print("%s  (model name: %s)" % (st["struct"], st["model_name"]))
        for f in st["fields"]:
            print("  %-12s %-10s source=%-8s model=%s"
                  % (f["name"], f["type"],
                     "pub" if f["public"] else "private",
                     f["model_visibility"]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
