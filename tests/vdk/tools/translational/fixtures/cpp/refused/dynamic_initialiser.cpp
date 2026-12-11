// expect: a constant expression of this form
int g(); int g() { return 3; } int v = g(); int f() { return v; }
