#include <stdint.h>
#include <stddef.h>

int32_t trunc_single(float a) { return (int32_t)a; }
int64_t trunc_double(double a) { return (int64_t)a; }
uint64_t trunc_unsigned(double a) { return (uint64_t)a; }
double from_signed(int64_t a) { return (double)a; }
double from_unsigned(uint64_t a) { return (double)a; }
float from_word(uint32_t a) { return (float)a; }
int32_t saturate_convert(double a) { return __builtin_isnan(a) ? 0 : a >= 2147483647.0 ? INT32_MAX : a <= -2147483648.0 ? INT32_MIN : (int32_t)a; }
