typedef int (*binary)(int, int);
static int add(int a, int b) { return a + b; }
static int sub(int a, int b) { return a - b; }
static int mul(int a, int b) { return a * b; }
static void bump(int *p) { *p += 1; }
static int apply(binary f, int a, int b) { return f(a, b); }
static binary pick(int i);
struct op { const char *name; binary run; int (*alt)(int, int); };
static struct op ops[3] = { { "add", add, sub }, { "sub", &sub, mul }, { "mul", mul, add } };
static binary table[4] = { add, sub, mul };
static void (*hook)(int *) = bump;
static binary pick(int i) { return table[i % 3]; }
static int name_sum(const char *s) { int n = 0; while (*s) n = n * 7 + *s++; return n; }
int main(void) {
    int h = 0;
    for (int i = 0; i < 9; i++) {
        binary f = pick(i);
        binary *pp = &f;
        int (*local[2])(int, int) = { add, mul };
        h = h * 3 + apply(f, i, 7) + (*pp)(2, i) + (**pp)(i, i);
        h += ops[i % 3].run(i, 3) + ops[i % 3].alt(5, i) + name_sum(ops[i % 3].name);
        h += local[i & 1](i, 9) + (&add)(1, i) + (*sub)(40, i);
        hook(&h);
        if (f == add) h += 5;
        if (f != 0 && table[3] == 0) h += 1;
        h %= 1000003;
    }
    return h % 253;
}
