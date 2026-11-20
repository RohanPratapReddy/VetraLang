#include <stdint.h>
#include <stddef.h>

float add_single(float a, float b) { return a + b; }
double mul_double(double a, double b) { return a * b; }
double div_double(double a, double b) { return a / b; }
double fused(double a, double b, double c) { return __builtin_fma(a, b, c); }
double root(double a) { return __builtin_sqrt(a); }
float absolute(float a) { return __builtin_fabsf(a); }
int compare_less(double a, double b) { return a < b; }
double widen(float a) { return a; }
float narrow(double a) { return (float)a; }
double select_max(double a, double b) { return a > b ? a : b; }
