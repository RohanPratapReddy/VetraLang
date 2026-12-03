"""Behaviour tests of the .vtra source, run through the translator."""
import math, cmath, os, sys, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vt2py
from vt2py import VList
E = vt2py.core_env([vt2py.R+'engines/math/router/handoff.vtra'])
g = E.get
C = g('Complex64'); bad = []; n = 0
def ck(name, cond, info=''):
    global n; n += 1
    if not cond: bad.append((name, str(info)[:230]))
close = lambda a, b, t: abs(a-b) <= t
L = lambda *a: VList(a)
nan = float('nan')
def cF(f):
    def w(s):
        try: v = f(complex(s.re, s.im))
        except (ZeroDivisionError, OverflowError): v = complex(nan, nan)
        return C(re=v.real, im=v.imag)
    return w
PS, DS, LS, QS = g('PlanStatus'), g('DiffStatus'), g('LimitStatus'), g('VerifyStamp')
# stdlib math used inside
fin = g('eng_is_finite'); ck('finite', fin(1.0) and not fin(nan) and not fin(float('inf')))
ck('ipow', g('eng_ipow')(-2.0, 3) == -8.0 and g('eng_ipow')(-2.0, 2) == 4.0 and g('eng_ipow')(2.0, -2) == .25)
# complex step with tiny h
r = g('num_grad_complex_step')(lambda z: g('c_sin')(z), 1.0); ck('complex step', close(r, math.cos(1), 1e-14), r)
r = g('num_grad_complex_step')(lambda z: g('c_exp')(z), 0.5); ck('complex step exp', close(r, math.exp(.5), 1e-13), r)
# conv
Cv = g('TransformConv')
def bridge(w, conv):
    return g('pipeline_transform_bridge')(lambda x: math.exp(-math.pi*x*x), w, conv, -6.0, 6.0, 1200)
for conv, w, ref in ((Cv.OrdinaryFreq, 0.7, math.exp(-math.pi*.49)), (Cv.OrdinaryFreq, 0.0, 1.0), (Cv.AngularNonUnitary, 1.0, math.exp(-1/(4*math.pi))), (Cv.AngularUnitary, 1.0, math.exp(-1/(4*math.pi))/math.sqrt(2*math.pi))):
    r = bridge(w, conv); ck('fourier bridge %s %s' % (conv, w), close(r.re, ref, 1e-7) and abs(r.im) < 1e-7, (r, ref))
# inverse z / laplace pipelines
iz = g('pipeline_inv_z_rational'); il = g('pipeline_inv_laplace_rational')
for k, want in ((-1, 0), (0, 0), (1, 1), (3, 4)):
    r = iz(L(1.0), L(2.0), k); ck('invz %d' % k, r.status == PS.SolvedNumeric and close(r.value, want, 1e-12), r)
for k, want in ((0, 1.0), (1, 2.5), (2, 5.25), (3, 10.625)):
    r = iz(L(0.0, 0.0, 1.0), L(0.5, 2.0), k); ck('invz2 %d' % k, close(r.value, want, 1e-12), r)
r = iz(L(1.0), L(-0.5), 4); ck('invz negative pole', close(r.value, -0.125, 1e-14), r)
ck('invz repeated', iz(L(1.0), L(2.0, 2.0), 3).status == PS.Unsupported)
ck('invz improper', iz(L(0.0, 0.0, 0.0, 1.0), L(2.0), 3).status == PS.Unsupported)
ex = math.e - math.exp(.5)
r = il(L(1.0), L(1.0, 2.0), 0.5); ck('invl original', close(r.value, ex, 1e-9) and r.stamp == QS.NumericSpotChecked, r)
ck('invl t<0', il(L(1.0), L(1.0, 2.0), -1.0).value == 0.0)
ck('invl equal degree', il(L(0.0, 1.0), L(-1.0), 1.0).status == PS.Unsupported)
F2 = cF(lambda s: 1/((s-1)*(s-2)))
r = g('num_inv_laplace_talbot')(F2, 0.5, 32); ck('talbot original', close(r, ex, 1e-7), r)
ck('talbot odd', math.isnan(g('num_inv_laplace_talbot')(F2, 0.5, 31)))
F2r = lambda s: 1/((s-1)*(s-2))
r = g('num_inv_laplace_stehfest')(F2r, 0.5); print('ORIGINAL stehfest (1e-3):', 'passes' if close(r, ex, 1e-3) else 'FAILS', r, ex)
ck('stehfest checked original undetermined', not g('num_inv_laplace_stehfest_checked')(F2r, 0.5, 0.0).converged)
r = g('num_inv_laplace_stehfest_checked')(lambda s: 1/((s+1)*(s+2)), 0.5, 0.0); ck('stehfest -1 -2', r.converged and close(r.value, math.exp(-.5)-math.exp(-1), 1e-3), r)
ck('stehfest weights', close(g('num_stehfest_order')(lambda s: 1/(s+1), 1.0, 12), g('num_inv_laplace_stehfest')(lambda s: 1/(s+1), 1.0), 1e-6))
ck('stehfest sin undetermined', not g('num_inv_laplace_stehfest_checked')(lambda s: 1/(s*s+1), 5.0, 0.0).converged)
chk = g('num_inv_laplace_checked')
r = chk(F2, 0.5, 2.0, 0.0); ck('checked +1 +2', r.converged and close(r.value, ex, 1e-6), r)
r = chk(F2, 0.5, 0.0, 0.0); ck('checked no abscissa never false', not r.converged or close(r.value, ex, 1e-5), r)
S = cF(lambda s: 1/(s*s+1))
for t in (0.1, 1, 2, 5, 8, 10, 20, 30, 100):
    r = chk(S, float(t), 0.0, 0.0); ck('checked sin %g' % t, (not r.converged or close(r.value, math.sin(t), 1e-5)) and (t > 2 or r.converged), (r, math.sin(t))); print('  sin', t, r.converged, r.value)
for nm, F, ref in (('repeated', lambda s: 1/(s*s+1)**2, (math.sin(1)-math.cos(1))/2), ('log', lambda s: cmath.log((s+2)/(s+1)), math.exp(-1)-math.exp(-2)), ('esqrt', lambda s: cmath.exp(-cmath.sqrt(s)), math.exp(-.25)/(2*math.sqrt(math.pi))), ('exp', lambda s: 1/(s+1), math.exp(-1))):
    r = chk(cF(F), 1.0, 0.0, 0.0); ck('checked '+nm, r.converged and close(r.value, ref, 1e-6), (r, ref))
rng = random.Random(7); solved = 0; false = []
for i in range(500):
    a = rng.uniform(-3, 0); w = rng.uniform(0, 14); t = 10**rng.uniform(-1.5, 1.5); amp = 10**rng.uniform(-3, 1)
    F = cF(lambda s: amp*w/((s-a)**2+w*w) + 1/(s-a)); ref = math.exp(a*t)*(amp*math.sin(w*t)+1)
    r = chk(F, t, 0.0, 0.0)
    if r.converged:
        solved += 1
        if not close(r.value, ref, 1e-4*max(1, abs(ref))): false.append((a, w, t, amp, r.value, ref))
ck('random inversion never false', not false, false[:4]); print('random inversions solved', solved, 'of 500, false', len(false))
# inverse z contour
Z = cF(lambda z: 1/(z-0.5))
r = g('num_inv_z_contour_checked')(Z, 3, 1.0, 128, 1e-8); ck('contour invz', r.converged and close(r.value, .25, 1e-10), r)
# differentiation
gd = g('num_grad_guarded')
H = lambda x: 1.0 if x > 0 else (0.0 if x < 0 else .5)
xsin = lambda x: x*math.sin(1/x) if x else 0.0
cases = [('sin', math.sin, 1.0, DS.Smooth, math.cos(1)), ('exp', math.exp, 0.0, DS.Smooth, 1.0), ('x2', lambda x: x*x, 3.0, DS.Smooth, 6.0),
 ('abs', abs, 0.0, DS.CornerNonDiff, None), ('small abs', lambda x: 1e-6*abs(x), 0.0, DS.CornerNonDiff, None), ('1e4x2', lambda x: 1e4*x*x, 0.0, DS.Smooth, 0.0),
 ('1e4x2@1', lambda x: 1e4*x*x, 1.0, DS.Smooth, 2e4), ('x@1e12', lambda x: x, 1e12, DS.Smooth, 1.0), ('1e12+x', lambda x: 1e12+x, 0.0, DS.Indeterminate, None),
 ('cbrt', lambda x: math.copysign(abs(x)**(1/3), x), 0.0, DS.InfiniteSlope, None), ('sqrtabs', lambda x: math.sqrt(abs(x)), 0.0, DS.InfiniteSlope, None),
 ('step', H, 0.0, DS.CuspOrJump, None), ('sign', lambda x: float((x > 0)-(x < 0)), 0.0, DS.CuspOrJump, None), ('xsin', xsin, 0.0, DS.NoLimit, None),
 ('x|x|', lambda x: x*abs(x), 0.0, DS.Smooth, 0.0), ('x^1.5', lambda x: abs(x)**1.5, 0.0, DS.Smooth, 0.0), ('abs@1e-6', abs, 1e-6, DS.Smooth, 1.0),
 ('const', lambda x: 3.0, 0.0, DS.Smooth, 0.0), ('nan', lambda x: nan, 0.0, DS.Undefined, None), ('relu', lambda x: max(x, 0.0), 0.0, DS.CornerNonDiff, None),
 ('log2osc', lambda x: x*math.sin(2*math.pi*math.log2(abs(x))) if x else 0.0, 0.0, DS.NoLimit, None)]
for nm, f, x, want, val in cases:
    r = gd(f, x, 0.0, 0.0, 0.0); ck('diff '+nm, r.status == want and (val is None or close(r.value, val, 1e-5*max(1, abs(val)))), r)
for i in range(300):
    a, b, c, x = (rng.uniform(-3, 3) for _ in range(4))
    f = lambda y: math.sin(a*y)+b*y*y+c*math.exp(y/3); d = a*math.cos(a*x)+2*b*x+c/3*math.exp(x/3)
    r = gd(f, x, 0.0, 0.0, 0.0); ck('diff rnd smooth', r.status == DS.Smooth and close(r.value, d, 1e-5*max(1, abs(d))), (r, d))
    p, q = rng.uniform(-3, 3), rng.uniform(-3, 3)
    if abs(p-q) > .01:
        r = gd(lambda y: (p if y < x else q)*(y-x)+math.sin(y), x, 0.0, 0.0, 0.0); ck('diff rnd kink', r.status == DS.CornerNonDiff, r)
# stdlib math composed functions
r = gd(g('math_sin_f64'), 1.0, 0.0, 0.0, 0.0); ck('diff stdlib sin', r.status == DS.Smooth and close(r.value, math.cos(1), 1e-7), r)
r = gd(g('math_exp_f64'), 2.0, 0.0, 0.0, 0.0); ck('diff stdlib exp', r.status == DS.Smooth and close(r.value, math.exp(2), 1e-6), r)
# limits
lm = g('num_limit_guarded')
x2sin = lambda x: x*x*math.sin(1/x) if x else 0.0
for nm, f, x, want, val in (('sinx/x', lambda x: math.sin(x)/x, 0, LS.Exists, 1.0), ('1-cos', lambda x: (1-math.cos(x))/(x*x), 0, LS.Exists, .5),
 ('1/x2', lambda x: 1/(x*x), 0, LS.DivergesPosInf, None), ('-1/x2', lambda x: -1/(x*x), 0, LS.DivergesNegInf, None), ('ln', lambda x: math.log(abs(x)), 0, LS.DivergesNegInf, None),
 ('1/x', lambda x: 1/x, 0, LS.LeftRightDisagree, None), ('step', H, 0, LS.LeftRightDisagree, None), ('cos1/x', lambda x: math.cos(1/x), 0, LS.Oscillatory, None),
 ('x2', lambda x: x*x, 2, LS.Exists, 4.0), ('expm1', lambda x: math.expm1(x)/x, 0, LS.Exists, 1.0), ('1/ln', lambda x: 1/math.log(abs(x)), 0, LS.Undetermined, None),
 ('1-1/ln', lambda x: 1-1/abs(math.log(abs(x))), 0, LS.Undetermined, None), ('sqrt', lambda x: math.sqrt(abs(x)), 0, LS.Undetermined, None)):
    r = lm(f, float(x), 0.0); ck('lim '+nm, r.status == want and (val is None or close(r.value, val, 1e-4)), r)
lh = g('pipeline_limit_lhopital')
r = lh(lambda x: 1-math.cos(x), lambda x: x*x, 0.0, 0.0, 0.0); ck('lh 1-cos', r.status == LS.Exists and close(r.value, .5, 1e-4), r)
r = lh(x2sin, math.sin, 0.0, 0.0, 0.0); ck('lh x2sin', r.status in (LS.Exists, LS.Undetermined) and (r.status != LS.Exists or abs(r.value) < 1e-4), r)
# series
def ps(term, m):
    a = 0.0; out = VList()
    for k in range(m): a += term(k); out.append(a)
    return out
acc = g('num_series_accelerate')
for m in (20, 30, 40, 60):
    r = acc(ps(lambda k: (-1)**k/(2*k+1), m)); ck('leibniz %d' % m, r.converged and close(r.value, math.pi/4, 1e-9), r)
r = acc(ps(lambda k: (-1)**k/(2*k+1), 12)); ck('leibniz 12 never false', not r.converged or close(r.value, math.pi/4, 1e-8), r)
for m in (6, 12, 30, 80):
    r = acc(ps(lambda k: .5**k, m)); ck('geom %d' % m, r.converged and close(r.value, 2.0, 1e-9), r)
for m in (11, 20, 50):
    for nm, tm, ref in (('2^k', lambda k: 2.0**k, None), ('harm', lambda k: 1/(k+1), None), ('basel', lambda k: 1/(k+1)**2, math.pi**2/6)):
        r = acc(ps(tm, m)); ck('%s %d never false' % (nm, m), not r.converged or (ref is not None and close(r.value, ref, 1e-6)), r)
ck('wynn empty', math.isnan(g('num_series_wynn_eps')(VList())))
r = acc(VList([1.0]*8)); ck('wynn constant', r.converged and r.value == 1.0, r)
# ode
rk = g('num_ode_rk45')
r = rk(lambda t, y: y, 1.0, math.e, 0.0, 1e-8, 100000); ck('rk45 backward', r.converged and close(r.y_final, 1.0, 1e-6), r)
r = rk(lambda t, y: y, 0.0, 1.0, 1.0, 1e-8, 100000); ck('rk45 forward', r.converged and close(r.y_final, math.e, 1e-6), r)
r = rk(lambda t, y: y*y, 0.0, 1.0, 2.0, 1e-8, 20000); ck('rk45 blowup', not r.converged, r)
r = rk(lambda t, y: -1000*(y-math.cos(t)), 0.0, 0.0, 1.0, 1e-8, 100000); ck('rk45 stiff', r.converged and close(r.y_final, 0.541143235709712, 1e-6), r)
ck('rk45 budget', not rk(lambda t, y: y, 0.0, 1.0, 1.0, 1e-8, 3).converged)
r = g('num_ode_rk4')(lambda t, y: y, 0.0, 1.0, 1.0, 100); ck('rk4', r.converged and close(r.y_final, math.e, 1e-8) and r.err_bound < 1e-7, r)
ck('rk4 zero steps', not g('num_ode_rk4')(lambda t, y: y, 0.0, 1.0, 1.0, 0).converged)
for nm in ('num_ode_bdf1', 'num_ode_bdf2'):
    r = g(nm)(lambda t, y: -1000*(y-math.cos(t)), 0.0, 0.0, 1.0, 200); ck(nm, r.converged and close(r.y_final, 0.541143235709712, 5e-3), r)
    ck(nm+' zero', not g(nm)(lambda t, y: y, 0.0, 1.0, 1.0, 0).converged)
f2 = lambda x, y, v: -y
r = g('num_bvp_shooting')(f2, 0.0, 0.0, 1.0, math.sin(1.0), 0.0, 3.0, 1e-9); ck('bvp', r.converged and close(r.y_final, 1.0, 1e-6), r)
ck('bvp no bracket', not g('num_bvp_shooting')(f2, 0.0, 0.0, 1.0, math.sin(1.0), 2.0, 3.0, 1e-9).converged)
u = g('num_pde_heat_cn')(VList([1.0, 0.0, 1.0]), 1.0, 1.0, 0.1, 1); ck('cn 3', close(u[1], .2/1.1, 1e-12), u)
u = g('num_pde_heat_cn')(VList([0, 1, 2, 3, 4.0]), 1.0, 1.0, 0.3, 5); ck('cn linear', all(close(a, b, 1e-12) for a, b in zip(u, range(5))), u)
# quadrature
qa = g('num_quad_adaptive'); qt = g('num_quad_tanh_sinh')
r = qa(lambda x: math.exp(-1e4*(x-.3)**2), 0.0, 1.0, 1e-10, 14); ck('narrow peak', r.converged and close(r.value, 0.017724538509055, 1e-9), r)
r = qt(lambda x: 1/math.sqrt(x), 0.0, 1.0, 60, 0.0625); ck('x^-1/2', r.converged and close(r.value, 2.0, 1e-8), r)
r = qt(math.log, 0.0, 1.0, 60, 0.0625); ck('ln', r.converged and close(r.value, -1.0, 1e-8), r)
r = qt(lambda x: 1/x, 0.0, 1.0, 60, 0.0625); ck('1/x divergent', not r.converged, r)
r = qt(lambda x: x**-0.99, 0.0, 1.0, 60, 0.0625); ck('x^-.99 never false', not r.converged or close(r.value, 100, 1e-5), r)
r = qa(lambda x: 1/x if x else 0.0, -1.0, 2.0, 1e-10, 14); ck('1/x interior never converged', not r.converged, r)
for w in (1e-5, 1e-3, 5.0):
    r = g('num_quad_filon_cos')(lambda x: 1.0, 0.0, 1.0, w, 100); ck('filon cos %g' % w, close(r, math.sin(w)/w, 1e-9), r)
    r = g('num_quad_filon_sin')(lambda x: 1.0, 0.0, 1.0, w, 100); ck('filon sin %g' % w, close(r, (1-math.cos(w))/w, 1e-9), r)
# algebra / discrete
ck('lu singular', len(g('num_mat_lu_solve')(L(1.0, 2.0, 2.0, 4.0), L(1.0, 1.0), 2)) == 0)
r = g('num_mat_lu_solve')(L(2.0, 1.0, 1.0, 2.0), L(3.0, 3.0), 2); ck('lu', close(r[0], 1, 1e-12) and close(r[1], 1, 1e-12), r)
ck('cg indefinite', len(g('num_mat_cg')(L(1.0, 0.0, 0.0, -1.0), L(1.0, 1.0), 2, 1e-10, 50)) == 0)
r = g('num_mat_cg')(L(2.0, 1.0, 1.0, 2.0), L(3.0, 3.0), 2, 1e-10, 50); ck('cg', len(r) == 2 and close(r[0], 1, 1e-8), r)
r = g('num_eigen_jacobi_sym')(L(2.0, 1.0, 1.0, 2.0), 2, 50); ck('jacobi', len(r) == 2 and close(min(r), 1, 1e-10) and close(max(r), 3, 1e-10), r)
m = 2**64-59
ck('modmul', g('disc_mod_mul')(m-1, m-1, m) == 1)
ck('prime', g('disc_is_prime_mr')(m) and not g('disc_is_prime_mr')(3825123056546413051) and not g('disc_is_prime_mr')(561))
ck('pollard 1', g('disc_pollard_rho')(1) == 1)
ck('tonelli composite', g('disc_tonelli_shanks')(4, 15) == -1)
r = g('disc_tonelli_shanks')(10, 13); ck('tonelli', r*r % 13 == 10, r)
fib = VList([0.0, 1.0, 1.0, 2.0, 3.0, 5.0, 8.0, 13.0])
r = g('pipeline_discrete_recurrence')(fib, 20); ck('recurrence', close(r, 6765, 1e-6), r)
ck('recurrence short', math.isnan(g('pipeline_discrete_recurrence')(VList([1.0, 5.0, 2.0]), 9)))
ck('fft non pow2', len(g('num_fft_radix2')(VList([C(re=1.0, im=0.0)]*3))) == 0)
x = VList([C(re=float(i), im=0.0) for i in range(5)]); a = g('num_fft_bluestein')(x); b = g('num_dft')(x); ck('bluestein', all(close(p.re, q.re, 1e-9) and close(p.im, q.im, 1e-9) for p, q in zip(a, b)))
ck('fwht/haar sizes', len(g('num_fwht')(L(1.0, 2.0, 3.0))) == 0 and len(g('num_dwt_haar')(L(1.0, 2.0, 3.0))) == 0)
# routes and memo
rq = g('request_default'); RK = g('RequestKind')
def req(kind, x, tol=0.0):
    r = rq(vt2py.VStr('q'), x); r.req_kind = kind; r.tol = tol; return r
r = g('route_grad')(req(RK.Numeric, 1.0), VList(), VList([math.sin])); ck('route grad', r.status == PS.SolvedNumeric and r.stamp == QS.FallbackNumeric and close(r.value, math.cos(1), 1e-6), r)
ck('route grad kink', g('route_grad')(req(RK.Numeric, 0.0), VList(), VList([abs])).status == PS.Undetermined)
ck('route grad wrong kind', g('route_grad')(req(RK.Exact, 1.0), VList(), VList([math.sin])).status == PS.Unsupported)
r = g('route_integral')(req(RK.Numeric, 0.0, 1e-10), L(0.0, 1.0), VList([lambda x: 1/math.sqrt(x)])); ck('route integral', close(r.value, 2.0, 1e-8), r)
r = g('route_limit')(req(RK.Limit, 0.0), VList(), VList([lambda x: 1-math.cos(x), lambda x: x*x])); ck('route limit', close(r.value, .5, 1e-4), r)
r = g('route_series')(req(RK.Series, 0.0), L(30.0), VList([lambda k: (-1)**int(k)/(2*k+1)])); ck('route series', close(r.value, math.pi/4, 1e-9), r)
r = g('route_inv_laplace')(req(RK.Inverse, 0.5), L(1.0, 1.0, 1.0, 2.0), VList()); ck('route invl', close(r.value, ex, 1e-9), r)
r = g('route_inv_z')(req(RK.Inverse, 3.0), L(1.0, 1.0, 2.0), VList()); ck('route invz', close(r.value, 4.0, 1e-12), r)
ck('route bad packing', g('route_inv_z')(req(RK.Inverse, 3.0), L(9.0, 1.0, 2.0), VList()).status == PS.Unsupported)
sig = g('eng_request_sig')
a = sig(req(RK.Exact, 1.0), VList()); ck('sig point', a != sig(req(RK.Exact, 2.0), VList())); ck('sig param', a != sig(req(RK.Exact, 1.0), L(1.0))); ck('sig same', a == sig(req(RK.Exact, 1.0), VList()))
M = g('MemoCache').new(64); p = g('plan_empty')(0); p.value = 7.0
M.put(5, a, vt2py.VStr('x'), p)
ck('memo hit', isinstance(M.get(5, a, vt2py.VStr('x')), vt2py.Some)); ck('memo miss sig', M.get(5, a+1, vt2py.VStr('x')) is None); ck('memo miss norm', M.get(5, a, vt2py.VStr('y')) is None)
ck('placeholder', g('eng_is_placeholder_text')(vt2py.VStr('d/dx[curl_curl_f(x)]')) and not g('eng_is_placeholder_text')(vt2py.VStr('2*x')))
ab = g('num_poly_roots_aberth')
r = ab(L(-6.0, 11.0, -6.0, 1.0), 80); ck('aberth cubic', len(r) == 3 and close(sum(z.re for z in r), 6.0, 1e-8), r)
ck('aberth unconverged', len(ab(L(-6.0, 11.0, -6.0, 1.0), 0)) == 0)
r = ab(L(1.0, -2.0, 1.0), 200); ck('aberth double root', len(r) in (0, 2) and all(abs(z.re-1) < 1e-3 for z in r), r)
r = ab(L(1.0, 0.0, 1.0), 80); ck('aberth imaginary pair', len(r) == 2 and all(close(abs(z.im), 1, 1e-8) for z in r), r)
print('kernel checks', n, 'failed', len(bad))
for b in bad[:40]: print(b)
sys.exit(1 if bad else 0)
