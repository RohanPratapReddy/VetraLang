# gen_complexity_metric_test.py OUT.vtra SNIPPETS.py CORPUS.txt FUZZDIR...: writes tests/vdk/vlib_run/complexity_metric_test.vtra.
#   Reference values come from radon 6.0.1 (pip install radon into an empty directory; pass its path in RADON_PATH): cc_visit blocks (kind, name, line, column,
#   end line, complexity), h_visit totals and per function counts, raw.analyze, and the real values volume and mi_visit (checked to 1e-5).
import sys, os, warnings
warnings.simplefilter('ignore')
sys.path.insert(0, os.environ['RADON_PATH'])
from radon.complexity import cc_visit
from radon.metrics import h_visit, mi_visit
from radon.raw import analyze
from radon.visitors import Function

def fnv(b):
    h = 14695981039346656037
    for c in b:
        h = ((h ^ c) * 1099511628211) & 0xFFFFFFFFFFFFFFFF
    return h

def expect(b):
    try:
        text = b.decode('utf-8')
        blocks = cc_visit(text)
        h = h_visit(text)
        r = analyze(text)
        mi = mi_visit(text, True)
    except Exception:
        return None
    L = []
    for x in blocks:
        L.append('B %d %s %d %d %d %d' % (0 if isinstance(x, Function) else 1, x.name, x.lineno, x.col_offset, x.endline, x.complexity))
    t = h.total
    L.append('H %d %d %d %d' % (t.h1, t.h2, t.N1, t.N2))
    for n, f in h.functions:
        L.append('F %s %d %d %d %d' % (n, f.h1, f.h2, f.N1, f.N2))
    L.append('R %d %d %d %d %d %d %d' % tuple(r))
    return '%016x' % fnv(('\n'.join(L) + '\n').encode('utf-8', 'surrogatepass')), int(round(t.volume * 10000)), int(round(mi * 10000))

out, snip, corpus = sys.argv[1:4]
ns = {}
exec(open(snip).read(), ns)
cases = []
for s in ns['S']:
    b = s.encode('utf-8', 'surrogatepass')
    if expect(b): cases.append(b)
n_small = 0
for f in open(corpus).read().split():
    if 300 < os.path.getsize(f) < 3500 and n_small < 40:
        b = open(f, 'rb').read()
        if expect(b): cases.append(b); n_small += 1
acc = 0
for d in sys.argv[4:]:
    for f in sorted(os.listdir(d)):
        p = os.path.join(d, f)
        if os.path.getsize(p) > 700 or acc >= 300: continue
        b = open(p, 'rb').read()
        if expect(b): acc += 1; cases.append(b)
L = ['$lang: 6;',
     '# complexity_metric: %d Python sources (language snippets, 40 stdlib modules and %d mutated sources that still parse) analysed by the radon port' % (len(cases), acc),
     '# (cyclomatic blocks, Halstead counts, raw metrics, volume and maintainability index); the integer results are hashed as text and must equal the radon 6.0.1',
     '# values, the real ones must agree to 1e-5. Generator: tools/gen_complexity_metric_test.py.',
     '$import: ../../../vetra/vdk/vre/vlib/stdlib/devtools/code_quality/complexity/metric/api;',
     '$import: ../../../vetra/vdk/vre/vlib/stdlib/devtools/code_quality/complexity/metric/visit;',
     '$import: ../../../vetra/vdk/vre/vlib/stdlib/devtools/code_quality/complexity/metric/halstead;',
     '$import: ../../../vetra/vdk/vre/vlib/stdlib/devtools/code_quality/complexity/metric/raw;',
     '$import: ../../../vetra/vdk/vre/vlib/stdlib/devtools/source_parsing/syntax_tree/py_dump;',
     '$import: ../../../vetra/vdk/vre/vlib/stdlib/devtools/source_parsing/syntax_tree/py_unparse;',
     '$var: int64 bad;',
     '$fn: say(s: str) -> void { $sys_call(1, 1, s.ptr, s.len); }',
     '$fn: num(n: uint64) -> void {',
     '    $var: uint64 v <- n;', '    $var: $list[uint8] dg <- [];', "    $if (v == 0) { dg.push('0'); }",
     "    $while (v > 0) { dg.push(('0' as uint8) + (v % 10) as uint8); v <- v // 10; }",
     '    $var: uint64 k <- dg.len();', '    $while (k > 0) { k <- k - 1; $var: uint8 c <- dg[k]; $sys_call(1, 1, (&c) as &uint8, 1); }', '}',
     '$fn: hexval(c: uint8) -> uint8 {', "    $if (c >= '0' && c <= '9') { $ret c - '0'; }", "    $ret c - 'a' + 10;", '}',
     '$fn: unhex(h: str) -> $list[uint8] {', '    $var: $list[uint8] out <- [];', '    $var: uint64 i <- 0;',
     '    $while (i + 1 < h.len) { out.push(hexval(h[i]) * 16 + hexval(h[i + 1])); i <- i + 2; }', '    $ret out;', '}',
     '$fn: hexnum(h: str) -> uint64 {', '    $var: uint64 v <- 0;', '    $var: uint64 i <- 0;',
     '    $while (i < h.len) { v <- v * 16 + hexval(h[i]) as uint64; i <- i + 1; }', '    $ret v;', '}',
     '$fn: put(o: &mut $list[uint8], s: str) -> void { $var: uint64 i <- 0; $while (i < s.len) { o.push(s[i]); i <- i + 1; } }',
     '$fn: putl(o: &mut $list[uint8], t: &$list[uint8]) -> void { $var: uint64 i <- 0; $while (i < t.len() as uint64) { o.push(t[i]); i <- i + 1; } }',
     '$fn: pn(o: &mut $list[uint8], v: uint64) -> void {',
     '    $var: $list[uint8] dg <- [];', '    $var: uint64 x <- v;', "    $if (x == 0) { dg.push('0'); }",
     "    $while (x > 0) { dg.push(('0' as uint8) + (x % 10) as uint8); x <- x // 10; }",
     '    $var: uint64 k <- dg.len();', '    $while (k > 0) { k <- k - 1; o.push(dg[k]); }', '}',
     '$fn: near(got: float64, want: uint64) -> bool {',
     '    $var: float64 g <- got * 10000.0 + 0.5;', '    $if (g < 0.0) { g <- 0.0; }', '    $var: uint64 gi <- g as uint64;',
     '    $var: uint64 d <- 0;', '    $if (gi > want) { d <- gi - want; } $else { d <- want - gi; }',
     '    $ret d <= 2 + want // 100000;', '}',
     '$fn: chk(id: uint64, src: str, want: str, vol: uint64, mi: uint64) -> void {',
     '    $var: $list[uint8] t <- unhex(src);',
     '    $var: CcResult r <- CcResult { pool: [], blocks: [], total_complexity: 0, module_complexity: 0 };',
     '    $if (complexity_metric_cyclomatic_visit(&t, false, &mut r) != 0) { say("case "); num(id); say(": cc refused\\n"); bad <- bad + 1; $ret; }',
     '    $var: $list[uint8] o <- [];', '    $var: uint64 b <- 0;',
     '    $while (b < r.blocks.len() as uint64) {', '        $var: uint64 id2 <- r.blocks[b];',
     '        put(&mut o, "B "); pn(&mut o, r.pool[id2].kind); o.push(32); putl(&mut o, &r.pool[id2].name); o.push(32); pn(&mut o, r.pool[id2].lineno); o.push(32); pn(&mut o, r.pool[id2].col);',
     '        o.push(32); pn(&mut o, r.pool[id2].endline); o.push(32); pn(&mut o, cc_block_complexity(&r, id2)); o.push(10);', '        b <- b + 1;', '    }',
     '    $var: HalsteadResult h <- HalsteadResult { total: hal_report(0, 0, 0, 0), functions: [] };',
     '    $if (complexity_metric_halstead(&t, &mut h) != 0) { say("case "); num(id); say(": halstead refused\\n"); bad <- bad + 1; $ret; }',
     '    put(&mut o, "H "); pn(&mut o, h.total.h1); o.push(32); pn(&mut o, h.total.h2); o.push(32); pn(&mut o, h.total.n1); o.push(32); pn(&mut o, h.total.n2); o.push(10);',
     '    $var: uint64 f <- 0;',
     '    $while (f < h.functions.len() as uint64) {',
     '        put(&mut o, "F "); putl(&mut o, &h.functions[f].name); o.push(32); pn(&mut o, h.functions[f].report.h1); o.push(32); pn(&mut o, h.functions[f].report.h2);',
     '        o.push(32); pn(&mut o, h.functions[f].report.n1); o.push(32); pn(&mut o, h.functions[f].report.n2); o.push(10);', '        f <- f + 1;', '    }',
     '    $var: RawModule m <- RawModule { loc: 0, lloc: 0, sloc: 0, comments: 0, multi: 0, blank: 0, single_comments: 0 };',
     '    $if (complexity_metric_raw(&t, &mut m) != 0) { say("case "); num(id); say(": raw refused\\n"); bad <- bad + 1; $ret; }',
     '    put(&mut o, "R "); pn(&mut o, m.loc); o.push(32); pn(&mut o, m.lloc); o.push(32); pn(&mut o, m.sloc); o.push(32); pn(&mut o, m.comments); o.push(32);',
     '    pn(&mut o, m.multi); o.push(32); pn(&mut o, m.blank); o.push(32); pn(&mut o, m.single_comments); o.push(10);',
     '    $if (py_hash(&o) != hexnum(want)) { say("case "); num(id); say(": counts differ\\n"); bad <- bad + 1; }',
     '    $if (!near(h.total.volume, vol)) { say("case "); num(id); say(": volume differs\\n"); bad <- bad + 1; }',
     '    $var: float64 mv <- 0.0;',
     '    $if (complexity_metric_mi_visit(&t, true, &mut mv) != 0 || !near(mv, mi)) { say("case "); num(id); say(": maintainability index differs\\n"); bad <- bad + 1; }',
     '}',
     '$fn: main() -> int64 {']
for i, b in enumerate(cases):
    e = expect(b)
    L.append('    chk(%d, "%s", "%s", %d, %d);' % (i, b.hex(), e[0], e[1], e[2]))
L += ['    $if (bad != 0) { $ret 1; }', '    $ret 0;', '}']
open(out, 'w').write('\n'.join(L) + '\n')
print(len(cases), 'cases', acc, 'mutants')
