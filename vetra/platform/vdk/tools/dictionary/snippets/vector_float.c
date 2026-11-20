#include <stdint.h>
#include <stddef.h>

typedef float quad __attribute__((vector_size(16)));
typedef double duo __attribute__((vector_size(16)));
quad quad_add(quad a, quad b) { return a + b; }
quad quad_fma(quad a, quad b, quad c) { return a * b + c; }
duo duo_div(duo a, duo b) { return a / b; }
float quad_sum(quad a) { return a[0] + a[1] + a[2] + a[3]; }
quad quad_splat(float s) { return (quad){ s, s, s, s }; }
quad quad_sqrt(quad a) { return __builtin_elementwise_sqrt(a); }
