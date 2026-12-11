static int table[5] = {3, 1, 4, 1, 5};
const char msg[] = "hello";
int fib(int n) { return n < 2 ? n : fib(n-1) + fib(n-2); }
int sum(int *p, int n) { int s = 0; for (int i = 0; i < n; i++) s += p[i]; return s; }
struct pt { char tag; long long x; double y; };
double mix(double a, int k) { struct pt p; p.x = k; p.y = a; if (k % 3 == -1) p.y += 1; return p.y * (double)p.x; }
int pick(int v) { switch (v) { case 0: return 10; case 1: return 20; case 7: return 70; default: return -v; } }
unsigned char u8(unsigned a, int s) { return (unsigned char)((a >> s) ^ (a / 3u) ^ (unsigned)((int)a / 7) ^ (a % 5u)); }
int conv(double d) { return (int)d + (int)(unsigned)(d * 2) + msg[1]; }
int main(void) {
  int r = fib(10) + sum(table, 5) + pick(7) + pick(-3) + (int)mix(2.5, -4) + u8(200u, 1) + conv(3.7);
  return r & 127;
}
