# model.awk : the sized-integer model of language level 1a in awk, for the generators of the corpus (sized, casts, constants).
# Needs tests/platform/vdk/seed/arith/u_sixty_four.awk (loaded first): values are 16-digit lowercase hex strings (64-bit patterns). It is written from
# docs/.vetra/platform/vdk/compiler/spec/level_one_a_semantics.md only (typ1.canon, const.range, typ1.signed, const.eval), not from the compiler sources.
# Kinds are the names of the types: int8 int16 int32 int64 uint8 uint16 uint32 uint64 bool (usize is uint64, isize is int64).
function m_alias(k) { if (k == "usize") return "uint64"; if (k == "isize") return "int64"; return k }
function m_width(k) { k = m_alias(k); if (k == "int8" || k == "uint8" || k == "bool") return 8; if (k == "int16" || k == "uint16") return 16
    if (k == "int32" || k == "uint32") return 32; return 64 }
function m_signed(k) { k = m_alias(k); return (k == "int8" || k == "int16" || k == "int32" || k == "int64") ? 1 : 0 }
# mask of the low w bits as a hex pattern
function m_mask(w) { if (w >= 64) return "ffffffffffffffff"; return u_shr("ffffffffffffffff", 64 - w) }
# canonical value of a pattern in a kind: truncate, then zero- or sign-extend (bool: 0 or 1)
function m_extend(k, h,   w, lo, sb) {
    k = m_alias(k); w = m_width(k)
    if (k == "bool") return (u_iszero(h)) ? u_from(0) : u_from(1)
    if (w >= 64) return h
    lo = u_and(h, m_mask(w))
    if (m_signed(k) && !u_iszero(u_and(lo, u_shl(u_from(1), w - 1)))) lo = u_or(lo, u_not(m_mask(w)))
    return lo
}
# const.range: does the pattern fit the kind
function m_fits(k, h) { k = m_alias(k); if (k == "bool") return (h == u_from(0) || h == u_from(1)) ? 1 : 0
    if (m_width(k) >= 64) return 1; return (m_extend(k, h) == h) ? 1 : 0 }
# minimum and maximum canonical value of an integer kind
function m_min(k) { k = m_alias(k); if (!m_signed(k)) return u_from(0); return m_extend(k, u_shl(u_from(1), m_width(k) - 1)) }
function m_max(k,   w) { k = m_alias(k); w = m_width(k); if (m_signed(k)) return u_sub(u_shl(u_from(1), w - 1), u_from(1)); return m_mask(w) }
# the low 6 bits of a pattern as a number (shift counts)
function m_count(b) { return (U_HV[substr(b, 15, 1)] * 16 + U_HV[substr(b, 16, 1)]) % 64 }
# the binary operator on 64-bit patterns with the decisions sg (signed) and ar (arithmetic >&s); sets M_TRAP
function m_op(op, a, b, sg, ar,   z) {
    z = "0000000000000000"; M_TRAP = 0
    if (op == "+") return u_add(a, b)
    if (op == "-") return u_sub(a, b)
    if (op == "*") return u_mul(a, b)
    if (op == "&") return u_and(a, b)
    if (op == "|") return u_or(a, b)
    if (op == "^") return u_xor(a, b)
    if (op == "<&s") return u_shl(a, m_count(b))
    if (op == ">&s") return ar ? u_sar(a, m_count(b)) : u_shr(a, m_count(b))
    if (op == "//" || op == "%") {
        if (b == z) { M_TRAP = 1; return z }
        if (sg) { if (a == "8000000000000000" && b == "ffffffffffffffff") { M_TRAP = 1; return z }
                  u_sfloor(a, b); return (op == "//") ? U_Q : U_R }
        u_udivmod(a, b); return (op == "//") ? U_Q : U_R
    }
    if (op == "==") return u_from((a == b) ? 1 : 0)
    if (op == "!=") return u_from((a != b) ? 1 : 0)
    if (op == "<")  return u_from(sg ? (u_slt(a, b) ? 1 : 0) : (u_ult(a, b) ? 1 : 0))
    if (op == ">")  return u_from(sg ? (u_slt(b, a) ? 1 : 0) : (u_ult(b, a) ? 1 : 0))
    if (op == "<=") return u_from(sg ? (u_slt(b, a) ? 0 : 1) : (u_ult(b, a) ? 0 : 1))
    if (op == ">=") return u_from(sg ? (u_slt(a, b) ? 0 : 1) : (u_ult(a, b) ? 0 : 1))
    if (op == "&&") return u_from((a != z && b != z) ? 1 : 0)
    if (op == "||") return u_from((a != z || b != z) ? 1 : 0)
    print "model.awk: bad operator " op > "/dev/stderr"; exit 1
}
# the text of a pattern as a decimal literal in source (signed reading; INT64_MIN as a hex literal)
function m_lit(h) { if (h == "8000000000000000") return "0x8000000000000000"; return u_sdec(h) }
