# enumerations.awk : writes the width and boundary grid of the category enumerations (language level 1c, feature enumerations). Each case declares one enum
# and returns  $sizeof(E) * 16 + 1  when the variants read back as the discriminants that were written (compared as int64) and 0 otherwise; the expected
# exit status (NAME.rc) is computed here from the rule OC-17 (the smallest unsigned type that holds the largest value when no discriminant is negative,
# the smallest signed type that holds all of them otherwise; an explicit type is taken as it is), written independently of the compiler.
# Variables: OUT (directory).
function under(min, max) {
    if (min < 0) return (min >= -128 && max <= 127) ? 1 : (min >= -32768 && max <= 32767) ? 2 : (min >= -2147483648 && max <= 2147483647) ? 4 : 8
    return (max <= 255) ? 1 : (max <= 65535) ? 2 : (max <= 4294967295) ? 4 : 8
}
function tsize(t) { return (t == "int8" || t == "uint8") ? 1 : (t == "int16" || t == "uint16") ? 2 : (t == "int32" || t == "uint32") ? 4 : 8 }
function emit(name, src, rc,   f) {
    f = OUT "/" name ".vtra"; printf "%s", src > f; close(f)
    f = OUT "/" name ".rc"; if (rc % 256 != 0) printf "%d\n", rc % 256 > f; else system("rm -f " f); close(f)
    COUNT++
}
BEGIN {
    n = split("1 127 128 255 256 32767 32768 65535 65536 2147483647 2147483648 4294967295 4294967296 -1 -127 -128 -129 -32768 -32769 -2147483648 -2147483649", BV, " ")
    for (i = 1; i <= n; i++) {
        v = BV[i]; mn = (v < 0) ? v : 0; mx = (v < 0) ? 0 : v
        name = "grid_implicit_width_value_" (v < 0 ? "minus_" (-v) : v)
        src = "$enum: E { Z <- 0, V <- " v " }\n$fn:\"main\"() -> int64 {\n    $var: E e <- E::V;\n    $if ((e as int64) == " v " && (E::Z as int64) == 0) {\n        $ret $sizeof(E) as int64 * 16 + 1;\n    }\n    $ret 0;\n}\n"
        emit(name, src, under(mn, mx) * 16 + 1)
    }
    m = split("int8:-128:127 int16:-32768:32767 int32:-2147483648:2147483647 uint8:0:255 uint16:0:65535 uint32:0:4294967295", EX, " ")
    for (i = 1; i <= m; i++) {
        split(EX[i], p, ":")
        name = "grid_explicit_" p[1] "_at_both_limits"
        src = "$enum: E : " p[1] " { Lo <- " p[2] ", Hi <- " p[3] " }\n$fn:\"main\"() -> int64 {\n    $var: E a <- E::Lo;\n    $var: E b <- E::Hi;\n    $if ((a as int64) == " p[2] " && (b as int64) == " p[3] ") {\n        $ret $sizeof(E) as int64 * 16 + 1;\n    }\n    $ret 0;\n}\n"
        emit(name, src, tsize(p[1]) * 16 + 1)
    }
    # explicit wide types holding small values: the size follows the declared type
    k = split("int8 int16 int32 int64 uint8 uint16 uint32 uint64", WT, " ")
    for (i = 1; i <= k; i++) {
        name = "grid_explicit_" WT[i] "_with_small_values"
        src = "$enum: E : " WT[i] " { A, B, C }\n$fn:\"main\"() -> int64 {\n    $var: E e <- E::C;\n    $ret $sizeof(E) as int64 * 16 + (e as int64);\n}\n"
        emit(name, src, tsize(WT[i]) * 16 + 2)
    }
    print COUNT " enumerations grid cases" > "/dev/stderr"
}
