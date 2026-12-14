#!/usr/bin/env python3
"""writes vetra/std/math/scalar/tables.vtra: every constant of the scalar math library as the bit pattern of a double.
Run it from anywhere:  python3 -B generate_tables.py [output file]   (needs nothing but the standard library)"""
import math, os, struct, sys
from decimal import Decimal as D
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import reference as ref
from constants import dd_of, parts, LN2, LN10, PI

def bits(x): return '0x%016X' % struct.unpack('<Q', struct.pack('<d', x))[0]
out = []
def table(name, values, note):
    out.append('# ' + note)
    out.append('$const: $arr[uint64, %d] %s <- [' % (len(values), name))
    for i in range(0, len(values), 4):
        out.append('    ' + ', '.join(bits(v) for v in values[i:i + 4]) + (',' if i + 4 < len(values) else ''))
    out.append('];')

EXP_N = 64
LOG_N = 128
ATAN_N = 32
table('EXP_REDUCTION', parts(LN2 / EXP_N, 36, 3) + [EXP_N / math.log(2)], 'ln(2)/64 in three parts (k times a part is exact for |k| < 2^17), then 64/ln(2)')
exp_pairs = [dd_of(D(2) ** (D(j) / EXP_N)) for j in range(EXP_N)]
table('EXP_TABLE_HIGH', [p[0] for p in exp_pairs], '2^(j/64), high part')
table('EXP_TABLE_LOW', [p[1] for p in exp_pairs], '2^(j/64), low part')
taylor = [dd_of(D(1) / D(math.factorial(n))) for n in range(13)]
table('EXP_TAYLOR_HIGH', [p[0] for p in taylor], '1/n! for n = 0 to 12, high part')
table('EXP_TAYLOR_LOW', [p[1] for p in taylor], '1/n! for n = 0 to 12, low part')
log_pairs = [dd_of((D(1) + D(j) / LOG_N).ln()) for j in range(LOG_N + 1)]
table('LOG_TABLE_HIGH', [p[0] for p in log_pairs], 'ln(1 + j/128), high part')
table('LOG_TABLE_LOW', [p[1] for p in log_pairs], 'ln(1 + j/128), low part')
table('LOG_SERIES', [1 / 3, 1 / 5, 1 / 7, 1 / 9, 1 / 11], 'the series of atanh: 1/3, 1/5, 1/7, 1/9, 1/11')
table('LN2_PAIR', list(dd_of(LN2)), 'ln(2) as a double double')
table('LN10_PAIR', list(dd_of(LN10)), 'ln(10) as a double double')
table('INV_LN2_PAIR', list(dd_of(1 / LN2)), '1/ln(2) as a double double')
table('INV_LN10_PAIR', list(dd_of(1 / LN10)), '1/ln(10) as a double double')
table('PI_PAIR', list(dd_of(PI)), 'pi as a double double')
table('HALF_PI_PAIR', list(dd_of(PI / 2)), 'pi/2 as a double double')
table('HALF_PI_PARTS', parts(PI / 2, 33, 5) + [2 / math.pi], 'pi/2 in five parts of 33 bits (k times a part is exact for |k| < 2^19), then 2/pi')
table('SIN_COEFFICIENT', [(-1) ** n / math.factorial(2 * n + 1) for n in range(1, 11)], 'sin: the coefficients of r^3, r^5, ... r^21')
table('COS_COEFFICIENT', [(-1) ** n / math.factorial(2 * n) for n in range(2, 12)], 'cos: the coefficients of r^4, r^6, ... r^22')
table('SIN_LEADING_PAIR', list(dd_of(D(-1) / 6)), '-1/6 as a double double')
table('COS_LEADING_PAIR', list(dd_of(D(1) / 24)), '1/24 as a double double')
atan_pairs = [dd_of(ref.atan_(D(j) / ATAN_N)) if j else (0.0, 0.0) for j in range(ATAN_N + 1)]
table('ATAN_TABLE_HIGH', [p[0] for p in atan_pairs], 'atan(j/32), high part')
table('ATAN_TABLE_LOW', [p[1] for p in atan_pairs], 'atan(j/32), low part')
table('ATAN_COEFFICIENT', [(-1) ** n / (2 * n + 1) for n in range(1, 12)], 'atan: -1/3, 1/5, -1/7, ... for u^3, u^5, ...')
def pi_digits(digits=600):
    # Machin: pi = 16 atan(1/5) - 4 atan(1/239), with integers
    scale = 10 ** digits
    def arctan_inverse(n):
        total = term = scale // n; k = 1; n2 = n * n
        while term:
            term //= n2; k += 2
            total += (-term // k) if (k // 2) % 2 else term // k
        return total
    return D(16 * arctan_inverse(5) - 4 * arctan_inverse(239)) / D(scale)
from decimal import getcontext
getcontext().prec = 700
WORDS = 24
whole = int((D(2) / pi_digits()) * (D(2) ** (64 * WORDS)))
out.append('# 2/pi as %d words of 64 bits, the most significant first (the fraction 2/pi = 0.w0 w1 w2 ...), for the reduction of a large argument' % WORDS)
out.append('$const: $arr[uint64, %d] TWO_OVER_PI <- [' % WORDS)
for i in range(0, WORDS, 2):
    out.append('    ' + ', '.join('0x%016X' % ((whole >> (64 * (WORDS - 1 - w))) & (2 ** 64 - 1)) for w in (i, i + 1)) + (',' if i + 2 < WORDS else ''))
out.append('];')
header = '''# [$sync]: [$all]
$lang: 6;
# The constants of the scalar math library. Every value is the bit pattern of a double (a table of a pair holds the high parts in one table and the low parts in another), so that
# no decimal text is ever read back inexactly. This file is written by tests/vdk/std/math/generate_tables.py; do not edit it by hand.
'''
dest = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', '..', 'vetra', 'std', 'math', 'scalar', 'tables.vtra')
os.makedirs(os.path.dirname(dest), exist_ok=True)
open(dest, 'w').write(header + '\n'.join(out) + '\n')
print('wrote', os.path.normpath(dest), len(out), 'lines')
