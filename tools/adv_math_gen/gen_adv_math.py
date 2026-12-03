#!/usr/bin/env python3
"""Generate Vetra _base/math/<pkg> and lookups/math/<pkg> packages from .dmp/.adv-math/*.xlsx."""

import argparse
import glob
import os
import re
import sys
import zipfile
import xml.etree.ElementTree as ET

REPO_ROOT = "/root/projects/Vetra"
ADV_MATH_ROOT = os.path.join(REPO_ROOT, ".dmp/.adv-math")
VLIB_MATH_ROOT = os.path.join(REPO_ROOT, "vetra/vdk/vre/vlib/_base/math")
LOOKUPS_MATH_ROOT = os.path.join(REPO_ROOT, "vetra/vdk/lookups/math")

NS = "{http://schemas.openxmlformats.org/spreadsheetml/2006/main}"

# Unique short slug per relative directory
SLUG_MAP = {
    "calculus/differential-equations/ode": "ode",
    "calculus/differential-equations/pde": "pde",
    "calculus/integral": "intg",
    "calculus/limits": "lim",
    "calculus/residues": "res",
    "calculus/vector-calc/curl": "curl",
    "calculus/vector-calc/divergence": "divg",
    "discrete/calculus/difference-equations": "diffeq",
    "discrete/calculus/discrete-asymptotics": "dasym",
    "discrete/calculus/discrete-sums": "dsum",
    "discrete/calculus/discrete-variational": "dvar",
    "discrete/calculus/discrete-vector-calculus": "dvec",
    "discrete/calculus/finite-differences": "fdiff",
    "discrete/calculus/partial-difference-equations": "pdiffeq",
    "discrete/calculus/q-time-scale": "qtsc",
    "discrete/math/algebraic-structures": "algst",
    "discrete/math/algorithm-complexity": "algcmp",
    "discrete/math/automata-languages": "autm",
    "discrete/math/boolean-algebra": "boolalg",
    "discrete/math/coding-crypto": "codcry",
    "discrete/math/combinatorics": "comb",
    "discrete/math/discrete-geometry": "dgeom",
    "discrete/math/discrete-linear-algebra": "dla",
    "discrete/math/discrete-optimization": "dopt",
    "discrete/math/discrete-probability": "dprob",
    "discrete/math/graph-theory": "graph",
    "discrete/math/logic-proofs": "logic",
    "discrete/math/number-theory": "numth",
    "discrete/math/recurrences-genfuncs": "recgf",
    "discrete/math/sets-relations-functions": "setsrf",
    "discrete/transformations/convolution": "dconv",
    "discrete/transformations/dft": "dft",
    "discrete/transformations/discrete-laplace": "dlap",
    "discrete/transformations/dtft": "dtft",
    "discrete/transformations/dwt": "dwt",
    "discrete/transformations/fft": "fft",
    "discrete/transformations/fft2d-nd": "fftnd",
    "discrete/transformations/graph-signal": "gsig",
    "discrete/transformations/hankel-mellin-kl": "dhmkl",
    "discrete/transformations/hilbert-radon": "dhilr",
    "discrete/transformations/ntt": "ntt",
    "discrete/transformations/real-trig": "dctst",
    "discrete/transformations/time-frequency": "dtfrq",
    "discrete/transformations/walsh-hadamard": "wht",
    "math/algebra/factor-expand": "factex",
    "math/algebra/solve": "solve",
    "math/functional-approx": "fappx",
    "math/linear-algebra/eigen": "eig",
    "math/linear-algebra/matrix": "mat",
    "math/partial-fractions": "pfrac",
    "math/sequences": "seq",
    "math/series": "ser",
    "transforms/fourier": "four",
    "transforms/hankel-transform": "hank",
    "transforms/inv-fourier": "ifour",
    "transforms/inv-laplacian": "ilap",
    "transforms/inv-z-transform": "iztr",
    "transforms/laplacian": "lap",
    "transforms/mellin-transform": "mell",
    "transforms/z-tranform": "ztr",
}

# Canonical math functions implemented in stdlib/math/core or ex.vtra
CORE_FUNCS = {
    "abs": ("math_abs_f64", 1),
    "acos": ("math_acos_f64", 1),
    "asin": ("math_asin_f64", 1),
    "atan": ("math_atan_f64", 1),
    "atan2": ("math_atan2_f64", 2),
    "ceil": ("math_ceil_f64", 1),
    "cos": ("math_cos_f64", 1),
    "cosh": ("math_cosh_f64", 1),
    "exp": ("math_exp_f64", 1),
    "floor": ("math_floor_f64", 1),
    "hypot": ("math_hypot_f64", 2),
    "ln": ("math_ln_f64", 1),
    "log": ("math_ln_f64", 1),
    "log10": ("math_log10_f64", 1),
    "log2": ("math_log2_f64", 1),
    "max": ("math_max_f64", 2),
    "min": ("math_min_f64", 2),
    "sin": ("math_sin_f64", 1),
    "sinh": ("math_sinh_f64", 1),
    "sqrt": ("math_sqrt_f64", 1),
    "tan": ("math_tan_f64", 1),
    "tanh": ("math_tanh_f64", 1),
}

EX_FUNCS = {
    "sec": ("gx_sec", 1),
    "csc": ("gx_csc", 1),
    "cot": ("gx_cot", 1),
    "sech": ("gx_sech", 1),
    "csch": ("gx_csch", 1),
    "coth": ("gx_coth", 1),
    "asinh": ("gx_asinh", 1),
    "acosh": ("gx_acosh", 1),
    "atanh": ("gx_atanh", 1),
    "asec": ("gx_asec", 1),
    "acsc": ("gx_acsc", 1),
    "acot": ("gx_acot", 1),
    "cbrt": ("gx_cbrt", 1),
    "sign": ("gx_sign", 1),
    "sgn": ("gx_sign", 1),
    "relu": ("gx_relu", 1),
    "sigmoid": ("gx_sigmoid", 1),
    "sinc": ("gx_sinc", 1),
    "round": ("gx_round", 1),
    "square": ("gx_square", 1),
    "lgamma": ("gx_lgamma", 1),
    "gamma": ("gx_gamma", 1),
    "erf": ("gx_erf", 1),
    "erfc": ("gx_erfc", 1),
    "binom": ("gx_binom", 2),
    "beta": ("gx_beta", 2),
    "fact": ("gx_fact", 1),
    "heaviside": ("gx_heaviside", 1),
    "u": ("gx_heaviside", 1),
    "rect": ("gx_rect", 1),
    "tri": ("gx_tri", 1),
    "kronecker": ("gx_kronecker", 2),
    "gcd": ("gx_gcd", 2),
    "lcm": ("gx_lcm", 2),
    "fib": ("gx_fib", 1),
    "catalan": ("gx_catalan", 1),
    "harmonic": ("gx_harmonic", 1),
    "falling_fact": ("gx_falling_fact", 2),
    "rising_fact": ("gx_rising_fact", 2),
}

FUNC_ALIASES = {
    "arcsin": "asin", "arccos": "acos", "arctan": "atan",
    "arcsinh": "asinh", "arccosh": "acosh", "arctanh": "atanh",
    "arcsec": "asec", "arccsc": "acsc", "arccot": "acot",
    "cosec": "csc", "cosech": "csch", "tg": "tan", "ctg": "cot",
    "sh": "sinh", "ch": "cosh", "th": "tanh",
    "lg": "log10", "lb": "log2", "fabs": "abs",
    "step": "heaviside",
}

CALLABLE_BASES = {"f", "g", "h", "y", "u", "v", "F", "G", "H", "Y"}
PRIMARY_VARS = ["x", "t", "n", "k", "s", "w", "z", "r"]

# Keywords/patterns that immediately indicate non-numeric prose/relations/unsupported constructs
NON_NUMERIC_RE = re.compile(
    r"(?:=>|<=>|\biff\b|\bfor\s+all\b|\bexists\b|\bunion\b|\bintersect\b|"
    r"\bsubset\b|\bwhere\b|\bsuch\s+that\b|\band\b|\bor\b|\bmod\b|\bxor\b|"
    r"\bsum_|\bprod_|\bint_|\blim_|\bdelta\b|\bO\(|\bTheta\(|\bOmega\(|"
    r"[=<>!;\{\}\[\]]|\.\.\.|…)"
)


def read_xlsx(path):
    """Return (rules_rows, expr_rows) where each row is (idx_str, title, expr, out)."""
    with zipfile.ZipFile(path) as z:
        ss = []
        if "xl/sharedStrings.xml" in z.namelist():
            sr = ET.fromstring(z.read("xl/sharedStrings.xml"))
            for si in sr.findall(f"{NS}si"):
                ss.append("".join(t.text or "" for t in si.iter(f"{NS}t")))
        wb = ET.fromstring(z.read("xl/workbook.xml"))
        rels = ET.fromstring(z.read("xl/_rels/workbook.xml.rels"))
        rid_map = {r.attrib["Id"]: r.attrib["Target"] for r in rels}
        sheets = {}
        for sh in wb.findall(f".//{NS}sheet"):
            sname = sh.attrib["name"]
            rid = sh.attrib["{http://schemas.openxmlformats.org/officeDocument/2006/relationships}id"]
            target = rid_map[rid]
            if not target.startswith("xl/"):
                target = "xl/" + target.lstrip("/")
            rows = []
            with z.open(target) as f:
                for _, elem in ET.iterparse(f, events=("end",)):
                    if elem.tag == f"{NS}row":
                        vals = []
                        for c in elem:
                            t = c.attrib.get("t")
                            v = c.find(f"{NS}v")
                            is_el = c.find(f"{NS}is")
                            if t == "s" and v is not None:
                                vals.append(ss[int(v.text)])
                            elif t == "inlineStr" and is_el is not None:
                                vals.append("".join(x.text or "" for x in is_el.iter(f"{NS}t")))
                            elif v is not None:
                                vals.append(v.text)
                            else:
                                vals.append("")
                        if len(rows) > 0 or (vals and vals[0] != "Index"):
                            # pad to 4 columns
                            while len(vals) < 4:
                                vals.append("")
                            rows.append(tuple(vals[:4]))
                        else:
                            rows.append(None)  # header marker
                        elem.clear()
            sheets[sname] = [r for r in rows if r is not None]
        return sheets.get("Rules", []), sheets.get("Expressions", [])


def escape_vtra_str(s):
    s = s.replace("\\", "\\\\").replace('"', '\\"').replace("\r", "\\r").replace("\n", "\\n").replace("\t", "\\t")
    return s


def strip_wrappers(text):
    t = text.strip()
    if not t:
        return ""
    # Strip trailing "+ C" or "+ c" (integration constant)
    t = re.sub(r"\s*\+\s*[Cc]\s*$", "", t)
    # Strip "(constant)" suffix
    t = re.sub(r"\s*\(constant\)\s*$", "", t, flags=re.I)
    # Strip outer integral(... dx)
    m = re.match(r"^integral\(\s*(.+?)\s+d[a-zA-Z]\s*\)$", t)
    if m:
        t = m.group(1).strip()
    # Strip outer d/dx[...] or d/dx(...)
    m = re.match(r"^d/d[a-zA-Z]\s*[\[\(](.+)[\]\)]$", t)
    if m:
        t = m.group(1).strip()
    # Strip outer F{...}(w), L{...}(s), Z{...}(z)
    m = re.match(r"^[FLZ]\{(.+)\}\([a-zA-Z]\)$", t)
    if m:
        t = m.group(1).strip()
    return t.strip()


def preprocess_math(text):
    t = strip_wrappers(text)
    if not t or len(t) > 240:
        return None
    if NON_NUMERIC_RE.search(t):
        return None
    # Reject complex unit 'i' or 'j' as standalone token unless in known words
    t = t.replace("^", "**").replace("∞", "inf").replace("π", "pi").replace("−", "-")
    # Replace |expr| (non-nested) with abs(expr)
    t = re.sub(r"\|([^|]+)\|", r"abs(\1)", t)
    # Replace C(n, k) with binom(n, k)
    t = re.sub(r"\bC\(", "binom(", t)
    # Replace simple factorial tokens: (expr)! or ident! or num!
    t = re.sub(r"\b([a-zA-Z_][a-zA-Z0-9_]*|\d+)!", r"fact(\1)", t)
    t = re.sub(r"(\([^()]+\))!", r"fact\1", t)
    # Reject remaining '!' or '?' or ':' or '~' or '@' or '$' or '#' or '%' or '&'
    if re.search(r"[!?~@$#%&\\]", t):
        return None
    # Reject words > 1 char that look like prose (3+ space-separated words without operators)
    if re.search(r"[a-zA-Z]{2,}\s+[a-zA-Z]{2,}\s+[a-zA-Z]{2,}", t):
        return None
    return t


TOKEN_RE = re.compile(
    r"\s*(?:"
    r"(?P<NUM>(?:\d+\.\d*|\.\d+|\d+)(?:[eE][+-]?\d+)?)|"
    r"(?P<POW>\*\*)|"
    r"(?P<IDENT>[a-zA-Z_][a-zA-Z0-9_]*'*)|"
    r"(?P<OP>[+\-*/(),])"
    r")"
)


def tokenize(expr):
    tokens = []
    pos = 0
    while pos < len(expr):
        if expr[pos].isspace():
            pos += 1
            continue
        m = TOKEN_RE.match(expr, pos)
        if not m:
            return None
        kind = m.lastgroup
        val = m.group(kind)
        tokens.append((kind, val))
        pos = m.end()
    # Insert implicit '*' where safe: NUM IDENT, NUM (, ) (, ) IDENT, ) NUM
    out = []
    for i, tok in enumerate(tokens):
        if i > 0:
            pk, pv = out[-1]
            ck, cv = tok
            if (
                (pk == "NUM" and (ck == "IDENT" or cv == "("))
                or (pk == "OP" and pv == ")" and (ck in ("NUM", "IDENT") or cv == "("))
            ):
                out.append(("OP", "*"))
        out.append(tok)
    return out


class Parser:
    def __init__(self, tokens):
        self.toks = tokens
        self.i = 0

    def peek(self):
        return self.toks[self.i] if self.i < len(self.toks) else None

    def eat(self, val=None):
        t = self.peek()
        if t is None:
            return None
        if val is not None and t[1] != val:
            return None
        self.i += 1
        return t

    def parse(self):
        node = self.expr()
        if node is None or self.i != len(self.toks):
            return None
        return node

    def expr(self):
        left = self.term()
        if left is None:
            return None
        while self.peek() and self.peek()[1] in ("+", "-"):
            op = self.eat()[1]
            right = self.term()
            if right is None:
                return None
            left = ("bin", op, left, right)
        return left

    def term(self):
        left = self.unary()
        if left is None:
            return None
        while self.peek() and self.peek()[1] in ("*", "/"):
            op = self.eat()[1]
            right = self.unary()
            if right is None:
                return None
            left = ("bin", op, left, right)
        return left

    def unary(self):
        if self.peek() and self.peek()[1] in ("+", "-"):
            op = self.eat()[1]
            sub = self.unary()
            if sub is None:
                return None
            if op == "+":
                return sub
            return ("neg", sub)
        return self.power()

    def power(self):
        base = self.primary()
        if base is None:
            return None
        if self.peek() and self.peek()[1] == "**":
            self.eat("**")
            exp = self.unary()
            if exp is None:
                return None
            return ("pow", base, exp)
        return base

    def primary(self):
        t = self.peek()
        if t is None:
            return None
        k, v = t
        if k == "NUM":
            self.eat()
            return ("num", v)
        if k == "IDENT":
            self.eat()
            if self.peek() and self.peek()[1] == "(":
                self.eat("(")
                args = []
                if self.peek() and self.peek()[1] != ")":
                    while True:
                        a = self.expr()
                        if a is None:
                            return None
                        args.append(a)
                        if self.peek() and self.peek()[1] == ",":
                            self.eat(",")
                        else:
                            break
                if not self.eat(")"):
                    return None
                return ("call", v, args)
            return ("id", v)
        if v == "(":
            self.eat("(")
            sub = self.expr()
            if sub is None or not self.eat(")"):
                return None
            return sub
        return None


def collect_symbols(node, ids, calls):
    k = node[0]
    if k == "id":
        ids.add(node[1])
    elif k == "neg":
        collect_symbols(node[1], ids, calls)
    elif k in ("bin", "pow"):
        collect_symbols(node[2] if k == "bin" else node[1], ids, calls)
        collect_symbols(node[3] if k == "bin" else node[2], ids, calls)
    elif k == "call":
        calls.append((node[1], len(node[2])))
        for a in node[2]:
            collect_symbols(a, ids, calls)


def lower_ast(text, bd_registry):
    """Try to lower expression text to (vetra_body, p_names, f_names, prim_var) or None."""
    prep = preprocess_math(text)
    if prep is None:
        return None
    toks = tokenize(prep)
    if not toks:
        return None
    ast = Parser(toks).parse()
    if ast is None:
        return None

    ids = set()
    calls = []
    collect_symbols(ast, ids, calls)

    # Reject complex unit 'i' as a bare identifier
    if "i" in ids:
        return None

    # Determine primary variable
    prim_var = "x"
    for v in PRIMARY_VARS:
        if v in ids:
            prim_var = v
            break

    # Constants mapped directly
    const_map = {"pi": "MATH_PI", "PI": "MATH_PI", "e": "MATH_E", "inf": "math_inf_f64()", "infty": "math_inf_f64()"}

    # Scalar parameter list
    p_names = []
    for sym in sorted(ids):
        if sym == prim_var or sym in const_map:
            continue
        if sym.endswith("'"):
            return None
        p_names.append(sym)
    p_idx = {name: i for i, name in enumerate(p_names)}

    # Callable parameter list (e.g. f(x), f'(x), g(x), y(x))
    f_names = []
    for cname, arity in calls:
        base = cname.rstrip("'")
        primes = len(cname) - len(base)
        canon = FUNC_ALIASES.get(cname.lower(), cname.lower())
        if arity == 1 and (base in CALLABLE_BASES or primes > 0):
            slot_name = base if primes == 0 else f"{base}_d{primes}"
            if slot_name not in f_names:
                f_names.append(slot_name)
    f_idx = {name: i for i, name in enumerate(f_names)}

    def natural_log_argument(node):
        if node[0] != "call" or len(node[2]) != 1:
            return None
        low = node[1].lower()
        canon = re.sub(r"[^a-z0-9_]", "_", FUNC_ALIASES.get(low, low))
        if CORE_FUNCS.get(canon, ("", 0))[0] != "math_ln_f64":
            return None
        return node[2][0]

    def emit_product(l, r):
        """u * ln(u) has the limit zero at u = 0, where the plain product is not a number."""
        for factor, log in ((l, r), (r, l)):
            u = natural_log_argument(log)
            if u is None:
                continue
            if factor == u:
                return f"gx_xlogx({emit(u)})"
            if factor[0] == "bin" and factor[1] == "*" and factor[3] == u:
                return f"({emit(factor[2])} * gx_xlogx({emit(u)}))"
        return None

    def emit(node):
        k = node[0]
        if k == "num":
            v = node[1]
            if "." not in v and "e" not in v and "E" not in v:
                return f"{v}.0"
            if v.startswith("."):
                return f"0{v}"
            return v
        if k == "id":
            s = node[1]
            if s == prim_var:
                return "x"
            if s in const_map:
                return const_map[s]
            return f"p[{p_idx[s]}]"
        if k == "neg":
            return f"(0.0 - {emit(node[1])})"
        if k == "bin":
            _, op, l, r = node
            if op == "*":
                product = emit_product(l, r)
                if product is not None:
                    return product
            return f"({emit(l)} {op} {emit(r)})"
        if k == "pow":
            _, b, e = node
            # Optimize e**(...) -> math_exp_f64(...)
            if b == ("id", "e"):
                return f"math_exp_f64({emit(e)})"
            return f"math_pow_f64({emit(b)}, {emit(e)})"
        if k == "call":
            cname, args = node[1], node[2]
            base = cname.rstrip("'")
            primes = len(cname) - len(base)
            if len(args) == 1 and (base in CALLABLE_BASES or primes > 0):
                slot_name = base if primes == 0 else f"{base}_d{primes}"
                return f"fs[{f_idx[slot_name]}]({emit(args[0])})"
            if primes > 0:
                raise ValueError("primed multi-arg callable")
            low = cname.lower()
            canon = FUNC_ALIASES.get(low, low)
            # Clean identifier for Vetra
            canon_clean = re.sub(r"[^a-z0-9_]", "_", canon)
            if not canon_clean or not canon_clean[0].isalpha():
                raise ValueError("bad func name")
            arity = len(args)
            if arity == 0:
                raise ValueError("0-arg call")
            e_args = ", ".join(emit(a) for a in args)
            if canon_clean in CORE_FUNCS and CORE_FUNCS[canon_clean][1] == arity:
                return f"{CORE_FUNCS[canon_clean][0]}({e_args})"
            bd_registry.add((canon_clean, arity))
            return f"gs_{canon_clean}_{arity}({e_args})"
        raise ValueError(f"unknown node {k}")

    try:
        body = emit(ast)
    except ValueError:
        return None
    return (body, p_names, f_names, prim_var)


def make_pkg_names(slug):
    pascal = "".join(w.capitalize() for w in re.split(r"[^a-zA-Z0-9]+", slug) if w)
    return slug, pascal, slug.upper()


def generate_package(rel_dir, xlsx_path):
    slug, pascal, upper = make_pkg_names(SLUG_MAP[rel_dir])
    vlib_dir = os.path.join(VLIB_MATH_ROOT, rel_dir)
    look_dir = os.path.join(LOOKUPS_MATH_ROOT, rel_dir)
    os.makedirs(vlib_dir, exist_ok=True)
    os.makedirs(look_dir, exist_ok=True)

    depth = len(rel_dir.split("/")) + 2  # up from _base/math/<rel_dir> to vlib/
    core_import = ("../" * depth) + "stdlib/math/core"

    rules_rows, expr_rows = read_xlsx(xlsx_path)

    bd_registry = set()
    pn_list = [""]
    pn_map = {"": 0}
    hd_list = [""]
    hd_map = {"": 0}

    def intern_pn(s):
        if s not in pn_map:
            pn_map[s] = len(pn_list)
            pn_list.append(s)
        return pn_map[s]

    def intern_hd(s):
        if s not in hd_map:
            hd_map[s] = len(hd_list)
            hd_list.append(s)
        return hd_map[s]

    fn_type = f"$fn(float64, &$list[float64], &$list[$fn(float64) -> float64]) -> float64"
    tx_type = f"$fn() -> {pascal}Text"

    def process_sheet(rows, prefix):
        fn_defs = []      # (fn_name, body)
        tx_defs = []      # (fn_name, kind, text, var)
        fn_dedup = {}     # body -> idx in fn_defs
        tx_dedup = {}     # (kind, text, var) -> idx in tx_defs
        row_kk = [0]      # 1-based; index 0 is sentinel
        row_fi = [0]
        row_di = [0]
        row_pn = [0]
        row_hd = [0]
        num_f_cnt = 0
        num_d_cnt = 0

        for idx_1, row in enumerate(rows, 1):
            _, title, inp, out = row
            hd_id = intern_hd(title.strip())
            row_hd.append(hd_id)

            res_f = lower_ast(inp, bd_registry)
            res_d = lower_ast(out, bd_registry)

            p_names = []
            f_names = []
            prim_var = "x"
            if res_f:
                prim_var = res_f[3]
                for x in res_f[1]:
                    if x not in p_names:
                        p_names.append(x)
                for x in res_f[2]:
                    if x not in f_names:
                        f_names.append(x)
            if res_d:
                if not res_f:
                    prim_var = res_d[3]
                for x in res_d[1]:
                    if x not in p_names:
                        p_names.append(x)
                for x in res_d[2]:
                    if x not in f_names:
                        f_names.append(x)
            pn_id = intern_pn(f"{prim_var};{','.join(p_names)};{','.join(f_names)}")
            row_pn.append(pn_id)

            kk = 0
            if res_f:
                num_f_cnt += 1
                body = res_f[0]
                if body not in fn_dedup:
                    fn_dedup[body] = len(fn_defs)
                    fn_defs.append((f"{prefix}_{idx_1}_f", body))
                fi = fn_dedup[body]
            else:
                kk |= 1
                key = (7, inp.strip(), prim_var)
                if key not in tx_dedup:
                    tx_dedup[key] = len(tx_defs)
                    tx_defs.append((f"{prefix}_{idx_1}_f", 7, inp.strip(), prim_var))
                fi = tx_dedup[key]

            if res_d:
                num_d_cnt += 1
                body = res_d[0]
                if body not in fn_dedup:
                    fn_dedup[body] = len(fn_defs)
                    fn_defs.append((f"{prefix}_{idx_1}_d", body))
                di = fn_dedup[body]
            else:
                kk |= 16
                key = (7, out.strip(), prim_var)
                if key not in tx_dedup:
                    tx_dedup[key] = len(tx_defs)
                    tx_defs.append((f"{prefix}_{idx_1}_d", 7, out.strip(), prim_var))
                di = tx_dedup[key]

            row_kk.append(kk)
            row_fi.append(fi)
            row_di.append(di)

        return {
            "count": len(rows),
            "fn_defs": fn_defs,
            "tx_defs": tx_defs,
            "row_kk": row_kk,
            "row_fi": row_fi,
            "row_di": row_di,
            "row_pn": row_pn,
            "row_hd": row_hd,
            "num_f_cnt": num_f_cnt,
            "num_d_cnt": num_d_cnt,
        }

    r_data = process_sheet(rules_rows, "r")
    x_data = process_sheet(expr_rows, "x")

    # 1. t.vtra
    with open(os.path.join(vlib_dir, "t.vtra"), "w") as f:
        f.write(f"""$lang: 6;
# ============================================================================
# t ({rel_dir})
# ============================================================================
$enum: {pascal}Kind : uint8 {{
    Fn <- 0,
    Callable <- 1,
    Piecewise <- 2,
    Pipeline <- 3,
    Sym <- 7,
    Desc <- 8
}}

$struct: {pascal}Text {{
    uint8 kind;
    str   text;
    str   var;
}}

$struct: {pascal}Pipe {{
    $list[$fn(float64) -> float64] stages;
}}

$impl: {pascal}Pipe {{
    $mtd: run(x: float64) -> float64 {{
        $var: float64 v <- x;
        $var: uint64 i <- 0;
        $while (i < $cslf.stages.len()) {{ v <- $cslf.stages[i](v); i <- i + 1; }}
        $ret v;
    }}
}}

$fn: {slug}_nf(x: float64, p: &$list[float64], fs: &$list[$fn(float64) -> float64]) -> float64 {{ $ret 0.0; }}
$fn: {slug}_nt() -> {pascal}Text {{ $ret {pascal}Text {{ kind: 8, text: "", var: "x" }}; }}

$export: $all;
""")

    # 2. ex.vtra
    with open(os.path.join(vlib_dir, "ex.vtra"), "w") as f:
        f.write(f"""$lang: 6;
# ============================================================================
# ex ({rel_dir})
# ============================================================================
$import: {core_import};

$fn: gx_sec(a: float64) -> float64 {{ $ret 1.0 / math_cos_f64(a); }}
$fn: gx_csc(a: float64) -> float64 {{ $ret 1.0 / math_sin_f64(a); }}
$fn: gx_cot(a: float64) -> float64 {{ $ret math_cos_f64(a) / math_sin_f64(a); }}
$fn: gx_sech(a: float64) -> float64 {{ $ret 1.0 / math_cosh_f64(a); }}
$fn: gx_csch(a: float64) -> float64 {{ $ret 1.0 / math_sinh_f64(a); }}
$fn: gx_coth(a: float64) -> float64 {{ $ret math_cosh_f64(a) / math_sinh_f64(a); }}
$fn: gx_asinh(a: float64) -> float64 {{ $ret math_ln_f64(a + math_sqrt_f64(a * a + 1.0)); }}
$fn: gx_acosh(a: float64) -> float64 {{ $ret math_ln_f64(a + math_sqrt_f64(a * a - 1.0)); }}
$fn: gx_atanh(a: float64) -> float64 {{ $ret 0.5 * math_ln_f64((1.0 + a) / (1.0 - a)); }}
$fn: gx_cbrt(a: float64) -> float64 {{ $if (a < 0.0) {{ $ret 0.0 - math_pow_f64(0.0 - a, 1.0 / 3.0); }} $ret math_pow_f64(a, 1.0 / 3.0); }}
$fn: gx_sign(a: float64) -> float64 {{ $if (a > 0.0) {{ $ret 1.0; }} $if (a < 0.0) {{ $ret -1.0; }} $ret 0.0; }}
$fn: gx_relu(a: float64) -> float64 {{ $if (a > 0.0) {{ $ret a; }} $ret 0.0; }}
# a times its natural logarithm, taking the limit from the right at zero (zero approached from below)
$fn: gx_xlogx(a: float64) -> float64 {{ $if (a == 0.0) {{ $ret 0.0 * -1.0; }} $ret a * math_ln_f64(a); }}
$fn: gx_sigmoid(a: float64) -> float64 {{ $ret 1.0 / (1.0 + math_exp_f64(0.0 - a)); }}
$fn: gx_asec(a: float64) -> float64 {{ $ret math_acos_f64(1.0 / a); }}
$fn: gx_acsc(a: float64) -> float64 {{ $ret math_asin_f64(1.0 / a); }}
$fn: gx_acot(a: float64) -> float64 {{ $ret math_atan_f64(1.0 / a); }}
$fn: gx_square(a: float64) -> float64 {{ $ret a * a; }}
$fn: gx_round(a: float64) -> float64 {{ $ret math_floor_f64(a + 0.5); }}
$fn: gx_sinc(a: float64) -> float64 {{ $if (a == 0.0) {{ $ret 1.0; }} $ret math_sin_f64(a) / a; }}
$fn: gx_heaviside(a: float64) -> float64 {{ $if (a < 0.0) {{ $ret 0.0; }} $ret 1.0; }}
$fn: gx_rect(a: float64) -> float64 {{ $if (math_abs_f64(a) < 0.5) {{ $ret 1.0; }} $if (math_abs_f64(a) == 0.5) {{ $ret 0.5; }} $ret 0.0; }}
$fn: gx_tri(a: float64) -> float64 {{ $var: float64 ax <- math_abs_f64(a); $if (ax < 1.0) {{ $ret 1.0 - ax; }} $ret 0.0; }}
$fn: gx_kronecker(a: float64, b: float64) -> float64 {{ $if (a == b) {{ $ret 1.0; }} $ret 0.0; }}

$fn: gx_lgamma(a: float64) -> float64 {{
    $if (a < 0.5) {{
        $ret math_ln_f64(MATH_PI) - math_ln_f64(math_abs_f64(math_sin_f64(MATH_PI * a))) - gx_lgamma(1.0 - a);
    }}
    $var: float64 z <- a - 1.0;
    $var: float64 x <- 0.99999999999980993;
    x <- x + 676.5203681218851 / (z + 1.0);
    x <- x - 1259.1392167224028 / (z + 2.0);
    x <- x + 771.32342877765313 / (z + 3.0);
    x <- x - 176.61502916214059 / (z + 4.0);
    x <- x + 12.507343278686905 / (z + 5.0);
    x <- x - 0.13857109526572012 / (z + 6.0);
    x <- x + 0.0000099843695780195716 / (z + 7.0);
    x <- x + 0.00000015056327351493116 / (z + 8.0);
    $var: float64 t <- z + 7.5;
    $ret 0.5 * math_ln_f64(2.0 * MATH_PI) + (z + 0.5) * math_ln_f64(t) - t + math_ln_f64(x);
}}

$fn: gx_gamma(a: float64) -> float64 {{
    $if (a < 0.5) {{ $ret MATH_PI / (math_sin_f64(MATH_PI * a) * math_exp_f64(gx_lgamma(1.0 - a))); }}
    $ret math_exp_f64(gx_lgamma(a));
}}

$fn: gx_erf(a: float64) -> float64 {{
    $var: float64 sgn <- 1.0;
    $var: float64 x <- a;
    $if (x < 0.0) {{ sgn <- -1.0; x <- 0.0 - x; }}
    $var: float64 t <- 1.0 / (1.0 + 0.3275911 * x);
    $var: float64 y <- 1.0 - (((((1.061405429 * t - 1.453152027) * t) + 1.421413741) * t - 0.284496736) * t + 0.254829592) * t * math_exp_f64(0.0 - x * x);
    $ret sgn * y;
}}

$fn: gx_erfc(a: float64) -> float64 {{ $ret 1.0 - gx_erf(a); }}

$fn: gx_binom(n: float64, k: float64) -> float64 {{
    $if (k < 0.0 || k > n) {{ $ret 0.0; }}
    $ret math_exp_f64(gx_lgamma(n + 1.0) - gx_lgamma(k + 1.0) - gx_lgamma(n - k + 1.0));
}}

$fn: gx_beta(a: float64, b: float64) -> float64 {{
    $ret math_exp_f64(gx_lgamma(a) + gx_lgamma(b) - gx_lgamma(a + b));
}}

$fn: gx_fact(a: float64) -> float64 {{
    $if (a < 0.0) {{ $ret 0.0 / 0.0; }}
    $ret gx_gamma(a + 1.0);
}}

$fn: gx_falling_fact(n: float64, k: float64) -> float64 {{
    $if (k < 0.0 || k > n) {{ $ret 0.0; }}
    $ret math_exp_f64(gx_lgamma(n + 1.0) - gx_lgamma(n - k + 1.0));
}}

$fn: gx_rising_fact(n: float64, k: float64) -> float64 {{
    $ret math_exp_f64(gx_lgamma(n + k) - gx_lgamma(n));
}}

$fn: gx_gcd(a: float64, b: float64) -> float64 {{
    $var: uint64 x <- math_abs_f64(a) as uint64;
    $var: uint64 y <- math_abs_f64(b) as uint64;
    $while (y != 0) {{ $var: uint64 t <- x % y; x <- y; y <- t; }}
    $ret x as float64;
}}

$fn: gx_lcm(a: float64, b: float64) -> float64 {{
    $var: float64 g <- gx_gcd(a, b);
    $if (g == 0.0) {{ $ret 0.0; }}
    $ret math_abs_f64(a * b) / g;
}}

$fn: gx_fib(n: float64) -> float64 {{
    $var: int64 k <- n as int64;
    $if (k <= 0) {{ $ret 0.0; }}
    $var: float64 a <- 0.0;
    $var: float64 b <- 1.0;
    $var: int64 i <- 1;
    $while (i < k) {{ $var: float64 c <- a + b; a <- b; b <- c; i <- i + 1; }}
    $ret b;
}}

$fn: gx_catalan(n: float64) -> float64 {{
    $ret gx_binom(2.0 * n, n) / (n + 1.0);
}}

$fn: gx_harmonic(n: float64) -> float64 {{
    $var: int64 k <- n as int64;
    $var: float64 s <- 0.0;
    $var: int64 i <- 1;
    $while (i <= k) {{ s <- s + 1.0 / (i as float64); i <- i + 1; }}
    $ret s;
}}

$export: $all;
""")

    # 3. bd.vtra
    extern_decls = []
    safe_wrappers = []
    extern_count = 0
    for canon, arity in sorted(bd_registry):
        params = ", ".join(f"a{i}: float64" for i in range(arity))
        args = ", ".join(f"a{i}" for i in range(arity))
        if canon in EX_FUNCS and EX_FUNCS[canon][1] == arity:
            safe_wrappers.append(f"$fn: gs_{canon}_{arity}({params}) -> float64 {{ $ret {EX_FUNCS[canon][0]}({args}); }}")
        elif 1 <= arity <= 6:
            extern_count += 1
            extern_decls.append(f'    @link_name("gs_{canon}_{arity}")\n    $fn: "_ext_gs_{canon}_{arity}"({params}) -> float64;')
            safe_wrappers.append(f"$fn: gs_{canon}_{arity}({params}) -> float64 {{ $unsafe {{ $ret _ext_gs_{canon}_{arity}({args}); }} }}")
        else:
            safe_wrappers.append(f"$fn: gs_{canon}_{arity}({params}) -> float64 {{ $ret 0.0 / 0.0; }}")

    with open(os.path.join(vlib_dir, "bd.vtra"), "w") as f:
        f.write(f"""$lang: 6;
# ============================================================================
# bd ({rel_dir})
# ============================================================================
$import: ./ex;
$import: {core_import};

""")
        if extern_decls:
            f.write('$extern: "C" {\n')
            f.write("\n".join(extern_decls))
            f.write("\n}\n\n")
        f.write("\n".join(safe_wrappers))
        f.write("\n\n$export: $all;\n")

    # 4. re1.vtra & xe1.vtra
    with open(os.path.join(vlib_dir, "re1.vtra"), "w") as f:
        f.write(f"$lang: 6;\n# re1 ({rel_dir})\n")
        for i in range(1, r_data["count"] + 1):
            f.write(f"$const: uint32 R_{i:05d} <- {i};\n")
        f.write("$export: $all;\n")

    with open(os.path.join(vlib_dir, "xe1.vtra"), "w") as f:
        f.write(f"$lang: 6;\n# xe1 ({rel_dir})\n")
        for i in range(1, x_data["count"] + 1):
            f.write(f"$const: uint32 X_{i:05d} <- {i};\n")
        f.write("$export: $all;\n")

    # 5. rf1, rd1, xf1, xd1 (split numeric vs text cleanly across rf1/rd1 or xf1/xd1; keep f in rf1/xf1, d in rd1/xd1)
    def write_fn_file(fname, fn_defs, tx_defs, want_suffix):
        with open(os.path.join(vlib_dir, fname), "w") as f:
            f.write(f"""$lang: 6;
# ============================================================================
# {fname[:-5]} ({rel_dir})
# ============================================================================
$import: ./t::{{ {pascal}Text, {pascal}Pipe }};
$import: ./bd;
$import: {core_import};

""")
            for name, body in fn_defs:
                if name.endswith(want_suffix):
                    f.write(f"$fn: {name}(x: float64, p: &$list[float64], fs: &$list[$fn(float64) -> float64]) -> float64 {{ $ret {body}; }}\n")
            for name, kind, text, var in tx_defs:
                if name.endswith(want_suffix):
                    f.write(f'$fn: {name}() -> {pascal}Text {{ $ret {pascal}Text {{ kind: {kind}, text: "{escape_vtra_str(text)}", var: "{var}" }}; }}\n')
            f.write("\n$export: $all;\n")

    write_fn_file("rf1.vtra", r_data["fn_defs"], r_data["tx_defs"], "_f")
    write_fn_file("rd1.vtra", r_data["fn_defs"], r_data["tx_defs"], "_d")
    write_fn_file("xf1.vtra", x_data["fn_defs"], x_data["tx_defs"], "_f")
    write_fn_file("xd1.vtra", x_data["fn_defs"], x_data["tx_defs"], "_d")

    # 6. ft1.vtra & ftacc.vtra (chunked $if dispatch helpers — avoids E11210 on $const $arr of fn pointers)
    r_fn_names = [n for n, _ in r_data["fn_defs"]] or [f"{slug}_nf"]
    r_tx_names = [n for n, _, _, _ in r_data["tx_defs"]] or [f"{slug}_nt"]
    x_fn_names = [n for n, _ in x_data["fn_defs"]] or [f"{slug}_nf"]
    x_tx_names = [n for n, _, _, _ in x_data["tx_defs"]] or [f"{slug}_nt"]

    def emit_dispatch_group(f, tag, ret_ty, names, fallback):
        chunk = 64
        num_chunks = (len(names) + chunk - 1) // chunk
        for c in range(num_chunks):
            lo = c * chunk
            hi = min(len(names), lo + chunk)
            f.write(f"$fn: _disp_{tag}_{c}(i: uint64) -> {ret_ty} {{\n")
            for idx in range(lo, hi):
                f.write(f"    $if (i == {idx}) {{ $ret {names[idx]}; }}\n")
            f.write(f"    $ret {fallback};\n}}\n\n")
        f.write(f"$fn: {slug}_{tag}(i: uint64) -> {ret_ty} {{\n")
        for c in range(num_chunks):
            lo = c * chunk
            hi = min(len(names), lo + chunk)
            f.write(f"    $if (i < {hi}) {{ $ret _disp_{tag}_{c}(i); }}\n")
        f.write(f"    $ret {fallback};\n}}\n\n")

    with open(os.path.join(vlib_dir, "ft1.vtra"), "w") as f:
        f.write(f"""$lang: 6;
# ============================================================================
# ft1 ({rel_dir})
# ============================================================================
$import: ./t::{{ {pascal}Text, {slug}_nf, {slug}_nt }};
$import: ./bd;
$import: ./rf1;
$import: ./rd1;
$import: ./xf1;
$import: ./xd1;

""")
        emit_dispatch_group(f, "fn_r", fn_type, r_fn_names, f"{slug}_nf")
        emit_dispatch_group(f, "tx_r", tx_type, r_tx_names, f"{slug}_nt")
        emit_dispatch_group(f, "fn_x", fn_type, x_fn_names, f"{slug}_nf")
        emit_dispatch_group(f, "tx_x", tx_type, x_tx_names, f"{slug}_nt")
        f.write("$export: $all;\n")

    with open(os.path.join(vlib_dir, "ftacc.vtra"), "w") as f:
        f.write(f"""$lang: 6;
# ============================================================================
# ftacc ({rel_dir})
# ============================================================================
$import: ./t::{{ {pascal}Text, {slug}_nf, {slug}_nt }};
$import: ./ft1;

$export: $all;
""")

    # 7. vpi.vtra
    with open(os.path.join(vlib_dir, "vpi.vtra"), "w") as f:
        f.write(f"""$lang: 6;
# ============================================================================
# vpi ({rel_dir})
# ============================================================================
$import: ./t::{{ {pascal}Kind, {pascal}Text, {pascal}Pipe, {slug}_nf, {slug}_nt }};
$import: ./bd;
$import: ./ftacc;
$import: ./re1;
$import: ./xe1;

$const: uint32 {upper}_RULE_COUNT <- {r_data["count"]};
$const: uint32 {upper}_EXPR_COUNT <- {x_data["count"]};
$const: str {upper}_PKG_NAME <- "std_base_math_{slug}";

$export: $all;
""")

    # 8. lookups/sy_t.vtra
    with open(os.path.join(look_dir, "sy_t.vtra"), "w") as f:
        f.write(f"""$lang: 6;
$enum: {pascal}SymKind : uint8 {{
    Operator <- 0,
    Builtin <- 1,
    Impl <- 2,
    Planned <- 3,
    Draft <- 4,
    Missing <- 5
}}
$export: $all;
""")

    # 9. lookups/ix1.vtra
    def fmt_arr(items, per_line=8):
        if not items:
            return []
        lines = []
        for i in range(0, len(items), per_line):
            lines.append("    " + ", ".join(items[i:i+per_line]))
        return lines

    def write_num_arr(f, ty, name, vals):
        f.write(f"$const: $arr[{ty}, {len(vals)}] {name} <- [\n")
        svals = [str(v) for v in vals]
        f.write(",\n".join(fmt_arr(svals, 16)))
        f.write("\n];\n\n")

    def write_str_arr(f, name, vals):
        f.write(f"$const: $arr[str, {len(vals)}] {name} <- [\n")
        svals = [f'"{escape_vtra_str(v)}"' for v in vals]
        f.write(",\n".join(fmt_arr(svals, 4)))
        f.write("\n];\n\n")

    with open(os.path.join(look_dir, "ix1.vtra"), "w") as f:
        f.write(f"$lang: 6;\n# ix1 ({rel_dir})\n")
        write_num_arr(f, "uint8", "A_rkk_0", r_data["row_kk"])
        write_num_arr(f, "uint32", "A_rfi_0", r_data["row_fi"])
        write_num_arr(f, "uint32", "A_rdi_0", r_data["row_di"])
        write_num_arr(f, "uint32", "A_rpn_0", r_data["row_pn"])
        write_num_arr(f, "uint32", "A_rhd_0", r_data["row_hd"])
        write_num_arr(f, "uint8", "A_xkk_0", x_data["row_kk"])
        write_num_arr(f, "uint32", "A_xfi_0", x_data["row_fi"])
        write_num_arr(f, "uint32", "A_xdi_0", x_data["row_di"])
        write_num_arr(f, "uint32", "A_xpn_0", x_data["row_pn"])
        write_num_arr(f, "uint32", "A_xhd_0", x_data["row_hd"])
        write_str_arr(f, "A_pnt_0", pn_list)
        write_str_arr(f, "A_hdt_0", hd_list)
        f.write("$export: $all;\n")

    # 10. lookups/ia.vtra
    with open(os.path.join(look_dir, "ia.vtra"), "w") as f:
        f.write(f"""$lang: 6;
# ia ({rel_dir})
$import: ./ix1;

$fn: a_rkk(i: uint64) -> uint8 {{ $if (i < {len(r_data["row_kk"])}) {{ $ret A_rkk_0[i]; }} $ret 0; }}
$fn: a_rfi(i: uint64) -> uint32 {{ $if (i < {len(r_data["row_fi"])}) {{ $ret A_rfi_0[i]; }} $ret 0; }}
$fn: a_rdi(i: uint64) -> uint32 {{ $if (i < {len(r_data["row_di"])}) {{ $ret A_rdi_0[i]; }} $ret 0; }}
$fn: a_rpn(i: uint64) -> uint32 {{ $if (i < {len(r_data["row_pn"])}) {{ $ret A_rpn_0[i]; }} $ret 0; }}
$fn: a_rhd(i: uint64) -> uint32 {{ $if (i < {len(r_data["row_hd"])}) {{ $ret A_rhd_0[i]; }} $ret 0; }}
$fn: a_xkk(i: uint64) -> uint8 {{ $if (i < {len(x_data["row_kk"])}) {{ $ret A_xkk_0[i]; }} $ret 0; }}
$fn: a_xfi(i: uint64) -> uint32 {{ $if (i < {len(x_data["row_fi"])}) {{ $ret A_xfi_0[i]; }} $ret 0; }}
$fn: a_xdi(i: uint64) -> uint32 {{ $if (i < {len(x_data["row_di"])}) {{ $ret A_xdi_0[i]; }} $ret 0; }}
$fn: a_xpn(i: uint64) -> uint32 {{ $if (i < {len(x_data["row_pn"])}) {{ $ret A_xpn_0[i]; }} $ret 0; }}
$fn: a_xhd(i: uint64) -> uint32 {{ $if (i < {len(x_data["row_hd"])}) {{ $ret A_xhd_0[i]; }} $ret 0; }}
$fn: a_pnt(i: uint64) -> str {{ $if (i < {len(pn_list)}) {{ $ret A_pnt_0[i]; }} $ret ""; }}
$fn: a_hdt(i: uint64) -> str {{ $if (i < {len(hd_list)}) {{ $ret A_hdt_0[i]; }} $ret ""; }}

$export: $all;
""")

    # 11. lookups/vpi.vtra
    with open(os.path.join(look_dir, "vpi.vtra"), "w") as f:
        f.write(f"""$lang: 6;
# vpi ({rel_dir})
$import: ./sy_t::{{ {pascal}SymKind }};
$import: ./ia;

$const: str {upper}_LOOKUPS_NAME <- "std_math_{slug}_lookups";

$export: $all;
""")

    return {
        "rel_dir": rel_dir,
        "slug": slug,
        "rules": r_data["count"],
        "exprs": x_data["count"],
        "r_num_f": r_data["num_f_cnt"],
        "r_num_d": r_data["num_d_cnt"],
        "x_num_f": x_data["num_f_cnt"],
        "x_num_d": x_data["num_d_cnt"],
        "fn_unique": len(r_data["fn_defs"]) + len(x_data["fn_defs"]),
        "tx_unique": len(r_data["tx_defs"]) + len(x_data["tx_defs"]),
        "externs": extern_count,
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", action="append", help="Relative workbook dir (e.g. calculus/integral)")
    ap.add_argument("--domain", help="Filter by top-level domain (calculus, discrete, math, transforms)")
    args = ap.parse_args()

    workbooks = sorted(
        f for f in glob.glob(f"{ADV_MATH_ROOT}/**/*.xlsx", recursive=True)
        if not os.path.basename(f).startswith("~$")
    )
    selected = []
    for p in workbooks:
        rel_dir = os.path.dirname(os.path.relpath(p, ADV_MATH_ROOT))
        if rel_dir == "calculus/grad":
            continue
        if args.only and rel_dir not in args.only:
            continue
        if args.domain and rel_dir.split("/")[0] != args.domain:
            continue
        assert rel_dir in SLUG_MAP, f"Missing SLUG_MAP entry for {rel_dir}"
        selected.append((rel_dir, p))

    stats = []
    for rel_dir, p in selected:
        st = generate_package(rel_dir, p)
        stats.append(st)
        tot_cells = 2 * (st["rules"] + st["exprs"])
        num_cells = st["r_num_f"] + st["r_num_d"] + st["x_num_f"] + st["x_num_d"]
        pct = (100.0 * num_cells / tot_cells) if tot_cells else 0.0
        print(
            f"{st['rel_dir']:58s} | R={st['rules']:4d} X={st['exprs']:4d} | "
            f"num={num_cells:5d}/{tot_cells:5d} ({pct:5.1f}%) | "
            f"uniq={st['fn_unique']+st['tx_unique']:5d} | ext={st['externs']:2d}"
        )

    tot_r = sum(s["rules"] for s in stats)
    tot_x = sum(s["exprs"] for s in stats)
    tot_num = sum(s["r_num_f"] + s["r_num_d"] + s["x_num_f"] + s["x_num_d"] for s in stats)
    tot_cells = 2 * (tot_r + tot_x)
    pct = (100.0 * tot_num / tot_cells) if tot_cells else 0.0
    print(f"TOTAL: {len(stats)} packages | R={tot_r} X={tot_x} | num={tot_num}/{tot_cells} ({pct:.1f}%)")


if __name__ == "__main__":
    main()
