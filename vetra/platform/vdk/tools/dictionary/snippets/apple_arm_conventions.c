#include <stdint.h>
#include <stddef.h>

#include <stdarg.h>
long takes_bytes(int8_t a, int16_t b, uint8_t c) { return a + b + c; }
long stack_small_args(long a, long b, long c, long d, long e, long f, long g, long h, int8_t i, int16_t j) { return a + h + i + j; }
long variadic_stack(long first, ...) { va_list ap; va_start(ap, first); long a = va_arg(ap, long); int b = va_arg(ap, int); va_end(ap); return first + a + b; }
struct homogeneous { float a, b, c, d; };
float homogeneous_sum(struct homogeneous h) { return h.a + h.b + h.c + h.d; }
struct sixteen { int64_t a, b; };
long sixteen_by_value(struct sixteen s) { return s.a ^ s.b; }
