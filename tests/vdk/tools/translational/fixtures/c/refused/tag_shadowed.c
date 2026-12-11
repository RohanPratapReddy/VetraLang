// expect: second definition of a structure or union tag
struct s { int a; }; int f(void) { struct s { long a; long b; } v; return sizeof v; }
