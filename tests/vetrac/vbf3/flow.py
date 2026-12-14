#!/usr/bin/env python3
"""Reference coding of the FLOW section of version 2 as the operation tables of major 3 (step D of the build plan).

An operation is its opcode and the numbers of its operand template, in stream order.  Each number has a kind:
  0 value      a distance back to a value (ULEB)
  1 item       an index into the item table GDK: a type, a signed or unsigned immediate, an entity, a constant, raw bytes
  2 edge       a block edge: zigzag delta, has-arguments flag and argument count in one number; its arguments follow as values
A shape is the opcode word plus those numbers; shapes are numbered once per module (GSH, GSO); a chunk of whole functions
codes each operation as one byte, the position of its shape in the chunk's table of the most used shapes, or an escape
(section 10 of docs/platform/vbf/37-v3-unified-container.md).  A reader needs the three encodings and nothing else: no
per-opcode templates.  Standard library only.

  flow.py roundtrip <file.vbf>      FLOW -> tables -> FLOW, byte for byte; prints sizes
"""
import struct
import sys
import os
import collections

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import reference as r
import transcode as tc
from transcode import Refuse, need, uleb, sleb, put_uleb, put_sleb

CLASS_WORD = 0x20  # core operations: class 0x20, payload = the opcode of version 2 (provisional until the registry names them)

# ---- operand templates (docs/platform/vbf/6 section 2; the same table as fl_tmpl in recovery_core.vtra)
TMPL = {}
def _t(ops, t):
    for o in ops:
        TMPL[o] = t
_t([0x0C], "s")
_t(list(range(0xC3, 0xD0)) + [0xAC], "vs")
_t([0xAA, 0x00, 0x08, 0x2F, 0x43, 0x6E, 0x6F, 0x82], "v")
_t([0xAB, 0xBD], "vv")
_t([0x0B, 0x04], "")
_t([0x09], "b")
_t([0xBE], "vb")
_t([0xB0], "tv")
_t([0xB1, 0xBB], "vu")
_t([0xB2, 0xBC], "vvu")
_t([0xB3], "vvtU")
_t([0xB4], "bv")
_t([0xB9], "vvv")
_t([0xB5], "tvvvv")
_t([0xB6], "vvvv")
_t([0xB7], "tvvvm")
_t([0xB8], "vvvm")
_t([0x10], "ts")
_t([0x13], "t")
_t([0x14], "C")
_t([0x15, 0x16], "X")
_t(list(range(0x18, 0x1D)), "s")
_t(list(range(0x20, 0x2F)) + list(range(0x30, 0x34)) + [0x3C, 0x3D] + list(range(0x40, 0x43)) + list(range(0x44, 0x4C)) + list(range(0x58, 0x62)) + [0x8C], "vv")
_t([0x62], "bvv")
_t(list(range(0x68, 0x6D)), "fvv")
_t([0x70], "fv")
_t([0x71] + list(range(0x78, 0x82)) + [0x83, 0xBF], "tv")
_t([0x88], "tvm")
_t([0x89], "vvm")
_t([0x8D, 0x8F], "vvvm")
_t([0x90], "tb")
_t([0x98], "tvo")
_t([0x99, 0x9A, 0x9C], "vvo")
_t([0x9B], "vvvoo")
_t([0xA6], "o")
_t([0xC0, 0x05], "XL")
_t([0xC1, 0x0A], "vtL")
_t([0x06], "XLEE")
_t([0x07], "vtLEE")
SPECIAL_EDGE = {0x01: "E", 0x02: "vEE"}
for _o in range(0xE8, 0xF2):
    SPECIAL_EDGE[_o] = "vvEE"
for _o in range(0xF2, 0xFC):
    SPECIAL_EDGE[_o] = "vsEE"
SWITCH, FCONST = 0x03, 0x12
FLOAT_BYTES = {0: 2, 1: 2, 2: 4, 3: 8, 4: 10, 5: 16}

# item classes of GDK
IT_TYPE, IT_SIGNED, IT_UNSIGNED, IT_BYTE, IT_ENTITY, IT_CONST, IT_RAW, IT_RAW_HIGH = 1, 2, 3, 4, 5, 6, 7, 8

K_VALUE, K_ITEM, K_EDGE = 0, 1, 2


class Op:
    __slots__ = ("opcode", "nums")  # nums: list of (kind, value) or, for an item, (K_ITEM, (cls, a, b, c, extra))

    def __init__(self, opcode):
        self.opcode = opcode
        self.nums = []


def parse_flow(flow, float_kinds):
    """FLOW payload -> list of functions, each a list of Op. float_kinds: type id -> float kind (for fconst)."""
    funcs = []
    p = 0
    while p < len(flow):
        n, q = uleb(flow, p)
        body = flow[q:q + n]
        need(len(body) == n, "function body past the end")
        funcs.append(parse_body(body, float_kinds))
        p = q + n
    return funcs


def parse_body(body, float_kinds):
    p = 0
    ops = []
    block = 0      # the block being read
    params = {}    # block -> the number of arguments its first edge gave; a later edge repeats them with no count
    n = len(body)
    while p < n:
        o = Op(body[p])
        p += 1
        nums = o.nums

        def val():
            nonlocal p
            x, p = uleb(body, p)
            nums.append((K_VALUE, x))

        def item(cls, a, b=0, c=0, extra=0):
            nums.append((K_ITEM, (cls, a, b, c, extra)))

        def edge():
            nonlocal p
            e, p = uleb(body, p)
            has = e & 1
            zz = e >> 1
            args = []
            target = block + 1 + ((zz >> 1) if zz % 2 == 0 else -((zz + 1) >> 1))
            if has:
                na, p = uleb(body, p)
                for _ in range(na):
                    x, p = uleb(body, p)
                    args.append(x)
                params[target] = na
            else:
                for _ in range(params.get(target, 0)):
                    x, p = uleb(body, p)
                    args.append(x)
            need(len(args) < (1 << 19) and zz < (1 << 43), "edge too large")
            nums.append((K_EDGE, (zz << 20) | (has << 19) | len(args)))
            for x in args:
                nums.append((K_VALUE, x))

        op = o.opcode
        if op in SPECIAL_EDGE:
            for ch in SPECIAL_EDGE[op]:
                if ch == "v":
                    val()
                elif ch == "s":
                    x, p = sleb(body, p)
                    item(IT_SIGNED, x & ((1 << 64) - 1))
                elif ch == "E":
                    edge()
        elif op == SWITCH:
            val()
            edge()
            cnt, p = uleb(body, p)
            item(IT_UNSIGNED, cnt)
            for _ in range(cnt):
                c, p = sleb(body, p)
                item(IT_SIGNED, c & ((1 << 64) - 1))
                edge()
        elif op == FCONST:
            t, p = uleb(body, p)
            item(IT_TYPE, t)
            need(t in float_kinds, "fconst of a non float type")
            nb = FLOAT_BYTES[float_kinds[t]]
            raw = body[p:p + nb]
            need(len(raw) == nb, "fconst past the end")
            p += nb
            lo = int.from_bytes(raw[:8], "little")
            hi = int.from_bytes(raw[8:], "little")
            item(IT_RAW, lo, 0, 0, nb)
            if nb > 8:
                item(IT_RAW_HIGH, hi)
        else:
            need(op in TMPL, "opcode %#x has no template" % op)
            for ch in TMPL[op]:
                if ch == "v":
                    val()
                elif ch == "t":
                    x, p = uleb(body, p)
                    item(IT_TYPE, x)
                elif ch == "s":
                    x, p = sleb(body, p)
                    item(IT_SIGNED, x & ((1 << 64) - 1))
                elif ch == "u":
                    x, p = uleb(body, p)
                    item(IT_UNSIGNED, x)
                elif ch in "bmfo":
                    need(p < n, "byte past the end")
                    item(IT_BYTE, body[p])
                    p += 1
                elif ch == "E":
                    edge()
                elif ch == "X":
                    x, p = uleb(body, p)
                    item(IT_ENTITY, x)
                elif ch == "C":
                    x, p = uleb(body, p)
                    item(IT_CONST, x)
                elif ch == "L":
                    c, p = uleb(body, p)
                    item(IT_UNSIGNED, c)
                    for _ in range(c):
                        val()
                elif ch == "U":
                    c, p = uleb(body, p)
                    item(IT_UNSIGNED, c)
                    for _ in range(c):
                        x, p = uleb(body, p)
                        item(IT_UNSIGNED, x)
        ops.append(o)
        if op in TERMINATOR:
            block += 1
    need(p == n, "body not fully parsed")
    for o in ops:
        for k, v in o.nums:
            if k == K_VALUE:
                need(v < (1 << 62), "value too large")
    return ops


def serialize(ops):
    """The inverse: operations -> the bytes of a function body."""
    out = bytearray()
    for o in ops:
        out.append(o.opcode)
        i = 0
        nums = o.nums
        while i < len(nums):
            k, v = nums[i]
            i += 1
            if k == K_VALUE:
                out += put_uleb(v)
            elif k == K_EDGE:
                zz, has, na = v >> 20, (v >> 19) & 1, v & ((1 << 19) - 1)
                out += put_uleb((zz << 1) | has)
                if has:
                    out += put_uleb(na)
                for _ in range(na):
                    out += put_uleb(nums[i][1])
                    i += 1
            else:
                cls, a, b, c, extra = v
                if cls in (IT_TYPE, IT_UNSIGNED, IT_ENTITY, IT_CONST):
                    out += put_uleb(a)
                elif cls == IT_SIGNED:
                    out += put_sleb(a - (1 << 64) if a >> 63 else a)
                elif cls == IT_BYTE:
                    out.append(a)
                elif cls == IT_RAW:
                    hi = nums[i][1][1] if extra > 8 else 0
                    if extra > 8:
                        i += 1
                    out += (a.to_bytes(8, "little") + hi.to_bytes(8, "little"))[:extra]
    return bytes(out)


# ---- shapes, chunks
NO_RESULT = set(range(0x00, 0x0D)) | set(range(0xE8, 0xFC)) | {0x89, 0x8D, 0x8F, 0x99, 0xA6, 0xAB, 0xAC, 0xBD, 0xBE}
TERMINATOR = set(range(0x00, 0x0D)) | set(range(0xE8, 0xFC))
CHUNK_TARGET = 4096


class Module:
    def __init__(self):
        self.words = {}      # word -> index
        self.word_list = []
        self.items = {}      # item tuple -> index
        self.item_list = []
        self.shapes = {}     # (word index, nums) -> index
        self.shape_list = []

    def word(self, opcode):
        w = (CLASS_WORD << 56) | opcode
        if w not in self.words:
            self.words[w] = len(self.word_list)
            self.word_list.append(w)
        return self.words[w]

    def item(self, t):
        if t not in self.items:
            self.items[t] = len(self.item_list)
            self.item_list.append(t)
        return self.items[t]

    def shape(self, o):
        nums = []
        for k, v in o.nums:
            nums.append((k, self.item(v) if k == K_ITEM else v))
        key = (self.word(o.opcode), tuple(nums))
        if key not in self.shapes:
            self.shapes[key] = len(self.shape_list)
            self.shape_list.append(key)
        return self.shapes[key]


def shape_bytes(shape):
    word, nums = shape
    out = put_uleb(word) + put_uleb(len(nums))
    for k, v in nums:
        out += put_uleb((v << 2) | k)
    return out


def pad8(b):
    return b + bytes((-len(b)) % 8)


def bitset(bits):
    n = (len(bits) + 63) // 64
    words = [0] * max(n, 0)
    for i, b in enumerate(bits):
        if b:
            words[i // 64] |= 1 << (i % 64)
    return b"".join(struct.pack("<Q", w) for w in words)


def encode_chunk(shape_ids, wide):
    """shape_ids: global shape id of each operation of the chunk. Layout: 24 byte header, the table of the most used shapes,
    one byte per operation (the position in that table, 255 = escape), the shape ids of the escapes, the escape bitset and one
    escape count per 256 operations. The result and block flags are not stored: the shapes give them."""
    n = len(shape_ids)
    counts = collections.Counter(shape_ids)
    ranked = sorted(counts, key=lambda s: (-counts[s], s))[:254]
    local = {s: i for i, s in enumerate(ranked)}
    idx = bytearray()
    esc = []
    full = []
    for s in shape_ids:
        if s in local:
            idx.append(local[s])
            esc.append(0)
        else:
            idx.append(255)
            esc.append(1)
            full.append(s)
    w = 3 if wide else 2
    local_b = b"".join(s.to_bytes(w, "little") for s in ranked)
    full_b = b"".join(s.to_bytes(w, "little") for s in full)
    cps = b""
    er = 0
    for i in range(0, n, 256):
        cps += struct.pack("<I", er)
        er += sum(esc[i:i + 256])
    head = struct.pack("<IHHIIII", n, len(ranked), 0, len(full), 1 if wide else 0, 0, 0)
    return head + pad8(local_b) + pad8(bytes(idx)) + pad8(full_b) + bitset(esc) + pad8(cps)


def decode_chunk(buf, shapes_of, wide):
    """The reader of section 10: operation i of the chunk -> shape id, in O(1) each."""
    n, nt, _, nesc, flags, _, _ = struct.unpack_from("<IHHIIII", buf, 0)
    w = 3 if flags & 1 else 2
    need(bool(flags & 1) == wide, "reference width differs from the table")
    p = 24
    local = [int.from_bytes(buf[p + i * w:p + (i + 1) * w], "little") for i in range(nt)]
    p += (nt * w + 7) & ~7
    idx = buf[p:p + n]
    p += (n + 7) & ~7
    fullp = p
    p += (nesc * w + 7) & ~7
    words = (n + 63) // 64
    escb = buf[p:p + words * 8]
    cps = p + words * 8
    out = []
    for i in range(n):
        v = idx[i]
        if v < 255:
            out.append(local[v])
        else:
            rank = struct.unpack_from("<I", buf, cps + (i // 256) * 4)[0]
            for j in range((i // 256) * 256, i):
                rank += (escb[j // 8] >> (j % 8)) & 1
            out.append(int.from_bytes(buf[fullp + rank * w:fullp + (rank + 1) * w], "little"))
    return out


def float_kinds_of(v2):
    t = v2["sections"][3]
    kinds = {}
    n, p = uleb(t, 0)
    # walk TYPS with the transcoder's reader: float kinds by type id
    q = p
    for tid in range(n):
        tag = t[q]
        q += 1
        if tag == 1:
            _, q = uleb(t, q)
        elif tag == 2:
            kinds[tid] = t[q]
            q += 1
        elif tag == 3:
            _, q = uleb(t, q)
            q += 1
        elif tag in (4, 5, 6):
            _, q = uleb(t, q)
            _, q = uleb(t, q)
        elif tag == 7:
            q += 1
            _, q = uleb(t, q)
            nf, q = uleb(t, q)
            for _ in range(nf):
                _, q = uleb(t, q)
        elif tag == 8:
            _, q = uleb(t, q)
        elif tag in (9, 10, 14):
            pass
        elif tag in (11, 12):
            np_, q = uleb(t, q)
            for _ in range(np_ + 1):
                _, q = uleb(t, q)
        elif tag == 13:
            _, q = uleb(t, q)
            nf, q = uleb(t, q)
            for _ in range(nf):
                _, q = uleb(t, q)
        elif tag == 15:
            _, q = sleb(t, q)
            _, q = uleb(t, q)
            nf, q = uleb(t, q)
            for _ in range(nf):
                _, q = uleb(t, q)
        else:
            raise Refuse("type tag %d" % tag)
    return kinds


def code_tables(funcs):
    """funcs -> (module tables, chunks, per function (first op, op count, chunk))."""
    m = Module()
    per_func = []
    for ops in funcs:
        per_func.append([m.shape(o) for o in ops])
    wide = len(m.shape_list) > 65535
    chunks = []          # (rows, payload bytes)
    placement = []       # per function: (first op id, op count, chunk number)
    cur_ids = []
    op_id = 1
    chunk_no = 0
    for fi, ops in enumerate(funcs):
        placement.append((op_id, len(ops), chunk_no))
        cur_ids += per_func[fi]
        op_id += len(ops)
        if len(cur_ids) >= CHUNK_TARGET:
            chunks.append((len(cur_ids), encode_chunk(cur_ids, wide)))
            cur_ids = []
            chunk_no += 1
    if cur_ids:
        chunks.append((len(cur_ids), encode_chunk(cur_ids, wide)))
    return m, chunks, placement, wide


def item_bytes(t):
    """An item is its class byte, the value as ULEB, and for raw bytes the byte count."""
    cls, a, b, c, extra = t
    return bytes([cls]) + put_uleb(a) + (bytes([extra]) if cls == IT_RAW else b"")


def parse_items(raw):
    items = []
    p = 0
    while p < len(raw):
        cls = raw[p]
        a, p = uleb(raw, p + 1)
        extra = 0
        if cls == IT_RAW:
            extra = raw[p]
            p += 1
        items.append((cls, a, 0, 0, extra))
    return items


SHAPE_GROUP = 16  # GSO keeps the offset of every 16th shape; a reader scans at most 15 shapes


def tables_for_flow(funcs):
    m, chunks, placement, wide = code_tables(funcs)
    words = b"".join(struct.pack("<Q", w) for w in m.word_list)
    items = b"".join(item_bytes(t) for t in m.item_list)
    shp = b""
    offs = []
    for s in m.shape_list:
        offs.append(len(shp))
        shp += shape_bytes(s)
    so = b"".join(struct.pack("<I", o) for o in offs[::SHAPE_GROUP])
    return m, chunks, placement, wide, words, items, shp, so


def flow_spec(funcs):
    """The table spec entries for slots 7 and 12 to 15."""
    m, chunks, placement, wide, words, items, shp, so = tables_for_flow(funcs)
    spec = {}
    nops = sum(len(f) for f in funcs)
    if nops:
        spec[7] = (r.GOT, r.T_CORE, 0, [], chunks, {"lookup": 3, "ref_width": 3 if wide else 2})
        spec[12] = (r.GOW, r.T_CORE, 8, [(64, 0)], tc.split_chunks(words, 8))
        spec[13] = (r.GDK, r.T_CORE, 1, [], tc.split_chunks(items, 1))
        spec[14] = (r.GSH, r.T_CORE, 1, [], tc.split_chunks(shp, 1))
        spec[15] = (r.GSO, r.T_CORE, 4, [(32, 0)], tc.split_chunks(so, 4))
    return spec, placement, wide


def unflow(data, p):
    """Container bytes -> the FLOW payload, reading only the tables (the chunks through decode_chunk)."""
    def tab(slot):
        return tc.table_bytes(data, p, slot)
    words_raw, _, _ = tab(12)
    items_raw, _, _ = tab(13)
    shp, _, _ = tab(14)
    so_raw, _, _ = tab(15)
    words = [struct.unpack_from("<Q", words_raw, i * 8)[0] for i in range(len(words_raw) // 8)]
    items = parse_items(items_raw)
    shapes = []
    q = 0
    while q < len(shp):
        wi, q = uleb(shp, q)
        cnt, q = uleb(shp, q)
        nums = []
        for _ in range(cnt):
            x, q = uleb(shp, q)
            k, v = x & 3, x >> 2
            nums.append((k, items[v] if k == K_ITEM else v))
        shapes.append((words[wi] & 0xFF, nums))
    got = p["tables"][7]
    wide = got["ref_width"] == 3
    ops = []
    for c in p["chunks"][got["fchunk"]:got["fchunk"] + got["nchunk"]]:
        buf = data[c["payload"]:c["payload"] + c["raw"]]
        for sid in decode_chunk(buf, shapes, wide):
            opcode, nums = shapes[sid]
            o = Op(opcode)
            o.nums = list(nums)
            ops.append(o)
    return ops


def patch_functions(gft, placement):
    """Fill first_op, op_count and chunk (1 + the chunk's position) of the kind 0 rows of GFT, in uid order."""
    bodies = [i for i, row in enumerate(gft.rows) if row[0] == 0]
    need(len(bodies) == len(placement), "function rows and bodies differ: %d and %d" % (len(bodies), len(placement)))
    for i, (first, cnt, chunk) in zip(bodies, placement):
        row = bytearray(gft.rows[i])
        struct.pack_into("<III", row, 16, first, cnt, 0)
        struct.pack_into("<I", row, 28, chunk + 1)
        gft.rows[i] = bytes(row)


def to_v3_full(v2):
    tabs = tc.build_tables(v2)
    funcs = parse_flow(v2["sections"][10], float_kinds_of(v2)) if 10 in v2["sections"] else []
    fspec, placement, wide = flow_spec(funcs)
    if 10 in v2["sections"]:  # a module whose operations are in a native section has function rows with no body here
        patch_functions(tabs["GFT"], placement)
    spec = tc.spec_of(tabs)
    spec.update(fspec)
    return r.build(spec, required=v2["required"], flags=v2["flags"] & 2), len(funcs)


def to_v2_full(data):
    back = tc.to_v2(data)
    p = r.check(data)
    if p["tables"][7]["rows"]:
        gft = tc.rows_of(data, p, 6, [1, 1, 2, 4, 4, 4, 4, 4, 4, 4])
        ops = unflow(data, p)
        out = b""
        for row in gft:
            if row[0] != 0:
                continue
            first, cnt = row[6], row[7]
            body = serialize(ops[first - 1:first - 1 + cnt])
            out += put_uleb(len(body)) + body
        back["sections"][10] = out
    return back


def roundtrip(path):
    raw = open(path, "rb").read()
    if int.from_bytes(raw[8:10], "little") == 3:
        # a container the compiler wrote: its sections, written again by the reference, give the same bytes
        v2 = to_v2_full(raw)
        data, nfuncs = to_v3_full(v2)
        need(data == raw, "the reference writes other bytes from the sections of this container")
        return "ok: %d functions; container %d bytes equal to the reference" % (nfuncs, len(raw))
    v2 = tc.v2_sections(raw)
    tc.build_tables(v2)  # refuses a section that has no table, the private stream first
    funcs = []
    if 10 in v2["sections"]:
        flow = v2["sections"][10]
        funcs = parse_flow(flow, float_kinds_of(v2))
        need(b"".join(put_uleb(len(b)) + b for b in (serialize(f) for f in funcs)) == flow, "parse and serialize do not agree")
    data, nfuncs = to_v3_full(v2)
    back = to_v2_full(data)
    for k, v in v2["sections"].items():
        need(back["sections"].get(k) == v, "section %d differs after the round trip" % k)
    need(set(back["sections"]) == set(v2["sections"]), "section set differs")
    nops = sum(len(f) for f in funcs)
    return "ok: %d functions, %d operations; v2 sections %d bytes -> container %d bytes" % (nfuncs, nops, sum(len(v) for v in v2["sections"].values()), len(data))


if __name__ == "__main__":
    if os.environ.get("CHUNK_LIMIT"):
        tc.CHUNK_LIMIT = int(os.environ["CHUNK_LIMIT"])
    if len(sys.argv) == 4 and sys.argv[1] == "to_unified":
        try:
            raw = open(sys.argv[2], "rb").read()
            open(sys.argv[3], "wb").write(to_v3_full(tc.v2_sections(raw))[0])
        except Refuse as e:
            print("refused:", e)
            sys.exit(1)
    elif len(sys.argv) == 4 and sys.argv[1] == "same_sections":
        a = tc.v2_sections(open(sys.argv[2], "rb").read())
        b = tc.v2_sections(open(sys.argv[3], "rb").read())
        if a["flags"] != b["flags"] or a["required"] != b["required"]:
            print("flags or required features differ")
            sys.exit(1)
        if set(a["sections"]) != set(b["sections"]):
            print("section kinds differ: %s and %s" % (sorted(a["sections"]), sorted(b["sections"])))
            sys.exit(1)
        for k in sorted(a["sections"]):
            if a["sections"][k] != b["sections"][k]:
                x, y = a["sections"][k], b["sections"][k]
                at = next((i for i in range(min(len(x), len(y))) if x[i] != y[i]), min(len(x), len(y)))
                print("section %d differs at byte %d (lengths %d and %d)" % (k, at, len(x), len(y)))
                sys.exit(1)
        print("same")
    elif len(sys.argv) == 3 and sys.argv[1] == "roundtrip":
        try:
            print(roundtrip(sys.argv[2]))
        except Refuse as e:
            print("refused:", e)
            sys.exit(1)
    else:
        print(__doc__)
        sys.exit(2)
