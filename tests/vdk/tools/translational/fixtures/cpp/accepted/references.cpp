namespace { int hidden = 5; int &slot() { return hidden; } }
namespace a { int f(int x) { return x + 1; } }
namespace b { namespace c { int f(int x) { return x * 3; } int g(int x) { return f(x) + a::f(x); } } }
using number = int;
struct box { number v; int w[3]; };
static void exchange(int &x, int &y) { int t = x; x = y; y = t; }
static const int &larger(const int &x, const int &y) { return x > y ? x : y; }
static int &element(box &s, int i) { return s.w[i]; }
static box doubled(const box &s) { box r = s; r.v *= 2; r.w[1] += s.w[2]; return r; }
static int sum(const int &x, const int &y) { return x + y; }
static void grow(int *&p) { ++p; }
enum class mode { add, scale = 10 };
static int apply(mode m, int x) { switch (m) { case mode::add: return x + 1; case mode::scale: return x * 10; } return 0; }
static int twice(int x) { return 2 * x; }
static long twice(long x) { return 3 * x; }
static int (*chosen)(int) = twice;
static int cells[4] = {1, 2, 3, 4};
static int *cursor = &cells[1];
constexpr int limit = 6;
int main() {
    int x = 3, y = 11, h = 0;
    exchange(x, y);
    h = x * 100 + y;
    int &r = x;
    r += 4;
    (r = r + 1) += 2;
    ++(++r);
    h = h * 7 + x + larger(x, y) + sum(x + 1, 2);
    box s{4, {1, 2, 3}};
    element(s, 0) = 9;
    element(s, 2) += 5;
    int &e = element(s, 1);
    e++;
    box t = doubled(s);
    box u;
    u = t;
    u = doubled(u);
    h = h * 7 + s.w[0] + s.w[1] + s.w[2] + t.v + u.v + u.w[1];
    slot() += 3;
    h += hidden + slot();
    h += b::c::g(h % 9) + b::c::f(2);
    h += apply(mode::add, 3) + apply(mode::scale, 3) + static_cast<int>(mode::scale);
    h += chosen(4) + static_cast<int>(twice(5L));
    long (*other)(long) = twice;
    h += static_cast<int>(other(7));
    grow(cursor);
    h += *cursor;
    bool even = h % 2 == 0;
    if (even && !false) h += limit;
    auto q = &s;
    q->v = reinterpret_cast<long>(nullptr) == 0 ? 21 : 0;
    h += s.v + box{}.v + box{2, {}}.v;
    int pick = even ? x : y;
    (even ? x : y) = 50;
    h += x + y + pick;
    return h % 251;
}
