#!/usr/bin/env python3
"""Compares the opcode and word count of the SPIR-V rows (the "@word" rows of spirv.vref) with the instructions in SPIR-V binaries that LLVM's SPIR-V back end wrote
(clang --target=spirv64 -c -x ir). A row is confirmed when an instruction with the same opcode and the same number of words is in a binary. Prints the confirmed keys
with --list. usage: crosscheck_spirv.py <dump.tsv of spirv.vref> <file.spv> [<file.spv> ...] [--list]"""
import struct, sys
seen = set()
for path in [a for a in sys.argv[2:] if a != "--list"]:
    w = struct.unpack("<%dI" % (len(open(path, "rb").read()) // 4), open(path, "rb").read())
    assert w[0] == 0x07230203, "not a SPIR-V binary"
    i = 5
    while i < len(w):
        n, op = w[i] >> 16, w[i] & 0xffff
        seen.add((op, n)); i += max(n, 1)
confirmed, other, missing = [], [], []
for line in open(sys.argv[1]):
    f = line.rstrip("\n").split("\t")
    if len(f) < 6 or not f[0].endswith("@word"): continue
    op, n = [int(x) for x in f[5].split()]
    key = f[0][:-5]
    if (op, n) in seen: confirmed.append(key)
    elif any(o == op for o, _ in seen): other.append((key, op, n, sorted(c for o, c in seen if o == op)))
    else: missing.append(key)
print("%d rows confirmed (opcode and word count), %d have the opcode with another word count, %d are not in the binaries" % (len(confirmed), len(other), len(missing)))
for k, op, n, c in other: print("  word count differs:", k, op, "mine", n, "binaries", c)
if "--list" in sys.argv: print("CONFIRMED " + " ".join(sorted(confirmed)))
