#include <stdint.h>
#include <stddef.h>

long helper(long, long);
long tail_forward(long a, long b) { return helper(a + 1, b); }
long tail_loop(long n, long acc) { if (n == 0) return acc; return tail_loop(n - 1, acc + n); }
