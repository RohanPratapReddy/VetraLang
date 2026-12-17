# py_ast_dump.py: the canonical text of CPython's ast tree of a source file, in the format of py_dump.vtra (see its header).
#   python3 -I tools/py_ast_dump.py file.py   prints the dump, or "ERR line col" when the file does not parse.
import ast, sys

ENUM = (ast.expr_context, ast.boolop, ast.operator, ast.unaryop, ast.cmpop)
NOPOS = (ast.Module, ast.Expression, ast.comprehension, ast.arguments, ast.withitem, ast.match_case)

def esc(b):
    o = []
    for c in b:
        if 32 <= c < 127 and c not in (0x5c, 0x27):
            o.append(chr(c))
        elif c == 0x5c:
            o.append('\\\\')
        elif c == 0x27:
            o.append("\\'")
        else:
            o.append('\\x%02x' % c)
    return ''.join(o)

def walk(n, text):
    if isinstance(n, ast.AST):
        if isinstance(n, ENUM):
            return type(n).__name__
        parts = []
        for f in n._fields:
            v = getattr(n, f, None)
            if isinstance(n, ast.Constant) and f == 'value':
                parts.append(f + '=' + const(n, text))
            else:
                parts.append(f + '=' + walk(v, text))
        s = type(n).__name__ + '(' + ', '.join(parts) + ')'
        if not isinstance(n, NOPOS):
            s += '@%d:%d-%d:%d' % (n.lineno, n.col_offset, n.end_lineno, n.end_col_offset)
        return s
    if isinstance(n, list):
        return '[' + ', '.join(walk(x, text) for x in n) + ']'
    if n is None:
        return 'None'
    if isinstance(n, bool):
        return 'True' if n else 'False'
    if isinstance(n, int):
        return str(n)
    if isinstance(n, str):
        return "'" + esc(n.encode('utf-8', 'surrogatepass')) + "'"
    if isinstance(n, bytes):
        return "b'" + esc(n) + "'"
    raise TypeError(type(n))

def const(n, text):
    v = n.value
    if v is None: return 'None'
    if v is Ellipsis: return 'Ellipsis'
    if isinstance(v, bool): return 'True' if v else 'False'
    if isinstance(v, int): return str(v)
    if isinstance(v, float): return 'F' + ast.get_source_segment(text, n).replace('_', '')
    if isinstance(v, complex): return 'J' + ast.get_source_segment(text, n).replace('_', '')
    return walk(v, text)

def dump_source(b, mode='exec'):
    text = b.decode('utf-8')
    tree = ast.parse(text, mode=mode)
    return walk(tree, text)

if __name__ == '__main__':
    b = open(sys.argv[1], 'rb').read()
    try:
        print(dump_source(b))
    except SyntaxError as e:
        print('ERR', e.lineno, e.offset)
