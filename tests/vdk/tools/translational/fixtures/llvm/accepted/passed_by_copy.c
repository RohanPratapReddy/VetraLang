/* Structures passed by copy, block operations whose length is known only when they run, and a long fill with a value other than zero. */
struct big {
    long a, b, c;
    int d[8];
};

static unsigned char room[4096];
unsigned long sizes[6] = {0, 1, 13, 255, 700, 1900};

__attribute__((noinline)) long change(struct big v, int i) {
    v.a += i;
    v.d[i & 7] += 3;
    return v.a + v.d[i & 7] + v.c;
}

__attribute__((noinline)) long both(struct big v, struct big w) {
    v.b += w.b;
    w.b += v.b;
    return v.b * 7 + w.b;
}

long (*pick)(struct big, int) = change;

static unsigned long mix(unsigned long h) {
    for (int i = 0; i < 4096; i++)
        h = (h ^ room[i]) * 1099511628211UL;
    return h;
}

__attribute__((noinline)) static unsigned long blocks(unsigned long h, unsigned long n, int value) {
    __builtin_memset(room, value, n);
    for (unsigned long i = 0; i < n; i++)
        room[i] = (unsigned char)(i * 7 + value);
    __builtin_memmove(room + 7, room, n);
    h = mix(h);
    __builtin_memmove(room, room + 13, n);
    h = mix(h);
    __builtin_memcpy(room + 2048, room, n);
    h = mix(h);
    __builtin_memset(room + 1, value + 1, n);
    return mix(h);
}

int main(void) {
    struct big s = {1, 2, 3, {4, 5, 6}};
    unsigned long h = 14695981039346656037UL;
    for (int i = 0; i < 9; i++)
        h = h * 31 + change(s, i) + s.a + s.d[i & 7];
    h = h * 31 + pick(s, 2) + s.a;
    h = h * 31 + both(s, s) + s.b;
    for (int k = 0; k < 6; k++)
        h = blocks(h, sizes[k], 17 * k + 3);
    __builtin_memset(room, 90, 700);
    h = mix(h);
    return (int)(h % 251);
}
