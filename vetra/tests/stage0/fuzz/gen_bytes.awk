# gen_bytes.awk : random bytes as an octal-escape printf format (see mutate.awk). Variable: SEED. 1..3000 bytes, mixed
# printable ASCII (70%) and arbitrary bytes (30%).
BEGIN {
    srnd(SEED); n = 1 + rnd(3000)
    for (i = 0; i < n; i++) { if (rnd(10) < 7) v = 32 + rnd(95); else v = rnd(256); if (rnd(40) == 0) v = 10; printf "\\%03o", v }
}
