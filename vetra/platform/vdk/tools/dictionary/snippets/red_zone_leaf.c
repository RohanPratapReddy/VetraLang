#include <stdint.h>
#include <stddef.h>

long leaf_locals(long a, long b) { volatile long x[4]; x[0] = a; x[1] = b; x[2] = a + b; x[3] = a - b; return x[0] + x[1] + x[2] + x[3]; }
long leaf_spill(long a) { volatile long t = a * 3; return t + 1; }
