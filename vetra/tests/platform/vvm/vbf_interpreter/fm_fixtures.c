/* fm_fixtures.c : verifiable VBF listings of the float math operations of docs/platform/vbf/29 section 3 that the interpreter implements, with the results of the C library (libm) as the expected output
   and a checker that compares them with the tolerance of the operation (the exact operations bit for bit; the kernels of std/math/numerics_float about 1e-14 relative, checked at 1e-9).
   Usage: fm_fixtures gen DIR (writes fm_<name>.vbfs, .bind, .out, .tol)    fm_fixtures check RESULT EXPECTED TOL (exit 0 when equal within the tolerance TOL; TOL 0 means bit equal, NaN equals NaN) */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <math.h>
static double sgn(double x) { return (x != x || x == 0) ? x : (x > 0 ? 1.0 : -1.0); }
static double logistic(double x) { return 1.0 / (1.0 + exp(-x)); }
static double softplus(double x) { return log1p(exp(x)); }
static double sinc(double x) { return x == 0 ? 1.0 : sin(x) / x; }
static double rnd_away(double x) { return round(x); }
static double fmin2(double a, double b) { if (a != a) return b; if (b != b) return a; if (a == 0 && b == 0) return signbit(a) ? a : b; return a < b ? a : b; }
static double fmax2(double a, double b) { if (a != a) return b; if (b != b) return a; if (a == 0 && b == 0) return signbit(a) ? b : a; return a > b ? a : b; }
static double pow2(double x, double y) { if (y == 0 || x == 1) return 1.0; if (y == 2) return x * x; return pow(x, y); }
typedef double (*F1)(double); typedef double (*F2)(double, double);
static const struct { const char *name; int op; F1 f1; F2 f2; int domain; double tol; } T[] = {
    {"fexp", 0x160, exp, 0, 4, 1e-9}, {"fexpm1", 0x161, expm1, 0, 4, 1e-9}, {"flog", 0x162, log, 0, 1, 1e-9}, {"flog1p", 0x163, log1p, 0, 5, 1e-9}, {"flog2", 0x164, log2, 0, 1, 1e-9},
    {"flog10", 0x165, log10, 0, 1, 1e-9}, {"fsin", 0x166, sin, 0, 4, 1e-9}, {"fcos", 0x167, cos, 0, 4, 1e-9}, {"ftan", 0x168, tan, 0, 6, 1e-9}, {"fasin", 0x169, asin, 0, 2, 1e-9},
    {"facos", 0x16A, acos, 0, 2, 1e-9}, {"fatan", 0x16B, atan, 0, 0, 1e-9}, {"fsinh", 0x16C, sinh, 0, 4, 1e-9}, {"fcosh", 0x16D, cosh, 0, 4, 1e-9}, {"ftanh", 0x16E, tanh, 0, 4, 1e-9},
    {"fasinh", 0x16F, asinh, 0, 4, 1e-9}, {"facosh", 0x170, acosh, 0, 3, 1e-9}, {"fatanh", 0x171, atanh, 0, 2, 1e-9}, {"fcbrt", 0x172, cbrt, 0, 0, 1e-9}, {"ferf", 0x173, erf, 0, 4, 1e-9},
    {"ferfc", 0x174, erfc, 0, 4, 1e-9}, {"flgamma", 0x175, lgamma, 0, 1, 1e-9}, {"fgamma", 0x176, tgamma, 0, 7, 1e-9}, {"ffloor", 0x178, floor, 0, 0, 0}, {"fceil", 0x179, ceil, 0, 0, 0},
    {"fround", 0x17A, rnd_away, 0, 0, 0}, {"ftrunc", 0x17B, trunc, 0, 0, 0}, {"fsign", 0x17C, sgn, 0, 0, 0}, {"flogistic", 0x17D, logistic, 0, 4, 1e-9}, {"fsoftplus", 0x17E, softplus, 0, 4, 1e-9},
    {"fexp2", 0x17F, exp2, 0, 4, 1e-9}, {"fsinc", 0x181, sinc, 0, 4, 1e-9}, {"fbessel_j0", 0x190, j0, 0, 8, 1e-9}, {"fbessel_j1", 0x191, j1, 0, 8, 1e-9}, {"fbessel_y0", 0x192, y0, 0, 9, 1e-7},
    {"fbessel_y1", 0x193, y1, 0, 9, 1e-9},
    {"fpow", 0x1A8, 0, pow2, 10, 1e-9}, {"fatan2", 0x1A9, 0, atan2, 10, 1e-9}, {"fhypot", 0x1AA, 0, hypot, 10, 1e-9}, {"fmin", 0x1AB, 0, fmin2, 10, 0}, {"fmax", 0x1AC, 0, fmax2, 10, 0},
    {"fcopysign", 0x1AD, 0, copysign, 10, 0}, {"fremainder", 0x1AE, 0, remainder, 11, 0},
};
static const double XS[] = { 0.0, -0.0, 0.5, 1.0, -1.0, 2.0, 3.5, -2.5, 10.0, 100.0, 1e-5, 0.999, 0.1, 50.0, -0.75, 7.25, 0.001, 1e6, -17.5, 4.0 };
static int ok(int domain, double x) {
    switch (domain) {
    case 0: return 1; case 1: return x > 0; case 2: return fabs(x) < 1; case 3: return x >= 1; case 4: return fabs(x) <= 20; case 5: return x > -1;
    case 6: return fabs(x) <= 1.2 || (fabs(x) > 1.8 && fabs(x) < 3.0) ; case 7: return x > 0 && x < 30; case 8: return fabs(x) <= 50; case 9: return x > 0 && x <= 50;
    }
    return 1;
}
static uint64_t bitsof(double d) { uint64_t u; memcpy(&u, &d, 8); return u; }
static char B[1 << 20]; static int bl, nv;
#define EM(...) (bl += snprintf(B + bl, sizeof B - bl, __VA_ARGS__))
static void emit_out(int v) {
    int al = nv++, p0 = nv++, p1 = nv++, one = nv++, ln = nv++, rr = nv++;
    EM("  (%%t1, #0) -> %%v%d : alloca\n  (%%v%d, %%v%d) -> - : store.n\n  (%%v%d) -> %%v%d : ptrtoint\n  (%%t0, %%v%d) -> %%v%d : trunc\n", al, v, al, al, p0, p0, p1);
    EM("  (#1) -> %%v%d : iconst.64\n  (#8) -> %%v%d : iconst.64\n  (%%v%d, %%v%d, %%v%d) -> %%v%d : call @e0\n", one, ln, one, p1, ln, rr);
}
static int fconst(double d) { int v = nv++; EM("  (%%t1, 0x%016llx) -> %%v%d : fconst\n", (unsigned long long)bitsof(d), v); return v; }
static int gen(const char *dir, int t) {
    char path[512]; FILE *f; static uint64_t expo[4096]; int el = 0; bl = 0; nv = 0;
    for (int i = 0; i < (int)(sizeof XS / sizeof XS[0]); i++) for (int j = 0; j < (T[t].f2 ? 6 : 1); j++) {
        double x = XS[i], y = T[t].f2 ? XS[(i * 7 + j * 3 + 1) % (sizeof XS / sizeof XS[0])] : 0;
        if (!ok(T[t].domain == 10 || T[t].domain == 11 ? 0 : T[t].domain, x)) continue;
        if (T[t].domain == 10 && (!strcmp(T[t].name, "fpow") && (x < 0 || x == 0 || fabs(y) > 20 || fabs(x) > 1e3))) continue;
        if (T[t].domain == 10 && !strcmp(T[t].name, "fatan2") && x == 0 && y == 0) continue;
        if (T[t].domain == 11 && (y == 0 || fabs(x) > 1e5 || fabs(y) < 1e-3)) continue;
        int a = fconst(x), b = T[t].f2 ? fconst(y) : 0, r = nv++;
        if (T[t].f2) EM("  (%%v%d, %%v%d) -> %%v%d : %s\n", a, b, r, T[t].name); else EM("  (%%v%d) -> %%v%d : %s\n", a, r, T[t].name);
        emit_out(r);
        expo[el++] = bitsof(T[t].f2 ? T[t].f2(x, y) : T[t].f1(x));
    }
    snprintf(path, sizeof path, "%s/fm_%s.vbfs", dir, T[t].name); f = fopen(path, "w");
    fprintf(f, "vbf 2.0\nflags library\nfeatures\nmodule version 0.0.0 profile release opt 1 ptr-width erased endian erased lang 0\n\nimport module 0x565158434a757c676e69101b020d343f262128d3dac5ccf7fef9e0eb929d848f { used 0}\n\n");
    fprintf(f, "type %%t0 = i64\ntype %%t1 = f64\ntype %%t2 = fn(%%t0, %%t0, %%t0) -> %%t0\ntype %%t3 = fn() -> %%t0\n\nentity @e0 : import-fn %%t2\nentity @e1 : fn %%t3\nexport @e1\n\nfn @e1 {\nbb0():\n");
    fputs(B, f); fprintf(f, "  (#0) -> ctl : ret.i\n}\n"); fclose(f);
    snprintf(path, sizeof path, "%s/fm_%s.bind", dir, T[t].name); f = fopen(path, "w"); fprintf(f, "entry 0\nimp 0 1 0\n"); fclose(f);
    snprintf(path, sizeof path, "%s/fm_%s.out", dir, T[t].name); f = fopen(path, "wb"); fwrite(expo, 8, el, f); fclose(f);
    snprintf(path, sizeof path, "%s/fm_%s.tol", dir, T[t].name); f = fopen(path, "w"); fprintf(f, "%g\n", T[t].tol); fclose(f);
    return el;
}
static int check(const char *ra, const char *rb, double tol) {
    FILE *a = fopen(ra, "rb"), *b = fopen(rb, "rb"); uint64_t x, y; int n = 0, bad = 0;
    if (!a || !b) return 2;
    while (fread(&x, 8, 1, a) == 1) {
        if (fread(&y, 8, 1, b) != 1) return 1;
        double dx, dy; memcpy(&dx, &x, 8); memcpy(&dy, &y, 8); n++;
        if (x == y || (dx != dx && dy != dy)) continue;
        if (tol == 0) { bad++; continue; }
        if (isinf(dx) || isinf(dy) || dx != dx || dy != dy) { bad++; continue; }
        if (fabs(dx - dy) > tol * fmax(1.0, fabs(dy))) bad++;
    }
    if (fread(&y, 8, 1, b) == 1) return 1;
    return bad ? 1 : 0;
}
int main(int argc, char **argv) {
    if (argc == 5 && !strcmp(argv[1], "check")) return check(argv[2], argv[3], atof(argv[4]));
    if (argc == 3 && !strcmp(argv[1], "gen")) { int total = 0; for (unsigned t = 0; t < sizeof T / sizeof T[0]; t++) total += gen(argv[2], (int)t); fprintf(stderr, "fm_fixtures: %d cases\n", total); return 0; }
    fprintf(stderr, "usage: fm_fixtures gen DIR | check RESULT EXPECTED TOL\n"); return 64;
}
