#!/usr/bin/env python3
"""Resolve every generated catalog cell that calls a `gs_*` not-implemented stub.

The generator lowercases a called name, so `S(n,k)`, `s(h,k)` and `s(x)` share one stub. The rules below therefore go by
the name as written, the package and the row's title, and are applied to the row's source formula, which is lowered
again. Each cell that called a stub becomes one of:
  - a call into _base/math/special/catalog_functions, where the name is a known function (Stirling numbers, theta
    series, ...), or a product, where a variable is written against a bracket as in n(n+1)/2;
  - a call of a caller-supplied function, where the name is a one-letter or Greek symbol of one argument that the
    formula leaves open, as p(t) or x'(t): it is listed among the row's callables;
  - a text cell holding the formula as written, where nothing can compute it from the row's arguments: matrix and set
    operations, distribution notation, prose, functions of several unspecified arguments.
The stubs are then deleted. A cell is computed only when lowering the unchanged formula reproduces the current body.
Run from the repository root, after the other overlays: python3 -B tools/adv_math_gen/catalog_overlay.py
"""
import collections
import glob
import io
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import gen_adv_math as g
import special_overlay as special

ROOT = "vetra/vdk/vre/vlib/_base/math"
LIBRARY = ROOT + "/special/catalog_functions"
LOOKUPS = "vetra/vdk/tools/vetrac/lookups/math"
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
rule(r"T_n", 1, "cat_chebyshev_tn", "chebyshev", args="n, ")
rule(r"U_n", 1, "cat_chebyshev_un", "chebyshev", args="n, ")
rule(r"P_n", 1, "cat_legendre_n", "legendre", args="n, ")

arity_of = {}
for _, arity, target, _, _, args, _ in rules:
    arity_of[target] = arity + (1 if args else 0)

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
            # the bracket repeats the name, as a product written that way does; a(t) does not
            own = re.search(r"(?<![A-Za-z0-9_])%s\s*\([^()]*(?<![A-Za-z0-9_])%s(?![A-Za-z0-9_'])" % (name, name), out)
            if bare and own and not annotation:
                out = re.sub(r"(?<![A-Za-z0-9_])(%s)\s*\(" % name, r"\1*(", out)
                kinds["product"] += 1
    return out


GREEK = ("alpha|beta|gamma|delta|epsilon|eps|zeta|eta|theta|iota|kappa|lambda|mu|nu|xi|rho|sigma|tau|upsilon|phi|chi|"
         "psi|omega|Gamma|Lambda|Xi|Phi|Psi|Sigma|Pi")
SYMBOL = re.compile(r"^(?:[A-Za-z]|%s)(?:_[A-Za-z0-9]+)?_?$" % GREEK)
# names that stand for an operator or an order of growth rather than a function of one number
OPERATORS = {"O", "o", "d", "D", "E", "Delta", "delta", "nabla", "partial", "Theta", "Omega"}
CALL = re.compile(r"(?<![A-Za-z0-9_])([A-Za-z_][A-Za-z0-9_]*)('*)\(")
KRONECKER = re.compile(r"[A-Za-z_0-9)]\s+\(x\)\s+[A-Za-z(]")


def argument_of(text, start):
    """The bracket's content from start (just past the opening bracket) and whether it holds one argument."""
    depth, one = 1, True
    for at in range(start, len(text)):
        depth += text[at] == "("
        depth -= text[at] == ")"
        if depth == 0:
            return text[start:at], one
        one = one and not (text[at] == "," and depth == 1)
    return text[start:], one


def open_functions(text, package):
    """The names of a formula that the caller has to supply."""
    found = set()
    for m in CALL.finditer(text):
        name, primes = m.group(1), m.group(2)
        low = name.lower()
        canon = re.sub(r"[^a-z0-9_]", "_", g.FUNC_ALIASES.get(low, low))
        argument, one = argument_of(text, m.end())
        if not one or not SYMBOL.match(name) or name.split("_")[0] in OPERATORS or name.startswith("zz"):
            continue
        if canon in g.CORE_FUNCS or (canon in g.EX_FUNCS and name not in g.CALLABLE_BASES) or special.target(package, canon, 1):
            continue
        # a single capital as the argument is a matrix, graph or set; a name that also stands alone is ambiguous
        if re.fullmatch(r"\s*[A-Z]\s*", argument) and not primes:
            continue
        if re.search(r"(?<![A-Za-z0-9_'])%s(?![A-Za-z0-9_']|\s*\()" % re.escape(name), text):
            continue
        found.add(name)
    return found


def lower_row(cells, package=None):
    """Lower both cells against one layout; with a package, names the formula leaves open become callables."""
    saved = set(g.CALLABLE_BASES)
    try:
        lowered = []
        for text in cells:
            if package is not None:
                if KRONECKER.search(text):
                    lowered.append(None)
                    continue
                g.CALLABLE_BASES.clear()
                g.CALLABLE_BASES.update(saved | open_functions(text, package))
            lowered.append(g.lower_ast(text, set()))
        var, params, calls, bodies = g.unify_row(tuple(lowered))
    finally:
        g.CALLABLE_BASES.clear()
        g.CALLABLE_BASES.update(saved)
    return "%s;%s;%s" % (var, ",".join(params), ",".join(calls)), bodies


def renamed(body):
    return re.sub(r"\w+(?=\()", lambda m: RENAMED.get(m.group(), m.group()), body)


FN_LINE = re.compile(r"^\$fn: (\w+)\(.*?\) -> (float64|\w+Text) \{ (.*) \}\n", re.M)
CHUNK = re.compile(r"^\$fn: _(?:disp|res)_(fn|tx)_([rx])_\d+\(.*?\n\}\n", re.M | re.S)
ARRAY = re.compile(r"^\$const: \$arr\[.*?, \d+\] A_(fn|tx)_([rx])_(\d+) <- \[(.*?)\];", re.M | re.S)


def read_dispatch(files):
    """(kind, sheet) -> the function names in index order."""
    found = collections.defaultdict(dict)
    arrays = collections.defaultdict(dict)
    for text in files.values():
        for m in CHUNK.finditer(text):
            for i, name in re.findall(r"\$if \(i == (\d+)\) \{ \$ret (\w+); \}", m.group()):
                found[m.group(1), m.group(2)][int(i)] = name
        for m in ARRAY.finditer(text):
            arrays[m.group(1), m.group(2)][int(m.group(3))] = re.findall(r"\w+", m.group(4))
    for key, parts in arrays.items():
        names = [n for k in sorted(parts) for n in parts[k]]
        found[key] = dict(enumerate(names))
    for key, table in found.items():
        assert sorted(table) == list(range(len(table))), ("gaps in dispatch", key)
    return {key: [table[i] for i in range(len(table))] for key, table in found.items()}


def replace_numbers(text, name, values, kind):
    out = io.StringIO()
    g.lk.write_numbers(out, kind, name, values)
    text, n = re.subn(r"^\$const: Arr\[%s:\d+\] %s <- \[.*?\];\n\n" % (kind, name), lambda m: out.getvalue(), text,
                      flags=re.M | re.S)
    assert n == 1, name
    return text


def replace_texts(text, name, values):
    out = io.StringIO()
    g.lk.write_text_table(out, name, values)
    text, n = re.subn(r"^\$fn: %s_blob\(\).*?\n\$const: Arr\[uint32:\d+\] %s_off <- \[.*?\];\n\n" % (name, name),
                      lambda m: out.getvalue(), text, flags=re.M | re.S)
    assert n == 1, name
    return text


def resolve(package, totals):
    folder = os.path.join(ROOT, package)
    bd_path = folder + "/bd.vtra"
    bd = open(bd_path).read()
    stubs = set(re.findall(r"^\$fn: (gs_\w+)\(.*?\$ret 0\.0 / 0\.0; \}", bd, re.M))
    if not stubs:
        return
    stub_call = re.compile(r"\b(?:%s)\(" % "|".join(sorted(stubs)))
    filled = set(re.findall(r"^\$fn: (gs_\w+)\(", bd, re.M)) - stubs
    look = os.path.join(LOOKUPS, package)
    rows_text = open(look + "/rows.vtra").read()
    tables = g.lk.read_tables([look + "/rows.vtra"])
    upper = re.search(r"(\w+)_A_rkk\b", rows_text).group(1)
    pn_name = next(n for n in tables if n.endswith("_pnt_text"))
    slug = pn_name[:-len("_pnt_text")]
    pn = list(tables[pn_name])
    pn_id = {value: i for i, value in enumerate(pn)}
    files = {p: open(p).read() for p in sorted(glob.glob(folder + "/*.vtra"))
             if not os.path.basename(p).startswith(("plain_", "pw", "pl"))}
    functions = {m.group(1): (m.group(2), m.group(3)) for text in files.values() for m in FN_LINE.finditer(text)}
    dispatch = read_dispatch(files)
    text_type = re.search(r"\$struct: (\w+Text)\b", files[folder + "/t.vtra"]).group(1)
    books = [x for x in glob.glob(".dmp/.adv-math/%s/*.xlsx" % package) if "~$" not in x]
    sheets = g.read_xlsx(books[0])

    appended = collections.defaultdict(list)  # (kind, sheet) -> new function names
    definitions = []
    by_body = {}

    def function_index(sheet, kind, body_text, name):
        key = (sheet, kind, body_text)
        if key not in by_body:
            table = dispatch[kind, sheet]
            for i, held in enumerate(table):
                if held in functions and functions[held][1] == body_text:
                    by_body[key] = i
                    break
            else:
                by_body[key] = len(table) + len(appended[kind, sheet])
                appended[kind, sheet].append(name)
                if kind == "fn":
                    definitions.append("$fn: %s(x: float64, p: &$list[float64], fs: &$list[$fn(float64) -> float64])"
                                       " -> float64 { %s }\n" % (name, body_text))
                else:
                    definitions.append("$fn: %s() -> %s { %s }\n" % (name, text_type, body_text))
        return by_body[key]

    for sheet, rows in zip("rx", sheets):
        column = {c: tables["%s_A_%s%s" % (upper, sheet, c)] for c in ("kk", "fi", "di", "pn")}
        assert len(column["kk"]) == len(rows) + 1, (package, sheet, len(column["kk"]), len(rows))
        for i, (_, title, inp, out) in enumerate(rows, 1):
            kk = column["kk"][i]
            held = {}
            for side, shift, slot in (("f", 0, "fi"), ("d", 4, "di")):
                if (kk >> shift) & 15 == 0:
                    name = dispatch["fn", sheet][column[slot][i]]
                    if name in functions:
                        held[side] = functions[name][1]
            todo = {side for side, b in held.items() if stub_call.search(b)}
            if not todo:
                continue
            current = {side: re.sub(r"^\$ret (.*);$", r"\1", b) for side, b in held.items()}
            kinds = collections.Counter()
            new_text = [rewrite(t, title.strip(), package, kinds) for t in (inp, out)]
            old_layout, old = lower_row((inp, out))
            new_layout, new = lower_row(new_text, package)
            same = pn[column["pn"][i]] == old_layout

            def computable(side):
                b = new["fd".index(side)]
                return b is not None and not stub_call.search(b) and set(re.findall(r"\bgs_\w+(?=\()", b)) <= filled

            def faithful(side):
                k = "fd".index(side)
                return current[side] in (old[k], new[k]) or (old[k] is not None and renamed(current[side]) == old[k])

            now = pn[column["pn"][i]]

            def kept(side):
                """whether the current body still reads the same parameters under new_layout"""
                a, b = now.split(";"), new_layout.split(";")
                if a == b or not re.search(r"\bf?[ps]\[|(?<![\w.])x(?![\w\[])", current[side]):
                    return True
                return a[0] == b[0] and all(not a[k] or b[k].split(",")[:len(a[k].split(","))] == a[k].split(",")
                                            for k in (1, 2))

            wanted = {side for side in todo if same and faithful(side) and computable(side)}
            # a cell that needs no change keeps working: the row is laid out anew only if it survives that
            others = {side: new["fd".index(side)] if same and faithful(side) and computable(side)
                      else current[side] if kept(side) else None for side in set(held) - todo}
            relay = bool(wanted) and None not in others.values()
            result = {}
            for side in held:
                if side in todo:
                    fits = side in wanted and (relay or new_layout == now)
                    result[side] = new["fd".index(side)] if fits else None
                else:
                    result[side] = others[side] if relay else current[side]
            if relay and new_layout != now:
                if new_layout not in pn_id:
                    pn_id[new_layout] = len(pn)
                    pn.append(new_layout)
                column["pn"][i] = pn_id[new_layout]
                totals["rows given new parameters or callables"] += 1
            variable = pn[column["pn"][i]].split(";")[0] or "x"
            for side, body in result.items():
                shift, slot = (0, "fi") if side == "f" else (4, "di")
                name = "%s_%d_%s_v" % (sheet, i, side)
                if side not in todo and body == current[side]:
                    continue
                if body is None:
                    source = (inp if side == "f" else out).strip()
                    literal = '$ret %s { kind: 7, text: "%s", var: "%s" };' % (text_type, g.escape_vtra_str(source), variable)
                    column[slot][i] = function_index(sheet, "tx", literal, name)
                    column["kk"][i] |= 1 << shift
                    if side in todo:
                        totals["cells turned into text"] += 1
                else:
                    column[slot][i] = function_index(sheet, "fn", "$ret %s;" % body, name)
                    if side in todo:
                        totals["cells calling a supplied function" if "fs[" in body else "cells now computed"] += 1
        for c, kind in (("kk", "uint8"), ("fi", "uint32"), ("di", "uint32"), ("pn", "uint32")):
            rows_text = replace_numbers(rows_text, "%s_A_%s%s" % (upper, sheet, c), column[c], kind)

    if len(pn) != len(tables[pn_name]):
        rows_text = replace_texts(rows_text, pn_name, pn)
        access = open(look + "/access.vtra").read()
        access, n = re.subn(r"(\$if \(i < )%d(\) \{ \$unsafe \{ \$ret %s_blob)" % (len(tables[pn_name]), pn_name),
                            lambda m: m.group(1) + str(len(pn)) + m.group(2), access)
        assert n == 1, (package, "pn accessor")
        open(look + "/access.vtra", "w").write(access)
    open(look + "/rows.vtra", "w").write(rows_text)

    # functions that call a stub have no row left: their slots answer as an unknown index does
    dead = {name for name, (_, b) in functions.items() if stub_call.search(b)}
    for path, text in files.items():
        if path == bd_path or not dead:
            continue
        new = FN_LINE.sub(lambda m: "" if m.group(1) in dead else m.group(), text)
        new = re.sub(r"(\$ret )(\w+)(; \})", lambda m: m.group(1) + (slug + "_nf" if m.group(2) in dead else m.group(2)) + m.group(3), new)
        new = ARRAY.sub(lambda m: re.sub(r"\b([rx]_\w+)\b",
                                         lambda n: slug + "_nf" if n.group(1) in dead else n.group(1), m.group()), new)
        if new != text and re.search(r"\b%s_nf\b" % slug, new):
            new = re.sub(r"^\$import: \./t::\{ (?![^}]*\b%s_nf\b)" % slug, "$import: ./t::{ %s_nf, " % slug, new, flags=re.M)
        files[path] = new

    if appended:
        source = files[folder + "/rf1.vtra"]
        imports = re.findall(r"^\$import: .*;\n", source, re.M)
        library = "$import: %s;\n" % os.path.relpath(LIBRARY, folder)
        imports = [x for x in imports if "./t" not in x and x != library]
        for extra in ("./bd", "./ex"):
            line = "$import: %s;\n" % extra
            if line not in imports and os.path.exists(folder + "/%s.vtra" % extra[2:]):
                imports.append(line)
        core = "$import: %sstdlib/math/core;\n" % ("../" * (len(package.split("/")) + 2))
        if not any(x.endswith("math/core;\n") for x in imports):
            imports.append(core)
        out = ["$lang: 6;\n# res (%s): the cells catalog_overlay.py resolved\n" % package,
               "$import: ./t::{ %s };\n" % text_type] + imports + [library, "\n"] + definitions
        guards = collections.defaultdict(list)
        for (kind, sheet), names in sorted(appended.items()):
            base = len(dispatch[kind, sheet])
            result_type = "$fn(float64, &$list[float64], &$list[$fn(float64) -> float64]) -> float64" if kind == "fn" \
                else "$fn() -> %s" % text_type
            chunks = [names[k:k + 64] for k in range(0, len(names), 64)]
            for c, chunk in enumerate(chunks):
                out.append("\n$fn: _res_%s_%s_%d(i: uint64) -> %s {\n" % (kind, sheet, c, result_type))
                out += ["    $if (i == %d) { $ret %s; }\n" % (base + c * 64 + k, n) for k, n in enumerate(chunk)]
                out.append("    $ret %s;\n}\n" % chunk[0])
                guards[kind, sheet].append("    $if (i >= %d && i < %d) { $ret _res_%s_%s_%d(i); }\n"
                                           % (base + c * 64, base + c * 64 + len(chunk), kind, sheet, c))
        out.append("\n$export: $all;\n")
        open(folder + "/res.vtra", "w").write("".join(out))
        for (kind, sheet), lines in guards.items():
            head_re = re.compile(r"^\$fn: %s_%s_%s\(i: uint64\) -> .*\{\n" % (slug, kind, sheet), re.M)
            path = next(p for p, t in files.items() if head_re.search(t))
            text = head_re.sub(lambda m: m.group() + "".join(lines), files[path])
            if "$import: ./res;" not in text:
                text = re.sub(r"^\$import: \./t::", "$import: ./res;\n$import: ./t::", text, count=1, flags=re.M)
            files[path] = text

    for path, text in files.items():
        if path != bd_path:
            open(path, "w").write(text)
    used = "".join(open(p).read() for p in glob.glob(folder + "/*.vtra") if p != bd_path)
    for m in list(re.finditer(r"^\$fn: (gs_\w+)\(.*?\$ret 0\.0 / 0\.0; \}\n", bd, re.M)):
        if re.search(r"\b%s\b" % m.group(1), used):
            totals["stubs still referenced"] += 1
        else:
            bd = bd.replace(m.group(0), "")
            totals["stubs removed"] += 1
    bd = re.sub(r"^# --- not implemented: each gives not-a-number.*\n(?=\s*(?:\$export|\Z))", "", bd, flags=re.M)
    open(bd_path, "w").write(bd)


def main():
    totals = collections.Counter()
    only = sys.argv[1:]
    for bd in sorted(glob.glob(ROOT + "/**/bd.vtra", recursive=True)):
        package = os.path.relpath(os.path.dirname(bd), ROOT)
        if only and package not in only:
            continue
        resolve(package, totals)
        print(package, flush=True)
    for key, value in sorted(totals.items()):
        print(value, key)


if __name__ == "__main__":
    main()
