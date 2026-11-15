# oracle.awk : independent exact integer arithmetic for the generators of tests/stdlib/math (gawk -M, arbitrary precision integers).
# Nothing here is shared with the Vetra code under test. All values are integers; widths are in bits.
function two(n,    r, i) { r = 1; for (i = 0; i < n; i++) r = r * 2; return r }
function pmod(v, m,    r) { r = v % m; if (r < 0) r += m; return r }
function wrap(v, w, sg,    m, r) { m = two(w); r = pmod(v, m); if (sg && r >= m / 2) r -= m; return r }
function minv(w, sg) { return sg ? -two(w - 1) : 0 }
function maxv(w, sg) { return sg ? two(w - 1) - 1 : two(w) - 1 }
function fits(v, w, sg) { return v >= minv(w, sg) && v <= maxv(w, sg) }
function absv(v) { return v < 0 ? -v : v }
function sgn(v) { return v < 0 ? -1 : (v > 0 ? 1 : 0) }
# exact quotient of a by b (b != 0), truncated toward zero
function tdiv(a, b,    r) { r = a % b; return (a - r) / b }
function trem(a, b) { return a % b }
function fdiv(a, b,    q, r) { q = tdiv(a, b); r = a - q * b; if (r != 0 && ((r < 0) != (b < 0))) q--; return q }
function fmodv(a, b,    r) { r = a - tdiv(a, b) * b; if (r != 0 && ((r < 0) != (b < 0))) r += b; return r }
function ediv(a, b,    q, r) { q = tdiv(a, b); r = a - q * b; if (r < 0) { if (b > 0) q--; else q++ } return q }
function erem(a, b,    r) { r = a - tdiv(a, b) * b; if (r < 0) { if (b > 0) r += b; else r -= b } return r }
function cdiv(a, b,    q, r) { q = tdiv(a, b); r = a - q * b; if (r != 0 && ((r < 0) == (b < 0))) q++; return q }
function gcdv(a, b,    t) { a = absv(a); b = absv(b); while (b != 0) { t = a % b; a = b; b = t } return a }
function isqrtv(n,    lo, hi, mid) { lo = 0; hi = two(33); while (lo < hi) { mid = tdiv(lo + hi + 1, 2); if (mid * mid <= n) lo = mid; else hi = mid - 1 } return lo }
function icbrtv(n,    lo, hi, mid) { lo = 0; hi = two(23); while (lo < hi) { mid = tdiv(lo + hi + 1, 2); if (mid * mid * mid <= n) lo = mid; else hi = mid - 1 } return lo }
function powmodv(b, e, m,    r) { r = 1 % m; b = b % m; while (e > 0) { if (e % 2 == 1) r = (r * b) % m; b = (b * b) % m; e = tdiv(e, 2) } return r }
function factv(n,    r, i) { r = 1; for (i = 2; i <= n; i++) r *= i; return r }
function combv(n, k,    r, i) { if (k > n) return 0; r = 1; for (i = 1; i <= k; i++) r = tdiv(r * (n - k + i), i); return r }
function permv(n, k,    r, i) { if (k > n) return 0; r = 1; for (i = 0; i < k; i++) r *= (n - i); return r }
# a reproducible generator: the 64 bit LCG of the stdlib suites
function seed(s) { st = s }
function nextv() { st = (st * 6364136223846793005 + 1442695040888963407) % 18446744073709551616; return st }
function popv(x, w,    c, i) { c = 0; for (i = 0; i < w; i++) { c += (x % 2); x = tdiv(x, 2) } return c }
function bitv(x, i) { return tdiv(x, two(i)) % 2 }
function revv(x, w,    r, i) { r = 0; for (i = 0; i < w; i++) r = r * 2 + bitv(x, i); return r }
function rotlv(x, n, w,    m) { n = n % w; m = two(w); return (x * two(n)) % m + tdiv(x, two(w - n)) }
function bswapv(x, w,    r, i) { r = 0; for (i = 0; i < w / 8; i++) r = r * 256 + (tdiv(x, two(8 * i)) % 256); return r }
function grayv(x) { return xorv(x, tdiv(x, 2)) }
function xorv(a, b,    r, p) { r = 0; p = 1; while (a > 0 || b > 0) { if ((a % 2) != (b % 2)) r += p; a = tdiv(a, 2); b = tdiv(b, 2); p *= 2 } return r }
function andv(a, b,    r, p) { r = 0; p = 1; while (a > 0 && b > 0) { if ((a % 2) == 1 && (b % 2) == 1) r += p; a = tdiv(a, 2); b = tdiv(b, 2); p *= 2 } return r }
