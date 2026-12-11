// expect: type name declared again
typedef int t; int f(void) { typedef long t; return sizeof(t); }
