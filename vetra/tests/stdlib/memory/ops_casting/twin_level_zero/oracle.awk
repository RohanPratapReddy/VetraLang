# oracle.awk : the expected output of bit_algorithms.vtra, computed with awk integer arithmetic (values stay below 2^40). Run: awk -f oracle.awk
function pc(x,   n) { n = 0; while (x > 0) { n += x % 2; x = int(x / 2) } return n }
function rotl(x, s,   r) { r = s % 16; if (r == 0) return x; return (x * 2^r) % 65536 + int(x / 2^(16 - r)) }
function bswap(x) { return (x % 256) * 256 + int(x / 256) % 256 }
function rev(x,   r, i) { r = 0; for (i = 0; i < 16; i++) r = r * 2 + int(x / 2^i) % 2; return r }
BEGIN {
  for (i = 0; i < 65536; i++) { pop += pc(i); rot = (rot + rotl(i, i % 37)) % 1000003; swp = (swp + bswap(i) * (i % 7 + 1)) % 1000003; rv = (rv + rev(i) * (i % 11 + 1)) % 1000003 }
  for (i = 0; i < 1001; i++) al += int((i + 63) / 64) * 64
  printf "%d\n%d\n%d\n%d\n%d\n", pop, rot, swp, al, rv
}
