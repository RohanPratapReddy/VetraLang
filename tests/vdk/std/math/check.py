#!/usr/bin/env python3
"""reads the records that accuracy_check writes (stdin, 32 bytes each) and prints the largest error in units in the last place of each function
usage: python3 -B check.py < records        exit 0 when every function is below one unit"""
import math, os, struct, sys
from decimal import Decimal as D, getcontext
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import reference as ref
getcontext().prec = 80
LN2 = D(2).ln(); LN10 = D(10).ln()
NAMES = ['exp', 'exp_base_two', 'exp_base_ten', 'exp_minus_one', 'log', 'log_base_two', 'log_base_ten', 'log_one_plus', 'sin', 'cos', 'tan', 'atan', 'asin', 'acos', 'sinh', 'cosh', 'tanh', 'asinh', 'acosh', 'atanh', 'atan2', 'pow', 'sin_large', 'cos_large', 'tan_large', 'fmod', 'remainder', 'hypot', 'ldexp', 'trunc', 'floor', 'ceil', 'round']
PI = ref.PI
def pi_digits(digits=600):
    scale = 10 ** digits
    def arctan_inverse(n):
        total = term = scale // n; k = 1; n2 = n * n
        while term:
            term //= n2; k += 2
            total += (-term // k) if (k // 2) % 2 else term // k
        return total
    return D(16 * arctan_inverse(5) - 4 * arctan_inverse(239)) / D(scale)
PI_BIG = None
def sin_cos_big(x):
    # the sine and the cosine of a large argument: reduced with 600 digits of pi
    global PI_BIG
    if PI_BIG is None:
        getcontext().prec = 700; PI_BIG = pi_digits(); getcontext().prec = 80
    getcontext().prec = 700
    d = D(x); n = (d / (PI_BIG / 2)).to_integral_value(rounding='ROUND_FLOOR')
    r = d - n * (PI_BIG / 2)
    getcontext().prec = 80
    q = int(n) % 4
    s = r; term = r; k = 1
    while abs(term) > D(10) ** -78 and k < 200:
        term = -term * r * r / ((2 * k) * (2 * k + 1)); s += term; k += 1
    c = D(1); term = D(1); k = 1
    while abs(term) > D(10) ** -78 and k < 200:
        term = -term * r * r / ((2 * k - 1) * (2 * k)); c += term; k += 1
    return [(s, c), (c, -s), (-s, -c), (-c, s)][q]
def exact(i, x, yv=0.0):
    d = D(x)
    if i == 0: return d.exp()
    if i == 1: return (d * LN2).exp()
    if i == 2: return (d * LN10).exp()
    if i == 3: return d.exp() - 1
    if i == 4: return d.ln()
    if i == 5: return d.ln() / LN2
    if i == 6: return d.log10()
    if i == 7: return (1 + d).ln()
    if i == 8: return ref.sin_(x)
    if i == 9: return ref.cos_(x)
    if i == 10: return ref.sin_(x) / ref.cos_(x)
    if i == 11: return ref.atan_(x)
    if i == 12: return PI / 2 if d == 1 else (-PI / 2 if d == -1 else ref.atan_(d / (1 - d * d).sqrt()))
    if i == 13: return PI / 2 - (PI / 2 if d == 1 else (-PI / 2 if d == -1 else ref.atan_(d / (1 - d * d).sqrt())))
    if i == 14: return (d.exp() - (-d).exp()) / 2
    if i == 15: return (d.exp() + (-d).exp()) / 2
    if i == 16: return (d.exp() - (-d).exp()) / (d.exp() + (-d).exp())
    if i == 17: return (d + (d * d + 1).sqrt()).ln() if x >= 0 else -((-d + (d * d + 1).sqrt()).ln())
    if i == 18: return (d + (d * d - 1).sqrt()).ln()
    if i == 19: return ((1 + d) / (1 - d)).ln() / 2
    if i == 20:
        # atan2(first input, second input): the first is the y coordinate
        y_, x_ = d, D(yv)
        a = ref.atan_(y_ / x_) if x_ != 0 else (PI / 2 if y_ > 0 else -PI / 2)
        if x_ < 0: a = a + PI if y_ >= 0 else a - PI
        return a
    if i == 22: return sin_cos_big(x)[0]
    if i == 23: return sin_cos_big(x)[1]
    if i == 24: s_, c_ = sin_cos_big(x); return s_ / c_
    if i == 21:
        return (D(yv) * d.ln()).exp()
def ldexp_safe(x, n):
    try: return math.ldexp(x, n)
    except OverflowError: return math.copysign(math.inf, x)
EXACT = {25: lambda x, y: math.fmod(x, y), 26: lambda x, y: math.remainder(x, y), 28: lambda x, y: ldexp_safe(x, int(y)), 29: lambda x, y: float(math.trunc(x)),
         30: lambda x, y: float(math.floor(x)), 31: lambda x, y: float(math.ceil(x)), 32: lambda x, y: float(math.floor(abs(x) + 0.5)) * (1 if x >= 0 else -1) if abs(x) < 2 ** 52 else x}
data = sys.stdin.buffer.read()
worst = {}; count = {}; bad = 0
for off in range(0, len(data) - 31, 32):
    i, xb, ysb, yb = struct.unpack_from('<QQQQ', data, off)
    x = ref.frombits(xb); ys = ref.frombits(ysb); y = ref.frombits(yb)
    if math.isnan(x): continue
    if i in EXACT:
        w_ = EXACT[i](x, ys)
        count[i] = count.get(i, 0) + 1
        if w_ != y and not (w_ == 0 and y == 0):
            worst[i] = (1000.0, x); print('differs', NAMES[i], x, ys, 'got', y, 'want', w_)
        continue
    if i == 27:
        want = (D(x) * D(x) + D(ys) * D(ys)).sqrt()
        if want >= D(2) ** 1024:
            if not math.isinf(y): print('differs hypot overflow', x, ys, y); worst[i] = (1000.0, x)
            continue
        e = ref.ulp_error(y, want); count[i] = count.get(i, 0) + 1
        if e > worst.get(i, (0, 0))[0]: worst[i] = (e, x)
        continue
    want = exact(i, x, ys)
    if want == 0 or abs(want) > D('1.7976931348623157e308') * 2 or abs(want) < D('4.9e-324') / 4:
        continue
    if math.isinf(y) or math.isnan(y): bad += 1; print('not finite', NAMES[i], x, y); continue
    e = ref.ulp_error(y, want)
    count[i] = count.get(i, 0) + 1
    if e > worst.get(i, (0, 0))[0]: worst[i] = (e, x)
ok = True
for i in count: worst.setdefault(i, (0.0, 0.0))
for i in sorted(worst):
    e, x = worst[i]
    flag = 'ok  ' if e < 1.0 else 'FAIL'
    if e >= 1.0: ok = False
    print('%s %-14s %5d samples, largest error %.4f units in the last place (at %r)' % (flag, NAMES[i], count[i], e, x))
sys.exit(0 if ok and bad == 0 else 1)
