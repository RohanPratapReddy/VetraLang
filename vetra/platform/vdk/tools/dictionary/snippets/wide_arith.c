#include <stdint.h>
#include <stddef.h>

typedef struct { uint64_t lo, hi; } wide;
wide wide_add(wide a, wide b) { wide r; r.lo = a.lo + b.lo; r.hi = a.hi + b.hi + (r.lo < a.lo); return r; }
wide wide_sub(wide a, wide b) { wide r; r.lo = a.lo - b.lo; r.hi = a.hi - b.hi - (a.lo < b.lo); return r; }
wide wide_mul_low(uint64_t a, uint64_t b) { wide r; uint64_t al = a & 0xffffffffu, ah = a >> 32, bl = b & 0xffffffffu, bh = b >> 32;
  uint64_t t = al * bl, m1 = ah * bl + (t >> 32), m2 = al * bh + (m1 & 0xffffffffu);
  r.lo = (m2 << 32) | (t & 0xffffffffu); r.hi = ah * bh + (m1 >> 32) + (m2 >> 32); return r; }
