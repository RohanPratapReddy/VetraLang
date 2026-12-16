#!/usr/bin/env python3
"""Check the values of constants that tools/ledger_audit.py counts as found because vlib declares the same name.

usage: python3 -I tools/verify_consts.py <rows.tsv> <empty work folder> <goconst binary>

Reference values: gcc (C rows), rustc (libc rows), go/types (Go rows) and the Python modules themselves. A row is
checked against the declarations of its name in the package the audit credits; it is wrong when none of them holds the
reference value.
"""
import collections
import csv
import json
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.dont_write_bytecode = True
import gen_cconst_vtra as cgen
import gen_rust_libc_vtra as rgen

V = os.path.join(ROOT, "vetra/vdk/vre/vlib")
rows_path, work, goconst = sys.argv[1], os.path.abspath(sys.argv[2]), sys.argv[3]
os.makedirs(work, exist_ok=True)

DECL = re.compile(r"^\s*(?:\$pub\s+)?\$(?:const|static):\s*(?:u?int\d+|usize|isize)\s+([A-Za-z_]\w*)\s*<-\s*([^;]+);", re.M)


def evaluate(text, known):
    text = re.sub(r"\s+as\s+\w+", "", text.split("#")[0]).strip()
    text = re.sub(r"\b([A-Za-z_]\w*)\b", lambda m: str(known[m.group(1)]) if m.group(1) in known else m.group(1), text)
    text = text.replace("<&s", "<<").replace(">&s", ">>").replace("//", "/").replace("/", "//")
    if not re.fullmatch(r"[0-9a-fxA-F_\s()+\-*/|&^~<>]+", text):
        return None
    try:
        return int(eval(text, {"__builtins__": {}}))
    except Exception:
        return None


declared = collections.defaultdict(list)     # (package, name) -> values
for folder, _, files in os.walk(os.path.join(V, "_base")):
    package = os.path.relpath(folder, V)
    for name in sorted(files):
        if name.endswith(".vtra"):
            known = {}
            for n, expr in DECL.findall(open(os.path.join(folder, name), errors="replace").read()):
                v = evaluate(expr, known)
                if v is not None:
                    known[n] = v
                    declared[package, n].append((v, name))

csv.field_size_limit(10 ** 9)
rows = [l.rstrip("\n").split("\t") for l in open(rows_path)]
checked = [r for r in rows if len(r) > 10 and r[7] == "found" and r[8] == "constant" and not r[9].startswith("ports/")]
info = {}
for table in {r[0] for r in checked}:
    for x in csv.DictReader(open(os.path.join(ROOT, "docs/std/ledger", table)), delimiter="\t", quoting=csv.QUOTE_NONE):
        info[x["id"]] = x

reference = {}     # row id -> value
# C headers
by_header = collections.defaultdict(list)
for r in checked:
    if r[0] == "c.tsv":
        by_header[r[2]].append(r)
for header, group in sorted(by_header.items()):
    if header.endswith(".h"):
        values = cgen.probe(header, sorted({r[3] for r in group}), work)
        for r in group:
            if r[3] in values:
                reference[r[1]] = values[r[3]]
# the libc crate, on the platform of the row
version = sorted((re.search(r"libc-([\d.]+)$", p).group(1) for p in
                  __import__("glob").glob(os.path.expanduser("~/.cargo/registry/src/*/libc-*"))),
                 key=lambda v: [int(x) for x in v.split(".")])[-1]
sys.path.insert(0, ROOT)
audit = open(os.path.join(ROOT, "tools/ledger_audit.py")).read()
scope = {}
exec(audit[audit.index("def libc_platform"):audit.index("# constants generated per unit")], scope)
libc = [r for r in checked if r[0] == "rust_libraries.tsv" and "library=libc" in info[r[1]]["notes"]]
for platform, target in rgen.TARGETS.items():
    group = [r for r in libc if scope["libc_platform"](r[2]) == platform]
    if group:
        values = rgen.probe(target, sorted({r[3] for r in group}), os.path.join(work, platform), version)
        for r in group:
            if r[3] in values:
                reference[r[1]] = values[r[3]]
# Go and Python: the same evaluators that generate the ports
for lang, command in (("go", [goconst]), ("python", [sys.executable, "-I", os.path.join(ROOT, "tools/port_consts/pyconst.py")])):
    group = [r for r in checked if r[0].startswith(lang)]
    want = collections.defaultdict(list)
    for r in group:
        want[r[2]].append(r[3])
    env = dict(os.environ, GOMODCACHE=os.path.expanduser("~/go/pkg/mod"))
    out = subprocess.run(command, input=json.dumps(want), capture_output=True, text=True, cwd=work, env=env)
    values = json.loads(out.stdout or "{}")
    for r in group:
        entry = values.get(r[2], {}).get(r[3])
        if entry and entry[0] in ("int", "bool"):
            reference[r[1]] = int(entry[1])

result = collections.Counter()
wrong = []
for r in checked:
    values = declared.get((r[9], r[10]))
    if r[1] not in reference:
        result[r[0], "no reference value"] += 1
    elif not values:
        result[r[0], "vlib value not readable"] += 1
    elif any((v - reference[r[1]]) % 2 ** 32 == 0 and (abs(v - reference[r[1]]) in (0, 2 ** 32, 2 ** 64)) for v, _ in values):
        result[r[0], "right"] += 1
    else:
        result[r[0], "WRONG"] += 1
        wrong.append((r[0], r[2], r[3], reference[r[1]], r[9] + "/" + values[0][1], values[0][0]))
for key in sorted(result):
    print("%-22s %-24s %d" % (key[0], key[1], result[key]))
with open(os.path.join(work, "wrong.tsv"), "w") as f:
    f.write("".join("\t".join(map(str, w)) + "\n" for w in wrong))
distinct = {(w[2], w[4], w[5], w[3]) for w in wrong}
print(len(wrong), "rows with a wrong value,", len(distinct), "distinct declarations")
for name, where, have, want in sorted(distinct)[:30]:
    print("  %-28s %s has %d, expected %d" % (name, where, have, want))
