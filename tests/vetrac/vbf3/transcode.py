#!/usr/bin/env python3
"""Reference transcoder between the sections of a VBF 2.0 file and the tables of the container of major 3.

Step C of docs/audit/vbf-v3-build-plan.md: the declaration sections (META, IMPI, TYPS, CNST, DATA, ENTY) become tables
and come back byte for byte.  FLOW (the operation stream) is step D and is carried by the caller.  Every number in a
row is a fixed width little endian field; a number that does not fit its field is refused, never truncated.
Only canonical v2 input is accepted: what compl writes.  Standard library only.

  transcode.py roundtrip <file.vbf>     v2 -> tables -> v2 sections; prints "ok" or the first difference
"""
import struct
import sys
import os

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import reference as r


class Refuse(Exception):
    pass


def need(cond, msg):
    if not cond:
        raise Refuse(msg)


# ------------------------------------------------------------------ number coding of v2
def uleb(b, p):
    v = 0
    s = 0
    while True:
        need(p < len(b), "truncated number")
        c = b[p]
        p += 1
        v |= (c & 127) << s
        s += 7
        if not c & 128:
            need(not (c == 0 and s > 7), "non canonical number")
            return v, p


def sleb(b, p):
    v = 0
    s = 0
    while True:
        need(p < len(b), "truncated number")
        c = b[p]
        p += 1
        v |= (c & 127) << s
        s += 7
        if not c & 128:
            if c & 64:
                v -= 1 << s
            return v, p


def put_uleb(v):
    out = bytearray()
    while True:
        c = v & 127
        v >>= 7
        if v:
            out.append(c | 128)
        else:
            out.append(c)
            return bytes(out)


def put_sleb(v):
    out = bytearray()
    while True:
        c = v & 127
        v >>= 7
        if (v == 0 and not c & 64) or (v == -1 and c & 64):
            out.append(c)
            return bytes(out)
        out.append(c | 128)


def fit(v, bits, what):
    need(0 <= v < (1 << bits), "%s does not fit %d bits" % (what, bits))
    return v


def u(v, n, what="field"):
    return fit(v, 8 * n, what).to_bytes(n, "little")


# ------------------------------------------------------------------ v2 container
def v2_sections(data):
    need(data[:8] == r.MAGIC, "not a container")
    major, minor, hsize, flags, req, opt, fsize, count = struct.unpack_from("<HHHHIIIH", data, 8)
    need(major == 2 and minor == 0 and hsize == 96, "not VBF 2.0")
    need(opt == 0, "optional features are not zero")
    p = 96
    entries = []
    for _ in range(count):
        k, p = uleb(data, p)
        fl = data[p]
        p += 1
        sz, p = uleb(data, p)
        need(fl == 0, "a compressed or flagged section")
        entries.append((k, sz))
    secs = {}
    for k, sz in entries:
        secs[k] = data[p:p + sz]
        p += sz
    need(p == len(data), "trailing bytes")
    return dict(flags=flags, required=req, sections=secs)


# ------------------------------------------------------------------ the tables
SLOT_NAMES = ["GMT", "GMI", "GTT", "GCT", "GIT", "GVT", "GFT", "GOT", "GAT", "GRA", "GBH"]
SLOT = {n: i for i, n in enumerate(SLOT_NAMES)}


CHUNK_LIMIT = 1 << 20  # the bytes of one chunk of a table; a chunk body must stay under 2^24 bits (R4)


def split_chunks(data, row_size):
    """One chunk per CHUNK_LIMIT bytes, cut at a row boundary: [(rows, bytes)]."""
    if not data:
        return []
    rs = max(row_size, 1)
    step = max(CHUNK_LIMIT // rs, 1) * rs
    return [(len(data[i:i + step]) // rs, bytes(data[i:i + step])) for i in range(0, len(data), step)]


class Table:
    def __init__(self, row_size, widths):
        self.row_size = row_size
        self.widths = widths  # field widths in bytes, in row order
        self.rows = []

    def add(self, *fields):
        need(len(fields) == len(self.widths), "row of the wrong length")
        row = b"".join(u(v, w, "row field") for v, w in zip(fields, self.widths))
        need(len(row) == self.row_size, "row size")
        self.rows.append(row)
        return len(self.rows) - 1

    def columns(self):
        cols = []
        off = 0
        for w in self.widths:
            cols.append((w * 8, off))
            off += w
        return cols

    def chunks(self):
        return split_chunks(b"".join(self.rows), self.row_size)


class Heap:
    """GBH (bytes) and GRA (u32 references): one run of items."""
    def __init__(self, item):
        self.item = item
        self.data = bytearray()

    def add_bytes(self, b):
        off = len(self.data)
        self.data += b
        return off

    def add_ref(self, v):
        self.data += u(v, 4, "reference")

    def items(self):
        return len(self.data) // self.item

    def chunks(self):
        return split_chunks(bytes(self.data), self.item)


# GMT reserved field: bit k is set when the section of kind k (2 to 6) is absent from the module of version 2 (a module that carries only META and
# the native sections has none of them); its table is then empty and the section is not written back


def build_tables(v2):
    secs = dict(v2["sections"])
    absent = 0
    for k in (2, 3, 4, 5, 6):
        if k not in secs:
            absent |= 1 << k
            secs[k] = b"\0"
    for k in secs:
        need(k in (1, 2, 3, 4, 5, 6, 10, 12) or 21 <= k <= 24 or 32 <= k < 65536, "section kind %d has no table yet" % k)
    gmt = Table(32, [2, 2, 2, 2, 1, 1, 2, 2, 1, 1, 4, 4, 8])
    gmi = Table(48, [32, 4, 4, 4, 4])
    gtt = Table(16, [1, 1, 2, 4, 4, 4])
    gct = Table(24, [1, 3, 4, 8, 8])
    git = Table(24, [1, 1, 1, 1, 4, 4, 4, 4, 4])
    gvt = Table(32, [1, 1, 2, 4, 4, 4, 4, 4, 8])
    gft = Table(32, [1, 1, 2, 4, 4, 4, 4, 4, 4, 4])
    gdb = Table(32, [1, 1, 2, 4, 8, 4, 4, 8])
    gdr = Table(24, [1, 3, 4, 8, 8])
    gra = Heap(4)
    gbh = Heap(1)

    # META: version, pof, pointer width, language, entry
    m = secs[1]
    p = 0
    vmaj, p = uleb(m, p)
    vmin, p = uleb(m, p)
    vpat, p = uleb(m, p)
    pof = m[p]
    p += 1
    ptrw, p = uleb(m, p)
    lang, p = uleb(m, p)
    entry, p = uleb(m, p)
    need(p == len(m), "META length")
    rest = ((pof >> 2) & 7) | (((pof >> 7) & 1) << 3)
    gmt.add(vmaj, vmin, vpat, 0, pof & 3, (pof >> 5) & 3, ptrw, lang, rest, 0, entry, v2["flags"], absent)

    # IMPI: modules; the used ordinals are rows of GIT, written with ENTY below
    b = secs[2]
    p = 0
    nmod, p = uleb(b, p)
    used_lists = []
    for _ in range(nmod):
        mflags = b[p]
        p += 1
        need(mflags & ~3 == 0, "IMPI flags")
        idlen = 4 if mflags & 1 else 32
        ident = b[p:p + idlen]
        p += idlen
        nused, p = uleb(b, p)
        used = []
        prev = -1
        for i in range(nused):
            d, p = uleb(b, p)
            o = d if i == 0 else prev + 1 + d
            used.append(o)
            prev = o
        gmi.add(int.from_bytes(ident.ljust(32, b"\0"), "little"), mflags, idlen, nused, 0)
        used_lists.append(used)
    need(p == len(b), "IMPI length")

    # TYPS
    t = secs[3]
    p = 0
    nt, p = uleb(t, p)
    for _ in range(nt):
        tag = t[p]
        p += 1
        flags = aux = 0
        refs = []
        if tag == 1:
            aux, p = uleb(t, p)
        elif tag == 2:
            flags = t[p]
            p += 1
        elif tag == 3:
            x, p = uleb(t, p)
            refs = [x]
            flags = t[p]
            p += 1
        elif tag in (4, 5, 6):
            x, p = uleb(t, p)
            aux, p = uleb(t, p)
            refs = [x]
        elif tag == 7:
            flags = t[p]
            p += 1
            aux, p = uleb(t, p)
            nf, p = uleb(t, p)
            for _ in range(nf):
                x, p = uleb(t, p)
                refs.append(x)
        elif tag == 8:
            x, p = uleb(t, p)
            refs = [x]
        elif tag in (9, 10, 14):
            pass
        elif tag in (11, 12):
            aux, p = uleb(t, p)
            for _ in range(aux + 1):
                x, p = uleb(t, p)
                refs.append(x)
        elif tag == 15:
            par, p = sleb(t, p)
            aux, p = uleb(t, p)
            nf, p = uleb(t, p)
            refs = [par + 1]
            for _ in range(nf):
                x, p = uleb(t, p)
                refs.append(x)
        elif tag == 13:
            aux, p = uleb(t, p)
            nf, p = uleb(t, p)
            for _ in range(nf):
                x, p = uleb(t, p)
                refs.append(x)
        else:
            raise Refuse("type tag %d" % tag)
        first = gra.items()
        for x in refs:
            gra.add_ref(x)
        gtt.add(tag, flags, 0, aux, first, len(refs))
    need(p == len(t), "TYPS length")

    # CNST
    c = secs[4]
    p = 0
    nc, p = uleb(c, p)
    float_bytes = None
    for _ in range(nc):
        kind = c[p]
        p += 1
        if kind == 0:
            ty, p = uleb(c, p)
            v, p = sleb(c, p)
            gct.add(0, 0, ty, v & ((1 << 64) - 1), 0)
        elif kind == 1:
            ty, p = uleb(c, p)
            tag, fk = gtt_float_kind(gtt, ty)
            n = {0: 2, 1: 2, 2: 4, 3: 8, 4: 10, 5: 16}[fk]
            off = gbh.add_bytes(c[p:p + n])
            p += n
            gct.add(1, 0, ty, off, n)
        elif kind == 2:
            blob, p = uleb(c, p)
            off, p = uleb(c, p)
            gct.add(2, 0, 0, blob, off)
        elif kind == 3:
            ty, p = uleb(c, p)
            gct.add(3, 0, ty, 0, 0)
        elif kind == 4:
            ty, p = uleb(c, p)
            n, p = uleb(c, p)
            first = gra.items()
            for _ in range(n):
                x, p = uleb(c, p)
                gra.add_ref(x)
            gct.add(4, 0, ty, first, n)
        elif kind == 5:
            ty, p = uleb(c, p)
            n, p = uleb(c, p)
            off = gbh.add_bytes(c[p:p + n])
            p += n
            gct.add(5, 0, ty, off, n)
        elif kind == 6:
            ty, p = uleb(c, p)
            blob, p = uleb(c, p)
            gct.add(6, 0, ty, blob, 0)
        else:
            raise Refuse("constant kind %d" % kind)
    need(p == len(c), "CNST length")

    # DATA
    d = secs[5]
    p = 0
    nd, p = uleb(d, p)
    for _ in range(nd):
        fl = d[p]
        align = d[p + 1]
        p += 2
        size, p = uleb(d, p)
        off = gbh.add_bytes(d[p:p + size])
        p += size
        first = len(gdr.rows)
        nrel = 0
        if fl & 2:
            nrel, p = uleb(d, p)
            for _ in range(nrel):
                gap, p = uleb(d, p)
                target = d[p]
                p += 1
                if target == 0:
                    blob, p = uleb(d, p)
                    o, p = uleb(d, p)
                    gdr.add(0, 0, gap, blob, o)
                elif target == 1:
                    uid, p = uleb(d, p)
                    gdr.add(1, 0, gap, uid, 0)
                else:
                    raise Refuse("relocation target %d" % target)
        gdb.add(fl, align, 0, size, off, first, nrel, 0)
    need(p == len(d), "DATA length")

    # ENTY: import rows (in the order of IMPI), then local rows
    e = secs[6]
    p = 0
    nrows, p = uleb(e, p)
    nimp = sum(len(x) for x in used_lists)
    for mod, used in enumerate(used_lists):
        for o in used:
            b0 = e[p]
            p += 1
            kind = b0 & 15
            need(kind in (8, 9, 10) and b0 & 0xC0 == 0 and not b0 & 16, "import row byte")
            ty, p = uleb(e, p)
            cap = 0
            if kind == 10:
                cap = e[p]
                p += 1
            ext = 0
            if b0 & 32:
                ext, p = uleb(e, p)
                need(ext != 0, "EXT without a value")
            git.add(kind, 0, cap, 0, mod, o, ty, ext, 0)
    for uid in range(nrows - nimp):
        b0 = e[p]
        p += 1
        kind = b0 & 15
        keep = (b0 >> 4) & 1
        need(kind in (0, 1, 2) and b0 & 0xC0 == 0, "local row byte")
        ty, p = uleb(e, p)
        ext = 0
        if b0 & 32:
            ext, p = uleb(e, p)
            need(ext != 0, "EXT without a value")
        if kind == 1:
            align = init = 0
            if ext & 32:
                align, p = uleb(e, p)
            if ext & 64:
                init, p = uleb(e, p)
            gvt.add(1, keep, 0, uid, ty, ext, align, init, 0)
        else:
            gft.add(kind, keep, 0, uid, ty, ext, 0, 0, 0, 0)
    need(p == len(e), "ENTY length")
    gcl = Heap(1)
    if 12 in secs:
        gcl.add_bytes(secs[12])
    recovery = {k: v for k, v in secs.items() if k >= 32 or 21 <= k <= 24}
    return dict(RECOVERY=recovery, GCL=gcl, GMT=gmt, GMI=gmi, GTT=gtt, GCT=gct, GIT=git, GVT=gvt, GFT=gft, GDB=gdb, GDR=gdr, GRA=gra, GBH=gbh)


def gtt_float_kind(gtt, ty):
    row = gtt.rows[ty]
    need(row[0] == 2, "float constant of a non float type")
    return row[0], row[1]


# slots of the tables of step C (the draft's slots; the data tables follow at 16 and 17)
GDB_KIND = r.kind_word(1, 9)
GDR_KIND = r.kind_word(1, 10)
GCL_KIND = r.kind_word(1, 11)  # class descriptors (kind 12 of version 2, compl's CLAS): the payload, verbatim, until the section is described by tables
PLACE = [("GMT", 0, r.GMT), ("GMI", 1, r.GMI), ("GTT", 2, r.GTT), ("GCT", 3, r.GCT), ("GIT", 4, r.GIT), ("GVT", 5, r.GVT),
         ("GFT", 6, r.GFT), ("GAT", 8, r.GAT), ("GRA", 9, r.GRA), ("GBH", 10, r.GBH), ("GDB", 16, GDB_KIND), ("GDR", 17, GDR_KIND), ("GCL", 18, GCL_KIND)]


RECOVERY_SUB = 2  # sub domain of the optional tables that carry a recovery section of version 2 verbatim


def spec_of(tabs):
    spec = {}
    for name, slot, kind in PLACE:
        t = tabs.get(name)
        if t is None:
            continue
        if isinstance(t, Heap):
            if name == "GCL":
                if t.items():
                    spec[slot] = (kind, r.T_CORE | 2, t.item, [], t.chunks())
                continue
            spec[slot] = (kind, r.T_CORE, t.item, [], t.chunks())
        else:
            spec[slot] = (kind, r.T_CORE, t.row_size, t.columns(), t.chunks())
    next_slot = 19 if 18 in spec else 18
    for k in sorted(tabs["RECOVERY"]):
        b = tabs["RECOVERY"][k]
        # the native sections of mvc (21 to 24) are core; the recovery sections are not
        spec[next_slot] = (r.kind_word(RECOVERY_SUB, k), (r.T_CORE | 2) if k < 32 else 2, 1, [], split_chunks(b, 1))
        next_slot += 1
    return spec


def to_v3(v2):
    return r.build(spec_of(build_tables(v2)), required=v2["required"], flags=v2["flags"] & 2)


# ------------------------------------------------------------------ back to the v2 sections
def table_bytes(data, parsed, slot):
    t = parsed["tables"][slot]
    out = b""
    for c in parsed["chunks"][t["fchunk"]:t["fchunk"] + t["nchunk"]]:
        out += data[c["payload"]:c["payload"] + c["raw"]]
    return out, t["row_size"], t["rows"]


def rows_of(data, parsed, slot, widths):
    raw, rs, n = table_bytes(data, parsed, slot)
    need(rs == sum(widths), "row size of slot %d" % slot)
    rows = []
    for i in range(n):
        base = i * rs
        row = []
        off = 0
        for w in widths:
            row.append(int.from_bytes(raw[base + off:base + off + w], "little"))
            off += w
        rows.append(row)
    return rows


def to_v2(data):
    p = r.check(data)
    gmt = rows_of(data, p, 0, [2, 2, 2, 2, 1, 1, 2, 2, 1, 1, 4, 4, 8])
    gmi = rows_of(data, p, 1, [32, 4, 4, 4, 4])
    gtt = rows_of(data, p, 2, [1, 1, 2, 4, 4, 4])
    gct = rows_of(data, p, 3, [1, 3, 4, 8, 8])
    git = rows_of(data, p, 4, [1, 1, 1, 1, 4, 4, 4, 4, 4])
    gvt = rows_of(data, p, 5, [1, 1, 2, 4, 4, 4, 4, 4, 8])
    gft = rows_of(data, p, 6, [1, 1, 2, 4, 4, 4, 4, 4, 4, 4])
    gdb = rows_of(data, p, 16, [1, 1, 2, 4, 8, 4, 4, 8])
    gdr = rows_of(data, p, 17, [1, 3, 4, 8, 8])
    gra_raw, _, _ = table_bytes(data, p, 9)
    gbh, _, _ = table_bytes(data, p, 10)
    gra = [int.from_bytes(gra_raw[i:i + 4], "little") for i in range(0, len(gra_raw), 4)]
    secs = {}
    for slot in range(18, len(p["tables"])):
        kind = p["tables"][slot]["kind"]
        raw, _, _ = table_bytes(data, p, slot)
        if kind == GCL_KIND:
            secs[12] = raw
        else:
            need(kind >> 56 == 5 and (kind >> 16) & 0xFFFF == RECOVERY_SUB and ((kind & 0xFFFF) >= 32 or 21 <= (kind & 0xFFFF) <= 24), "slot %d holds a table the transcoder does not know" % slot)
            secs[kind & 0xFFFF] = raw

    g = gmt[0]
    pof = g[4] | (((g[8] & 7)) << 2) | (g[5] << 5) | (((g[8] >> 3) & 1) << 7)
    secs[1] = put_uleb(g[0]) + put_uleb(g[1]) + put_uleb(g[2]) + bytes([pof]) + put_uleb(g[6]) + put_uleb(g[7]) + put_uleb(g[10])
    flags = g[11]

    out = put_uleb(len(gmi))
    for mi, row in enumerate(gmi):
        ident, mflags, idlen, nused, _ = row
        out += bytes([mflags]) + ident.to_bytes(32, "little")[:idlen] + put_uleb(nused)
        prev = -1
        first = True
        for imp in git:
            if imp[4] == mi:
                o = imp[5]
                out += put_uleb(o if first else o - prev - 1)
                prev = o
                first = False
    secs[2] = out

    out = put_uleb(len(gtt))
    for tag, fl, _, aux, first, cnt in gtt:
        refs = gra[first:first + cnt]
        o = bytes([tag])
        if tag == 1:
            o += put_uleb(aux)
        elif tag == 2:
            o += bytes([fl])
        elif tag == 3:
            o += put_uleb(refs[0]) + bytes([fl])
        elif tag in (4, 5, 6):
            o += put_uleb(refs[0]) + put_uleb(aux)
        elif tag == 7:
            o += bytes([fl]) + put_uleb(aux) + put_uleb(len(refs)) + b"".join(put_uleb(x) for x in refs)
        elif tag == 8:
            o += put_uleb(refs[0])
        elif tag in (11, 12):
            o += put_uleb(aux) + b"".join(put_uleb(x) for x in refs)
        elif tag == 15:
            o += put_sleb(refs[0] - 1) + put_uleb(aux) + put_uleb(len(refs) - 1) + b"".join(put_uleb(x) for x in refs[1:])
        elif tag == 13:
            o += put_uleb(aux) + put_uleb(len(refs)) + b"".join(put_uleb(x) for x in refs)
        out += o
    secs[3] = out

    out = put_uleb(len(gct))
    for kind, _, ty, val, aux in gct:
        o = bytes([kind])
        if kind == 0:
            sv = val - (1 << 64) if val >> 63 else val
            o += put_uleb(ty) + put_sleb(sv)
        elif kind == 1:
            o += put_uleb(ty) + gbh[val:val + aux]
        elif kind == 2:
            o += put_uleb(val) + put_uleb(aux)
        elif kind == 3:
            o += put_uleb(ty)
        elif kind == 4:
            o += put_uleb(ty) + put_uleb(aux) + b"".join(put_uleb(x) for x in gra[val:val + aux])
        elif kind == 5:
            o += put_uleb(ty) + put_uleb(aux) + gbh[val:val + aux]
        elif kind == 6:
            o += put_uleb(ty) + put_uleb(val)
        out += o
    secs[4] = out

    out = put_uleb(len(gdb))
    for fl, align, _, size, off, first, nrel, _ in gdb:
        o = bytes([fl, align]) + put_uleb(size) + gbh[off:off + size]
        if fl & 2:
            o += put_uleb(nrel)
            for tgt, _, gap, a, bb in gdr[first:first + nrel]:
                o += put_uleb(gap) + bytes([tgt])
                o += (put_uleb(a) + put_uleb(bb)) if tgt == 0 else put_uleb(a)
        out += o
    secs[5] = out

    locals_ = sorted([(row[3], row) for row in gft] + [(row[3], row) for row in gvt])
    out = put_uleb(len(git) + len(locals_))
    for kind, _, cap, _, mod, o, ty, ext, _ in git:
        b0 = kind | (32 if ext else 0)
        out += bytes([b0]) + put_uleb(ty)
        if kind == 10:
            out += bytes([cap])
        if ext:
            out += put_uleb(ext)
    for uid, row in locals_:
        kind, keep = row[0], row[1]
        ty, ext = row[4], row[5]
        b0 = kind | (keep << 4) | (32 if ext else 0)
        out += bytes([b0]) + put_uleb(ty)
        if ext:
            out += put_uleb(ext)
        if kind == 1:
            if ext & 32:
                out += put_uleb(row[6])
            if ext & 64:
                out += put_uleb(row[7])
    secs[6] = out
    for k in (2, 3, 4, 5, 6):
        if g[12] & (1 << k):
            del secs[k]
    return dict(flags=flags, required=p["required"], sections=secs)


def roundtrip(path):
    raw = open(path, "rb").read()
    v2 = v2_sections(raw)
    v3 = to_v3(v2)
    back = to_v2(v3)
    for k in [k for k in v2["sections"] if k != 10]:
        if back["sections"][k] != v2["sections"][k]:
            return "section %d differs" % k
    if back["flags"] != v2["flags"]:
        return "flags differ"
    if back["required"] != v2["required"]:
        return "required features differ"
    return "ok (%d bytes of v2 sections, %d bytes of v3 file)" % (sum(len(v) for k, v in v2["sections"].items() if k != 10), len(v3))


if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "roundtrip":
        try:
            print(roundtrip(sys.argv[2]))
        except Refuse as e:
            print("refused:", e)
            sys.exit(1)
    else:
        print(__doc__)
        sys.exit(2)
