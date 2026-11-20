#include <stdint.h>
#include <stddef.h>

template <typename F> long apply_twice(F f, long x) { return f(f(x)); }
long closure_capture(long k, long x) { return apply_twice([k](long v) { return v * k + 1; }, x); }
long closure_reference(long x) { long total = 0; auto add = [&total](long v) { total += v; }; add(x); add(x + 1); return total; }
long (*lambda_pointer(void))(long) { return [](long v) { return v + 3; }; }
