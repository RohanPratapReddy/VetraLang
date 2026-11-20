#include <stdint.h>
#include <stddef.h>

long sink(long *, long);
long big_frame(long n) { long a[64]; for (long i = 0; i < 64; i++) a[i] = i * n; return sink(a, 64); }
long dynamic_frame(long n) { long *a = __builtin_alloca(n * 8); for (long i = 0; i < n; i++) a[i] = i; return sink(a, n); }
long many_live(long a, long b, long c, long d, long e, long f) { long x = sink(&a, b); long y = sink(&c, d); long z = sink(&e, f); return a + b + c + d + e + f + x + y + z; }
long aligned_frame(long n) { _Alignas(64) char buf[128]; buf[n & 127] = 1; return sink((long *)buf, n); }
