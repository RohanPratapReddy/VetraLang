#include <stdint.h>
#include <stddef.h>

int add_checked(int32_t a, int32_t b, int32_t *r) { return __builtin_add_overflow(a, b, r); }
int sub_checked(uint64_t a, uint64_t b, uint64_t *r) { return __builtin_sub_overflow(a, b, r); }
int mul_checked(int64_t a, int64_t b, int64_t *r) { return __builtin_mul_overflow(a, b, r); }
int mul_checked_word(uint32_t a, uint32_t b, uint32_t *r) { return __builtin_mul_overflow(a, b, r); }
