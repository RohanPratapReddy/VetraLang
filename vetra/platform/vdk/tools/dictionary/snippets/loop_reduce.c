#include <stdint.h>
#include <stddef.h>

int64_t sum_array(const int32_t *p, size_t n) { int64_t s = 0; for (size_t i = 0; i < n; i++) s += p[i]; return s; }
void scale_array(float *p, float k, size_t n) { for (size_t i = 0; i < n; i++) p[i] *= k; }
size_t find_byte(const uint8_t *p, size_t n, uint8_t v) { size_t i = 0; while (i < n && p[i] != v) i++; return i; }
