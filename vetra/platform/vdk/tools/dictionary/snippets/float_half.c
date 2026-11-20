#include <stdint.h>
#include <stddef.h>

_Float16 add_half(_Float16 a, _Float16 b) { return a + b; }
_Float16 mul_half(_Float16 a, _Float16 b) { return a * b; }
float half_to_single(_Float16 a) { return a; }
_Float16 single_to_half(float a) { return (_Float16)a; }
double half_to_double(_Float16 a) { return a; }
int half_less(_Float16 a, _Float16 b) { return a < b; }
