// expect: type outside the supported set
int f(void) { __int128 x = 1; return (int)x; }
