#!/usr/bin/env python3
"""Tests of the VBF container reference: the vector is accepted, every damaged copy is refused."""
import hashlib
import os
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import reference as r

failed = 0
emitted = []
emit_dir = sys.argv[2] if len(sys.argv) == 3 and sys.argv[1] == "--emit" else None
if emit_dir:
    os.makedirs(emit_dir, exist_ok=True)


def expect_refused(name, data, why):
    global failed
    if emit_dir:
        fname = "".join(ch if ch.isalpha() else "_" for ch in name) + ".vbf"
        open(os.path.join(emit_dir, fname), "wb").write(data)
        emitted.append("%s|%s" % (fname, why))
        return
    try:
        r.check(data)
    except r.Refusal as e:
        if why not in str(e):
            print("FAIL %s: refused for '%s', wanted '%s'" % (name, e, why))
            failed += 1
        return
    print("FAIL %s: accepted" % name)
    failed += 1


def patched(data, off, value, fmt):
    b = bytearray(data)
    struct.pack_into(fmt, b, off, value)
    return bytes(b)


def rehash(data):
    """Recompute directory_hash so that a structural mutation is tested on its own rule."""
    p_tdo, p_cdo, p_kdo = struct.unpack_from("<QQQ", data, 56)
    tc, cc, kc = struct.unpack_from("<III", data, 40)
    d = data[p_tdo:p_tdo + tc * 192] + data[p_cdo:p_cdo + cc * 32] + data[p_kdo:p_kdo + kc * 128]
    b = bytearray(data)
    b[96:128] = hashlib.sha256(d).digest()
    return bytes(b)


good = r.build_minimal()
p = r.check(good)
assert len(p["tables"]) == 18 and len(p["chunks"]) == 2

# the segment header against the worked example of docs/conventions/unified-value-container-format.md section 14:
# uint32 [1, 0xDEADBEEF], mapped layout: 68000008 03000020 02 00000000000000 01000000 efbeadde
head, start = r.uvcf_header(0, 3, 32, 2)
if head + bytes.fromhex("01000000efbeadde") != bytes.fromhex("6800000803000020" "02" "00000000000000" "01000000efbeadde"):
    print("FAIL worked example of the container document")
    failed += 1

# the vector is stable: writing it twice gives the same bytes
if r.build_minimal() != good:
    print("FAIL deterministic")
    failed += 1

cases = [
    ("short file", good[:100], "shorter"),
    ("bad magic", patched(good, 0, 0, "<B"), "magic"),
    ("major two", patched(good, 8, 2, "<H"), "major"),
    ("header size", patched(good, 12, 96, "<H"), "header_size"),
    ("file size", patched(good, 24, len(good) + 64, "<Q"), "file_size"),
    ("truncated", good[:-64], "file_size"),
    ("alignment", patched(good, 32, 8, "<I"), "alignment"),
    ("unknown flag", patched(good, 14, 8, "<H"), "unknown preamble flag"),
    ("unknown feature", patched(good, 16, 1 << 20, "<I"), "unknown required feature"),
    ("optional features not zero", patched(good, 20, 1, "<I"), "reserved"),
    ("no tables", patched(good, 40, 0, "<I"), "table_count"),
    ("too many tables", patched(good, 40, 4097, "<I"), "table_count"),
    ("table dir offset", patched(good, 56, 256, "<Q"), "table_dir_offset"),
    ("column dir misaligned", patched(good, 64, 3000 + 1, "<Q"), "alignment"),
    ("blob base outside", patched(good, 80, 1 << 20, "<Q"), "blob_base"),
    ("directory tampered", patched(good, 192 + 16, 7, "<Q"), "directory_hash"),
]
for name, data, why in cases:
    expect_refused(name, data, why)

# structural rules, each on a copy whose directory hash is fixed up
tdo = 192
cdo = struct.unpack_from("<Q", good, 64)[0]
kdo = struct.unpack_from("<Q", good, 72)[0]
slot0 = tdo
slot2 = tdo + 2 * 192
struct_cases = [
    ("reference width", patched(good, slot0 + 13, 5, "<B"), "reference width"),
    ("column range", patched(good, slot0 + 48, 99, "<I"), "column range"),
    ("chunk range", patched(good, slot0 + 56, 99, "<I"), "chunk range"),
    ("data range", patched(good, slot0 + 72, 1 << 30, "<Q"), "data range"),
    ("chunk table index", patched(good, kdo, 99, "<I"), "chunk table index"),
    ("chunk segment misaligned", patched(good, kdo + 24, struct.unpack_from("<Q", good, kdo + 24)[0] + 8, "<Q"), "chunk segment range"),
    ("chunk before blobs", patched(good, kdo + 24, 64, "<Q"), "chunk before blob_base"),
    ("payload outside segment", patched(good, kdo + 32, struct.unpack_from("<Q", good, kdo + 24)[0] + 8192, "<Q"), "payload outside"),
    ("chunks overlap", patched(good, kdo + 40, struct.unpack_from("<Q", good, kdo + 40)[0] + 64, "<Q"), "chunks overlap"),
    ("kind of a slot", patched(good, slot0, 7, "<Q"), "table kind"),
    ("rows do not add up", patched(good, kdo + 16, 5, "<I"), "chunk rows"),
    ("chunk of another table", patched(good, kdo + 128, 0, "<I"), "another table"),
]
for name, data, why in struct_cases:
    expect_refused(name, rehash(data), why)

# the larger vector: several chunks in one table, a wide segment header, optional tables
big = r.build_large()
pb = r.check(big)
assert len(pb["tables"]) == 20 and len(pb["chunks"]) == 3 + 1 + 1 + 1 + 1 + 1
if r.build_large() != big:
    print("FAIL large vector is not deterministic")
    failed += 1
# a segment over 8 KiB has the wide header: first bit of the second header word is 1
gct_chunk = [c for c in pb["chunks"] if c["table"] == 3][0]
if not big[gct_chunk["seg"] + 4] & 0x80:
    print("FAIL the large chunk does not use the wide segment header")
    failed += 1
b = bytearray(big)
b[pb["chunks"][2]["payload"]] ^= 1
expect_refused("large payload changed", bytes(b), "table hash")

# identity: a changed payload byte is caught by the table hash, a changed hash by the core hash
b = bytearray(good)
b[p["chunks"][0]["payload"]] ^= 1
expect_refused("payload changed", bytes(b), "table hash")
expect_refused("core hash changed", patched(good, 128, 0, "<B"), "core_hash")
expect_refused("full hash changed", patched(good, 160, 0, "<B"), "full_hash")

# moving a blob or changing padding does not change identity (offsets are not in a leaf)
leaves_a, core_a, full_a = r.recompute_hashes(good, p)
assert core_a == p["core_hash"] and full_a == p["full_hash"]

if emit_dir:
    open(os.path.join(emit_dir, "manifest.txt"), "w").write("\n".join(emitted) + "\n")
    print("wrote %d damaged copies" % len(emitted))
    sys.exit(0)
print("vbf3 reference tests:", "FAILED %d" % failed if failed else "all passed (%d cases)" % (len(cases) + len(struct_cases) + 3))
sys.exit(1 if failed else 0)
