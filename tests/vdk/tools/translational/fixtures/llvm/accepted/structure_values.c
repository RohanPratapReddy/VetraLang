struct pair { long a; long b; };
struct small { char c; short s; };
struct big { int v[9]; struct pair p; };
union mix { unsigned u; unsigned char b[4]; };
static struct pair make(long a, long b) { struct pair p = { a, b }; return p; }
static struct pair swap(struct pair p) { long t = p.a; p.a = p.b; p.b = t; return p; }
static long total(struct big g, struct small s) { long r = g.p.a + s.c * s.s; for (int i = 0; i < 9; i++) { r += g.v[i]; g.v[i] = 0; } return r; }
static struct big grow(int k) { struct big g = {0}; for (int i = 0; i < 9; i++) g.v[i] = i * k; g.p = make(k, -k); return g; }
static union mix pack(unsigned u) { union mix m; m.u = u; return m; }
static struct pair global_pair = { 3, 4 };
static struct pair take_global(struct pair p) { global_pair.a = 99; return p; }
typedef struct pair (*maker)(long, long);
int main(void) {
    long h = 0;
    struct big g = grow(3);
    struct small s = { 5, -7 };
    h += total(g, s);
    h += g.v[8];
    struct pair p = swap(make(1, 2));
    h = h * 5 + p.a * 10 + p.b;
    p = swap(p);
    h = h * 5 + p.a * 10 + p.b;
    h += make(7, 8).b + swap(swap(make(9, 10))).a;
    struct pair q = (h & 1) ? make(100, 200) : global_pair;
    h += q.a - q.b;
    struct pair was = take_global(global_pair);
    h = h * 3 + was.a * 100 + global_pair.a;
    h += pack(0x01020304u).b[1] * 1000;
    maker m = make;
    h += m(11, 12).a + (*m)(13, 14).b;
    h += ((struct pair){ h & 15, 2 }).a + ((int[4]){ 1, 2, 3, 4 })[h & 3];
    struct pair *pp = &(struct pair){ 6, 7 };
    pp->a += 1;
    h += pp->a * pp->b;
    return (int)(((h % 251) + 251) % 251);
}
