#include <stdint.h>
#include <stddef.h>

int64_t load_sbyte(const int8_t *p) { return *p; }
uint64_t load_ubyte(const uint8_t *p) { return *p; }
int64_t load_shalf(const int16_t *p) { return *p; }
uint64_t load_uword(const uint32_t *p) { return *p; }
uint64_t load_dword_index(const uint64_t *p, size_t i) { return p[i]; }
void store_byte(uint8_t *p, uint8_t v) { *p = v; }
void store_dword_offset(uint64_t *p, uint64_t v) { p[3] = v; }
