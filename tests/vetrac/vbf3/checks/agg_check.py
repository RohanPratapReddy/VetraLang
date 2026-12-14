#!/usr/bin/env python3
"""aggregate values in the core: struct and array types are added to the type table of a compiled module and the body of main is written by hand (zero, insert, extract, nested
aggregates, a load and a store through memory, layouts 0 to 3, a union); every module is verified with --verify-core and lowered by --from-vbf, and the exit code is the value that
the body computes. usage: agg_check.py [compl]"""
import sys, os, subprocess, tempfile, shutil, struct, hashlib
compl = sys.argv[1] if len(sys.argv) > 1 else '/root/.tmp/compl'
pbc = os.path.join(os.path.dirname(os.path.abspath(compl)), 'pbc')  # lowering a container is done by pbc, which stands beside compl
fails = checks = 0
def chk(n, ok, d=''):
    global fails, checks
    checks += 1
    if not ok: fails += 1; print('FAIL', n, d)
def uleb(b, p):
    v = s = 0
    while True:
        x = b[p]; p += 1; v |= (x & 127) << s; s += 7
        if x < 128: return v, p
def enc(v):
    o = bytearray()
    while True:
        c = v & 127; v >>= 7
        if v: o.append(c | 128)
        else: o.append(c); return bytes(o)
def leaf(k, fl, p): return hashlib.sha256(b'\x00' + struct.pack('<HHI', k, fl & 1, len(p)) + p).digest()
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import v2view
rebuild = v2view.rebuild

W = tempfile.mkdtemp(prefix='agg_', dir='/root/.tmp')
def parse_typs(p):
    cnt, pos = uleb(p, 0); ents = []
    for _ in range(cnt):
        s = pos; tag = p[pos]; pos += 1
        if tag == 1: _, pos = uleb(p, pos)
        elif tag == 2: pos += 1
        elif tag == 3: _, pos = uleb(p, pos); pos += 1
        elif tag in (4, 6): _, pos = uleb(p, pos); _, pos = uleb(p, pos)
        elif tag == 7:
            pos += 1; _, pos = uleb(p, pos); n, pos = uleb(p, pos)
            for _ in range(n): _, pos = uleb(p, pos)
        elif tag == 13:
            _, pos = uleb(p, pos); n, pos = uleb(p, pos)
            for _ in range(n): _, pos = uleb(p, pos)
        elif tag == 11:
            n, pos = uleb(p, pos)
            for _ in range(n + 1): _, pos = uleb(p, pos)
        ents.append(p[s:pos])
    return ents
try:
    open(W + '/m.vtra', 'w').write('$fn: main(int64 argc, ptr argv) -> int64 { $ret argc + 4; }\n')
    r = subprocess.run([compl, '--no-prelude', W + '/m.vtra', '--emit-vbf', W + '/m.vbf', '-o', W + '/m.x'], capture_output=True, text=True)
    chk('compile', r.returncode == 0, r.stderr[:200])
    d = open(W + '/m.vbf', 'rb').read()
    sect = v2view.sections_of(d)
    ents = parse_typs(sect[3])
    def add(e):
        if e in ents: return ents.index(e)
        ents.append(e); return len(ents) - 1
    i64 = add(b'\x01\x40'); i8 = add(b'\x01\x08'); i32 = add(b'\x01\x20'); ptr = add(b'\x03' + enc(i8) + b'\x00')
    def struct_t(layout, al, fields): return add(bytes([7, layout]) + enc(al) + enc(len(fields)) + b''.join(enc(f) for f in fields))
    def array_t(el, n): return add(bytes([6]) + enc(el) + enc(n))
    S = struct_t(0, 0, [i64, i8])                 # auto layout: the i64 field first, then the i8
    SC = struct_t(1, 0, [i8, i64])                # repr(C): the i8 first, 7 bytes of padding, the i64
    SP = struct_t(2, 0, [i8, i64])                # packed: no padding
    ST = struct_t(3, 0, [i64])                    # transparent
    A = array_t(i32, 4)
    N = struct_t(0, 0, [i8, S])                   # a struct that holds a struct
    NA = struct_t(1, 8, [A, i8])                  # a struct with an array field and an explicit alignment
    U = add(bytes([13]) + enc(0) + enc(2) + enc(i64) + enc(i8))
    F32 = add(b'\x02\x02'); F64 = add(b'\x02\x03')
    VF = add(bytes([4]) + enc(F32) + enc(64))                      # 64 lanes of f32: 256 bytes
    VD = add(bytes([4]) + enc(F64) + enc(32))                      # 32 lanes of f64: 256 bytes
    typs = enc(len(ents)) + b''.join(ents)
    base = rebuild(d, 3, typs, 1024)
    def one(sz): return bytes([0x1b, sz])
    cases = {}
    def ins(agg, val, idx, cur): return bytes([0xbc, cur - agg, cur - val, idx])
    # S: zero, insert 20 into field 0, insert 3 (i8) into field 1, extract both, add: 20 + 3
    cases['struct'] = (bytes([0x13]) + enc(S) +                        # %2 zero S
        bytes([0x1b, 20]) +                                              # %3 iconst.64 20
        ins(2, 3, 0, 4) +                                                # %4 insert
        bytes([0x18, 3]) +                                               # %5 iconst.8 3
        ins(4, 5, 1, 6) +                                                # %6 insert
        bytes([0xbb, 1, 0]) +                                            # %7 extract field 0 (i64)
        bytes([0xbb, 2, 1]) +                                            # %8 extract field 1 (i8)
        bytes([0x79]) + enc(i64) + bytes([1]) +                          # %9 zext to i64
        bytes([0x20, 3, 1]) +                                            # %10 add
        bytes([0x00, 1]), 23)
    cases['array'] = (bytes([0x13]) + enc(A) +                          # %2 zero [4 x i32]
        bytes([0x1a, 9]) +                                               # %3 iconst.32 9
        ins(2, 3, 2, 4) +                                                # %4 insert at 2
        bytes([0xbb, 1, 2]) +                                            # %5 extract 2
        bytes([0x79]) + enc(i64) + bytes([1]) +                          # %6 zext
        bytes([0x20, 7, 1]) +                                            # %7 add argc
        bytes([0x00, 1]), 10)
    cases['nested'] = (bytes([0x13]) + enc(S) +                         # %2
        bytes([0x1b, 20]) + ins(2, 3, 0, 4) +                            # %3 %4 S with field 0 = 20
        bytes([0x13]) + enc(N) +                                         # %5 zero N
        ins(5, 4, 1, 6) +                                                # %6 insert S into field 1 of N
        bytes([0xbb, 1, 1]) +                                            # %7 extract field 1 (S)
        bytes([0xbb, 1, 0]) +                                            # %8 extract field 0 of it
        bytes([0x00, 1]), 20)
    # the same field read back from every layout: layout 1 and 2 put the i64 at another offset than layout 0
    for nm, T in (('layout_c', SC), ('layout_packed', SP)):
        cases[nm] = (bytes([0x13]) + enc(T) + bytes([0x1b, 33]) + ins(2, 3, 1, 4) + bytes([0x18, 5]) + ins(4, 5, 0, 6) +
            bytes([0xbb, 1, 1]) + bytes([0x00, 1]), 33)
    cases['transparent'] = (bytes([0x13]) + enc(ST) + bytes([0x1b, 44]) + ins(2, 3, 0, 4) + bytes([0xbb, 1, 0]) + bytes([0x00, 1]), 44)
    cases['array_in_struct'] = (bytes([0x13]) + enc(NA) + bytes([0x13]) + enc(A) + bytes([0x1a, 7]) + ins(3, 4, 3, 5) +   # %2 NA, %3 A, %4 7, %5 A[3] = 7
        ins(2, 5, 0, 6) + bytes([0xbb, 1, 0]) +                          # %6 NA.0 = A, %7 extract A
        bytes([0xbb, 1, 3]) + bytes([0x79]) + enc(i64) + bytes([1]) + bytes([0x00, 1]), 7)
    # vectors of 256 bytes: splat 1.5, add the vector to itself, reduce by the float sum (64 * 3.0 = 192), convert to an integer
    cases['vector_f32_256'] = (bytes([0x12]) + enc(F32) + struct.pack('<f', 1.5) + bytes([0xb0]) + enc(VF) + bytes([1]) + bytes([0x68, 0, 1, 1]) +
        bytes([0xb4, 8, 1]) + bytes([0x7c]) + enc(i64) + bytes([1]) + bytes([0x00, 1]), 192)
    cases['vector_f64_256'] = (bytes([0x12]) + enc(F64) + struct.pack('<d', 2.5) + bytes([0xb0]) + enc(VD) + bytes([1]) + bytes([0x68, 0, 1, 1]) +
        bytes([0xb4, 8, 1]) + bytes([0x7c]) + enc(i64) + bytes([1]) + bytes([0x00, 1]), 160)
    # through memory: alloca, store the aggregate, load it back, extract
    cases['memory'] = (bytes([0x90]) + enc(S) + bytes([2]) +            # %2 alloca S
        bytes([0x13]) + enc(S) + bytes([0x1b, 21]) + ins(3, 4, 0, 5) +   # %3 zero, %4 21, %5 insert
        bytes([0x89, 1, 4, 0x0f]) +                                      # store %5 to %2
        bytes([0x88]) + enc(S) + bytes([4, 0x0f]) +                      # %6 load S from %2
        bytes([0xbb, 1, 0]) + bytes([0x00, 1]), 21)
    for name, (code, want) in cases.items():
        flow = enc(len(code)) + code
        open(W + '/' + name + '.vbf', 'wb').write(rebuild(base, 10, flow))
        r = subprocess.run([compl, '--verify-core', W + '/' + name + '.vbf'], capture_output=True, text=True)
        chk(name + ' verifies', r.returncode == 0 and 'verified' in r.stdout, (r.stdout + r.stderr)[:300])
        r = subprocess.run([pbc, W + '/' + name + '.vbf', '-o', W + '/' + name + '.x'], capture_output=True, text=True)
        chk(name + ' lowers', r.returncode == 0 and os.path.exists(W + '/' + name + '.x'), (r.stdout + r.stderr)[:300])
        if os.path.exists(W + '/' + name + '.x'):
            rc = subprocess.run([W + '/' + name + '.x']).returncode
            chk(name + ' computes ' + str(want), rc == want, str(rc))
    # refusals: an index out of range, a field of the wrong type, extract on a scalar
    bad = {
        'index': (bytes([0x13]) + enc(S) + bytes([0xbb, 1, 2]) + bytes([0x00, 1]), 'index'),
        'wrong_field': (bytes([0x13]) + enc(S) + bytes([0x1b, 1]) + ins(2, 3, 1, 4) + bytes([0xbb, 1, 0]) + bytes([0x00, 1]), 'field'),
        'scalar': (bytes([0x1b, 1]) + bytes([0xbb, 1, 0]) + bytes([0x00, 1]), 'struct or an array'),
    }
    for name, (code, frag) in bad.items():
        flow = enc(len(code)) + code
        open(W + '/b_' + name + '.vbf', 'wb').write(rebuild(base, 10, flow))
        r = subprocess.run([compl, '--verify-core', W + '/b_' + name + '.vbf'], capture_output=True, text=True)
        chk('refused: ' + name, r.returncode != 0 and frag in (r.stdout + r.stderr), (r.stdout + r.stderr)[:200])
    # by value: a function that takes a struct and returns one, called from main; a struct that is a block parameter
    open(W + '/n.vtra', 'w').write('$fn: f(int64 x) -> int64 { $ret x + 1; }\n$fn: main(int64 argc, ptr argv) -> int64 { $ret f(argc); }\n')
    r = subprocess.run([compl, '--no-prelude', W + '/n.vtra', '--emit-vbf', W + '/n.vbf', '-o', W + '/n.x'], capture_output=True, text=True)
    chk('compile two functions', r.returncode == 0, r.stderr[:200])
    d2 = open(W + '/n.vbf', 'rb').read()
    sect2 = v2view.sections_of(d2)
    ents2 = parse_typs(sect2[3])
    def add2(e):
        if e in ents2: return ents2.index(e)
        ents2.append(e); return len(ents2) - 1
    j64 = add2(b'\x01\x40'); j8 = add2(b'\x01\x08')
    S2 = add2(bytes([7, 0]) + enc(0) + enc(2) + enc(j64) + enc(j8))
    G = add2(bytes([0x0b]) + enc(1) + enc(S2) + enc(S2))
    base2 = rebuild(rebuild(d2, 3, enc(len(ents2)) + b''.join(ents2)), 6, bytes.fromhex('02' '10') + enc(G) + bytes.fromhex('00') + sect2[6][-1:])
    fbody = (bytes([0xbb, 1, 0]) + bytes([0x1b, 1]) + bytes([0x20, 2, 1]) + bytes([0xbc, 4, 1, 0]) + bytes([0x00, 1]))
    mbody = (bytes([0x13]) + enc(S2) + bytes([0x1b, 20]) + bytes([0xbc, 2, 1, 0]) +          # %2 zero, %3 = 20, %4 = S{20}
        bytes([0xc0, 0, 1, 1]) +                                                             # %5 = f(%4)
        bytes([0xbb, 1, 0]) + bytes([0x00, 1]))                                              # %6 = %5.0, return
    jbody = (bytes([0x13]) + enc(S2) + bytes([0x1b, 7]) + bytes([0xbc, 2, 1, 0]) +            # %2 zero, %3 = 7, %4 = S{7}
        bytes([0x1b, 9]) + bytes([0xbc, 4, 1, 0]) +                                          # %5 = 9, %6 = S{9}
        bytes([0x1b, 1]) + bytes([0x58, 8, 1]) +                                             # %7 = 1, %8 = argc == 1
        bytes([0x02, 1, 0x01, 1, 5, 0x00, 3]) +                                              # brif: then to the join with %4, else with %6
        bytes([0xbb, 1, 0]) + bytes([0x00, 1]))                                              # %10 = parameter.0, return
    cases2 = {'call_by_value': (fbody, mbody, [(0, 21)]), 'edge_by_value': (None, jbody, [(0, 7), (3, 9)])}
    for name, (fb, mb, runs) in cases2.items():
        bodies = (enc(len(fb)) + fb if fb is not None else b'') 
        if fb is None: bodies = enc(len(bytes([0x00, 1]))) + bytes([0x00, 1])
        flow = bodies + enc(len(mb)) + mb
        open(W + '/' + name + '.vbf', 'wb').write(rebuild(base2, 10, flow))
        r = subprocess.run([compl, '--verify-core', W + '/' + name + '.vbf'], capture_output=True, text=True)
        chk(name + ' verifies', r.returncode == 0 and 'verified' in r.stdout, (r.stdout + r.stderr)[:300])
        r = subprocess.run([pbc, W + '/' + name + '.vbf', '-o', W + '/' + name + '.x'], capture_output=True, text=True)
        chk(name + ' lowers', r.returncode == 0 and os.path.exists(W + '/' + name + '.x'), (r.stdout + r.stderr)[:300])
        if os.path.exists(W + '/' + name + '.x'):
            for extra, want in runs:
                rc = subprocess.run([W + '/' + name + '.x'] + ['a'] * extra).returncode
                chk(name + ' returns %d with %d extra arguments' % (want, extra), rc == want, str(rc))
    # a malformed type: a field that is not an earlier type
    ents2 = list(ents); ents2.append(bytes([7, 0]) + enc(0) + enc(1) + enc(len(ents2) + 5))
    open(W + '/b_type.vbf', 'wb').write(rebuild(d, 3, enc(len(ents2)) + b''.join(ents2), 1024))
    r = subprocess.run([compl, '--verify-core', W + '/b_type.vbf'], capture_output=True, text=True)
    chk('refused: forward field', r.returncode != 0 and 'earlier type' in (r.stdout + r.stderr), (r.stdout + r.stderr)[:200])
finally:
    shutil.rmtree(W, ignore_errors=True)
print('aggregates: %d checks, %d failures' % (checks, fails))
sys.exit(1 if fails else 0)
