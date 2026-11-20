#include <stdio.h>
#include <stdint.h>
#include <string.h>
struct big { long a, b, c, d, e; };
static struct big make(long v) { struct big r = { v, v + 1, v + 2, v + 3, v + 4 }; return r; }
static long total(struct big x) { return x.a + x.b * 3 + x.c * 5 + x.d * 7 + x.e * 11; }
int main(void) {
  unsigned char buf[64]; memset(buf, 0xab, sizeof buf); for (int i = 0; i < 64; i += 3) buf[i] = (unsigned char)i;
  uint32_t u; memcpy(&u, buf + 5, 4); uint64_t w; memcpy(&w, buf + 13, 8);
  uint32_t cell = 5; uint32_t old = __atomic_fetch_add(&cell, 7, __ATOMIC_SEQ_CST); uint32_t exp = 12; int ok = __atomic_compare_exchange_n(&cell, &exp, 100, 0, __ATOMIC_ACQ_REL, __ATOMIC_ACQUIRE);
  uint64_t cell8 = 1; __atomic_fetch_or(&cell8, 0xf0, __ATOMIC_RELAXED); __atomic_thread_fence(__ATOMIC_SEQ_CST);
  printf("%u %llu %u %u %d %llu %ld\n", u, (unsigned long long)w, old, __atomic_load_n(&cell, __ATOMIC_ACQUIRE), ok, (unsigned long long)cell8, total(make(9)));
  return 0;
}
