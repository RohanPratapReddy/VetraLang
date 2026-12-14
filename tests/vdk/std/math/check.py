#!/usr/bin/env python3
"""reads the records that accuracy_check writes (stdin, 32 bytes each) and prints the largest error in units in the last place of each function
usage: python3 -B check.py < records        exit 0 when every function is below one unit"""
import math, os, struct, sys
from decimal import Decimal as D, getcontext
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import reference as ref
getcontext().prec = 80
LN2 = D(2).ln(); LN10 = D(10).ln()
NAMES = ['exp', 'exp_base_two', 'exp_base_ten', 'exp_minus_one', 'log', 'log_base_two', 'log_base_ten', 'log_one_plus', 'sin', 'cos', 'tan', 'atan', 'asin', 'acos', 'sinh', 'cosh', 'tanh', 'asinh', 'acosh', 'atanh', 'atan2', 'pow']
PI = ref.PI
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
    if i == 21:
        return (D(yv) * d.ln()).exp()
data = sys.stdin.buffer.read()
worst = {}; count = {}; bad = 0
for off in range(0, len(data) - 31, 32):
    i, xb, ysb, yb = struct.unpack_from('<QQQQ', data, off)
    x = ref.frombits(xb); ys = ref.frombits(ysb); y = ref.frombits(yb)
    if math.isnan(x): continue
    want = exact(i, x, ys)
    if want == 0 or abs(want) > D('1.7976931348623157e308') * 2 or abs(want) < D('4.9e-324') / 4:
        continue
    if math.isinf(y) or math.isnan(y): bad += 1; print('not finite', NAMES[i], x, y); continue
    e = ref.ulp_error(y, want)
    count[i] = count.get(i, 0) + 1
    if e > worst.get(i, (0, 0))[0]: worst[i] = (e, x)
ok = True
for i in sorted(worst):
    e, x = worst[i]
    flag = 'ok  ' if e < 1.0 else 'FAIL'
    if e >= 1.0: ok = False
    print('%s %-14s %5d samples, largest error %.4f units in the last place (at %r)' % (flag, NAMES[i], count[i], e, x))
sys.exit(0 if ok and bad == 0 else 1)
