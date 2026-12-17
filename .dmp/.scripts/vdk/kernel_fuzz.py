#!/usr/bin/env python3
# Argument fuzzer of the public kernel entry points. For each layer it writes one Vetra program that boots the kernel, holds one live object and calls
# the function named by argv[1] many times with hostile and valid arguments mixed. A trap, a fault or a hang is a finding.
#   kernel_fuzz.py <compl> <pbc> [layer ...]      (run from the root of the repository)
import os, re, resource, subprocess, sys, shutil, time

ROOT = os.getcwd()
K = 'vetra/vdk/tools/vetrac/kernels'
GEN = 'tests/vdk/kernels/fuzz_gen'
WORK = os.environ.get('TMPDIR', '/root/.tmp') + '/kernel_fuzz'
ROUNDS = int(os.environ.get('FUZZ_ROUNDS', '3000'))
INTS = ('int64', 'uint64', 'int32', 'uint32', 'uint8', 'uint16', 'int16', 'int8', 'bool', 'ptr')

UP = '../../../../' + K
LAYERS = {
    'pipeline': dict(files=['priority/__pipeline__/kernel.vtra'], prefix=r'(pipe_|task_)', ring0=True, ctx=None,
        imports=[UP + '/priority/__pipeline__/kernel'],
        setup=['$if (kernel_boot_storage() != R_OK) { $ret 90; }', '$var: uint64 live <- task_new(2, 1, 0, 0);'],
        names={r'instr|pred|succ|task': 'live', r'lane': '2', r'^w$': '1'}),
    'vmem': dict(files=['vmem/core.vtra', 'vmem/engine.vtra'], prefix=r'(vm_alloc|vm_free|vm_resolve|vmem_)', ctx=None,
        imports=[UP + '/vmem/core', UP + '/vmem/engine'],
        setup=['$var: int64 booted <- vm_boot(0, 0, 64, 0 as ptr);', '$if (booted < 0) { $sys_write(2, "boot ", 5); $sys_write(2, (&booted) as ptr, 8); $ret 90; }', '$var: int64 t <- vm_attach_tenant(77);', '$var: int64 live <- vm_alloc(t, 4096, 2, 8);', '$var: int64 lp <- vm_ptr_of(live);'],
        names={r'tenant': 't', r'^(id|hid|handle|h)$': 'live', r'ptr|^p$': 'lp', r'tier|pref': '2', r'align': '8'}),
    'vmmu': dict(files=['priority/__vmmu__/mmu.vtra'], prefix=r'vmmu_', ctx='m',
        imports=['../vmmu/common', UP + '/priority/__vmmu__/mmu'],
        setup=['$var: ptr m <- mk_unit(ARCH_X86_4, 2, 4096);', '$if (m as int64 == 0) { $ret 90; }', '$var: int64 live <- vmmu_map_new(m, g_tok, 1, TIER_DRAM, 16384, 4096, PERM_R | PERM_W, 0);', '$var: int64 lp <- vmmu_handle_ptr(m, live);'],
        names={r'^tok|token': 'g_tok', r'tenant': '1', r'handle': 'live', r'^p$|^ptrval$': 'lp', r'tier': 'TIER_DRAM', r'align': '4096'}),
    'vetragot': dict(files=['priority/__vetragot__/got.vtra'], prefix=r'got_', ctx='g',
        imports=['../vetragot/h', UP + '/priority/__vetragot__/core', UP + '/priority/__vetragot__/got'],
        setup=['$var: ptr g <- $sys_mmap(268435456) as ptr;', '$if (vg_setup(g, 8192, 20) != E_NONE) { $ret 90; }', '$var: ptr berr <- $sys_mmap(65536) as ptr;', '$var: uint64 live <- got_bind(g, 0, 0, TIER_DRAM, 0, 8192, 0, berr);', '$var: uint64 sess <- vg_session(g);'],
        names={r'session': 'sess', r'tenant': '0', r'handle|^h$': 'live', r'tier': 'TIER_DRAM', r'node': '0'}),
}

SIG = re.compile(r'^(?:\$unsafe )?\$fn:\s*([a-z][a-z0-9_]*)\(([^)]*)\)\s*->\s*([A-Za-z0-9_]+)\s*\{', re.M)

def params(text):
    out = []
    for p in filter(None, (x.strip() for x in text.split(','))):
        if ':' in p:
            name, typ = (x.strip() for x in p.split(':', 1))
        else:
            bits = p.split()
            if len(bits) != 2:
                return None
            typ, name = bits
        if typ not in INTS:
            return None
        out.append((typ, name))
    return out

def functions(layer):
    L = LAYERS[layer]
    seen, out = set(), []
    for f in L['files']:
        for name, ptext, ret in SIG.findall(open(os.path.join(ROOT, K, f)).read()):
            if name in seen or not re.match(L['prefix'], name) or re.search(r'boot|shutdown|halt|panic|_test|wait|sleep|park|spin|run_loop|serve', name):
                continue
            ps = params(ptext)
            if L.get('ring0') and ps and any(t == 'ptr' for t, _ in ps):
                continue
            if ps is None or not ps or ret not in INTS + ('void',):
                continue
            if L['ctx'] and (ps[0] != ('ptr', L['ctx'])):
                continue
            seen.add(name)
            out.append((name, ps, ret))
    return out

def argument(layer, typ, name, first):
    L = LAYERS[layer]
    if first and L['ctx']:
        return L['ctx']
    if typ == 'ptr':
        return 'scratch'
    for pattern, value in L['names'].items():
        if re.search(pattern, name):
            return 'mix_%s(%s as %s)' % ('u' if typ != 'int64' else 'i', value, 'uint64' if typ != 'int64' else 'int64')
    if typ == 'bool':
        return '(rnd() & 1) == 1'
    if typ == 'int64':
        return 'hostile_i()'
    if typ == 'uint64':
        return 'hostile_u()'
    return '(hostile_u() & %s) as %s' % ({'uint32': '0xFFFFFFFF', 'int32': '0x7FFFFFFF', 'uint16': '0xFFFF', 'int16': '0x7FFF', 'uint8': '0xFF', 'int8': '0x7F'}[typ], typ)

PRELUDE = '''$var: uint64 rs;
$unsafe $fn: rnd() -> uint64 {
    $var: uint64 x <- rs;
    x <- x ^ ((x <&s 13) & 0xFFFFFFFFFFFFFFFF);
    x <- x ^ (x >&s 7);
    x <- x ^ ((x <&s 17) & 0xFFFFFFFFFFFFFFFF);
    rs <- x;
    $ret x;
}
$unsafe $fn: hostile_u() -> uint64 {
    $var: uint64 m <- rnd() % 16;
    $if (m == 0) { $ret 0; }
    $if (m == 1) { $ret 1; }
    $if (m == 2) { $ret rnd() % 8; }
    $if (m == 3) { $ret 4095; }
    $if (m == 4) { $ret 4096; }
    $if (m == 5) { $ret 0xFFFFFFFF; }
    $if (m == 6) { $ret 0x100000000; }
    $if (m == 7) { $ret 0x0000FFFFFFFFFFFF; }
    $if (m == 8) { $ret 0x7FFFFFFFFFFFFFFF; }
    $if (m == 9) { $ret 0x8000000000000000; }
    $if (m == 10) { $ret 0xFFFFFFFFFFFFFFFF; }
    $if (m == 11) { $ret 0xFFFFFFFFFFFFF000; }
    $if (m == 12) { $ret 1 <&s (rnd() % 64); }
    $if (m == 13) { $ret rnd() % 100000; }
    $if (m == 14) { $ret 0x7FFFFFFFFFFFF000; }
    $ret rnd();
}
$unsafe $fn: hostile_i() -> int64 {
    $var: uint64 x <- hostile_u();
    $ret x as int64;
}
$unsafe $fn: mix_u(uint64 good) -> uint64 {
    $var: uint64 m <- rnd() % 4;
    $if (m == 0) { $ret hostile_u(); }
    $if (m == 1) { $ret (good ^ (1 <&s (rnd() % 64))); }
    $ret good;
}
$unsafe $fn: mix_i(int64 good) -> int64 {
    $var: uint64 m <- rnd() % 4;
    $if (m == 0) { $ret hostile_i(); }
    $var: uint64 bit <- 1 <&s (rnd() % 62);
    $if (m == 1) { $ret good ^ (bit as int64); }
    $ret good;
}
'''

def program(layer, fns):
    L = LAYERS[layer]
    s = ['$privilege: ring0;'] if L.get('ring0') else []
    s += ['$import: %s;' % i for i in L['imports']]
    s.append(PRELUDE)
    for name, ps, ret in fns:
        args = ', '.join(argument(layer, t, n, i == 0) for i, (t, n) in enumerate(ps))
        call = '%s(%s)' % (name, args)
        s.append('$unsafe $fn: fz_%s(%s) -> void {' % (name, ', '.join(dict.fromkeys(context(layer)))))
        s.append('    $var: uint64 round <- 0;')
        # compaction walks whole tables in every call: fewer rounds, or the run is taken for a hang
        s.append('    $while (round < %d) {' % (min(ROUNDS, 200) if ('compact' in name or 'infallible' in name) else ROUNDS))
        if not L.get('ring0'):
            s.append('        g_clear(scratch);')
        s.append('        %s;' % call if ret == 'void' else '        $var: %s got <- %s;' % (ret, call))
        s.append('        round <- round + 1;')
        s.append('    }')
        s.append('}')
    if not L.get('ring0'):
        s.append('$unsafe $fn: g_clear(ptr p) -> void { $var: int64 i <- 0; $while (i < 512) { store_i64(p + i * 8, 0); i <- i + 1; } }')
    s.append('$unsafe $fn: main(int64 argc, ptr argv) -> int64 {')
    s += ['    ' + x for x in L['setup']]
    if not L.get('ring0'):
        s.append('    $var: ptr scratch <- $sys_mmap(16777216) as ptr;')
    s.append('    $var: int64 k <- argc - 1;')
    s.append('    rs <- %d;' % int(os.environ.get('FUZZ_SEED', '88172645463325252')))
    for n, (name, ps, ret) in enumerate(fns):
        s.append('    $if (k == %d) { fz_%s(%s); $ret 0; }' % (n, name, ', '.join(v for v in values(layer))))
    s.append('    $ret 91;')
    s.append('}')
    return '\n'.join(s) + '\n'

# the objects of the set up are handed to every fuzz function
def pairs(layer):
    out = []
    for line in LAYERS[layer]['setup'] + ([] if LAYERS[layer].get('ring0') else ['$var: ptr scratch <- 0;']):
        m = re.match(r'\$var: (\w+) (\w+) <-', line)
        if m:
            out.append((m.group(1), m.group(2)))
    return out

def context(layer):
    return ['%s %s' % p for p in pairs(layer)]

def values(layer):
    return [n for _, n in pairs(layer)]

def progress(label, done, total, what, began):
    fill = done * 40 // max(total, 1)
    line = '%s [%s%s] %3d%% %d/%d  %ds  %s\n' % (label, '#' * fill, '.' * (40 - fill), done * 100 // max(total, 1), done, total, time.time() - began, what)
    open(os.environ.get('PROGRESS_FILE', '/root/.tmp/test_progress'), 'w').write(line)

def main():
    compl, pbc = sys.argv[1], sys.argv[2]
    layers = sys.argv[3:] or list(LAYERS)
    os.makedirs(WORK, exist_ok=True)
    os.makedirs(GEN, exist_ok=True)
    findings = 0
    try:
        for layer in layers:
            fns = functions(layer)
            src = '%s/%s_fuzz.vtra' % (GEN, layer)
            exe = '%s/%s.bin' % (WORK, layer)
            while True:
                open(src, 'w').write(program(layer, fns))
                r = subprocess.run(['sh', 'vetra/vdk/tools/vetrac/compile_native.sh', src, '-o', exe], env=dict(os.environ, COMPL=compl, PBC=pbc), capture_output=True, text=True)
                if r.returncode == 0:
                    break
                # a function that the harness cannot call (a name clash, a type) is left out, and reported
                err = r.stdout + r.stderr
                m = re.search(r'_fuzz\.vtra:(\d+):\d+: error', err)
                lines = open(src).read().split('\n')
                bad = None
                if m:
                    for j in range(int(m.group(1)) - 1, -1, -1):
                        g = re.match(r'\$unsafe \$fn: fz_(\w+)\(', lines[j])
                        if g:
                            bad = g.group(1)
                            break
                if bad is None:
                    print('BUILD FAILED', layer, err.strip()[:600])
                    return 1
                print('left out', layer, bad, re.search(r'error\[.*', err).group(0)[:120])
                fns = [f for f in fns if f[0] != bad]
            began = time.time()
            for n, (name, ps, ret) in enumerate(fns):
                for seed in ('-',):
                    try:
                        r = subprocess.run([exe] + ['x'] * n, capture_output=True, timeout=30, cwd=WORK, preexec_fn=lambda: resource.setrlimit(resource.RLIMIT_AS, (32 << 30, 32 << 30)))
                        code, err = r.returncode, r.stderr.decode('latin1')
                        if err.startswith('boot '):
                            err = 'boot error %d' % -int.from_bytes(r.stderr[5:13], 'little', signed=True)
                    except subprocess.TimeoutExpired:
                        code, err = 'hang', ''
                    if code != 0:
                        findings += 1
                        print('FINDING %s %s seed=%s status=%s %s' % (layer, name, seed, code, err.strip().split('\n')[0][:100]), flush=True)
                        break
                progress('fuzz ' + layer, n + 1, len(fns), name, began)
            print('%s: %d entry points fuzzed' % (layer, len(fns)), flush=True)
    finally:
        shutil.rmtree(GEN, ignore_errors=True)
    print('findings: %d' % findings)
    return 1 if findings else 0

sys.exit(main())
