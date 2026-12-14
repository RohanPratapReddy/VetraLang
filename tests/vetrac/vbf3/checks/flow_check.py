#!/usr/bin/env python3
"""FLOW check: an independent decoder for the VBF 2.0 function bodies written by compl (docs/platform/vbf/5, 6).
Structure: body sizes, terminators, edge ranges, canonical block order, earlier first edge, operand distances, dominance, call arity.
usage: flow_check.py [compl]"""
import sys, os, subprocess, tempfile, shutil, struct, math
compl = sys.argv[1] if len(sys.argv) > 1 else '/root/.tmp/compl'
# compl writes the container and pbc, which stands beside it, makes the program: compile_native.sh does both
NATIVE = ['sh', os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', '..', 'vetra', 'vdk', 'tools', 'vetrac', 'compile_native.sh')]
os.environ['COMPL'] = os.path.abspath(compl)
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
def sleb(b, p):
    v = s = 0
    while True:
        x = b[p]; p += 1; v |= (x & 127) << s; s += 7
        if x < 128:
            if x & 64: v -= 1 << s
            return v, p
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import v2view
def sections(d): return v2view.sections_of(d)
# templates (6-operation-set.md Section 2)
T = {0x00: 'v', 0x0B: '', 0x04: '', 0x09: 'b', 0x10: 'ts', 0x12: 'F', 0x13: 't', 0x14: 'C', 0x16: 'X', 0x18: 's', 0x19: 's', 0x1A: 's', 0x1B: 's', 0x1C: 's',
     0x2F: 'v', 0x43: 'v', 0x6E: 'v', 0x6F: 'v', 0x82: 'v', 0x62: 'bvv', 0x70: 'fv', 0x71: 'tv', 0x83: 'tv', 0xBF: 'tv', 0x88: 'tvm', 0x89: 'vvm', 0x8C: 'vv',
     0x8D: 'vvvm', 0x8F: 'vvvm', 0x90: 'tb', 0x98: 'tvo', 0x99: 'vvo', 0x9A: 'vvo', 0x9B: 'vvvoo', 0x9C: 'vvo', 0xA6: 'o', 0xC0: 'XL', 0xC1: 'vtL',
     0x01: 'E', 0x02: 'vEE', 0x0C: 's', 0xAA: 'v', 0xAB: 'vv', 0xAC: 'vs'}
for o in range(0xC3, 0xD0): T[o] = 'vs'
for o in range(0xE8, 0xF2): T[o] = 'vvEE'
for o in range(0xF2, 0xFC): T[o] = 'vsEE'
for o in list(range(0x20, 0x2F)) + [0x30, 0x31, 0x32, 0x33, 0x3C, 0x3D] + [0x40, 0x41, 0x42] + list(range(0x44, 0x4C)) + list(range(0x58, 0x62)): T[o] = 'vv'
for o in range(0x68, 0x6D): T[o] = 'fvv'
for o in range(0x78, 0x82): T[o] = 'tv'
TERM = {0x00, 0x0B, 0x0C, 0x01, 0x02, 0x04, 0x09} | set(range(0xE8, 0xFC))
def parse_types(t):
    p = 0; n, p = uleb(t, p); out = []
    for _ in range(n):
        tag = t[p]; p += 1
        if tag == 1: w, p = uleb(t, p); out.append(('i', w))
        elif tag == 2: out.append(('f', [16, 16, 32, 64][t[p]])); p += 1
        elif tag == 3: pe, p = uleb(t, p); p += 1; out.append(('p', pe))
        elif tag == 6: e, p = uleb(t, p); c, p = uleb(t, p); out.append(('a', e, c))
        elif tag in (9, 10): out.append(('v',))
        elif tag == 11:
            np_, p = uleb(t, p); ps = []
            for _ in range(np_): x, p = uleb(t, p); ps.append(x)
            r, p = uleb(t, p); out.append(('fn', ps, r))
        else: raise Exception('tag %d' % tag)
    return out
def decode_body(b, nparams, types):
    """returns blocks: list of lists of (op, fields) with layout order; verifies the grammar"""
    p = 0; blocks = [[]]; cur = nparams; nvals = nparams; insts = []
    while p < len(b):
        op = b[p]; p += 1
        if op not in T: raise Exception('opcode %02x' % op)
        f = {}; ops = []
        for ch in T[op]:
            if ch == 'v': d, p = uleb(b, p); ops.append(d)
            elif ch == 't': f['t'], p = uleb(b, p)
            elif ch == 's': f['s'], p = sleb(b, p)
            elif ch in 'ubfmo': 
                x = b[p]; p += 1; f.setdefault('b', []).append(x)
            elif ch == 'C': f['c'], p = uleb(b, p)
            elif ch == 'X': f['x'], p = uleb(b, p)
            elif ch == 'L':
                n, p = uleb(b, p); l = []
                for _ in range(n): d, p = uleb(b, p); l.append(d)
                f['l'] = l
            elif ch == 'F':
                f['t'], p = uleb(b, p); p += {16: 2, 32: 4, 64: 8}[types[f['t']][1]]
            elif ch == 'E':
                e, p = uleb(b, p); assert e & 1 == 0; z = e >> 1; d = (z >> 1) if z % 2 == 0 else -((z + 1) >> 1)
                f.setdefault('e', []).append(d)
        if op == 0x12:
            f['fb'] = None
        blocks[-1].append((op, ops, f))
        if op in TERM: blocks.append([])
    return blocks
class Fail(Exception): pass
W = tempfile.mkdtemp(prefix='flow_check_', dir='/root/.tmp')
try:
    progs = {
     'const': ('$fn: main(int64 argc, ptr argv) -> int64 { $ret 3; }\n', 3),
     'loop': ('$fn: add(int64 a, int64 b) -> int64 { $ret a + b; }\n$fn: main(int64 argc, ptr argv) -> int64 { $var: int64 s <- 0; $var: int64 i <- 0; $while (i < 10) { s <- add(s, i); i <- i + 1; } $ret s; }\n', 45),
     'mix': ('$fn: f(uint8 c, int32 x) -> int64 { $var: int64 r <- c as int64; $if (x < 0) { r <- r + (0 - x) as int64; } $else { r <- r * 3; } $ret r; }\n$fn: main(int64 argc, ptr argv) -> int64 { $ret f(7, 0 - 5) + f(2, 4); }\n', 12 + 6 + 0),
     'bits': ('$fn: main(int64 argc, ptr argv) -> int64 { $var: uint64 a <- 0xF0; $var: uint64 b <- 3; $ret ((a >> 4) ^ (b << 2)) as int64; }\n', 15 ^ 12),
    }
    if os.environ.get('FLOW_VBF'): progs = {'module': (None, None)}
    for name, (src, want) in progs.items():
        if src is None:
            d = open(os.environ['FLOW_VBF'], 'rb').read(); nat = want = 0
        else:
            open(W + '/a.vtra', 'w').write(src)
            r = subprocess.run([*NATIVE, W + '/a.vtra', '--legacy-shift', '--emit-vbf', W + '/a.vbf', '-o', W + '/a.x'], capture_output=True, text=True)
            chk(name + ' compiles', r.returncode == 0, r.stderr[:300])
            nat = subprocess.run([W + '/a.x']).returncode
            d = open(W + '/a.vbf', 'rb').read()
        sec = sections(d)
        chk(name + ' has FLOW', 10 in sec)
        types = parse_types(sec[3]); e_ = sec[6]; n, p = uleb(e_, 0); rows = []
        for _ in range(n):
            b0 = e_[p]; p += 1; ty, p = uleb(e_, p)
            cap = None
            if b0 & 15 == 10: cap = e_[p]; p += 1
            rows.append((b0 & 15, ty, cap))
        nimp = sum(1 for k, _, _ in rows if k >= 8)
        locals_ = [r for r in rows if r[0] < 8]
        fl = sec[10]; p = 0; bodies = []
        for fr in locals_:
            sz, p = uleb(fl, p); bodies.append(fl[p:p + sz]); p += sz
        chk(name + ' bodies consume FLOW', p == len(fl))
        chk(name + ' native rows come first', all(r[0] >= 8 for r in rows[:nimp]) and all(r[0] < 8 for r in rows[nimp:]))
        ok_struct = True; why = []
        decoded = []
        for fi, (fr, body) in enumerate(zip(locals_, bodies)):
            ft = types[fr[1]]; np_ = len(ft[1])
            try: blocks = decode_body(body, np_, types)
            except Exception as ex: chk(name + ' decode %d' % fi, False, str(ex)); ok_struct = False; why.append(sys._getframe().f_lineno); continue
            if blocks[-1] == []: blocks.pop()
            decoded.append((np_, blocks))
            # terminators only at ends
            for bi, bl in enumerate(blocks):
                if not bl or bl[-1][0] not in TERM or any(o in TERM for o, _, _ in bl[:-1]): ok_struct = False; why.append(sys._getframe().f_lineno)
            # edges in range
            nb = len(blocks)
            succ = []
            for bi, bl in enumerate(blocks):
                op, ops, f = bl[-1]
                if op == 0x01: succ.append([bi + 1 + f['e'][0]])
                elif op == 0x02 or 0xE8 <= op <= 0xFB: succ.append([bi + 1 + f['e'][0], bi + 1 + f['e'][1]])
                else: succ.append([])
            if any(not (0 <= t < nb) for s in succ for t in s): ok_struct = False; why.append(sys._getframe().f_lineno); continue
            if any(t == 0 for s in succ for t in s): ok_struct = False; why.append(sys._getframe().f_lineno)
            # reachability and earlier first edge
            seen = {0}
            for bi in range(nb):
                for t in succ[bi]:
                    if t <= bi and t not in seen: pass
            first = {}
            for bi in range(nb):
                for t in succ[bi]: first.setdefault(t, bi)
            if any(first.get(b, nb) >= b for b in range(1, nb)): ok_struct = False; why.append(sys._getframe().f_lineno)
            # canonical order: RPO with successors visited in reverse operand order
            order = []; vis = set()
            def dfs(b):
                vis.add(b)
                for t in reversed(succ[b]):
                    if t not in vis: dfs(t)
                order.append(b)
            sys.setrecursionlimit(10000); dfs(0)
            if list(reversed(order)) != list(range(nb)): ok_struct = False; why.append(sys._getframe().f_lineno)
            # dominance of operand definitions
            idom = {0: 0}
            preds = {b: [] for b in range(nb)}
            for bi in range(nb):
                for t in succ[bi]: preds[t].append(bi)
            changed = True
            while changed:
                changed = False
                for b in range(1, nb):
                    ps = [x for x in preds[b] if x in idom]
                    if not ps: continue
                    nw = ps[0]
                    for x in ps[1:]:
                        a, c = nw, x
                        while a != c:
                            while a > c: a = idom[a]
                            while c > a: c = idom[c]
                        nw = a
                    if idom.get(b) != nw: idom[b] = nw; changed = True
            defblk = {i: 0 for i in range(np_)}; cur = np_
            for bi, bl in enumerate(blocks):
                for op, ops, f in bl:
                    for d in ops:
                        if not (1 <= d <= cur): ok_struct = False; why.append(sys._getframe().f_lineno); continue
                        db = defblk[cur - d]; x = bi
                        while x != db and x != 0: x = idom[x]
                        if x != db: ok_struct = False; why.append(sys._getframe().f_lineno)
                    if op in (0xC0, 0xC1):
                        for d in f['l']:
                            if not (1 <= d <= cur): ok_struct = False; why.append(sys._getframe().f_lineno)
                    if op in (0xC0,):
                        x = f['x']
                        if x >= len(rows): ok_struct = False; why.append(sys._getframe().f_lineno)
                        else:
                            callee = types[rows[x][1]]
                            if len(callee[1]) != len(f['l']): ok_struct = False; why.append(sys._getframe().f_lineno)
                            if callee[2] is not None and types[callee[2]] != ('v',):
                                pass
                    res = op not in (0x89, 0x8D, 0x8F, 0x99, 0xA6, 0x00, 0x0B, 0x0C, 0x01, 0x02, 0x04, 0x09, 0xAB, 0xAC) and not 0xE8 <= op <= 0xFB
                    if op == 0xC0:
                        callee = types[rows[f['x']][1]]
                        res = types[callee[2]] != ('v',)
                    if op == 0xC1: res = types[types[f['t']][2]] != ('v',)
                    if res: defblk[cur] = bi; cur += 1
        chk(name + ' structure, order, dominance', ok_struct, str(why))
        # behaviour is validated when the back end compiles from these sections (the test suites run on that path)
        chk(name + ' native result', nat == want, '%d vs %d' % (nat, want))
finally:
    shutil.rmtree(W, ignore_errors=True)
print('flow: %d checks, %d failures' % (checks, fails)); sys.exit(1 if fails else 0)
