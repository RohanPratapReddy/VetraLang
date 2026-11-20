#include <stdio.h>
#include <stdint.h>
#include <math.h>
int main(void) {
  double x = 0.1; float y = 0.3f;
  for (int i = 0; i < 30; i++) {
    x = x * 1.37 + 0.011 * i; y = y * 0.93f + 0.7f / (float)(i + 1);
    printf("%.17g %.9g %d %lld %.6g %.6g\n", x, y, (int)(x * 3.0), (long long)(x * 1e6), sqrt(x), (double)(float)x);
  }
  volatile double nan = 0.0; double q = nan / nan; printf("%d %d %d\n", q != q, q < 1.0, -0.0 == 0.0);
  return 0;
}
