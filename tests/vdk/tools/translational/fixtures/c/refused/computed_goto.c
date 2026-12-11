// expect: AddrLabelExpr
int f(int a) { void *p = &&one; goto *p; one: return a; }
