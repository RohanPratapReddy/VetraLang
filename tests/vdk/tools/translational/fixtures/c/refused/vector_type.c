// expect: ERR_TRL_CONSTRUCT_UNSUPPORTED
typedef int v4 __attribute__((vector_size(16)));
int f(void) { v4 a = {1,2,3,4}; return a[0]; }
