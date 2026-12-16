#!/usr/bin/env python3
"""Rewrite the generated catalog rows that call a `gs_*` not-implemented stub where the row's formula says what is meant.

The generator lowercases a called name, so `S(n,k)`, `s(h,k)` and `s(x)` share one stub. The rules below therefore go by
the name as written, the package and the row's title, and are applied to the row's source formula, which is lowered
again. Two kinds of rewrite:
  - a named function (Stirling numbers, Chebyshev polynomials, theta series, ...) becomes a call into
    _base/math/special/catalog_functions;
  - a variable written against a bracket, as in n(n+1)/2, becomes a multiplication.
A function is changed only when lowering the unchanged formulas reproduces its current body and the rewritten ones keep
the row's variable, parameters and callables. Run from the repository root: python3 -B tools/adv_math_gen/catalog_overlay.py
"""
import collections
import glob
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import gen_adv_math as g

ROOT = "vetra/vdk/vre/vlib/_base/math"
LIBRARY = ROOT + "/special/catalog_functions"
rules = []


def rule(name, arity, target, title=".", package=".", args=None, has=None):
    """name: regex of the written name; {0} in target takes its first group; args: text put before the first argument."""
    rules.append((re.compile(r"(?<![A-Za-z0-9_])" + name + r"\("), arity, target, re.compile("(?i)" + title),
                  re.compile(package), args, has))


rule(r"Phi_([1-9]|[12]\d|30)", 1, "cat_phi{0}", r"cyclotomic|phi_[dn]|x\*\*n - 1")
rule(r"T_([0-8])", 1, "cat_t{0}", "chebyshev")
rule(r"U_([0-8])", 1, "cat_u{0}", "chebyshev")
rule(r"P_([0-6])", 1, "cat_p{0}", "legendre|polynomial tables")
rule(r"B_([2-8])", 1, "cat_b{0}", "bernoulli")
rule(r"E_([1-7])", 1, "cat_e{0}", "euler polynomial")
rule(r"phi_0", 1, "exp", "phi function")
rule(r"phi_1", 1, "cat_phi_integrator1", "exponential-integrator")
rule(r"D", 1, "cat_derangements", "derangement")
rule(r"D", 2, "cat_delannoy", "delannoy")
rule(r"D", 1, "cat_divisor_summatory", "divisor")
rule(r"S", 2, "cat_stirling2", r"stirling|S\(n,k\)|S2 ")
rule(r"c", 2, "cat_stirling1", r"stirling|S1 |first.kind")
rule(r"A", 2, "cat_eulerian", "eulerian")
rule(r"A", 2, "cat_ackermann", "ackermann")
rule(r"B", 2, "cat_bracelets", "bracelet")
rule(r"B", 2, "cat_ballot", "catalan triangle")
rule(r"B", 2, "cat_beta", "beta function")
rule(r"N", 2, "cat_necklaces", "necklace")
rule(r"N", 2, "cat_narayana", "narayana")
rule(r"L", 2, "cat_lah", r"\blah\b")
rule(r"p", 2, "cat_partitions_parts", "exactly k parts")
rule(r"R", 2, "cat_rencontres", "rencontres")
rule(r"R", 2, "cat_ramsey", r"ramsey theorem|values R\(3,3\)")
rule(r"R", 3, "cat_ramsey3", "ramsey")
rule(r"T", 2, "cat_turan_edges", "turan graph")
rule(r"W", 2, "cat_van_der_waerden", "waerden")
rule(r"s", 2, "cat_dedekind_sum", "dedekind")
rule(r"sf", 1, "cat_superfactorial", "factorial")
rule(r"ES", 1, "cat_happy_ending", "happy ending|szekeres")
rule(r"S", 1, "cat_busy_beaver_shifts", r"\bBB\b|busy beaver", "automata")
rule(r"Ta", 1, "cat_taxicab", "taxicab")
rule(r"alpha", 1, "cat_inverse_ackermann", "inverse ackermann")
rule(r"lambda", 1, "cat_carmichael", "carmichael")
rule(r"lambda", 1, "cat_liouville", "liouville|basic functions", "recurrences")
rule(r"pi_2", 1, "cat_twin_primes", "twin prime")
rule(r"pi", 1, "cat_pisano", "pisano")
rule(r"pi", 1, "cat_prime_count", "prime counting")
rule(r"r_?2", 1, "cat_squares2", r"two squares|sum of two|x\*\*2 \+ y")
rule(r"r_?4", 1, "cat_squares4", "four.square")
rule(r"r_3", 1, "cat_roth", "roth")
rule(r"R", 1, "cat_riemann_r", r"riemann R")
rule(r"R", 1, "cat_rogers_ramanujan", "rogers-ramanujan")
rule(r"q", 1, "cat_partitions_distinct", "distinct par")
rule(r"Q", 1, "cat_squarefree_count", "squarefree")
rule(r"theta", 1, "cat_chebyshev_theta", "chebyshev")
rule(r"v_2", 1, "cat_valuation2", "parity|valuation")
rule(r"b", 1, "cat_apery2", r"apery numbers for zeta\(2\)")
rule(r"Delta", 1, "cat_ramanujan_delta", "ramanujan delta")
rule(r"theta_([234])", 1, "cat_theta{0}", "theta|square|jacobi|quartic")
rule(r"zeta", 2, "cat_hurwitz_zeta", ".", r"grad|series|integral")
rule(r"eta", 1, "cat_dirichlet_eta", "dirichlet eta")
rule(r"W_0", 1, "cat_lambert_w0", "transcendental|lambert")
rule(r"psi", 1, "cat_digamma", "gamma|special|beta", r"grad|series|integral")
rule(r"psi_?1", 1, "cat_trigamma", "gamma|special|beta", r"grad|series|integral")
rule(r"Y_1", 1, "cat_bessel_y1", "bessel")
for letter, fn in (("J", "j"), ("I", "i"), ("Y", "y"), ("K", "k")):
    rule(letter + r"_nu", 1, "cat_bessel_" + fn, "bessel|recurrence|derivative", args="nu, ")
    rule(letter + r"_\((nu ?[+-] ?1)\)", 1, "cat_bessel_" + fn, "bessel|recurrence|derivative", args="{0}, ")
rule(r"C_F", 1, "cat_fresnel_c", "special function")
rule(r"S_F", 1, "cat_fresnel_s", "special function")
rule(r"C", 1, "cat_fresnel_c", "special function", r"integral", has=r"pi\*x\*\*2/2")
rule(r"S", 1, "cat_fresnel_s", "special function", r"integral", has=r"pi\*x\*\*2/2")
rule(r"s", 1, "cat_sigmoid", ".", r"integral|inv-fourier", has=r"s\(x\) \* \(1 - s\(x\)\)")
rule(r"K", 1, "cat_elliptic_k", "elliptic", r"integral|special")
rule(r"Ecomp", 1, "cat_elliptic_e", "elliptic")
rule(r"expm1", 1, "cat_expm1")
rule(r"ceiling", 1, "cat_ceiling")
rule(r"GELU", 1, "cat_gelu", "gelu")
rule(r"Swish", 1, "cat_swish", "swish")
rule(r"Qstep", 1, "cat_qstep", "quantiser|qstep|h.264")

arity_of = {}
for _, arity, target, *_ in rules:
    arity_of[target] = arity + (1 if target.startswith("cat_bessel_") and target != "cat_bessel_y1" else 0)

# written names that are not a variable times a bracket although the name also stands alone
# names the other overlays gave the same stubs
RENAMED = {"gs_besseli_1": "gs_i_nu_1", "gs_besselk_1": "gs_k_nu_1", "gs_besselj_1": "gs_j_nu_1",
           "gs_bessely_1": "gs_y_nu_1", "math_ln_f64": "gs_ln_1"}
NOT_PRODUCT = re.compile(r"\s\(x\)|d/dt")


def placeholder(target):
    if target == "exp":
        return "exp"
    key = "zz" + target.replace("_", "")
    g.CORE_FUNCS[key] = (target, arity_of.get(target, int(target.startswith("cat_"))))
    return key


def rewrite(text, title, package, kinds):
    out = text
    for pattern, arity, target, title_re, package_re, args, has in rules:
        if not package_re.search(package) or not title_re.search(title) or (has and not re.search(has, text)):
            continue

        def sub(m, target=target, arity=arity, args=args):
            # count the arguments so that S(n) and S(n,k) keep their own rules
            depth, commas = 1, 0
            for ch in m.string[m.end():]:
                depth += ch == "("
                depth -= ch == ")"
                if depth == 0:
                    break
                commas += ch == "," and depth == 1
            if commas + 1 != arity:
                return m.group(0)
            name = target if args else target.format(*m.groups())
            arity_of.setdefault(name, arity + (1 if args else 0))
            kinds["function"] += 1
            return placeholder(name) + "(" + (args.format(*m.groups()) if args else "")

        out = pattern.sub(sub, out)
    # a variable against a bracket is a product: n(n+1), 6 d (2 d - 1)
    if not NOT_PRODUCT.search(out) and "vector-calc" not in package:
        for name in set(re.findall(r"(?<![A-Za-z0-9_])([a-zA-Z])\s*\(", out)):
            bare = re.search(r"(?<![A-Za-z0-9_'])%s(?![A-Za-z0-9_']|\s*\()" % name, out)
            annotation = re.search(r"(?<![A-Za-z0-9_])%s\s*\([a-z]{3,}\)" % name, out)
            if bare and not annotation:
                out = re.sub(r"(?<![A-Za-z0-9_])(%s)\s*\(" % name, r"\1*(", out)
                kinds["product"] += 1
    return out


def lower_row(cells, registry):
    var, params, calls, bodies = g.unify_row(tuple(g.lower_ast(c, registry) for c in cells))
    return (var, params, calls), bodies


def main():
    totals = collections.Counter()
    touched_files = set()
    for bd in sorted(glob.glob(ROOT + "/**/bd.vtra", recursive=True)):
        folder = os.path.dirname(bd)
        package = os.path.relpath(folder, ROOT)
        books = [x for x in glob.glob(".dmp/.adv-math/%s/*.xlsx" % package) if "~$" not in x]
        if not books:
            continue
        sheets = g.read_xlsx(books[0])
        sources = {p: open(p).read() for p in sorted(glob.glob(folder + "/[rx][fd][0-9]*.vtra"))}
        where = {}
        for path, text in sources.items():
            for m in re.finditer(r"^\$fn: ([rx]_\d+_[fd])\(.*?\{ \$ret (.*); \}$", text, re.M):
                where[m.group(1)] = (path, m.group(2))
        edits = {}
        for prefix, rows in zip("rx", sheets):
            cells = {}  # (row, side) -> (old body, new body or None when the row's layout would change)
            first = {}  # old body -> the function that holds it
            for index, (_, title, inp, out) in enumerate(rows, 1):
                registry = set()
                kinds = collections.Counter()
                new_text = [rewrite(t, title.strip(), package, kinds) for t in (inp, out)]
                old_layout, old = lower_row((inp, out), registry)
                new_layout, new = lower_row(new_text, registry)
                for side, a, b, changed in zip("fd", old, new, (new_text[0] != inp, new_text[1] != out)):
                    if a is None:
                        continue
                    first.setdefault(a, "%s_%d_%s" % (prefix, index, side))
                    usable = b is not None and old_layout == new_layout
                    if changed and b != a and not usable:
                        totals["skipped: parameter layout would change"] += 1
                        if os.environ.get("OVERLAY_LOG"):
                            print("LAYOUT", package, index, side, rows[index - 1][1][:40], "|", (inp if side == "f" else out)[:60], "|", old_layout, "->", new_layout)
                    cells[(index, side)] = (a, b if usable and changed else a if not changed else None)
            wanted = collections.defaultdict(set)
            for a, b in cells.values():
                wanted[a].add(b)
            for old, new_set in wanted.items():
                if os.environ.get("OVERLAY_LOG") and new_set != {old} and (len(new_set) != 1 or None in new_set):
                    print("SHARED", package, first[old], old, "->", sorted(map(str, new_set)))
                if new_set == {old}:
                    continue
                name = first[old]
                if len(new_set) != 1 or None in new_set:
                    totals["skipped: function shared with a row read differently"] += 1
                    continue
                new = next(iter(new_set))
                if name not in where:
                    totals["skipped: no such function"] += 1
                elif where[name][1] == new:
                    totals["already done"] += 1
                elif where[name][1] != old and re.sub(r"\w+(?=\()", lambda m: RENAMED.get(m.group(), m.group()),
                                                      where[name][1]) != old:
                    totals["skipped: body was changed by another overlay"] += 1
                    if os.environ.get("OVERLAY_LOG"):
                        print(package, name, "\n   gen :", old, "\n   now :", where[name][1], "\n   want:", new)
                else:
                    edits[name] = (where[name][0], where[name][1], new)
        for name, (path, old, new) in edits.items():
            sources[path], n = re.subn(r"^(\$fn: %s\(.*?\{ \$ret )%s(; \})$" % (name, re.escape(old)),
                                       lambda m: m.group(1) + new + m.group(2), sources[path], flags=re.M)
            assert n == 1, (path, name)
            totals["functions rewritten"] += 1
            totals["rewritten to a library function" if "cat_" in new else "rewritten to a product"] += 1
            touched_files.add(path)
        for path, text in sources.items():
            if path not in touched_files:
                continue
            if re.search(r"\bcat_\w+\(", text) and "catalog_functions;" not in text:
                imp = os.path.relpath(LIBRARY, folder)
                text = re.sub(r"^(\$import: \./bd;)$", r"\1\n$import: %s;" % imp, text, count=1, flags=re.M) \
                    if re.search(r"^\$import: \./bd;$", text, re.M) \
                    else text.replace("\n$fn:", "\n$import: %s;\n$fn:" % imp, 1)
            open(path, "w").write(text)
        # drop the stubs nothing calls any more
        rest = "".join(open(p).read() for p in glob.glob(folder + "/*.vtra") if not p.endswith("/bd.vtra"))
        body = open(bd).read()
        for m in list(re.finditer(r"^\$fn: (gs_\w+)\(.*?\$ret 0\.0 / 0\.0; \}\n", body, re.M)):
            if not re.search(r"\b%s\b" % m.group(1), rest):
                body = body.replace(m.group(0), "")
                totals["stubs removed"] += 1
        open(bd, "w").write(body)
    for key, value in sorted(totals.items()):
        print(value, key)


if __name__ == "__main__":
    main()
