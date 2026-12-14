# constants of the library, computed with Decimal and cut into doubles
import math, struct
from decimal import Decimal as D, getcontext
getcontext().prec = 120
import reference as ref
def dbl(d):
    return float(d)
def dd_of(d):
    hi = float(d); lo = float(d - D(hi)); return (hi, lo)
def cut(d, bits):
    """the number d as a double that keeps only `bits` significant bits (the rest left for the next part)"""
    f = float(d)
    if f == 0: return 0.0
    m, e = math.frexp(f)
    scale = 2.0**(bits)
    return math.ldexp(round(m * scale) / scale, e)
def parts(d, bits, count):
    out = []; rest = d
    for i in range(count):
        c = cut(rest, bits) if i < count - 1 else float(rest)
        out.append(c); rest = rest - D(c)
    return out
LN2 = D(2).ln(); LN10 = D(10).ln(); PI = ref.PI
