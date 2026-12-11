#include <stdint.h>
struct node { int8_t t; int32_t v; uint16_t w[3]; double d; float f; };
static struct node nodes[3] = {{1, 100, {1,2,3}, 1.5, 0.25f}, {-2, -200, {65535,5,6}, -2.25, 3.0f}, {3, 300, {7,8,9}, 1e10, -0.1f}};
static long long big = -1234567890123LL;
unsigned char bytes[16] = {255, 1, 2, 128, 4};
__attribute__((noinline)) int walk(struct node *n, int k) { int s = 0; for (int i = 0; i < k; i++) { s += n[i].t + n[i].v + n[i].w[i % 3] + (int)(n[i].f * 8); if (n[i].d > 0) s ^= 5; } return s; }
__attribute__((noinline)) int swaps(int n) { int a = 1, b = 2, c = 3; for (int i = 0; i < n; i++) { int t = a; a = b; b = c; c = t + i; } return a * 100 + b * 10 + c; }
__attribute__((noinline)) int fc(double a, double b) { return (a < b) | (a <= b) << 1 | (a > b) << 2 | (a >= b) << 3 | (a == b) << 4 | (a != b) << 5 | __builtin_isunordered(a, b) << 6 | __builtin_islessgreater(a, b) << 7 | !(a < b) << 8; }
__attribute__((noinline)) long long sh(long long x, int k) { return (x >> k) + (long long)((unsigned long long)x >> k) + (x << (k & 7)) + x / 7 + x % 7 + (long long)((unsigned long long)x % 11u); }
__attribute__((noinline)) int minmax(int a, int b, unsigned c) { int m = a > b ? a : b; unsigned u = c < 10u ? c : 10u; return m + (int)u + (a < 0 ? -a : a); }
__attribute__((noinline)) int mem(int n) { char buf[64]; int arr[8] = {0}; __builtin_memset(buf, 7, 32); __builtin_memcpy(buf + 32, bytes, 16); arr[n & 7] = n; int s = 0; for (int i = 0; i < 48; i++) s += (unsigned char)buf[i]; for (int i = 0; i < 8; i++) s += arr[i]; return s; }
__attribute__((noinline)) float flt(int a, unsigned b, float f) { float g = (float)a / (float)b + f; g = -g; double d = g; return (float)(d * 3.0 + (double)(uint8_t)f); }
__attribute__((noinline)) int bools(int a, int b) { _Bool p = a > 3, q = b < 2; _Bool r = p ^ q; if (p && !q) r = !r; return r + (p | q) * 2 + (int)p * 4; }
int main(int argc, char **argv) {
  uint64_t h = 17;
  #define M(x) h = h * 31 + (uint64_t)(x)
  M(walk(nodes, 3)); M(swaps(7)); M(swaps(0)); M(fc(1,2)); M(fc(2,1)); M(fc(3,3)); M(fc(0.0/0.0, 1));
  M(sh(big, 5)); M(sh(999999, 13)); M(minmax(-7, 3, 100u)); M(minmax(9, -3, 2u)); M(mem(13)); M((int)(flt(7, 3u, 2.5f) * 1000)); M(bools(5, 0)); M(bools(1, 9)); M(bools(8, 8));
  M(argc); M(argv[0] != 0);
  return (int)((h ^ (h >> 17) ^ (h >> 41)) % 251);
}
