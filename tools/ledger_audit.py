#!/usr/bin/env python3
"""Audit docs/std/ledger against vetra/vdk/vre/vlib by definition names, kinds and parameter counts
(not by behaviour). usage: ledger_audit.py OUTPUT_DIR ; writes rows.tsv, regress.tsv, families.tsv, summary.txt.

Results of a row: found, other_width (only a double precision implementation of an f32 or long double
name), other_params (name matches, parameter count differs), not_exported (the module does not export it),
weak (name only evidence), stub,
missing, out_of_scope."""
import collections, glob, os, re, sys

if len(sys.argv) != 2:
    sys.exit(__doc__)
OUT = sys.argv[1]
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
L = ROOT + "/docs/std/ledger"
V = ROOT + "/vetra/vdk/vre/vlib"

# ---------------------------------------------------------------- definitions of vlib
DEF = re.compile(r'\$(fn|mtd|struct|enum|trait|static|const|type|macro|union)\b:?(?=([^\n]*))')
STUB = [re.compile(p) for p in (r"NOT_IMPLEMENTED|NotImplemented|not_implemented|Unimplemented",
                                r"^\s*\$ret\s+0\.0\s*/\s*0\.0\s*;\s*$")]
defs = collections.defaultdict(list)      # name -> [(package, kind, state, arity)]
members = collections.defaultdict(list)   # (type, name) -> same
pkgnames = collections.defaultdict(set)


def clean(text):
    return re.sub(r'("(?:\\.|[^"\\\n])*")|#[^\n]*', lambda m: m.group(1) or "", text)


def block(text, start, opening="{", closing="}"):
    """(begin, end) of the bracketed block that opens at or after start, or None."""
    i = text.find(opening, start)
    if i < 0:
        return None
    depth = 0
    for j in range(i, min(len(text), i + 300000)):
        if text[j] == opening:
            depth += 1
        elif text[j] == closing:
            depth -= 1
            if not depth:
                return i, j
    return None


def split_top(s):
    out, depth, cur = [], 0, ""
    for ch in s:
        depth += ch in "([{<"
        depth -= ch in ")]}>" and not cur.endswith("-")
        if ch == "," and depth <= 0:
            out.append(cur)
            cur = ""
        else:
            cur += ch
    out.append(cur)
    return [x.strip() for x in out if x.strip()]


_exports = {}


def exports(folder):
    """The explicit export list of the module of a folder (nearest vpi.vtra), or None when all is exported."""
    if folder not in _exports:
        d, found = folder, (None, set(), folder)
        while d.startswith(V):
            v = os.path.join(d, "vpi.vtra")
            if os.path.isfile(v):
                text = clean(open(v, encoding="utf-8", errors="replace").read())
                lists = re.findall(r"\$export\s*:\s*\{([^}]*)\}", text)
                if lists and not re.search(r"\$export\s*:\s*\$all", text):
                    found = (set(re.findall(r"\w+", " ".join(lists))),
                             set(re.findall(r"\$pub\s+\$module\s*:\s*(\w+)", text)), d)
                break
            d = os.path.dirname(d)
        _exports[folder] = found
    return _exports[folder]


for dp, _, names in os.walk(V):
    for fname in names:
        if not fname.endswith(".vtra"):
            continue
        pkg = os.path.relpath(dp, V)
        # macOS and Windows values: counted only for the libc rows of those platforms, never by name
        if pkg == "_base/os/libc_consts" and fname in ("darwin.vtra", "windows.vtra"):
            continue
        text = clean(open(os.path.join(dp, fname), encoding="utf-8", errors="replace").read())
        export, public, home = exports(dp)
        # a part file or sub folder that the module declares `$pub $module` is exported as a whole
        first = os.path.relpath(os.path.join(dp, fname), home).split(os.sep)[0]
        if first.removesuffix(".vtra") in public:
            export = None
        impls = []
        for m in re.finditer(r"\$impl\b:?\s*(?:<[^>]*>\s*)?([A-Za-z_]\w*)(?:\s*<[^{]*?>)?(?:\s+\$?for\s+([A-Za-z_]\w*))?[^{;]*\{", text):
            b = block(text, m.end() - 1)
            if b:
                impls.append((m.start(), b[1], m.group(2) or m.group(1)))
        # classes: their $mtd belong to the class, and the class itself is a type definition
        for m in re.finditer(r'\$cls\s*:?\s*\(\s*\$name\s*<-\s*"(\w+)"[^{]*\{', text):
            b = block(text, m.end() - 1)
            if b:
                impls.append((m.start(), b[1], m.group(1)))
                defs[m.group(1)].append((pkg, "struct", "ok", None))
                pkgnames[pkg].add(m.group(1))
        for m in DEF.finditer(text):
            kind, rest = m.group(1), m.group(2)
            if kind in ("const", "static"):
                q = re.search(r"([A-Za-z_]\w*)\s*(?:<-|;|=(?!=))", rest)
            else:
                q = re.match(r'\s*"?([A-Za-z_]\w*)', rest)
            if not q:
                continue
            name, state, arity = q.group(1), "ok", None
            owner = None
            for a, b, o in impls:
                if a < m.start() < b:
                    owner = o
            if kind in ("fn", "mtd"):
                par = block(text, m.end() + q.end(), "(", ")")
                if par:
                    params = split_top(text[par[0] + 1:par[1]])
                    arity = len([p for p in params if not re.match(r"[&$]?(mut\s+)?c?\$?s?lf\b", p)])
                    brace, semi = text.find("{", par[1]), text.find(";", par[1])
                    if brace >= 0 and not (0 <= semi < brace):
                        b = block(text, brace)
                        if b:
                            body = text[b[0] + 1:b[1]]
                            head = text[m.start():brace]
                            empty = not body.strip() and "->" in head and not re.search(r"->\s*void", head)
                            if body.count("\n") <= 6 and (empty or any(p.search(body) for p in STUB)):
                                state = "stub"
            if owner:
                members[(owner.lower(), name)].append((pkg, kind, state, arity))
            else:
                if export is not None and name not in export and state == "ok":
                    state = "hidden"
                defs[name].append((pkg, kind, state, arity))
                pkgnames[pkg].add(name)
            if kind == "struct":
                # fields, written `type name;` or `name: type`
                brace, semi = text.find("{", m.end()), text.find(";", m.end())
                b = block(text, m.end()) if brace >= 0 and not (0 <= semi < brace) else None
                if b:
                    for stmt in re.split(r"[;,\n]", re.sub(r"\[[^\]]*\]|<[^<>]*>", "", text[b[0] + 1:b[1]])):
                        if "$" in stmt or "(" in stmt or "{" in stmt:
                            continue
                        words = re.findall(r"\w+", stmt.split(":")[0] if ":" in stmt else stmt)
                        if words and (":" in stmt or len(words) > 1):
                            members[(name.lower(), words[-1])].append((pkg, "field", "ok", None))
            if kind == "enum":
                b = block(text, m.end())
                if b:
                    for v in re.findall(r"(?:^|,)\s*([A-Za-z_]\w*)\s*(?=[,\n({=]|$)", text[b[0] + 1:b[1]], re.M):
                        members[(name.lower(), v)].append((pkg, "variant", "ok", None))
                        pkgnames[pkg].add(v)

testids = set()
for dp, _, names in os.walk(ROOT + "/tests"):
    for fname in names:
        if fname.endswith((".vtra", ".table")):
            testids.update(re.findall(r"[A-Za-z_]\w*", open(os.path.join(dp, fname), errors="replace").read()))

# ---------------------------------------------------------------- renamed families
ALIAS = {"log10": ["log10", "log_ten", "log_base_ten"], "log2": ["log2", "log_two", "log_base_two"],
         "log1p": ["log1p", "log_one_plus"], "expm1": ["expm1", "exp_minus_one"], "exp2": ["exp2", "exp_base_two"],
         "exp10": ["exp10", "exp_base_ten"], "atan2": ["atan2", "atan_two"], "fabs": ["abs", "fabs"],
         "abs": ["abs"], "log": ["log", "ln"], "rint": ["rint"], "erfc_scaled": ["erfcx"]}
CMATH = set("""acos asin atan atan2 cos sin tan acosh asinh atanh cosh sinh tanh exp frexp ilogb ldexp log log10 modf
scalbn scalbln log1p log2 logb expm1 cbrt fabs hypot pow sqrt erf erfc lgamma tgamma ceil floor nearbyint rint lrint
llrint round lround llround trunc roundeven fmod remainder remquo copysign nan nextafter nexttoward fdim fmax fmin fma
exp2 exp10 sinpi cospi tanpi asinpi acospi atanpi atan2pi rootn powr pown compoundn nextup nextdown fmaximum fminimum
fmaximum_num fminimum_num fmaximum_mag fminimum_mag totalorder totalordermag getpayload setpayload setpayloadsig
fromfp ufromfp llogb canonicalize fpclassify isfinite isinf isnan isnormal signbit issubnormal issignaling iscanonical
isunordered iseqsig abs lerp midpoint beta riemann_zeta expint legendre assoc_legendre sph_legendre hermite
assoc_laguerre laguerre cyl_bessel_j cyl_bessel_i cyl_bessel_k cyl_neumann sph_bessel sph_neumann fadd fsub fmul fdiv
ffma fsqrt""".split())
NARROW = {"fadd", "fsub", "fmul", "fdiv", "ffma", "fsqrt"}
CCOMPLEX = set("cabs cacos cacosh carg casin casinh catan catanh ccos ccosh cexp cimag clog conj cpow cproj creal csin csinh csqrt ctan ctanh".split())
CSPECIAL = {"nextup": ["num_nextup"], "lrint": ["num_lrint"], "fadd": ["num_fadd_narrow"], "fsub": ["num_fsub_narrow"],
            "fmul": ["num_fmul_narrow"], "fdiv": ["num_fdiv_narrow"], "ffma": ["num_ffma_narrow"],
            "fsqrt": ["num_fsqrt_narrow"], "scalbln": ["num_scalbn"], "llrint": ["num_lrint"],
            "llround": ["num_lround"], "nan": ["num_nan_with_tag"]}
GO = {"abs": "abs", "copysign": "copysign", "dim": "fdim", "inf": "f_inf", "nan": "f_nan", "isnan": "isnan", "isinf": "isinf",
      "signbit": "signbit", "gamma": "tgamma", "lgamma": "lgamma", "nextafter": "nextafter", "pow": "pow", "sqrt": "sqrt",
      "mod": "fmod", "max": "fmax", "min": "fmin", "remainder": "remainder", "roundtoeven": "roundeven", "trunc": "trunc",
      "float64bits": "bits_of", "float64frombits": "from_bits", "ldexp": "ldexp", "frexp": "frexp", "modf": "modf",
      "fma": "fma", "cbrt": "cbrt", "ceil": "ceil", "floor": "floor", "round": "round", "hypot": "hypot",
      "log1p": "log1p", "log10": "log10", "log2": "log2", "expm1": "expm1", "exp2": "exp2", "logb": "logb",
      "ilogb": "ilogb", "erf": "erf", "erfc": "erfc", "exp": "exp", "log": "log", "atan2": "atan2"}
for _n in "acos asin atan acosh asinh atanh cos sin tan cosh sinh tanh".split():
    GO[_n] = _n
BESSEL = {"j0": "cyl_bessel_j", "j1": "cyl_bessel_j", "jn": "cyl_bessel_j", "y0": "cyl_neumann",
          "y1": "cyl_neumann", "yn": "cyl_neumann"}
GOCMPLX = {"abs": "cabs", "phase": "carg", "exp": "cexp", "log": "clog", "sqrt": "csqrt", "pow": "cpow", "sin": "csin",
           "cos": "ccos", "tan": "ctan", "sinh": "csinh", "cosh": "ccosh", "tanh": "ctanh", "asin": "casin",
           "acos": "cacos", "atan": "catan", "asinh": "casinh", "acosh": "cacosh", "atanh": "catanh", "conj": "conj",
           "cot": "ccot", "inf": "cinf", "nan": "cnan", "isinf": "cisinf", "log10": "clog10", "polar": "cpolar",
           "rect": "crect", "isfinite": "cisfinite", "isclose": "cisclose"}
GOCMPLX_NAMES = {"isnan": "cisnan_not_inf"}
PYCMATH_NAMES = {"isnan": "cisnan"}
PY = {"fabs": "fabs", "gamma": "tgamma", "factorial": "factorial", "isfinite": "isfinite", "isinf": "isinf",
      "isnan": "isnan", "inf": "f_inf", "nan": "f_nan", "pi": "pi_v", "e": "e_v", "tau": "tau_v"}
FORTRAN = {"abs": ["fabs"], "iabs": ["scalar:integer_abs"], "dabs": ["fabs"], "aint": ["trunc"], "dint": ["trunc"],
           "anint": ["round"], "dnint": ["round"], "nint": ["lround"], "idnint": ["lround"], "ceiling": ["ceil"],
           "floor": ["floor"], "dim": ["fdim"], "ddim": ["fdim"], "mod": ["fmod"], "dmod": ["fmod"], "amod": ["fmod"],
           "modulo": ["scalar:floor_modulo"], "sign": ["copysign"], "dsign": ["copysign"], "gamma": ["tgamma"],
           "log_gamma": ["lgamma"], "bessel_j0": ["cyl_bessel_j"], "bessel_j1": ["cyl_bessel_j"],
           "bessel_jn": ["cyl_bessel_j"], "bessel_y0": ["cyl_neumann"], "bessel_y1": ["cyl_neumann"],
           "bessel_yn": ["cyl_neumann"], "alog": ["log"], "dlog": ["log"], "alog10": ["log10"], "dlog10": ["log10"],
           "conjg": ["conj"], "cabs": ["cabs"], "cexp": ["cexp"], "clog": ["clog"], "csin": ["csin"], "ccos": ["ccos"],
           "csqrt": ["csqrt"], "max": ["fmax"], "min": ["fmin"], "dmax1": ["fmax"], "dmin1": ["fmin"],
           "nearest": ["nextafter"], "popcnt": ["=math_popcount_u64"], "leadz": ["=math_leading_zeros_u64"],
           "trailz": ["=math_trailing_zeros_u64"], "dot_product": ["=vmat_dot_product", "=vmat_dot"],
           "matmul": ["=vmat_matmul"], "transpose": ["=vmat_transpose"],
           "ieee_is_nan": ["isnan"], "ieee_is_finite": ["isfinite"], "ieee_is_normal": ["isnormal"],
           "ieee_copy_sign": ["copysign"], "ieee_fma": ["fma"], "ieee_logb": ["logb"], "ieee_next_after": ["nextafter"],
           "ieee_next_up": ["nextup"], "ieee_next_down": ["nextdown"], "ieee_rem": ["remainder"], "ieee_rint": ["rint"],
           "ieee_scalb": ["scalbn"], "ieee_signbit": ["signbit"], "ieee_unordered": ["isunordered"],
           "ieee_max_num": ["fmaximum_num"], "ieee_min_num": ["fminimum_num"], "ieee_max_num_mag": ["fmaximum_mag"],
           "ieee_min_num_mag": ["fminimum_mag"]}
for _n in "acos asin atan atan2 cos sin tan acosh asinh atanh cosh sinh tanh exp log log10 sqrt erf erfc hypot sinpi cospi tanpi asinpi acospi atanpi atan2pi erfc_scaled".split():
    FORTRAN.setdefault(_n, [_n])
for _d, _b in (("dacos", "acos"), ("dasin", "asin"), ("datan", "atan"), ("datan2", "atan2"), ("dcos", "cos"), ("dcosh", "cosh"),
               ("dexp", "exp"), ("dsin", "sin"), ("dsinh", "sinh"), ("dsqrt", "sqrt"), ("dtan", "tan"), ("dtanh", "tanh")):
    FORTRAN[_d] = [_b]


def targets(base, width):
    """Names that would implement `base`; width 64, 32 or complex. A leading = is an exact name."""
    if base.startswith("fortran:"):
        return [t for b in FORTRAN[base[8:]] for t in targets(b, width)]
    if base.startswith("scalar:"):
        return [base]
    if base.startswith("="):
        return [base[1:]]
    names = ALIAS.get(base, [base])
    out = list(CSPECIAL.get(base, []))
    if width == 32:
        return ["scalar:%s_single" % n for n in names] + ["num_%s_f32" % n for n in names] + ["math_%s_f32" % n for n in names]
    out += ["num_%s" % n for n in names] + ["math_%s_f64" % n for n in names] + ["scalar:%s" % n for n in names]
    return out


def family(lang, unit, name, kind):
    """(family, base, width) when the row belongs to a renamed family."""
    n = re.sub(r"^std::", "", re.sub(r"<[^<>]*>|\([^()]*\)", "", name)).strip()
    if lang in ("c", "cpp") and kind in ("function", "macro", "template") and unit in ("math.h", "complex.h", "tgmath.h", "stdlib.h", "cmath", "complex", "cstdlib"):
        cbase = CCOMPLEX | CMATH
        m = re.fullmatch(r"(\w+?)(f16|f32x|f64x|f128|f32|f64|f|l)?", n)
        for base, suffix in ((n, None), (m.group(1), m.group(2)) if m else (n, None)):
            if base in cbase:
                if unit in ("stdlib.h", "cstdlib") and base != "abs":
                    continue
                if base in NARROW and suffix:
                    return ("c math, narrowing", base, "other")
                width = 64 if suffix in (None, "f64") else 32 if suffix in ("f", "f32") else "other"
                return ("c complex" if base in CCOMPLEX else "c math", base, width)
        return None
    low = n.lower()
    if lang == "fortran" and n in FORTRAN and kind in ("function", "intrinsic"):
        return ("fortran intrinsics", "fortran:" + n, 64)
    if lang == "go" and unit == "math" and kind == "function":
        if low in BESSEL:
            return ("go math", BESSEL[low], 64)
        if low in GO:
            return ("go math", GO[low], 64)
    if lang == "go" and unit == "math/cmplx" and kind == "function":
        return ("go math/cmplx", {**GOCMPLX, **GOCMPLX_NAMES}.get(low, "cmplx_" + low), 64)
    if lang == "python" and unit == "math" and (n in CMATH or n in PY):
        return ("python math", PY.get(n, n), 64)
    if lang == "python" and unit == "cmath" and kind == "function":
        return ("python cmath", {**GOCMPLX, **PYCMATH_NAMES}.get(n, "cmplx_" + n), 64)
    if lang == "javascript" and unit == "Math" and kind in ("function", "method") and (n in CMATH or n in ("max", "min", "sign")):
        return ("javascript Math", {"max": "fmax", "min": "fmin"}.get(n, n), 64)
    m = re.fullmatch(r"(?:core|std)::(?:primitive::)?f(32|64)(?:::math)?", unit)
    if lang == "rust" and m and kind in ("function", "method"):
        leaf = n.split("::")[-1]
        base = {"ln": "log", "ln_1p": "log1p", "exp_m1": "expm1", "powf": "pow", "abs": "fabs", "mul_add": "fma",
                "gamma": "tgamma", "ln_gamma": "lgamma", "is_nan": "isnan", "is_infinite": "isinf",
                "is_finite": "isfinite", "is_normal": "isnormal", "max": "fmax", "min": "fmin",
                "round_ties_even": "roundeven", "next_up": "nextup", "next_down": "nextdown", "copysign": "copysign"}.get(leaf, leaf)
        if base in CMATH or base == "fabs":
            return ("rust f%s" % m.group(1), base, int(m.group(1)))
    return None


def definition(target):
    """The usable definitions of a family target, restricted to the math packages."""
    if target.startswith("scalar:"):
        return target[7:], [d for d in defs.get(target[7:], []) if d[0] == "stdlib/math/scalar"]
    return target, [d for d in defs.get(target, []) if d[0].startswith("stdlib/math")]


# ---------------------------------------------------------------- matching
UPPER = {"constant", "macro", "enumerator", "variable"}
GENERIC = {"new", "get", "set", "len", "add", "error", "next", "reset", "close", "string", "size", "name", "value", "type",
           "count", "init", "open", "read", "write", "start", "stop", "clear", "run", "update", "copy"}
FUNCTIONISH = {"function", "method", "intrinsic", "iterator", "algorithm", "property", "decorator", "operator", "syscall"}
VALUEISH = {"constant", "variable", "enumerator"}
TYPEISH = {"class", "struct", "type", "typedef", "enum", "trait", "interface", "exception", "container"}
prefix = {}
for p, ns in pkgnames.items():
    c = collections.Counter(n.split("_")[0] + "_" for n in ns if "_" in n)
    if c and c.most_common(1)[0][1] >= max(3, 0.4 * len(ns)):
        prefix[p] = c.most_common(1)[0][0]


def compatible(row_kind, def_kind):
    if row_kind in FUNCTIONISH:
        return def_kind in ("fn", "mtd", "macro") or (row_kind == "property" and def_kind in ("const", "static"))
    if row_kind in VALUEISH:
        return def_kind in ("const", "static", "variant", "fn", "mtd") if row_kind == "variable" else def_kind in ("const", "static", "variant")
    if row_kind == "macro":
        return def_kind in ("const", "static", "variant", "fn", "macro")
    if row_kind in TYPEISH:
        return def_kind in ("struct", "enum", "trait", "type", "union", "variant")
    return row_kind == "template"


def snake(x):
    return re.sub(r"(?<=[a-z0-9])(?=[A-Z])", "_", x).lower()


def strip_name(n):
    n = re.sub(r"^(struct|union|enum)\s+", "", n).replace("<init>", "new")
    for _ in range(4):
        n = re.sub(r"<[^<>]*>|\([^()]*\)", "", n)
    return re.sub(r"^std::", "", n).strip()


def candidates(lang, unit, name, kind, vname):
    n = strip_name(name)
    parts = [p for p in re.split(r"::|\.", n) if p]
    if not parts:
        return [], [], "", []
    leaf = parts[-1]
    up = [p for p in re.split(r"::|\.|/", strip_name(unit)) if p]
    parent = parts[-2] if len(parts) > 1 else (up[-1] if up else "")
    q = []
    if parent:
        q.append(snake(re.sub(r"\W", "_", parent)) + "_" + snake(leaf))
    if unit:
        q.append(snake(re.sub(r"[./:]+", "_", re.sub(r"[^\w./:]", "_", strip_name(unit)))) + "_" + snake(leaf))
    if lang in ("c", "cpp"):
        q.append("c_" + snake(leaf))
        if kind in UPPER:
            q.append("C_" + leaf)
    if kind in UPPER:
        q += [x.upper() for x in q]
    if vname and lang == "python":
        q.append(vname)
    member = kind in ("method", "property") or len(parts) > 1
    plain = [leaf, snake(leaf)]
    if kind in UPPER:
        plain.append(leaf.upper())
    if unit == "elf.h":
        plain.append("ELF_" + leaf)
    if vname and lang != "python":
        plain.append(vname)

    def dedup(xs):
        return [x for i, x in enumerate(xs) if re.fullmatch(r"[A-Za-z_]\w*", x or "") and x not in xs[:i]]
    return dedup(q), [] if member else dedup(plain), parent, [leaf, snake(leaf)]


RANK = {"found": 0, "other_width": 1, "other_params": 2, "not_exported": 3, "weak": 4, "stub": 5}


def judge(entry, kind, arity, how, leaf):
    pkg, dkind, state, darity = entry
    if dkind == "field":     # a C struct member row against the field of the struct of that name
        return "found" if kind == "variable" and how == "method" else "weak"
    if state == "stub":
        return "stub"
    if not compatible(kind, dkind):
        return "weak"
    if how == "method" and pkg == "_base/os/elf_format" and kind == "variable":
        return "found"       # a union member of a C struct, folded into the struct as a method
    if how == "method" or (how in ("hinted", "recorded") and leaf.lower() in GENERIC):
        return "weak"
    if state == "hidden":
        return "not_exported"
    if kind == "function" and arity.isdigit() and darity is not None and int(arity) != darity:
        return "other_params"
    return "found"


# Functions that exist in vlib under another name, checked by hand. A spec is "leaf" or "leaf=target"; the group gives
# the target pattern. "~" marks a different contract (byte offsets for character offsets, one pattern kind only, another
# result shape) and counts as other_params, not as found. "m:x" is the method x of VetraStr.
def alias(spec):
    out = {}
    for pattern, words in spec:
        for w in words.split():
            diff = w.startswith("~")
            leaf, _, target = w.lstrip("~").partition("=")
            out[leaf] = (target or pattern % leaf, diff)
    return out


PY_TEXT = alias([("sm_%s", "~count ~find ~rfind ~index ~rindex ~startswith ~endswith strip lstrip rstrip istitle translate maketrans ~split=sm_split_next ~rsplit=sm_split_next ~splitlines=sm_split_next"),
                 ("sv_%s", "partition rpartition zfill"), ("ascii_%s", "~expandtabs"),
                 ("text_%s", "capitalize title center isalpha=text_is_alpha isdecimal=text_is_decimal_digits isnumeric=text_is_numeric "
                             "isalnum=text_is_alnum isspace=text_is_space isprintable=text_is_printable isascii=text_is_ascii isupper=text_is_upper "
                             "islower=text_is_lower isidentifier=text_is_identifier swapcase=text_swap_case ljust=text_pad_end rjust=text_pad_start "
                             "removeprefix=text_remove_prefix removesuffix=text_remove_suffix"),
                 ("m:%s", "casefold lower=m:to_lower upper=m:to_upper"), ("strings_%s", "replace")])
PY_BYTES = dict(PY_TEXT, **alias([("sm_%s", "~hex=sm_bytes_hex fromhex=sm_bytes_fromhex")]))
JS_STRING = alias([("m:%s", "startsWith=m:starts_with endsWith=m:ends_with includes=m:contains repeat toLowerCase=m:to_lower "
                            "toUpperCase=m:to_upper trim trimStart=m:trim_start trimEnd=m:trim_end trimLeft=m:trim_start trimRight=m:trim_end"),
                   ("text_%s", "~charAt=text_char_at ~codePointAt=text_char_at ~padStart=text_pad_start ~padEnd=text_pad_end ~slice=text_slice_chars "
                               "~substring=text_slice_chars"),
                   ("%s", "concat=str_concat ~indexOf=strings_index ~lastIndexOf=strings_last_index ~replace=strings_replace "
                          "~replaceAll=strings_replace_all ~split=strings_split ~normalize=unicode_normalize")])
RUST_STR = alias([("m:%s", "as_bytes len is_empty chars char_indices lines contains starts_with ends_with split_whitespace trim trim_start trim_end "
                           "trim_left=m:trim_start trim_right=m:trim_end to_uppercase=m:to_upper to_lowercase=m:to_lower repeat is_char_boundary "
                           "floor_char_boundary ceil_char_boundary encode_utf16=m:to_utf16 make_ascii_uppercase make_ascii_lowercase escape_debug "
                           "~find ~rfind ~split ~split_once ~rsplit_once ~strip_prefix ~strip_suffix ~replace ~get=m:get_slice new with_capacity "
                           "capacity reserve shrink_to_fit clear push push_str pop truncate into_bytes"),
                  ("%s", "from_utf8 from_utf8_unchecked from_utf8_lossy from_utf16 from_utf16_lossy is_ascii=text_is_ascii "
                         "~split_inclusive=text_split_after ~splitn=strings_split_n ~rsplitn=text_split_limited_from_end ~replacen=text_replace_limited "
                         "~trim_matches=strings_trim_func ~match_indices=text_match_offsets")])
RUST_CHAR = alias([("char32_%s", "is_ascii is_ascii_digit is_ascii_uppercase is_ascii_lowercase is_ascii_alphabetic=char32_is_ascii_alphabetic "
                                 "is_ascii_hexdigit is_ascii_punctuation is_whitespace is_control is_uppercase is_lowercase is_alphabetic is_numeric "
                                 "is_alphanumeric to_ascii_uppercase to_ascii_lowercase eq_ignore_ascii_case len_utf8 len_utf16 to_digit from_digit "
                                 "from_u32 ~encode_utf8 ~encode_utf16 to_uppercase=char32_to_uppercase_full to_lowercase=char32_to_lowercase_full"),
                   ("unicode_%s", "is_titlecase=unicode_is_title")])
JAVA_STRING = alias([("m:%s", "isEmpty=m:is_empty contains endsWith=m:ends_with startsWith=m:starts_with isBlank=m:is_blank strip=m:trim "
                              "stripLeading=m:trim_start stripTrailing=m:trim_end toLowerCase=m:to_lower toUpperCase=m:to_upper repeat"),
                     ("%s", "concat=str_concat ~charAt=text_char_at ~length=m:char_count ~compareTo=strings_compare ~indexOf=strings_index "
                            "~lastIndexOf=strings_last_index ~replace=strings_replace_all ~join=strings_join")])
JAVA_CHAR = alias([("unicode_%s", "isDigit=unicode_is_digit isLetter=unicode_is_letter isLowerCase=unicode_is_lower isUpperCase=unicode_is_upper "
                                  "isTitleCase=unicode_is_title toUpperCase=unicode_to_upper toLowerCase=unicode_to_lower "
                                  "toTitleCase=unicode_to_title ~isWhitespace=unicode_is_space")])


def methods(owner, words):
    return [("t:" + owner + ".%s", words)]


VEC = alias([("list_%s", "extend_from_within extend_from_slice=list_extend truncate clear ~insert=list_insert_at ~remove=list_remove_at "
                         "swap_remove splice drain split_off extract_if retain pop_if resize resize_with fill fill_with from_fn "
                         "clone_from_slice=list_copy_into copy_from_slice=list_copy_into copy_within reverse rotate_left=list_rotate_front "
                         "rotate_right=list_rotate_back first last ~get first_chunk last_chunk split_at split_first split_last starts_with ends_with "
                         "strip_prefix strip_suffix trim_prefix trim_suffix contains chunks rchunks=list_chunks_from_end chunk_by ~split=list_split_where "
                         "concat join repeat ~sort_by=list_sort_by sort=list_sort sort_unstable=list_sort sort_unstable_by=list_sort_by "
                         "is_sorted_by ~binary_search_by=list_search_by ~binary_search_by_key=list_search_by_key ~select_nth_unstable_by=list_select_nth_by "
                         "~select_nth_unstable_by_key=list_select_nth_by_key dedup dedup_by dedup_by_key partition_dedup partition_dedup_by "
                         "partition_point sort_by_key sort_by_cached_key sort_unstable_by_key=list_sort_by_key chunks_exact=list_exact_chunks "
                         "rchunks_exact=list_exact_chunks_from_end swap=list_exchange get_disjoint_mut=list_get_disjoint iter_any=list_any")])
VEC_DEQUE = alias(methods("ChunkedDeque", "len is_empty push_front push_back pop_front pop_back front back ~get=ChunkedDeque.at ~insert ~remove=ChunkedDeque.erase clear"))
HASH_MAP = alias(methods("HashMap", "new len is_empty get get_key_value contains_key insert try_insert remove remove_entry ~get_mut=HashMap.modify "
                                    "retain clear drain extend entry keys values get_disjoint_mut=HashMap.get_many"))
BINARY_HEAP = alias(methods("BinaryHeap", "new from=BinaryHeap.from_vec len is_empty push peek pop"))
GO_SLICES = alias([("list_%s", "~BinarySearch=list_search_by ~BinarySearchFunc=list_search_by ~Chunk=list_chunks Clone=list_duplicate "
                               "~CompactFunc=list_dedup_by ~Compact=list_dedup Compare=list_compare CompareFunc=list_compare_by Concat=list_concat "
                               "Contains=list_contains ContainsFunc=list_any ~Delete=list_drain ~DeleteFunc=list_retain Equal=list_equal "
                               "EqualFunc=list_equal_by ~Index=list_index_of ~IndexFunc=list_find_index ~Insert=list_splice "
                               "IsSortedFunc=list_is_sorted_by ~Max=list_max_by ~MaxFunc=list_max_by ~Min=list_min_by ~MinFunc=list_min_by "
                               "Repeat=list_repeat ~Replace=list_splice Reverse=list_reverse Sort=list_sort ~SortFunc=list_sort_by "
                               "~SortStableFunc=list_sort_by ~Sorted=list_sorted_by SortedFunc=list_sorted_by SortedStableFunc=list_sorted_by")])
GO_HEAP = alias([("heapq_%s", "Init=heapq_heapify Push=heapq_heappush Pop=heapq_heappop Fix=heapq_fix Remove=heapq_remove")])
PY_LIST = alias([("list_%s", "~append=list_extend count ~insert=list_insert_at ~index=list_index_of ~pop=list_remove_at ~remove=list_remove_at "
                             "copy=list_duplicate clear extend reverse sort")])
PY_DICT = alias(methods("HashMap", "clear get keys values ~pop=HashMap.remove ~update=HashMap.extend ~items=HashMap.entries"))
PY_SET = alias(methods("HashSet", "add=HashSet.insert clear discard=HashSet.remove ~remove ~pop=HashSet.take issubset=HashSet.is_subset "
                                  "issuperset=HashSet.is_superset isdisjoint=HashSet.is_disjoint union intersection difference "
                                  "symmetric_difference ~update=HashSet.extend"))
JS_ARRAY = alias([("list_%s", "concat every=list_every some=list_any filter find=list_find findLast=list_find_last ~findIndex=list_find_index "
                              "~findLastIndex=list_find_index_from_end flat flatMap=list_flat_map forEach=list_for_each includes=list_contains "
                              "~indexOf=list_index_of ~lastIndexOf=list_last_index_of join ~map=list_map reduce=list_fold "
                              "reduceRight=list_reduce_from_end ~reverse ~slice=list_copy_range ~sort=list_sort_by ~splice toReversed=list_reversed "
                              "toSorted=list_sorted_by toSpliced=list_spliced with=list_with_item ~copyWithin=list_copy_within fill shift=list_remove_at "
                              "~unshift=list_prepend ~at=list_get")])
JS_SET = alias(methods("HashSet", "add=HashSet.insert clear delete=HashSet.remove has=HashSet.contains union intersection difference "
                                  "symmetricDifference=HashSet.symmetric_difference isSubsetOf=HashSet.is_subset isSupersetOf=HashSet.is_superset "
                                  "isDisjointFrom=HashSet.is_disjoint"))
JS_MAP = alias(methods("HashMap", "clear delete=HashMap.remove get has=HashMap.contains_key set=HashMap.insert keys values entries"))


CPP_ALGO = alias([("stl_%s", "copy=stl_copy fill=stl_fill transform=stl_transform reverse=stl_reverse count=stl_count find=stl_find "
                              "unique=stl_unique shuffle=stl_shuffle sample=stl_sample next_permutation prev_permutation "
                              "equal=stl_equal search=stl_search sort=stl_sort stable_sort lower_bound upper_bound equal_range binary_search "
                              "merge partition=stl_partition is_sorted=stl_is_sorted gcd lcm midpoint"),
                  ("%s", "copy_if copy_n copy_backward move=move_range move_backward fill_n generate generate_n replace=replace_val replace_if "
                         "replace_copy swap_ranges iter_swap reverse_copy remove=remove_val remove_if remove_copy unique_copy rotate_copy "
                         "rotate=rotate shift_left shift_right is_permutation for_each for_each_n all_of any_of none_of count_if find_if find_if_not find_end "
                         "find_first_of adjacent_find mismatch lexicographical_compare lexicographical_compare_three_way=lexicographical_compare_3way "
                         "search_n accumulate reduce transform_reduce inclusive_scan exclusive_scan transform_inclusive_scan "
                         "transform_exclusive_scan adjacent_difference inner_product partial_sum iota=iota_fill is_partitioned stable_partition "
                         "partition_copy partition_point partial_sort partial_sort_copy nth_element is_sorted_until inplace_merge includes "
                         "set_union set_intersection set_difference set_symmetric_difference min_element max_element minmax_element clamp=try_clamp "
                         "make_heap push_heap pop_heap sort_heap is_heap is_heap_until")])
ITER = alias([("iter_%s", "map filter filter_map map_while flat_map flatten inspect take skip step_by take_while skip_while=iter_drop_while "
                          "enumerate zip chain cycle intersperse intersperse_with scan count last nth fold try_fold for_each reduce sum "
                          "product=iter_product_value any all find find_map position rposition=iter_position_last max min max_by min_by "
                          "max_by_key=iter_max_by_key min_by_key=iter_min_by_key partition partition_in_place is_partitioned is_sorted "
                          "is_sorted_by is_sorted_by_key eq=iter_equal ne=iter_not_equal eq_by=iter_equal_by ge=iter_is_greater_equal "
                          "le=iter_is_less_equal collect try_find try_reduce peekable collect_into drop=iter_skip some=iter_any "
                          "every=iter_all flatMap=iter_flat_map forEach=iter_for_each toArray=iter_collect")])
PY_FUNCTOOLS = alias([("%s", "reduce=iter_reduce")])
PY_ITERTOOLS = alias([("%s", "~tee=iter_fork")])
PY_OPERATOR = alias([("operator_%s", "countOf=operator_count_of indexOf=operator_index_of")])


GO_TIME = alias([("DateTimeUtc_%s", "~Weekday=DateTimeUtc_weekday ~YearDay=DateTimeUtc_ordinal_day ~AddDate=DateTimeUtc_add_days "
                                   "~Format=DateTimeUtc_to_iso8601 UnixNano=DateTimeUtc_to_unix_nanos"),
                 ("%s", "~Now=DateTimeUtc_now ~ParseDuration=time_parse_human_duration ~Parse=time_parse_datetime ~Date=DateTimeUtc_from_civil "
                        "~Since=Instant_elapsed ~Sleep=time_sleep ~NewTicker=Interval_new ~NewTimer=Deadline_after")])
RUST_DURATION = alias([("TimeDuration_%s", "new as_secs as_millis as_micros as_nanos from_secs from_millis from_micros from_nanos is_zero "
                                           "subsec_nanos subsec_micros subsec_millis checked_add checked_sub saturating_add saturating_sub "
                                           "abs_diff ~from_mins ~from_hours ~from_days ~from_weeks ~checked_mul=TimeDuration_mul_u32 "
                                           "~checked_div=TimeDuration_div_u32 ~from_secs_f64=TimeDuration_from_secs_f64 as_secs_f64 as_secs_f32 as_millis_f64 as_millis_f32 ~mul_f64 ~mul_f32 ~div_f64 ~div_f32 ~div_duration_f64 ~try_from_secs_f64=TimeDuration_from_secs_f64 ~try_from_secs_f32=TimeDuration_from_secs_f32 "
                                           "~from_secs_f32=TimeDuration_from_secs_f32 saturating_mul from_nanos_u128")])


# system call wrappers; the C and Python contracts differ in how errors and buffers travel
SYSCALLS = alias([("os_sys_%s", " ".join("~" + w for w in "accept access bind chdir chmod chown chroot clock_gettime close copy_file_range dup eventfd exit fallocate fchdir fchown fdatasync flock fork fstat fsync ftruncate getcwd getdents getegid geteuid getgid getloadavg getpgid getpgrp getpid getppid getrandom getrlimit getrusage getsid getuid getxattr ioctl isatty kill killpg lchown link listen lockf lseek lstat mkdir mkfifo mknod mmap mprotect munmap nice open pathconf pidfd_open pipe poll prlimit raise read readlink realpath recv removedirs rename renames rmdir sched_yield send sendfile setns setpgid setrlimit setsid setxattr shutdown sigaction socket socketpair stat statvfs symlink sync sysconf system tcgetpgrp tcsetpgrp timerfd_create truncate umask uname unlink unshare wait waitid write makedirs cpu_count get_blocking set_blocking get_inheritable set_inheritable times memfd_create getlogin_uid".split()))])


PY_BASE64 = alias([("enc_%s", "~b64encode=enc_b64_encode ~b64decode=enc_b64_decode ~standard_b64encode=enc_b64_encode "
                             "~standard_b64decode=enc_b64_decode ~urlsafe_b64encode=enc_b64_encode_with ~urlsafe_b64decode=enc_b64_decode_with "
                             "~b32encode=enc_b32_encode ~b32decode=enc_b32_decode ~b32hexencode=enc_b32_encode ~b32hexdecode=enc_b32_decode "
                             "~b16encode=enc_hex_encode ~b16decode=enc_hex_decode ~b85encode=enc_b85_encode ~b85decode=enc_b85_decode "
                             "~z85encode=enc_z85_encode ~z85decode=enc_z85_decode ~encodebytes=enc_b64_encode ~decodebytes=enc_b64_decode")])
PY_BINASCII = alias([("enc_%s", "~b2a_base64=enc_b64_encode ~a2b_base64=enc_b64_decode ~hexlify=enc_hex_encode ~unhexlify=enc_hex_decode "
                               "~b2a_hex=enc_hex_encode ~a2b_hex=enc_hex_decode ~crc32 ~crc_hqx ~b2a_qp=enc_qp_encode ~a2b_qp=enc_qp_decode "
                               "~b2a_uu=enc_uu_encode ~a2b_uu=enc_uu_decode")])
GO_HEX = alias([("enc_%s", "~EncodeToString=enc_hex_encode ~DecodeString=enc_hex_decode ~Encode=enc_hex_encode ~Decode=enc_hex_decode "
                          "~Dump=enc_hexdump")])
PY_RANDOM = alias([("variate_%s", "~betavariate=variate_beta ~binomialvariate=variate_binomial ~expovariate=variate_exponential "
                                  "~gammavariate=variate_gamma ~gauss=variate_normal ~normalvariate=variate_normal "
                                  "~lognormvariate=variate_log_normal ~paretovariate=variate_pareto ~triangular=variate_triangular "
                                  "~weibullvariate=variate_weibull")])


PY_HASHLIB = alias([("hashlib_%s", "sha1 sha3_224 sha3_384 sha3_512 shake_128 shake_256 ~sha224 ~sha3_256")])


BYTE_ORDER = alias([("net_%s", "htonl htons ntohl ntohs")])
C_INET = alias([("%s", "~inet_pton=netip_parse_addr ~inet_aton=netip_parse_addr ~inet_ntop=ip_format ~inet_ntoa=ip_format "
                       "~getaddrinfo=net_lookup_ip ~gethostbyname=net_lookup_ip"), ("net_%s", "htonl htons ntohl ntohs")])
PY_SOCKET = alias([("%s", "~inet_pton=netip_parse_addr ~inet_aton=netip_parse_addr ~inet_ntop=ip_format ~inet_ntoa=ip_format "
                          "~getaddrinfo=net_lookup_ip ~gethostbyname=net_lookup_ip"), ("net_%s", "htonl htons ntohl ntohs")])
PY_IPADDRESS = alias([("%s", "~ip_address=netip_parse_addr ~ip_network=netip_parse_prefix")])
GO_NET = alias([("%s", "~ParseIP=netip_parse_addr ~ParseCIDR=netip_parse_prefix ~JoinHostPort=net_join_host_port ~LookupIP=net_lookup_ip "
                       "~LookupHost=net_lookup_ip ~ParseAddr=netip_parse_addr ~ParsePrefix=netip_parse_prefix "
                       "~ParseAddrPort=netip_parse_addr_port")])


LIBC_CONSTS = {p: {} for p in ("linux", "darwin", "windows")}
for _p in LIBC_CONSTS:
    _f = V + "/_base/os/libc_consts/%s.vtra" % _p
    if os.path.exists(_f):
        for _m in re.finditer(r"^\$const: \w+ (\w+) <-", open(_f).read(), re.M):
            LIBC_CONSTS[_p][_m.group(1)] = [("_base/os/libc_consts", "const", "ok", None)]
# Linux names that vlib already declared elsewhere were not declared again by the generator
for _n, _d in defs.items():
    for _x in _d:
        if _x[0].startswith("_base/") and _x[1] in ("const", "static"):
            LIBC_CONSTS["linux"].setdefault(_n, [_x])
            break


# the module of tools/gen_rust_libc_vtra.py that holds the values of a libc unit's platform
def libc_platform(unit):
    parts = unit.split("::")[1:]
    if parts[:1] == ["windows"]:
        return "windows"
    if parts[:3] == ["unix", "bsd", "apple"]:
        return "darwin"
    linux = ["unix", "linux_like", "linux", "gnu", "b64", "x86_64"]
    general = [["unix"], ["unix", "linux_like"], ["unix", "linux_like", "linux_l4re_shared"]] + [linux[:n] for n in (3, 4, 5)]
    if not parts or parts in general or parts[:6] == linux:
        return "linux"
    return None


# constants generated per unit under ports/<language>; line 2 of a module names its unit
PORT_CONSTS = {}
for _f in glob.glob(V + "/ports/*/*.vtra"):
    _lines = open(_f).read().split("\n")
    _m = re.match(r"# \S+ : constants of (\S+) (\S+)\. Generated", _lines[1])
    if _m:
        _names = {l.split()[2] for l in _lines if l.startswith("$const: ")}
        PORT_CONSTS[_m.group(1), _m.group(2)] = (os.path.relpath(os.path.dirname(_f), V), _names)


# name matches that tools/verify_consts.py found to hold another value
MISMATCHED = {tuple(l.rstrip("\n").split("\t")) for l in open(ROOT + "/tools/ledger_const_mismatches.tsv") if not l.startswith("#")}


def aliased(lang, unit, name):
    """(vlib name, entries, different contract) for a row that vlib answers under another name"""
    parts = [p for p in re.split(r"::|\.", strip_name(name)) if p]
    if not parts:
        return None
    leaf, owner = parts[-1], parts[-2] if len(parts) > 1 else ""
    last = re.split(r"::|\.", unit)[-1]
    table = None
    if unit in ("builtins.str", "builtins.bytes", "builtins.bytearray"):
        table = PY_TEXT if last == "str" else PY_BYTES
    elif unit == "String.prototype":
        table = JS_STRING
    elif lang == "rust" and last in ("str", "String"):
        table = RUST_STR
    elif lang == "rust" and last == "char":
        table = RUST_CHAR
    elif unit == "java.lang" and owner in ("String", "Character"):
        table = JAVA_STRING if owner == "String" else JAVA_CHAR
    elif lang == "rust" and last in ("Vec", "slice"):
        table = VEC
    elif lang == "rust" and last in ("VecDeque", "HashMap", "BinaryHeap"):
        table = {"VecDeque": VEC_DEQUE, "HashMap": HASH_MAP, "BinaryHeap": BINARY_HEAP}[last]
    elif lang == "go" and unit in ("slices", "container/heap"):
        table = GO_SLICES if unit == "slices" else GO_HEAP
    elif unit in ("builtins.list", "builtins.dict", "builtins.set"):
        table = {"list": PY_LIST, "dict": PY_DICT, "set": PY_SET}[last]
    elif unit in ("Array.prototype", "Set.prototype", "Map.prototype"):
        table = {"Array": JS_ARRAY, "Set": JS_SET, "Map": JS_MAP}[unit.split(".")[0]]
    elif lang == "cpp" and (unit in ("bits/stl_algo.h", "bits/stl_algobase.h", "bits/ranges_algo.h", "bits/ranges_algobase.h", "numeric",
                                     "bits/stl_numeric.h", "bits/stl_heap.h", "algorithm")):
        table = CPP_ALGO
    elif (lang == "rust" and last == "Iterator") or unit == "Iterator.prototype":
        table = ITER
    elif unit in ("functools", "itertools", "operator"):
        table = {"functools": PY_FUNCTOOLS, "itertools": PY_ITERTOOLS, "operator": PY_OPERATOR}[unit]
    elif lang == "go" and last in ("time", "time.Time"):
        table = GO_TIME
    elif lang == "rust" and last == "Duration":
        table = RUST_DURATION
    elif (lang == "python" and unit == "os") or (lang == "c" and unit in (
            "unistd.h", "fcntl.h", "sys/stat.h", "sys/mman.h", "sys/socket.h", "sys/wait.h", "signal.h", "poll.h", "sys/file.h", "sys/uio.h")):
        table = SYSCALLS
    elif unit in ("base64", "binascii", "encoding/hex", "random") and lang in ("python", "go"):
        table = {"base64": PY_BASE64, "binascii": PY_BINASCII, "encoding/hex": GO_HEX, "random": PY_RANDOM}[unit]
    elif unit == "hashlib" and lang == "python":
        table = PY_HASHLIB
    elif lang == "c" and unit in ("arpa/inet.h", "netinet/in.h", "netdb.h"):
        table = C_INET
    elif lang == "python" and unit in ("socket", "ipaddress"):
        table = PY_SOCKET if unit == "socket" else PY_IPADDRESS
    elif lang == "go" and unit in ("net", "net/netip"):
        table = GO_NET
    if table is None or leaf not in table:
        return None
    target, diff = table[leaf]
    if target.startswith("m:"):
        entries = members.get(("vetrastr", target[2:]), [])
    elif target.startswith("t:") or (target[:1].isupper() and "." in target):
        owner, _, method = target.removeprefix("t:").partition(".")
        entries = members.get((owner.lower(), method), [])
    else:
        entries = defs.get(target, [])
    return target, entries, diff


unresolved = set()


def lookup(lang, unit, name, kind, arity, module, vname):
    """(result, package, vlib name, how)"""
    q, plain, parent, leafs = candidates(lang, unit, name, kind, vname)
    leaf = leafs[0] if leafs else ""
    res = []

    def offer(cand, entries, how, forced=None):
        for e in entries:
            r = judge(e, "function" if forced else kind, arity, how, leaf)
            if forced == "other_width" and r in ("found", "other_params"):
                r = "other_width"
            res.append((r, e[0], cand, how))

    fam = family(lang, unit, name, kind)
    if fam:
        title, base, width = fam
        order = [(64, None)] if width == 64 else [(32, None), (64, "other_width")] if width == 32 else [(64, "other_width")]
        for w, downgrade in order:
            for t in targets(base, w):
                cand, entries = definition(t)
                offer(cand, entries, "family", downgrade or ("family" if entries else None))
            if res:
                break
        if base.split(":")[-1] in ("conj", "conjg"):   # double precision conjugate is a method of Cmplx64
            offer("conj", members.get(("cmplx64", "conj"), []), "family")
        for c in q:          # an exact qualified name still counts; a bare hint does not
            offer(c, defs.get(c, []), "qualified")
    else:
        for c in q:
            offer(c, defs.get(c, []), "qualified")
        hint = module if module.split("/")[0] in ("_base", "stdlib") and os.path.isdir(os.path.join(V, module)) else None
        if hint or unit == "elf.h":
            for c in plain + ([prefix[hint] + x for x in plain] if hint in prefix else []):
                offer(c, [d for d in defs.get(c, []) if unit == "elf.h" or d[0] == hint or d[0].startswith(hint + "/")], "hinted")
        if parent:
            for c in leafs:
                offer(c, members.get((parent.lower(), c), []), "method")
        if not res and vname and (("_" in vname and len(vname) >= 6) or (vname.isupper() and len(vname) >= 4)):
            offer(vname, defs.get(vname, []), "recorded")
    # a Rust libc constant counts only where the generated module holds the value of that row's platform
    if not res and lang == "rust" and unit.startswith("libc") and kind in UPPER:
        platform = libc_platform(unit)
        if platform and leaf in LIBC_CONSTS[platform]:
            offer(leaf, LIBC_CONSTS[platform][leaf], "constant")
    if not res and kind in ("constant", "variable", "enumerator", "property") and (lang, unit) in PORT_CONSTS:
        package, names = PORT_CONSTS[lang, unit]
        ident = re.sub(r"\W", "_", name)
        if ident in names:
            offer(ident, [(package, "const", "ok", None)], "constant")
    # Python `posixpath` is `os.path` on Unix, which go_path.vtra holds as os_path_*
    if not res and lang == "python" and unit == "posixpath" and kind == "function":
        offer("os_path_" + leaf, defs.get("os_path_" + leaf, []), "mapped")
    # SequenceMatcher's methods are the diff_* functions of py_difflib.vtra
    if not res and lang == "python" and unit == "difflib.SequenceMatcher" and kind == "method":
        offer("diff_" + leaf.replace("get_", ""), defs.get("diff_" + leaf.replace("get_", ""), []), "mapped")
    # a C constant is named by its whole identifier, so the same constant anywhere under _base is that constant
    # Go syscall and the Python modules over the C headers reuse those identifiers with the same Linux values
    shared = lang == "c" or (lang, unit) in {("go", "syscall")} or (lang == "python" and unit in (
        "errno", "signal", "socket", "fcntl", "stat", "mmap", "select", "termios", "resource", "os"))
    if not res and shared and kind in UPPER and leaf.isupper() and ("_" in leaf or len(leaf) >= 6):
        offer(leaf, [d for d in defs.get(leaf, []) if d[0].startswith("_base/") and d[1] in ("const", "static")], "constant")
    other = aliased(lang, unit, name)
    if other:
        target, entries, diff = other
        if not entries:
            unresolved.add(target)
        for e in entries:
            if e[2] == "stub":
                res.append(("stub", e[0], target, "alias"))
            elif e[2] == "hidden":
                res.append(("not_exported", e[0], target, "alias"))
            else:
                res.append(("other_params" if diff else "found", e[0], target, "alias"))
    if not res:
        return ("missing", "", "", "family" if fam else "")
    return min(res, key=lambda r: RANK[r[0]])


# ---------------------------------------------------------------- run
def rows(path):
    with open(path, encoding="utf-8", newline="\n") as h:
        next(h)
        for line in h:
            yield line.rstrip("\n").split("\t")


report = []


def say(*a):
    report.append(" ".join(str(x) for x in a))


files = sorted(f for f in os.listdir(L) if f.endswith(".tsv") and f != "pdf_inventory.tsv")
os.makedirs(OUT, exist_ok=True)
out = open(OUT + "/rows.tsv", "w")
tab, famtab, famrows = collections.defaultdict(collections.Counter), collections.defaultdict(collections.Counter), []
regress, broken, ids, state = [], [], set(), {}
claims = collections.Counter()
for f in files:
    for c in rows(os.path.join(L, f)):
        i, lang, unit, name, kind, sig, arity, area, mod, vname, status, test, notes = c
        ids.add(i)
        result, pkg, cand, how = lookup(lang, unit, name, kind, arity, mod, vname)
        if result == "found" and (f, unit, name) in MISMATCHED:
            result = "weak"      # the name exists, the value differs
        if status == "out_of_scope" and result in ("missing", "weak"):
            result = "out_of_scope"
        elif result == "found":
            tab[f]["tested" if cand in testids else "untested"] += 1
        state[i] = result
        tab[f][result] += 1
        tab[f]["rows"] += 1
        fam = family(lang, unit, name, kind)
        if fam:
            famtab[fam[0]][result] += 1
            famtab[fam[0]]["rows"] += 1
            famrows.append((fam[0], i, fam[1], str(fam[2]), result, cand, pkg))
        out.write("\t".join([f, i, unit, name, kind, area, status, result, how, pkg, cand]) + "\n")
        claims[(status, result)] += 1
        if status in ("built", "subset") and result in ("missing", "stub"):
            regress.append((f, i, status, result, mod, vname))
        if mod.split("/")[0] in ("_base", "stdlib"):
            claims["module values"] += 1
            if not os.path.isdir(os.path.join(V, mod)):
                broken.append((f, i, mod, "folder missing"))
            elif vname and not any(vname in n for p, n in pkgnames.items() if p == mod or p.startswith(mod + "/")):
                broken.append((f, i, mod, vname))
out.close()

cols = ["rows", "found", "tested", "other_width", "other_params", "not_exported", "weak", "stub", "missing", "out_of_scope"]
say("%-26s" % "file" + "".join("%13s" % c for c in cols))
total = collections.Counter()
for f in files:
    say("%-26s" % f + "".join("%13d" % tab[f][c] for c in cols))
    total += tab[f]
say("%-26s" % "TOTAL" + "".join("%13d" % total[c] for c in cols))
say("\nrenamed families")
say("%-24s" % "family" + "".join("%13s" % c for c in cols if c not in ("tested", "out_of_scope")) + "%13s" % "oos")
for k in sorted(famtab):
    say("%-24s" % k + "".join("%13d" % famtab[k][c] for c in cols if c not in ("tested", "out_of_scope")) + "%13d" % famtab[k]["out_of_scope"])
say("\nledger status against result")
for s in ("built", "subset", "blocked", "stub", "unmapped"):
    say(" ", s, {k[1]: v for k, v in claims.items() if isinstance(k, tuple) and k[0] == s})
say("module values", claims["module values"], "broken", len(broken), broken[:5])
say("stale built/subset", len(regress))
say("alias targets not in vlib", sorted(unresolved))
elf = collections.Counter(state[c[0]] for c in rows(L + "/c.tsv") if c[2] == "elf.h")
say("elf.h", dict(elf))
inv = list(rows(L + "/pdf_inventory.tsv"))
say("\npdf_inventory", len(inv), "ids not in a ledger", sum(c[4] not in ids for c in inv))
bydoc = collections.defaultdict(collections.Counter)
for c in inv:
    bydoc[c[0]][state.get(c[4], "?")] += 1
for k, v in sorted(bydoc.items()):
    say("  %-28s" % k, dict(v))
say("\nwholly missing units (largest)")
unit_total, unit_miss = collections.Counter(), collections.Counter()
for line in open(OUT + "/rows.tsv"):
    p = line.rstrip("\n").split("\t")
    if p[7] != "out_of_scope":
        unit_total[(p[0], p[2])] += 1
        unit_miss[(p[0], p[2])] += p[7] == "missing"
for k, v in [x for x in unit_total.most_common() if unit_miss[x[0]] == x[1]][:12]:
    say("  %6d %s %s" % (v, k[0], k[1]))
open(OUT + "/summary.txt", "w").write("\n".join(report) + "\n")
open(OUT + "/regress.tsv", "w").write("".join("\t".join(r) + "\n" for r in regress))
open(OUT + "/families.tsv", "w").write("family\tledger_id\tbase\twidth\tresult\tvlib_name\tpackage\n" + "".join("\t".join(r) + "\n" for r in famrows))
print("\n".join(report))
