// expect: ERR_TRANSLATE_LINK_SYMBOL_UNNAMED
int g(int); int (*p)(int) = g; int f(void) { return p(1); }
