// expect: FunctionTemplateDecl
template <class T> T id(T v) { return v; } int f() { return id(3); }
