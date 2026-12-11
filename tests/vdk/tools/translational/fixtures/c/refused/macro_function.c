// expect: does not stand in the source
#define MAKE(n) int n(void) { return 1; }
MAKE(one)
