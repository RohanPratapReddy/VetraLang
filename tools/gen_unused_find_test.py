# gen_unused_find_test.py OUT.vtra SRC... : writes tests/vdk/vlib_run/unused_find_test.vtra from the real vulture 2.16 (RADON_PATH names the directory of `pip install vulture`).
# Each source is scanned by the library and by vulture (file name f.py) with the default options, and with a few option sets; the lines of the report must be the same
# (as a multiset: vulture's order inside one line number depends on set hashing).
import sys, os, pkgutil, pathlib, warnings
warnings.simplefilter('ignore')
sys.path.insert(0, os.environ['RADON_PATH'])
from vulture import Vulture
out_path, files = sys.argv[1], sys.argv[2:]
OPTS = [([], {}), (['--min-confidence', '70'], dict(min_confidence=70)), (['--min-confidence', '100'], dict(min_confidence=100)),
        (['--sort-by-size'], dict(sort_by_size=True)), (['--make-whitelist'], dict(make_whitelist=True)),
        (['--ignore-names', 'f*,x'], dict(ignore_names=['f*', 'x'])), (['--ignore-decorators', '@dec*'], dict(ignore_decorators=['@dec*']))]
def esc(s): return s.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n')
def run(text, kw):
    v = Vulture(ignore_names=kw.get('ignore_names'), ignore_decorators=kw.get('ignore_decorators'))
    v.scan(text, filename='f.py')
    for nm in sorted({i.name for i in v.defined_imports}):
        try: d = pkgutil.get_data('vulture', 'whitelists/%s_whitelist.py' % nm)
        except OSError: continue
        v.scan(d.decode(), filename=pathlib.Path('whitelists') / (nm + '_whitelist.py'))
    lines = []
    for i in v.get_unused_code(min_confidence=kw.get('min_confidence', 0), sort_by_size=kw.get('sort_by_size', False)):
        lines.append(i.get_whitelist_string() if kw.get('make_whitelist') else i.get_report(add_size=kw.get('sort_by_size', False)))
    return lines
cases = []
for f in files:
    text = open(f, encoding='utf8').read()
    try: compile(text, f, 'exec', flags=0x400)
    except Exception: continue
    if '# type:' in text: continue
    for n, (args, kw) in enumerate(OPTS):
        if n and (len(cases) % 7 != 0 and n > 1): continue
        cases.append((text, args, run(text, kw)))
L = ['$lang: 6;', '# unused_find: the dead-code report of vulture 2.16 on %d module/option pairs; the report must hold the same lines. Generator: tools/gen_unused_find_test.py.' % len(cases),
     '$import: ../../../vetra/vdk/vre/vlib/stdlib/devtools/code_quality/unused_find/cli;',
     '$fn: say(s: str) -> void { $sys_call(1, 1, s.ptr, s.len); }',
     '$fn: w(s: str) -> $list[uint8] { $var: $list[uint8] t <- []; $var: uint64 i <- 0; $while (i < s.len) { t.push(s[i]); i <- i + 1; } $ret t; }',
     '# every wanted line occurs once in the report and the report has no other line',
     '$fn: same_lines(got: &$list[uint8], want: &$list[uint8]) -> bool {',
     '    $var: $list[$list[uint8]] g <- [];', '    $var: $list[$list[uint8]] x <- [];',
     '    split(got, &mut g); split(want, &mut x);', '    $if (g.len() != x.len()) { $ret false; }',
     '    $var: uint64 i <- 0;', '    $while (i < x.len() as uint64) {', '        $var: bool hit <- false;', '        $var: uint64 j <- 0;',
     '        $while (j < g.len() as uint64) { $if (eq(&g[j], &x[i])) { hit <- true; g[j] <- []; g[j].push(0); $break; } j <- j + 1; }',
     '        $if (!hit) { $ret false; }', '        i <- i + 1;', '    }', '    $ret true;', '}',
     '$fn: eq(a: &$list[uint8], b: &$list[uint8]) -> bool { $if (a.len() != b.len()) { $ret false; } $var: uint64 i <- 0; $while (i < a.len() as uint64) { $if (a[i] != b[i]) { $ret false; } i <- i + 1; } $ret true; }',
     '$fn: split(t: &$list[uint8], o: &mut $list[$list[uint8]]) -> void { $var: $list[uint8] cur <- []; $var: uint64 i <- 0; $while (i < t.len() as uint64) { $if (t[i] == 10) { o.push(cur); cur <- []; } $else { cur.push(t[i]); } i <- i + 1; } }',
     '$fn: case(src: str, args: &$list[$list[uint8]], want: str, id: uint64, bad: &mut uint64) -> void {',
     '    $var: $list[$list[uint8]] names <- [w("f.py")];', '    $var: $list[$list[uint8]] srcs <- [w(src)];',
     '    $var: UfOpts o <- UfOpts { ignore_names: [], ignore_decorators: [], make_whitelist: false, min_conf: 0, sort_by_size: false, verbose: false, paths: [] };',
     '    $if (unused_find_parse_args(args, &mut o) != 0) { say("bad args\\n"); *bad <- *bad + 1; $ret; }',
     '    $var: $list[uint8] out <- [];', '    $var: $list[uint8] errs <- [];', '    unused_find_run(&names, &srcs, &o, &mut out, &mut errs);',
     '    $var: $list[uint8] ww <- w(want);',
     '    $if (!same_lines(&out, &ww)) { say("case differs\\n"); *bad <- *bad + 1; }', '}',
     '$fn: main() -> int64 {', '    $var: uint64 bad <- 0;']
for i, (text, args, lines) in enumerate(cases):
    L.append('    { $var: $list[$list[uint8]] ar <- [%s]; case("%s", &ar, "%s", %d, &mut bad); }' % (', '.join('w("%s")' % a for a in args), esc(text), esc(''.join(l + '\n' for l in lines)), i))
L += ['    $if (bad != 0) { $ret 1; }', '    $ret 0;', '}']
open(out_path, 'w').write('\n'.join(L) + '\n')
print(len(cases), 'cases')
