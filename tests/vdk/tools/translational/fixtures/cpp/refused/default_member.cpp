// expect: a member with an initialiser
struct s { int a = 3; }; int f() { s v; return v.a; }
