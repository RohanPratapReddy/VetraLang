#!/usr/bin/env python3
"""data check: addresses inside data (the RELOC flag of a DATA blob, the constant kind bytes) and global variables (a GLOBAL row, gaddr) are written by compl,
accepted by the verifier and refused when damaged (the container hashes are recomputed so only the verifier can see the fault). usage: data_check.py [compl]"""
import sys, os, subprocess, tempfile, shutil
compl = sys.argv[1] if len(sys.argv) > 1 else '/root/.tmp/compl'
# compl writes the container and pbc, which stands beside it, makes the program: compile_native.sh does both
NATIVE = ['sh', os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', '..', 'vetra', 'vdk', 'tools', 'vetrac', 'compile_native.sh')]
os.environ['COMPL'] = os.path.abspath(compl)
HERE = os.path.dirname(os.path.abspath(__file__)); LANGD = os.path.join(HERE, '..', '..', 'compl')
src = open(HERE + '/verify_check.py').read().split("W = tempfile.mkdtemp")[0].replace("compl = sys.argv[1] if len(sys.argv) > 1 else '/root/.tmp/compl'", '')
exec(src)
W = tempfile.mkdtemp(prefix='data_check_', dir=os.environ.get('TMPDIR', '/root/.tmp'))
sec = lambda m, k: [s for s in m['secs'] if s[0] == k][0]

def emit(name):
    prof = open(LANGD + '/lang/%s.prof' % name).read().split() if os.path.exists(LANGD + '/lang/%s.prof' % name) else []
    r = subprocess.run([compl] + prof + [LANGD + '/lang/%s.vtra' % name, '--emit-vbf', W + '/a.vbf', '-o', W + '/a.x'], capture_output=True, text=True)
    assert r.returncode == 0, r.stderr[:200]
    return open(W + '/a.vbf', 'rb').read()

def blobs(p):
    """the DATA blobs of a payload: (flags, align, size, bytes offset, reloc list [(slot, kind, a, b)], end)"""
    cnt, q = rd_uleb(p, 0); out = []
    for _ in range(cnt):
        fl, al = p[q], p[q + 1]; sz, q = rd_uleb(p, q + 2); bo = q; q += sz; rel = []
        if fl & 2:
            nr, q = rd_uleb(p, q); end_prev = 0
            for _ in range(nr):
                gap, q = rd_uleb(p, q); t = p[q]; q += 1; a, q = rd_uleb(p, q); b = 0
                if t == 0: b, q = rd_uleb(p, q)
                rel.append((end_prev + gap, t, a, b)); end_prev = end_prev + gap + 8
        out.append((fl, al, sz, bo, rel, q))
    return out

def rebuild(m, edit, label, canon_only=False, expect_safe=False):
    mm = parse(m_bytes); edit(mm)
    try:
        open(W + '/m.vbf', 'wb').write(build(mm))
    except v2view.tc.Refuse:
        if canon_only: print('skipped (the tables hold no such form):', label)
        else: chk(label + ' refused (when written)', True)
        return
    r1 = verify(W + '/m.vbf'); r2 = verify(W + '/m.vbf', True)
    if canon_only:
        chk(label + ' accepted (safe)', r1.returncode == 0, r1.stderr[:150]); chk(label + ' refused (canonical)', r2.returncode != 0, 'accepted')
    else:
        chk(label + ' refused', r1.returncode != 0 and r2.returncode != 0, r1.stderr[:150])
try:
    # ---- a class with a table of method addresses: the pool blob has relocations
    d = emit('cls_virtual'); m_bytes = d
    m0 = parse(d)
    chk('class module verifies (safe)', verify(W + '/a.vbf').returncode == 0, verify(W + '/a.vbf').stderr[:150])
    chk('class module verifies (canonical)', verify(W + '/a.vbf', True).returncode == 0, verify(W + '/a.vbf', True).stderr[:150])
    data = sec(m0, 5)[2]; bl = blobs(data)
    chk('a blob has relocations', any(b[0] & 2 for b in bl), str([b[:3] for b in bl]))
    pool = [b for b in bl if b[0] & 2][0]; rel = pool[4]
    chk('relocations name function and data addresses', any(r[1] == 1 for r in rel), str(rel[:4]))
    bi = bl.index(pool)
    # damage 1: a slot that is not zero in the file (canonical form only)
    def e_nonzero(m):
        s5 = sec(m, 5); b = bytearray(s5[2]); b[pool[3] + rel[0][0]] = 1; s5[2] = bytes(b)
    rebuild(d, e_nonzero, 'nonzero slot', canon_only=True)
    # damage 2: the first slot moved beyond the blob: the gap is the first ULEB after the relocation count
    def e_beyond(m):
        s5 = sec(m, 5); b = bytearray(s5[2])
        nr, q = rd_uleb(b, pool[3] + pool[2]); b[q] = 0x7F if b[q] < 0x7F else b[q]
        s5[2] = bytes(b[:q]) + uleb(pool[2]) + bytes(b[q + 1:]) if True else bytes(b)
    rebuild(d, e_beyond, 'slot beyond the blob')
    # damage 3: a function target that is a native import row or out of range
    def e_target(m):
        s5 = sec(m, 5); b = bytearray(s5[2]); q = pool[3] + pool[2]; nr, q = rd_uleb(b, q)
        # walk to the first function target
        for r in rel:
            gap, q = rd_uleb(b, q); t = b[q]; q += 1
            if t == 1: b[q] = 0x7F; break
            a, q = rd_uleb(b, q); b2, q = rd_uleb(b, q)
        s5[2] = bytes(b)
    rebuild(d, e_target, 'function target out of range')
    # damage 4: an unknown relocation target kind
    def e_kind(m):
        s5 = sec(m, 5); b = bytearray(s5[2]); q = pool[3] + pool[2]; nr, q = rd_uleb(b, q); gap, q = rd_uleb(b, q); b[q] = 5; s5[2] = bytes(b)
    rebuild(d, e_kind, 'unknown relocation target')
    # damage 5: a relocation flag with an empty list
    def e_empty(m):
        s5 = sec(m, 5); b = bytearray(s5[2]); q = pool[3] + pool[2]; s5[2] = bytes(b[:q]) + b'\x00' + bytes(b[q + 1 + 0:]) if False else bytes(b[:q]) + b'\x00'
    rebuild(d, e_empty, 'empty relocation list')
    # ---- global variables: a GLOBAL row, an initial byte constant, gaddr
    d = emit('globals'); m_bytes = d; m0 = parse(d)
    chk('globals module verifies (safe)', verify(W + '/a.vbf').returncode == 0, verify(W + '/a.vbf').stderr[:150])
    chk('globals module verifies (canonical)', verify(W + '/a.vbf', True).returncode == 0, verify(W + '/a.vbf', True).stderr[:150])
    enty = sec(m0, 6)[2]; cnt, q = rd_uleb(enty, 0); grows = []
    for i in range(cnt):
        b0 = enty[q]; q += 1; t, q = rd_uleb(enty, q)
        if b0 & 15 == 10: q += 1
        ext = 0; al = init = None
        if b0 & 32: ext, q = rd_uleb(enty, q)
        if b0 & 15 == 1:
            if ext & 32: al, q = rd_uleb(enty, q)
            if ext & 64: init, q = rd_uleb(enty, q)
            grows.append((i, b0, t, ext, al, init, q))
    chk('one global row after the functions', len(grows) == 1 and grows[0][0] == cnt - 1 and grows[0][1] == 49, str(grows))
    chk('a mutable global with an alignment of 16', grows[0][3] & 1 == 1 and grows[0][4] == 16)
    cn = sec(m0, 4)[2] if any(s[0] == 4 for s in m0['secs']) else b''
    chk('the initial bytes are the first constant', grows[0][5] == 0 and cn[1] == 6 if grows[0][5] is not None else True, cn[:6].hex())
    g = grows[0]
    # damage 6: MUTABLE with READONLY
    def e_flags(m):
        e = sec(m, 6); b = bytearray(e[2]); qq = g[6]
        # the ext byte is the second to last field before align: find it by position: row start + 1 (b0) + type uleb
        st = qq
        # recompute the offset of the ext byte
        pos = 0
        c, pos = rd_uleb(b, 0)
        for i in range(c):
            b0 = b[pos]; pos += 1; t, pos = rd_uleb(b, pos)
            if b0 & 15 == 10: pos += 1
            if i == g[0]: b[pos] = b[pos] | 8; break
            if b0 & 32:
                x, pos = rd_uleb(b, pos)
        e[2] = bytes(b)
    rebuild(d, e_flags, 'mutable and readonly')
    # damage 7: an alignment that is not a power of two
    def e_align(m):
        e = sec(m, 6); b = bytearray(e[2]); pos = 0
        c, pos = rd_uleb(b, 0)
        for i in range(c):
            b0 = b[pos]; pos += 1; t, pos = rd_uleb(b, pos)
            if b0 & 15 == 10: pos += 1
            x = 0
            if b0 & 32: x, pos = rd_uleb(b, pos)
            if i == g[0]: b[pos] = 12; break
        e[2] = bytes(b)
    rebuild(d, e_align, 'alignment that is not a power of two')
    # damage 8: the initializer names another constant type (the byte constant's array shortened is not an error, a zero blob size is fine); here a constant out of range
    def e_init(m):
        e = sec(m, 6); b = bytearray(e[2]); pos = 0
        c, pos = rd_uleb(b, 0)
        for i in range(c):
            b0 = b[pos]; pos += 1; t, pos = rd_uleb(b, pos)
            if b0 & 15 == 10: pos += 1
            x = 0
            if b0 & 32: x, pos = rd_uleb(b, pos)
            if i == g[0]: pos += 1; b[pos] = 99; break
        e[2] = bytes(b)
    rebuild(d, e_init, 'initializer out of range')
    # a global before a function row is refused by this reader (the order of the rows is functions first)
    # ---- the back end builds and runs them
    r = subprocess.run([*NATIVE, LANGD + '/lang/globals.vtra', '-o', W + '/g.x'] + (open(LANGD + '/lang/globals.prof').read().split() if os.path.exists(LANGD + '/lang/globals.prof') else []), capture_output=True, text=True)
    want = int(open(LANGD + '/lang/globals.rc').read()) if os.path.exists(LANGD + '/lang/globals.rc') else 0
    chk('globals program runs', r.returncode == 0 and subprocess.run([W + '/g.x']).returncode == want, r.stderr[:150])
    r = subprocess.run([*NATIVE, LANGD + '/lang/cls_virtual.vtra', '-o', W + '/c.x'], capture_output=True, text=True)
    want = int(open(LANGD + '/lang/cls_virtual.rc').read()) if os.path.exists(LANGD + '/lang/cls_virtual.rc') else 0
    chk('class program runs', r.returncode == 0 and subprocess.run([W + '/c.x']).returncode == want, r.stderr[:150])
finally:
    shutil.rmtree(W, ignore_errors=True)
print('data: %d checks, %d failures' % (checks, fails)); sys.exit(1 if fails else 0)
