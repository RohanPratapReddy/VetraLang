typedef unsigned char byte;
typedef struct { int x, y; } point;
enum color { RED, GREEN = 5, BLUE };
struct box { char name[8]; point lo, hi; long long area; byte tag; union { int i; float f; } u; };
typedef struct box box_t;
static box_t boxes[2] = { { "one", {1, 2}, {5, 9}, 0, 3, {7} }, { "two", {-4, -4}, {4, 4}, 0, 250, {0} } };
int grid[3][4] = {{1,2,3,4},{5,6},{9}};
static const char text[] = "hello, world\n\t\"x\"";
unsigned counter;
static int next(void) { static int n = 10; return ++n; }
static void area(box_t *b) { b->area = (long long)(b->hi.x - b->lo.x) * (b->hi.y - b->lo.y); counter += 3; }
static int classify(int v) {
  int r = 0;
  switch (v) {
    case RED: r = 1; break;
    case GREEN: r += 2;
    case BLUE: r += 3; break;
    case 100: case 101: return 77;
    case -3: { int k = v * v; r = k; } break;
    default: r = -1;
  }
  return r;
}
static int loops(int n) {
  int s = 0, i = 0;
  while (i < n) { i++; if (i % 3 == 0) continue; if (i > 17) break; s += i; }
  do { s ^= i--; } while (i > 5 && s != 0);
  for (int a = 0, b = 10; a < b; ++a, --b) { for (;;) { s += a * b; break; } }
  for (i = 0; ; i++) if (i >= 4) return s + i;
}
static int sides(int a) { int t = 0; if (a > 0 && ++t) t += 10; if (a > 5 || t++) t += 100; return t * 3 + (a ? a > 2 ? 2 : 3 : 4); }
static long pointers(void) {
  int *p = &grid[0][0]; int *q = p + 11; long d = q - p; p += 5; p--; int (*row)[4] = grid + 1;
  const char *c = text; int len = 0; while (*c++) len++;
  char local[] = "abc"; local[1]++;
  int arr[6] = {4, 5}; arr[5] = arr[0] + 2[arr - 1 + 0 + 0 ? arr : arr];
  point a = {1, 2}, b; b = a; b.x += 40; a = b;
  return d + *p + (*row)[1] + row[1][0] + len + sizeof text + local[1] + arr[5] + a.x + a.y + sizeof(box_t) + (p < q) * 1000 + (q != 0);
}
static unsigned long long numbers(int s, unsigned u) {
  signed char c = (signed char)(s * 3); short h = (short)(s << 9); unsigned short uh = (unsigned short)s; byte b = (byte)u;
  long long w = (long long)s * u; unsigned long long z = (unsigned)s;
  s /= 3; s %= 100; u >>= 3; u /= 7; w -= s; w *= -3; w >>= 2;
  _Bool flag = u; flag = !flag;
  double d = u / 3.0 + s; float f = (float)d * 1.5f; f += 2; d -= f; d /= 7;
  int back = (int)(d * 1000.0); unsigned ub = (unsigned)(f < 0 ? -f : f);
  c++; h--; b += 200; uh <<= 3;
  return c + h * 3ull + uh * 5ull + b * 7ull + w * 11ull + z + s + u + flag + back * 13ull + ub + (unsigned long long)(unsigned char)-1 + (-7 / 2) + (-7 % 3) + (~u) + (s > -1) + (u > 1u) + (-1 < 1u);
}
int main(int argc, char **argv) {
  unsigned long long h = 17;
#define MIX(x) h = h * 31 + (unsigned long long)(x)
  area(&boxes[0]); area(&boxes[1]);
  MIX(boxes[0].area); MIX(boxes[1].area); MIX(boxes[1].tag); MIX(boxes[0].u.i); MIX(boxes[0].name[2]);
  for (int i = -4; i < 8; i++) MIX(classify(i));
  MIX(classify(101)); MIX(loops(30)); MIX(loops(0));
  MIX(sides(-1)); MIX(sides(0)); MIX(sides(3)); MIX(sides(9));
  MIX(pointers()); MIX(numbers(12345, 4000000000u)); MIX(numbers(-77, 5));
  next(); MIX(next()); MIX(counter);
  MIX(argc); MIX(argv[0][0] != 0);
  boxes[0] = boxes[1]; MIX(boxes[0].hi.x);
  return (int)((h ^ (h >> 17) ^ (h >> 41)) % 251);
}
