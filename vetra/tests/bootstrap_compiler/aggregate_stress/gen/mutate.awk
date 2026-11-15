# mutate.awk : byte-level mutator (gawk or any awk that keeps NUL bytes in strings, LC_ALL=C). Variables: SEED, SRC (input file), OUTF (output file), MAXMUT.
# Mutations: bit flip, interesting byte, delete 1..3 bytes, insert a byte, duplicate a chunk, truncate, insert a language token, delete or swap lines,
# repeat a byte run, overwrite a run with another seed position.
function pickb() { return IB[rnd(NIB)] }
BEGIN {
    srnd(SEED); if (MAXMUT == "") MAXMUT = 4
    if (GARBAGE != "") { # pure garbage: 1 .. 3000 bytes, half of them from the syntax alphabet
        n = split("36 123 125 40 41 59 34 35 47 63 60 62 45 48 57 120 95 92 10 13 0 255 9 32 58 44 46 91 93 38 124 33 126 61 43 42 37 94 98 128 194 227 239", GB, " "); len = 1 + rnd(3000); g = ""
        for (i = 0; i < len; i++) g = g sprintf("%c", chance(50) ? GB[1 + rnd(n)] : rnd(256))
        printf "%s", g > OUTF; close(OUTF); exit
    }
    RS = "\001"; getline s < SRC; close(SRC)
    n = split("36 123 125 40 41 59 34 35 47 63 60 62 45 48 57 120 95 92 10 13 0 255 9 32 58 44 46 91 93 38 124 33 126 61 43 42 37 94 98 128 194 227 239", IB, " "); NIB = n
    NT = split("$struct $static $enum $fn $var $ret $if $else $while $switch $case else: Arr[ ] [ ; :: -> <- & as $sizeof $alignof $import 4294967295 65536 65537 18446744073709551615 -1 0 255 256 255, { } ( ) S { f: , .. <- 0 }; Name::V $buf uint8 int8 int64 uint64 bool ptr void str E::A &f &S [0; 2] [1, 2, 3] $fn( ) -> $fn(int64) -> int64", TK, " ")
    m = 1 + rnd(MAXMUT)
    for (k = 0; k < m; k++) {
        len = length(s); if (len == 0) { s = "\n"; len = 1 }
        p = 1 + rnd(len); op = rnd(14)
        if (op == 0) { c = substr(s, p, 1); bit = 2 ^ rnd(8)
            code = ord(c); code = (int(code / bit) % 2) ? code - bit : code + bit; s = substr(s, 1, p - 1) sprintf("%c", code) substr(s, p + 1) }
        else if (op == 1) s = substr(s, 1, p - 1) sprintf("%c", pickb()) substr(s, p + 1)
        else if (op == 2) s = substr(s, 1, p - 1) substr(s, p + 1 + rnd(3))
        else if (op == 3) s = substr(s, 1, p - 1) sprintf("%c", pickb()) substr(s, p)
        else if (op == 4) { c = 1 + rnd(60); chunk = substr(s, p, c); q = 1 + rnd(len); s = substr(s, 1, q - 1) chunk substr(s, q) }
        else if (op == 5) s = substr(s, 1, p - 1)
        else if (op == 6) s = substr(s, 1, p - 1) " " TK[1 + rnd(NT)] " " substr(s, p)
        else if (op == 7) { a = lstart(s, p); e = lend(s, p); s = substr(s, 1, a - 1) substr(s, e + 1) }
        else if (op == 8) { a = lstart(s, p); e = lend(s, p); line1 = substr(s, a, e - a + 1); q = 1 + rnd(len); b2 = lstart(s, q); s = substr(s, 1, b2 - 1) line1 substr(s, b2) }
        else if (op == 9) { c = 1 + rnd(300); r = substr(s, p, 1); run = ""; for (i = 0; i < c; i++) run = run r; s = substr(s, 1, p - 1) run substr(s, p) }
        else if (op >= 11) { q = p; while (q <= len && substr(s, q, 1) !~ /[0-9]/) q++; if (q <= len) s = substr(s, 1, q - 1) rnd(10) substr(s, q + 1) }
        else { c = 1 + rnd(20); q = 1 + rnd(len); s = substr(s, 1, p - 1) substr(s, q, c) substr(s, p + c) }
        if (length(s) > 400000) s = substr(s, 1, 400000)
    }
    printf "%s", s > OUTF; close(OUTF)
}
function ord(c,   i) { if (!ORDINIT) { for (i = 0; i < 256; i++) ORDT[sprintf("%c", i)] = i; ORDINIT = 1 } return ORDT[c] }
function lstart(t, p) { while (p > 1 && substr(t, p - 1, 1) != "\n") p--; return p }
function lend(t, p,   l) { l = length(t); while (p < l && substr(t, p, 1) != "\n") p++; return p }
