/* the reference side of arithmetic.vtra: the same operations, computed by clang, and calls in both directions */
typedef unsigned long u64;
typedef long i64;
static void put_d(u64 *out, int *n, double v) { union { double d; u64 u; } c = { .d = v }; out[(*n)++] = c.u; }
static void put_f(u64 *out, int *n, float v) { union { float f; unsigned u; } c = { .f = v }; out[(*n)++] = c.u; }
static void put_l(u64 *out, int *n, long double v) {
    union { long double l; struct { u64 lo; unsigned short hi; } p; } c;
    c.p.lo = 0; c.p.hi = 0; c.l = v; out[(*n)++] = c.p.lo; out[(*n)++] = c.p.hi;
}
void c_arithmetic(double a, double b, float c, float d, long double e, long double f, u64 *out) {
    int n = 0;
    put_d(out, &n, a + b); put_d(out, &n, a - b); put_d(out, &n, a * b); put_d(out, &n, a / b); put_d(out, &n, -a);
    put_f(out, &n, c + d); put_f(out, &n, c - d); put_f(out, &n, c * d); put_f(out, &n, c / d); put_f(out, &n, -c);
    put_l(out, &n, e + f); put_l(out, &n, e - f); put_l(out, &n, e * f); put_l(out, &n, e / f); put_l(out, &n, -e);
    out[n++] = (a < b) | (a <= b) << 1 | (a > b) << 2 | (a >= b) << 3 | (a == b) << 4 | (a != b) << 5;
    out[n++] = (c < d) | (c <= d) << 1 | (c > d) << 2 | (c >= d) << 3 | (c == d) << 4 | (c != d) << 5;
    out[n++] = (e < f) | (e <= f) << 1 | (e > f) << 2 | (e >= f) << 3 | (e == f) << 4 | (e != f) << 5;
    put_f(out, &n, (float)a); put_d(out, &n, (double)c); put_l(out, &n, (long double)a); put_l(out, &n, (long double)c);
    put_d(out, &n, (double)e); put_f(out, &n, (float)e);
    put_d(out, &n, a + (double)c); put_l(out, &n, e + (long double)a);
}
void c_from_integers(i64 s, u64 u, int w, unsigned x, u64 *out) {
    int n = 0;
    put_d(out, &n, (double)s); put_d(out, &n, (double)u); put_f(out, &n, (float)s); put_f(out, &n, (float)u);
    put_l(out, &n, (long double)s); put_l(out, &n, (long double)u);
    put_d(out, &n, (double)w); put_d(out, &n, (double)x); put_f(out, &n, (float)w); put_l(out, &n, (long double)x);
}
void c_to_integers(double a, float c, long double e, double big, long double wide_big, u64 *out) {
    int n = 0;
    out[n++] = (u64)(i64)a; out[n++] = (u64)(i64)(int)a; out[n++] = (u64)(i64)(i64)c; out[n++] = (u64)(i64)(int)c;
    out[n++] = (u64)(i64)e; out[n++] = (u64)(i64)(int)e;
    out[n++] = (u64)big; out[n++] = (u64)wide_big; out[n++] = (u64)(unsigned)(a < 0 ? -a : a); out[n++] = (u64)(unsigned char)(c < 0 ? -c : c);
}
/* eight integers, ten doubles and extended values: registers run out and the stack takes over */
double c_mixed(long a, double x, int b, float y, long double z, long c, double q, long d, long e, long f, long g, double r, double s, double t,
               double u, double v, double w, double m, long double k, signed char tail) {
    return a + 2 * x + 3 * b + 4 * y + 5 * (double)z + 6 * c + 7 * q + 8 * d + 9 * e + 10 * f + 11 * g + 12 * r + 13 * s + 14 * t + 15 * u
           + 16 * v + 17 * w + 18 * m + 19 * (double)k + 20 * tail;
}
extern double v_mixed(long a, double x, int b, float y, long double z, long c, double q, long d, long e, long f, long g, double r, double s,
                      double t, double u, double v, double w, double m, long double k, signed char tail);
extern long double v_wide(long double a, long double b);
extern float v_single(float a, int b);
extern signed char v_narrow(signed char a, unsigned short b);
double c_calls_back(void) {
    return v_mixed(1, 1.5, -2, 2.25f, 3.125L, 4, 4.5, 5, 6, 7, 8, 5.5, 6.5, 7.5, 8.5, 9.5, 10.5, 11.5, 12.25L, -3)
           + (double)v_wide(10.5L, 0.25L) * 1000 + v_single(2.5f, 4) * 1000000 + v_narrow(-100, 60000) * 100000000.0;
}
signed char c_narrow(signed char a, unsigned short b) { return (signed char)(a + b); }
