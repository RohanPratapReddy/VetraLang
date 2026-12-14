# high precision reference values (Decimal, 70 digits) and the ulp error of a double result
import math, struct
from decimal import Decimal as D, getcontext
getcontext().prec = 80
def bits(x): return struct.unpack('<Q', struct.pack('<d', x))[0]
def frombits(b): return struct.unpack('<d', struct.pack('<Q', b))[0]
def dec(x): return D(x)            # exact
PI = D('3.14159265358979323846264338327950288419716939937510582097494459230781640628620899862803482534211706798')
def dpi(): return PI
def exp_(x): return dec(x).exp()
def ln_(x): return dec(x).ln()
def log2_(x): return ln_(x) / D(2).ln()
def log10_(x): return dec(x).log10()
def reduce2(x):                       # x mod 2pi into [-pi, pi]
    t = dec(x) / (2*PI); n = (t + D('0.5')).to_integral_value(rounding='ROUND_FLOOR'); return dec(x) - n*2*PI
def sin_(x):
    r = reduce2(x); term = r; s = r; n = 1
    while abs(term) > D(10)**-78:
        term = -term*r*r/((2*n)*(2*n+1)); s += term; n += 1
    return s
def cos_(x):
    r = reduce2(x); term = D(1); s = D(1); n = 1
    while abs(term) > D(10)**-78:
        term = -term*r*r/((2*n-1)*(2*n)); s += term; n += 1
    return s
def atan_(x):
    x = dec(x)
    if x < 0: return -atan_(-x)
    if x > 1: return PI/2 - atan_(1/x)
    # halve the argument until small: atan(x) = 2 atan(x / (1 + sqrt(1+x^2)))
    k = 0
    while x > D('0.01'): x = x/(1+(1+x*x).sqrt()); k += 1
    s = x; term = x; n = 1
    while abs(term) > D(10)**-78:
        term = -term*x*x; s += term/(2*n+1); n += 1
    return s * (2**k)
def ulp_error(got, exact):
    """error of the double `got` in units of the spacing of the binade of the exact result"""
    if exact == 0: return 0.0 if got == 0 else float('inf')
    m, e = math.frexp(float(exact)); e -= 1   # exact is in [2^e, 2^(e+1)); float(exact) may round up, fix:
    ex = abs(exact)
    # find e with 2^e <= |exact| < 2^(e+1)
    e = math.frexp(float(ex))[1] - 1
    while D(2)**e > ex: e -= 1
    while D(2)**(e+1) <= ex: e += 1
    q = max(e - 52, -1074)
    return float(abs(dec(got) - exact) / (D(2)**q))
