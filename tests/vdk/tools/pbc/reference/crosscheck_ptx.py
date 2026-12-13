#!/usr/bin/env python3
"""Compares the instructions of the PTX rows with the PTX that LLVM's NVPTX back end writes for programs that use the same operations. A row is confirmed when
every instruction of it has the same name and modifiers (for example "add.rn.f32") as an instruction in the LLVM output. It says nothing about the rows LLVM
was not asked to write. usage: crosscheck_ptx.py <dump.tsv of ptx.vref> <llvm.ptx> [<llvm.ptx> ...]"""
import re, sys
seen = set()
for path in [a for a in sys.argv[2:] if a != "--list"]:
    for line in open(path):
        m = re.match(r"\s*(?:@%p\d+\s+)?([a-z_0-9]+(?:\.[a-z_0-9]+)*)\s", line.rstrip(";\n") + " ")
        if m and not line.strip().startswith((".", "//")): seen.add(m.group(1))
confirmed = unconfirmed = 0
confirmed_keys = []
missing = []
for line in open(sys.argv[1]):
    f = line.rstrip("\n").split("\t")
    if len(f) < 6 or f[1] != "row" or f[2] != "1": continue
    names = [re.match(r"\s*(?:@\{[a-z]\}\s+)?([a-z_0-9]+(?:\.[a-z_0-9]+)*)", l).group(1) for l in f[5].split("\\n") if l.strip()]
    if all(n in seen or n in ("ret", "bra", "call", "trap") for n in names): confirmed += 1; confirmed_keys.append(f[0])
    else: unconfirmed += 1; missing.append((f[0], [n for n in names if n not in seen]))
print("%d rows have every instruction confirmed by LLVM output, %d have not" % (confirmed, unconfirmed))
if "--list" in sys.argv: print("CONFIRMED " + " ".join(sorted(confirmed_keys)))
for k, n in missing: print("  not confirmed:", k, n)
