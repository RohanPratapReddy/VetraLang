#include <stdint.h>
#include <stddef.h>

int count_ones(uint64_t x) { return __builtin_popcountll(x); }
int lead_zeros(uint32_t x) { return x ? __builtin_clz(x) : 32; }
int trail_zeros(uint64_t x) { return x ? __builtin_ctzll(x) : 64; }
uint32_t swap_word(uint32_t x) { return __builtin_bswap32(x); }
uint64_t swap_dword(uint64_t x) { return __builtin_bswap64(x); }
uint32_t rotate_left(uint32_t x, uint32_t n) { return (x << (n & 31)) | (x >> ((32 - n) & 31)); }
uint32_t reverse_bits(uint32_t x) { return __builtin_bitreverse32(x); }
uint32_t and_not(uint32_t a, uint32_t b) { return a & ~b; }
