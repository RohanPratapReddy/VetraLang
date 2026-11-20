#include <stdint.h>
#include <stddef.h>

void copy_small(void *d, const void *s) { __builtin_memcpy(d, s, 16); }
void copy_medium(void *d, const void *s) { __builtin_memcpy(d, s, 100); }
void copy_variable(void *d, const void *s, size_t n) { __builtin_memcpy(d, s, n); }
void fill_small(void *d) { __builtin_memset(d, 0xab, 24); }
void zero_large(void *d) { __builtin_memset(d, 0, 4096); }
void move_variable(void *d, const void *s, size_t n) { __builtin_memmove(d, s, n); }
int compare_small(const void *a, const void *b) { return __builtin_memcmp(a, b, 8); }
