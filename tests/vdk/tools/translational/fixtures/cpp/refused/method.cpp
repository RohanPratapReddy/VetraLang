// expect: a class member `CXXMethodDecl`
struct s { int a; int get() { return a; } }; int f() { s v{1}; return v.get(); }
