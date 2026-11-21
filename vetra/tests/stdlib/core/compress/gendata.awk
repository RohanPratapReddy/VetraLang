# gendata.awk -v kind=C -v n=N : writes the N bytes of the generator C to standard output (the independent oracle of ck_gen in ckit.vtra).
# kinds: z zeros, a byte 61, s (i*7+3) mod 256, r random (x = x * 1664525 + 1013904223 mod 2^32 from 12345, high byte), t words, m 200 random + 300 zeros, w and v repeated random blocks.
function lcg() { x = (x * 1664525 + 1013904223) % 4294967296; return x }
BEGIN {
    x = 12345
    if (kind == "z") { for (i = 0; i < n; i++) printf "%c", 0 }
    else if (kind == "a") { for (i = 0; i < n; i++) printf "%c", 97 }
    else if (kind == "s") { for (i = 0; i < n; i++) printf "%c", (i * 7 + 3) % 256 }
    else if (kind == "r") { for (i = 0; i < n; i++) printf "%c", int(lcg() / 16777216) }
    else if (kind == "t") {
        split("the quick brown fox jumps over lazy dog compress library stream block", W, " ")
        i = 0
        while (i < n) {
            v = lcg(); wd = W[int(v / 16777216) % 12 + 1]
            for (k = 1; k <= length(wd) && i < n; k++) { printf "%s", substr(wd, k, 1); i++ }
            if (i < n) { if (int(v / 1048576) % 16 == 0) printf "\n"; else printf " "; i++ }
        }
    }
    else if (kind == "m") {
        for (i = 0; i < n; i++) { if (i % 500 < 200) printf "%c", int(lcg() / 16777216); else printf "%c", 0 }
    }
    else {
        blk = (kind == "v") ? 65536 : 32768
        for (i = 0; i < n && i < blk; i++) { b[i] = int(lcg() / 16777216); printf "%c", b[i] }
        for (; i < n; i++) printf "%c", b[i % blk]
    }
}
