"""Random loop programs: the compiler under test and a reference compiler must agree on the exit code. Usage: loop_fuzz.py new_dir ref_dir first count"""
import random, subprocess, sys, os
new, ref, first, count = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
W = '/root/.tmp/loop_fuzz'
os.makedirs(W, exist_ok=True)


class Gen:
    def __init__(self, seed):
        self.r = random.Random(seed)
        self.n = 0

    def atom(self, vars_):
        r = self.r
        if r.random() < 0.7:
            return r.choice(vars_)
        return str(r.choice([0, 1, 2, 3, 5, 7, 8, 16, 100, 1000003]))

    def expr(self, vars_, depth=0):
        r = self.r
        if depth > 2 or r.random() < 0.35:
            return self.atom(vars_)
        op = r.choice(['+%', '-%', '*%', '*%', '+%', '^', '&', '|'])
        return '(%s %s %s)' % (self.expr(vars_, depth + 1), op, self.expr(vars_, depth + 1))

    def loop(self, outer, depth, ind):
        r = self.r
        i = 'i%d' % self.n
        self.n += 1
        step = r.choice([1, 1, 1, 2, 3, -1, -2])
        turns = r.choice([0, 1, 2, 5, 9])
        start = r.choice([0, 1, 3, 10]) if step > 0 else turns * -step + r.choice([0, 2])
        end = start + turns * step
        out = [ind + '$var: int64 %s <- %d;' % (i, start)]
        out.append(ind + '$while (%s %s %d) {' % (i, '<' if step > 0 else '>', end))
        inner = ind + '    '
        vars_ = outer + [i]
        move = inner + '%s <- %s +%% %d;' % (i, i, step) if step > 0 else inner + '%s <- %s -%% %d;' % (i, i, -step)
        body = []
        for _ in range(r.randint(2, 6)):
            k = r.random()
            x = r.choice(['a', 'b', 'c', 'd'])
            if k < 0.35:
                body.append(inner + '%s <- %s +%% %s;' % (x, x, self.expr(vars_)))
            elif k < 0.5:
                body.append(inner + 'h <- h *%% 31 +%% (%s *%% %s +%% %s);' % (i, self.atom(outer), self.atom(outer)))
            elif k < 0.6:
                body.append(inner + 'h <- h *%% 31 +%% t[((%s *%% %s +%% %s) & 63) as int64];' % (i, self.atom(outer), self.atom(vars_)))
            elif k < 0.68:
                body.append(inner + 't[((%s *%% %s) & 63) as int64] <- %s;' % (i, self.atom(vars_), self.expr(vars_)))
            elif k < 0.76:
                body.append(inner + '$if ((%s & 1) == 0) { %s <- %s; }' % (self.atom(vars_), x, self.expr(vars_)))
            elif k < 0.8:
                body.append(inner + 'poke(&mut d, %s);' % self.expr(vars_))
            elif depth < 2:
                body.append('\n'.join(self.loop(vars_, depth + 1, inner)))
        body.append(inner + 'h <- h *%% 31 +%% (%s *%% %s);' % (i, self.atom(outer)))
        # the step comes last most of the time, else anywhere, or twice, or under a condition
        k = r.random()
        if k < 0.7:
            body.append(move)
        elif k < 0.85:
            body.insert(r.randrange(len(body) + 1), move)
            # a use of the variable after its own step
        else:
            body.insert(r.randrange(len(body) + 1), inner + '$if ((h & 1) == 0) { h <- h +% 1; }')
            body.append(move)
        out += body
        out.append(ind + '}')
        return out

    def program(self):
        out = ['$fn: poke(&mut uint64 p, uint64 v) -> void { *p <- *p +% v; }',
               '$fn: run(uint64 a0, uint64 b0) -> uint64 {', '    $var: Arr[uint64:64] t;', '    $var: int64 z <- 0;',
               '    $while (z < 64) { t[z] <- (z as uint64) *% 2654435761; z <- z + 1; }',
               '    $var: uint64 a <- a0;', '    $var: uint64 b <- b0;', '    $var: uint64 c <- 7;', '    $var: uint64 d <- 11;', '    $var: uint64 h <- 0;']
        for _ in range(self.r.randint(1, 3)):
            out += self.loop(['a', 'b', 'c', 'd'], 0, '    ')
        out += ['    $ret h +% a *% 3 +% b *% 5 +% c *% 7 +% d *% 11 +% t[5];', '}']
        return out


def build(d, src, out):
    env = dict(os.environ, COMPL=d + '/compl', PBC=d + '/pbc', TMPDIR='/root/.tmp')
    return subprocess.run(['sh', 'vetra/vdk/tools/vetrac/compile_native.sh', '--profile=release', src, '-o', out], env=env, capture_output=True, text=True, timeout=120)


bad = built = 0
for seed in range(first, first + count):
    g = Gen(seed)
    lines = g.program()
    # loop variables are unsigned in the source so that they mix with the others
    body = '\n'.join(lines).replace('$var: int64 i', '$var: uint64 i')
    body = body.replace('> 0) {', '> 0) {')
    main = '\n'.join(['$fn: main(int64 argc, ptr argv) -> int64 {', '    $var: uint64 s <- run(argc as uint64, 3);', '    s <- s +% run(5, s);',
                      '    $var: int64 k <- 0;', '    $var: uint64 m <- 0;', '    $while (k < 8) {', '        m <- m *% 131 +% (s & 255);', '        s <- s // 256;', '        k <- k + 1;', '    }',
                      '    $var: uint64 q <- m % 251;', '    $ret q as int64;', '}'])
    src = W + '/p%d.vtra' % seed
    open(src, 'w').write('$lang: 6;\n' + body + '\n' + main + '\n')
    a, b = build(ref, src, W + '/ref'), build(new, src, W + '/new')
    if a.returncode != 0:
        if b.returncode == 0 or bad + built == 0:
            print(seed, 'reference did not compile:', a.stderr[-300:])
        continue
    built += 1
    if b.returncode != 0:
        print('FAIL', seed, 'did not compile', b.stderr[-300:]); bad += 1; continue
    x = subprocess.run([W + '/ref'], timeout=20).returncode
    y = subprocess.run([W + '/new'], timeout=20).returncode
    if x != y:
        print('FAIL', seed, x, y); bad += 1
    else:
        os.remove(src)
print('compared', built, 'differ', bad)
