#include <stdint.h>
#include <stddef.h>

struct shape { virtual long area() const = 0; virtual long scaled(long k) const { return area() * k; } };
struct square : shape { long side; long area() const override { return side * side; } };
long call_area(const shape *s) { return s->area(); }
long call_scaled(const shape *s, long k) { return s->scaled(k); }
long square_area(const square &s) { return s.area(); }
