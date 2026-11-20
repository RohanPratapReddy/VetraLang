#include <stdint.h>
#include <stddef.h>

double sinkd(double);
double mixed_args(int a, double b, float c, long d, double e) { return sinkd(a + b + c + d + e); }
float float_args(float a, float b, float c, float d) { return a * b + c * d; }
double double_args_many(double a, double b, double c, double d, double e, double f, double g, double h, double i, double j) { return a + b + c + d + e + f + g + h + i + j; }
float float_return_call(float a) { return (float)sinkd(a); }
