#include <stdint.h>
#include <stddef.h>

#include <stdarg.h>
long sum_varargs(int count, ...) { va_list ap; va_start(ap, count); long total = 0; for (int i = 0; i < count; i++) total += va_arg(ap, long); va_end(ap); return total; }
double sum_varargs_double(int count, ...) { va_list ap; va_start(ap, count); double total = 0; for (int i = 0; i < count; i++) total += va_arg(ap, double); va_end(ap); return total; }
long call_varargs(long a, long b) { return sum_varargs(3, a, b, (long)7); }
