# gen_complexity_cli_test.py OUT.vtra: writes tests/vdk/vlib_run/complexity_cli_test.vtra from the real radon 6.0.1 CLI (cc -a -s, raw -s, mi -s) and xenon
# (RADON_PATH names the directory where `pip install radon xenon` was done) on a fixed module; the library text must be identical.
import sys, os, subprocess
SRC = '''import os

# c
class A:
    \'\'\'doc
    more\'\'\'
    def f(self, x):
        if x and x > 1:
            return [i for i in range(x) if i]
        return 0

def g(a):
    for i in a:
        try:
            pass
        except E:
            pass
    return a
'''
import tempfile
d = tempfile.mkdtemp()
open(os.path.join(d, 'a.py'), 'w').write(SRC)
env = dict(os.environ, PYTHONPATH=os.environ['RADON_PATH'])
def run(*a):
    p = subprocess.run([sys.executable, '-I', '-c', 'import sys; sys.path.insert(0, %r); import runpy; sys.argv=%r; runpy.run_module(%r, run_name="__main__")' % (os.environ['RADON_PATH'], ['x'] + list(a[1:]), a[0])], cwd=d, capture_output=True, text=True)
    return p.stdout + p.stderr, p.returncode
cases = []
for args in (('radon', 'cc', '-a', '-s', 'a.py'), ('radon', 'raw', '-s', 'a.py'), ('radon', 'mi', '-s', 'a.py')):
    o, rc = run(*args)
    cases.append((list(args[1:-1]), o))
xo, xrc = run('xenon', '-a', 'A', '-m', 'A', '-b', 'A', 'a.py')
def esc(s): return s.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n')
L = ['$lang: 6;', '# complexity_cli: the radon command layer (cc -a -s, raw -s, mi -s) and the xenon gate on one module; the text must equal the output of the real tools.',
     '# Generator: tools/gen_complexity_cli_test.py.',
     '$import: ../../../vetra/vdk/vre/vlib/stdlib/devtools/code_quality/complexity/metric/cli;',
     '$import: ../../../vetra/vdk/vre/vlib/stdlib/devtools/code_quality/complexity/gate/api;',
     '$var: int64 bad;',
     '$fn: say(s: str) -> void { $sys_call(1, 1, s.ptr, s.len); }',
     '$fn: w(s: str) -> $list[uint8] { $var: $list[uint8] t <- []; $var: uint64 i <- 0; $while (i < s.len) { t.push(s[i]); i <- i + 1; } $ret t; }',
     '$fn: same(a: &$list[uint8], b: &$list[uint8]) -> bool {', '    $if (a.len() != b.len()) { $ret false; }', '    $var: uint64 i <- 0;',
     '    $while (i < a.len() as uint64) { $if (a[i] != b[i]) { $ret false; } i <- i + 1; }', '    $ret true;', '}',
     '$fn: main() -> int64 {',
     '    $var: $list[$list[uint8]] names <- [];', '    $var: $list[$list[uint8]] srcs <- [];',
     '    names.push(w("a.py"));', '    srcs.push(w("%s"));' % esc(SRC),
     '    $var: $list[$list[uint8]] argv <- [];', '    $var: $list[uint8] out <- [];', '    $var: uint64 ex <- 9;', '    $var: $list[uint8] want <- [];']
for i, (args, o) in enumerate(cases):
    L.append('    argv <- [];')
    for a in args: L.append('    argv.push(w("%s"));' % a)
    L += ['    out <- [];', '    want <- w("%s");' % esc(o), '    complexity_metric_main(&argv, &names, &srcs, &mut out, &mut ex);',
          '    $if (!same(&out, &want)) { say("case %d: text differs\\n"); bad <- bad + 1; }' % i]
L += ['    argv <- [];'] + ['    argv.push(w("%s"));' % a for a in ('-a', 'A', '-m', 'A', '-b', 'A')]
L += ['    out <- [];', '    complexity_gate_main(&argv, &names, &srcs, &mut out, &mut ex);',
      '    $if (ex != %d) { say("xenon: exit status differs\\n"); bad <- bad + 1; }' % xrc,
      '    want <- w("%s");' % esc(xo.replace('ERROR:xenon:', '')),
      '    $if (!same(&out, &want)) { say("xenon: text differs\\n"); bad <- bad + 1; }',
      '    $if (bad != 0) { $ret 1; }', '    $ret 0;', '}']
open(sys.argv[1], 'w').write('\n'.join(L) + '\n')
