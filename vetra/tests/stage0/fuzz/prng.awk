# prng.awk : seeded Park-Miller generator, exact in double arithmetic (state < 2^31, multiplier 16807 -> product < 2^46).
# rnd(n) returns an integer in [0, n). srnd(seed) seeds it. Same sequence in gawk, mawk and POSIX awk.
function srnd(s) { RS_ = (s % 2147483646) + 1; if (RS_ < 1) RS_ = 1; rnd(1); rnd(1); rnd(1) }
function rnd(n) { RS_ = (RS_ * 16807) % 2147483647; return int((RS_ - 1) * n / 2147483646) }
function pick(list, n,   a) { split(list, a, " "); return a[rnd(n) + 1] }
