#include <stdio.h>
static int dense(int x) { switch (x) { case 0: return 11; case 1: return 22; case 2: return 5; case 3: return 99; case 4: return 7; case 5: return 31; case 6: return 64; default: return -1; } }
static int sparse(int x) { switch (x) { case 3: return 1; case 100: return 2; case 5000: return 3; case 77777: return 4; default: return 0; } }
static long fib(int n) { return n < 2 ? n : fib(n - 1) + fib(n - 2); }
static long tail(long n, long acc) { return n == 0 ? acc : tail(n - 1, acc + n); }
typedef int (*fn)(int);
int main(void) {
  fn table[2] = { dense, sparse };
  long total = 0;
  for (int i = -2; i < 9; i++) total = total * 31 + dense(i);
  for (int i = 0; i < 6; i++) total = total * 31 + table[1](i == 0 ? 3 : i == 1 ? 100 : i == 2 ? 5000 : i == 3 ? 77777 : i);
  printf("%ld %ld %ld\n", total, fib(20), tail(1000, 0));
  return 0;
}
