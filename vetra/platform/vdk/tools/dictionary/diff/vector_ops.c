#include <stdio.h>
#include <stdint.h>
typedef int32_t lanes __attribute__((vector_size(16)));
typedef float quad __attribute__((vector_size(16)));
int main(void) {
  lanes a = { 1, -2, 3, 40000 }, b = { 5, 6, -7, 80000 };
  lanes s = a + b, m = a * b, sh = __builtin_shufflevector(a, b, 0, 4, 1, 5), mx = ((a > b) & a) | (~(a > b) & b);
  quad f = { 1.5f, 2.5f, -3.5f, 4.25f }, g = f * f + f;
  printf("%d %d %d %d | %d %d %d %d | %d %d %d %d | %d %d %d %d\n", s[0], s[1], s[2], s[3], m[0], m[1], m[2], m[3], sh[0], sh[1], sh[2], sh[3], mx[0], mx[1], mx[2], mx[3]);
  printf("%g %g %g %g\n", g[0], g[1], g[2], g[3]);
  return 0;
}
