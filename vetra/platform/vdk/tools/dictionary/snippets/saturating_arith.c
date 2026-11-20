#include <stdint.h>
#include <stddef.h>

uint32_t sat_add_word(uint32_t a, uint32_t b) { uint32_t r; if (__builtin_add_overflow(a, b, &r)) return 0xffffffffu; return r; }
uint32_t sat_sub_word(uint32_t a, uint32_t b) { return a > b ? a - b : 0; }
int32_t sat_add_sword(int32_t a, int32_t b) { int32_t r; if (__builtin_add_overflow(a, b, &r)) return a < 0 ? INT32_MIN : INT32_MAX; return r; }
uint8_t sat_add_byte(uint8_t a, uint8_t b) { unsigned s = (unsigned)a + b; return s > 255 ? 255 : s; }
