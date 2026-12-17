"""Random programs made of small functions: the compiler under test and a reference compiler must agree. Usage: inline_fuzz.py new ref first count"""
import random, subprocess, sys, os
new, ref, first, count = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
W = '/root/.tmp/inline_fuzz'
os.makedirs(W, exist_ok=True)


def program(seed):
    r = random.Random(seed)
    funcs = []  # (name, arity)

    def atom(v):
        return r.choice(v) if r.random() < 0.7 else str(r.choice([0, 1, 2, 3, 7, 100, 1000003]))

    def expr(v, depth=0):
        if funcs and depth < 2 and r.random() < 0.25:
            name, n = r.choice(funcs)
            return '%s(%s)' % (name, ', '.join(expr(v, depth + 1) for _ in range(n)))
        if depth > 2 or r.random() < 0.4:
            return atom(v)
        return '(%s %s %s)' % (expr(v, depth + 1), r.choice(['+%', '-%', '*%', '^', '&', '|']), expr(v, depth + 1))

    def cond(v):
        return '%s %s %s' % (atom(v), r.choice(['<', '<=', '>', '>=', '==', '!=']), atom(v))

    out = ['$fn: poke(&mut uint64 p, uint64 v) -> void { *p <- *p +% v; }', '$var: uint64 g <- 5;', '$fn: bump(uint64 v) -> void { g <- g *% 31 +% v; }']
    for i in range(r.randint(2, 7)):
        n = r.randint(0, 4)
        params = ['p%d' % k for k in range(n)]
        v = params + ['x']
        kind = r.randrange(6)
        body = ['    $var: uint64 x <- %s;' % (expr(params) if params else '9')]
        for _ in range(r.randint(0, 3)):
            k = r.random()
            if k < 0.3:
                body.append('    $if (%s) { $ret %s; }' % (cond(v), expr(v)))
            elif k < 0.45:
                body.append('    $if (%s) { x <- %s; }' % (cond(v), expr(v)))
            elif k < 0.6:
                body.append('    x <- x +%% %s;' % expr(v))
            elif k < 0.7:
                body.append('    bump(%s);' % expr(v))
            elif k < 0.78:
                body.append('    poke(&mut x, %s);' % expr(v))
            elif k < 0.9 and n:
                body.append('    %s <- %s +%% 1;' % (params[0], params[0]))
            else:
                # a variable of an inner block, set on one path only
                body.append('    $if (%s) { $var: uint64 y <- %s; x <- x ^ y; }' % (cond(v), expr(v)))
        if kind == 0:
            body.append('    $var: uint64 j <- 0;\n    $while (j < 5) { x <- x *%% 3 +%% %s; j <- j + 1; }' % atom(v))
        body.append('    $ret x +%% %s;' % atom(v))
        name = 'f%d' % i
        out.append('$fn: %s(%s) -> uint64 {\n%s\n}' % (name, ', '.join('uint64 ' + p for p in params), '\n'.join(body)))
        funcs.append((name, n))
    out.append('$fn: rec(uint64 n, uint64 a) -> uint64 {\n    $if (n == 0) { $ret a; }\n    $if ((a & 1) == 0) { $ret rec(n - 1, a // 2 +%% %s); }\n    $ret rec(n - 1, a *%% 3 +%% 1) +%% %s;\n}'
               % (expr(['n', 'a']), expr(['n', 'a'])))
    funcs.append(('rec', 2))
    main = ['$fn: main(int64 argc, ptr argv) -> int64 {', '    $var: uint64 s <- argc as uint64;', '    $var: uint64 i <- 0;', '    $while (i < 6) {']
    for name, n in funcs:
        args = ', '.join(expr(['s', 'i']) for k in range(n)) if name != 'rec' else 'i, s'
        main.append('        s <- s *%% 131 +%% %s(%s);' % (name, args))
    main += ['        i <- i + 1;', '    }', '    s <- s +% g;', '    $var: int64 k <- 0;', '    $var: uint64 m <- 0;', '    $while (k < 8) {',
             '        m <- m *% 131 +% (s & 255);', '        s <- s // 256;', '        k <- k + 1;', '    }', '    $var: uint64 q <- m % 251;', '    $ret q as int64;', '}']
    return '$lang: 6;\n' + '\n'.join(out + main) + '\n'


def build(d, src, out):
    env = dict(os.environ, COMPL=d + '/compl', PBC=d + '/pbc', TMPDIR='/root/.tmp')
    return subprocess.run(['sh', 'vetra/vdk/tools/vetrac/compile_native.sh', '--profile=release', src, '-o', out], env=env, capture_output=True, text=True, timeout=120)


bad = built = 0
shown = 0
for seed in range(first, first + count):
    src = W + '/p%d.vtra' % seed
    open(src, 'w').write(program(seed))
    a, b = build(ref, src, W + '/ref'), build(new, src, W + '/new')
    if a.returncode != 0:
        if shown < 3:
            print(seed, 'reference did not compile:', a.stderr[-200:]); shown += 1
        continue
    built += 1
    if b.returncode != 0:
        print('FAIL', seed, 'did not compile', b.stderr[-200:]); bad += 1; continue
    try:
        x = subprocess.run([W + '/ref'], timeout=10).returncode
    except subprocess.TimeoutExpired:
        built -= 1; continue
    try:
        y = subprocess.run([W + '/new'], timeout=10).returncode
    except subprocess.TimeoutExpired:
        y = 'timeout'
    if x != y:
        print('FAIL', seed, x, y); bad += 1
    else:
        os.remove(src)
print('compared', built, 'differ', bad)
