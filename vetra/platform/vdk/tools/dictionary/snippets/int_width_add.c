#include <stdint.h>
#include <stddef.h>

uint8_t add_byte(uint8_t a, uint8_t b) { return a + b; }
uint16_t add_half(uint16_t a, uint16_t b) { return a + b; }
uint32_t add_word(uint32_t a, uint32_t b) { return a + b; }
uint64_t add_dword(uint64_t a, uint64_t b) { return a + b; }
int8_t sub_sbyte(int8_t a, int8_t b) { return a - b; }
int64_t neg_sdword(int64_t a) { return -a; }
