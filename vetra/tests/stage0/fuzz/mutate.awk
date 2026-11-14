# mutate.awk : byte-level mutator. Input: `od -An -v -tu1 <file>` text on stdin. Output: the mutated bytes as a printf format of
# octal escapes (\ooo for every byte), so the shell can write them back binary-safely:  printf "$(awk ... )" > out
# Variables: SEED (integer), MAXMUT (default 4). Mutations: bit flip, random byte (biased to syntax characters), delete, insert,
# duplicate a chunk, delete a line, swap two lines, truncate, insert/replace a language token, repeat a byte run.
function interesting() { return IB[rnd(NIB) + 1] }
function ins(pos, val,   i) { for (i = n; i >= pos; i--) B[i + 1] = B[i]; B[pos] = val; n++ }
function del(pos, cnt,   i) { if (pos + cnt - 1 > n) cnt = n - pos + 1; if (cnt <= 0) return; for (i = pos; i + cnt <= n; i++) B[i] = B[i + cnt]; n -= cnt }
function instr(pos, s,   i, k) { for (k = length(s); k >= 1; k--) ins(pos, ord(substr(s, k, 1))) }
function ord(c) { return ORD[c] }
function lineStart(p) { while (p > 1 && B[p - 1] != 10) p--; return p }
function lineEnd(p) { while (p <= n && B[p] != 10) p++; return p }
BEGIN {
    srnd(SEED); if (MAXMUT == "") MAXMUT = 4
    for (i = 1; i < 256; i++) ORD[sprintf("%c", i)] = i
    ORD["\n"] = 10
    split("36 123 125 40 41 59 34 35 47 63 60 62 45 48 57 120 95 92 10 13 0 255 9 32 58 44 46 91 93 38 124 33 126 61 43 42 37 94 98 128 194 227 239", IB, " "); NIB = 43
    NT = split("$fn $var $if $else $while $ret $break $continue $struct $buf $sys_write $sys_exit $sys_mmap $sys_open uint8 int64 ptr void bool true false <- -> // <&s >&s { } ( ) ; , . \" # /? ?/ 0x 0b 9223372036854775808 18446744073709551616 - ! ~ && || : [ ] <= >= == != < > = / << >> __x__ $cls $import 1.5 load_u8 store_i64 addr_of main", TK, " ")
}
{ for (i = 1; i <= NF; i++) B[++n] = $i }
END {
    if (n == 0) { B[1] = 10; n = 1 }
    m = 1 + rnd(MAXMUT)
    for (k = 0; k < m; k++) {
        op = rnd(11); p = 1 + rnd(n > 0 ? n : 1)
        if (n == 0) { ins(1, 10); p = 1 }
        if (op == 0) { B[p] = B[p] - 0; b = rnd(8); v = B[p]; B[p] = (int(v / (2 ^ b)) % 2) ? v - 2 ^ b : v + 2 ^ b }
        else if (op == 1) { B[p] = interesting() }
        else if (op == 2) { B[p] = rnd(256) }
        else if (op == 3) { del(p, 1 + rnd(3)) }
        else if (op == 4) { ins(p, interesting()) }
        else if (op == 5) { c = 1 + rnd(40); if (p + c - 1 > n) c = n - p + 1; q = 1 + rnd(n); for (i = 0; i < c; i++) T[i] = B[p + i]; for (i = c - 1; i >= 0; i--) ins(q, T[i]) }
        else if (op == 6) { s = lineStart(p); e = lineEnd(p); del(s, e - s + 1) }
        else if (op == 7) { s1 = lineStart(p); e1 = lineEnd(p); q = 1 + rnd(n); s2 = lineStart(q); e2 = lineEnd(q)
              if (s1 < s2 && e1 < s2 && e1 - s1 < 400 && e2 - s2 < 400) { c1 = e1 - s1 + 1; for (i = 0; i < c1; i++) T[i] = B[s1 + i]; c2 = e2 - s2 + 1; for (i = 0; i < c2; i++) U[i] = B[s2 + i]
                  del(s2, c2); for (i = c1 - 1; i >= 0; i--) ins(s2, T[i]); del(s1, c1); for (i = c2 - 1; i >= 0; i--) ins(s1, U[i]) } }
        else if (op == 8) { n = p - 1; if (n < 0) n = 0 }
        else if (op == 9) { instr(p, TK[rnd(NT) + 1]) }
        else if (op == 10) { c = 1 + rnd(200); v = B[p]; for (i = 0; i < c; i++) ins(p, v); if (n > 60000) n = 60000 }
    }
    out = ""
    for (i = 1; i <= n; i++) { v = B[i]; out = out sprintf("\\%03o", v) ; if (length(out) > 4000) { printf "%s", out; out = "" } }
    printf "%s", out
}
