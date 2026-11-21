/* nt_fixtures.c : verifiable VBF listings of the thirteen number theory operations (docs/platform/vbf/29 section 6) with their expected output, computed here by an independent implementation over unsigned
   128 bit integers (no shared code with the interpreter). Usage: nt_fixtures DIR. Per operation one listing nt_<op>.vbfs, nt_<op>.out (the result bytes of every case, little endian, the width of the
   operation) and nt_<op>.bind (entry and the write binding). The listings are run with --verify=read like the vector fixtures (they are not in canonical form). */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
typedef unsigned __int128 u128; typedef __int128 s128;
static uint64_t seed = 88172645463325252ull;
static uint64_t rnd(void) { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return seed; }
static uint64_t MK(int w) { return w >= 64 ? ~0ull : ((1ull << w) - 1); }
static uint64_t gcd_(uint64_t a, uint64_t b) { while (b) { uint64_t t = a % b; a = b; b = t; } return a; }
static uint64_t mulmod_(uint64_t a, uint64_t b, uint64_t m) { return m ? (uint64_t)(((u128)a * b) % m) : 0; }
static uint64_t addmod_(uint64_t a, uint64_t b, uint64_t m) { return m ? (uint64_t)(((u128)a + b) % m) : 0; }
static uint64_t submod_(uint64_t a, uint64_t b, uint64_t m) { return m ? (uint64_t)((((u128)a % m) + m - ((u128)b % m)) % m) : 0; }
static uint64_t modexp_(uint64_t a, uint64_t e, uint64_t m) { if (m <= 1) return 0; u128 r = 1, x = a % m; while (e) { if (e & 1) r = (r * x) % m; x = (x * x) % m; e >>= 1; } return (uint64_t)r; }
static void egcd_(uint64_t a, uint64_t b, s128 *x, s128 *y, uint64_t *g) {
    s128 r0 = a, r1 = b, x0 = 1, x1 = 0, y0 = 0, y1 = 1;
    while (r1 != 0) { s128 q = r0 / r1, t = r0 - q * r1; r0 = r1; r1 = t; t = x0 - q * x1; x0 = x1; x1 = t; t = y0 - q * y1; y0 = y1; y1 = t; }
    *x = x0; *y = y0; *g = (uint64_t)r0;
}
static uint64_t modinv_(uint64_t a, uint64_t m) { if (!m) return 0; a %= m; s128 x, y; uint64_t g; egcd_(a, m, &x, &y, &g); if (g != 1) return 0; x %= (s128)m; if (x < 0) x += m; return (uint64_t)x; }
static uint64_t isqrt_(uint64_t n) { uint64_t r = (uint64_t)__builtin_sqrtl((long double)n); while ((u128)r * r > n) r--; while ((u128)(r + 1) * (r + 1) <= n) r++; return r; }
static uint64_t bitrev_(uint64_t a, int w) { uint64_t r = 0; for (int i = 0; i < w; i++) if ((a >> i) & 1) r |= 1ull << (w - 1 - i); return r; }
static u128 clmul_(uint64_t a, uint64_t b) { u128 r = 0; for (int i = 0; i < 64; i++) if ((b >> i) & 1) r ^= (u128)a << i; return r; }

static uint64_t ev(const char *op, int w, uint64_t a, uint64_t b, uint64_t c) {
    uint64_t M = MK(w);
    if (!strcmp(op, "gcd")) return gcd_(a, b);
    if (!strcmp(op, "lcm")) { if (!a || !b) return 0; return (uint64_t)(((u128)(a / gcd_(a, b)) * b)) & M; }
    if (!strcmp(op, "modexp")) return modexp_(a, b, c);
    if (!strcmp(op, "modinv")) return modinv_(a, b);
    if (!strcmp(op, "addmod")) return addmod_(a, b, c);
    if (!strcmp(op, "submod")) return submod_(a, b, c);
    if (!strcmp(op, "mulmod")) return mulmod_(a, b, c);
    if (!strcmp(op, "isqrt")) return isqrt_(a);
    if (!strcmp(op, "bitrev")) return bitrev_(a, w);
    if (!strcmp(op, "clmul")) return (uint64_t)clmul_(a, b) & M;
    if (!strcmp(op, "clmulh")) { u128 p = clmul_(a, b); return (uint64_t)(p >> w) & M; }
    s128 x, y; uint64_t g; egcd_(a, b, &x, &y, &g);
    if (!strcmp(op, "egcd_x")) return (uint64_t)x & M;
    return (uint64_t)y & M;
}

static char B[1 << 20]; static int bl, nv, nt;
#define EM(...) (bl += snprintf(B + bl, sizeof B - bl, __VA_ARGS__))
static uint8_t expo[1 << 16]; static int el;

static uint64_t pick(int w, int k) {
    static const uint64_t sp[] = { 0, 1, 2, 3, 7, 12, 97, 255, 256, 1000, 65535, 65536, 4294967295ull, 4294967296ull, 0x7FFFFFFFFFFFFFFFull, 0x8000000000000000ull, 0xFFFFFFFFFFFFFFFFull, 0xFFFFFFFFFFFFFFC5ull, 1000000007ull, 998244353ull };
    uint64_t v = (k < 20) ? sp[k] : rnd();
    if (k >= 20 && (k % 3 == 0)) v >>= (rnd() % 60);
    return v & MK(w);
}

static void gen(const char *outdir, const char *op, int nargs, int w, int count) {
    char path[512]; FILE *f; int tw = 1, ti = 0; bl = 0; nv = 0; el = 0;
    (void)ti; (void)tw;
    /* types: t0 i64, t1 iW (equal to t0 when W is 64), t2 fn(i64,i64,i64)->i64, t3 fn()->i64 */
    int tI = (w == 64) ? 0 : 1, tF = (w == 64) ? 1 : 2, tM = (w == 64) ? 2 : 3;
    int bytes = w == 8 ? 1 : w == 16 ? 2 : w == 32 ? 4 : 8;
    for (int k = 0; k < count; k++) {
        uint64_t v[3]; for (int j = 0; j < 3; j++) v[j] = pick(w, (k + 3 * j) % 29 + (k >= 20 ? 20 : 0));
        if (nargs == 3 && (!strcmp(op, "modexp") || !strcmp(op, "addmod") || !strcmp(op, "submod") || !strcmp(op, "mulmod")) && k % 5 != 0 && v[2] == 0) v[2] = 1000003 & MK(w);
        int a[3];
        for (int j = 0; j < nargs; j++) { a[j] = nv++; int64_t sv = (int64_t)(w == 64 ? v[j] : (uint64_t)((int64_t)(v[j] << (64 - w)) >> (64 - w))); EM("  (%%t%d, #%lld) -> %%v%d : iconst\n", tI, (long long)sv, a[j]); }
        int r = nv++;
        if (nargs == 1) EM("  (%%v%d) -> %%v%d : %s\n", a[0], r, op); else if (nargs == 2) EM("  (%%v%d, %%v%d) -> %%v%d : %s\n", a[0], a[1], r, op); else EM("  (%%v%d, %%v%d, %%v%d) -> %%v%d : %s\n", a[0], a[1], a[2], r, op);
        int al = nv++, p0 = nv++, p1 = nv++, one = nv++, ln = nv++, rr = nv++;
        EM("  (%%t%d, #0) -> %%v%d : alloca\n  (%%v%d, %%v%d) -> - : store.n\n  (%%v%d) -> %%v%d : ptrtoint\n  (%%t0, %%v%d) -> %%v%d : trunc\n", tI, al, r, al, al, p0, p0, p1);
        EM("  (#1) -> %%v%d : iconst.64\n  (#%d) -> %%v%d : iconst.64\n  (%%v%d, %%v%d, %%v%d) -> %%v%d : call @e0\n", one, bytes, ln, one, p1, ln, rr);
        uint64_t res = ev(op, w, v[0], nargs > 1 ? v[1] : 0, nargs > 2 ? v[2] : 0);
        memcpy(expo + el, &res, bytes); el += bytes;
    }
    snprintf(path, sizeof path, "%s/nt_%s_w%d.vbfs", outdir, op, w); f = fopen(path, "w");
    fprintf(f, "vbf 2.0\nflags library\nfeatures\nmodule version 0.0.0 profile release opt 1 ptr-width erased endian erased lang 0\n\nimport module 0x565158434a757c676e69101b020d343f262128d3dac5ccf7fef9e0eb929d848f { used 0}\n\n");
    fprintf(f, "type %%t0 = i64\n");
    if (w != 64) fprintf(f, "type %%t1 = i%d\n", w);
    fprintf(f, "type %%t%d = fn(%%t0, %%t0, %%t0) -> %%t0\ntype %%t%d = fn() -> %%t0\n\nentity @e0 : import-fn %%t%d\nentity @e1 : fn %%t%d\nexport @e1\n\nfn @e1 {\nbb0():\n", tF, tM, tF, tM);
    fputs(B, f); fprintf(f, "  (#0) -> ctl : ret.i\n}\n"); fclose(f);
    snprintf(path, sizeof path, "%s/nt_%s_w%d.bind", outdir, op, w); f = fopen(path, "w"); fprintf(f, "entry 0\nimp 0 1 0\n"); fclose(f);
    snprintf(path, sizeof path, "%s/nt_%s_w%d.out", outdir, op, w); f = fopen(path, "wb"); fwrite(expo, 1, el, f); fclose(f);
    snprintf(path, sizeof path, "%s/nt_%s_w%d.rc", outdir, op, w); f = fopen(path, "w"); fprintf(f, "0\n"); fclose(f);
}

int main(int argc, char **argv) {
    static const struct { const char *op; int n; } ops[] = { {"gcd", 2}, {"lcm", 2}, {"modexp", 3}, {"modinv", 2}, {"addmod", 3}, {"submod", 3}, {"mulmod", 3}, {"isqrt", 1}, {"bitrev", 1}, {"clmul", 2}, {"clmulh", 2}, {"egcd_x", 2}, {"egcd_y", 2} };
    static const int widths[] = { 8, 16, 32, 64 };
    if (argc != 2) { fprintf(stderr, "usage: nt_fixtures DIR\n"); return 64; }
    for (unsigned i = 0; i < sizeof ops / sizeof ops[0]; i++) for (int j = 0; j < 4; j++) gen(argv[1], ops[i].op, ops[i].n, widths[j], 44);
    return 0;
}
