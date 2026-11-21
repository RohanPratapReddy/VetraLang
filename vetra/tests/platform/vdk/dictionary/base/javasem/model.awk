# model.awk : dictionary driven evaluation model of the integer, float and control constructs (gawk -M, exact 64 bit arithmetic).
# usage: gawk -M -v dict=x86_64_linux_gnu/dictionary.table -v cat=catalog.table -f model.awk
# Only constructs that the dictionary holds (variant w32 / w64 / f32 / f64 with a c_two row) are evaluated; output lines are the same as Semantics.java prints for them.
function pow2(n) { return 2 ^ n }
function mask(w) { return pow2(w) - 1 }
function wrap(v, w,   m) { m = pow2(w); v = v % m; if (v < 0) v += m; return v }
function sgn(v, w) { return (v >= pow2(w - 1)) ? v - pow2(w) : v }
function band(a, b, w,   r, i, x, y, p) { return and(a, b) }
function popc(a,   n) { n = 0; while (a > 0) { n += a % 2; a = int(a / 2) } return n }
function clzf(a, w,   n) { if (a == 0) return w; n = 0; while (a < pow2(w - 1)) { a *= 2; n++ } return n }
function ctzf(a, w,   n) { if (a == 0) return w; n = 0; while (a % 2 == 0) { a = int(a / 2); n++ } return n }
function bswapf(a, w,   i, r) { r = 0; for (i = 0; i < w / 8; i++) { r = r * 256 + (a % 256); a = int(a / 256) } return r }
function bitrevf(a, w,   i, r) { r = 0; for (i = 0; i < w; i++) { r = r * 2 + (a % 2); a = int(a / 2) } return r }
function rotl(a, s, w) { s = s % w; return wrap(a * pow2(s) + int(a / pow2(w - s)), w) }
function rotr(a, s, w) { s = s % w; return wrap(int(a / pow2(s)) + (a % pow2(s)) * pow2(w - s), w) }
function fdiv_fl(a, b, w,   q, r) { a = sgn(a, w); b = sgn(b, w); q = (a - (a % b)) / b; r = a % b; if (r != 0 && ((r < 0) != (b < 0))) q -= 1; return wrap(q, w) }
function frem_fl(a, b, w,   r) { a = sgn(a, w); b = sgn(b, w); r = a % b; if (r != 0 && ((r < 0) != (b < 0))) r += b; return wrap(r, w) }
function satf(add, s, a, b, w,   x, y, r, lo, hi) {
  if (s) { x = sgn(a, w); y = sgn(b, w); r = add ? x + y : x - y; lo = -pow2(w - 1); hi = pow2(w - 1) - 1; return wrap(r < lo ? lo : r > hi ? hi : r, w) }
  r = add ? a + b : a - b; return r > mask(w) ? mask(w) : r < 0 ? 0 : r }
function out(n, w, a, b, c, r) { printf "%s %d %s %s %s = %s\n", n, w, a, b, c, r }
BEGIN {
  PREC = 200
  while ((getline l < cat) > 0) { if (l ~ /^#/) continue; split(l, cx, "|"); nm[cx[1]] = cx[3] }
  while ((getline l < dict) > 0) { if (l ~ /^#/) continue; split(l, d, "|"); if (d[4] != "ok" || d[2] !~ /\.c_two$/ || d[1] !~ /^[0-9]+$/) continue; v = d[2]; sub(/\..*/, "", v); sub(/^.*_/, "", v); have[nm[d[1]], v] = 1 }
  split("0 1 2 3 5 7 127 128 255 256 32767 32768 65535 74565 2147483647 2147483648 4294967295", E32, " ")
  split("0 1 2 3 5 7 255 32768 65535 2147483647 2147483648 4294967295 81985529216486895 9223372036854775807 9223372036854775808 18446744073709551615", E64, " ")
  split("32 64", WS, " ")
  for (wi = 1; wi <= 2; wi++) { w = WS[wi]; tag = "w" w; n = (w == 32) ? 17 : 16
    for (i = 1; i <= n; i++) for (j = 1; j <= n; j++) {
      a = (w == 32) ? E32[i] + 0 : E64[i] + 0; b = (w == 32) ? E32[j] + 0 : E64[j] + 0
      c = (w == 32) ? E32[((int(a) + int(b) > 0 ? xorv(a, b) : 0) % 8) + 1] + 0 : E64[(xorv(a, b) % 8) + 1] + 0
      c = (w == 32) ? E32[xorv(a, b) % 8 + 1] + 0 : E64[xorv(a, b) % 8 + 1] + 0
      sh = b % w
      if (have["add.wrap", tag]) out("add.wrap", w, a, b, 0, wrap(a + b, w))
      if (have["sub.wrap", tag]) out("sub.wrap", w, a, b, 0, wrap(a - b, w))
      if (have["mul.wrap", tag]) out("mul.wrap", w, a, b, 0, wrap(a * b, w))
      if (have["and", tag]) out("and", w, a, b, 0, and(a, b))
      if (have["or", tag]) out("or", w, a, b, 0, or(a, b))
      if (have["xor", tag]) out("xor", w, a, b, 0, xor(a, b))
      if (have["shl.def", tag]) out("shl.def", w, a, b, 0, wrap(a * pow2(sh), w))
      if (have["lshr.def", tag]) out("lshr.def", w, a, b, 0, int(a / pow2(sh)))
      if (have["ashr.def", tag]) { x = sgn(a, w); q = x / pow2(sh); q = (q < 0 && q != int(q)) ? int(q) - 1 : int(q); out("ashr.def", w, a, b, 0, wrap(q, w)) }
      if (have["rotl", tag]) out("rotl", w, a, b, 0, rotl(a, sh, w))
      if (have["rotr", tag]) out("rotr", w, a, b, 0, rotr(a, sh, w))
      eq = (a == b); ult = (a < b); slt = (sgn(a, w) < sgn(b, w))
      if (have["icmp.eq", tag]) out("icmp.eq", w, a, b, 0, eq)
      if (have["icmp.ne", tag]) out("icmp.ne", w, a, b, 0, !eq)
      if (have["icmp.ult", tag]) out("icmp.ult", w, a, b, 0, ult)
      if (have["icmp.ule", tag]) out("icmp.ule", w, a, b, 0, ult || eq)
      if (have["icmp.ugt", tag]) out("icmp.ugt", w, a, b, 0, !ult && !eq)
      if (have["icmp.uge", tag]) out("icmp.uge", w, a, b, 0, !ult)
      if (have["icmp.slt", tag]) out("icmp.slt", w, a, b, 0, slt)
      if (have["icmp.sle", tag]) out("icmp.sle", w, a, b, 0, slt || eq)
      if (have["icmp.sgt", tag]) out("icmp.sgt", w, a, b, 0, !slt && !eq)
      if (have["icmp.sge", tag]) out("icmp.sge", w, a, b, 0, !slt)
      if (have["add.sat.s", tag]) out("add.sat.s", w, a, b, 0, satf(1, 1, a, b, w))
      if (have["add.sat.u", tag]) out("add.sat.u", w, a, b, 0, satf(1, 0, a, b, w))
      if (have["sub.sat.s", tag]) out("sub.sat.s", w, a, b, 0, satf(0, 1, a, b, w))
      if (have["sub.sat.u", tag]) out("sub.sat.u", w, a, b, 0, satf(0, 0, a, b, w))
      if (b != 0) {
        if (have["udiv", tag]) out("udiv", w, a, b, 0, int(a / b) - ((a % b) > a ? 1 : 0))
        if (have["urem", tag]) out("urem", w, a, b, 0, a % b)
        ovf = (sgn(a, w) == -pow2(w - 1) && sgn(b, w) == -1)
        if (!ovf) {
          x = sgn(a, w); y = sgn(b, w); q = (x - (x % y)) / y
          if (have["sdiv", tag]) out("sdiv", w, a, b, 0, wrap(q, w))
          if (have["srem", tag]) out("srem", w, a, b, 0, wrap(x % y, w))
          if (have["sdiv.fl", tag]) out("sdiv.fl", w, a, b, 0, fdiv_fl(a, b, w))
          if (have["srem.fl", tag]) out("srem.fl", w, a, b, 0, frem_fl(a, b, w))
        }
      }
      cin = c % 2; s0 = wrap(a + b, w); s1 = wrap(s0 + cin, w)
      if (have["add.carry.sum", tag]) out("add.carry.sum", w, a, b, c, s1)
      if (have["add.carry.out", tag]) out("add.carry.out", w, a, b, c, (s0 < a || s1 < s0))
      d0 = wrap(a - b, w)
      if (have["sub.borrow.diff", tag]) out("sub.borrow.diff", w, a, b, c, wrap(d0 - cin, w))
      if (have["sub.borrow.out", tag]) out("sub.borrow.out", w, a, b, c, (a < b || d0 < cin))
    }
    for (i = 1; i <= n; i++) { a = (w == 32) ? E32[i] + 0 : E64[i] + 0
      if (have["not", tag]) out("not", w, a, 0, 0, mask(w) - a)
      if (have["neg.wrap", tag]) out("neg.wrap", w, a, 0, 0, wrap(-a, w))
      if (have["popcnt", tag]) out("popcnt", w, a, 0, 0, popc(a))
      if (have["clz", tag]) out("clz", w, a, 0, 0, clzf(a, w))
      if (have["ctz", tag]) out("ctz", w, a, 0, 0, ctzf(a, w))
      if (have["bswap", tag]) out("bswap", w, a, 0, 0, bswapf(a, w))
      if (have["bitrev", tag]) out("bitrev", w, a, 0, 0, bitrevf(a, w)) }
  }
  split("0 1 2 3 4 5 6 7 8 100 1000 60000 -1", S, " ")
  for (i = 1; i <= 13; i++) { a = S[i] + 0
    if (have["switch", "o"] || 1) { dn = (a == 0) ? 11 : (a == 1) ? 22 : (a == 2) ? 5 : (a == 3) ? 90 : (a == 4) ? 7 : (a == 5) ? 31 : (a == 6) ? 64 : (a == 7) ? 2 : -1
      sp = (a == 3) ? 11 : (a == 100) ? 22 : (a == 1000) ? 5 : (a == 60000) ? 90 : -1
      sw[i] = "switch.dense " a " = " dn; sw2[i] = "switch.sparse " a " = " sp } }
  for (i = 1; i <= 13; i++) { print sw[i]; print sw2[i] }
}
function xorv(a, b) { return xor(a, b) }
