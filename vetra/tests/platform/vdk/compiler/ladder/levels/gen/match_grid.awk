# gen/match_grid.awk : the grids of the category match_statements. Every program is written here together with its expected exit status, which is computed
# here by awk from the weights written into the program; no compiler is involved. Weights: arm i of an enum of at most 8 variants adds the power of two 2^i;
# larger enums use distinct small weights ((37 i + 11) mod 251 + 1). Every arm returns weight * 3 + payload; main sums the results of every variant
# multiplied by ((index mod 7) + 1) and the status is that sum modulo 256.
# Output files (into the directory OUT): grid_*.vtra and grid_*.rc.
function weight(n, i) { return (n <= 8) ? 2 ^ i : (37 * i + 11) % 251 + 1 }
function pay(i) { return i % 5 }
function mult(i) { return (i % 7) + 1 }
function expect_value(n, i, covered) { return covered[i] ? weight(n, i) * 3 + pay(i) : WILD * 3 }
function perm_next(a, n,    i, j, t) {     # next lexicographic permutation of a[1..n]; 0 when a was the last
    i = n - 1
    while (i >= 1 && a[i] > a[i + 1]) i--
    if (i < 1) return 0
    j = n
    while (a[j] < a[i]) j--
    t = a[i]; a[i] = a[j]; a[j] = t
    j = i + 1; t = n
    while (j < t) { x = a[j]; a[j] = a[t]; a[t] = x; j++; t-- }
    return 1
}
# writes one enum program: order[1..m] are the variants whose arms are written in this order; wild is 1 when a wildcard arm closes the match
function enum_program(name, n, order, m, wild,    i, src, sum, covered, v, t) {
    for (i = 0; i < n; i++) covered[i] = 0
    for (i = 1; i <= m; i++) covered[order[i]] = 1
    src = "$enum: E { "
    for (i = 0; i < n; i++) src = src (i ? ", " : "") "V" i "(int64)"
    src = src " }\n$fn:\"w\"(E e) -> int64 {\n    $match: e {\n"
    for (i = 1; i <= m; i++) src = src "        E::V" order[i] "(p) => { $ret " weight(n, order[i]) * 3 " + p; },\n"
    if (wild) src = src "        _ => { $ret " WILD * 3 "; },\n"
    src = src "    }\n    $ret 0;\n}\n"
    sum = 0
    if (n <= 3) {
        src = src "$fn:\"main\"() -> int64 {\n    $var: int64 s <- 0;\n"
        for (i = 0; i < n; i++) src = src "    s <- s + w(E::V" i "(" pay(i) ")) * " mult(i) ";\n"
        src = src "    $ret s;\n}\n"
    } else {
        src = src "$fn:\"main\"() -> int64 {\n    $var: Arr[E:" n "] a <- [ "
        for (i = 0; i < n; i++) src = src (i ? ", " : "") "E::V" i "(" pay(i) ")"
        src = src " ];\n    $var: int64 s <- 0;\n    $var: int64 i <- 0;\n    $while (i < " n ") {\n        s <- s + w(a[i]) * ((i % 7) + 1);\n        i <- i + 1;\n    }\n    $ret s;\n}\n"
    }
    for (i = 0; i < n; i++) sum += expect_value(n, i, covered) * mult(i)
    printf "%s", src > (OUT "/" name ".vtra")
    printf "%d\n", sum % 256 > (OUT "/" name ".rc")
}
# integer matches: literal arms (distinct values, each with its weight) and a wildcard; main sums f(v) * (j + 1) over the probe values
function int_program(name, ty, lits, nl, probes, np,    i, src, sum, k, hit) {
    src = "$fn:\"f\"(" ty " n) -> int64 {\n    $match: n {\n"
    for (i = 1; i <= nl; i++) src = src "        " lits[i] " => { $ret " (i * 3) "; },\n"
    src = src "        _ => { $ret 200; },\n    }\n    $ret 0;\n}\n$fn:\"main\"() -> int64 {\n    $var: int64 s <- 0;\n"
    sum = 0
    for (k = 1; k <= np; k++) {
        hit = 200
        for (i = 1; i <= nl; i++) if (lits[i] == probes[k]) hit = i * 3
        src = src "    s <- s + f(" probes[k] ") * " k ";\n"
        sum += hit * k
    }
    src = src "    $ret s;\n}\n"
    printf "%s", src > (OUT "/" name ".vtra")
    printf "%d\n", sum % 256 > (OUT "/" name ".rc")
}
BEGIN {
    if (OUT == "") { print "match_grid: OUT is not set" > "/dev/stderr"; exit 1 }
    WILD = 5
    # ---- one, two and three variants: every order of the arms, with and without a wildcard that closes the match
    for (n = 1; n <= 3; n++) {
        for (i = 1; i <= n; i++) P[i] = i - 1
        do {
            tag = ""; for (i = 1; i <= n; i++) tag = tag P[i]
            for (i = 1; i <= n; i++) O[i] = P[i]
            enum_program("grid_enum_" n "_variants_order_" tag, n, O, n, 0)
            for (m = 0; m < n; m++) {
                enum_program("grid_enum_" n "_variants_order_" tag "_wild_after_" m, n, O, m, 1)
            }
        } while (perm_next(P, n))
    }
    # ---- sixteen variants: forward, reverse, rotated, even then odd, and each with a wildcard after the first eight arms
    for (i = 1; i <= 16; i++) O[i] = i - 1;                       enum_program("grid_enum_one_six_variants_forward", 16, O, 16, 0); enum_program("grid_enum_one_six_variants_forward_wild", 16, O, 8, 1)
    for (i = 1; i <= 16; i++) O[i] = 16 - i;                      enum_program("grid_enum_one_six_variants_reverse", 16, O, 16, 0); enum_program("grid_enum_one_six_variants_reverse_wild", 16, O, 8, 1)
    for (i = 1; i <= 16; i++) O[i] = (i - 1 + 5) % 16;            enum_program("grid_enum_one_six_variants_rotated", 16, O, 16, 0); enum_program("grid_enum_one_six_variants_rotated_wild", 16, O, 8, 1)
    for (i = 1; i <= 16; i++) O[i] = (i <= 8) ? 2 * (i - 1) : 2 * (i - 9) + 1
    enum_program("grid_enum_one_six_variants_even_then_odd", 16, O, 16, 0); enum_program("grid_enum_one_six_variants_even_then_odd_wild", 16, O, 8, 1)
    # ---- the largest enum: 255 variants, every arm binding, forward, reverse, and a wildcard after the first hundred arms
    for (i = 1; i <= 255; i++) O[i] = i - 1;                      enum_program("grid_enum_two_five_five_variants_forward", 255, O, 255, 0); enum_program("grid_enum_two_five_five_variants_forward_wild", 255, O, 100, 1)
    for (i = 1; i <= 255; i++) O[i] = 255 - i;                    enum_program("grid_enum_two_five_five_variants_reverse", 255, O, 255, 0)
    # ---- integer matches: the literal set of each type holds its limits; the probe values hit, miss and straddle the limits
    L[1] = "0"; L[2] = "1"; L[3] = "-1"; L[4] = "127"; L[5] = "-128"
    Q[1] = "0"; Q[2] = "1"; Q[3] = "-1"; Q[4] = "127"; Q[5] = "-128"; Q[6] = "2"; Q[7] = "100"
    int_program("grid_int8_limits", "int8", L, 5, Q, 7)
    L[1] = "0"; L[2] = "255"; L[3] = "128"; L[4] = "1"
    Q[1] = "0"; Q[2] = "255"; Q[3] = "128"; Q[4] = "1"; Q[5] = "127"; Q[6] = "254"
    int_program("grid_uint8_limits", "uint8", L, 4, Q, 6)
    L[1] = "32767"; L[2] = "-32768"; L[3] = "0"; L[4] = "256"
    Q[1] = "32767"; Q[2] = "-32768"; Q[3] = "0"; Q[4] = "256"; Q[5] = "255"; Q[6] = "-1"
    int_program("grid_int16_limits", "int16", L, 4, Q, 6)
    L[1] = "2147483647"; L[2] = "-2147483648"; L[3] = "65536"; L[4] = "-1"
    Q[1] = "2147483647"; Q[2] = "-2147483648"; Q[3] = "65536"; Q[4] = "-1"; Q[5] = "65535"; Q[6] = "2147483646"
    int_program("grid_int32_limits", "int32", L, 4, Q, 6)
    L[1] = "4294967295"; L[2] = "4294967296"; L[3] = "0"
    Q[1] = "4294967295"; Q[2] = "4294967296"; Q[3] = "0"; Q[4] = "4294967294"; Q[5] = "1"
    int_program("grid_int64_beyond_thirty_two_bits", "int64", L, 3, Q, 5)
    L[1] = "4294967295"; L[2] = "2147483648"; L[3] = "2147483647"
    Q[1] = "4294967295"; Q[2] = "2147483648"; Q[3] = "2147483647"; Q[4] = "4294967294"; Q[5] = "0"
    int_program("grid_uint32_limits", "uint32", L, 3, Q, 5)
    nl = 16
    for (i = 1; i <= nl; i++) L[i] = (i * 7919) % 1000
    np = 0
    for (i = 1; i <= nl; i++) { np++; Q[np] = L[i] }
    for (i = 1; i <= 8; i++) { np++; Q[np] = (i * 31 + 1000) % 997 }
    int_program("grid_int64_sixteen_literals", "int64", L, nl, Q, np)
    # ---- bool matches: both literals in both orders, one literal with a wildcard
    n_ = split("true false|false true", ORD, "|")
    for (b = 1; b <= 2; b++) {
        split(ORD[b], BO, " ")
        src = "$fn:\"f\"(bool b) -> int64 {\n    $match: b {\n        " BO[1] " => { $ret 3; },\n        " BO[2] " => { $ret 6; },\n    }\n    $ret 0;\n}\n"
        src = src "$fn:\"main\"() -> int64 { $ret f(true) * 10 + f(false) * 20; }\n"
        printf "%s", src > (OUT "/grid_bool_both_" BO[1] "_first.vtra")
        printf "%d\n", (BO[1] == "true" ? 3 : 6) * 10 + (BO[1] == "true" ? 6 : 3) * 20 > (OUT "/grid_bool_both_" BO[1] "_first.rc")
    }
    src = "$fn:\"f\"(bool b) -> int64 {\n    $match: b {\n        true => { $ret 3; },\n        _ => { $ret 9; },\n    }\n    $ret 0;\n}\n$fn:\"main\"() -> int64 { $ret f(true) * 10 + f(false) * 20; }\n"
    printf "%s", src > (OUT "/grid_bool_true_and_wildcard.vtra"); printf "%d\n", 3 * 10 + 9 * 20 > (OUT "/grid_bool_true_and_wildcard.rc")
}
