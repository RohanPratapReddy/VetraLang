// expect: outside the supported set
int f() { auto g = [](int a) { return a; }; return g(2); }
