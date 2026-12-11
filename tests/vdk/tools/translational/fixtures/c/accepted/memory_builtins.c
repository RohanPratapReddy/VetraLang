void *memcpy(void *, const void *, unsigned long);
void *memmove(void *, const void *, unsigned long);
void *memset(void *, int, unsigned long);
enum color { RED, GREEN = 5, BLUE };
enum sign { MINUS = -1, ZERO, PLUS };
typedef enum { SMALL = 1, LARGE = 1000 } size_kind;
enum color current = BLUE;
static enum sign flip(enum sign s) { return (enum sign)-s; }
static unsigned mix(const unsigned char *p, int n) { unsigned h = 2166136261u; for (int i = 0; i < n; i++) h = (h ^ p[i]) * 16777619u; return h; }
int main(void) {
    unsigned char buf[64];
    unsigned char other[64];
    for (int i = 0; i < 64; i++) buf[i] = (unsigned char)(i * 7);
    memset(other, 0xAB, sizeof other);
    memcpy(other + 3, buf, 40);
    unsigned h = mix(other, 64);
    memmove(buf + 5, buf, 30);
    h ^= mix(buf, 64);
    memmove(buf, buf + 9, 40);
    h = h * 31 + mix(buf, 64);
    int n = (int)(h % 17);
    __builtin_memcpy(other, buf + n, n);
    memset(buf, n, n);
    h = h * 31 + mix(other, 64) + mix(buf, 64);
    memcpy(other, buf, 0);
    if (__builtin_expect(n > 100, 0)) __builtin_unreachable();
    enum color c = GREEN;
    enum sign s = MINUS;
    size_kind k = LARGE;
    h += c + current * 10 + flip(s) * 100 + (flip(PLUS) < ZERO) * 1000 + k + (current > -1) + (s < 0) * 7 + sizeof(enum color) + sizeof k;
    switch (current) { case RED: h += 1; break; case BLUE: h += 2; break; default: h += 3; }
    return h % 251;
}
