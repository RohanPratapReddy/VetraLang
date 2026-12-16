#!/usr/bin/env python3
"""Writes layers_test.vtra: nn.functional layer outputs against direct CPython implementations of PyTorch's definitions."""
import itertools, math, os

def shape_n(s): return math.prod(s)
def inp(shape, k=0): return [((i * 37 + 11 + k) % 101) / 50 - 1 for i in range(shape_n(shape))]
def get(d, s, idx):
    p = 0
    for n, i in zip(s, idx): p = p * n + i
    return d[p]

def conv2d(x, xs, w, ws, b, stride, pad, dil, groups):
    N, C, H, W = xs; O, Cg, kh, kw = ws
    oh = (H + 2 * pad - dil * (kh - 1) - 1) // stride + 1
    ow = (W + 2 * pad - dil * (kw - 1) - 1) // stride + 1
    out = []
    for n, o, i, j in itertools.product(range(N), range(O), range(oh), range(ow)):
        g = o // (O // groups); v = b[o] if b else 0
        for c, a, d in itertools.product(range(Cg), range(kh), range(kw)):
            r, q = i * stride - pad + a * dil, j * stride - pad + d * dil
            if 0 <= r < H and 0 <= q < W:
                v += get(w, ws, (o, c, a, d)) * get(x, xs, (n, g * Cg + c, r, q))
        out.append(v)
    return out

def pool(x, xs, k, s, p, kind, include=True):
    N, C, H, W = xs
    oh = (H + 2 * p - k) // s + 1; ow = (W + 2 * p - k) // s + 1
    out = []
    for n, c, i, j in itertools.product(range(N), range(C), range(oh), range(ow)):
        vals = [get(x, xs, (n, c, r, q)) for r in range(i * s - p, i * s - p + k) for q in range(j * s - p, j * s - p + k)
                if 0 <= r < H and 0 <= q < W]
        out.append(max(vals) if kind == "max" else sum(vals) / (k * k if include else len(vals)) if kind == "avg"
                   else sum(v ** 2 for v in vals) ** 0.5)
    return out

def norm(vals, eps):
    m = sum(vals) / len(vals); v = sum((a - m) ** 2 for a in vals) / len(vals)
    return [(a - m) / math.sqrt(v + eps) for a in vals]

X = [2, 4, 5, 5]; x = inp(X)
W = [4, 2, 3, 3]; w = inp(W, 5); b = inp([4], 9)
CASES = []
def case(name, expr, want): CASES.append((name, expr, want))
case("conv2d", "f_conv2d(&x, &w, &b, &two, &one, &one, 2)", conv2d(x, X, w, W, b, 2, 1, 1, 2))
case("conv2d_dilated", "f_conv2d(&x, &w, &none, &one, &two, &two, 2)", conv2d(x, X, w, W, None, 1, 2, 2, 2))
case("max_pool", "f_max_pool2d(&x, &kk, &two, &one, &one, false)", pool(x, X, 3, 2, 1, "max"))
case("avg_pool", "f_avg_pool2d(&x, &kk, &two, &one, false, true, 0)", pool(x, X, 3, 2, 1, "avg"))
case("avg_pool_nopad", "f_avg_pool2d(&x, &kk, &two, &one, false, false, 0)", pool(x, X, 3, 2, 1, "avg", False))
case("lp_pool", "f_lp_pool2d(&x, 2.0, &kk, &two, false)", pool(x, X, 3, 2, 0, "lp"))
xl = inp([3, 4]); gw = inp([4], 3); gb = inp([4], 7)
case("layer_norm", "f_layer_norm(&xl, 4, &gw, &gb, 0.00001)", [v * gw[i] + gb[i] for r in range(3) for i, v in enumerate(norm(xl[r * 4:r * 4 + 4], 1e-5))])
# group norm over (channels of the group, spatial)
gn = []
for n in range(2):
    for g in range(2):
        part = x[n * 100 + g * 50:n * 100 + g * 50 + 50]
        z = norm(part, 1e-5)
        gn += [z[c * 25 + i] * gw[g * 2 + c] + gb[g * 2 + c] for c in range(2) for i in range(25)]
case("group_norm", "f_group_norm(&x, 2, &gw, &gb, 0.00001)", gn)
# batch statistics per channel over (batch, spatial)
bn = [0.0] * 200
for c in range(4):
    at = [n * 100 + c * 25 + i for n in range(2) for i in range(25)]
    for p, v in zip(at, norm([x[p] for p in at], 1e-5)): bn[p] = v
case("batch_norm_training", "f_batch_norm(&x, &rm, &rv, &none_t, &none_t, true, 0.1, 0.00001)", bn)
inn = []
for n in range(2):
    for c in range(4):
        inn += norm(x[n * 100 + c * 25:n * 100 + c * 25 + 25], 1e-5)
case("instance_norm", "f_instance_norm(&x, &none_t, &none_t, &none_t, &none_t, true, 0.1, 0.00001)", inn)
lw = inp([2, 4], 13); lb = inp([2], 17)
case("linear", "f_linear(&xl, &lw, &lb)", [sum(lw[o * 4 + i] * xl[r * 4 + i] for i in range(4)) + lb[o] for r in range(3) for o in range(2)])
# attention (batch 1, 3 positions, width 4)
q = inp([1, 3, 4], 1); k = inp([1, 3, 4], 2); v = inp([1, 3, 4], 3)
for causal in (False, True):
    out = []
    for i in range(3):
        sc = [sum(q[i * 4 + d] * k[j * 4 + d] for d in range(4)) / 2.0 if (not causal or j <= i) else -math.inf for j in range(3)]
        m = max(sc); e = [math.exp(a - m) for a in sc]; t = sum(e)
        out += [sum(e[j] / t * v[j * 4 + d] for j in range(3)) for d in range(4)]
    case("attention_causal" if causal else "attention",
         "f_scaled_dot_product_attention(&q, &k, &v, &none_t, 0.0, %s, 0.0, &seed)" % ("true" if causal else "false"), out)
case("normalize", "Result[Tensor, NnError]::Ok(f_normalize(&xl, 2.0, 1, 0.000000000001))",
     [a / math.sqrt(sum(c * c for c in xl[r * 4:r * 4 + 4])) for r in range(3) for a in xl[r * 4:r * 4 + 4]])
# zero padding of the last axis by 1 and 2
s = inp([1, 1, 2, 3])
case("pad_constant", "f_pad(&small, &pads, F_PAD_CONSTANT, 9.0)", [u for r in range(2) for u in [9.0] + s[r * 3:r * 3 + 3] + [9.0, 9.0]])
case("pad_reflect", "f_pad(&small, &pads1, F_PAD_REFLECT, 0.0)", [u for r in range(2) for u in [s[r * 3 + 1]] + s[r * 3:r * 3 + 3] + [s[r * 3 + 1]]])
# pixel shuffle by 2 of (1, 4, 2, 2)
ps = inp([1, 4, 2, 2])
case("pixel_shuffle", "f_pixel_shuffle(&four, 2)", [ps[(i % 2 * 2 + j % 2) * 4 + (i // 2) * 2 + j // 2] for i in range(4) for j in range(4)])
def bilinear(d, h, wd, H, Wd, align):
    def src(o, i, n): return o * (i - 1) / (n - 1) if align else max((o + 0.5) * i / n - 0.5, 0)
    out = []
    for i, j in itertools.product(range(H), range(Wd)):
        a, c = src(i, h, H), src(j, wd, Wd)
        r0, c0 = int(a), int(c); r1, c1 = min(r0 + 1, h - 1), min(c0 + 1, wd - 1); fr, fc = a - r0, c - c0
        out.append((d[r0 * wd + c0] * (1 - fc) + d[r0 * wd + c1] * fc) * (1 - fr) + (d[r1 * wd + c0] * (1 - fc) + d[r1 * wd + c1] * fc) * fr)
    return out
case("bilinear", "f_interpolate(&small, &big, F_LINEAR, false)", bilinear(s, 2, 3, 5, 7, False))
case("bilinear_aligned", "f_interpolate(&small, &big, F_LINEAR, true)", bilinear(s, 2, 3, 5, 7, True))
case("nearest", "f_interpolate(&small, &big, F_NEAREST, false)", [s[(i * 2 // 5) * 3 + j * 3 // 7] for i in range(5) for j in range(7)])

lit = lambda a: ("0.0 - " if a < 0 else "") + "%.22f" % abs(a)
tensor = lambda n, shape, d: "    $var: Tensor %s <- Tensor { shape: [%s], data: [%s] };" % (n, ", ".join(map(str, shape)), ", ".join(map(lit, d)))
ROOT = "../../../vetra/vdk"
N = ROOT + "/vre/vlib/stdlib/ml_dl/dl/base/nn"
out = ["$lang: 6;", "# generated by gen_layers_test.py; do not edit by hand. Prints each mismatch, exits with their number.",
       "$import: %s/tools/vetrac/engines/math/calculus/grad/ag/ty::{ Tensor };" % ROOT, "$import: %s/module::{ NnError };" % N]
out += ["$import: %s/functional/%s;" % (N, m) for m in ("util", "conv_pool", "layers_fn", "vision")]
out.append("""$var: int64 bad;
$fn: say(s: str) -> void { $sys_call(1, 1, s.ptr, s.len); }
$fn: check(name: str, got: Result[Tensor, NnError], want: $list[float64]) -> void {
    $match: got {
        Err(_) => { bad <- bad + 1; say(name); say(": error\\n"); },
        Ok(g) => {
            $var: bool ok <- g.data.len() == want.len();
            $if (!ok) { say(name); say(": length\\n"); }
            $var: uint64 i <- 0;
            $while (ok && i < want.len()) {
                $var: float64 d <- g.data[i] - want[i];
                $if (d < 0.0) { d <- 0.0 - d; }
                $if (!(d <= 0.000000001)) { ok <- false; say(name); say(": differs\\n"); }
                i <- i + 1;
            }
            $if (!ok) { bad <- bad + 1; }
        }
    }
}
$fn: main() -> int64 {""")
out += [tensor("x", X, x), tensor("w", W, w), tensor("b", [4], b), tensor("xl", [3, 4], xl), tensor("gw", [4], gw), tensor("gb", [4], gb),
        tensor("lw", [2, 4], lw), tensor("lb", [2], lb), tensor("q", [1, 3, 4], q), tensor("k", [1, 3, 4], k), tensor("v", [1, 3, 4], v),
        tensor("small", [1, 1, 2, 3], s), tensor("four", [1, 4, 2, 2], ps), tensor("rm", [4], [0.0] * 4), tensor("rv", [4], [1.0] * 4),
        "    $var: Tensor none <- Tensor { shape: [0], data: [] };", "    $var: Tensor none_t <- Tensor { shape: [0], data: [] };",
        "    $var: $list[uint64] one <- [1, 1];", "    $var: $list[uint64] two <- [2, 2];", "    $var: $list[uint64] kk <- [3, 3];",
        "    $var: $list[uint64] big <- [5, 7];", "    $var: $list[int64] pads <- [1, 2];", "    $var: $list[int64] pads1 <- [1, 1];",
        "    $var: uint64 seed <- 1;"]
for name, expr, want in CASES:
    out.append('    check("%s", %s, [%s]);' % (name, expr, ", ".join(map(lit, want))))
out += ["    $ret bad;", "}"]
open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "layers_test.vtra"), "w").write("\n".join(out) + "\n")
print(len(CASES), "cases")
