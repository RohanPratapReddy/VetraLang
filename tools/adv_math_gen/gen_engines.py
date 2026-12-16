#!/usr/bin/env python3
"""Generate linked shadow-tree engines under vetra/vdk/tools/vetrac/engines/math/ and cross-tree facades."""

import argparse
import glob
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_adv_math as gam
import lk_format as lk

REPO_ROOT = gam.REPO_ROOT
DOCS_ROOT = os.path.join(REPO_ROOT, "docs/adv-math-calc")
ENGINES_MATH_ROOT = os.path.join(REPO_ROOT, "vetra/vdk/tools/vetrac/engines/math")
LOOKUPS_MATH_ROOT = gam.LOOKUPS_MATH_ROOT
VLIB_MATH_ROOT = gam.VLIB_MATH_ROOT

ALL_SLUGS = dict(gam.SLUG_MAP)
ALL_SLUGS["calculus/grad"] = "grad"

DOMAIN_ENUM = {
    "calculus": "EngineDomain::Calculus",
    "discrete": "EngineDomain::Discrete",
    "math": "EngineDomain::Math",
    "transforms": "EngineDomain::Transforms",
}

PHASE_MAP = {
    "calculus/grad": 55,
    "calculus/integral": 56,
    "calculus/limits": 57,
    "math/series": 58,
    "calculus/residues": 59,
    "math/partial-fractions": 60,
    "math/sequences": 61,
    "transforms/fourier": 62,
    "transforms/laplacian": 63,
    "transforms/z-tranform": 64,
    "transforms/mellin-transform": 65,
    "transforms/hankel-transform": 66,
    "math/functional-approx": 67,
}


GRAD_FACADE_NOTES = """# Derivative catalog lookup (hs, cn, rs; hand written) and the generated engine (config, shadow, engine).
# The gst and ag subpackages are imported by their own paths; gst/tr.vtra holds the only GradShadowTree.
$pub $module: hs;
$pub $module: cn;
$pub $module: rs;
"""

GRAD_FACADE_MODULES = """$import: ./hs::{ grad_hash, grad_h2, grad_ek_find, grad_hk_find, grad_ck_find };
$import: ./cn::{ grad_canon };
$import: ./rs::{ GradRowRef, GradRange, grad_gid, grad_row, grad_find_expr, grad_next_same, grad_derivative_of, grad_head_range, grad_canon_range, grad_rows_using, grad_using_entry, grad_link_range };
"""


def find_doc_spec(rel_dir):
    ddir = os.path.join(DOCS_ROOT, rel_dir)
    if not os.path.isdir(ddir):
        return f"docs/adv-math-calc/{rel_dir}", False
    shadows = sorted(glob.glob(f"{ddir}/*-shadow-tree-engine.md"))
    if shadows:
        return os.path.relpath(shadows[0], REPO_ROOT), True
    mds = sorted(f for f in glob.glob(f"{ddir}/*.md") if not f.endswith("-tree-container.md"))
    if mds:
        return os.path.relpath(mds[0], REPO_ROOT), False
    return f"docs/adv-math-calc/{rel_dir}", False



def domain_fallback_methods(rel_dir):
    if rel_dir == "calculus/grad":
        return """    $mtd: solve_guarded(f: $fn(float64) -> float64, x0: float64, scale: float64, rtol: float64, atol: float64) -> DiffResult {
        $ret num_grad_guarded(f, x0, scale, rtol, atol);
    }

    $mtd: solve_complex_step(f: $fn(Complex64) -> Complex64, x0: float64) -> float64 {
        $ret num_grad_complex_step(f, x0);
    }"""
    if rel_dir == "calculus/integral":
        return """    $mtd: solve_definite_gk15(f: $fn(float64) -> float64, a: float64, b: float64, tol: float64) -> QuadResult {
        $ret num_quad_adaptive(f, a, b, tol, 14);
    }

    $mtd: solve_singular_tanh_sinh(f: $fn(float64) -> float64, a: float64, b: float64) -> QuadResult {
        $ret num_quad_tanh_sinh(f, a, b, 60, 0.0625);
    }

    $mtd: solve_oscillatory_filon(f: $fn(float64) -> float64, a: float64, b: float64, omega: float64, n_panels: uint64) -> float64 {
        $ret num_quad_filon_cos(f, a, b, omega, n_panels);
    }"""
    if rel_dir == "calculus/differential-equations/ode":
        return """    $mtd: solve_rk4(f: $fn(float64, float64) -> float64, t0: float64, y0: float64, t1: float64, n_steps: uint64) -> OdeResult {
        $ret num_ode_rk4(f, t0, y0, t1, n_steps);
    }

    $mtd: solve_rk45(f: $fn(float64, float64) -> float64, t0: float64, y0: float64, t1: float64, tol: float64) -> OdeResult {
        $ret num_ode_rk45(f, t0, y0, t1, tol, 2000);
    }

    $mtd: solve_stiff_bdf2(f: $fn(float64, float64) -> float64, t0: float64, y0: float64, t1: float64, n_steps: uint64) -> OdeResult {
        $ret num_ode_bdf2(f, t0, y0, t1, n_steps);
    }

    $mtd: solve_bvp_shooting(f2: $fn(float64, float64, float64) -> float64, a: float64, alpha: float64, b: float64, beta: float64, s_lo: float64, s_hi: float64, tol: float64) -> OdeResult {
        $ret num_bvp_shooting(f2, a, alpha, b, beta, s_lo, s_hi, tol);
    }"""
    if rel_dir == "calculus/differential-equations/pde":
        return """    $mtd: solve_heat_cn(u0: &$list[float64], alpha: float64, dx: float64, dt: float64, n_steps: uint64) -> $list[float64] {
        $ret num_pde_heat_cn(u0, alpha, dx, dt, n_steps);
    }"""
    if rel_dir == "calculus/limits":
        return """    $mtd: solve_limit_guarded(f: $fn(float64) -> float64, x0: float64, eps: float64) -> LimitResult {
        $ret num_limit_guarded(f, x0, eps);
    }"""
    if rel_dir == "calculus/residues":
        return """    $mtd: solve_residue_cauchy(f: $fn(Complex64) -> Complex64, z0: Complex64, r: float64, n_pts: uint64) -> Complex64 {
        $ret num_residue_cauchy(f, z0, r, n_pts);
    }"""
    if rel_dir == "calculus/vector-calc/curl":
        return """    $mtd: solve_curl_3d(fx: $fn(float64, float64, float64) -> float64, fy: $fn(float64, float64, float64) -> float64, fz: $fn(float64, float64, float64) -> float64, x: float64, y: float64, z: float64, h: float64) -> $list[float64] {
        $ret num_curl_3d(fx, fy, fz, x, y, z, h);
    }"""
    if rel_dir == "calculus/vector-calc/divergence":
        return """    $mtd: solve_div_3d(fx: $fn(float64, float64, float64) -> float64, fy: $fn(float64, float64, float64) -> float64, fz: $fn(float64, float64, float64) -> float64, x: float64, y: float64, z: float64, h: float64) -> float64 {
        $ret num_div_3d(fx, fy, fz, x, y, z, h);
    }"""
    if rel_dir.startswith("transforms/"):
        return """    $mtd: solve_inv_laplace_checked(F: $fn(Complex64) -> Complex64, t: float64, abscissa: float64, tol: float64) -> QuadResult {
        $ret num_inv_laplace_checked(F, t, abscissa, tol);
    }

    # Real axis samples only; converged = false means undetermined. The unguarded contour
    # and Stehfest kernels are in core and are not offered as engine answers.
    $mtd: solve_inv_laplace_stehfest(F: $fn(float64) -> float64, t: float64, tol: float64) -> QuadResult {
        $ret num_inv_laplace_stehfest_checked(F, t, tol);
    }

    $mtd: solve_fourier_filon(f: $fn(float64) -> float64, w: float64, conv: TransformConv, a: float64, b: float64, n_panels: uint64) -> Complex64 {
        $var: Complex64 raw <- num_fourier_filon(f, eng_conv_freq(conv, w), a, b, n_panels);
        $var: float64 sc <- eng_conv_scale(conv);
        $ret Complex64 { re: raw.re * sc, im: raw.im * sc };
    }

    $mtd: solve_inv_z_contour(Fz: $fn(Complex64) -> Complex64, n: int64, r: float64, m: uint64, tol: float64) -> QuadResult {
        $ret num_inv_z_contour_checked(Fz, n, r, m, tol);
    }"""
    if rel_dir.startswith("math/"):
        return """    $mtd: solve_root_brent(f: $fn(float64) -> float64, a: float64, b: float64, tol: float64) -> RootResult {
        $ret num_solve_brent(f, a, b, tol, 100);
    }

    $mtd: solve_root_ridders(f: $fn(float64) -> float64, a: float64, b: float64, tol: float64) -> RootResult {
        $ret num_solve_ridders(f, a, b, tol, 100);
    }

    $mtd: solve_poly_aberth(c: &$list[float64]) -> $list[Complex64] {
        $ret num_poly_roots_aberth(c, 80);
    }

    $mtd: decompose_pf_distinct(num_c: &$list[float64], poles: &$list[float64]) -> $list[PartialFracTerm] {
        $ret alg_partial_fractions_distinct(num_c, poles);
    }

    $mtd: solve_lu(a: &$list[float64], b: &$list[float64], n: uint64) -> $list[float64] {
        $ret num_mat_lu_solve(a, b, n);
    }

    $mtd: solve_cg(a: &$list[float64], b: &$list[float64], n: uint64, tol: float64) -> $list[float64] {
        $ret num_mat_cg(a, b, n, tol, 200);
    }

    $mtd: solve_eigen_jacobi(a: &$list[float64], n: uint64) -> $list[float64] {
        $ret num_eigen_jacobi_sym(a, n, 50);
    }

    $mtd: sum_series_wynn(s: &$list[float64]) -> QuadResult {
        $ret num_series_accelerate(s);
    }"""
    # discrete/*
    return """    $mtd: eval_fft_radix2(x: &$list[Complex64]) -> $list[Complex64] {
        $ret num_fft_radix2(x);
    }

    $mtd: eval_fft_bluestein(x: &$list[Complex64]) -> $list[Complex64] {
        $ret num_fft_bluestein(x);
    }

    $mtd: eval_convolve(a: &$list[float64], b: &$list[float64]) -> $list[float64] {
        $ret num_convolve_fft(a, b);
    }

    $mtd: eval_dct2(x: &$list[float64]) -> $list[float64] {
        $ret num_dct2(x);
    }

    $mtd: eval_fwht(x: &$list[float64]) -> $list[float64] {
        $ret num_fwht(x);
    }

    $mtd: discover_berlekamp_massey(seq: &$list[float64]) -> $list[float64] {
        $ret disc_berlekamp_massey(seq, 1.0e-9);
    }

    $mtd: eval_recurrence(coeffs: &$list[float64], init: &$list[float64], n: uint64) -> float64 {
        $ret disc_linear_recurrence(coeffs, init, n);
    }

    $mtd: eval_is_prime(n: uint64) -> bool {
        $ret disc_is_prime_mr(n);
    }

    $mtd: eval_pollard_rho(n: uint64) -> uint64 {
        $ret disc_pollard_rho(n);
    }

    $mtd: eval_tonelli_shanks(n: uint64, p: uint64) -> int64 {
        $ret disc_tonelli_shanks(n, p);
    }

    $mtd: eval_dijkstra(adj: &$list[float64], n: uint64, src: uint64) -> $list[float64] {
        $ret disc_dijkstra(adj, n, src);
    }"""

# Numeric route taken by solve() after a table miss (engines/math/router/handoff).
ROUTES = {
    "calculus/grad": "route_grad",
    "calculus/integral": "route_integral",
    "calculus/limits": "route_limit",
    "math/series": "route_series",
    "transforms/inv-laplacian": "route_inv_laplace",
    "transforms/inv-z-transform": "route_inv_z",
}


def write_plain_shell(eng_dir, rel_dir, slug, upper):
    """The engine in the form mvc also builds: catalog searches, shadow tree and row evaluation."""
    depth = len(rel_dir.split("/"))
    here = "../" * depth
    root = "../" * (depth + 2)
    route = ROUTES.get(rel_dir)
    miss_note = "Nothing is memoised and a\n# request that no row matches is unsupported: there is no numeric route here."
    route_import = ""
    numeric = ""
    if route:
        miss_note = (f"Nothing is memoised. A\n# request that no row matches is unsupported in {slug}_plain_solve; "
                     f"{slug}_plain_solve_numeric asks for\n# the numeric route of plain/route then.")
        route_import = f"$import: {here}plain/route;\n"
        numeric = f"""
# a request for numbers: the row as {slug}_plain_solve finds it, and the numeric route when no row matches
$fn: {slug}_plain_solve_numeric(data: ptr, length: uint64, x: float64, tol: float64, p: &MpkArgs, fs: &MpkCalls, plan: &mut PlainPlan) -> void {{
    $var: uint32 encoded <- {slug}_plain_row(data, length);
    $if (encoded == 0) {{ plain_{route}(x, tol, p, fs, plan); $ret; }}
    {slug}_plain_eval((encoded & 2147483648) != 0, encoded & 2147483647, x, p, fs, plan);
}}
"""
    with open(os.path.join(eng_dir, "plain.vtra"), "w") as f:
        f.write(f"""$lang: 6;
# ============================================================================
# plain ({rel_dir}), generated by tools/adv_math_gen/gen_engines.py
# ============================================================================
# The catalog searches, shadow tree and row evaluation of this engine for mvc and compl. {miss_note}
$import: {here}plain/text;
$import: {here}plain/plan;
{route_import}$import: {root}lookups/math/{rel_dir}/vpi;
$import: {root}vre/vlib/_base/math/{rel_dir}/plain_{slug};

# the encoded row of an expression, with the top bit for the expression sheet; 0 when absent or too long
$fn: {slug}_plain_row(data: ptr, length: uint64) -> uint32 {{
    $var: PlainText t;
    $if (!plain_text_normalise(data, length, &mut t)) {{ $ret 0; }}
    $ret {slug}_lk_find_expr(plain_text_hash(&t, LK_SEED));
}}

$fn: {slug}_plain_head(data: ptr, length: uint64) -> uint32 {{
    $ret {slug}_lk_find_head_text(data, length);
}}

$fn: {slug}_plain_symbol(data: ptr, length: uint64) -> uint32 {{
    $ret {slug}_lk_find_canon_text(data, length);
}}

# the index of the new node, or -1 when the tree is full or the expression does not fit
$fn: {slug}_plain_add_node(tree: &mut PlainTree, ast_id: uint32, parent_id: uint32, data: ptr, length: uint64) -> int64 {{
    $var: PlainText t;
    $if (!plain_text_normalise(data, length, &mut t)) {{ $ret -1; }}
    $var: uint64 h <- plain_text_hash(&t, LK_SEED);
    $ret plain_tree_push(tree, ast_id, parent_id, h, {slug}_lk_find_expr(h));
}}

# rows lo up to but not hi below a node of the catalog tree
$fn: {slug}_plain_range(tree_node: uint64, lo: &mut uint32, hi: &mut uint32) -> void {{
    *lo <- {slug}_lk_tree_lo(tree_node);
    *hi <- {slug}_lk_tree_hi(tree_node);
}}

# the result cell of a row; too few arguments and rows that do not exist are unsupported
$fn: {slug}_plain_eval(is_expr: bool, row: uint32, x: float64, p: &MpkArgs, fs: &MpkCalls, plan: &mut PlainPlan) -> void {{
    plain_plan_clear(plan);
    plan.row_id <- row;
    plan.is_expr_sheet <- is_expr;
    $var: float64 value <- 0.0;
    $var: int32 answer <- 0;
    $if (is_expr) {{ answer <- {slug}_peval_x(row as uint64, 1, x, p, fs, &mut value); }}
    $else {{ answer <- {slug}_peval_r(row as uint64, 1, x, p, fs, &mut value); }}
    $if (answer == MPK_VALUE) {{ plain_plan_value(plan, value); $ret; }}
    $if (answer == MPK_NOT_IMPLEMENTED) {{ plan.status <- PlainPlanStatus::Undetermined; $ret; }}
    $if (answer != MPK_TEXT) {{ $ret; }}
    $var: ptr data <- "";
    $var: uint64 length <- 0;
    $var: bool found <- false;
    $if (is_expr) {{ found <- {slug}_ptext_x(row as uint64, 1, &mut data, &mut length); }}
    $else {{ found <- {slug}_ptext_r(row as uint64, 1, &mut data, &mut length); }}
    $if (found) {{ plain_plan_text(plan, data, length); }}
}}

# finds the row whose input cell is the expression and evaluates it
$fn: {slug}_plain_solve(data: ptr, length: uint64, x: float64, p: &MpkArgs, fs: &MpkCalls, plan: &mut PlainPlan) -> void {{
    $var: uint32 encoded <- {slug}_plain_row(data, length);
    $if (encoded == 0) {{ plain_plan_clear(plan); $ret; }}
    {slug}_plain_eval((encoded & 2147483648) != 0, encoded & 2147483647, x, p, fs, plan);
}}
{numeric}""")


def generate_engine(rel_dir, idx):
    slug, pascal, upper = gam.make_pkg_names(ALL_SLUGS[rel_dir])
    domain_key = rel_dir.split("/")[0]
    domain_enum = DOMAIN_ENUM[domain_key]
    depth = len(rel_dir.split("/"))
    core_imp = ("../" * depth) + "core/vpi"
    router_imp = ("../" * depth) + "router/vpi"
    route = ROUTES.get(rel_dir)
    miss = f"$ret {route}(req, p, fs);" if route else f"$ret plan_empty({domain_enum});"
    route_import = f"$import: {router_imp};\n" if route else ""
    fallbacks = domain_fallback_methods(rel_dir)
    # gst/tr.vtra owns the name GradShadowTree; the generated memo holder of grad has its own
    tree_name = "GradEngineMemo" if rel_dir == "calculus/grad" else pascal + "ShadowTree"
    eng_dir = os.path.join(ENGINES_MATH_ROOT, rel_dir)
    os.makedirs(eng_dir, exist_ok=True)

    spec_path, has_shadow = find_doc_spec(rel_dir)
    phase_num = PHASE_MAP.get(rel_dir, 100 + idx)
    err_start = 16000 + idx * 10
    err_end = err_start + 9

    # 1. config.vtra
    with open(os.path.join(eng_dir, "config.vtra"), "w") as f:
        f.write(f"""$lang: 6;
# ============================================================================
# config ({rel_dir})
# ============================================================================
$const: str {upper}_ENGINE_NAME <- "std_engines_math_{slug}";
$const: str {upper}_ENGINE_SPEC <- "{spec_path}";
$const: bool {upper}_HAS_SHADOW_SPEC <- {"true" if has_shadow else "false"};
$const: uint32 {upper}_PHASE_NUM <- {phase_num};
$const: uint32 {upper}_ERROR_BAND_START <- {err_start};
$const: uint32 {upper}_ERROR_BAND_END <- {err_end};

$export: $all;
""")

    if rel_dir == "calculus/grad":
        look_imp = ("../" * (depth + 2)) + "lookups/math/calculus/grad/kinds"
        vlib_t = ("../" * (depth + 2)) + "vre/vlib/_base/math/calculus/grad/t"
        vlib_ex = ("../" * (depth + 2)) + "vre/vlib/_base/math/calculus/grad/ex"
        vlib_bd = ("../" * (depth + 2)) + "vre/vlib/_base/math/calculus/grad/bd"

        with open(os.path.join(eng_dir, "shadow.vtra"), "w") as f:
            f.write(f"""$lang: 6;
# shadow ({rel_dir})
$import: {core_imp};

$struct: {tree_name} {{
    $list[ShadowNode] nodes;
    MemoCache memo;
}}

$impl: {tree_name} {{
    $fn: new() -> {tree_name} {{
        $var: $list[ShadowNode] ns <- [];
        $ret {tree_name} {{ nodes: ns, memo: MemoCache::new(64) }};
    }}

    $mtd: add_node(ast_id: uint32, parent_id: uint32, expr: str) -> uint64 {{
        $var: str norm <- eng_norm_expr(expr);
        $var: uint64 h <- eng_hash64(norm, 2654435761);
        $var: uint64 idx <- $cslf.nodes.len();
        $cslf.nodes.push(ShadowNode {{
            ast_id: ast_id,
            parent_id: parent_id,
            head_hash: h,
            matched_row: 0,
            is_expr_sheet: false,
            cost_class: 1,
            status: 0
        }});
        $ret idx;
    }}
}}

$export: $all;
""")

        with open(os.path.join(eng_dir, "engine.vtra"), "w") as f:
            f.write(f"""$lang: 6;
# engine ({rel_dir}) — linked to lookups/math/calculus/grad & vlib/_base/math/calculus/grad
$import: {core_imp};
$import: {look_imp};
$import: {vlib_t};
$import: {vlib_ex};
$import: {vlib_bd};
{route_import}$import: ./config;
$import: ./shadow;

$struct: {pascal}Engine {{
    {tree_name} tree;
    uint64 solved_count;
}}

$impl: {pascal}Engine {{
    $fn: new() -> {pascal}Engine {{
        $ret {pascal}Engine {{ tree: {tree_name}::new(), solved_count: 0 }};
    }}

    # Numeric differentiation through the differentiability gate. A value is returned only
    # when the one sided derivatives agree; the stamp says numeric fallback, nothing more.
    $mtd: solve_numeric(f: $fn(float64) -> float64, req: EngineRequest) -> EnginePlan {{
        $var: DiffResult d <- num_grad_guarded(f, req.x, 0.0, req.tol, 0.0);
        $var: EnginePlan pl <- plan_empty({domain_enum});
        pl.rung_used <- 1;
        pl.err_bound <- d.err_bound;
        $if (d.status != DiffStatus::Smooth) {{
            pl.status <- PlanStatus::Undetermined;
            pl.value <- 0.0 / 0.0;
            $ret pl;
        }}
        $cslf.solved_count <- $cslf.solved_count + 1;
        pl.status <- PlanStatus::SolvedNumeric;
        pl.stamp <- VerifyStamp::FallbackNumeric;
        pl.is_numeric <- true;
        pl.value <- d.value;
        $ret pl;
    }}

    $mtd: solve(req: EngineRequest, p: &$list[float64], fs: &$list[$fn(float64) -> float64]) -> EnginePlan {{
        {miss}
    }}

{fallbacks}
}}

$export: $all;
""")
    else:
        look_imp = ("../" * (depth + 2)) + f"lookups/math/{rel_dir}/vpi"
        vlib_imp = ("../" * (depth + 2)) + f"vre/vlib/_base/math/{rel_dir}/vpi"

        write_plain_shell(eng_dir, rel_dir, slug, upper)

        # 2. shadow.vtra
        with open(os.path.join(eng_dir, "shadow.vtra"), "w") as f:
            f.write(f"""$lang: 6;
# shadow ({rel_dir})
$import: {core_imp};
$import: {look_imp};

$struct: {tree_name} {{
    $list[ShadowNode] nodes;
    MemoCache memo;
}}

$impl: {tree_name} {{
    $fn: new() -> {tree_name} {{
        $var: $list[ShadowNode] ns <- [];
        $ret {tree_name} {{ nodes: ns, memo: MemoCache::new(64) }};
    }}

    $mtd: add_node(ast_id: uint32, parent_id: uint32, expr: str) -> uint64 {{
        $var: str norm <- eng_norm_expr(expr);
        $var: uint64 h <- eng_hash64(norm, LK_SEED);
        $var: uint32 encoded <- {slug}_lk_find_expr(eng_hash64(norm, LK_SEED));
        $var: bool is_expr <- (encoded & 2147483648) != 0;
        $var: uint32 row <- encoded & 2147483647;
        $var: uint64 idx <- $cslf.nodes.len();
        $cslf.nodes.push(ShadowNode {{
            ast_id: ast_id,
            parent_id: parent_id,
            head_hash: h,
            matched_row: row,
            is_expr_sheet: is_expr,
            cost_class: 1,
            status: 0
        }});
        $ret idx;
    }}

    $mtd: subtree_range(tree_node_id: uint64) -> Interval1D {{
        $var: Interval1D iv <- interval_all();
        iv.lo <- {slug}_lk_tree_lo(tree_node_id) as float64;
        iv.hi <- {slug}_lk_tree_hi(tree_node_id) as float64;
        iv.lo_closed <- true;
        iv.hi_closed <- false;
        $ret iv;
    }}
}}

$export: $all;
""")

        # 3. engine.vtra
        with open(os.path.join(eng_dir, "engine.vtra"), "w") as f:
            f.write(f"""$lang: 6;
# ============================================================================
# engine ({rel_dir}) — linked to lookups/math/{rel_dir} & vlib/_base/math/{rel_dir}
# ============================================================================
$import: {core_imp};
$import: {look_imp};
$import: {vlib_imp};
{route_import}$import: ./config;
$import: ./shadow;

$struct: {pascal}Engine {{
    {tree_name} tree;
    uint64 solved_count;
}}

$impl: {pascal}Engine {{
    $fn: new() -> {pascal}Engine {{
        $ret {pascal}Engine {{ tree: {tree_name}::new(), solved_count: 0 }};
    }}

    $mtd: lookup_row(expr: str) -> uint32 {{
        $ret {slug}_lk_find_expr(eng_hash64(eng_norm_expr(expr), LK_SEED));
    }}

    $mtd: search_head(head: str) -> uint32 {{
        $ret {slug}_lk_find_head(eng_hash64(head, LK_SEED));
    }}

    $mtd: search_symbol(canon: str) -> uint32 {{
        $ret {slug}_lk_find_canon(eng_hash64(canon, LK_SEED));
    }}

    $mtd: eval_rule(row_id: uint32, x: float64, p: &$list[float64], fs: &$list[$fn(float64) -> float64]) -> EnginePlan {{
        $var: EnginePlan pl <- plan_empty({domain_enum});
        pl.row_id <- row_id;
        pl.is_expr_sheet <- false;
        $var: uint64 rid <- row_id as uint64;
        $var: uint8 kk <- {slug}_a_rkk(rid);
        $var: uint32 di <- {slug}_a_rdi(rid);
        pl.fn_idx <- di;
        $if ((kk & 16) == 0) {{
            $var: $fn(float64, &$list[float64], &$list[$fn(float64) -> float64]) -> float64 f <- {slug}_fn_r(di as uint64);
            pl.value <- f(x, p, fs);
            $if (eng_is_finite(pl.value)) {{
                pl.is_numeric <- true;
                pl.status <- PlanStatus::SolvedClosedForm;
                pl.stamp <- VerifyStamp::CatalogUnchecked;
            }} $else {{
                pl.status <- PlanStatus::Undetermined;
            }}
            pl.rung_used <- 1;
        }} $else {{
            $var: $fn() -> {pascal}Text tf <- {slug}_tx_r(di as uint64);
            $var: {pascal}Text tx <- tf();
            pl.is_numeric <- false;
            $if (eng_is_placeholder_text(tx.text)) {{
                pl.status <- PlanStatus::Unsupported;
            }} $else {{
                pl.text_result <- tx.text;
                pl.status <- PlanStatus::SymbolicOnly;
                pl.stamp <- VerifyStamp::CatalogUnchecked;
            }}
            pl.rung_used <- 1;
        }}
        $ret pl;
    }}

    $mtd: eval_expr(row_id: uint32, x: float64, p: &$list[float64], fs: &$list[$fn(float64) -> float64]) -> EnginePlan {{
        $var: EnginePlan pl <- plan_empty({domain_enum});
        pl.row_id <- row_id;
        pl.is_expr_sheet <- true;
        $var: uint64 rid <- row_id as uint64;
        $var: uint8 kk <- {slug}_a_xkk(rid);
        $var: uint32 di <- {slug}_a_xdi(rid);
        pl.fn_idx <- di;
        $if ((kk & 16) == 0) {{
            $var: $fn(float64, &$list[float64], &$list[$fn(float64) -> float64]) -> float64 f <- {slug}_fn_x(di as uint64);
            pl.value <- f(x, p, fs);
            $if (eng_is_finite(pl.value)) {{
                pl.is_numeric <- true;
                pl.status <- PlanStatus::SolvedClosedForm;
                pl.stamp <- VerifyStamp::CatalogUnchecked;
            }} $else {{
                pl.status <- PlanStatus::Undetermined;
            }}
            pl.rung_used <- 1;
        }} $else {{
            $var: $fn() -> {pascal}Text tf <- {slug}_tx_x(di as uint64);
            $var: {pascal}Text tx <- tf();
            pl.is_numeric <- false;
            $if (eng_is_placeholder_text(tx.text)) {{
                pl.status <- PlanStatus::Unsupported;
            }} $else {{
                pl.text_result <- tx.text;
                pl.status <- PlanStatus::SymbolicOnly;
                pl.stamp <- VerifyStamp::CatalogUnchecked;
            }}
            pl.rung_used <- 1;
        }}
        $ret pl;
    }}

    $mtd: solve(req: EngineRequest, p: &$list[float64], fs: &$list[$fn(float64) -> float64]) -> EnginePlan {{
        $var: str norm <- eng_norm_expr(req.norm_expr);
        $var: uint64 h <- eng_hash64(norm, LK_SEED);
        $var: uint64 sig <- eng_request_sig(req, p);
        # callable arguments cannot be part of a key, so such requests are never memoised
        $var: bool keyed <- fs.len() == 0;
        $if (keyed) {{
            $match: $cslf.tree.memo.get(h, sig, norm) {{
                Option[MemoEntry]::Some(me) => {{
                    $ret me.plan;
                }},
                Option[MemoEntry]::None => {{}},
            }}
        }}
        $var: uint32 encoded <- {slug}_lk_find_expr(eng_hash64(norm, LK_SEED));
        $if (encoded == 0) {{
            {miss}
        }}
        $var: bool is_expr <- (encoded & 2147483648) != 0;
        $var: uint32 row <- encoded & 2147483647;
        $var: EnginePlan pl <- plan_empty({domain_enum});
        $if (is_expr) {{
            pl <- $cslf.eval_expr(row, req.x, p, fs);
        }} $else {{
            pl <- $cslf.eval_rule(row, req.x, p, fs);
        }}
        $if (keyed && pl.is_numeric) {{
            $cslf.tree.memo.put(h, sig, norm, pl);
        }}
        $if (pl.is_numeric) {{ $cslf.solved_count <- $cslf.solved_count + 1; }}
        $ret pl;
    }}

{fallbacks}
}}

$export: $all;
""")

    # 4. vpi.vtra (calculus/grad also holds the hand written derivative catalog lookup modules)
    notes = GRAD_FACADE_NOTES if rel_dir == "calculus/grad" else ""
    extra = GRAD_FACADE_MODULES if rel_dir == "calculus/grad" else ""
    with open(os.path.join(eng_dir, "vpi.vtra"), "w") as f:
        f.write(f"""$lang: 6;
# ============================================================================
# vpi ({rel_dir})
# ============================================================================
{notes}$import: {core_imp};
$import: ./config;
$import: ./shadow;
$import: ./engine;
{extra}
$export: $all;
""")

    return {"rel_dir": rel_dir, "slug": slug, "domain": domain_key, "has_shadow": has_shadow}


def write_str_arr_file(f, name, vals):
    f.write(f"$const: $arr[str, {len(vals)}] {name} <- [\n")
    lines = []
    for i in range(0, len(vals), 4):
        lines.append("    " + ", ".join(f'"{v}"' for v in vals[i:i+4]))
    f.write(",\n".join(lines))
    f.write("\n];\n\n")


def write_cross_tree_facades(stats):
    domains = ["calculus", "discrete", "math", "transforms"]

    # 1. Engines domain facades + engines/math/vpi.vtra
    for dom in domains:
        ds = [s for s in stats if s["domain"] == dom]
        with open(os.path.join(ENGINES_MATH_ROOT, dom, "vpi.vtra"), "w") as f:
            f.write(f"$lang: 6;\n# engines/math/{dom}/vpi\n")
            f.write(f"$const: uint32 ENG_{dom.upper()}_COUNT <- {len(ds)};\n")
            write_str_arr_file(f, f"A_eng_{dom}_dirs", [s["rel_dir"] for s in ds])
            write_str_arr_file(f, f"A_eng_{dom}_slugs", [s["slug"] for s in ds])
            f.write("$export: $all;\n")

    with open(os.path.join(ENGINES_MATH_ROOT, "vpi.vtra"), "w") as f:
        f.write("""$lang: 6;
# ============================================================================
# engines/math/vpi — Root Math Shadow-Tree Engines Facade (61 engines + core)
# ============================================================================
$pub $module: core;
$pub $module: router;
$pub $module: calculus;
$pub $module: discrete;
$pub $module: math;
$pub $module: transforms;

""")
        f.write(f"$const: uint32 ENG_MATH_TOTAL_COUNT <- {len(stats)};\n")
        write_str_arr_file(f, "A_eng_math_all_dirs", [s["rel_dir"] for s in stats])
        write_str_arr_file(f, "A_eng_math_all_slugs", [s["slug"] for s in stats])
        f.write("$export: $all;\n")

    # vetra/vdk/tools/vetrac/engines/vpi.vtra (the root engines facade) is hand maintained and is not written here.

    # 2. Lookups domain facades + lookups/vpi.vtra, in the form both mvc and compl accept
    for dom in ["calculus", "math", "transforms"]:
        ds = [s for s in stats if s["domain"] == dom and s["rel_dir"] != "calculus/grad"]

        def body(f, dom=dom, ds=ds):
            f.write(f"$const: uint32 LK_{dom.upper()}_COUNT <- {len(ds)};\n\n")
            for name, key in [("dir", "rel_dir"), ("slug", "slug")]:
                lk.write_text_table(f, f"lk_{dom}_{name}_text", [s[key] for s in ds])
                f.write(lk.text_accessor(f"lk_{dom}_{name}", f"lk_{dom}_{name}_text", len(ds)))
                f.write("\n")
        lk.write_file(os.path.join(LOOKUPS_MATH_ROOT, dom, "vpi.vtra"), f"lookups/math/{dom}/vpi", body)

    with open(os.path.join(REPO_ROOT, "vetra/vdk/tools/vetrac/lookups/vpi.vtra"), "w") as f:
        f.write("""$lang: 6;
# ============================================================================
# VETRA LOOKUPS FACADE (vetra/vdk/tools/vetrac/lookups/vpi.vtra)
# ============================================================================
$module: math;
""")

    # 3. VLib _base/math domain facades + update _base/math/vpi.vtra
    for dom in domains:
        ds = [s for s in stats if s["domain"] == dom]
        with open(os.path.join(VLIB_MATH_ROOT, dom, "vpi.vtra"), "w") as f:
            f.write(f"$lang: 6;\n# vlib/_base/math/{dom}/vpi\n")
            f.write(f"$const: uint32 VLIB_{dom.upper()}_COUNT <- {len(ds)};\n")
            write_str_arr_file(f, f"A_vlib_{dom}_dirs", [s["rel_dir"] for s in ds])
            write_str_arr_file(f, f"A_vlib_{dom}_slugs", [s["slug"] for s in ds])
            f.write("$export: $all;\n")

    # vetra/vdk/vre/vlib/_base/math/vpi.vtra is hand maintained and is not written here.


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", action="append")
    ap.add_argument("--domain")
    ap.add_argument("--facades", action="store_true")
    args = ap.parse_args()

    selected = []
    for idx, rel_dir in enumerate(sorted(ALL_SLUGS)):
        if args.only and rel_dir not in args.only:
            continue
        if args.domain and rel_dir.split("/")[0] != args.domain:
            continue
        selected.append((idx, rel_dir))

    stats = []
    for idx, rel_dir in selected:
        st = generate_engine(rel_dir, idx)
        stats.append(st)
        print(f"{st['rel_dir']:58s} | slug={st['slug']:8s} | shadow_spec={st['has_shadow']}")

    if args.facades or (not args.only and not args.domain):
        write_cross_tree_facades(stats)
        print("Wrote cross-tree domain & root facades across engines, lookups, and vlib/_base/math")


if __name__ == "__main__":
    main()
