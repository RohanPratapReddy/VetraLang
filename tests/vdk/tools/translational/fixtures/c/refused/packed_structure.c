// expect: declaration attribute
struct __attribute__((packed)) p { char a; int b; };
int f(void) { return sizeof(struct p); }
