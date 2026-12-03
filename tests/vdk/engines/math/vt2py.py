"""Small source-to-Python translator for the subset of Vetra used by the math kernels.
It is a test harness only: it checks algorithm behaviour of the .vtra text, not that the
text compiles."""
import re, math, struct, keyword

TOK = re.compile(r'\s+|#[^\n]*|"(?:\\.|[^"\\])*"|\$?[A-Za-z_]\w*|\d+\.\d+(?:[eE][-+]?\d+)?|\d+(?:[eE][-+]?\d+)?|::|<-|->|=>|>&s|<&s|==|!=|<=|>=|&&|\|\||.', re.S)
def lex(s):
    return [t for t in TOK.findall(s) if not t.isspace() and not t.startswith('#')]

M = (1 << 64) - 1
def _w(r): return r & M if isinstance(r, int) and r > M else r
def vadd(a, b): return _w(a + b)
def vmul(a, b): return _w(a * b)
def vdiv(a, b):
    if isinstance(a, int) and isinstance(b, int):
        q = abs(a) // abs(b); return q if (a < 0) == (b < 0) else -q
    if b == 0.0:
        if a != a or a == 0.0: return float('nan')
        return math.copysign(float('inf'), a) * math.copysign(1.0, b)
    return a / b
def vmod(a, b):
    r = abs(a) % abs(b); return r if a >= 0 else -r
def to_int(x):
    if isinstance(x, float):
        if x != x: return 0
        return int(max(min(x, 9.2e18), -9.2e18))
    return int(x)
class VList(list):
    def push(s, v): s.append(v)
    def len(s): return len(s)
class VStr(str):
    @property
    def length(s): return len(s.encode())
    def byte_at(s, i): return s.encode()[i]
    def starts_with(s, p): return s.startswith(p)
    def ends_with(s, p): return s.endswith(p)
class VFloat: pass
def to_bits(x): return struct.unpack('<Q', struct.pack('<d', x))[0]
class Some:
    def __init__(s, v): s.v = v
class Option:
    None_ = None
    @staticmethod
    def Some(v): return Some(v)
class Struct:
    def __init__(s, **kw): s.__dict__.update(kw)
    def __repr__(s): return type(s).__name__ + str(s.__dict__)

class P:
    def __init__(s, toks, structs): s.t = toks; s.i = 0; s.structs = structs
    def peek(s, k=0): return s.t[s.i+k] if s.i+k < len(s.t) else ''
    def eat(s, v=None):
        x = s.t[s.i]
        if v is not None and x != v: raise SyntaxError('want %r got %r at %s' % (v, x, ' '.join(s.t[max(0,s.i-12):s.i+6])))
        s.i += 1; return x
    def skip_balanced(s):
        o = s.eat(); c = {'(': ')', '[': ']', '{': '}'}[o]; d = 1
        while d:
            x = s.eat()
            if x == o: d += 1
            elif x == c: d -= 1
    def type_(s):
        if s.peek() == '&': s.eat()
        x = s.eat()
        if x in ('$fn', '$arr', '$handle'):
            if x == '$fn':
                s.skip_balanced()
                if s.peek() == '->': s.eat(); s.type_()
                return x
        while s.peek() == '[': s.skip_balanced()
        return x
    # ---- expressions
    LEVELS = [['||'], ['&&'], ['==', '!=', '<', '>', '<=', '>='], ['|'], ['^'], ['&'], ['>&s', '<&s'], ['+', '-'], ['*', '/', '%']]
    def expr(s, lv=0, nos=False):
        if lv == len(s.LEVELS): return s.cast(nos)
        a = s.expr(lv+1, nos)
        while s.peek() in s.LEVELS[lv]:
            op = s.eat(); b = s.expr(lv+1, nos)
            if op == '+': a = 'vadd(%s,%s)' % (a, b)
            elif op == '*': a = 'vmul(%s,%s)' % (a, b)
            elif op == '/': a = 'vdiv(%s,%s)' % (a, b)
            elif op == '%': a = 'vmod(%s,%s)' % (a, b)
            else:
                py = {'||': 'or', '&&': 'and', '>&s': '>>', '<&s': '<<'}.get(op, op)
                a = '(%s %s %s)' % (a, py, b)
        return a
    def cast(s, nos):
        a = s.unary(nos)
        while s.peek() in ('as', '$as'):
            s.eat(); t = s.type_()
            if t.startswith('float'): a = 'float(%s)' % a
            elif t.startswith(('uint', 'int')): a = 'to_int(%s)' % a
        return a
    def unary(s, nos):
        x = s.peek()
        if x == '-': s.eat(); return '(-%s)' % s.unary(nos)
        if x == '!': s.eat(); return '(not %s)' % s.unary(nos)
        if x == '&': s.eat(); return s.unary(nos)
        return s.postfix(nos)
    def args(s, close):
        out = []
        while s.peek() != close:
            out.append(s.expr())
            if s.peek() == ',': s.eat()
        s.eat(close); return out
    def postfix(s, nos):
        x = s.eat()
        if x == '(': a = '(%s)' % s.expr(); s.eat(')')
        elif x == '[': a = 'VList([%s])' % ','.join(s.args(']'))
        elif x.startswith('"'): a = 'VStr(%s)' % x
        elif x[0].isdigit(): a = x
        elif x == '$cslf': a = 'self'
        elif x == 'true': a = 'True'
        elif x == 'false': a = 'False'
        else:
            a = nm(x)
            if x == 'Option':
                s.skip_balanced(); s.eat('::'); v = s.eat()
                a = 'Option.None_' if v == 'None' else 'Option.Some'
            elif x in s.structs and s.peek() == '{' and not nos:
                s.eat('{'); kw = []
                while s.peek() != '}':
                    f = s.eat(); s.eat(':'); kw.append('%s=%s' % (nm(f), s.expr()))
                    if s.peek() == ',': s.eat()
                s.eat('}'); a = '%s(%s)' % (a, ','.join(kw))
        while True:
            y = s.peek()
            if y in ('.', '::'):
                s.eat(); f = s.eat()
                if f == 'length': a = '%s.length' % a
                elif f == 'to_bits': s.eat('('); s.eat(')'); a = 'to_bits(%s)' % a
                else: a = '%s.%s' % (a, nm(f))
            elif y == '(': s.eat(); a = '%s(%s)' % (a, ','.join(s.args(')')))
            elif y == '[': s.eat(); a = '%s[%s]' % (a, s.expr()); s.eat(']')
            else: return a
    # ---- statements
    def block(s, ind):
        s.eat('{'); out = []
        while s.peek() != '}': out += s.stmt(ind)
        s.eat('}')
        return out or [ind + 'pass']
    def stmt(s, ind):
        x = s.peek()
        if x == '$var':
            s.eat(); s.eat(':'); s.type_(); n = s.eat(); s.eat('<-'); e = s.expr(); s.eat(';')
            return ['%s%s = %s' % (ind, nm(n), e)]
        if x == '$ret':
            s.eat()
            if s.peek() == ';': s.eat(); return [ind+'return']
            e = s.expr(); s.eat(';'); return [ind+'return '+e]
        if x in ('$break', '$continue'):
            s.eat(); s.eat(';'); return [ind + x[1:]]
        if x == '$if':
            s.eat(); s.eat('('); c = s.expr(); s.eat(')')
            out = ['%sif %s:' % (ind, c)] + s.block(ind+'    ')
            if s.peek() == '$else':
                s.eat()
                if s.peek() == '$if': out += [ind+'else:'] + s.stmt(ind+'    ')
                else: out += [ind+'else:'] + s.block(ind+'    ')
            return out
        if x == '$while':
            s.eat(); s.eat('('); c = s.expr(); s.eat(')')
            return ['%swhile %s:' % (ind, c)] + s.block(ind+'    ')
        if x == '$match':
            s.eat(); s.eat(':'); e = s.expr(nos=True); s.eat('{')
            out = ['%s_m = %s' % (ind, e)]; first = True
            while s.peek() != '}':
                bind = None
                if s.peek() == 'Option':
                    s.eat(); s.skip_balanced(); s.eat('::'); v = s.eat()
                    if v == 'Some': s.eat('('); bind = s.eat(); s.eat(')'); c = 'isinstance(_m, Some)'
                    else: c = '_m is None'
                else:
                    c = '_m == %s' % s.expr(nos=True)
                s.eat('=>'); body = s.block(ind+'    ')
                out.append('%s%s %s:' % (ind, 'if' if first else 'elif', c))
                if bind: out.append('%s    %s = _m.v' % (ind, nm(bind)))
                out += body; first = False
                if s.peek() == ',': s.eat()
            s.eat('}'); return out
        e = s.expr()
        if s.peek() == '<-':
            s.eat(); r = s.expr(); s.eat(';'); return ['%s%s = %s' % (ind, e, r)]
        s.eat(';'); return [ind+e]
    def fn(s, ind, method):
        kind = s.eat(); s.eat(':'); name = s.eat(); s.eat('(')
        ps = []
        while s.peek() != ')':
            p = s.eat(); s.eat(':'); s.type_(); ps.append(nm(p))
            if s.peek() == ',': s.eat()
        s.eat(')')
        if s.peek() == '->': s.eat(); s.type_()
        if method and kind == '$mtd': ps = ['self'] + ps
        out = ['%sdef %s(%s):' % (ind, nm(name), ','.join(ps))] + s.block(ind+'    ')
        if method and kind == '$fn': out = [ind+'@staticmethod'] + out
        return out

def nm(x):
    x = x.lstrip('$')
    return x + '_' if keyword.iskeyword(x) and x not in ('True','False') else x

def chunks(toks):
    """split into top level items"""
    i = 0
    while i < len(toks):
        t = toks[i]
        j = i
        if t in ('$fn', '$struct', '$enum', '$impl'):
            while toks[j] != '{': j += 1
            d = 0
            while True:
                if toks[j] == '{': d += 1
                elif toks[j] == '}':
                    d -= 1
                    if d == 0: break
                j += 1
            yield toks[i:j+1]
        else:
            while j < len(toks) and toks[j] != ';': j += 1
            yield toks[i:j+1]
        i = j + 1

def load(files, env=None, only=None, strict=True):
    env = env if env is not None else {}
    env.update(vadd=vadd, vmul=vmul, vdiv=vdiv, vmod=vmod, to_int=to_int, to_bits=to_bits, VList=VList, VStr=VStr, Option=Option, Some=Some)
    items = []
    for f in files:
        src = re.sub(r'@\w+\([^)]*\)', '', open(f).read())
        items += [(f, c) for c in chunks(lex(src))]
    structs = env.setdefault('__structs__', set())
    for _, c in items:
        if c[0] == '$struct': structs.add(c[2])
    for f, c in items:
        try:
            p = P(c, structs); k = c[0]
            if k == '$const':
                p.eat(); p.eat(':'); p.type_(); n = p.eat(); p.eat('<-'); e = p.expr(); env[n] = eval(e, env)
            elif k == '$struct':
                env[c[2]] = type(c[2], (Struct,), env[c[2]].__dict__.copy() if c[2] in env else {})
            elif k == '$enum':
                body = c[c.index('{')+1:-1]; d = {}
                for a in range(len(body)):
                    if body[a] in ('<-', '='): d[body[a-1]] = int(body[a+1])
                env[c[2]] = type(c[2], (), d)
            elif k == '$fn':
                exec('\n'.join(p.fn('', False)), env)
            elif k == '$impl':
                p.eat(); p.eat(':'); n = p.eat(); p.eat('{'); out = []
                while p.peek() != '}': out += p.fn('    ', True)
                tmp = '\n'.join(['class _I:'] + out); exec(tmp, env)
                cls = env[n]
                for key, val in env['_I'].__dict__.items():
                    if not key.startswith('__'): setattr(cls, key, val)
        except Exception as ex:
            if strict: raise SyntaxError('%s: %s: %s' % (f, ' '.join(c[:4]), ex))
    return env

import os
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../../vetra/vdk/')
STD = R + 'vre/vlib/stdlib/math/core.vtra'
def core_env(extra=()):
    env = load([STD], strict=False)
    files = [R+'engines/math/core/%s.vtra' % n for n in ('types','ladder','numeric_calculus','numeric_transforms','numeric_algebra','numeric_discrete')]
    load(files + list(extra), env)
    return env
