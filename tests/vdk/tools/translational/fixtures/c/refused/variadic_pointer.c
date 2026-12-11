// expect: variadic function
int f(int (*p)(const char *, ...)) { return p("x"); }
