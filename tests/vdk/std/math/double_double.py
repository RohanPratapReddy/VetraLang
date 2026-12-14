# double-double arithmetic from + - * / only (no fused multiply add)
import math
SPLIT = 134217729.0
def two_sum(a, b):
    s = a + b; bb = s - a; return s, (a - (s - bb)) + (b - bb)
def quick_two_sum(a, b):
    s = a + b; return s, b - (s - a)
def split(a):
    t = SPLIT * a; hi = t - (t - a); return hi, a - hi
def two_prod(a, b):
    p = a * b; ah, al = split(a); bh, bl = split(b)
    return p, ((ah * bh - p) + ah * bl + al * bh) + al * bl
def dd_add(a, b):
    s, e = two_sum(a[0], b[0]); t, f = two_sum(a[1], b[1])
    e += t; s, e = quick_two_sum(s, e); e += f; return quick_two_sum(s, e)
def dd_add_d(a, b):
    s, e = two_sum(a[0], b); e += a[1]; return quick_two_sum(s, e)
def dd_neg(a): return (-a[0], -a[1])
def dd_mul(a, b):
    p, e = two_prod(a[0], b[0]); e += a[0] * b[1] + a[1] * b[0]; return quick_two_sum(p, e)
def dd_mul_d(a, b):
    p, e = two_prod(a[0], b); e += a[1] * b; return quick_two_sum(p, e)
def dd_div(a, b):
    q1 = a[0] / b[0]; r = dd_add(a, dd_neg(dd_mul_d(b, q1)))
    q2 = r[0] / b[0]; r = dd_add(r, dd_neg(dd_mul_d(b, q2)))
    q3 = r[0] / b[0]; s, e = quick_two_sum(q1, q2); return dd_add_d((s, e), q3)
def dd_sqrt(a):
    if a[0] <= 0: return (0.0, 0.0)
    x = math.sqrt(a[0]); r = dd_add(a, dd_neg(two_prod(x, x))); return quick_two_sum(x, r[0] / (2 * x))
