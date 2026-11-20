#include <stdint.h>
#include <stddef.h>

uint64_t fib_recursive(uint32_t n) { return n < 2 ? n : fib_recursive(n - 1) + fib_recursive(n - 2); }
uint32_t gcd_loop(uint32_t a, uint32_t b) { while (b) { uint32_t t = a % b; a = b; b = t; } return a; }
