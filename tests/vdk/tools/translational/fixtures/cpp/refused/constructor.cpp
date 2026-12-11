// expect: a class member `CXXConstructorDecl`
struct s { int a; s() : a(1) {} }; int f() { return s().a; }
