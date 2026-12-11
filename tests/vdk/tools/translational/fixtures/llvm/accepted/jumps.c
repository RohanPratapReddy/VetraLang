static int duff(int n) {
    int s = 0;
    switch (n & 3) {
    case 0: do { s += 4;
    case 3:      s += 3;
    case 2:      s += 2;
    case 1:      s += 1;
            } while ((n -= 4) > 0);
    }
    return s;
}
static int retry(int n) {
    int tries = 0;
again:
    tries++;
    if (n > 3) { n -= 3; goto again; }
    return tries * 10 + n;
}
static int forward(int n) {
    int r = 1;
    if (n < 0) goto negative;
    for (int i = 0; i < n; i++) { r += i; if (r > 40) goto done; }
done:
    return r;
negative:
    return -r;
}
static int into_loop(int n) {
    int i = 0, s = 0;
    goto inside;
    while (i < n) {
        s += 100;
inside:
        s += i;
        i++;
    }
    return s;
}
static int dead_block(int n) {
    switch (n) {
        int unused;
    case 0: return 7;
        { case 5: return 9; }
    case 1: { int k = n + 1; if (k) { case 2: return 11 + (n == 2); } return 13; }
    default: break;
    }
    return 3;
}
static int nested_switch(int a, int b) {
    int i = a + b;
    switch (a) {
    case 1:
        switch (b) { case 1: return 11; default: goto out; }
    case 2:
        for (i = 0; ; i++) { if (i == b) break; case 3: if (i > 4) return 50 + i; }
        return 20;
    }
out:
    return a + b;
}
static int unreachable_label(int n) {
    return n;
other:
    n += 1;
    if (n < 5) goto other;
    return n;
}
int main(void) {
    unsigned h = 0;
    for (int i = 1; i < 14; i++) {
        h = h * 31 + duff(i);
        h = h * 31 + retry(i);
        h = h * 31 + forward(i - 3);
        h = h * 31 + into_loop(i % 5);
        h = h * 31 + dead_block(i % 7);
        h = h * 31 + nested_switch(i % 5, i % 7);
        h = h * 31 + unreachable_label(i);
    }
    return h % 251;
}
