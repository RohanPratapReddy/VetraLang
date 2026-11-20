#include <stdint.h>
#include <stddef.h>

struct small { int32_t a; int32_t b; };
struct pair_double { double x; double y; };
struct large { int64_t a, b, c, d, e; };
struct mixed { int64_t a; double b; };
int32_t small_by_value(struct small s) { return s.a + s.b; }
struct small small_return(int32_t a, int32_t b) { struct small s = { a, b }; return s; }
double pair_by_value(struct pair_double p) { return p.x * p.y; }
int64_t large_by_value(struct large l) { return l.a + l.e; }
struct large large_return(int64_t a) { struct large l = { a, a, a, a, a }; return l; }
double mixed_by_value(struct mixed m) { return m.a + m.b; }
