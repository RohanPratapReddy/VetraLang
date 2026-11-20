#include <stdint.h>
#include <stddef.h>

uint32_t field_get(uint32_t w, unsigned lo, unsigned n) { return (w >> lo) & ((1u << n) - 1u); }
uint32_t field_put(uint32_t w, unsigned lo, unsigned n, uint32_t v) { uint32_t m = ((1u << n) - 1u) << lo; return (w & ~m) | ((v << lo) & m); }
struct packed_bits { unsigned a : 3; unsigned b : 7; unsigned c : 22; };
unsigned bits_middle(struct packed_bits *p) { return p->b; }
void bits_set_middle(struct packed_bits *p, unsigned v) { p->b = v; }
