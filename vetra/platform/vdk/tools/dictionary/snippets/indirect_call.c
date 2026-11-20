#include <stdint.h>
#include <stddef.h>

typedef long (*unary)(long);
long call_pointer(unary f, long x) { return f(x) + 1; }
struct vtable_like { unary first; unary second; };
long call_table_second(const struct vtable_like *t, long x) { return t->second(x); }
long call_table_index(unary *table, size_t i, long x) { return table[i](x); }
