# gen.awk : generates one arithmetic differential program (.vasm) and its expected output (.out) for an instruction and an operand set.
# Usage:  awk -f ../../../vdk/seed/arith/u_sixty_four.awk -f gen.awk -v op=<name> -v set=<edge|random|small> -v seed=<n> -v outdir=<dir>
# The expected results come from the exact 64-bit routines of u64.awk (an oracle independent of the machine and of the compiler that builds it).
# Program shape: for every operand pair two constants are loaded, the instruction under test runs, and the 64-bit result is stored in a global array;
# the array is written to standard output (8 bytes per pair, little endian).
function hexnum(h,   i, v) { v = 0; for (i = 1; i <= length(h); i++) v = v * 16 + index("0123456789abcdef", substr(h, i, 1)) - 1; return v }
function lowcount(b) { return hexnum(substr(b, 15, 2)) % 64 }
function bool(x) { return u_from(x ? 1 : 0) }
function sext(a, nd,   top, pad, k) {          # sign extend the low nd hex digits
    top = substr(a, 17 - nd, 1)
    pad = ""; for (k = 0; k < 16 - nd; k++) pad = pad ((index("89abcdef", top) > 0) ? "f" : "0")
    return pad substr(a, 17 - nd)
}
function zext(a, nd,   pad, k) { pad = ""; for (k = 0; k < 16 - nd; k++) pad = pad "0"; return pad substr(a, 17 - nd) }
function result(a, b,   n) {
    if (op == "add") return u_add(a, b)
    if (op == "sub") return u_sub(a, b)
    if (op == "mul") return u_mul(a, b)
    if (op == "floordiv") { u_sfloor(a, b); return U_Q }
    if (op == "floormod") { u_sfloor(a, b); return U_R }
    if (op == "udiv") { u_udivmod(a, b); return U_Q }
    if (op == "urem") { u_udivmod(a, b); return U_R }
    if (op == "and") return u_and(a, b)
    if (op == "or") return u_or(a, b)
    if (op == "xor") return u_xor(a, b)
    if (op == "shl") return u_shl(a, lowcount(b))
    if (op == "shr") return u_shr(a, lowcount(b))
    if (op == "sar") return u_sar(a, lowcount(b))
    if (op == "rotl") { n = lowcount(b); return n == 0 ? a : u_or(u_shl(a, n), u_shr(a, 64 - n)) }
    if (op == "rotr") { n = lowcount(b); return n == 0 ? a : u_or(u_shr(a, n), u_shl(a, 64 - n)) }
    if (op == "cmp_eq" || op == "jmp_eq") return bool(a == b)
    if (op == "cmp_ne" || op == "jmp_ne") return bool(a != b)
    if (op == "cmp_lt" || op == "jmp_lt") return bool(u_slt(a, b))
    if (op == "cmp_le" || op == "jmp_le") return bool(!u_slt(b, a))
    if (op == "cmp_ult" || op == "jmp_ult") return bool(u_ult(a, b))
    if (op == "cmp_ule") return bool(!u_ult(b, a))
    if (op == "neg") return u_neg(a)
    if (op == "not") return u_not(a)
    if (op == "lnot") return bool(u_iszero(a))
    if (op == "add_imm") return u_add(a, u_parse(IMM))
    if (op == "shli") return u_shl(a, IMM)
    if (op == "ext_signed_byte") return sext(a, 2)
    if (op == "ext_signed_half") return sext(a, 4)
    if (op == "ext_signed_word") return sext(a, 8)
    if (op == "ext_unsigned_byte") return zext(a, 2)
    if (op == "ext_unsigned_half") return zext(a, 4)
    if (op == "ext_unsigned_word") return zext(a, 8)
    print "gen.awk: unknown op " op > "/dev/stderr"; exit 1
}
function mnemonic(   m) {
    m["add"] = "ADD_I64"; m["sub"] = "SUB_I64"; m["mul"] = "MUL_I64"; m["floordiv"] = "FLOORDIV_I64"; m["floormod"] = "FLOORMOD_I64"
    m["udiv"] = "UDIV_I64"; m["urem"] = "UREM_I64"; m["and"] = "AND_I64"; m["or"] = "OR_I64"; m["xor"] = "XOR_I64"
    m["shl"] = "SHL"; m["shr"] = "SHR"; m["sar"] = "SAR"; m["rotl"] = "ROTL"; m["rotr"] = "ROTR"
    m["cmp_eq"] = "CMP_EQ_I64"; m["cmp_ne"] = "CMP_NE_I64"; m["cmp_lt"] = "CMP_LT_I64"; m["cmp_le"] = "CMP_LE_I64"; m["cmp_ult"] = "CMP_ULT_I64"; m["cmp_ule"] = "CMP_ULE_I64"
    m["jmp_eq"] = "CMP_EQ_I64_JMP"; m["jmp_ne"] = "CMP_NE_I64_JMP"; m["jmp_lt"] = "CMP_LT_I64_JMP"; m["jmp_le"] = "CMP_LE_I64_JMP"; m["jmp_ult"] = "CMP_ULT_I64_JMP"
    m["neg"] = "NEG_I64"; m["not"] = "NOT_I64"; m["lnot"] = "LNOT"; m["add_imm"] = "ADD_IMM_I64"; m["shli"] = "SHLI_I64"
    m["ext_signed_byte"] = "EXT_I64"; m["ext_signed_half"] = "EXT_I64"; m["ext_signed_word"] = "EXT_I64"; m["ext_unsigned_byte"] = "EXT_I64"; m["ext_unsigned_half"] = "EXT_I64"; m["ext_unsigned_word"] = "EXT_I64"
    return m[op]
}
BEGIN {
    u_init()
    NE = split("0000000000000000 0000000000000001 ffffffffffffffff 0000000000000002 fffffffffffffffe 0000000000000003 0000000000000007 fffffffffffffff9 000000000000000a 000000000000003f 0000000000000040 0000000000000041 000000000000007f 0000000000000080 00000000000000ff 0000000000000100 7fffffffffffffff 8000000000000000 7ffffffffffffffe 8000000000000001 00000000ffffffff 0000000100000000 5555555555555555 aaaaaaaaaaaaaaaa 00000000deadbeef", E, " ")
    unary = (op == "neg" || op == "not" || op == "lnot" || op ~ /^ext_/ || op == "add_imm" || op == "shli")
    divides = (op == "floordiv" || op == "floormod" || op == "udiv" || op == "urem")
    n = 0
    if (set == "edge") {
        for (i = 1; i <= NE && n < 50; i++) {
            A[n] = E[i]; B[n] = E[(i * 7 + 3) % NE + 1]; n++
            A[n] = E[i]; B[n] = E[(i * 5 + 11) % NE + 1]; n++
        }
    } else if (set == "random") {
        u_seed(seed * 7919 + 13)
        for (n = 0; n < 40; n++) { A[n] = u_rand(); B[n] = u_rand() }
    } else if (set == "small") {
        u_seed(seed * 104729 + 7)
        for (n = 0; n < 40; n++) {
            r = u_rand(); A[n] = u_parse((hexnum(substr(r, 13, 4)) % 41) - 20)
            r = u_rand(); B[n] = u_parse((hexnum(substr(r, 13, 4)) % 41) - 20)
        }
    } else { print "gen.awk: unknown set " set > "/dev/stderr"; exit 1 }
    # keep the division cases defined: no zero divisor, no INT64_MIN divided by -1
    if (divides) for (k = 0; k < n; k++) {
        if (u_iszero(B[k])) B[k] = u_from(3)
        if ((op == "floordiv" || op == "floormod") && A[k] == "8000000000000000" && B[k] == "ffffffffffffffff") B[k] = u_from(2)
    }
    base = op "_" set
    vasm = outdir "/" base ".vasm"; out = outdir "/" base ".out"
    mn = mnemonic()
    printf "# %s.vasm : GENERATED by gen.sh (gen.awk). %d operand pairs (%s set) for %s; expected output = the exact 64-bit results (u64.awk).\n", base, n, set, mn > vasm
    printf ".module \"%s\" isa 1 profile P0\n", base >> vasm
    for (k = 0; k < n; k++) {
        printf ".const a%d i64 0x%s\n", k, A[k] >> vasm
        if (!unary) printf ".const b%d i64 0x%s\n", k, B[k] >> vasm
    }
    printf ".global out bytes %d\n.fn 0 \"main\" nregs 16 argc 0 nret 1\n        LOAD_GLOBAL v0, out\n", n * 8 >> vasm
    imms = "-128 -5 -1 0 1 5 127"; NI = split(imms, IM, " ")
    shifts = "0 1 2 7 31 32 33 62 63"; NS = split(shifts, SH, " ")
    for (k = 0; k < n; k++) {
        printf "        LOAD_CONST v1, =a%d\n", k >> vasm
        if (!unary) printf "        LOAD_CONST v2, =b%d\n", k >> vasm
        IMM = ""
        if (op == "add_imm") IMM = IM[k % NI + 1]
        if (op == "shli") IMM = SH[k % NS + 1]
        if (op ~ /^jmp_/) {
            printf "        LOAD_IMM v3, 0\n        %s v1, v2 -> T%d\n        JMP D%d\nT%d:     LOAD_IMM v3, 1\nD%d:     STORE_MEM v0, v3, %d\n", mn, k, k, k, k, k >> vasm
        } else if (op == "neg" || op == "not" || op == "lnot") {
            printf "        %s v3, v1\n        STORE_MEM v0, v3, %d\n", mn, k >> vasm
        } else if (op == "add_imm" || op == "shli") {
            printf "        %s v3, v1, %s\n        STORE_MEM v0, v3, %d\n", mn, IMM, k >> vasm
        } else if (op ~ /^ext_/) {
            kind = (op == "ext_signed_byte") ? 0 : (op == "ext_signed_half") ? 1 : (op == "ext_signed_word") ? 2 : (op == "ext_unsigned_byte") ? 3 : (op == "ext_unsigned_half") ? 4 : 5
            printf "        %s v3, v1, %d\n        STORE_MEM v0, v3, %d\n", mn, kind, k >> vasm
        } else {
            printf "        %s v3, v1, v2\n        STORE_MEM v0, v3, %d\n", mn, k >> vasm
        }
        r = result(A[k], B[k])
        for (j = 15; j >= 0; j -= 2) printf "%c", hexnum(substr(r, j, 2)) > out
    }
    printf "        LOAD_IMM v8, 1\n        MOVE v9, v0\n        LOAD_IMM v10, %d\n        CALL_NATIVE write, window 8, nret 1\n        LOAD_IMM v0, 0\n        RET v0\n.end\n", n * 8 >> vasm
    close(vasm); close(out)
}
