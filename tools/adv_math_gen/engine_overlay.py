#!/usr/bin/env python3
"""Connect the numerical methods of vlib/_base/math/numerical to the math engines.

engine.vtra is written by gen_engines.py, so run this after it; a second run changes nothing.

usage: engine_overlay.py [--check]
  --check  change nothing, exit 1 if an engine is not connected yet
"""
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ENGINES = os.path.join(ROOT, "vetra/vdk/tools/vetrac/engines/math")
MARK = "    # --- numerical methods (engine_overlay.py) ---\n"

FN = "$fn(float64) -> float64"
CFN = "$fn(NCx) -> NCx"
FLIST = "&$list[float64]"
OUTF = "&mut $list[float64]"


def forward(name, call, params, result):
    """A method that hands its arguments to a library function."""
    sig = ", ".join("%s: %s" % p for p in params)
    args = ", ".join(n for n, _ in params)
    return "    $mtd: %s(%s) -> %s {\n        $ret %s(%s);\n    }\n\n" % (name, sig, result, call, args)


# Forward transform: the strip is detected, s must lie inside it, and two quadrature routes must agree.
MELLIN_CHECKED = """    # false when the strip is empty, Re s is outside it, or the two routes disagree
    $mtd: solve_mellin(f: $fn(float64) -> float64, s: NCx, tol: float64, value: &NCx) -> bool {
        $var: float64 alpha <- 0.0;
        $var: float64 beta <- 0.0;
        $var: float64 t_min <- 0.0;
        $var: float64 t_max <- 0.0;
        $if (!mellin_strip(f, &alpha, &beta)) { $ret false; }
        $if (!mellin_log_range(s.re, alpha, beta, tol * 1.0e-2, &t_min, &t_max)) { $ret false; }
        $if (!mellin_certified(f, s, t_min, t_max, tol, value)) { $ret false; }
        $cslf.solved_count <- $cslf.solved_count + 1;
        $ret true;
    }

"""

MELLIN = [
    ("mellin_strip", "mellin_strip", [("f", FN), ("alpha", "&float64"), ("beta", "&float64")], "bool"),
    ("solve_mellin_log_trapezoid", "mellin_log_trapezoid",
     [("f", FN), ("s", "NCx"), ("t_min", "float64"), ("t_max", "float64"), ("h", "float64")], "NCx"),
    ("solve_mellin_fft", "mellin_log_fft",
     [("f", FN), ("c", "float64"), ("t_min", "float64"), ("h", "float64"), ("n", "uint64"), ("out", "&mut $list[NCx]")], "bool"),
    ("solve_mellin_exp_sinh", "mellin_exp_sinh", [("f", FN), ("s", "NCx"), ("h", "float64")], "NCx"),
    ("solve_mellin_exp_exp", "mellin_exp_exp", [("f", FN), ("s", "NCx"), ("h", "float64")], "NCx"),
    ("solve_mellin_sinc", "mellin_sinc", [("f", FN), ("s", "NCx"), ("d", "float64"), ("a", "float64"), ("n", "uint64")], "NCx"),
    ("solve_mellin_gauss_laguerre", "mellin_gauss_laguerre", [("g", FN), ("s", "float64"), ("n", "uint64")], "float64"),
    ("solve_mellin_gauss_jacobi", "mellin_gauss_jacobi_split",
     [("f", FN), ("s", "float64"), ("a0", "float64"), ("ainf", "float64"), ("n", "uint64")], "float64"),
    ("solve_mellin_adaptive", "nq_adaptive",
     [("f", FN), ("a", "float64"), ("b", "float64"), ("tol", "float64"), ("max_panels", "uint64"), ("err", "&float64")], "float64"),
    ("mellin_tail", "mellin_algebraic_tail", [("c", "float64"), ("b", "float64"), ("big_x", "float64"), ("s", "NCx")], "NCx"),
    ("mellin_limit", "mellin_richardson_limit", [("i1", "float64"), ("i2", "float64"), ("i4", "float64")], "float64"),
    ("solve_mellin_monte_carlo", "mellin_monte_carlo",
     [("samples", FLIST), ("z", "float64"), ("s", "float64"), ("std_err", "&float64")], "float64"),
    ("solve_mellin_continued", "mellin_continued",
     [("f", FN), ("c", FLIST), ("a", FLIST), ("s", "NCx"), ("t_min", "float64"), ("t_max", "float64"), ("h", "float64")], "NCx"),
    ("solve_mellin_piecewise", "mellin_piecewise_power", [("knots", FLIST), ("c", FLIST), ("a", FLIST), ("s", "NCx")], "NCx"),
    ("solve_mellin_exponential_sum", "mellin_exponential_sum", [("a", FLIST), ("b", FLIST), ("s", "NCx")], "NCx"),
    ("solve_meijer_g_line", "meijer_g_line",
     [("a", FLIST), ("b", FLIST), ("m", "uint64"), ("n", "uint64"), ("x", "float64"), ("c", "float64"),
      ("h", "float64"), ("eps", "float64")], "NCx"),
    ("solve_meijer_g_residues", "meijer_g_residues",
     [("a", FLIST), ("b", FLIST), ("m", "uint64"), ("n", "uint64"), ("x", "float64"), ("terms", "uint64")], "float64"),
    ("solve_barnes_lemma", "barnes_first_lemma", [("a", "NCx"), ("b", "NCx"), ("c", "NCx"), ("d", "NCx")], "NCx"),
    ("solve_pole_expansion", "mellin_pole_expansion", [("s0", FLIST), ("r1", FLIST), ("r2", FLIST), ("lambda", "float64")], "float64"),
    ("solve_harmonic_sum", "mellin_harmonic_sum",
     [("f", FN), ("lambda", "$fn(uint64) -> float64"), ("mu", "$fn(uint64) -> float64"), ("x", "float64"),
      ("max_terms", "uint64")], "float64"),
    ("solve_mellin_convolution", "mellin_convolution",
     [("f", FN), ("g", FN), ("t_min", "float64"), ("h", "float64"), ("n", "uint64"), ("out", OUTF)], "bool"),
    ("solve_hadamard_integral", "hadamard_integral",
     [("f", FN), ("order", "float64"), ("a", "float64"), ("x", "float64"), ("n", "uint64")], "float64"),
    ("wiener_hopf_index", "mellin_wiener_hopf_index", [("k_values", "&$list[NCx]")], "int64"),
    ("resample_log_polar", "log_polar",
     [("img", FLIST), ("side", "uint64"), ("r_min", "float64"), ("r_max", "float64"), ("out_side", "uint64"), ("out", OUTF)], "bool"),
    ("solve_shift", "phase_correlation", [("a", FLIST), ("b", FLIST), ("side", "uint64"), ("dx", "&float64"), ("dy", "&float64")], "bool"),
    ("solve_registration", "fourier_mellin_register",
     [("a", FLIST), ("b", FLIST), ("side", "uint64"), ("angle", "&float64"), ("scale", "&float64")], "bool"),
    ("solve_mellin_samples", "mellin_from_samples", [("x", FLIST), ("f", FLIST), ("s", "NCx")], "NCx"),
    ("solve_moment", "mellin_moment_estimate", [("x", FLIST), ("s", "float64"), ("rel_err", "&float64")], "float64"),
    ("smooth_samples", "mellin_smooth", [("g", FLIST), ("alpha", "float64"), ("out", OUTF)], "bool"),
    ("solve_inv_mellin_line", "mellin_inverse_line",
     [("big_f", CFN), ("x", "float64"), ("c", "float64"), ("h", "float64"), ("w_max", "float64"), ("sigma", "bool")], "NCx"),
    ("solve_inv_mellin_talbot", "mellin_inverse_talbot", [("big_f", CFN), ("x", "float64"), ("c0", "float64"), ("n", "uint64")], "float64"),
    ("solve_inv_mellin_residues", "mellin_inverse_residues",
     [("poles", "&$list[NCx]"), ("residues", "&$list[NCx]"), ("x", "float64")], "NCx"),
    ("solve_perron", "perron_sum",
     [("dirichlet", CFN), ("x", "float64"), ("c", "float64"), ("big_t", "float64"), ("h", "float64"), ("order", "uint64")], "float64"),
    ("solve_perron_smoothed", "perron_smoothed", [("dirichlet", CFN), ("x", "float64"), ("c", "float64"), ("h", "float64")], "float64"),
    ("solve_chebyshev_psi", "chebyshev_psi_explicit", [("x", "float64"), ("zero_t", FLIST)], "float64"),
    ("solve_zeta", "zeta_borwein", [("s", "NCx"), ("n", "uint64")], "NCx"),
]

# engine directory -> (imports below math/numerical, method text)
ENGINE_METHODS = {
    "transforms/mellin-transform": (
        ["complex_ops", "quadrature", "mellin"],
        MELLIN_CHECKED + "".join(forward(*m) for m in MELLIN),
    ),
}


def main():
    check = "--check" in sys.argv[1:]
    pending = 0
    for rel, (modules, methods) in ENGINE_METHODS.items():
        here = os.path.join(ENGINES, rel)
        path = os.path.join(here, "engine.vtra")
        with open(path) as f:
            text = f.read()
        if MARK in text:
            continue
        pending += 1
        if check:
            continue
        numerical = os.path.relpath(os.path.join(ROOT, "vetra/vdk/vre/vlib/_base/math/numerical"), here)
        imports = "".join("$import: %s/%s;\n" % (numerical.replace(os.sep, "/"), m) for m in modules)
        end = "\n}\n\n$export: $all;"
        if text.count(end) != 1 or "$import: ./config;\n" not in text:
            sys.exit("%s: unexpected layout" % path)
        text = text.replace("$import: ./config;\n", imports + "$import: ./config;\n")
        text = text.replace(end, "\n\n" + MARK + methods.rstrip("\n") + "\n" + end)
        with open(path, "w") as f:
            f.write(text)
    print("%d engines %s" % (pending, "not connected" if check else "connected"))
    return 1 if check and pending else 0


if __name__ == "__main__":
    sys.exit(main())
