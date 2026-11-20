#include <stdint.h>
#include <stddef.h>

long sink(long);
long five_args(long a, long b, long c, long d, long e) { return sink(a + b + c + d + e); }
long six_args(long a, long b, long c, long d, long e, long f) { return sink(a + b + c + d + e + f); }
long seven_args(long a, long b, long c, long d, long e, long f, long g) { return sink(a + b + c + d + e + f + g); }
long eight_args(long a, long b, long c, long d, long e, long f, long g, long h) { return sink(a + b + c + d + e + f + g + h); }
long ten_args(long a, long b, long c, long d, long e, long f, long g, long h, long i, long j) { return a + j + sink(i + h + g + f + e + d + c + b); }
