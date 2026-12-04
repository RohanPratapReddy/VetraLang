/* Every checked integer operation and conversion of every integer type at its edges. The mvc half (../../compare/traps.vtra) computes; this
   half knows the exact answer, in arithmetic wider than the types, and whether the operation must trap. A trapping case runs in a process of
   its own, whose status and message are read; the others are called directly, so a trap nobody expects ends the whole program. Needs no C
   library and no run time helper of the compiler. */
#include "kernel_calls.h"

typedef __int128 wide;
typedef unsigned __int128 uwide;

extern u64 do_int8(long op, u64 a, u64 b);
extern u64 do_int16(long op, u64 a, u64 b);
extern u64 do_int32(long op, u64 a, u64 b);
extern u64 do_int64(long op, u64 a, u64 b);
extern u64 do_uint8(long op, u64 a, u64 b);
extern u64 do_uint16(long op, u64 a, u64 b);
extern u64 do_uint32(long op, u64 a, u64 b);
extern u64 do_uint64(long op, u64 a, u64 b);

enum { ADD, SUB, MUL, DIV, REM, SHL, SHR, NEG, WADD, WSUB, WMUL, LESS, TO_DOUBLE, TO_SINGLE, FROM_DOUBLE, FROM_SINGLE, OPERATIONS };
static const char *const operation_names[] = {"add", "sub", "mul", "div", "rem", "shl", "shr", "neg", "wadd", "wsub", "wmul", "less", "to_double", "to_single", "from_double", "from_single"};
enum { NONE, OVERFLOW, DIVISION, SHIFT, CONVERSION };
static const char *const trap_texts[] = {"", "mvc trap: integer overflow\n", "mvc trap: division by zero\n", "mvc trap: shift count out of range\n",
                                         "mvc trap: floating value out of the range of the integer type\n"};

struct kind { const char *name; int bits; int is_signed; u64 (*run)(long, u64, u64); };
static struct kind kinds[8];
static long checked_cases, trapping_cases, failures;

static wide lowest(const struct kind *k) { return k->is_signed ? -((wide)1 << (k->bits - 1)) : 0; }
static wide highest(const struct kind *k) { return k->is_signed ? ((wide)1 << (k->bits - 1)) - 1 : ((wide)1 << k->bits) - 1; }
/* the value kept to the bits of the type and extended again, as the 64 bit word mvc answers */
static u64 kept(const struct kind *k, u64 v) {
    if (k->bits == 64) return v;
    v &= ((u64)1 << k->bits) - 1;
    if (k->is_signed && (v >> (k->bits - 1))) v |= ~(((u64)1 << k->bits) - 1);
    return v;
}
static int fits(const struct kind *k, wide v, u64 *answer) {
    if (v < lowest(k) || v > highest(k)) return OVERFLOW;
    *answer = (u64)v;
    return NONE;
}
union double_bits { double value; u64 word; };
union single_bits { float value; unsigned int word; };

static int expected(const struct kind *k, int op, u64 x, u64 y, u64 *answer) {
    wide a = k->is_signed ? (wide)(i64)x : (wide)x;
    wide b = k->is_signed ? (wide)(i64)y : (wide)y;
    switch (op) {
    case ADD: return fits(k, a + b, answer);
    case SUB: return fits(k, a - b, answer);
    case MUL:
        if (k->is_signed) return fits(k, a * b, answer);
        if ((uwide)x * (uwide)y > (uwide)highest(k)) return OVERFLOW;
        *answer = x * y;
        return NONE;
    case DIV:
    case REM: {
        wide q, r;
        if (b == 0) return DIVISION;
        if (!k->is_signed) { q = (wide)(x / y); r = (wide)(x % y); }
        else if (b == -1) { q = -a; r = 0; }
        else {
            i64 tq = (i64)x / (i64)y, tr = (i64)x % (i64)y;
            q = tq;
            r = tr;
            if (tr != 0 && ((tr < 0) != ((i64)y < 0))) { q -= 1; r += b; }
        }
        if (op == REM) { *answer = (u64)r; return NONE; }
        return fits(k, q, answer);
    }
    case SHL:
    case SHR:
        if (b < 0 || b >= k->bits) return SHIFT;
        if (op == SHL) *answer = kept(k, x << (int)y);
        else *answer = k->is_signed ? (u64)((i64)x >> (int)y) : x >> (int)y;
        return NONE;
    case NEG:
        if (k->is_signed) return fits(k, -a, answer);
        *answer = kept(k, ~x);
        return NONE;
    case WADD: *answer = kept(k, x + y); return NONE;
    case WSUB: *answer = kept(k, x - y); return NONE;
    case WMUL: *answer = kept(k, x * y); return NONE;
    case LESS: *answer = a < b; return NONE;
    case TO_DOUBLE: {
        union double_bits d;
        d.value = k->is_signed ? (double)(i64)x : (double)x;
        *answer = d.word;
        return NONE;
    }
    case TO_SINGLE: {
        union single_bits s;
        s.value = k->is_signed ? (float)(i64)x : (float)x;
        *answer = s.word;
        return NONE;
    }
    default: {
        double v;
        if (op == FROM_DOUBLE) { union double_bits d; d.word = x; v = d.value; }
        else { union single_bits s; s.word = (unsigned int)x; v = s.value; }
        int inside;
        if (k->bits == 64) inside = k->is_signed ? v >= -9223372036854775808.0 && v < 9223372036854775808.0 : v > -1.0 && v < 18446744073709551616.0;
        else inside = v > (double)(i64)lowest(k) - 1.0 && v < (double)(i64)highest(k) + 1.0;
        if (!inside) return CONVERSION;
        *answer = k->is_signed ? kept(k, (u64)(i64)v) : kept(k, (u64)v);
        return NONE;
    }
    }
}

static volatile u64 *shared_answer;
static void report(const struct kind *k, int op, u64 a, u64 b, const char *what, u64 got) {
    if (++failures > 20) return;
    say("wrong: ");
    say(k->name);
    say(" ");
    say(operation_names[op]);
    say(" ");
    say_number((i64)a);
    say(" ");
    say_number((i64)b);
    say(": ");
    say(what);
    say(" ");
    say_number((i64)got);
    say("\n");
}
static int same_text(const char *a, long n, const char *b) {
    if (n != text_size(b)) return 0;
    for (long i = 0; i < n; i++)
        if (a[i] != b[i]) return 0;
    return 1;
}
/* runs a case that must trap in a child whose error output is a pipe */
static void must_trap(const struct kind *k, int op, u64 a, u64 b, int trap) {
    int ends[2];
    if (system_call(N_PIPE, (long)ends, 0, 0, 0, 0, 0) != 0) leave(72);
    long child = make_process();
    if (child == 0) {
        system_call(N_DUP, ends[1], 2, 0, 0, 0, 0);
        *shared_answer = k->run(op, a, b);
        leave(0);
    }
    system_call(N_CLOSE, ends[1], 0, 0, 0, 0, 0);
    char text[128];
    long used = 0;
    for (;;) {
        long n = system_call(N_READ, ends[0], (long)(text + used), (long)sizeof text - used, 0, 0, 0);
        if (n == -4) continue;
        if (n <= 0) break;
        used += n;
        if (used == (long)sizeof text) break;
    }
    system_call(N_CLOSE, ends[0], 0, 0, 0, 0, 0);
    long status = wait_for(child);
    trapping_cases++;
    if (status != 101) report(k, op, a, b, "expected a trap, ended with status", (u64)status);
    else if (!same_text(text, used, trap_texts[trap])) report(k, op, a, b, "another trap message than expected, kind", (u64)trap);
}
static void one(const struct kind *k, int op, u64 a, u64 b) {
    u64 answer = 0;
    int trap = expected(k, op, a, b, &answer);
    checked_cases++;
    if (trap != NONE) { must_trap(k, op, a, b, trap); return; }
    u64 got = k->run(op, a, b);
    if (got != answer) report(k, op, a, b, "answered", got);
}

static const u64 double_points[] = {
    0x0000000000000000ULL, 0x8000000000000000ULL, 0x3FE0000000000000ULL, 0xBFE0000000000000ULL, 0x3FFE666666666666ULL, 0xBFFE666666666666ULL, 0xBFF0000000000000ULL,
    0x405FC00000000000ULL, 0x4060000000000000ULL, 0x406FE00000000000ULL, 0x4070000000000000ULL, 0xC060000000000000ULL, 0xC060200000000000ULL,
    0x40DFFFC000000000ULL, 0x40E0000000000000ULL, 0x40EFFFE000000000ULL, 0x40F0000000000000ULL, 0xC0E0000000000000ULL, 0xC0E0002000000000ULL,
    0x41DFFFFFFFC00000ULL, 0x41E0000000000000ULL, 0x41EFFFFFFFE00000ULL, 0x41F0000000000000ULL, 0xC1E0000000000000ULL, 0xC1E0000000200000ULL,
    0x43DFFFFFFFFFFFFFULL, 0x43E0000000000000ULL, 0xC3E0000000000000ULL, 0xC3E0000000000001ULL, 0x43EFFFFFFFFFFFFFULL, 0x43F0000000000000ULL,
    0x46293E5939A08CEAULL, 0xC6293E5939A08CEAULL, 0x7FF0000000000000ULL, 0xFFF0000000000000ULL, 0x7FF8000000000000ULL};
static const u64 single_points[] = {
    0x00000000, 0x80000000, 0x3F000000, 0xBF000000, 0x3FF33333, 0xBF800000, 0x42FE0000, 0x43000000, 0x437F0000, 0x43800000, 0xC3000000, 0xC3010000,
    0x46FFFE00, 0x47000000, 0x477FFF00, 0x47800000, 0x4EFFFFFF, 0x4F000000, 0xCF000000, 0xCF000001, 0x4F7FFFFF, 0x4F800000, 0x5EFFFFFF, 0x5F000000,
    0xDF000000, 0xDF000001, 0x5F7FFFFF, 0x5F800000, 0x7149F2CA, 0x7F800000, 0xFF800000, 0x7FC00000};

static void everything(const struct kind *k) {
    wide lo = lowest(k), hi = highest(k);
    wide wanted[] = {lo, lo + 1, -1, 0, 1, 2, 3, 7, k->bits - 1, k->bits, k->bits + 1, hi / 2 == 0 ? 0 : (wide)((u64)hi >> 1), (wide)((u64)hi >> 1) + 1, hi - 1, hi, 10, -7};
    u64 edges[17];
    int count = 0;
    for (int i = 0; i < 17; i++) {
        if (wanted[i] < lo || wanted[i] > hi) continue;
        int seen = 0;
        for (int j = 0; j < count; j++) seen |= edges[j] == (u64)wanted[i];
        if (!seen) edges[count++] = (u64)wanted[i];
    }
    for (int op = ADD; op <= LESS; op++)
        for (int i = 0; i < count; i++) {
            if (op == NEG) { one(k, op, edges[i], 0); continue; }
            for (int j = 0; j < count; j++) one(k, op, edges[i], edges[j]);
        }
    static const u64 large[] = {(1ULL << 24) + 1, (1ULL << 24) + 3, (1ULL << 53) + 1, (1ULL << 53) + 3, (1ULL << 63) - 1, (1ULL << 63) + 1025, ~0ULL, 0x8000008000000001ULL};
    for (int op = TO_DOUBLE; op <= TO_SINGLE; op++) {
        for (int i = 0; i < count; i++) one(k, op, edges[i], 0);
        for (int i = 0; i < 8; i++)
            if ((uwide)large[i] <= (uwide)hi) one(k, op, large[i], 0);
    }
    for (unsigned long i = 0; i < sizeof double_points / 8; i++) one(k, FROM_DOUBLE, double_points[i], 0);
    for (unsigned long i = 0; i < sizeof single_points / 8; i++) one(k, FROM_SINGLE, single_points[i], 0);
}

static void describe(int i, const char *name, int bits, int is_signed, u64 (*run)(long, u64, u64)) {
    kinds[i].name = name;
    kinds[i].bits = bits;
    kinds[i].is_signed = is_signed;
    kinds[i].run = run;
}
/* 0 when every case answered or trapped as it must */
int c_edges(void) {
    describe(0, "int8", 8, 1, do_int8);
    describe(1, "int16", 16, 1, do_int16);
    describe(2, "int32", 32, 1, do_int32);
    describe(3, "int64", 64, 1, do_int64);
    describe(4, "uint8", 8, 0, do_uint8);
    describe(5, "uint16", 16, 0, do_uint16);
    describe(6, "uint32", 32, 0, do_uint32);
    describe(7, "uint64", 64, 0, do_uint64);
    shared_answer = (volatile u64 *)shared_memory(4096);
    for (int i = 0; i < 8; i++) everything(&kinds[i]);
    say("cases ");
    say_number(checked_cases);
    say(", of them trapping ");
    say_number(trapping_cases);
    say(", failed ");
    say_number(failures);
    say("\n");
    return failures != 0 || checked_cases < 15000 || trapping_cases < 1000;
}
