// expect: CXXNewExpr
int f() { int *p = new int(3); return *p; }
