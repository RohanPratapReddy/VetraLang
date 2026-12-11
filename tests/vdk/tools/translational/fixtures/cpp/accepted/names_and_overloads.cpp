namespace math { constexpr int base = 7; static int twice(int &r) { r *= 2; return r; } int twice(long v) { return int(v) * 2; } }
enum class kind : short { a = 1, b };
struct P { int x; long y; };
using math::twice;
static P make(int a) { P p{a, a + 1}; return p; }
const int &pick(const int &a, const int &b) { return a < b ? a : b; }
extern "C" int run(int n) { int v = n; kind k = kind::b; P p = make(v); P q = p; q = make(3); bool f = nullptr == (int*)0 && true; auto z = static_cast<long>(v);
 return twice(v) + math::twice(z) + static_cast<int>(k) + (int)p.y + q.x + f + pick(v, p.x) + math::base; }
int main() { for (int i = 0; i < 3; ++i) {} return run(4); }
