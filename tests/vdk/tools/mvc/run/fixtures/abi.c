#include <stdint.h>
#include <stdbool.h>
#include <stddef.h>
#include <string.h>
/* C halves of the calling convention test; the mvc halves are in abi.vtra */
struct mixed { uint8_t a; int64_t b; int16_t c; double d; uint8_t e[3]; uint32_t f; float g; long double h; uint8_t i; };
struct __attribute__((packed)) tight { uint8_t a; uint64_t b; uint16_t c; uint32_t d; };
union both { uint64_t whole; uint8_t bytes[8]; float pair[2]; };
enum kind { kind_first, kind_second = 7, kind_third };
int8_t c_i8(int8_t a, int8_t b) { return (int8_t)(a - b); }
uint8_t c_u8(uint8_t a, uint8_t b) { return (uint8_t)(a + b); }
int16_t c_i16(int16_t a) { return (int16_t)(a * 3); }
uint16_t c_u16(uint16_t a) { return (uint16_t)~a; }
bool c_not(bool a) { return !a; }
uint32_t c_u32(uint32_t a) { return a * 2654435761u; }
int64_t c_twelve(int8_t a, uint8_t b, int16_t c, uint16_t d, int32_t e, uint32_t f, int64_t g, uint64_t h, int8_t i, uint16_t j, bool k, char l) {
    return a + 3 * (int64_t)b + 5 * (int64_t)c + 7 * (int64_t)d + 11 * (int64_t)e + 13 * (int64_t)f + 17 * g + 19 * (int64_t)h + 23 * i + 29 * (int64_t)j + 31 * k + 37 * (unsigned char)l;
}
double c_interleaved(int a, double b, int c, float d, int e, double f, int g, double h, int i, double j, int k, double l, int m, long double n, double o, float p, double q, double r, int s, double t) {
    return a + 2 * b + 3 * c + 4 * d + 5 * e + 6 * f + 7 * g + 8 * h + 9 * i + 10 * j + 11 * k + 12 * l + 13 * m + 14 * (double)n + 15 * o + 16 * p + 17 * q + 18 * r + 19 * s + 20 * t;
}
long double c_long_mix(long double a, int b, long double c, double d, long double e, int f, int g, int h, int i, int j, int k, long double l) {
    return a * 2 + b + c * 3 + d + e * 5 + f + g + h + i + j + k + l * 7;
}
size_t c_sizes(int which) {
    switch (which) {
    case 0: return sizeof(struct mixed); case 1: return offsetof(struct mixed, b); case 2: return offsetof(struct mixed, c);
    case 3: return offsetof(struct mixed, d); case 4: return offsetof(struct mixed, e); case 5: return offsetof(struct mixed, f);
    case 6: return offsetof(struct mixed, g); case 7: return offsetof(struct mixed, h); case 8: return offsetof(struct mixed, i);
    case 9: return sizeof(struct tight); case 10: return offsetof(struct tight, d); case 11: return sizeof(union both);
    case 12: return _Alignof(struct mixed); case 13: return sizeof(enum kind);
    }
    return 0;
}
void c_fill(struct mixed *m, struct tight *t, union both *u) {
    m->a = 200; m->b = -5000000000LL; m->c = -300; m->d = 2.5; m->e[0] = 1; m->e[1] = 2; m->e[2] = 3; m->f = 4000000000u; m->g = -1.25f; m->h = 9.5L; m->i = 77;
    t->a = 9; t->b = 0x1122334455667788ULL; t->c = 0xBEEF; t->d = 0xCAFEBABE;
    u->pair[0] = 1.0f; u->pair[1] = -2.0f;
}
int64_t c_sum(const struct mixed *m) { return m->a + m->b + m->c + (int64_t)(m->d * 4) + m->e[0] + m->e[1] * 10 + m->e[2] * 100 + m->f + (int64_t)(m->g * 4) + (int64_t)(m->h * 2) + m->i; }
typedef int64_t (*folder)(int64_t, int64_t);
int64_t c_fold(const int64_t *v, int64_t n, folder f) { int64_t r = 0; for (int64_t k = 0; k < n; k++) r = f(r, v[k]); return r; }
static int64_t c_minus(int64_t a, int64_t b) { return a - b; }
folder c_folder(void) { return c_minus; }
int64_t c_global = 41;
extern int64_t v_global;
extern struct mixed v_record;
int64_t v_twelve(int8_t, uint8_t, int16_t, uint16_t, int32_t, uint32_t, int64_t, uint64_t, int8_t, uint16_t, bool, char);
double v_interleaved(int, double, int, float, int, double, int, double, int, double, int, double, int, long double, double, float, double, double, int, double);
long double v_long_mix(long double, int, long double, double, long double, int, int, int, int, int, int, long double);
int8_t v_i8(int8_t, int8_t);
uint16_t v_u16(uint16_t);
bool v_not(bool);
int64_t v_fold(const int64_t *, int64_t, folder);
folder v_folder(void);
/* C calling mvc: the number of disagreements */
int c_calls_mvc(void) {
    int wrong = 0;
    if (v_twelve(-1, 250, -30000, 60000, -2000000000, 4000000000u, -123456789012345LL, 9000000000000000000ULL, -128, 65535, true, 'z')
        != c_twelve(-1, 250, -30000, 60000, -2000000000, 4000000000u, -123456789012345LL, 9000000000000000000ULL, -128, 65535, true, 'z')) wrong++;
    if (v_interleaved(1, 1.5, 2, 2.5f, 3, 3.5, 4, 4.5, 5, 5.5, 6, 6.5, 7, 7.5L, 8.5, 9.5f, 10.5, 11.5, 12, 13.5)
        != c_interleaved(1, 1.5, 2, 2.5f, 3, 3.5, 4, 4.5, 5, 5.5, 6, 6.5, 7, 7.5L, 8.5, 9.5f, 10.5, 11.5, 12, 13.5)) wrong++;
    if (v_long_mix(1.25L, 2, 3.5L, 4.5, 5.75L, 6, 7, 8, 9, 10, 11, 12.125L) != c_long_mix(1.25L, 2, 3.5L, 4.5, 5.75L, 6, 7, 8, 9, 10, 11, 12.125L)) wrong++;
    if (v_i8(-100, 100) != c_i8(-100, 100)) wrong++;
    if (v_u16(0x1234) != c_u16(0x1234)) wrong++;
    if (v_not(true) || !v_not(false)) wrong++;
    int64_t values[5] = {5, 4, 3, 2, 1};
    if (v_fold(values, 5, c_minus) != -15) wrong++;
    if (v_folder()(100, 3) != 97) wrong++;
    if (v_global != 1234567) wrong++;
    if (v_record.b != -7 || v_record.d != 0.5 || v_record.i != 3) wrong++;
    return wrong;
}
void *memcpy(void *d, const void *s, size_t n) { unsigned char *a = d; const unsigned char *b = s; while (n--) *a++ = *b++; return d; }
void *memset(void *d, int c, size_t n) { unsigned char *a = d; while (n--) *a++ = (unsigned char)c; return d; }
