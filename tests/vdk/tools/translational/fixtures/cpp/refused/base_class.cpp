// expect: base classes
struct b { int a; }; struct d : b { int c; }; int f() { return sizeof(d); }
