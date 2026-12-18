#!/usr/bin/env python3
# Assembles routines.s and writes the Vetra source that emits the bytes: windows_runtime.vtra.
# usage: gen.py <routines.s> <out.vtra> <first routine number>
# Markers in the text the emitter reads: "!x" a call through the import with index letter x; "#hhhh" the writable state at that offset (4 hex digits);
# "$hh" the routine with that number (2 hex digits).
import subprocess, sys, re, os, tempfile
src, out, first = sys.argv[1], sys.argv[2], int(sys.argv[3])
tmp = tempfile.mkdtemp(dir='/root/.tmp')
obj = os.path.join(tmp, 'r.o'); raw = os.path.join(tmp, 'r.bin')
subprocess.check_call(['as', '--64', '-o', obj, src])
subprocess.check_call(['objcopy', '-O', 'binary', '-j', '.text', obj, raw])
code = open(raw, 'rb').read()
syms = {}
for line in subprocess.check_output(['nm', obj]).decode().split('\n'):
    p = line.split()
    if len(p) == 3 and p[1] in 'tT': syms[p[2]] = int(p[0], 16)
rel = {}
for line in subprocess.check_output(['readelf', '-rW', obj]).decode().split('\n'):
    m = re.match(r'\s*([0-9a-f]+)\s+[0-9a-f]+\s+(R_X86_64_\w+)\s+[0-9a-f]+\s+(\S+)\s*([+-])\s*([0-9a-f]+)', line)
    if m:
        off = int(m.group(1), 16); typ = m.group(2); name = m.group(3); add = int(m.group(5), 16) * (1 if m.group(4) == '+' else -1)
        rel[off] = (typ, name, add)
# the routines in the order of their entry symbols
entries = [n for n in ('read_pipe', 'write_pipe', 'close_pipe', 'pipe_make', 'poll_all', 'sig_ctrl', 'sig_filter', 'signal_set', 'signal_get', 'signal_kill') if n in syms]
entries += [n for n in syms if n not in entries and not n.startswith('.L') and n.startswith('rt_')]
order = sorted(entries, key=lambda n: syms[n])
number = {n: first + i for i, n in enumerate(order)}
def letter(idx): return chr(97 + idx) if idx < 26 else chr(65 + idx - 26)
imp = {'a': 0, 'c': 2, 'd': 3, 'e': 4, 'f': 5, 'k': 10, 'm': 12, 'p': 15, 's': 18, 'J': 35, 'M': 38, 'N': 39, 'O': 40, 'P': 41, 'Q': 42, 'R': 43}
def text(lo, hi):
    s = []; i = lo
    while i < hi:
        # a relocation covers the four bytes at i
        if i in rel:
            typ, name, add = rel[i]
            if name == 'state': s.append('#%04x' % (add + 4))
            elif name.startswith('imp_'): s.append('!' + name[4:])
            elif name.startswith('routine_'): s.append('$%02x' % int(name[8:]))
            else: raise SystemExit('unknown symbol ' + name)
            i += 4; continue
        s.append('%02x' % code[i]); i += 1
    return s
lines = []
for k, n in enumerate(order):
    lo = syms[n]; hi = syms[order[k + 1]] if k + 1 < len(order) else len(code)
    t = text(lo, hi)
    chunks = []; cur = ''
    for tok in t:
        if len(cur) + len(tok) > 100: chunks.append(cur); cur = ''
        cur += tok
    if cur: chunks.append(cur)
    lines.append('    # %d: %s' % (first + k, n))
    lines.append('    win_mark(cx, %d);' % (first + k))
    for c in chunks: lines.append('    win_hex2(cx, "%s");' % c)
with open(out, 'w') as f:
    f.write('# The runtime routines of the x86-64 Windows image for the descriptors of its own (the ends of a pipe) and for poll; the bytes come from\n')
    f.write('# .dmp/.scripts/vdk/tools/pbc/windows_runtime (routines.s, gen.py), which is the place to change them.\n')
    f.write('# Routine numbers: ' + ', '.join('%s %d' % (n, number[n]) for n in order) + '\n')
    f.write('$fn: win_runtime_routines(ptr cx) -> void {\n')
    f.write('\n'.join(lines) + '\n}\n')
print(number)
