#include <stdint.h>
#include <stddef.h>

typedef int32_t lanes __attribute__((vector_size(16)));
typedef uint8_t bytes __attribute__((vector_size(16)));
typedef int64_t pairs __attribute__((vector_size(16)));
lanes lanes_add(lanes a, lanes b) { return a + b; }
lanes lanes_mul(lanes a, lanes b) { return a * b; }
lanes lanes_shuffle(lanes a, lanes b) { return __builtin_shufflevector(a, b, 0, 4, 1, 5); }
bytes bytes_and(bytes a, bytes b) { return a & b; }
pairs pairs_shift(pairs a) { return a << 3; }
lanes lanes_select(lanes a, lanes b) { return a > b ? a : b; }
int32_t lanes_extract(lanes a) { return a[2]; }
