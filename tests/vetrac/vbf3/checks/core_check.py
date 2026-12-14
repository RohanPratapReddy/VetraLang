#!/usr/bin/env python3
"""Spec core declaration sections check (TYPS, ENTY, META.entry) against docs/platform/vbf/4 and 9, cross-checked with the function section.
usage: core_check.py [compl]"""
import sys, os, subprocess, tempfile, shutil, struct, hashlib
compl = sys.argv[1] if len(sys.argv) > 1 else '/root/.tmp/compl'
fails = checks = 0
def chk(n, ok, d=''):
    global fails, checks
    checks += 1
    if not ok: fails += 1; print('FAIL', n, d)
def uleb(b, p):
    v = s = 0
    while True:
        x = b[p]; p += 1; v |= (x & 127) << s; s += 7
        if x < 128:
            return v, p
def minimal(b, p0, p1):  # canonical LEB: no trailing zero group
    return not (p1 - p0 > 1 and b[p1 - 1] == 0)
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import v2view
def sections(d):
    v = v2view.sections_of(d)
    return sorted(v), v
def virb_funcs(v):
    p = 5; n, p = uleb(v, p); p += n
    for _ in range(2): _, p = uleb(v, p)   # gsize, ginit
    gi = None
    # ginit bytes length is the second value; re-read
    p = 5; n, p = uleb(v, p); p += n; gs, p = uleb(v, p); gi, p = uleb(v, p); p += gi
    nr, p = uleb(v, p)
    for _ in range(nr): _, p = uleb(v, p); _, p = uleb(v, p)
    tot, p = uleb(v, p); nf, p = uleb(v, p); return v, p, nf
SRC = {
 'one': ('$fn: main(int64 argc, ptr argv) -> int64 { $ret 3; }\n', 1),
 'many': ('$fn: add(int64 a, int64 b) -> int64 { $ret a + b; }\n$fn: half(float64 x) -> float64 { $ret x / 2.0; }\n$fn: tag(uint8 c, bool f) -> bool { $ret f; }\n$fn: nop() -> void { }\n$fn: pass(ptr p) -> ptr { $ret p; }\n$fn: main(int64 argc, ptr argv) -> int64 { nop(); $ret add(1, 2); }\n', 6),
}
W = tempfile.mkdtemp(prefix='core_check_', dir='/root/.tmp')
try:
    for name, (src, nfun) in SRC.items():
        open(W + '/a.vtra', 'w').write(src)
        r = subprocess.run([compl, W + '/a.vtra', '--emit-vbf', W + '/a.vbf', '-o', W + '/a.x'], capture_output=True, text=True)
        chk(name + ' compiles', r.returncode == 0, r.stderr[:200])
        d = open(W + '/a.vbf', 'rb').read(); kinds, sec = sections(d)
        chk(name + ' kinds ascending with TYPS and ENTY', kinds == sorted(kinds) and 3 in kinds and 6 in kinds, str(kinds))
        t = sec[3]; p = 0; nt, p = uleb(t, p); types = []
        for i in range(nt):
            p0 = p; tag = t[p]; p += 1
            if tag == 1: w, p = uleb(t, p); e = (1, w)
            elif tag == 2: e = (2, t[p]); p += 1
            elif tag == 3: pe, p = uleb(t, p); tier = t[p]; p += 1; e = (3, pe, tier)
            elif tag == 6: el, p = uleb(t, p); cn_, p = uleb(t, p); e = (6, el, cn_)
            elif tag in (9, 10): e = (tag,)
            elif tag == 11:
                np_, p = uleb(t, p); ps = []
                for _ in range(np_): x, p = uleb(t, p); ps.append(x)
                rt, p = uleb(t, p); e = (11, tuple(ps), rt)
            else: chk(name + ' type tag', False, str(tag)); break
            types.append(e)
        chk(name + ' types consumed', p == len(t))
        chk(name + ' types distinct', len(set(types)) == len(types))
        def kids(e):
            return [e[1]] if e[0] in (3, 6) else (list(e[1]) + [e[2]] if e[0] == 11 else [])
        chk(name + ' members are earlier', all(all(k < i for k in kids(e)) for i, e in enumerate(types)))
        chk(name + ' int widths', all(e[1] in (1, 8, 16, 32, 64) for e in types if e[0] == 1))
        e_ = sec[6]; p = 0; n, p = uleb(e_, p); rows = []
        for i in range(n):
            b0 = e_[p]; p += 1; ty, p = uleb(e_, p)
            if b0 & 15 == 10: p += 1
            rows.append((b0, ty))
        chk(name + ' entity table consumed', p == len(e_))
        nimp = sum(1 for b0, _ in rows if b0 & 15 >= 8)
        rows_all = rows; rows = rows[nimp:]
        chk(name + ' imports first, locals are FUNC rows without ext', all(b0 & 15 >= 8 for b0, _ in rows_all[:nimp]) and all(b0 in (0, 16) for b0, _ in rows))
        chk(name + ' every row type is a fn type', all(types[ty][0] == 11 for _, ty in rows_all))
        # canonical post-order: types appear in the order of discovery from the rows
        order = []
        def visit(i):
            if i in order: return
            for k in kids(types[i]): visit(k)
            order.append(i)
        for _, ty in rows_all: visit(ty)
        chk(name + ' types are in post-order of the entity rows', order == list(range(len(order))) and len(order) <= len(types), str(order))
        # entry
        if 21 in sec: v, p, nf = virb_funcs(sec[21])
        else: v, p, nf = None, 0, n - nimp
        chk(name + ' entity count equals body count', n - nimp == nf, '%d %d' % (n, nf))
        meta = sec[1]; q = 3
        _pof = meta[q]; q += 1; _w, q = uleb(meta, q); _l, q = uleb(meta, q); entry, q = uleb(meta, q)
        chk(name + ' entry names a FUNC row', nimp < entry <= n and rows[entry - 1 - nimp][0] == 0, str(entry))
        chk(name + ' exactly one non-KEEP row', sum(1 for b0, _ in rows if b0 == 0) == 1)
        if v is not None:
            # cross-check signatures with the function section
            sigs = []
            for _ in range(nf):
                fi, p = uleb(v, p); sret, p = uleb(v, p); np_, p = uleb(v, p); ret, p = uleb(v, p)
                ps = []
                for _ in range(np_): x, p = uleb(v, p); ps.append(x)
                sigs.append((np_, ret, ps))
                ns, p = uleb(v, p)
                for _ in range(ns): _, p = uleb(v, p)
                nt_, p = uleb(v, p)
                for _ in range(nt_): _, p = uleb(v, p)
                _, p = uleb(v, p); cnt, p = uleb(v, p)
                for _ in range(cnt):
                    for _ in range(5): _, p = uleb(v, p)
                    while v[p] & 128: p += 1
                    p += 1
                    _, p = uleb(v, p)
            okc = True
            for (np_, ret, ps), (b0, ty) in zip(sigs, rows):
                ft = types[ty]; okc = okc and len(ft[1]) in (np_, np_ + 1)
            chk(name + ' parameter counts match the function section', okc)
finally:
    shutil.rmtree(W, ignore_errors=True)
print('core: %d checks, %d failures' % (checks, fails)); sys.exit(1 if fails else 0)
