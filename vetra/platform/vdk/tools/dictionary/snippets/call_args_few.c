#include <stdint.h>
#include <stddef.h>

long sink(long);
long one_arg(long a) { return sink(a) + 1; }
long two_args(long a, long b) { return sink(a + b); }
long three_args(long a, long b, long c) { return sink(a * b + c); }
long four_args(long a, long b, long c, long d) { return sink(a + b + c + d); }
