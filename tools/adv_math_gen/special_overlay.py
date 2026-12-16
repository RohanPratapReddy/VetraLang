#!/usr/bin/env python3
"""Fill the not-a-number symbol stubs of the generated math kernels (vlib/_base/math/**/bd.vtra)
with the implementations in _base/math/special, where the catalog rows of that package use the
name in this sense. Run after anything regenerates bd.vtra; a second run changes nothing.

usage: special_overlay.py [--check]
  --check  change nothing, exit 1 if a stub that should be filled is still a stub
"""
import glob
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MATH = os.path.join(ROOT, "vetra/vdk/vre/vlib/_base/math")
NAN_BODY = "{ $ret 0.0 / 0.0; }"

# (name, arity) -> (module, body) in every package that has the stub
ANYWHERE = {}
for _name, _fn in {
    "erfi": "erfi", "si": "si", "ci": "ci", "shi": "shi", "ei": "ei", "e1": "e1", "li": "li", "li2": "li2",
    "li_2": "li2", "li_3": "li3", "ti2": "ti2", "ai": "airy_ai", "bi": "airy_bi", "j_0": "j0", "j_1": "j1",
    "i_0": "i0", "i_1": "i1", "y_0": "y0", "k_0": "k0", "k_1": "k1", "asech": "asech", "arcsech": "asech",
    "acsch": "acsch", "arccsch": "acsch", "acoth": "acoth", "arccoth": "acoth", "superbee": "superbee",
    "ospre": "ospre", "erb": "erb",
}.items():
    ANYWHERE[(_name, 1)] = ("integral_functions", "special_%s(a0)" % _fn)
for _name, _call in {"agm": "special_agm", "besselj": "special_bessel_j", "besseli": "special_bessel_i",
                     "bessely": "special_bessel_y", "besselk": "special_bessel_k"}.items():
    ANYWHERE[(_name, 2)] = ("integral_functions", "%s(a0, a1)" % _call)
ANYWHERE[("derangements", 1)] = ("number_functions", "special_derangements(a0)")
ANYWHERE[("gray", 1)] = ("number_functions", "special_gray(a0)")
ANYWHERE[("igray", 1)] = ("number_functions", "special_gray_inverse(a0)")

# names whose meaning depends on the package: (name, arity) -> [(packages, module, body)]
NUMBER = "number_functions"
INTEGRAL = "integral_functions"
BY_PACKAGE = {
    ("zeta", 1): [({"calculus/integral", "discrete/calculus/discrete-sums", "discrete/math/number-theory",
                    "discrete/math/recurrences-genfuncs", "math/algebra/factor-expand", "math/sequences"},
                   "more", "num_riemann_zeta(a0)")],
    ("eta", 1): [({"calculus/integral", "math/series"}, INTEGRAL, "special_eta(a0)")],
    ("psi", 1): [({"calculus/integral", "calculus/residues", "math/partial-fractions", "transforms/laplacian",
                   "transforms/mellin-transform"}, "special", "special_digamma(a0)"),
                 ({"discrete/math/number-theory"}, NUMBER, "special_chebyshev_psi(a0)")],
    ("phi", 1): [({"calculus/integral"}, "more", "0.5 * num_erfc(0.0 - a0 * 0.7071067811865476)"),
                 ({"discrete/math/number-theory", "discrete/calculus/discrete-asymptotics",
                   "discrete/calculus/discrete-sums", "discrete/math/combinatorics"}, NUMBER, "special_totient(a0)")],
    ("mu", 1): [({"discrete/math/number-theory", "discrete/calculus/discrete-sums",
                  "discrete/math/recurrences-genfuncs"}, NUMBER, "special_mobius(a0)")],
    ("sigma", 1): [({"discrete/math/number-theory", "discrete/calculus/discrete-sums",
                     "discrete/calculus/q-time-scale"}, NUMBER, "special_divisor_sum(a0)")],
    ("tau", 1): [({"discrete/math/number-theory"}, NUMBER, "special_divisor_count(a0)")],
    ("pi", 1): [({"discrete/math/number-theory", "discrete/calculus/discrete-asymptotics",
                  "discrete/calculus/discrete-sums"}, NUMBER, "special_prime_count(a0)")],
}

IMPORTS = {
    "special": "special/special",
    "integral_functions": "special/integral_functions",
    "number_functions": "special/number_functions",
    "more": "../../stdlib/math/numerics/float/scalar/more",
}

STUB = re.compile(r"^(\$fn: gs_(\w+?)_(\d)\(.*?\) -> float64 )" + re.escape(NAN_BODY) + r"$", re.M)


def target(package, name, arity):
    for packages, module, body in BY_PACKAGE.get((name, arity), []):
        if package in packages:
            return module, body
    return ANYWHERE.get((name, arity))


def main():
    check = "--check" in sys.argv[1:]
    filled = 0
    for path in sorted(glob.glob(os.path.join(MATH, "**/bd.vtra"), recursive=True)):
        here = os.path.dirname(path)
        rel = os.path.relpath(here, MATH).replace(os.sep, "/")
        package = rel.replace("math/math/", "math/", 1) if rel.startswith("math/math/") else rel
        with open(path) as f:
            text = f.read()
        modules = set()

        def fill(m):
            nonlocal filled
            found = target(package, m.group(2), int(m.group(3)))
            if not found:
                return m.group(0)
            modules.add(found[0])
            filled += 1
            return m.group(1) + "{ $ret " + found[1] + "; }"

        new = STUB.sub(fill, text)
        for module in sorted(modules):
            where = os.path.relpath(os.path.normpath(os.path.join(MATH, IMPORTS[module])), here)
            line = "$import: %s;\n" % where.replace(os.sep, "/")
            if line not in new:
                new = re.sub(r"^\$import: ", lambda m: line + m.group(0), new, count=1, flags=re.M)
        if new != text and not check:
            with open(path, "w") as f:
                f.write(new)
    print("%d stubs %s" % (filled, "still to fill" if check else "filled"))
    return 1 if check and filled else 0


if __name__ == "__main__":
    sys.exit(main())
