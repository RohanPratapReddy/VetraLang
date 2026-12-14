#!/usr/bin/env python3
"""block parameters in the back end: a function body written by hand (edges with arguments, a first edge and a later edge to one block, two blocks with parameters) is put into
a compiled module, verified with --verify-core and lowered by --from-vbf; the program returns the argument of the edge that was taken. usage: block_params_check.py [compl]"""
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
W = tempfile.mkdtemp(prefix='block_params_', dir='/root/.tmp')
try:
    open(W + '/m.vtra', 'w').write('$fn: main(int64 argc, ptr argv) -> int64 { $ret argc + 4; }\n')
    r = subprocess.run([compl, '--no-prelude', W + '/m.vtra', '--emit-vbf', W + '/m.vbf', '-o', W + '/m.x'], capture_output=True, text=True)
    chk('compile', r.returncode == 0, r.stderr[:200])
    d = open(W + '/m.vbf', 'rb').read()
    # sanity: rebuilding with the same FLOW gives the same file
    flow = v2view.sections_of(d).get(10)
    chk('rebuild is the identity', rebuild(d, 10, flow) == d)
    bodies = {
        # then and else edges to one block with one parameter: the first edge defines it, the later one has no count
        'join': bytes.fromhex('1b05' '1b09' '580402' '0201' '010102' '0003' '0001'),
        # two blocks, one parameter each
        'split': bytes.fromhex('1b05' '1b09' '580402' '0201' '010102' '050103' '0001' '0001'),
    }
    for name, body in bodies.items():
        flow2 = enc(len(body)) + body
        open(W + '/' + name + '.vbf', 'wb').write(rebuild(d, 10, flow2))
        r = subprocess.run([compl, '--verify-core', W + '/' + name + '.vbf'], capture_output=True, text=True)
        chk(name + ' verifies', r.returncode == 0 and 'verified' in r.stdout, (r.stdout + r.stderr)[:300])
        r = subprocess.run([pbc, W + '/' + name + '.vbf', '-o', W + '/' + name + '.x'], capture_output=True, text=True)
        chk(name + ' lowers', r.returncode == 0 and os.path.exists(W + '/' + name + '.x'), (r.stdout + r.stderr)[:300])
        if os.path.exists(W + '/' + name + '.x'):
            rc0 = subprocess.run([W + '/' + name + '.x']).returncode
            rc5 = subprocess.run([W + '/' + name + '.x', 'a', 'b', 'c', 'd']).returncode
            chk(name + ' else edge (argc 1 is not 5) returns 5', rc0 == 5, str(rc0))
            chk(name + ' then edge (argc 5) returns 9', rc5 == 9, str(rc5))
    # invoke, tail call and resume (the feature EH): a module with two functions, the body of main replaced
    open(W + '/n.vtra', 'w').write('$var: int64 cell_head <- 0;\n$var: int64 cell_value <- 0;\n$fn: f(x: int64) -> int64 { $ret x + 1; }\n$fn: main(int64 argc, ptr argv) -> int64 { $ret f(argc); }\n')
    r = subprocess.run([compl, '--no-prelude', W + '/n.vtra', '--emit-vbf', W + '/n.vbf', '-o', W + '/n.x'], capture_output=True, text=True)
    chk('compile two functions', r.returncode == 0, r.stderr[:200])
    d2 = open(W + '/n.vbf', 'rb').read()
    flow2 = v2view.sections_of(d2).get(10)
    sz0, p0 = uleb(flow2, 0); fbody = flow2[p0:p0 + sz0]
    cases = {
        # invoke f(argc): the normal edge defines the result as the parameter of block 1, the unwind edge the pointer of the pad block 2
        'invoke': (bytes.fromhex('06' '00' '0102' '00' '04' '0001' '04'), 4, 2, 5),
        # tail call of f(argc)
        'tailcall': (bytes.fromhex('05' '00' '0102'), 0, 2, 5),
    }
    for name, (body, req_or, want0, want4) in cases.items():
        flow3 = enc(len(fbody)) + fbody + enc(len(body)) + body
        open(W + '/' + name + '.vbf', 'wb').write(rebuild(d2, 10, flow3, req_or))
        r = subprocess.run([compl, '--verify-core', W + '/' + name + '.vbf'], capture_output=True, text=True)
        chk(name + ' verifies', r.returncode == 0 and 'verified' in r.stdout, (r.stdout + r.stderr)[:300])
        r = subprocess.run([pbc, W + '/' + name + '.vbf', '-o', W + '/' + name + '.x'], capture_output=True, text=True)
        chk(name + ' lowers', r.returncode == 0 and os.path.exists(W + '/' + name + '.x'), (r.stdout + r.stderr)[:300])
        if os.path.exists(W + '/' + name + '.x'):
            rc0 = subprocess.run([W + '/' + name + '.x']).returncode
            rc4 = subprocess.run([W + '/' + name + '.x', 'a', 'b', 'c']).returncode
            chk(name + ' returns f(1)', rc0 == want0, str(rc0))
            chk(name + ' returns f(4)', rc4 == want4, str(rc4))
    # invoke without the feature EH is refused
    flow3 = enc(len(fbody)) + fbody + enc(9) + bytes.fromhex('06' '00' '0102' '00' '04' '0001' '04')
    open(W + '/noeh.vbf', 'wb').write(rebuild(d2, 10, flow3, 0))
    r = subprocess.run([compl, '--verify-core', W + '/noeh.vbf'], capture_output=True, text=True)
    chk('invoke without EH is refused', r.returncode != 0 and 'EH' in (r.stdout + r.stderr), (r.stdout + r.stderr)[:200])
finally:
    shutil.rmtree(W, ignore_errors=True)
print('block params: %d checks, %d failures' % (checks, fails))
sys.exit(1 if fails else 0)
