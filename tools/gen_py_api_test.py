# gen_py_api_test.py OUT.vtra SNIPPETS.py CORPUS.txt: writes tests/vdk/vlib_run/py_syntax_api_test.vtra.
#   Cases for the syntax_tree public surface against CPython 3.14: ast.literal_eval (value as repr, or ERR), ast.get_docstring (raw and cleaned, first
#   module, class or function node), ast.walk (names of the nodes breadth first, operator and context singletons left out).
import sys, os, ast, warnings
warnings.simplefilter('ignore')

def fnv(b):
    h = 14695981039346656037
    for c in b:
        h = ((h ^ c) * 1099511628211) & 0xFFFFFFFFFFFFFFFF
    return h

LIT = ['1', '-1', '+1', '--1', '1.5', '-0.0', '0.0', '1e400', '-1e400', '1e16', '1e15', '0.0001', '0.00001', '123456789012345678901234567890', '0x10', '0b101', '1_000',
       '1j', '-1j', '+1j', '2.5j', '1+2j', '1-2j', '-1+2j', '-1-2j', '1.5+2j', '0+1j', '0.0+1j', '-0.0+1j', '-0.0-1j', '0-0j', '1e400+1j', '5-0j', '-(1)',
       "'abc'", "'it''s'", '"quote\'s"', "'both\\'\"'", "'\\n\\t\\x00\\u00e9\\U0001F600'", "b'abc'", "b'\\x00\\xff\"'", "u'x'", "'a' 'b'", "'\\ud800'",
       'None', 'True', 'False', '...', '()', '(1,)', '(1, 2)', '[]', '[1, [2, (3,)]]', '{}', '{1: 2}', '{1: 2, 3: [4]}', '{1: 2, 1: 3}', '{1, 2}', '{1, 1}', '{(1, 2)}',
       'set()', 'set(1)', '{[1]: 2}', '{[1]}', '{**{}}', '[*[1]]', '1 + 2', '1 * 2', 'x', '-x', '-"a"', 'f"a"', '-True', '+None', '1 +2j', '(1)+2j', '(1+2j)', '1+2j+3j',
       '  1', '\t1', '\n1', '1\n', '1 2', '[1,', '(1)(2)', 'not 1', '~1', "-'a'", '-b"a"', '1.0 - 0j', '-0.0 - 0j', '-0.0 + 0j', '0.0 - -0j', '10**2', '1if 1else 2',
       '{1: {2: {3: 4}}}', '((((1))))', '[(1, 2), (3, 4)]', '"a" "b" "c"', 'b"a" b"b"', 'b"a" "b"', '{1, 2, (1, 2)}', "[None, True, False, ...]", '1e-7', '123e-9', '5e-324', '1.7976931348623157e308',
       '9007199254740993j', '9007199254740993+1j', '100000000000000000000.0', '0.1', '2.5e-5', '1e22', '1e21', '123456789.123456789']
cases = []
for s in LIT:
    try:
        v = repr(ast.literal_eval(s)); e = v
    except Exception:
        e = 'ERR'
    cases.append(('L', s.encode('utf-8', 'surrogatepass'), e.encode('utf-8', 'surrogatepass')))
ns = {}
exec(open(sys.argv[2]).read(), ns)
srcs = [s.encode('utf-8', 'surrogatepass') for s in ns['S']]
n_small = 0
for f in open(sys.argv[3]).read().split():
    if 300 < os.path.getsize(f) < 3500 and n_small < 40:
        srcs.append(open(f, 'rb').read()); n_small += 1
SKIP = (ast.expr_context, ast.boolop, ast.operator, ast.unaryop, ast.cmpop)
def doc_of(tree, clean):
    for n in ast.walk(tree):
        if isinstance(n, (ast.Module, ast.ClassDef, ast.FunctionDef, ast.AsyncFunctionDef)):
            d = ast.get_docstring(n, clean=clean)
            if d is not None: return d
    return None
for b in srcs:
    try:
        t = ast.parse(b.decode('utf-8'))
    except Exception:
        continue
    names = ' '.join(type(n).__name__ for n in ast.walk(t) if not isinstance(n, SKIP))
    cases.append(('W', b, '%016x' % fnv(names.encode())))
    for cl in (True, False):
        d = doc_of(t, cl)
        if d is not None:
            cases.append(('C' if cl else 'R', b, d.encode('utf-8', 'surrogatepass')))
        elif cl:
            cases.append(('C', b, b'\x00NONE'))
L = ['$lang: 6;',
     '# py_syntax_api: %d cases of the syntax_tree public surface against CPython 3.14: literal_eval (value repr), get_docstring (raw and cleaned, first' % len(cases),
     '# docstring found in breadth first order) and walk (node names breadth first; operator and context singletons are not nodes here). Generator: tools/gen_py_api_test.py.',
     '$import: ../../../vetra/vdk/vre/vlib/stdlib/devtools/source_parsing/syntax_tree/api;',
     '$import: ../../../vetra/vdk/vre/vlib/stdlib/devtools/source_parsing/syntax_tree/errors;',
     '$import: ../../../vetra/vdk/vre/vlib/stdlib/devtools/source_parsing/syntax_tree/py_kinds;',
     '$import: ../../../vetra/vdk/vre/vlib/stdlib/devtools/source_parsing/syntax_tree/py_ast;',
     '$import: ../../../vetra/vdk/vre/vlib/stdlib/devtools/source_parsing/syntax_tree/py_dump;',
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
     '$fn: same(a: &$list[uint8], b: &$list[uint8]) -> bool {',
     '    $if (a.len() != b.len()) { $ret false; }', '    $var: uint64 i <- 0;',
     '    $while (i < a.len() as uint64) { $if (a[i] != b[i]) { $ret false; } i <- i + 1; }', '    $ret true;', '}',
     '$fn: fail(id: uint64, what: str) -> void { say("case "); num(id); say(": "); say(what); say("\\n"); bad <- bad + 1; }',
     '$fn: lit(id: uint64, src: str, want: str) -> void {',
     '    $var: $list[uint8] t <- unhex(src);', '    $var: $list[uint8] w <- unhex(want);', '    $var: $list[uint8] o <- [];',
     '    $var: int64 st <- syntax_tree_literal_eval(&t, &mut o);',
     '    $if (w.len() == 3 && w[0] == 69 && w[1] == 82 && w[2] == 82) {',
     '        $if (st == 0) { fail(id, "literal_eval accepted"); }', '        $ret;', '    }',
     '    $if (st != 0) { fail(id, "literal_eval refused"); $ret; }',
     '    $if (!same(&o, &w)) { fail(id, "value differs"); }', '}',
     '$fn: doc(id: uint64, src: str, want: str, clean: bool) -> void {',
     '    $var: $list[uint8] t <- unhex(src);', '    $var: $list[uint8] w <- unhex(want);',
     '    $var: PyAst a <- PyAst { ok: true, error: [], err_at: 0, root: 0, src: [], lstart: [], tt: [], tb: [], te: [], nk: [], nb: [], ne: [], nf: [], ft: [], fv: [], lists: [], strs: [], pos: 0, lim: 0, depth: 0, fdepth: 0, ret: 0 };',
     '    $if (syntax_tree_parse(&t, 0, &mut a) != 0) { fail(id, "parse refused"); $ret; }',
     '    $var: $list[uint64] order <- [];', '    $if (syntax_tree_walk(&a, a.root, &mut order) != 0) { fail(id, "walk failed"); $ret; }',
     '    $var: uint64 i <- 0;', '    $var: bool found <- false;', '    $var: $list[uint8] o <- [];',
     '    $while (i < order.len() as uint64 && !found) {',
     '        $var: uint64 k <- py_kind(&a, order[i]);',
     '        $if (k == PYK_MODULE || k == PYK_CLASSDEF || k == PYK_FUNCTIONDEF || k == PYK_ASYNCFUNCTIONDEF) {',
     '            $var: $list[uint8] x <- [];', '            $var: bool f <- false;',
     '            $if (syntax_tree_get_docstring(&a, order[i], clean, &mut x, &mut f) != 0) { fail(id, "docstring status"); $ret; }',
     '            $if (f) { found <- true; o <- x; }', '        }', '        i <- i + 1;', '    }',
     '    $if (w.len() == 5 && w[0] == 0 && w[1] == 78) {', '        $if (found) { fail(id, "docstring found, CPython has none"); }', '        $ret;', '    }',
     '    $if (!found) { fail(id, "docstring missing"); $ret; }',
     '    $if (!same(&o, &w)) { fail(id, "docstring differs"); }', '}',
     '$fn: walk(id: uint64, src: str, want: str) -> void {',
     '    $var: $list[uint8] t <- unhex(src);',
     '    $var: PyAst a <- PyAst { ok: true, error: [], err_at: 0, root: 0, src: [], lstart: [], tt: [], tb: [], te: [], nk: [], nb: [], ne: [], nf: [], ft: [], fv: [], lists: [], strs: [], pos: 0, lim: 0, depth: 0, fdepth: 0, ret: 0 };',
     '    $if (syntax_tree_parse(&t, 0, &mut a) != 0) { fail(id, "parse refused"); $ret; }',
     '    $var: $list[uint64] order <- [];', '    $if (syntax_tree_walk(&a, a.root, &mut order) != 0) { fail(id, "walk failed"); $ret; }',
     '    $var: $list[uint8] names <- [];', '    $var: uint64 i <- 0;',
     '    $while (i < order.len() as uint64) {',
     '        $if (i > 0) { names.push(32); }', '        $var: str nm <- py_kind_name(py_kind(&a, order[i]));',
     '        $var: uint64 q <- 0;', '        $while (q < nm.len) { names.push(nm[q]); q <- q + 1; }', '        i <- i + 1;', '    }',
     '    $if (py_hash(&names) != hexnum(want)) { fail(id, "walk order differs"); }', '}',
     '$fn: main() -> int64 {']
for i, (k, b, e) in enumerate(cases):
    if k == 'L': L.append('    lit(%d, "%s", "%s");' % (i, b.hex(), e.hex()))
    elif k == 'W': L.append('    walk(%d, "%s", "%s");' % (i, b.hex(), e))
    else: L.append('    doc(%d, "%s", "%s", %s);' % (i, b.hex(), e.hex(), 'true' if k == 'C' else 'false'))
L += ['    $if (bad != 0) { $ret 1; }', '    $ret 0;', '}']
open(sys.argv[1], 'w').write('\n'.join(L) + '\n')
print(len(cases), 'cases')
