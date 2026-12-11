// expect: without a prototype
int f(int (*p)()) { return p(); }
