#!/usr/bin/env python3
"""Print {unit: [name]} for the constant-like rows of a language that tools/ledger_audit.py reports missing.

usage: python3 -I tools/port_consts/want.py <rows.tsv> <language>
"""
import collections
import csv
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
csv.field_size_limit(10 ** 9)
missing = {l.split("\t")[1] for l in open(sys.argv[1]) if l.split("\t")[7] == "missing"}
want = collections.defaultdict(list)
for table in ("%s.tsv" % sys.argv[2], "%s_libraries.tsv" % sys.argv[2]):
    path = os.path.join(ROOT, "docs/std/ledger", table)
    if os.path.exists(path):
        for r in csv.DictReader(open(path), delimiter="\t", quoting=csv.QUOTE_NONE):
            if r["id"] in missing and r["kind"] in ("constant", "variable", "enumerator", "property"):
                want[r["unit"]].append(r["name"])
json.dump(want, sys.stdout)
