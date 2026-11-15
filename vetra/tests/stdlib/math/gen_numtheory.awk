# gen_numtheory.awk : units for gcd, lcm, roots, logarithms, modular arithmetic, factorial, comb, perm, primality and the bit utilities.
# Oracles: gawk -M exact integers (oracle.awk) and the coreutils factor for primality.
function pick(arr, n,    i) { return arr[1 + (nextv() % n)] }
function emit_main(    l) {
    close(cf)
    print "$fn:\"main\"() -> int64 {\n    tk_init();" > vf
    while ((getline l < cf) > 0) print l > vf
    print "    $ret tk_finish();\n}" > vf
    system("rm -f " cf)
}
function unit_numtheory(    j, k, n, a, b, line, g, r, m, e, nv, V, NV) {
    vf = out "/numtheory_table.vtra"; ef = out "/numtheory_table.expect"; cf = out "/calls.tmp"
    printf "" > cf; printf "" > ef
    hdr()
    # gcd and lcm, unsigned: the row prints gcd, lcm status and value, and whether the extended gcd identity holds for signed copies
    print "$fn:\"rowg\"(uint64 a, uint64 b) {\n    $var: uint64 o <- 777;\n    tk_str(\"G \"); tk_u64(a); tk_str(\" \"); tk_u64(b);" > vf
    print "    tk_str(\" gcd \"); tk_u64(math_gcd_u64(a, b));" > vf
    print "    o <- 777; tk_str(\" lcm \"); pru(math_lcm_u64(a, b, &o), o);" > vf
    print "    tk_nl();\n    $ret;\n}" > vf
    print "$fn:\"rowx\"(int64 a, int64 b) {\n    $var: int64 g <- 777;\n    $var: int64 x <- 0;\n    $var: int64 y <- 0;\n    $var: int64 st <- math_extended_gcd_i64(a, b, &g, &x, &y);\n    $var: int64 o <- 777;" > vf
    print "    tk_str(\"X \"); tk_i64(a); tk_str(\" \"); tk_i64(b); tk_str(\" gcd \"); tk_i64(math_gcd_i64(a, b));" > vf
    print "    tk_str(\" ext \"); tk_i64(st); tk_str(\":\"); tk_i64(g); tk_str(\" bezout \"); tk_u64(((a * x + b * y) == g) as uint64);" > vf
    print "    o <- 777; tk_str(\" lcm \"); pr(math_lcm_i64(a, b, &o), o);" > vf
    print "    tk_nl();\n    $ret;\n}" > vf
    seed(4711)
    mkedges(64, 0)
    for (j = 1; j <= ne; j++) for (k = 1; k <= ne; k++) { PA[++n] = E[j]; PB[n] = E[k] }
    for (j = 0; j < 100; j++) { PA[++n] = rnd(64, 0); PB[n] = rnd(64, 0) }
    for (j = 0; j < 100; j++) { m = pmod(rnd(64, 0), 1000000) + 1; PA[++n] = m * (pmod(rnd(64, 0), 1000000) + 1); PB[n] = m * (pmod(rnd(64, 0), 1000000) + 1) }
    for (j = 1; j <= n; j++) {
        a = PA[j]; b = PB[j]
        printf "    rowg(%s, %s);\n", lit(a), lit(b) > cf
        g = gcdv(a, b)
        if (a == 0 || b == 0) l = 0; else l = tdiv(a, g) * b
        print sprintf("G %d %d gcd %d lcm %s", a, b, g, (l < two(64)) ? "0:" l : "12002:777") > ef
    }
    delete PA; delete PB; n = 0
    mkedges(64, 1)
    for (j = 1; j <= ne; j++) for (k = 1; k <= ne; k++) { PA[++n] = E[j]; PB[n] = E[k] }
    for (j = 0; j < 100; j++) { PA[++n] = rnd(64, 1); PB[n] = rnd(64, 1) }
    for (j = 0; j < 100; j++) { m = pmod(rnd(64, 1), 100000) + 1; PA[++n] = m * wrap(rnd(64, 1), 20, 1); PB[n] = m * wrap(rnd(64, 1), 20, 1) }
    for (j = 1; j <= n; j++) {
        a = PA[j]; b = PB[j]
        printf "    rowx(%s, %s);\n", lit(a), lit(b) > cf
        g = gcdv(a, b)
        if (a == 0 || b == 0) l = 0; else l = tdiv(absv(a), g) * absv(b)
        # gcd of the signed pair is the magnitude, wrapped to int64 (only gcd(MIN, 0), gcd(0, MIN), gcd(MIN, MIN) differ)
        line = sprintf("X %d %d gcd %d", a, b, wrap(g, 64, 1))
        if (a == -9223372036854775808 || b == -9223372036854775808) line = line " ext 12002:777 bezout 0"
        else line = line sprintf(" ext 0:%d bezout 1", g)
        line = line sprintf(" lcm %s", (l <= 9223372036854775807) ? "0:" l : "12002:777")
        print line > ef
    }
    # roots and logarithms
    print "$fn:\"rowr\"(uint64 n) {\n    $var: uint64 o <- 777;\n    tk_str(\"R \"); tk_u64(n); tk_str(\" isqrt \"); tk_u64(math_isqrt_u64(n));" > vf
    print "    o <- 777; tk_str(\" exact \"); pru(math_isqrt_exact_u64(n, &o), o);" > vf
    print "    tk_str(\" icbrt \"); tk_u64(math_icbrt_u64(n));" > vf
    print "    o <- 777; tk_str(\" ilog2 \"); pru(math_ilog2_u64(n, &o), o);" > vf
    print "    o <- 777; tk_str(\" ilog10 \"); pru(math_ilog10_u64(n, &o), o);" > vf
    print "    tk_str(\" pow2 \"); tk_u64(math_is_power_of_two_u64(n) as uint64);" > vf
    print "    o <- 777; tk_str(\" npow2 \"); pru(math_next_power_of_two_u64(n, &o), o);" > vf
    print "    tk_nl();\n    $ret;\n}" > vf
    delete PA; n = 0
    for (j = 0; j <= 70; j++) PA[++n] = j
    for (j = 3; j < 64; j++) { PA[++n] = two(j); PA[++n] = two(j) - 1; PA[++n] = two(j) + 1 }
    PA[++n] = two(64) - 1; PA[++n] = two(64) - 2; PA[++n] = two(63) + 1
    for (j = 1; j <= 19; j++) { m = 1; for (k = 0; k < j; k++) m *= 10; PA[++n] = m; PA[++n] = m - 1; PA[++n] = m + 1 }
    for (j = 1; j <= 2642245; j += 99991) { PA[++n] = j * j; PA[++n] = j * j - 1; PA[++n] = j * j * j; PA[++n] = j * j * j - 1; PA[++n] = j * j * j + 1 }
    PA[++n] = 2642245 * 2642245 * 2642245; PA[++n] = 2642246 * 2642246 * 2642246 - 1; PA[++n] = 4294967295 * 4294967295; PA[++n] = 4294967296 * 4294967296 - 1
    for (j = 0; j < 100; j++) PA[++n] = rnd(64, 0)
    for (j = 0; j < 40; j++) PA[++n] = pmod(rnd(64, 0), two(pmod(rnd(64, 0), 60) + 3))
    for (j = 1; j <= n; j++) {
        a = PA[j]
        if (a >= two(64)) continue
        printf "    rowr(%s);\n", lit(a) > cf
        line = sprintf("R %d isqrt %d", a, isqrtv(a))
        line = line sprintf(" exact %s", (isqrtv(a) * isqrtv(a) == a) ? "0:" isqrtv(a) : "12008:777")
        line = line sprintf(" icbrt %d", icbrtv(a))
        if (a == 0) line = line " ilog2 12004:777 ilog10 12004:777"
        else {
            k = 0; m = a; while (m >= 2) { m = tdiv(m, 2); k++ }
            line = line sprintf(" ilog2 0:%d", k)
            k = 0; m = a; while (m >= 10) { m = tdiv(m, 10); k++ }
            line = line sprintf(" ilog10 0:%d", k)
        }
        k = 0; if (a > 0) { m = a; while (m % 2 == 0) m = tdiv(m, 2); k = (m == 1) }
        line = line sprintf(" pow2 %d", k)
        if (a <= 1) line = line " npow2 0:1"
        else if (a > two(63)) line = line " npow2 12002:777"
        else { m = 1; while (m < a) m *= 2; line = line sprintf(" npow2 0:%d", m) }
        print line > ef
    }
    # modular power and inverse
    print "$fn:\"rowm\"(uint64 b, uint64 e, uint64 m) {\n    $var: uint64 o <- 777;\n    $var: uint64 inv <- 777;\n    $var: int64 st <- 0;\n    tk_str(\"M \"); tk_u64(b); tk_str(\" \"); tk_u64(e); tk_str(\" \"); tk_u64(m);" > vf
    print "    tk_str(\" pow \"); pru(math_mod_pow_u64(b, e, m, &o), o);" > vf
    print "    tk_str(\" mulmod \"); tk_u64(math_mulmod_u64(b, e, m));" > vf
    print "    st <- math_mod_inverse_u64(b, m, &inv); tk_str(\" inv \"); pru(st, inv);" > vf
    print "    tk_nl();\n    $ret;\n}" > vf
    delete PA; delete PB; delete PC; n = 0
    PA[++n] = 4; PB[n] = 13; PC[n] = 497
    PA[++n] = 3; PB[n] = 9; PC[n] = 11
    PA[++n] = 0; PB[n] = 0; PC[n] = 5
    PA[++n] = 5; PB[n] = 0; PC[n] = 1
    PA[++n] = 5; PB[n] = 3; PC[n] = 0
    PA[++n] = 2; PB[n] = 10; PC[n] = 1000
    PA[++n] = two(64) - 1; PB[n] = two(64) - 1; PC[n] = two(64) - 1
    PA[++n] = two(64) - 1; PB[n] = two(64) - 2; PC[n] = two(64) - 59
    PA[++n] = two(63); PB[n] = 12345; PC[n] = two(63) + 29
    for (j = 0; j < 120; j++) { PA[++n] = rnd(64, 0); PB[n] = rnd(64, 0); PC[n] = rnd(64, 0) + 1 }
    for (j = 0; j < 60; j++) { PA[++n] = pmod(rnd(64, 0), 100000); PB[n] = pmod(rnd(64, 0), 100000); PC[n] = pmod(rnd(64, 0), 100000) + 1 }
    for (j = 1; j <= n; j++) {
        a = PA[j]; e = PB[j]; m = PC[j]
        if (m >= two(64)) m = two(64) - 1
        printf "    rowm(%s, %s, %s);\n", lit(a), lit(e), lit(m) > cf
        if (m == 0) { line = sprintf("M %d %d %d pow 12004:777 mulmod %d inv 12004:777", a, e, m, (a * e) % two(64)); print line > ef; continue }
        line = sprintf("M %d %d %d pow 0:%d mulmod %d", a, e, m, powmodv(a, e, m), (a * e) % m)
        # the inverse: found by the extended Euclidean algorithm over exact integers, recursive form (a different shape from the code under test)
        g = gcdv(a % m, m)
        if (m == 1) line = line " inv 0:0"
        else if (g != 1) line = line " inv 12010:777"
        else { line = line sprintf(" inv 0:%d", invv(a % m, m)) }
        print line > ef
    }
    emit_main()
}
function egcd(a, b,    r) { if (b == 0) { EG_X = 1; EG_Y = 0; return a } r = egcd(b, a % b); t = EG_X; EG_X = EG_Y; EG_Y = t - tdiv(a, b) * EG_Y; return r }
function invv(a, m,    g) { g = egcd(a, m); return pmod(EG_X, m) }
function unit_counting(    j, k, n, line, v, NS, KS, nn, kk, lim) {
    vf = out "/counting_table.vtra"; ef = out "/counting_table.expect"; cf = out "/calls.tmp"
    printf "" > cf; printf "" > ef
    hdr()
    print "$buf[uint8:64] cbuf;" > vf
    print "$fn:\"prx\"(int64 st, Math128 v) {\n    tk_i64(st);\n    $if (st == 0) {\n        tk_str(\":\");\n        tk_bytes(cbuf[0:math128_to_decimal(v, cbuf[0:64])]);\n    }\n    $ret;\n}" > vf
    print "$fn:\"rowf\"(uint64 n) {\n    $var: Math128 v;\n    $var: uint64 o <- 0;\n    $var: int64 st <- 0;\n    tk_str(\"F \"); tk_u64(n);" > vf
    print "    st <- math_factorial_u128(n, &v); tk_str(\" f128 \"); prx(st, v);" > vf
    print "    st <- math_factorial_u64(n, &o); tk_str(\" f64 \"); tk_i64(st); $if (st == 0) { tk_str(\":\"); tk_u64(o); }" > vf
    print "    tk_nl();\n    $ret;\n}" > vf
    print "$fn:\"rowc\"(uint64 n, uint64 k) {\n    $var: Math128 v;\n    tk_str(\"C \"); tk_u64(n); tk_str(\" \"); tk_u64(k);" > vf
    print "    tk_str(\" comb \"); prx(math_comb_u128(n, k, &v), v);" > vf
    print "    tk_str(\" perm \"); prx(math_perm_u128(n, k, &v), v);" > vf
    print "    tk_nl();\n    $ret;\n}" > vf
    for (j = 0; j <= 40; j++) {
        printf "    rowf(%d);\n", j > cf
        v = factv(j)
        line = sprintf("F %d f128 %s f64 %s", j, (v < two(128)) ? "0:" v : "12002", (j <= 20) ? "0:" v : "12002")
        print line > ef
    }
    nn = split("0 1 2 3 5 10 20 30 34 35 40 52 64 66 67 68 100 128 129 130 133 200 1000 100000", NS, " ")
    kk = split("0 1 2 3 4 5 6 10 17 20 33 52 60 64 65 66 67 68 100 128 131 1000", KS, " ")
    for (j = 1; j <= nn; j++) for (k = 1; k <= kk; k++) {
        a = NS[j] + 0; b = KS[k] + 0
        # exact values above 2^200 are out of reach of the loops below; the oracle computes comb through the symmetric half and perm directly
        if (b > 200 && a - b > 200 && a > 200) { }
        v = combv(a, (b <= a && a - b < b) ? a - b : b)
        if (b > a) v = 0
        w = (b > a) ? 0 : permv(a, b)
        printf "    rowc(%d, %d);\n", a, b > cf
        print sprintf("C %d %d comb %s perm %s", a, b, (v < two(128)) ? "0:" v : "12002", (w < two(128)) ? "0:" w : "12002") > ef
    }
    emit_main()
}
function unit_primes(    j, n, cmd, line, v, f, cnt, K, nk) {
    vf = out "/prime_table.vtra"; ef = out "/prime_table.expect"; cf = out "/calls.tmp"
    printf "" > cf; printf "" > ef
    hdr()
    print "$fn:\"rowp\"(uint64 n) {\n    tk_str(\"P \"); tk_u64(n); tk_str(\" \"); tk_u64(math_is_prime_u64(n) as uint64); tk_nl();\n    $ret;\n}" > vf
    n = 0
    for (j = 0; j <= 300; j++) PA[++n] = j
    nk = split("3215031751 2152302898747 3474749660383 341550071728321 3825123056546413051 2305843009213693951 9223372036854775783 18446744073709551557 18446744073709551615 4294967291 4294967297 18446744030759878681 561 1105 1729 2465 6601 8911 4759123141 1122004669633 3317044064679887385961981", K, " ")
    for (j = 1; j <= nk; j++) if (K[j] + 0 < two(64)) PA[++n] = K[j] + 0
    for (j = 0; j < 150; j++) PA[++n] = rnd(64, 0) + 0
    for (j = 0; j < 60; j++) PA[++n] = pmod(rnd(64, 0), two(40)) + 0
    for (j = 0; j < 40; j++) PA[++n] = (pmod(rnd(64, 0), two(30)) * 2 + 1) * (pmod(rnd(64, 0), two(30)) * 2 + 1)
    for (j = 1; j <= n; j++) {
        v = PA[j]
        if (v >= two(64)) continue
        printf "    rowp(%s);\n", lit(v) > cf
        if (v < 2) { print sprintf("P %d 0", v) > ef; continue }
        cmd = sprintf("factor %d", v); cmd | getline line; close(cmd)
        cnt = split(line, f, " ")
        print sprintf("P %d %d", v, (cnt == 2) ? 1 : 0) > ef
    }
    emit_main()
}
function unit_bits(    ti, TS, S, w, f, j, k, n, a, b, line, T, V, nv) {
    vf = out "/bitutil_table.vtra"; ef = out "/bitutil_table.expect"; cf = out "/calls.tmp"
    printf "" > cf; printf "" > ef
    hdr()
    nt = split("u8:8 u16:16 u32:32 u64:64", TS, " ")
    seed(99)
    for (ti = 1; ti <= nt; ti++) {
        split(TS[ti], f, ":"); S = f[1]; w = f[2] + 0; T = "uint" w
        printf "$fn:\"row_%s\"(%s x, uint64 r) {\n", S, T > vf
        printf "    tk_str(\"%s \"); tk_u64(x as uint64); tk_str(\" \"); tk_u64(r);\n", S > vf
        printf "    tk_str(\" pop \"); tk_u64(math_popcount_%s(x) as uint64); tk_str(\" lz \"); tk_u64(math_leading_zeros_%s(x) as uint64); tk_str(\" tz \"); tk_u64(math_trailing_zeros_%s(x) as uint64);\n", S, S, S > vf
        printf "    tk_str(\" rotl \"); tk_u64(math_rotate_left_%s(x, r) as uint64); tk_str(\" rotr \"); tk_u64(math_rotate_right_%s(x, r) as uint64);\n", S, S > vf
        printf "    tk_str(\" bswap \"); tk_u64(math_byte_swap_%s(x) as uint64); tk_str(\" brev \"); tk_u64(math_bit_reverse_%s(x) as uint64);\n", S, S > vf
        printf "    tk_str(\" par \"); tk_u64(math_parity_%s(x)); tk_str(\" gray \"); tk_u64(math_gray_encode_%s(x) as uint64); tk_str(\" ungray \"); tk_u64(math_gray_decode_%s(x) as uint64);\n", S, S, S > vf
        printf "    tk_nl();\n    $ret;\n}\n" > vf
        nv = 0; delete V
        V[++nv] = 0; V[++nv] = 1; V[++nv] = 2; V[++nv] = 3; V[++nv] = 0x55 % two(w); V[++nv] = two(w) - 1; V[++nv] = two(w - 1); V[++nv] = two(w - 1) - 1; V[++nv] = two(w - 1) + 1
        for (j = 0; j < 40; j++) V[++nv] = pmod(nextv(), two(w))
        for (j = 1; j <= nv; j++) {
            a = V[j]
            n = (j * 7) % 80
            printf "    row_%s(%s, %d);\n", S, lit(a), n > cf
            line = sprintf("%s %d %d pop %d", S, a, n, popv(a, w))
            k = 0; b = a; if (a == 0) k = w; else { k = 0; while (bitv(a, w - 1 - k) == 0) k++ }
            line = line sprintf(" lz %d", k)
            if (a == 0) k = w; else { k = 0; while (bitv(a, k) == 0) k++ }
            line = line sprintf(" tz %d", k)
            line = line sprintf(" rotl %d rotr %d", rotlv(a, n, w), rotlv(a, w - (n % w), w) % two(w))
            line = line sprintf(" bswap %d brev %d par %d gray %d ungray %d", bswapv(a, w), revv(a, w), popv(a, w) % 2, grayv(a), ungrayv(a, w))
            print line > ef
        }
    }
    emit_main()
}
function ungrayv(g, w,    r, i) { r = g; for (i = 1; i < w; i *= 2) r = xorv(r, tdiv(r, two(i))); return r }
