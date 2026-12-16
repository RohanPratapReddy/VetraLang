#!/usr/bin/env python3
"""Writes catalog_test.vtra: _base/math/special/catalog_functions against brute-force and series definitions in CPython."""
import cmath, itertools, math, os
from functools import lru_cache

CASES = []
def case(expr, want, tol=1e-9): CASES.append((expr, float(want), tol))
f = lambda v: repr(float(v)) if "e" not in repr(float(v)) else "%.30f" % v
lit = lambda v: "(0.0 - %s)" % f(-v) if v < 0 else f(v)
call = lambda name, *a: "cat_%s(%s)" % (name, ", ".join(map(lit, a)))

X = [-1.7, -0.4, 0.3, 0.9, 2.2]
for x in X:
    for n in range(9):
        T = sum((-1) ** k * math.factorial(n - k - 1) / math.factorial(k) / math.factorial(n - 2 * k) * (2 * x) ** (n - 2 * k) for k in range(n // 2 + 1)) * n / 2 if n else 1
        U = sum((-1) ** k * math.comb(n - k, k) * (2 * x) ** (n - 2 * k) for k in range(n // 2 + 1))
        case(call("t%d" % n, x), T); case(call("u%d" % n, x), U)
    for n in range(7):
        case(call("p%d" % n, x), sum((-1) ** k * math.comb(n, k) * math.comb(2 * n - 2 * k, n) * x ** (n - 2 * k) for k in range(n // 2 + 1)) / 2 ** n)
B = {2: lambda x: x*x - x + 1/6, 3: lambda x: x**3 - 1.5*x*x + 0.5*x, 4: lambda x: x**4 - 2*x**3 + x*x - 1/30,
     8: lambda x: x**8 - 4*x**7 + 14/3*x**6 - 7/3*x**4 + 2/3*x**2 - 1/30}
E = {1: lambda x: x - 0.5, 2: lambda x: x*x - x, 3: lambda x: x**3 - 1.5*x*x + 0.25, 5: lambda x: x**5 - 2.5*x**4 + 2.5*x*x - 0.5}
for x in X:
    for n, g in B.items(): case(call("b%d" % n, x), g(x))
    for n, g in E.items(): case(call("e%d" % n, x), g(x))
    for n in range(1, 31):
        v = 1
        for k in range(1, n + 1):
            if math.gcd(k, n) == 1: v *= x - cmath.exp(2j * math.pi * k / n)
        case(call("phi%d" % n, x), v.real if isinstance(v, complex) else v, 1e-7)

perms = {n: list(itertools.permutations(range(n))) for n in range(1, 8)}
def cycles(p):
    seen, c = set(), 0
    for i in range(len(p)):
        if i not in seen:
            c += 1
            while i not in seen: seen.add(i); i = p[i]
    return c
def setparts(n):
    if n == 0: yield []; return
    for p in setparts(n - 1):
        for i in range(len(p)): yield p[:i] + [p[i] + [n]] + p[i + 1:]
        yield p + [[n]]
def parts(n, mx=None):
    mx = n if mx is None else mx
    if n == 0: yield []; return
    for a in range(min(n, mx), 0, -1):
        for r in parts(n - a, a): yield [a] + r
for n in range(1, 8):
    for k in range(0, n + 1):
        case(call("stirling2", n, k), sum(len(p) == k for p in setparts(n)))
        case(call("stirling1", n, k), sum(cycles(p) == k for p in perms[n]))
        case(call("eulerian", n, k), sum(sum(p[i] > p[i + 1] for i in range(n - 1)) == k for p in perms[n]))
        case(call("rencontres", n, k), sum(sum(p[i] == i for i in range(n)) == k for p in perms[n]))
        case(call("partitions_parts", n + 4, k), sum(len(p) == k for p in parts(n + 4)))
        case(call("lah", n, k), sum(math.prod(math.factorial(len(b)) for b in p) for p in setparts(n) if len(p) == k))
        if k: case(call("narayana", n, k), math.comb(n, k) * math.comb(n, k - 1) // n)
        paths = sum(1 for s in itertools.combinations(range(n + k), k)
                    if all(sum(1 if i not in s else -1 for i in range(j)) >= 0 for j in range(n + k + 1)))
        case(call("ballot", n, k), paths)
@lru_cache(None)
def dl(m, n): return 1 if not m or not n else dl(m - 1, n) + dl(m, n - 1) + dl(m - 1, n - 1)
for m, n in [(0, 3), (3, 3), (5, 2), (8, 8)]: case(call("delannoy", m, n), dl(m, n))
for n in range(1, 8):
    for k in (1, 2, 3):
        words = list(itertools.product(range(k), repeat=n))
        rot = lambda w: [w[i:] + w[:i] for i in range(n)]
        case(call("necklaces", n, k), len({min(rot(w)) for w in words}))
        case(call("bracelets", n, k), len({min(rot(w) + rot(w[::-1])) for w in words}))
    for r in range(1, n + 1):
        case(call("turan_edges", n, r), sum(i % r != j % r for i, j in itertools.combinations(range(n), 2)))

primes = [p for p in range(2, 3000) if all(p % d for d in range(2, int(p ** 0.5) + 1))]
for n in list(range(1, 60)) + [97, 360, 561, 1024, 2520]:
    units = [a for a in range(1, n + 1) if math.gcd(a, n) == 1]
    lam = next(k for k in range(1, n + 1) if all(pow(a, k, n) == 1 % n for a in units))
    case(call("carmichael", n), lam)
    m, c = n, 0
    for p in primes:
        while m % p == 0: m //= p; c += 1
    case(call("liouville", n), (-1) ** c)
for n in list(range(0, 40)) + [325, 1105]:
    r = math.isqrt(n)
    case(call("squares2", n), sum(a * a + b * b == n for a in range(-r, r + 1) for b in range(-r, r + 1)))
for n in range(0, 25):
    r = math.isqrt(n)
    case(call("squares4", n), sum(sum(v * v for v in q) == n for q in itertools.product(range(-r, r + 1), repeat=4)))
for x in (1, 10, 100, 1000, 12345):
    case(call("divisor_summatory", x), sum(x // k for k in range(1, x + 1)))
    case(call("squarefree_count", x), sum(all(m % (p * p) for p in primes if p * p <= m) for m in range(1, x + 1)))
    case(call("twin_primes", x), sum(1 for p in range(3, x - 1) if all(p % d for d in range(2, math.isqrt(p) + 1)) and all((p + 2) % d for d in range(2, math.isqrt(p + 2) + 1))))
    case(call("chebyshev_theta", x), sum(math.log(p) for p in range(2, x + 1) if all(p % d for d in range(2, math.isqrt(p) + 1))), 1e-7)
for n in range(0, 40):
    case(call("partitions_distinct", n), sum(len(set(p)) == len(p) for p in parts(n)))
for n in range(1, 40):
    case(call("valuation2", n), (n & -n).bit_length() - 1)
for n in range(0, 12): case(call("apery2", n), sum(math.comb(n, k) ** 2 * math.comb(n + k, k) for k in range(n + 1)))
for m in range(1, 60):
    a, b, i = 0, 1 % m, 0
    while True:
        a, b, i = b, (a + b) % m, i + 1
        if (a, b) == (0, 1 % m): break
    case(call("pisano", m), i)
# r_3(n), OEIS A003002
R3 = [0, 1, 2, 2, 3, 4, 4, 4, 4, 5, 5, 6, 6, 7, 8, 8, 8, 8, 8, 8, 9, 9, 9, 9, 10, 10, 11, 11, 11, 11, 12, 12, 13, 13, 13, 13, 14, 14, 14, 14, 15, 16]
for n, v in enumerate(R3): case(call("roth", n), v)
# Ramanujan tau, the sum theta series and the eta-type products
for q in (0.01, 0.3, -0.4, 0.7):
    tau = [1, -24, 252, -1472, 4830, -6048, -16744, 84480, -113643, -115920]
    if abs(q) <= 0.01: case(call("ramanujan_delta", q), sum(t * q ** (i + 1) for i, t in enumerate(tau)), 1e-12)
    case(call("theta3", q), 1 + 2 * sum(q ** (n * n) for n in range(1, 60)))
    case(call("theta4", q), 1 + 2 * sum((-q) ** (n * n) for n in range(1, 60)))
    if q > 0:
        case(call("theta2", q), 2 * sum(q ** ((n + 0.5) ** 2) for n in range(60)))
        cf = 0.0
        for n in range(200, 0, -1): cf = q ** n / (1 + cf)
        case(call("rogers_ramanujan", q), q ** 0.2 / (1 + cf))
        case(call("theta3", q) + " * 0.0 + cat_theta3(%s) - cat_theta4(%s)" % (lit(q), lit(q)), 4 * sum(q ** ((2 * n + 1) ** 2) for n in range(30)))
for x in (-0.3678, -0.25, -0.1, 0.0, 0.5, 1.0, math.e, 10.0, 1e6):
    lo, hi = -1.0, 20.0
    for _ in range(200):
        w = (lo + hi) / 2
        lo, hi = (w, hi) if w * math.exp(w) < x else (lo, w)
    case(call("lambert_w0", x), w, 1e-8)
case(call("hurwitz_zeta", 2, 1), math.pi ** 2 / 6, 1e-12)
case(call("hurwitz_zeta", 4, 1), math.pi ** 4 / 90, 1e-12)
case(call("hurwitz_zeta", 2, 0.5), math.pi ** 2 / 2, 1e-12)
for s, a in ((3.5, 2.25), (1.5, 0.7), (7.0, 3.0)):
    N = 2000
    case(call("hurwitz_zeta", s, a), sum((k + a) ** -s for k in range(N)) + (N + a) ** (1 - s) / (s - 1) + 0.5 * (N + a) ** -s + s / 12 * (N + a) ** (-s - 1))
case(call("riemann_r", 1000.0), 168.3594462811673, 1e-7)
def simpson(g, b, n=40000):
    h = b / n
    return h / 3 * (g(0) + g(b) + sum((4 if i % 2 else 2) * g(i * h) for i in range(1, n)))
for x in (-1.3, 0.2, 1.0, 2.4, 2.6, 4.0, 7.5):
    case(call("fresnel_c", x), math.copysign(simpson(lambda t: math.cos(math.pi * t * t / 2), abs(x)), x))
    case(call("fresnel_s", x), math.copysign(simpson(lambda t: math.sin(math.pi * t * t / 2), abs(x)), x))
for m in (-2.0, 0.0, 0.3, 0.9):
    case(call("elliptic_k", m), simpson(lambda t: 1 / math.sqrt(1 - m * math.sin(t) ** 2), math.pi / 2, 4000))
    case(call("elliptic_e", m), simpson(lambda t: math.sqrt(1 - m * math.sin(t) ** 2), math.pi / 2, 4000))
for h, k in ((1, 3), (2, 5), (5, 12), (7, 13), (-1, 7)):
    saw = lambda v: 0 if v == int(v) else v - math.floor(v) - 0.5
    case(call("dedekind_sum", h, k), sum(saw(r / k) * saw(h * r / k) for r in range(1, k)))
for m, n, v in ((0, 4, 5), (1, 4, 6), (2, 4, 11), (3, 3, 61), (4, 0, 13), (4, 1, 65533)): case(call("ackermann", m, n), v)
case(call("superfactorial", 5), 34560); case(call("gelu", 1.0), 0.8413447460685429); case(call("swish", 1.0), 1 / (1 + math.exp(-1)))
case(call("qstep", 4), 1.0); case(call("qstep", 28), 16.0); case(call("cyclotomic".replace("cyclotomic", "phi_integrator1"), 0.0), 1.0)
for n, v in ((2, 0), (7, 2), (61, 3), (62, 4)): case(call("inverse_ackermann", n), 0 if n <= 1 else 1 if n <= 3 else 2 if n <= 7 else 3 if n <= 61 else 4)

ROOT = "../../../vetra/vdk/vre/vlib/_base/math/special"
out = ["$lang: 6;", "# generated by gen_catalog_test.py; do not edit by hand. Prints the number of each failing check.",
       "$import: %s/catalog_functions;" % ROOT, """$var: int64 bad;
$fn: say(s: str) -> void { $sys_call(1, 1, s.ptr, s.len); }
$fn: num(v: uint64) -> void {
    $var: uint8 c <- 48 + ((v % 10) as uint8);
    $if (v >= 10) { num(v // 10); }
    $sys_call(1, 1, &c, 1);
}
$fn: check(id: uint64, got: float64, want: float64, tol: float64) -> void {
    $var: float64 d <- got - want;
    $if (d < 0.0) { d <- 0.0 - d; }
    $var: float64 m <- want;
    $if (m < 0.0) { m <- 0.0 - m; }
    $if (!(d <= tol * (1.0 + m))) { bad <- bad + 1; say("case "); num(id); say("\\n"); }
}"""]
# blocks keep each function small
for b in range(0, len(CASES), 100):
    out.append("$fn: block%d() -> void {" % (b // 100))
    out += ["    check(%d, %s, %s, %s);" % (i, e, lit(w), "%.15f" % t) for i, (e, w, t) in enumerate(CASES[b:b + 100], b)]
    out.append("}")
out += ["$fn: main() -> int64 {"] + ["    block%d();" % b for b in range((len(CASES) + 99) // 100)] + ["    $if (bad > 0) { $ret 1; }", "    $ret 0;", "}"]
here = os.path.dirname(os.path.abspath(__file__))
open(os.path.join(here, "catalog_test.vtra"), "w").write("\n".join(out) + "\n")
open(os.environ.get("CASE_LIST", os.devnull), "w").write("\n".join("%d %s %r" % (i, e, w) for i, (e, w, t) in enumerate(CASES)))
print(len(CASES), "cases")
