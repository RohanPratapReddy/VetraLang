/* The C half of ../../compare/portable.vtra: calls in both directions, layouts, globals, and atomics shared between processes. It builds for
   x86_64, ARM64 and RISC-V 64 and links no C library. */
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include "kernel_calls.h"

int8_t c_i8(int8_t a, int8_t b) { return (int8_t)(a - b); }
uint8_t c_u8(uint8_t a, uint8_t b) { return (uint8_t)(a + b); }
int16_t c_i16(int16_t a) { return (int16_t)(a * 3); }
uint16_t c_u16(uint16_t a) { return (uint16_t)~a; }
bool c_not(bool a) { return !a; }
uint32_t c_u32(uint32_t a) { return a * 2654435761u; }
int32_t c_i32(int32_t a) { return (int32_t)(0u - (uint32_t)a); }
float c_single(float a, float b) { return a * 2.0f + b; }
long c_twelve(int8_t a, uint8_t b, int16_t c, uint16_t d, int32_t e, uint32_t f, long g, unsigned long h, int8_t i, uint16_t j, bool k, unsigned char l) {
    return a + 3 * (long)b + 5 * (long)c + 7 * (long)d + 11 * (long)e + 13 * (long)f + 17 * g + 19 * (long)h + 23 * i + 29 * (long)j + 31 * k + 37 * (long)l;
}
/* more integers and more floating values than there are argument registers, mixed */
double c_mixed(double a, double b, double c, double d, double e, double f, double g, double h, double i, long j, float k, long l, long m, long n, long o, long p, long q,
               long r, uint32_t s, float t, int32_t u, double v) {
    return a + 2 * b + 3 * c + 4 * d + 5 * e + 6 * f + 7 * g + 8 * h + 9 * i + 10 * (double)j + 11 * k + 12 * (double)l + 13 * (double)m + 14 * (double)n + 15 * (double)o
        + 16 * (double)p + 17 * (double)q + 18 * (double)r + 19 * (double)s + 20 * t + 21 * (double)u + 22 * v;
}
float c_singles(float a, float b, float c, float d, float e, float f, float g, float h, float i, float j) {
    return a + 2 * b + 3 * c + 4 * d + 5 * e + 6 * f + 7 * g + 8 * h + 9 * i + 10 * j;
}

struct mixed { uint8_t a; int64_t b; int16_t c; double d; uint8_t e[3]; uint32_t f; float g; uint8_t i; };
struct __attribute__((packed)) tight { uint8_t a; uint64_t b; uint16_t c; uint32_t d; };
unsigned long c_sizes(int which) {
    switch (which) {
    case 0: return sizeof(struct mixed);
    case 1: return offsetof(struct mixed, b);
    case 2: return offsetof(struct mixed, d);
    case 3: return offsetof(struct mixed, f);
    case 4: return offsetof(struct mixed, i);
    case 5: return sizeof(struct tight);
    default: return offsetof(struct tight, d);
    }
}
void c_fill(struct mixed *m) { m->a = 1; m->b = -2; m->c = -3; m->d = 4.5; m->e[2] = 6; m->f = 7; m->g = 8.5f; m->i = 9; }
double c_sum(const struct mixed *m) { return m->a + 2.0 * (double)m->b + 3.0 * m->c + 4.0 * m->d + 5.0 * m->e[2] + 6.0 * m->f + 7.0 * m->g + 8.0 * m->i; }

static long add_triple(long a, long b) { return a + 3 * b; }
long (*c_folder(void))(long, long) { return add_triple; }
long c_fold(const long *v, long n, long (*f)(long, long)) {
    long r = 1;
    for (long i = 0; i < n; i++) r = f(r, v[i]);
    return r;
}
long c_global = 4242;
extern long v_global;

/* the mvc halves */
extern long v_twelve(int8_t, uint8_t, int16_t, uint16_t, int32_t, uint32_t, long, unsigned long, int8_t, uint16_t, bool, unsigned char);
extern double v_mixed(double, double, double, double, double, double, double, double, double, long, float, long, long, long, long, long, long, long, uint32_t, float, int32_t, double);
extern int8_t v_i8(int8_t);
extern uint8_t v_u8(uint8_t);
extern uint16_t v_u16(uint16_t);
extern uint32_t v_u32(uint32_t);
extern int32_t v_i32(int32_t);
extern bool v_odd(int);
extern float v_single(float);

int c_calls_mvc(void) {
    int bad = 0;
    if (v_twelve(-1, 200, -300, 60000, -100000, 4000000000u, -5000000000L, 7000000000UL, -8, 9, true, 250)
        != c_twelve(-1, 200, -300, 60000, -100000, 4000000000u, -5000000000L, 7000000000UL, -8, 9, true, 250)) bad |= 1;
    if (v_mixed(1.5, 2, 3, 4, 5, 6, 7, 8, 9.25, -10, 11.5f, 12, 13, 14, 15, 16, 17, -18, 4000000000u, 20.5f, -21, 22.75)
        != c_mixed(1.5, 2, 3, 4, 5, 6, 7, 8, 9.25, -10, 11.5f, 12, 13, 14, 15, 16, 17, -18, 4000000000u, 20.5f, -21, 22.75)) bad |= 2;
    volatile int small = 100;
    if (v_i8((int8_t)small) != -101 || v_u8((uint8_t)(small + 155)) != 0 || v_u16((uint16_t)(small + 65435)) != 0) bad |= 4;
    if (v_u32((uint32_t)small * 30000000u) != (uint32_t)(3000000000u + 7u) || v_i32(-small) != 100) bad |= 8;
    if (!v_odd(small + 1) || v_odd(small) || v_single((float)small) != 50.0f) bad |= 16;
    if (v_global != 1234567) bad |= 32;
    return bad;
}

/* ---- processes that share memory ------------------------------------------------------------------------------------------------- */
char *c_shared(long bytes) { return shared_memory(bytes); }
long c_start(void) { return make_process(); }
void c_leave(long status) { leave(status); }
long c_wait(long child) { return wait_for(child); }
/* the C side of the shared counters */
void c_add(uint32_t *word, uint64_t *wide, long times) {
    for (long i = 0; i < times; i++) {
        __atomic_fetch_add(word, 1, __ATOMIC_SEQ_CST);
        __atomic_fetch_add(wide, 1, __ATOMIC_RELAXED);
    }
}
void c_report(const char *what, long number) {
    say("wrong: ");
    say(what);
    say(" ");
    say_number(number);
    say("\n");
}
