/* vec_fixtures.c : the vector fixtures of the lowering tests (vec_oracle.c, an independent scalar implementation of docs/platform/vbf/27) emitted as verifiable VBF listings: alloca with its tier,
   ptrtoint followed by trunc to the import signature, gep.byte spelled as ptrcast and gep.elem.pu, the features line and the import row, bindings in the .bind file. Same expected output.
   --- original header follows --- */
/* vec_oracle.c : generator of the vector differential cases of the lowering. For every vec operation it writes DIR/NAME.vbfs (a listing that loads inputs from a data blob, applies the operation to several
   shapes and writes every result to standard output), DIR/NAME.bind and DIR/NAME.out (the expected standard output). The expected bytes are computed here by an independent scalar implementation of the
   specification (docs/platform/vbf/27-vector-and-atomic-operations.md) in plain C, lane by lane, never by the lowering. Usage: vec_oracle DIR. Build: cc -O0 -ffp-contract=off vec_oracle.c -lm */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <math.h>

typedef struct { int fl; int bits; } El;
typedef struct { El e; int n; } Vt;
typedef unsigned __int128 u128;
typedef __int128 s128;

static uint64_t rs = 88172645463325252ULL;
static uint64_t rnd(void) { rs ^= rs << 13; rs ^= rs >> 7; rs ^= rs << 17; return rs; }
static uint64_t MK(int b) { return b >= 64 ? ~0ULL : ((1ULL << b) - 1); }
static int64_t SX(uint64_t v, int b) { return b >= 64 ? (int64_t)v : ((int64_t)(v << (64 - b))) >> (64 - b); }
static int wb(El e) { return e.bits / 8; }
static int vbytes(Vt t) { return wb(t.e) * t.n; }
static uint64_t lane(const uint8_t *p, El e, int i) { uint64_t v = 0; memcpy(&v, p + i * wb(e), wb(e)); return v; }
static void put(uint8_t *p, El e, int i, uint64_t v) { memcpy(p + i * wb(e), &v, wb(e)); }
static double lf(const uint8_t *p, El e, int i) { if (e.bits == 32) { float f; memcpy(&f, p + 4 * i, 4); return f; } double d; memcpy(&d, p + 8 * i, 8); return d; }
static void putf(uint8_t *p, El e, int i, double d) { if (e.bits == 32) { float f = (float)d; memcpy(p + 4 * i, &f, 4); } else memcpy(p + 8 * i, &d, 8); }

/* ---- listing state */
static char B[1 << 20]; static int bl;
#define EM(...) (bl += sprintf(B + bl, __VA_ARGS__))
static int nv, nc;
static int tk[512], ta[512], tb[512], nt;
static uint8_t data[1 << 16]; static int dl;
static int cons[512];
static uint8_t expo[1 << 16]; static int el;

static int ty(int k, int a, int b) {
    for (int i = 0; i < nt; i++) if (tk[i] == k && ta[i] == a && tb[i] == b) return i;
    tk[nt] = k; ta[nt] = a; tb[nt] = b; return nt++;
}
static int tys(El e) { return ty(e.fl ? 'f' : 'i', e.bits, 0); }
static int tyv(Vt t) { return ty('v', tys(t.e), t.n); }
static int add_data(const uint8_t *p, int n) { dl = (dl + 15) & ~15; int o = dl; memcpy(data + o, p, n); dl += n; return o; }
static int new_const(int off) { cons[nc] = off; return nc++; }

static int load_vec(Vt t, const uint8_t *p) {
    int c = new_const(add_data(p, vbytes(t))), v = nv++, q = nv++, r = nv++;
    EM("  (%%c%d) -> %%v%d : cref\n  (%%t%d, %%v%d) -> %%v%d : ptrcast\n  (%%v%d) -> %%v%d : load.n\n", c, v, tyv(t), v, q, q, r);
    return r;
}
static int iconst(uint64_t v) { int r = nv++; EM("  (#%lld) -> %%v%d : iconst.64\n", (long long)v, r); return r; }
static void out_val(int v, int tyid, const uint8_t *exp, int n) {
    int a = nv++; EM("  (%%t%d, #0) -> %%v%d : alloca\n  (%%v%d, %%v%d) -> - : store.n\n", tyid, a, v, a);
    int i0 = nv++, i = nv++; EM("  (%%v%d) -> %%v%d : ptrtoint\n  (%%t0, %%v%d) -> %%v%d : trunc\n", a, i0, i0, i);
    int f = iconst(1), l = iconst(n), r = nv++;
    EM("  (%%v%d, %%v%d, %%v%d) -> %%v%d : call @e0\n", f, i, l, r);
    memcpy(expo + el, exp, n); el += n;
}
static int op1(const char *m, int a) { int r = nv++; EM("  (%%v%d) -> %%v%d : %s\n", a, r, m); return r; }
static int op2(const char *m, int a, int b) { int r = nv++; EM("  (%%v%d, %%v%d) -> %%v%d : %s\n", a, b, r, m); return r; }
static int op3(const char *m, int a, int b, int c) { int r = nv++; EM("  (%%v%d, %%v%d, %%v%d) -> %%v%d : %s\n", a, b, c, r, m); return r; }

static double fpool[] = { 0, -0.0, 1, -1, 0.5, 1.5, -2.25, 100, -3.75, 1e10, 3.0e-5, 16777217.0, 65504.0, 7, -8.5, 2.5 };
static double fspecial[] = { INFINITY, -INFINITY, NAN };
/* flavor 0 normal, 1 floats may be nan or infinite, 2 mask lanes (zero, all ones, other nonzero), 3 shift counts, 4 small signed indices */
static void gen(uint8_t *p, Vt t, int flavor) {
    for (int i = 0; i < t.n; i++) {
        if (t.e.fl) {
            double d = fpool[rnd() % 16];
            if (flavor == 1 && rnd() % 4 == 0) d = fspecial[rnd() % 3];
            if (flavor == 0 && rnd() % 3 == 0) d = (double)(int)(rnd() % 2001) / 8.0 - 100.0;
            putf(p, t.e, i, d);
        } else {
            int b = t.e.bits; uint64_t v, r = rnd();
            switch (r % 8) { case 0: v = 0; break; case 1: v = 1; break; case 2: v = MK(b) >> 1; break; case 3: v = 1ULL << (b - 1); break;
                case 4: v = MK(b); break; case 5: v = (r >> 8) % 16; break; default: v = rnd(); }
            if (flavor == 2) { switch (rnd() % 3) { case 0: v = 0; break; case 1: v = MK(b); break; default: v = (rnd() % MK(b > 32 ? 32 : b)) | 1; } }
            if (flavor == 3) v = rnd() % (b + 4);
            if (flavor == 4) v = (uint64_t)((int64_t)(rnd() % 16) - 8);
            put(p, t.e, i, v & MK(b));
        }
    }
}

static void hdr(FILE *f, const char *name, int hasdata) {
    fprintf(f, "vbf 2.0\nflags library\nfeatures vector\nmodule version 0.0.0 profile release opt 1 ptr-width erased endian erased lang 0\n\nimport module 0x565158434a757c676e69101b020d343f262128d3dac5ccf7fef9e0eb929d848f { used 0}\n\n");
    int ti = ty('i', 64, 0), fnw = ty('F', 3, ti), fnm = ty('F', 0, ti);
    (void)name; (void)hasdata;
    for (int i = 0; i < nt; i++) {
        fprintf(f, "type %%t%d = ", i);
        switch (tk[i]) {
        case 'i': fprintf(f, "i%d\n", ta[i]); break;
        case 'f': fprintf(f, "f%d\n", ta[i]); break;
        case 'v': fprintf(f, "vec(%%t%d, %d)\n", ta[i], tb[i]); break;
        case 'a': fprintf(f, "array(%%t%d, %d)\n", ta[i], tb[i]); break;
        case 'F': if (ta[i] == 3) fprintf(f, "fn(%%t%d, %%t%d, %%t%d) -> %%t%d\n", ti, ti, ti, tb[i]); else fprintf(f, "fn() -> %%t%d\n", tb[i]); break;
        }
    }
    fprintf(f, "\n");
    for (int i = 0; i < nc; i++) fprintf(f, "const %%c%d = dataaddr %%d0 %d\n", i, cons[i]);
    fprintf(f, "\ndata %%d0 = bytes 0x");
    for (int i = 0; i < (dl ? dl : 1); i++) fprintf(f, "%02x", data[i]);
    fprintf(f, " align 16\n\nentity @e0 : import-fn %%t%d\nentity @e1 : fn %%t%d\nexport @e1\n\nfn @e1 {\nbb0():\n", fnw, fnm);
    fputs(B, f);
    fprintf(f, "  (#0) -> ctl : ret.i\n}\n");
}

static const char *outdir;
static void begin(void) { bl = 0; nv = 0; nc = 0; nt = 0; dl = 0; el = 0; ty('i', 64, 0); }
static void finish(const char *name) {
    char path[512]; FILE *f;
    snprintf(path, sizeof path, "%s/%s.vbfs", outdir, name); f = fopen(path, "w"); hdr(f, name, 1); fclose(f);
    snprintf(path, sizeof path, "%s/%s.bind", outdir, name); f = fopen(path, "w"); fprintf(f, "entry 0\nimp 0 1 0\n"); fclose(f);
    snprintf(path, sizeof path, "%s/%s.out", outdir, name); f = fopen(path, "wb"); fwrite(expo, 1, el, f); fclose(f);
    snprintf(path, sizeof path, "%s/%s.rc", outdir, name); f = fopen(path, "w"); fprintf(f, "0\n"); fclose(f);
}

/* ---- oracle lane functions */
static uint64_t ibin(const char *op, uint64_t a, uint64_t b, int bits) {
    uint64_t M = MK(bits); int64_t sa = SX(a, bits), sb = SX(b, bits);
    s128 mx = (s128)(M >> 1), mn = -mx - 1;
    if (!strcmp(op, "add")) return (a + b) & M;
    if (!strcmp(op, "sub")) return (a - b) & M;
    if (!strcmp(op, "mul")) return (a * b) & M;
    if (!strcmp(op, "and")) return a & b;
    if (!strcmp(op, "or")) return a | b;
    if (!strcmp(op, "xor")) return a ^ b;
    if (!strcmp(op, "shl")) return b >= (uint64_t)bits ? 0 : (a << b) & M;
    if (!strcmp(op, "lshr")) return b >= (uint64_t)bits ? 0 : a >> b;
    if (!strcmp(op, "ashr")) return b >= (uint64_t)bits ? (sa < 0 ? M : 0) : ((uint64_t)(sa >> b)) & M;
    if (!strcmp(op, "sadd_sat")) { s128 s = (s128)sa + sb; if (s > mx) s = mx; if (s < mn) s = mn; return (uint64_t)s & M; }
    if (!strcmp(op, "ssub_sat")) { s128 s = (s128)sa - sb; if (s > mx) s = mx; if (s < mn) s = mn; return (uint64_t)s & M; }
    if (!strcmp(op, "uadd_sat")) { u128 s = (u128)a + b; return s > M ? M : (uint64_t)s; }
    if (!strcmp(op, "usub_sat")) return a < b ? 0 : a - b;
    if (!strcmp(op, "smulhi")) return (uint64_t)(((s128)sa * sb) >> bits) & M;
    if (!strcmp(op, "umulhi")) return (uint64_t)(((u128)a * b) >> bits) & M;
    if (!strcmp(op, "smin")) return sa < sb ? a : b;
    if (!strcmp(op, "smax")) return sa > sb ? a : b;
    if (!strcmp(op, "umin")) return a < b ? a : b;
    if (!strcmp(op, "umax")) return a > b ? a : b;
    if (!strcmp(op, "eq")) return a == b ? M : 0;
    if (!strcmp(op, "ne")) return a != b ? M : 0;
    if (!strcmp(op, "slt")) return sa < sb ? M : 0;
    if (!strcmp(op, "sle")) return sa <= sb ? M : 0;
    if (!strcmp(op, "sgt")) return sa > sb ? M : 0;
    if (!strcmp(op, "sge")) return sa >= sb ? M : 0;
    if (!strcmp(op, "ult")) return a < b ? M : 0;
    if (!strcmp(op, "ule")) return a <= b ? M : 0;
    if (!strcmp(op, "ugt")) return a > b ? M : 0;
    if (!strcmp(op, "uge")) return a >= b ? M : 0;
    fprintf(stderr, "oracle: unknown int op %s\n", op); exit(2);
}
static double fbin(const char *op, double a, double b, int bits, int *mask) {
    volatile float fa = (float)a, fb = (float)b, fr = 0; volatile double da = a, db = b, dr = 0; *mask = 0;
    if (!strcmp(op, "add")) { if (bits == 32) { fr = fa + fb; return fr; } dr = da + db; return dr; }
    if (!strcmp(op, "sub")) { if (bits == 32) { fr = fa - fb; return fr; } dr = da - db; return dr; }
    if (!strcmp(op, "mul")) { if (bits == 32) { fr = fa * fb; return fr; } dr = da * db; return dr; }
    if (!strcmp(op, "div")) { if (bits == 32) { fr = fa / fb; return fr; } dr = da / db; return dr; }
    if (!strcmp(op, "fmin")) return a < b ? a : b;
    if (!strcmp(op, "fmax")) return a > b ? a : b;
    *mask = 1;
    if (!strcmp(op, "feq")) return a == b;
    if (!strcmp(op, "fne")) return a != b;
    if (!strcmp(op, "flt")) return a < b;
    if (!strcmp(op, "fle")) return a <= b;
    if (!strcmp(op, "fgt")) return a > b;
    if (!strcmp(op, "fge")) return a >= b;
    fprintf(stderr, "oracle: unknown float op %s\n", op); exit(2);
}

static const Vt ishapes[] = { {{0, 8}, 16}, {{0, 16}, 8}, {{0, 32}, 4}, {{0, 64}, 2}, {{0, 32}, 8} };
static const Vt fshapes[] = { {{1, 32}, 4}, {{1, 64}, 2}, {{1, 32}, 8} };
#define NI 5
#define NF 3
static El I(int b) { El e = {0, b}; return e; }
static El F(int b) { El e = {1, b}; return e; }
static Vt V(El e, int n) { Vt t = {e, n}; return t; }

static void fbits(uint8_t *p, El e, int i, double d) { putf(p, e, i, d); }

/* element wise binary and unary operations on one shape; results stored through out_val */
static void do_bin(const char *op, Vt t, int flavor_b) {
    uint8_t a[64], b[64], r[64]; int i, m, mk;
    int fl = t.e.fl;
    gen(a, t, 0); gen(b, t, flavor_b);
    if (fl && (!strcmp(op, "fmin") || !strcmp(op, "fmax") || op[0] == 'f')) { gen(a, t, 1); gen(b, t, 1); }
    int va = load_vec(t, a), vb = load_vec(t, b);
    char nm[64]; snprintf(nm, sizeof nm, "vec.%s", op);
    int rv = op2(nm, va, vb), rtid;
    int ismask = !strcmp(op, "eq") || !strcmp(op, "ne") || !strcmp(op, "slt") || !strcmp(op, "sle") || !strcmp(op, "sgt") || !strcmp(op, "sge") ||
                 !strcmp(op, "ult") || !strcmp(op, "ule") || !strcmp(op, "ugt") || !strcmp(op, "uge") || (fl && op[0] == 'f' && strcmp(op, "fmin") && strcmp(op, "fmax"));
    Vt rt = t; if (ismask) rt = V(I(t.e.bits), t.n);
    rtid = tyv(rt);
    for (i = 0; i < t.n; i++) {
        if (fl) {
            double x = lf(a, t.e, i), y = lf(b, t.e, i); const char *o = op;
            double v = fbin(o, x, y, t.e.bits, &mk);
            if (!strcmp(op, "fmin") || !strcmp(op, "fmax")) { int take = !strcmp(op, "fmin") ? x < y : x > y; memcpy(r + i * wb(t.e), (take ? a : b) + i * wb(t.e), wb(t.e)); }
            else if (mk) put(r, rt.e, i, v != 0 ? MK(rt.e.bits) : 0);
            else putf(r, t.e, i, v);
        } else put(r, rt.e, i, ibin(op, lane(a, t.e, i), lane(b, t.e, i), t.e.bits));
    }
    (void)m;
    out_val(rv, rtid, r, vbytes(rt));
}

static void do_un(const char *op, Vt t) {
    uint8_t a[64], r[64]; int i;
    gen(a, t, 0);
    if (t.e.fl && !strcmp(op, "sqrt")) for (i = 0; i < t.n; i++) { double d = lf(a, t.e, i); if (d < 0) putf(a, t.e, i, -d); }
    int va = load_vec(t, a); char nm[64]; snprintf(nm, sizeof nm, "vec.%s", op);
    int rv = op1(nm, va);
    for (i = 0; i < t.n; i++) {
        if (t.e.fl) {
            uint64_t v = lane(a, t.e, i), sg = 1ULL << (t.e.bits - 1);
            if (!strcmp(op, "neg")) put(r, t.e, i, v ^ sg);
            else if (!strcmp(op, "abs")) put(r, t.e, i, v & ~sg);
            else { double d = lf(a, t.e, i); volatile float f = (float)d; volatile double dd = d;
                if (t.e.bits == 32) { f = sqrtf(f); putf(r, t.e, i, f); } else { dd = sqrt(dd); putf(r, t.e, i, dd); } }
        } else {
            uint64_t v = lane(a, t.e, i), M = MK(t.e.bits), o;
            if (!strcmp(op, "neg")) o = (0 - v) & M; else if (!strcmp(op, "abs")) o = SX(v, t.e.bits) < 0 ? (0 - v) & M : v;
            else if (!strcmp(op, "not")) o = ~v & M; else o = __builtin_popcountll(v);
            put(r, t.e, i, o);
        }
    }
    out_val(rv, tyv(t), r, vbytes(t));
}

static void case_arith(const char *name, const char *op, int ints, int floats, int nint, int nflt, int fb) {
    begin();
    for (int i = 0; ints && i < nint; i++) do_bin(op, ishapes[i], fb);
    for (int i = 0; floats && i < nflt; i++) do_bin(op, fshapes[i], fb);
    finish(name);
}

static void case_unary(const char *name, const char *op, int ints, int floats) {
    begin();
    for (int i = 0; ints && i < NI; i++) do_un(op, ishapes[i]);
    for (int i = 0; floats && i < NF; i++) do_un(op, fshapes[i]);
    finish(name);
}

static void case_fma(void) {
    begin();
    for (int s = 0; s < NF; s++) {
        Vt t = fshapes[s]; uint8_t a[64], b[64], c[64], r[64]; gen(a, t, 0); gen(b, t, 0); gen(c, t, 0);
        int rv = op3("vec.fma", load_vec(t, a), load_vec(t, b), load_vec(t, c));
        for (int i = 0; i < t.n; i++) { if (t.e.bits == 32) putf(r, t.e, i, fmaf((float)lf(a, t.e, i), (float)lf(b, t.e, i), (float)lf(c, t.e, i))); else putf(r, t.e, i, fma(lf(a, t.e, i), lf(b, t.e, i), lf(c, t.e, i))); }
        out_val(rv, tyv(t), r, vbytes(t));
    }
    finish("fma");
}

static void case_addc(const char *op) {
    begin();
    for (int s = 0; s < NI; s++) {
        Vt t = ishapes[s]; uint8_t a[64], b[64], c[64], r[64]; gen(a, t, 0); gen(b, t, 0); gen(c, t, 0);
        int rv = op3(op, load_vec(t, a), load_vec(t, b), load_vec(t, c));
        for (int i = 0; i < t.n; i++) {
            u128 s2 = (u128)lane(a, t.e, i) + lane(b, t.e, i) + (lane(c, t.e, i) & 1); uint64_t M = MK(t.e.bits);
            put(r, t.e, i, !strcmp(op, "vec.addc_sum") ? (uint64_t)s2 & M : ((s2 >> t.e.bits) & 1));
        }
        out_val(rv, tyv(t), r, vbytes(t));
    }
    finish(!strcmp(op, "vec.addc_sum") ? "addc_sum" : "addc_carry");
}

static void case_select(void) {
    begin();
    Vt ts[] = { V(I(32), 4), V(F(32), 4), V(I(8), 16), V(F(64), 2) };
    for (int s = 0; s < 4; s++) {
        Vt t = ts[s]; Vt mt = V(I(t.e.bits), t.n); uint8_t m[64], a[64], b[64], r[64]; gen(m, mt, 2); gen(a, t, 0); gen(b, t, 0);
        int rv = op3("vec.select", load_vec(mt, m), load_vec(t, a), load_vec(t, b));
        for (int i = 0; i < t.n; i++) memcpy(r + i * wb(t.e), (lane(m, mt.e, i) != 0 ? a : b) + i * wb(t.e), wb(t.e));
        out_val(rv, tyv(t), r, vbytes(t));
    }
    finish("select");
}

static void case_lanes(void) {
    begin();
    Vt ts[] = { V(I(8), 16), V(I(32), 4), V(F(64), 2), V(I(16), 8) };
    for (int s = 0; s < 4; s++) {
        Vt t = ts[s]; uint8_t a[64], r[64]; gen(a, t, 0);
        int va = load_vec(t, a), sc;
        /* splat of a scalar lane taken from the vector */
        for (int k = 0; k < 2; k++) {
            int ln = k == 0 ? 0 : t.n - 1; sc = nv++;
            char buf[64]; snprintf(buf, sizeof buf, "#%d", ln);
            EM("  (%%v%d, %s) -> %%v%d : vec.extract\n", va, buf, sc);
            uint8_t e[8] = {0}; memcpy(e, a + ln * wb(t.e), wb(t.e));
            out_val(sc, tys(t.e), e, wb(t.e));
            int sp = nv++; EM("  (%%t%d, %%v%d) -> %%v%d : vec.splat\n", tyv(t), sc, sp);
            for (int i = 0; i < t.n; i++) memcpy(r + i * wb(t.e), e, wb(t.e));
            out_val(sp, tyv(t), r, vbytes(t));
            int ls = nv++; EM("  (%%v%d, #%d) -> %%v%d : vec.lane_splat\n", va, ln, ls);
            out_val(ls, tyv(t), r, vbytes(t));
        }
        int ln = t.n / 2; uint8_t nw[8]; for (int i = 0; i < 8; i++) nw[i] = (uint8_t)(rnd() | 1);
        int c = new_const(add_data(nw, 8)), p = nv++, q = nv++, sv = nv++, ins = nv++;
        EM("  (%%c%d) -> %%v%d : cref\n  (%%t%d, %%v%d) -> %%v%d : ptrcast\n  (%%v%d) -> %%v%d : load.n\n", c, p, tys(t.e), p, q, q, sv);
        EM("  (%%v%d, %%v%d, #%d) -> %%v%d : vec.insert\n", va, sv, ln, ins);
        memcpy(r, a, vbytes(t)); memcpy(r + ln * wb(t.e), nw, wb(t.e));
        out_val(ins, tyv(t), r, vbytes(t));
    }
    finish("lanes");
}

static void case_shuffle(void) {
    begin();
    Vt ts[] = { V(I(32), 4), V(I(8), 16), V(I(16), 8), V(F(64), 2) };
    int outn[] = { 4, 16, 4, 2 };
    for (int s = 0; s < 4; s++) {
        Vt t = ts[s]; uint8_t a[64], b[64], r[64]; gen(a, t, 0); gen(b, t, 0);
        int va = load_vec(t, a), vb = load_vec(t, b), rv = nv++; int n = outn[s], idx[64];
        Vt rt = V(t.e, n);
        EM("  (%%v%d, %%v%d, %%t%d, [", va, vb, tyv(rt));
        for (int j = 0; j < n; j++) { idx[j] = (int)(rnd() % (2 * t.n)); EM("%s#%d", j ? ", " : "", idx[j]); }
        EM("]) -> %%v%d : vec.shuffle\n", rv);
        for (int j = 0; j < n; j++) memcpy(r + j * wb(t.e), (idx[j] < t.n ? a + idx[j] * wb(t.e) : b + (idx[j] - t.n) * wb(t.e)), wb(t.e));
        out_val(rv, tyv(rt), r, vbytes(rt));
    }
    /* result with more lanes than the sources */
    { Vt t = V(I(32), 4), rt = V(I(32), 8); uint8_t a[64], b[64], r[64]; gen(a, t, 0); gen(b, t, 0);
      int va = load_vec(t, a), vb = load_vec(t, b), rv = nv++;
      EM("  (%%v%d, %%v%d, %%t%d, [#7, #6, #5, #4, #3, #2, #1, #0]) -> %%v%d : vec.shuffle\n", va, vb, tyv(rt), rv);
      for (int j = 0; j < 8; j++) { int k = 7 - j; memcpy(r + 4 * j, k < 4 ? a + 4 * k : b + 4 * (k - 4), 4); }
      out_val(rv, tyv(rt), r, 32); }
    finish("shuffle");
}

static void case_perm(const char *name, const char *op) {
    begin();
    Vt ts[] = { V(I(32), 4), V(I(16), 8), V(I(8), 16), V(F(64), 2), V(I(32), 8) };
    for (int s = 0; s < 5; s++) {
        Vt t = ts[s]; uint8_t a[64], b[64], r[64]; gen(a, t, 0); gen(b, t, 0);
        int va = load_vec(t, a), vb = load_vec(t, b), rv; int n = t.n, h = n / 2;
        char nm[64]; snprintf(nm, sizeof nm, "vec.%s", op);
        if (!strcmp(op, "reverse")) rv = op1(nm, va); else rv = op2(nm, va, vb);
        for (int j = 0; j < n; j++) {
            const uint8_t *src; int ln, m = j / 2, ev = j % 2 == 0;
            if (!strcmp(op, "zip_lo")) { src = ev ? a : b; ln = m; }
            else if (!strcmp(op, "zip_hi")) { src = ev ? a : b; ln = h + m; }
            else if (!strcmp(op, "unzip_even")) { src = j < h ? a : b; ln = 2 * (j < h ? j : j - h); }
            else if (!strcmp(op, "unzip_odd")) { src = j < h ? a : b; ln = 2 * (j < h ? j : j - h) + 1; }
            else if (!strcmp(op, "trn_even")) { src = ev ? a : b; ln = ev ? j : j - 1; }
            else if (!strcmp(op, "trn_odd")) { src = ev ? a : b; ln = ev ? j + 1 : j; }
            else { src = a; ln = n - 1 - j; }
            memcpy(r + j * wb(t.e), src + ln * wb(t.e), wb(t.e));
        }
        out_val(rv, tyv(t), r, vbytes(t));
    }
    finish(name);
}

static const char *rwords[] = { "add", "mul", "and", "or", "xor", "smin", "smax", "umax", "umin" };
static const char *fwords[] = { "fadd", "fadd.fast", "fmul", "fmin", "fmax" };
static void case_reduce(void) {
    begin();
    for (int s = 0; s < 4; s++) {
        Vt t = ishapes[s]; uint8_t a[64]; gen(a, t, 0); int va = load_vec(t, a);
        for (int w = 0; w < 9; w++) {
            int rv = nv++; EM("  (%s, %%v%d) -> %%v%d : vec.reduce\n", rwords[w], va, rv);
            uint64_t acc = lane(a, t.e, 0); const char *o = rwords[w];
            const char *m = !strcmp(o, "add") ? "add" : !strcmp(o, "mul") ? "mul" : o;
            for (int i = 1; i < t.n; i++) acc = ibin(m, acc, lane(a, t.e, i), t.e.bits);
            uint8_t e[8] = {0}; memcpy(e, &acc, wb(t.e)); out_val(rv, tys(t.e), e, wb(t.e));
        }
    }
    for (int s = 0; s < 2; s++) {
        Vt t = fshapes[s]; uint8_t a[64]; gen(a, t, 1); int va = load_vec(t, a);
        for (int w = 0; w < 5; w++) {
            int rv = nv++; EM("  (%s, %%v%d) -> %%v%d : vec.reduce\n", fwords[w], va, rv);
            double acc = lf(a, t.e, 0); uint8_t e[8] = {0}; uint64_t bitsacc = lane(a, t.e, 0);
            for (int i = 1; i < t.n; i++) {
                double x = lf(a, t.e, i); int mk; const char *o = w < 2 ? "add" : w == 2 ? "mul" : w == 3 ? "fmin" : "fmax";
                if (w == 3 || w == 4) { int take = w == 3 ? acc < x : acc > x; if (!take) { acc = x; bitsacc = lane(a, t.e, i); } }
                else { acc = fbin(o, acc, x, t.e.bits, &mk); if (t.e.bits == 32) { float f = (float)acc; uint32_t u; memcpy(&u, &f, 4); bitsacc = u; } else memcpy(&bitsacc, &acc, 8); }
            }
            memcpy(e, &bitsacc, wb(t.e)); out_val(rv, tys(t.e), e, wb(t.e));
        }
    }
    finish("reduce");
}

static void case_movemask(void) {
    begin();
    Vt ts[] = { V(I(8), 16), V(I(16), 8), V(I(32), 4), V(I(64), 2), V(F(32), 4), V(I(32), 8) };
    for (int s = 0; s < 6; s++) {
        Vt t = ts[s]; uint8_t a[64]; gen(a, t, 1); int va = load_vec(t, a), rv = op1("vec.movemask", va);
        uint64_t m = 0; for (int i = 0; i < t.n; i++) m |= ((lane(a, t.e, i) >> (t.e.bits - 1)) & 1) << i;
        out_val(rv, ty('i', 64, 0), (uint8_t *)&m, 8);
    }
    finish("movemask");
}

static void case_widen(void) {
    begin();
    Vt ts[] = { V(I(8), 16), V(I(16), 8), V(I(32), 4) };
    const char *ops[] = { "widen_lo_s", "widen_hi_s", "widen_lo_u", "widen_hi_u", "smul_wide_lo", "smul_wide_hi", "umul_wide_lo", "umul_wide_hi" };
    for (int s = 0; s < 3; s++) {
        Vt t = ts[s]; Vt rt = V(I(t.e.bits * 2), t.n / 2); uint8_t a[64], b[64], r[64]; gen(a, t, 0); gen(b, t, 0);
        int va = load_vec(t, a), vb = load_vec(t, b);
        for (int o = 0; o < 8; o++) {
            char nm[64]; snprintf(nm, sizeof nm, "vec.%s", ops[o]); int rv = o < 4 ? op1(nm, va) : op2(nm, va, vb);
            int hi = (o % 4) % 2 == 1 ? 1 : 0, sg = o < 4 ? o < 2 : o < 6; int h = t.n / 2;
            for (int j = 0; j < h; j++) {
                int k = j + (hi ? h : 0); uint64_t x = lane(a, t.e, k), y = lane(b, t.e, k), v;
                if (o < 4) v = sg ? (uint64_t)SX(x, t.e.bits) : x; else v = sg ? (uint64_t)(SX(x, t.e.bits) * SX(y, t.e.bits)) : x * y;
                put(r, rt.e, j, v & MK(rt.e.bits));
            }
            out_val(rv, tyv(rt), r, vbytes(rt));
        }
    }
    finish("widen");
}

static void case_dot(void) {
    begin();
    struct { Vt t; int g; int sg; const char *op; } cs[] = {
        { V(I(8), 16), 4, 1, "dot4_s" }, { V(I(8), 16), 4, 0, "dot4_u" }, { V(I(8), 32), 4, 1, "dot4_s" }, { V(I(16), 8), 2, 1, "dot2_s" }, { V(I(16), 8), 2, 0, "dot2_u" }, { V(I(16), 16), 2, 1, "dot2_s" } };
    for (int s = 0; s < 6; s++) {
        Vt t = cs[s].t; int g = cs[s].g; Vt rt = V(I(32), t.n / g); uint8_t a[64], b[64], r[64]; gen(a, t, 0); gen(b, t, 0);
        char nm[64]; snprintf(nm, sizeof nm, "vec.%s", cs[s].op);
        int rv = op2(nm, load_vec(t, a), load_vec(t, b));
        for (int j = 0; j < rt.n; j++) {
            int64_t acc = 0;
            for (int k = 0; k < g; k++) { uint64_t x = lane(a, t.e, g * j + k), y = lane(b, t.e, g * j + k);
                acc += cs[s].sg ? SX(x, t.e.bits) * SX(y, t.e.bits) : (int64_t)(x * y); }
            put(r, rt.e, j, (uint64_t)acc & 0xFFFFFFFFu);
        }
        out_val(rv, tyv(rt), r, vbytes(rt));
    }
    Vt fs[] = { V(F(32), 4), V(F(64), 2), V(F(32), 8) };
    for (int s = 0; s < 3; s++) {
        Vt t = fs[s]; uint8_t a[64], b[64]; gen(a, t, 0); gen(b, t, 0);
        int rv = op2("vec.fdot", load_vec(t, a), load_vec(t, b)); uint8_t e[8] = {0};
        if (t.e.bits == 32) { volatile float acc = 0; for (int i = 0; i < t.n; i++) { volatile float p = (float)lf(a, t.e, i) * (float)lf(b, t.e, i); acc = acc + p; } float f = acc; memcpy(e, &f, 4); }
        else { volatile double acc = 0; for (int i = 0; i < t.n; i++) { volatile double p = lf(a, t.e, i) * lf(b, t.e, i); acc = acc + p; } double d = acc; memcpy(e, &d, 8); }
        out_val(rv, tys(t.e), e, wb(t.e));
    }
    finish("dot");
}

static void case_hadd(void) {
    begin();
    Vt ts[] = { V(I(32), 4), V(I(16), 8), V(F(32), 4), V(F(64), 2), V(I(8), 16) };
    for (int s = 0; s < 5; s++) {
        Vt t = ts[s]; uint8_t a[64], b[64], r[64]; gen(a, t, 0); gen(b, t, 0);
        int rv = op2("vec.hadd", load_vec(t, a), load_vec(t, b)); int h = t.n / 2, mk;
        for (int j = 0; j < t.n; j++) {
            const uint8_t *p = j < h ? a : b; int m = j < h ? j : j - h;
            if (t.e.fl) putf(r, t.e, j, fbin("add", lf(p, t.e, 2 * m), lf(p, t.e, 2 * m + 1), t.e.bits, &mk));
            else put(r, t.e, j, ibin("add", lane(p, t.e, 2 * m), lane(p, t.e, 2 * m + 1), t.e.bits));
        }
        out_val(rv, tyv(t), r, vbytes(t));
    }
    finish("hadd");
}

static uint64_t sat(double d, int bits, int sg) {
    if (isnan(d)) return 0;
    if (sg) { double lim = ldexp(1.0, bits - 1); if (d >= lim) return (uint64_t)(((u128)1 << (bits - 1)) - 1); if (d <= -lim) return (uint64_t)(-(int64_t)((u128)1 << (bits - 1))) & MK(bits); return (uint64_t)(int64_t)d & MK(bits); }
    if (d <= 0) return 0; if (d >= ldexp(1.0, bits)) return MK(bits);
    if (d >= 9223372036854775808.0) return (uint64_t)(d - 9223372036854775808.0) + 9223372036854775808ULL;
    return (uint64_t)d;
}
static void case_convert(void) {
    begin();
    struct { const char *op; Vt from, to; } cs[] = {
        { "sitofp", V(I(32), 4), V(F(32), 4) }, { "sitofp", V(I(64), 2), V(F(64), 2) }, { "uitofp", V(I(32), 4), V(F(32), 4) }, { "uitofp", V(I(64), 2), V(F(64), 2) },
        { "fptosi", V(F(32), 4), V(I(32), 4) }, { "fptosi", V(F(64), 2), V(I(64), 2) }, { "fptoui", V(F(32), 4), V(I(32), 4) }, { "fptoui", V(F(64), 2), V(I(64), 2) },
        { "fcvt", V(F(32), 4), V(F(64), 4) }, { "fcvt", V(F(64), 2), V(F(32), 2) }, { "trunc", V(I(32), 4), V(I(16), 4) }, { "trunc", V(I(16), 8), V(I(8), 8) },
        { "zext", V(I(8), 16), V(I(16), 16) }, { "zext", V(I(16), 8), V(I(32), 8) }, { "sext", V(I(8), 16), V(I(16), 16) }, { "sext", V(I(32), 4), V(I(64), 4) },
        { "bitcast", V(I(32), 4), V(F(32), 4) }, { "bitcast", V(F(64), 2), V(I(8), 16) }, { "bitcast", V(I(16), 8), V(I(64), 2) } };
    for (unsigned s = 0; s < sizeof cs / sizeof cs[0]; s++) {
        Vt f = cs[s].from, t = cs[s].to; uint8_t a[64], r[64]; gen(a, f, 1);
        const char *op = cs[s].op; char nm[64]; snprintf(nm, sizeof nm, "vec.%s", op);
        int va = load_vec(f, a), rv = nv++; EM("  (%%t%d, %%v%d) -> %%v%d : %s\n", tyv(t), va, rv, nm);
        if (!strcmp(op, "bitcast")) memcpy(r, a, vbytes(f));
        else for (int i = 0; i < f.n; i++) {
            uint64_t x = lane(a, f.e, i);
            if (!strcmp(op, "sitofp")) { if (t.e.bits == 32) { float v = (float)(int32_t)x; memcpy(r + 4 * i, &v, 4); } else { double v = (double)(int64_t)x; memcpy(r + 8 * i, &v, 8); } }
            else if (!strcmp(op, "uitofp")) { if (t.e.bits == 32) { float v = (float)(uint32_t)x; memcpy(r + 4 * i, &v, 4); } else { double v = (double)x; memcpy(r + 8 * i, &v, 8); } }
            else if (!strcmp(op, "fptosi")) put(r, t.e, i, sat(lf(a, f.e, i), t.e.bits, 1));
            else if (!strcmp(op, "fptoui")) put(r, t.e, i, sat(lf(a, f.e, i), t.e.bits, 0));
            else if (!strcmp(op, "fcvt")) putf(r, t.e, i, lf(a, f.e, i));
            else if (!strcmp(op, "trunc") || !strcmp(op, "zext")) put(r, t.e, i, x & MK(t.e.bits));
            else put(r, t.e, i, (uint64_t)SX(x, f.e.bits) & MK(t.e.bits));
        }
        out_val(rv, tyv(t), r, vbytes(t));
    }
    finish("convert");
}

/* gather, scatter, masked load and store: element pointers into the data blob (base + 64 bytes, indices from -8 to 7) */
static void case_memory(void) {
    begin();
    Vt ts[] = { V(I(32), 4), V(I(16), 8), V(F(64), 2), V(I(8), 16) };
    for (int s = 0; s < 4; s++) {
        Vt t = ts[s]; Vt mt = V(I(t.e.bits), t.n); Vt it = V(I(32), t.n); int w = wb(t.e);
        uint8_t tbl[256], idx[64], m[64], pass[64], r[64], val[64];
        for (int i = 0; i < 256; i++) tbl[i] = (uint8_t)rnd();
        gen(idx, it, 4); gen(m, mt, 2); gen(pass, t, 0); gen(val, t, 0);
        int tblo = add_data(tbl, 256), c = new_const(tblo), off = iconst(8 * w + 0), p = nv++, g1 = nv++, g2 = nv++, bp = nv++, i8t = ty('i', 8, 0);
        EM("  (%%c%d) -> %%v%d : cref\n  (%%t%d, %%v%d) -> %%v%d : ptrcast\n  (%%v%d, %%v%d) -> %%v%d : gep.elem.pu\n  (%%t%d, %%v%d) -> %%v%d : ptrcast\n", c, p, i8t, p, g1, g1, off, g2, tys(t.e), g2, bp);
        /* base = tbl + 8 * w, so index -8 reads tbl[0] */
        int vi = load_vec(it, idx), vm = load_vec(mt, m), vp = load_vec(t, pass), rv = nv++;
        EM("  (%%t%d, %%v%d, %%v%d, %%v%d, %%v%d) -> %%v%d : vec.gather\n", tyv(t), bp, vi, vm, vp, rv);
        for (int i = 0; i < t.n; i++) {
            int k = (int)(int32_t)lane(idx, it.e, i);
            memcpy(r + i * w, lane(m, mt.e, i) != 0 ? tbl + (8 + k) * w : pass + i * w, w);
        }
        out_val(rv, tyv(t), r, vbytes(t));
        /* maskedload from base tbl + 8 */
        int rl = nv++;
        EM("  (%%t%d, %%v%d, %%v%d, %%v%d) -> %%v%d : vec.maskedload align 1\n", tyv(t), bp, vm, vp, rl);
        for (int i = 0; i < t.n; i++) memcpy(r + i * w, lane(m, mt.e, i) != 0 ? tbl + (8 + i) * w : pass + i * w, w);
        out_val(rl, tyv(t), r, vbytes(t));
        /* scatter and maskedstore into a zeroed array of 16 elements */
        for (int k = 0; k < 2; k++) {
            int at = ty('a', tys(t.e), 16), z = nv++, arr = nv++, ap = nv++, mark = nv++; uint8_t exp[256] = {0};
            EM("  (%%t%d) -> %%v%d : zero\n  (%%t%d, #0) -> %%v%d : alloca\n  (%%v%d, %%v%d) -> - : store.n\n", at, z, at, arr, z, arr);
            EM("  (%%v%d) -> %%v%d : ptrtoint\n  (%%t0, %%v%d) -> %%v%d : trunc\n", arr, ap, ap, mark); ap = mark;
            int vv = load_vec(t, val), o8 = iconst(8 * w), g1 = nv++, g2 = nv++, bq = nv++, i8t = ty('i', 8, 0);
            EM("  (%%t%d, %%v%d) -> %%v%d : ptrcast\n  (%%v%d, %%v%d) -> %%v%d : gep.elem.pu\n  (%%t%d, %%v%d) -> %%v%d : ptrcast\n", i8t, arr, g1, g1, o8, g2, tys(t.e), g2, bq);
            if (k == 0) {
                EM("  (%%v%d, %%v%d, %%v%d, %%v%d) -> - : vec.scatter\n", vv, bq, vi, vm);
                for (int i = 0; i < t.n; i++) if (lane(m, mt.e, i) != 0) { int kk = (int)(int32_t)lane(idx, it.e, i); memcpy(exp + (8 + kk) * w, val + i * w, w); }
            } else {
                EM("  (%%v%d, %%v%d, %%v%d) -> - : vec.maskedstore align 1\n", vv, bq, vm);
                for (int i = 0; i < t.n; i++) if (lane(m, mt.e, i) != 0) memcpy(exp + (8 + i) * w, val + i * w, w);
            }
            int f = iconst(1), l = iconst(16 * w), rr = nv++;
            EM("  (%%v%d, %%v%d, %%v%d) -> %%v%d : call @e0\n", f, ap, l, rr);
            memcpy(expo + el, exp, 16 * w); el += 16 * w;
        }
    }
    finish("memory");
}

/* compositions: a 4x4 transpose of 32 bit lanes with zip operations, and a modular multiplication of 32 bit lanes with the high half of the product (Shoup) */
static void case_transpose(void) {
    begin();
    Vt t = V(I(32), 4), q = V(I(64), 2); uint8_t row[4][16], r[64];
    for (int i = 0; i < 4; i++) gen(row[i], t, 0);
    int v[4]; for (int i = 0; i < 4; i++) v[i] = load_vec(t, row[i]);
    int t0 = op2("vec.zip_lo", v[0], v[1]), t1 = op2("vec.zip_hi", v[0], v[1]), t2 = op2("vec.zip_lo", v[2], v[3]), t3 = op2("vec.zip_hi", v[2], v[3]);
    int c[4], tt[4] = { t0, t1, t2, t3 };
    for (int i = 0; i < 4; i++) { c[i] = nv++; EM("  (%%t%d, %%v%d) -> %%v%d : vec.bitcast\n", tyv(q), tt[i], c[i]); }
    int o0 = op2("vec.zip_lo", c[0], c[2]), o1 = op2("vec.zip_hi", c[0], c[2]), o2 = op2("vec.zip_lo", c[1], c[3]), o3 = op2("vec.zip_hi", c[1], c[3]);
    int os[4] = { o0, o1, o2, o3 };
    for (int j = 0; j < 4; j++) {
        for (int i = 0; i < 4; i++) memcpy(r + 4 * i, row[i] + 4 * j, 4);
        out_val(os[j], tyv(q), r, 16);
    }
    finish("compose_transpose");
}

static void case_mulmod(void) {
    begin();
    Vt t = V(I(32), 4), t8 = V(I(32), 8);
    for (int s = 0; s < 2; s++) {
        Vt x = s ? t8 : t; uint8_t a[64], b[64], n[64], bq[64], r[64];
        for (int i = 0; i < x.n; i++) {
            uint32_t mod = (uint32_t)(rnd() % 2000000000u) | 1u; if (mod < 3) mod = 3;
            uint32_t av = (uint32_t)(rnd() % mod), bv = (uint32_t)(rnd() % mod);
            put(a, x.e, i, av); put(b, x.e, i, bv); put(n, x.e, i, mod); put(bq, x.e, i, (uint32_t)(((uint64_t)bv << 32) / mod));
            put(r, x.e, i, (uint32_t)(((uint64_t)av * bv) % mod));
        }
        int va = load_vec(x, a), vb = load_vec(x, b), vn = load_vec(x, n), vq = load_vec(x, bq);
        int q = op2("vec.umulhi", va, vq), ab = op2("vec.mul", va, vb), qn = op2("vec.mul", q, vn), rr = op2("vec.sub", ab, qn);
        int ge = op2("vec.uge", rr, vn), sub = op2("vec.sub", rr, vn), res = op3("vec.select", ge, sub, rr);
        out_val(res, tyv(x), r, vbytes(x));
    }
    finish("compose_mulmod");
}

/* integer only listing for the targets that cannot run here (checked by their disassembler) */
static void case_xtarget(void) {
    begin();
    const char *bo[] = { "add", "sub", "mul", "shl", "ashr", "smin", "umax", "sadd_sat", "umulhi", "ult", "eq", "and" };
    for (unsigned i = 0; i < sizeof bo / sizeof bo[0]; i++) { do_bin(bo[i], ishapes[i % 3], 3); }
    do_un("neg", ishapes[2]); do_un("abs", ishapes[1]); do_un("popcnt", ishapes[0]);
    { Vt t = V(I(8), 16); uint8_t a[64]; gen(a, t, 0); int va = load_vec(t, a), r1 = op1("vec.widen_lo_s", va), r2 = op2("vec.dot4_s", va, va), r3 = op2("vec.zip_lo", va, va);
      int rs = nv++; EM("  (add, %%v%d) -> %%v%d : vec.reduce\n", va, rs); (void)r1; (void)r2; (void)r3; }
    finish("xtarget_int");
}

int main(int argc, char **argv) {
    if (argc != 2) { fprintf(stderr, "usage: vec_oracle DIR\n"); return 64; }
    outdir = argv[1];
    const char *ib[] = { "add", "sub", "mul", "and", "or", "xor", "smin", "smax", "umin", "umax", "sadd_sat", "uadd_sat", "ssub_sat", "usub_sat", "smulhi", "umulhi",
        "eq", "ne", "slt", "sle", "sgt", "sge", "ult", "ule", "ugt", "uge" };
    for (unsigned i = 0; i < sizeof ib / sizeof ib[0]; i++) {
        int fl = !strcmp(ib[i], "add") || !strcmp(ib[i], "sub") || !strcmp(ib[i], "mul");
        char nm[64]; snprintf(nm, sizeof nm, "bin_%s", ib[i]); case_arith(nm, ib[i], 1, fl, NI, NF, 0);
    }
    case_arith("bin_div", "div", 0, 1, 0, NF, 0);
    case_arith("bin_fmin", "fmin", 0, 1, 0, 2, 1);
    case_arith("bin_fmax", "fmax", 0, 1, 0, 2, 1);
    const char *fc[] = { "feq", "fne", "flt", "fle", "fgt", "fge" };
    for (int i = 0; i < 6; i++) { char nm[64]; snprintf(nm, sizeof nm, "bin_%s", fc[i]); case_arith(nm, fc[i], 0, 1, 0, 2, 1); }
    case_arith("bin_shl", "shl", 1, 0, NI, 0, 3); case_arith("bin_lshr", "lshr", 1, 0, NI, 0, 3); case_arith("bin_ashr", "ashr", 1, 0, NI, 0, 3);
    case_unary("un_neg", "neg", 1, 1); case_unary("un_abs", "abs", 1, 1); case_unary("un_not", "not", 1, 0); case_unary("un_popcnt", "popcnt", 1, 0); case_unary("un_sqrt", "sqrt", 0, 1);
    case_fma(); case_addc("vec.addc_sum"); case_addc("vec.addc_carry");
    case_select(); case_lanes(); case_shuffle();
    case_perm("perm_zip_lo", "zip_lo"); case_perm("perm_zip_hi", "zip_hi"); case_perm("perm_unzip_even", "unzip_even"); case_perm("perm_unzip_odd", "unzip_odd");
    case_perm("perm_trn_even", "trn_even"); case_perm("perm_trn_odd", "trn_odd"); case_perm("perm_reverse", "reverse");
    case_reduce(); case_movemask(); case_widen(); case_dot(); case_hadd(); case_convert(); case_memory();
    case_transpose(); case_mulmod(); case_xtarget();
    return 0;
}
