#include <stdio.h>
#include <stdint.h>
static uint64_t state = 88172645463325252ull;
static uint64_t next(void) { state ^= state << 13; state ^= state >> 7; state ^= state << 17; return state; }
int main(void) {
  for (int i = 0; i < 40; i++) {
    uint64_t a = next(), b = next() | 1;
    int32_t sa = (int32_t)a, sb = (int32_t)(b >> 3) | 1;
    int32_t sum, prod; int o1 = __builtin_add_overflow(sa, sb, &sum), o2 = __builtin_mul_overflow(sa, sb, &prod);
    printf("%llu %llu %lld %lld %d %d %d %d %llu %d %d %llu %llu\n", (unsigned long long)(a + b), (unsigned long long)(a * b), (long long)(sa / sb), (long long)(sa % sb),
      sum, prod, o1, o2, (unsigned long long)(a / b), __builtin_popcountll(a), __builtin_clzll(a | 1), (unsigned long long)__builtin_bswap64(a), (unsigned long long)(a >> (b & 63)));
    unsigned __int128 w = (unsigned __int128)a * b; printf("%llu %llu\n", (unsigned long long)(w >> 64), (unsigned long long)w);
  }
  return 0;
}
