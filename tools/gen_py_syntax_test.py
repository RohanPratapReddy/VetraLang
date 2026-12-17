# gen_py_syntax_test.py OUT.vtra SNIPPETS.py CORPUS.txt FUZZDIR...: writes tests/vdk/vlib_run/py_syntax_tree_test.vtra.
#   Every case is a source text and the FNV-1a hash of the canonical dump of CPython's ast tree (tools/py_ast_dump.py), or ERR when CPython rejects it.
import sys, os, warnings
warnings.simplefilter('ignore')
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import py_ast_dump as D

def fnv(b):
    h = 14695981039346656037
    for c in b:
        h = ((h ^ c) * 1099511628211) & 0xFFFFFFFFFFFFFFFF
    return h

def expect(b):
    try:
        text = b.decode('utf-8')
    except UnicodeDecodeError:
        return None
    try:
        return '%016x' % fnv(D.walk(__import__('ast').parse(text), text).encode('utf-8', 'surrogatepass'))
    except SyntaxError:
        return 'ERR'
    except Exception:
        return None

out, snip, corpus = sys.argv[1:4]
fuzzdirs = sys.argv[4:]
ns = {}
exec(open(snip).read(), ns)
cases = []
for s in ns['S']:
    cases.append(s.encode('utf-8', 'surrogatepass'))
n_small = 0
for f in open(corpus).read().split():
    if 300 < os.path.getsize(f) < 3500 and n_small < 40:
        cases.append(open(f, 'rb').read()); n_small += 1
acc = rej = 0
for d in fuzzdirs:
    for f in sorted(os.listdir(d)):
        p = os.path.join(d, f)
        if os.path.getsize(p) > 700: continue
        b = open(p, 'rb').read()
        e = expect(b)
        if e is None: continue
        if e == 'ERR' and rej < 300: rej += 1; cases.append(b)
        elif e != 'ERR' and acc < 200: acc += 1; cases.append(b)
L = ['$lang: 6;',
     '# py_syntax_tree: %d Python sources (language snippets covering every statement, expression, pattern and literal form, 40 stdlib modules and %d mutated' % (len(cases), acc + rej),
     '# sources); each is parsed by syntax_tree (py_parse) and the FNV-1a hash of its canonical dump (nodes, fields, values and positions) must equal the hash',
     '# of the dump of CPython 3.14 ast.parse, or both must reject the source. Reference text: tools/py_ast_dump.py; generator: tools/gen_py_syntax_test.py.',
     '$import: ../../../vetra/vdk/vre/vlib/stdlib/devtools/source_parsing/syntax_tree/py_stmt;',
     '$import: ../../../vetra/vdk/vre/vlib/stdlib/devtools/source_parsing/syntax_tree/py_dump;',
     '$import: ../../../vetra/vdk/vre/vlib/stdlib/devtools/source_parsing/syntax_tree/py_ast;',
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
     '$fn: chk(id: uint64, src: str, want: str) -> void {',
     '    $var: $list[uint8] t <- unhex(src);',
     '    $var: PyAst a <- py_parse(&t, 0);',
     '    $if (want.len == 3) {',
     '        $if (a.ok) { say("case "); num(id); say(": parsed, CPython rejects\\n"); bad <- bad + 1; }',
     '        $ret;', '    }',
     '    $if (!a.ok) { say("case "); num(id); say(": rejected, CPython accepts\\n"); bad <- bad + 1; $ret; }',
     '    $var: $list[uint8] d <- py_dump(&a);',
     '    $if (py_hash(&d) != hexnum(want)) { say("case "); num(id); say(": tree differs\\n"); bad <- bad + 1; }',
     '}',
     '$fn: main() -> int64 {']
for i, b in enumerate(cases):
    e = expect(b)
    assert e is not None, i
    L.append('    chk(%d, "%s", "%s");' % (i, b.hex(), e))
L += ['    $if (bad != 0) { $ret 1; }', '    $ret 0;', '}']
open(out, 'w').write('\n'.join(L) + '\n')
print(len(cases), 'cases', acc, 'accepted mutants', rej, 'rejected mutants')
