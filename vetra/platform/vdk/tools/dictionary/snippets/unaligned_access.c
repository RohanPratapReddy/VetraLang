#include <stdint.h>
#include <stddef.h>

uint32_t load_word_unaligned(const void *p) { uint32_t v; __builtin_memcpy(&v, p, sizeof v); return v; }
uint64_t load_dword_unaligned(const void *p) { uint64_t v; __builtin_memcpy(&v, p, sizeof v); return v; }
void store_word_unaligned(void *p, uint32_t v) { __builtin_memcpy(p, &v, sizeof v); }
struct __attribute__((packed)) packed_record { uint8_t tag; uint32_t value; uint16_t extra; };
uint32_t packed_value(const struct packed_record *r) { return r->value; }
