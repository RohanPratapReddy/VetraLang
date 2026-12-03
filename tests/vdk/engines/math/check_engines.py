import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vt2py
from vt2py import VList, VStr
H = vt2py.R+'engines/math/router/handoff.vtra'
bad = []
def ck(n, c, i=''):
    if not c: bad.append((n, str(i)[:200]))
calls = []
def mk(pkg, extra={}):
    E = vt2py.core_env([H])
    rows = {'row': 7, 'text': 9, 'ph': 11, 'bad': 13}
    E['EK_SEED'] = 1
    E['lk_find_expr'] = lambda s: rows.get(str(s), 0)
    E['lk_find_head'] = E['lk_find_canon'] = lambda s: 0
    E['eng_norm_expr'] = lambda s: VStr(''.join(s.split()))
    E['a_rkk'] = lambda r: 16 if r in (9, 11) else 0
    E['a_rdi'] = lambda r: r
    slug = pkg[1]
    def fnr(i):
        def f(x, p, fs):
            calls.append(x); return float('nan') if i == 13 else x*10 + (p[0] if p else 0)
        return f
    E[slug+'_fn_r'] = fnr
    T = type(pkg[2]+'Text', (vt2py.Struct,), {})
    E[slug+'_tx_r'] = lambda i: (lambda: T(text=VStr('d/dx[curl_curl_f(x)]' if i == 11 else '2*x')))
    base = vt2py.R+'engines/math/'+pkg[0]+'/'
    vt2py.load([base+'shadow.vtra', base+'engine.vtra'], E)
    return E
E = mk(('calculus/limits', 'lim', 'Lim'))
PS, QS, RK = E['PlanStatus'], E['VerifyStamp'], E['RequestKind']
eng = E['LimEngine'].new()
def req(e, x, k=None):
    r = E['request_default'](VStr(e), x); r.req_kind = RK.Exact if k is None else k; r.tol = 0.0; return r
a = eng.solve(req('row', 1.0), VList(), VList()); b = eng.solve(req('row', 2.0), VList(), VList())
ck('memo point', a.value == 10 and b.value == 20, (a, b))
ck('table stamp', a.stamp == QS.CatalogUnchecked)
eng.solve(req('row', 1.0), VList(), VList()); n = len(calls); c = eng.solve(req('row', 1.0), VList(), VList()); ck('memo hit no recompute', len(calls) == n and c.value == 10 and c.stamp == QS.CatalogUnchecked)
d = eng.solve(req('row', 1.0), VList([5.0]), VList()); ck('memo param', d.value == 15, d)
n = len(calls); eng.solve(req('row', 1.0), VList(), VList([math.sin])); eng.solve(req('row', 1.0), VList(), VList([math.cos])); ck('callables not memoised', len(calls) == n+2)
t = eng.solve(req('text', 1.0), VList(), VList()); ck('text', t.status == PS.SymbolicOnly and t.stamp == QS.CatalogUnchecked, t)
t = eng.solve(req('ph', 1.0), VList(), VList()); ck('placeholder', t.status == PS.Unsupported, t)
t = eng.solve(req('bad', 1.0), VList(), VList()); ck('nan row', t.status == PS.Undetermined and not t.is_numeric, t)
t = eng.solve(req('missing', 0.0, RK.Limit), VList(), VList([lambda x: math.sin(x)/x])); ck('miss routes', t.status == PS.SolvedNumeric and abs(t.value-1) < 1e-4, t)
t = eng.solve(req('missing', 0.0), VList(), VList()); ck('miss unsupported', t.status == PS.Unsupported)
r = eng.solve_limit_guarded(lambda x: x*x, 2.0, 0.0); ck('fallback method', abs(r.value-4) < 1e-6)
E = vt2py.core_env([H]); base = vt2py.R+'engines/math/calculus/grad/'
vt2py.load([base+'shadow.vtra', base+'engine.vtra'], E)
eng = E['GradEngine'].new()
def req2(x, k):
    r = E['request_default'](VStr('q'), x); r.req_kind = k; r.tol = 0.0; return r
t = eng.solve(req2(1.0, RK.Numeric), VList(), VList([math.sin])); ck('grad solve', t.status == PS.SolvedNumeric and t.stamp == QS.FallbackNumeric and abs(t.value-math.cos(1)) < 1e-6, t)
t = eng.solve_numeric(abs, req2(0.0, RK.Numeric)); ck('grad kink', t.status == PS.Undetermined and t.stamp == QS.Unverified, t)
ck('grad fallback', eng.solve_guarded(math.sin, 1.0, 0.0, 0.0, 0.0).status == 0)
print('engine checks failed', len(bad))
for b in bad: print(b)
sys.exit(1 if bad else 0)
