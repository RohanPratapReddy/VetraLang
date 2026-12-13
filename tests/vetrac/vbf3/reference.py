#!/usr/bin/env python3
"""Reference writer, reader and validator for the VBF container (major 3).

Independent of the Vetra tools: it is written from docs/platform/vbf/37-v3-unified-container.md alone,
so the Vetra library can be tested against its bytes.  Standard library only.

Usage:
  reference.py write <out.vbf>      write the minimal vector
  reference.py check <file.vbf>     validate a file (section 13 of the document) and print its hashes
"""
import hashlib
import struct
import sys

MAGIC = bytes([0x89, 0x56, 0x42, 0x46, 0x0D, 0x0A, 0x1A, 0x0A])
PREAMBLE = 192
TABLE_REC = 192
COLUMN_REC = 32
CHUNK_REC = 128
ALIGN = 64
SLOT_COUNT = 18

# table kind words: [class 0x05 | header:24 | sub_domain:16 | kind:16]
def kind_word(sub, kind):
    return (0x05 << 56) | (sub << 16) | kind

GMT = kind_word(0, 1)
GMI = kind_word(0, 2)
BIND = kind_word(0, 3)
GTT = kind_word(1, 1)
GCT = kind_word(1, 2)
GIT = kind_word(1, 3)
GVT = kind_word(1, 4)
GFT = kind_word(1, 5)
GAT = kind_word(1, 6)
GRA = kind_word(1, 7)
GBH = kind_word(1, 8)
GOT = kind_word(2, 1)
GOW = kind_word(2, 2)
GDK = kind_word(2, 3)
GSH = kind_word(2, 4)
GSO = kind_word(2, 5)
GDB = kind_word(1, 9)
GDR = kind_word(1, 10)

SLOTS = [GMT, GMI, GTT, GCT, GIT, GVT, GFT, GOT, GAT, GRA, GBH, BIND, GOW, GDK, GSH, GSO, GDB, GDR]
CORE_SLOTS = set(range(18))

# table flag bits
T_CORE = 1 << 0

# feature bits that this reference knows (the VBF feature bits; bit 12 is DCV)
KNOWN_FEATURES = 0x0003FFFF


def align_up(v, a=ALIGN):
    return (v + a - 1) // a * a


# ---------------------------------------------------------------- UVCF segments (mapped layout)
def uvcf_header(domain, subtype, n_bits, k, run_meta_extra=0):
    """Fixed part and count field of a mapped (align 3, little endian) segment.
    Returns (bytes up to the payload start, payload start offset)."""
    run_meta = (3 << 13) | (1 << 11) | run_meta_extra
    width = max(1, k.bit_length())
    b = (width + 7) // 8 * 8
    word0 = (run_meta << 16) | b
    if n_bits > 0xFFFF:  # mode 1: base domains only, N in 24 bits
        assert domain < 8 and n_bits < (1 << 24)
        word1 = (1 << 31) | (domain << 28) | (subtype << 24) | n_bits
    else:
        word1 = ((domain & 7) << 28) | (subtype << 24) | ((domain >> 3) << 21) | n_bits
    head = struct.pack(">II", word0, word1) + k.to_bytes(b // 8, "little")
    return head + bytes(align_up(len(head), 8) - len(head)), align_up(len(head), 8)


def uvcf_byte_run(data):
    """A byte scalar run (domain 0, subtype 1, N = 8) of the given bytes."""
    head, _ = uvcf_header(0, 1, 8, len(data))
    return head + data + bytes(align_up(len(data), 8) - len(data))


# ---------------------------------------------------------------- records
def table_record(kind, flags, lookup, ref_width, row_split, codec, row_count, first_id, last_id,
                 row_size, column_count, first_column, chunk_count, first_chunk, rows_per_chunk,
                 data_offset, data_end, raw_size, cardinality, alignment, leaf):
    r = struct.pack("<QIBBBB QQQ IIIII I QQQQ Q Q Q I I 32s 32s",
                    kind, flags, lookup, ref_width, row_split, codec,
                    row_count, first_id, last_id,
                    row_size, column_count, first_column, chunk_count, first_chunk,
                    rows_per_chunk, data_offset, data_end, raw_size, cardinality,
                    0, 0, 0, alignment, 0, leaf, bytes(32))
    return r


def column_record(column_id, width_bits, offset_in_row, name=0):
    return struct.pack("<IHHIBBBBIIIHH", column_id, 0, width_bits, offset_in_row,
                       0, 0, 0, 0, 0xFFFFFFFF, name, 0xFFFFFFFF, 1, 0)


def chunk_record(table, chunk_id, first_row, row_count, seg_offset, payload_offset,
                 stored_length, raw_length, short_hash):
    return struct.pack("<IIQIIQQQQQQQ8s40s", table, chunk_id, first_row, row_count, 0,
                       seg_offset, payload_offset, stored_length, raw_length, 0, 0, 0,
                       short_hash, bytes(40))


# ---------------------------------------------------------------- the minimal vector
# GMT (one row of 32 bytes) and GTT (two rows of 16 bytes); every other table is empty.
GMT_COLUMNS = [(16, 0), (16, 2), (16, 4), (8, 8), (8, 9), (16, 10), (16, 12), (32, 16), (32, 20)]
GTT_COLUMNS = [(8, 0), (8, 1), (32, 4), (32, 8), (32, 12)]


def gmt_row():
    # version 0.0.1, profile 1 release, endian 0 little, pointer width 64, language 6, entry 0, flags library
    return struct.pack("<HHHHBBHHHII8s", 0, 0, 1, 0, 1, 0, 64, 6, 0, 0, 1, bytes(8))


def gtt_rows():
    # tag 1 int, aux 32 ; tag 9 void
    return (struct.pack("<BBHIII", 1, 0, 0, 32, 0, 0) + struct.pack("<BBHIII", 9, 0, 0, 0, 0, 0))


def leaf_hash(kind, core, row_count, row_size, columns, payloads):
    h = hashlib.sha256()
    h.update(b"VBF3leaf")
    h.update(struct.pack("<QIQI", kind, 1 if core else 0, row_count, row_size))
    h.update(columns)
    for p in payloads:
        h.update(p)
    return h.digest()


def build(spec, required=0x800, flags=2):
    """spec: {slot: (kind, table_flags, row_size, [(width_bits, offset)], [(rows, payload bytes)])}.
    Slots 0 to 17 are core; 18 and up are optional tables in ascending kind."""
    for slot in range(SLOT_COUNT):
        if slot not in spec:
            spec[slot] = (SLOTS[slot], T_CORE, 0, [], [])
    slots = sorted(spec)
    columns = b""
    first_column = {}
    for slot in slots:
        cols = spec[slot][3]
        first_column[slot] = len(columns) // COLUMN_REC if cols else 0
        for i, (w, off) in enumerate(cols):
            columns += column_record(i, w, off)
    chunk_total = sum(len(spec[s][4]) for s in slots)
    table_dir_off = PREAMBLE
    column_dir_off = align_up(table_dir_off + len(slots) * TABLE_REC)
    chunk_dir_off = align_up(column_dir_off + len(columns))
    blob_base = align_up(chunk_dir_off + chunk_total * CHUNK_REC)

    blobs = b""
    chunk_recs = b""
    cursor = blob_base
    chunk_index = 0
    info = {}
    for slot in slots:
        kind, tflags, rsize, cols, chunks = spec[slot][:5]
        rows_before = 0
        first_chunk = chunk_index
        first_off = cursor
        for ci, (rows, payload) in enumerate(chunks):
            run = uvcf_byte_run(payload)
            run_head, _ = uvcf_header(0, 1, 8, len(payload))
            head, _ = uvcf_header(5, 0, len(run) * 8, 1)
            seg = head + run
            stored = align_up(len(seg))
            seg += bytes(stored - len(seg))
            chunk_recs += chunk_record(slot, ci, rows_before + 1, rows, cursor, cursor + len(head) + len(run_head),
                                       stored, len(payload), hashlib.sha256(payload).digest()[:8])
            blobs += seg
            cursor += stored
            rows_before += rows
            chunk_index += 1
        info[slot] = (first_chunk, first_off, cursor, rows_before)
    file_size = cursor

    recs = b""
    leaves = {}
    for slot in slots:
        kind, tflags, rsize, cols, chunks = spec[slot][:5]
        extra = spec[slot][5] if len(spec[slot]) > 5 else {}
        first_chunk, d_off, d_end, rows = info[slot]
        colbytes = columns[first_column[slot] * COLUMN_REC:(first_column[slot] + len(cols)) * COLUMN_REC]
        leaf = leaf_hash(kind, tflags & T_CORE, rows, rsize, colbytes, [p for _, p in chunks])
        leaves[slot] = leaf
        if chunks:
            recs += table_record(kind, tflags, extra.get("lookup", 0), extra.get("ref_width", 0), 0, 0, rows, 1, rows, rsize, len(cols), first_column[slot],
                                 len(chunks), first_chunk, 0, d_off, d_end, sum(len(p) for _, p in chunks), 0, 8, leaf)
        else:
            recs += table_record(kind, tflags, 0, 0, 0, 0, 0, 0, 0, rsize, len(cols), first_column[slot],
                                 0, 0, 0, 0, 0, 0, 0, 8, leaf)
    directory_hash = hashlib.sha256(recs + columns + chunk_recs).digest()
    core = hashlib.sha256(b"VBF3core" + struct.pack("<HIH", 3, required, flags & 2))
    for slot in slots:
        if spec[slot][1] & T_CORE:
            core.update(leaves[slot])
    core_hash = core.digest()
    full = hashlib.sha256(b"VBF3full" + struct.pack("<HH", 0, flags) + core_hash)
    for slot in sorted((s for s in slots if not spec[s][1] & T_CORE), key=lambda s: spec[s][0]):
        full.update(leaves[slot])
    pre = MAGIC + struct.pack("<HHHH II Q I I III I QQQQ Q", 3, 0, PREAMBLE, flags, required, 0, file_size,
                              ALIGN, 0, len(slots), len(columns) // COLUMN_REC, chunk_total, 0,
                              table_dir_off, column_dir_off, chunk_dir_off, blob_base, 0)
    pre += directory_hash + core_hash + full.digest()
    assert len(pre) == PREAMBLE, len(pre)
    out = bytearray(file_size)
    out[0:PREAMBLE] = pre
    out[table_dir_off:table_dir_off + len(recs)] = recs
    out[column_dir_off:column_dir_off + len(columns)] = columns
    out[chunk_dir_off:chunk_dir_off + len(chunk_recs)] = chunk_recs
    out[blob_base:blob_base + len(blobs)] = blobs
    return bytes(out)


def pattern(n, salt):
    """The test payloads: byte i is (i * 7 + salt) mod 256."""
    return bytes((i * 7 + salt) & 255 for i in range(n))


def build_minimal():
    return build({0: (GMT, T_CORE, 32, [(w, o) for w, o in GMT_COLUMNS], [(1, gmt_row())]),
                  2: (GTT, T_CORE, 16, [(w, o) for w, o in GTT_COLUMNS], [(2, gtt_rows())])})


GCT_COLUMNS = [(8, 0), (32, 4), (64, 8), (64, 16)]
NAME_COLUMNS = [(8, 0), (8, 1), (32, 4), (32, 8), (32, 12)]


def build_large():
    """Several chunks in one table, a chunk over 8 KiB (the wide segment header), a table of bytes
    with no row size, and two optional tables."""
    return build({
        0: (GMT, T_CORE, 32, GMT_COLUMNS, [(1, gmt_row())]),
        2: (GTT, T_CORE, 16, GTT_COLUMNS, [(2, pattern(32, 2)), (3, pattern(48, 12)), (1, pattern(16, 22))]),
        3: (GCT, T_CORE, 24, GCT_COLUMNS, [(700, pattern(16800, 3))]),
        10: (GBH, T_CORE, 0, [], [(100, pattern(100, 5))]),
        18: (kind_word(3, 1), 2, 16, NAME_COLUMNS[:4], [(4, pattern(64, 6))]),
        19: (kind_word(3, 2), 2, 0, [], [(40, pattern(40, 8))]),
    })


# ---------------------------------------------------------------- reader and validator
class Refusal(Exception):
    pass


def need(cond, msg):
    if not cond:
        raise Refusal(msg)


def parse(data):
    need(len(data) >= PREAMBLE, "shorter than the preamble")
    need(data[:8] == MAGIC, "bad magic")
    (major, minor, hsize, flags, req, opt, fsize, align, _r, tcount, ccount, kcount, _r2,
     tdo, cdo, kdo, base, _r3) = struct.unpack_from("<HHHH II Q I I III I QQQQ Q", data, 8)
    need(major == 3, "major %d is not 3" % major)
    need(hsize == PREAMBLE, "header_size")
    need(fsize == len(data), "file_size differs from the real size")
    need(align == ALIGN, "alignment")
    need(flags & ~7 == 0, "unknown preamble flag")
    need(req & ~KNOWN_FEATURES == 0, "unknown required feature")
    need(opt == 0 and _r == 0 and _r2 == 0 and _r3 == 0, "reserved field not zero")
    need(0 < tcount <= 4096, "table_count")
    need(tdo == PREAMBLE, "table_dir_offset")
    need(cdo % 64 == 0 and kdo % 64 == 0 and base % 64 == 0, "directory alignment")
    need(tdo + tcount * TABLE_REC <= cdo, "table directory overlaps the next array")
    need(cdo + ccount * COLUMN_REC <= kdo, "column directory overlaps the next array")
    need(kdo + kcount * CHUNK_REC <= base, "chunk directory overlaps the blobs")
    need(base <= len(data), "blob_base outside the file")
    directory = (data[tdo:tdo + tcount * TABLE_REC] + data[cdo:cdo + ccount * COLUMN_REC] +
                 data[kdo:kdo + kcount * CHUNK_REC])
    need(hashlib.sha256(directory).digest() == data[96:128], "directory_hash")
    tables = []
    for i in range(tcount):
        t = data[tdo + i * TABLE_REC:tdo + (i + 1) * TABLE_REC]
        (kind, tflags, lookup, refw, rsplit, codec, rows, first_id, last_id, rsize, ncol, fcol,
         nchunk, fchunk, rpc, doff, dend, raw, card) = struct.unpack_from("<QIBBBB QQQ IIIII I QQQQ", t, 0)
        tables.append(dict(kind=kind, flags=tflags, rows=rows, first_id=first_id, last_id=last_id,
                           row_size=rsize, ncol=ncol, fcol=fcol, nchunk=nchunk, fchunk=fchunk,
                           rpc=rpc, doff=doff, dend=dend, raw=raw, ref_width=refw, hash=t[128:160]))
        if i < SLOT_COUNT:
            need(kind == SLOTS[i], "table kind")
        else:
            need((kind >> 56) == 5 and tflags & 2, "table kind")
        need(refw in (0, 1, 2, 3, 4), "reference width")
        need(fcol + ncol <= ccount, "column range")
        need(fchunk + nchunk <= kcount, "chunk range")
        need(nchunk == 0 or (doff % 64 == 0 and base <= doff <= dend <= len(data)), "data range")
    chunks = []
    for i in range(kcount):
        c = data[kdo + i * CHUNK_REC:kdo + (i + 1) * CHUNK_REC]
        (tb, cid, frow, crow, cflags, seg, poff, stored, rawlen) = struct.unpack_from("<IIQIIQQQQ", c, 0)
        need(tb < tcount, "chunk table index")
        need(seg % 64 == 0 and stored % 64 == 0 and seg + stored <= len(data), "chunk segment range")
        need(seg >= base, "chunk before blob_base")
        need(seg <= poff and poff + rawlen <= seg + stored, "payload outside its segment")
        chunks.append(dict(table=tb, id=cid, first=frow, rows=crow, seg=seg, payload=poff, stored=stored, raw=rawlen))
    previous_end = base
    for c in chunks:
        need(c["seg"] >= previous_end, "chunks overlap")
        previous_end = c["seg"] + c["stored"]
    for t in tables:
        mine = chunks[t["fchunk"]:t["fchunk"] + t["nchunk"]]
        need(sum(c["rows"] for c in mine) == t["rows"], "chunk rows do not add up")
        need(all(c["table"] == tables.index(t) for c in mine), "chunk belongs to another table")
    return dict(major=major, minor=minor, flags=flags, required=req, tables=tables, chunks=chunks,
                directory_hash=data[96:128], core_hash=data[128:160], full_hash=data[160:192],
                columns=data[cdo:cdo + ccount * COLUMN_REC])


def recompute_hashes(data, p):
    leaves = {}
    for slot, t in enumerate(p["tables"]):
        core = bool(t["flags"] & T_CORE)
        cols = p["columns"][t["fcol"] * COLUMN_REC:(t["fcol"] + t["ncol"]) * COLUMN_REC]
        payloads = [data[c["payload"]:c["payload"] + c["raw"]] for c in p["chunks"][t["fchunk"]:t["fchunk"] + t["nchunk"]]]
        if t["kind"]:
            leaves[slot] = leaf_hash(t["kind"], core, t["rows"], t["row_size"], cols, payloads)
    core = hashlib.sha256(b"VBF3core" + struct.pack("<HIH", p["major"], p["required"], p["flags"] & 2))
    for slot, t in enumerate(p["tables"]):
        if t["flags"] & T_CORE:
            core.update(leaves[slot])
    core = core.digest()
    full = hashlib.sha256(b"VBF3full" + struct.pack("<HH", p["minor"], p["flags"]) + core)
    for slot, t in sorted(enumerate(p["tables"]), key=lambda x: x[1]["kind"]):
        if t["kind"] and not t["flags"] & T_CORE:
            full.update(leaves[slot])
    return leaves, core, full.digest()


def check(data):
    p = parse(data)
    leaves, core, full = recompute_hashes(data, p)
    for slot, t in enumerate(p["tables"]):
        if t["kind"]:
            need(leaves[slot] == t["hash"], "table hash, slot %d" % slot)
    need(core == p["core_hash"], "core_hash")
    need(full == p["full_hash"], "full_hash")
    return p


if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "write":
        open(sys.argv[2], "wb").write(build_minimal())
    elif len(sys.argv) == 3 and sys.argv[1] == "write_large":
        open(sys.argv[2], "wb").write(build_large())
    elif len(sys.argv) == 3 and sys.argv[1] == "check":
        try:
            p = check(open(sys.argv[2], "rb").read())
        except Refusal as e:
            print("refused:", e)
            sys.exit(1)
        print("ok core_hash", p["core_hash"].hex())
        print("   full_hash", p["full_hash"].hex())
    else:
        print(__doc__)
        sys.exit(2)
