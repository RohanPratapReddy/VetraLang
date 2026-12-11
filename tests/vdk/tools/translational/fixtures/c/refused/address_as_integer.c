// expect: PointerToIntegral
int a; long p = (long)&a; int f(void) { return p; }
