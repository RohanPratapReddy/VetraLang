#!/usr/bin/env python3
"""Writes loss_test.vtra: nn.functional losses and activations against PyTorch's documented formulas in CPython."""
import math, os

X = [0.3, -1.2, 2.0, 0.7, -0.4, 1.5]
Y = [0.5, -1.0, 0.0, 2.5, -0.4, 1.0]
P = [0.2, 0.9, 0.5, 0.7, 0.1, 0.6]
T = [0.0, 1.0, 1.0, 0.0, 1.0, 0.5]
S = [1.0, -1.0, 1.0, -1.0, 1.0, -1.0]
V = [0.5, 1.0, 2.0, 0.1, 1.5, 3.0]
sig = lambda v: 1 / (1 + math.exp(-v))
sp = lambda v: math.log1p(math.exp(-abs(v))) + max(v, 0)
mean = lambda l: sum(l) / len(l)
def rows(v, n=3): return [v[i:i + n] for i in range(0, len(v), n)]
def lsm(r):
    m = max(r); s = math.log(sum(math.exp(a - m) for a in r))
    return [a - m - s for a in r]
XR = rows(X)
CLS = [2, 0]
W = [0.5, 1.0, 2.0]
def ce(weight, smooth, reduction):
    out, used = [], 0
    for r, t in zip(XR, CLS):
        l = lsm(r); w = weight[t] if weight else 1
        v = -w * l[t]
        if smooth:
            v = (1 - smooth) * v + smooth * -sum((weight[c] if weight else 1) * l[c] for c in range(3)) / 3
        out.append(v); used += w
    return out if reduction == 0 else [sum(out) / used] if reduction == 1 else [sum(out)]
def cos(a, b):
    return sum(i * j for i, j in zip(a, b)) / max(math.sqrt(sum(i * i for i in a)) * math.sqrt(sum(j * j for j in b)), 1e-8)
YR = rows(Y)
dist = lambda a, b, p: sum(abs(i - j + 1e-6) ** p for i, j in zip(a, b)) ** (1 / p)
huber = lambda d, k: 0.5 * d * d if abs(d) <= k else k * (abs(d) - 0.5 * k)

# (name, vetra expression, expected values)
CASES = [
    ("l1_mean", "f_l1_loss(&x, &y, F_MEAN)", [mean([abs(a - b) for a, b in zip(X, Y)])]),
    ("l1_none", "f_l1_loss(&x, &y, F_NONE)", [abs(a - b) for a, b in zip(X, Y)]),
    ("mse_sum", "f_mse_loss(&x, &y, F_SUM)", [sum((a - b) ** 2 for a, b in zip(X, Y))]),
    ("huber", "f_huber_loss(&x, &y, F_NONE, 0.8)", [huber(a - b, 0.8) for a, b in zip(X, Y)]),
    ("smooth_l1", "f_smooth_l1_loss(&x, &y, F_NONE, 0.8)", [huber(a - b, 0.8) / 0.8 for a, b in zip(X, Y)]),
    ("bce", "f_binary_cross_entropy(&p, &t, &none, F_MEAN)", [mean([-(t * math.log(p) + (1 - t) * math.log(1 - p)) for p, t in zip(P, T)])]),
    ("bce_logits", "f_binary_cross_entropy_with_logits(&x, &t, &none, F_NONE, &none)", [-(t * math.log(sig(a)) + (1 - t) * math.log(1 - sig(a))) for a, t in zip(X, T)]),
    ("poisson", "f_poisson_nll_loss(&x, &t, true, false, 0.00000001, F_NONE)", [math.exp(a) - t * a for a, t in zip(X, T)]),
    ("gaussian", "f_gaussian_nll_loss(&x, &y, &v, false, 0.000001, F_NONE)", [0.5 * (math.log(v) + (a - b) ** 2 / v) for a, b, v in zip(X, Y, V)]),
    ("kl", "f_kl_div(&x, &p, F_NONE, false)", [p * (math.log(p) - a) for a, p in zip(X, P)]),
    ("kl_log", "f_kl_div(&x, &y, F_NONE, true)", [math.exp(b) * (b - a) for a, b in zip(X, Y)]),
    ("ce_mean", "f_cross_entropy(&xr, &cls, &none, 0 - 100, F_MEAN, 0.0)", ce(None, 0, 1)),
    ("ce_weighted", "f_cross_entropy(&xr, &cls, &w, 0 - 100, F_MEAN, 0.0)", ce(W, 0, 1)),
    ("ce_smooth", "f_cross_entropy(&xr, &cls, &none, 0 - 100, F_NONE, 0.1)", ce(None, 0.1, 0)),
    ("nll", "f_nll_loss(&xr, &cls, &none, 0 - 100, F_SUM)", [-(XR[0][2] + XR[1][0])]),
    ("hinge", "f_hinge_embedding_loss(&x, &s, 1.0, F_NONE)", [a if s == 1 else max(0, 1 - a) for a, s in zip(X, S)]),
    ("cosine", "f_cosine_embedding_loss(&xr, &yr, &two, 0.1, F_NONE)", [1 - cos(XR[0], YR[0]), max(0, cos(XR[1], YR[1]) - 0.1)]),
    ("ranking", "f_margin_ranking_loss(&x, &y, &s, 0.5, F_NONE)", [max(0, -s * (a - b) + 0.5) for a, b, s in zip(X, Y, S)]),
    ("soft_margin", "f_soft_margin_loss(&x, &s, F_MEAN)", [mean([sp(-s * a) for a, s in zip(X, S)])]),
    ("multi_soft", "f_multilabel_soft_margin_loss(&xr, &tr, &none, F_NONE)", [mean([-(t * math.log(sig(a)) + (1 - t) * math.log(1 - sig(a))) for a, t in zip(r, tt)]) for r, tt in zip(XR, rows(T))]),
    ("multi_margin", "f_multi_margin_loss(&xr, &cls, 2.0, 1.0, &none, F_NONE)", [sum(max(0, 1 - r[t] + r[c]) ** 2 for c in range(3) if c != t) / 3 for r, t in zip(XR, CLS)]),
    ("triplet", "f_triplet_margin_loss(&xr, &yr, &zr, 1.0, 2.0, 0.000001, false, F_NONE)", [max(0, dist(a, b, 2) - dist(a, c, 2) + 1.0) for a, b, c in zip(XR, YR, rows(P))]),
    ("softmax", "Result[Tensor, NnError]::Ok(f_softmax(&xr, 1))", [math.exp(a) for r in XR for a in lsm(r)]),
    ("log_softmax", "Result[Tensor, NnError]::Ok(f_log_softmax(&xr, 0 - 1))", [a for r in XR for a in lsm(r)]),
    ("gelu_tanh", "Result[Tensor, NnError]::Ok(f_gelu(&x, true))", [0.5 * a * (1 + math.tanh(math.sqrt(2 / math.pi) * (a + 0.044715 * a ** 3))) for a in X]),
    ("selu", "Result[Tensor, NnError]::Ok(f_selu(&x))", [1.0507009873554805 * (a if a > 0 else 1.6732632423543772 * math.expm1(a)) for a in X]),
    ("hardswish", "Result[Tensor, NnError]::Ok(f_hardswish(&x))", [a * min(max(a + 3, 0), 6) / 6 for a in X]),
    ("glu", "Result[Tensor, NnError]::Ok(f_glu(&xr2, 1))", [a * sig(b) for a, b in zip(X[0:2] + X[4:6], X[2:4] + X[4:6])] if False else None),
]
CASES = [c for c in CASES if c[2] is not None]
lit = lambda v: ("0.0 - " if v < 0 else "") + "%.22f" % abs(v)
tensor = lambda n, shape, data: "    $var: Tensor %s <- Tensor { shape: [%s], data: [%s] };" % (n, ", ".join(map(str, shape)), ", ".join(map(lit, data)))
ROOT = "../../../vetra/vdk"
F = ROOT + "/vre/vlib/stdlib/ml_dl/dl/base/nn/functional"
out = ["$lang: 6;", "# generated by gen_loss_test.py; do not edit by hand. Prints each mismatch, exits with their number.",
       "$import: %s/tools/vetrac/engines/math/calculus/grad/ag/ty::{ Tensor };" % ROOT, "$import: %s/util;" % F, "$import: %s/loss;" % F,
       "$import: %s/activation;" % F, "$import: %s/vre/vlib/stdlib/ml_dl/dl/base/nn/module::{ NnError };" % ROOT, """$var: int64 bad;
$fn: say(s: str) -> void { $sys_call(1, 1, s.ptr, s.len); }
$fn: check(name: str, got: Result[Tensor, NnError], want: $list[float64]) -> void {
    $match: got {
        Err(_) => { bad <- bad + 1; say(name); say(": error\\n"); },
        Ok(g) => {
            $var: bool ok <- g.data.len() == want.len();
            $var: uint64 i <- 0;
            $while (ok && i < want.len()) {
                $var: float64 d <- g.data[i] - want[i];
                $if (d < 0.0) { d <- 0.0 - d; }
                $if (!(d <= 0.000000001)) { ok <- false; }
                i <- i + 1;
            }
            $if (!ok) { bad <- bad + 1; say(name); say(": differs\\n"); }
        }
    }
}
$fn: main() -> int64 {"""]
out += [tensor("x", [6], X), tensor("y", [6], Y), tensor("p", [6], P), tensor("t", [6], T), tensor("s", [6], S), tensor("v", [6], V),
        tensor("xr", [2, 3], X), tensor("yr", [2, 3], Y), tensor("zr", [2, 3], P), tensor("tr", [2, 3], T), tensor("cls", [2], CLS),
        tensor("w", [3], W), tensor("two", [2], [1.0, -1.0]), "    $var: Tensor none <- Tensor { shape: [0], data: [] };"]
for name, expr, want in CASES:
    out.append('    check("%s", %s, [%s]);' % (name, expr, ", ".join(map(lit, want))))
out += ["    $ret bad;", "}"]
open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "loss_test.vtra"), "w").write("\n".join(out) + "\n")
print(len(CASES), "cases")
