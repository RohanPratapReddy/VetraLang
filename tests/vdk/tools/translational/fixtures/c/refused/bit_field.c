// expect: bit field
struct s { int a : 3; };
int f(void) { struct s v = {1}; return v.a; }
