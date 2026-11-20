#include <stdint.h>
#include <stddef.h>

uint32_t mul_word(uint32_t a, uint32_t b) { return a * b; }
uint64_t mul_dword(uint64_t a, uint64_t b) { return a * b; }
int32_t div_sword(int32_t a, int32_t b) { return a / b; }
uint64_t rem_dword(uint64_t a, uint64_t b) { return a % b; }
uint32_t shl_word(uint32_t a, uint32_t n) { return a << (n & 31); }
int64_t sar_dword(int64_t a, uint32_t n) { return a >> (n & 63); }
uint64_t mulhi_dword(uint64_t a, uint64_t b) { return (uint64_t)(((unsigned __int128)a * b) >> 64); }
