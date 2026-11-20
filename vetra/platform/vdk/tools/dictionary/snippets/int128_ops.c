#include <stdint.h>
#include <stddef.h>

__int128 add_wide(__int128 a, __int128 b) { return a + b; }
__int128 mul_wide(__int128 a, __int128 b) { return a * b; }
unsigned __int128 div_wide(unsigned __int128 a, unsigned __int128 b) { return a / b; }
unsigned __int128 shl_wide(unsigned __int128 a, unsigned n) { return a << (n & 127); }
int less_wide(__int128 a, __int128 b) { return a < b; }
uint64_t high_part(unsigned __int128 a) { return (uint64_t)(a >> 64); }
