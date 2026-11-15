# gen/slices.awk : writes the generated cases of the slices category (see slices.sh). Variable: out (the directory).
# ucmp(a, b): compares two non-negative decimal integers of any length as strings: -1, 0, 1 (the 64-bit unsigned order without floating point).
function ucmp(a, b) {
    if (length(a) != length(b)) return length(a) < length(b) ? -1 : 1
    a = "s" a; b = "s" b
    return a < b ? -1 : (a > b ? 1 : 0)
}
function put(name, text) { f = out "/generated_" name ".vtra"; printf "%s", text > f; close(f) }
function expect(name, o, rc, err) {
    f = out "/generated_" name ".out"; printf "%s", o > f; close(f)
    if (rc != 0) {
        f = out "/generated_" name ".rc"; printf "%d\n", rc > f; close(f)
        f = out "/generated_" name ".err"; printf "vetra: runtime trap (bounds)\n" > f; close(f)
    }
}
function fillv(kind, i) { return (i * 37 + 11) % MOD[kind] - OFF[kind] }
BEGIN {
    help = ENVIRON["HELPER"]
    # ---- bound_grid: int32 array of 7 elements with v(i) = i * i + 1
    ng = split("0 1 3 6 7 8 2147483648 4294967296 9223372036854775808 18446744073709551615", G, " ")
    nb = split("array slice buffer", BASES, " ")
    for (bi = 1; bi <= nb; bi++) for (x = 1; x <= ng; x++) for (y = 1; y <= ng; y++) {
        lo = G[x]; hi = G[y]; base = BASES[bi]
        name = "bound_grid_" base "_" lo "_" hi
        txt = help "\n"
        if (base == "buffer") txt = txt "$buf[int32:7] b;\n"
        txt = txt "$fn:\"main\"() -> int64 {\n    $var: Arr[int32:7] a;\n    $var: int64 i <- 0;\n"
        if (base == "buffer") txt = txt "    $while (i < 7) { b[i] <- (i * i + 1) as int32; i <- i + 1; }\n"
        else txt = txt "    $while (i < 7) { a[i] <- (i * i + 1) as int32; i <- i + 1; }\n"
        if (base == "slice") txt = txt "    $var: &[int32] v <- a[0:7];\n"
        bx = (base == "array" ? "a" : (base == "slice" ? "v" : "b"))
        txt = txt "    $var: uint64 lo <- " lo ";\n    $var: uint64 hi <- " hi ";\n    put_i64(1); put_nl();\n"
        txt = txt "    $var: &[int32] s <- " bx "[lo:hi];\n"
        txt = txt "    put_i64(s.len as int64); put_nl();\n    put_i64((s.ptr as int64) - (" bx ".ptr as int64)); put_nl();\n"
        txt = txt "    $var: int64 t <- 0;\n    i <- 0;\n    $while (i < s.len) { t <- t + s[i]; i <- i + 1; }\n    put_i64(t); put_nl();\n    $ret 0;\n}\n"
        put(name, txt)
        ok = (ucmp(hi, "7") <= 0 && ucmp(lo, hi) <= 0)
        if (ok) { t = 0; for (i = lo; i < hi; i++) t += i * i + 1; expect(name, "1\n" (hi - lo) "\n" lo * 4 "\n" t "\n", 0, "") }
        else expect(name, "1\n", 1, "")
    }
    # ---- kind_grid: every element kind, array of 7, v(i) = (i * 37 + 11) % M - H cast to the kind
    nk = split("uint8 int8 uint16 int16 uint32 int32 int64 uint64", K, " ")
    split("1 1 2 2 4 4 8 8", SZ, " ")
    split("251 251 65521 65521 1000003 1000003 1000003 1000003", M, " ")
    split("0 125 0 32760 0 500001 500001 0", H, " ")
    for (k = 1; k <= nk; k++) { MOD[K[k]] = M[k]; OFF[K[k]] = H[k] }
    nq = split("0 2 5 7 8", Q, " ")
    for (k = 1; k <= nk; k++) for (x = 1; x <= nq; x++) for (y = 1; y <= nq; y++) {
        kind = K[k]; lo = Q[x]; hi = Q[y]
        name = "kind_grid_" kind "_" lo "_" hi
        txt = help "\n$fn:\"main\"() -> int64 {\n    $var: Arr[" kind ":7] a;\n    $var: int64 i <- 0;\n"
        txt = txt "    $while (i < 7) { a[i] <- ((i * 37 + 11) % " M[k] " - " H[k] ") as " kind "; i <- i + 1; }\n"
        txt = txt "    $var: int64 lo <- " lo ";\n    $var: int64 hi <- " hi ";\n"
        txt = txt "    $var: &[" kind "] s <- a[lo:hi];\n    put_i64(s.len as int64); put_nl();\n"
        txt = txt "    $var: int64 t <- 0;\n    i <- 0;\n    $while (i < s.len) { t <- t + (s[i] as int64); i <- i + 1; }\n    put_i64(t); put_nl();\n"
        txt = txt "    put_i64((s.ptr as int64) - (a.ptr as int64)); put_nl();\n    $ret 0;\n}\n"
        put(name, txt)
        if (hi <= 7 && lo <= hi) {
            t = 0; for (i = lo; i < hi; i++) t += fillv(kind, i)
            expect(name, (hi - lo) "\n" t "\n" lo * SZ[k] "\n", 0, "")
        } else expect(name, "", 1, "")
    }
    # ---- chain_grid: a[A:B][C:D] on an int32 array of 9, v(i) = i * i + 1
    na = split("0 2 9", CA, " "); nbb = split("2 5 9 10", CB, " "); nc = split("0 1 3 7", CC, " "); nd = split("0 1 3 4 7", CD, " ")
    for (p = 1; p <= na; p++) for (q = 1; q <= nbb; q++) for (r = 1; r <= nc; r++) for (s = 1; s <= nd; s++) {
        A = CA[p]; B = CB[q]; C = CC[r]; D = CD[s]
        name = "chain_grid_" A "_" B "_" C "_" D
        txt = help "\n$fn:\"main\"() -> int64 {\n    $var: Arr[int32:9] a;\n    $var: int64 i <- 0;\n"
        txt = txt "    $while (i < 9) { a[i] <- (i * i + 1) as int32; i <- i + 1; }\n"
        txt = txt "    $var: uint64 a0 <- " A ";\n    $var: uint64 b0 <- " B ";\n    $var: uint64 c0 <- " C ";\n    $var: uint64 d0 <- " D ";\n"
        txt = txt "    $var: &[int32] s <- a[a0:b0];\n    put_i64(1); put_nl();\n    $var: &[int32] t <- s[c0:d0];\n    put_i64(2); put_nl();\n"
        txt = txt "    put_i64(t.len as int64); put_nl();\n    put_i64((t.ptr as int64) - (a.ptr as int64)); put_nl();\n"
        txt = txt "    $var: int64 sum <- 0;\n    i <- 0;\n    $while (i < t.len) { sum <- sum + t[i]; i <- i + 1; }\n    put_i64(sum); put_nl();\n    $ret 0;\n}\n"
        put(name, txt)
        if (!(A <= B && B <= 9)) expect(name, "", 1, "")
        else if (!(C <= D && D <= B - A)) expect(name, "1\n", 1, "")
        else { sum = 0; for (i = A + C; i < A + D; i++) sum += i * i + 1; expect(name, "1\n2\n" (D - C) "\n" (A + C) * 4 "\n" sum "\n", 0, "") }
    }
    # ---- straddle: m scalars, slice A, scalar, slice B, two scalars; the slot of A's pointer is m + 1
    for (m = 0; m <= 9; m++) {
        name = "straddle_" m "_scalars_before_the_first_slice"
        params = ""; call = ""; expr = ""; want = 0; w = 0
        for (j = 1; j <= m; j++) {
            params = params "int64 p" j ", "; v = 2 * j + 1; call = call v ", "; w++
            expr = expr (expr == "" ? "" : " + ") "p" j " * " (3 * w + 1); want += v * (3 * w + 1)
        }
        w++; ca = 3 * w + 1; w++; cq = 3 * w + 1; w++; cb = 3 * w + 1; w++; cr0 = 3 * w + 1; w++; cr1 = 3 * w + 1
        # A = a[1:5] (length 4, A[2] = value of a[3]); B = b[0:3] (length 3, B[1] = value of b[1])
        va = 3 * 3 + 5; vb = 7 * 1 + 2
        fexpr = (expr == "" ? "" : expr " + ") "sa.len * " ca " + sa[2] * " (ca + 1) " + q * " cq " + sb.len * " cb " + sb[1] * " (cb + 1) " + r0 * " cr0 " + r1 * " cr1
        want += 4 * ca + va * (ca + 1) + 11 * cq + 3 * cb + vb * (cb + 1) + 13 * cr0 + 17 * cr1
        txt = help "\n$fn:\"f\"(" params "&[int32] sa, int64 q, &[int32] sb, int64 r0, int64 r1) -> int64 {\n    $ret " fexpr ";\n}\n"
        txt = txt "$fn:\"main\"() -> int64 {\n    $var: Arr[int32:6] a;\n    $var: Arr[int32:6] b;\n    $var: int64 i <- 0;\n"
        txt = txt "    $while (i < 6) { a[i] <- (i * 3 + 5) as int32; b[i] <- (i * 7 + 2) as int32; i <- i + 1; }\n"
        txt = txt "    put_i64(f(" call "a[1:5], 11, b[0:3], 13, 17)); put_nl();\n    $ret 0;\n}\n"
        put(name, txt); expect(name, want "\n", 0, "")
    }
    # ---- many_params: 255 parameters
    for (variant = 1; variant <= 3; variant++) {
        name = "many_params_" (variant == 1 ? "every_other_one_a_slice" : (variant == 2 ? "all_slices" : "scalars_then_slices"))
        params = ""; call = ""; expr = ""; want = 0; decl = ""
        for (i = 1; i <= 255; i++) {
            isslice = (variant == 1 ? (i % 2 == 1) : (variant == 2 ? 1 : (i > 250)))
            if (i > 1) { params = params ", "; call = call ", " }
            c = i % 13 + 1
            if (isslice) {
                len = i % 5 + 1; first = i % 31
                params = params "&[int32] p" i
                decl = decl "    $var: Arr[int32:8] a" i ";\n    a" i "[0] <- " first ";\n"
                call = call "a" i "[0:" len "]"
                expr = expr (expr == "" ? "" : " + ") "p" i ".len * " c " + p" i "[0] * " (c + 1)
                want += len * c + first * (c + 1)
            } else {
                params = params "int64 p" i
                v = i * 3 % 97
                call = call v
                expr = expr (expr == "" ? "" : " + ") "p" i " * " c
                want += v * c
            }
        }
        txt = help "\n$fn:\"f\"(" params ") -> int64 {\n    $ret " expr ";\n}\n$fn:\"main\"() -> int64 {\n" decl "    put_i64(f(" call ")); put_nl();\n    $ret 0;\n}\n"
        put(name, txt); expect(name, want "\n", 0, "")
    }
    # ---- deep_chain: a buffer view sliced d times by [1:]; the element at index d holds 9
    nd2 = split("10 100 1000 10000", DD, " ")
    for (x = 1; x <= nd2; x++) {
        d = DD[x]; name = "deep_chain_" d "_times"
        txt = "$buf[uint8:" d + 5 "] b;\n$fn:\"main\"() -> int64 {\n    b[" d "] <- 9;\n    $var: &[uint8] s <- b"
        for (i = 0; i < d; i++) txt = txt "[1:]"
        txt = txt ";\n    $ret s.len * 10 + s[0];\n}\n"
        put(name, txt); expect(name, "", 0, "")
        f = out "/generated_" name ".rc"; printf "59\n" > f; close(f)
    }
    # ---- string_matrix: str == and != over strings with embedded NUL bytes (bytes as hexadecimal escapes)
    ns = split("|61|6162|610062|6100|00|0000|610063|616263|616200|0061", S, "|")
    # split on a leading empty field: S[1] is the empty string
    for (x = 1; x <= ns; x++) {
        name = "string_matrix_row_" x
        txt = help "\n$fn:\"main\"() -> int64 {\n"
        for (y = 1; y <= ns; y++) txt = txt "    $var: str s" y " <- " lit(S[y]) ";\n"
        for (y = 1; y <= ns; y++) txt = txt "    put_i64(s" x " == s" y "); put_nl();\n"
        for (y = 1; y <= ns; y++) txt = txt "    put_i64(s" x " != s" y "); put_nl();\n"
        txt = txt "    $ret 0;\n}\n"
        put(name, txt)
        o = ""
        for (y = 1; y <= ns; y++) o = o (("s" S[x]) == ("s" S[y]) ? "1" : "0") "\n"
        for (y = 1; y <= ns; y++) o = o (("s" S[x]) == ("s" S[y]) ? "0" : "1") "\n"
        expect(name, o, 0, "")
    }
}
function lit(hex,    i, r) {
    r = "\""
    for (i = 1; i <= length(hex); i += 2) r = r "\\x" substr(hex, i, 2)
    return r "\""
}
