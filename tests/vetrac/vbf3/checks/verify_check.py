#!/usr/bin/env python3
"""verifier check: compl --verify-core [--canonical] accepts the modules compl writes and refuses damaged ones. The damaged modules are made here by
editing section payloads and recomputing the container hashes, so only the verifier (not the hash check) can see the fault. usage: verify_check.py [compl]"""
import sys, os, subprocess, hashlib, struct, tempfile, shutil
compl = sys.argv[1] if len(sys.argv) > 1 else '/root/.tmp/compl'
fails = checks = 0
def chk(n, ok, d=''):
    global fails, checks
    checks += 1
    if not ok: fails += 1; print('FAIL', n, d)
def uleb(v):
    o = bytearray()
    while True:
        b = v & 127; v >>= 7
        if v: o.append(b | 128)
        else: o.append(b); return bytes(o)
def rd_uleb(b, p):
    v = s = 0
    while True:
        x = b[p]; p += 1; v |= (x & 127) << s; s += 7
        if x < 128: return v, p
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import v2view
def parse(d): return v2view.parse_module(d)
def build(m): return v2view.build_module(m)
def verify(path, canon=False):
    a = [compl, '--verify-core', path] + (['--canonical'] if canon else [])
    return subprocess.run(a, capture_output=True, text=True)
W = tempfile.mkdtemp(prefix='verify_check_', dir='/root/.tmp')
try:
    srcs = {
        'const': '$fn: main(int64 argc, ptr argv) -> int64 { $ret 3; }\n',
        'loop': '$fn: add(int64 a, int64 b) -> int64 { $ret a + b; }\n$fn: main(int64 argc, ptr argv) -> int64 { $var: int64 s <- 0; $var: int64 i <- 0; $while (i < 10) { s <- add(s, i); i <- i + 1; } $ret s; }\n',
    }
    for name, src in srcs.items():
        open(W + '/a.vtra', 'w').write(src)
        r = subprocess.run([compl, W + '/a.vtra', '--emit-vbf', W + '/a.vbf', '-o', W + '/a.x'], capture_output=True, text=True)
        chk(name + ' compiles', r.returncode == 0, r.stderr[:200])
        d = open(W + '/a.vbf', 'rb').read()
        chk(name + ' verified', verify(W + '/a.vbf').returncode == 0, verify(W + '/a.vbf').stderr[:200])
        chk(name + ' canonical', verify(W + '/a.vbf', True).returncode == 0, verify(W + '/a.vbf', True).stderr[:200])
        m0 = parse(d)
        def variant(edit, label, safe_fails, canon_fails=None):
            m = parse(d); edit(m)
            try:
                open(W + '/m.vbf', 'wb').write(build(m))
            except v2view.tc.Refuse:
                # the container carries the sections as tables: a fault the tables cannot hold is refused when the file is written
                if safe_fails: chk('%s %s refused (when written)' % (name, label), True)
                else: print('skipped (the tables hold no such form):', name, label)
                return
            r1 = verify(W + '/m.vbf'); r2 = verify(W + '/m.vbf', True)
            if safe_fails:
                chk('%s %s refused (safe)' % (name, label), r1.returncode != 0 and r2.returncode != 0, r1.stderr[:150])
            else:
                chk('%s %s accepted (safe)' % (name, label), r1.returncode == 0, r1.stderr[:150])
                chk('%s %s refused (canonical)' % (name, label), r2.returncode != 0, 'accepted')
        sec = lambda m, k: [s for s in m['secs'] if s[0] == k][0]
        # ---- damaged modules (safe level)
        def e_dist(m):
            f = sec(m, 10); b = bytearray(f[2])
            # the first value operand of the first instruction after the header byte: set an impossible distance
            b[-2] = 0x7F if name == 'const' else b[-2]
            f[2] = bytes(b)
        if name == 'loop':
            def e_trunc(m):
                f = sec(m, 10); b = f[2]; f[2] = b[:-1]
            variant(e_trunc, 'last byte cut', True)
        def e_opcode(m):
            f = sec(m, 10); b = bytearray(f[2]); n, p = rd_uleb(b, 0); b[p] = 0xFD; f[2] = bytes(b)
        variant(e_opcode, 'reserved opcode', True)
        def e_dup_type(m):
            t = sec(m, 3); n, p = rd_uleb(t[2], 0)
            # repeat the first entry (an int type): two equal entries
            first = t[2][p:p + 2] if t[2][p] == 1 and t[2][p + 1] < 128 else None
            t[2] = uleb(n + 1) + t[2][p:] + (first or b'\x01\x08')
        variant(e_dup_type, 'duplicate type', True)
        def e_row_type(m):
            e = sec(m, 6); b = bytearray(e[2]); n, p = rd_uleb(b, 0); b[p + 1] = 120; e[2] = bytes(b)
        variant(e_row_type, 'entity type out of range', True)
        def e_nomain(m):
            mt = sec(m, 1); b = bytearray(mt[2]); b[-1] = 0x7F; mt[2] = bytes(b)
        variant(e_nomain, 'entry out of range', True)
        # ---- canonical-only faults
        def e_unused_type(m):
            t = sec(m, 3); n, p = rd_uleb(t[2], 0); t[2] = uleb(n + 1) + t[2][p:] + b'\x01\x18'
        variant(e_unused_type, 'unused type', False)
        if name == 'const':
            def e_retconst(m):
                f = sec(m, 10); b = f[2]
                # main: ... 0C 03 (ret.i 3) at the end; write iconst.64 3, ret 1 instead
                assert b[-2:] == b'\x0c\x03', b[-6:].hex()
                nb = b[:-2] + b'\x1b\x03\x00\x01'
                n, p = rd_uleb(nb, 0)
                # the body size prefix of the last function changes: rebuild by finding it
                f[2] = nb
            m = parse(d)
            fl = sec(m, 10)
            # one body per local function: only fix the size when there is exactly one prelude-free body; otherwise rebuild sizes by walking
            bodies = []; p = 0
            while p < len(fl[2]):
                sz, q = rd_uleb(fl[2], p); bodies.append(fl[2][q:q + sz]); p = q + sz
            def e_ret(m):
                f = sec(m, 10); bl = list(bodies)
                assert bl[-1][-2:] == b'\x0c\x03', bl[-1][-6:].hex()
                bl[-1] = bl[-1][:-2] + b'\x1b\x03\x00\x01'
                f[2] = b''.join(uleb(len(x)) + x for x in bl)
            variant(e_ret, 'ret of a constant', False)
            def e_dead(m):
                f = sec(m, 10); bl = list(bodies)
                bl[-1] = bl[-1][:-2] + b'\x18\x00' + bl[-1][-2:]
                f[2] = b''.join(uleb(len(x)) + x for x in bl)
            variant(e_dead, 'dead constant', False)
finally:
    shutil.rmtree(W, ignore_errors=True)
print('verify: %d checks, %d failures' % (checks, fails)); sys.exit(1 if fails else 0)
