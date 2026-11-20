#include <stdint.h>
#include <stddef.h>

long callee(long, long, long, long, long, long);
long forward_six(long a, long b, long c, long d, long e, long f) { return callee(f, e, d, c, b, a); }
struct four { int64_t a, b, c, d; };
long by_reference(struct four s) { return s.a + s.d; }
double float_four(double a, float b, double c, float d) { return a + b + c + d; }
long call_four_with_locals(long a) { volatile long l = a; return callee(l, 1, 2, 3, 4, 5); }
