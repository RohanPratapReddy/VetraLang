# gen_cases.awk : regenerates codegen/*.vtra and codegen/*.hex (run through gen_cases.sh; the layer runner needs only sh).
#
# Each golden NAME.hex is the exact expected byte string of the WHOLE user code (everything after the 93-byte runtime
# prelude: _start stub + rt_trap) as printed by `--dump-code`, written as annotated lines `HEX BYTES # instruction`.
# The bytes are built HERE from the construct table docs/vetra/x86_64/1-seed-contract.md (sections A/B), never captured
# from the compiler.  rel32 displacements are computed by the label mechanism below.  POSIX awk only.
#
# usage: awk -v outdir=DIR -f gen_cases.awk        (outdir defaults to the current directory)

function hx2(v) { return sprintf("%02X", v) }
function le32(v,   i, s) {                 # little-endian 4 bytes of a signed or unsigned 32-bit value
    if (v < 0) v += 4294967296
    s = ""
    for (i = 0; i < 4; i++) { s = s hx2(v % 256); v = int(v / 256) }
    return s
}
function le64(v,   i, s) {                 # little-endian 8 bytes of a non-negative value below 2^53
    s = ""
    for (i = 0; i < 8; i++) { s = s hx2(v % 256); v = int(v / 256) }
    return s
}
function d8(slot) { return hx2((256 - 8 * (1 + slot)) % 256) }     # disp8 of a local slot
function d32(slot) { return le32(-8 * (1 + slot)) }                # disp32 of a local slot

# ---- code buffer: offsets are absolute code-buffer offsets (user code starts at PRELUDE_LEN)
function start(name, src) {
    cname = name; csrc = src; n = 0; off = PRELUDE_LEN
    split("", LAB); split("", LH); split("", LC); split("", LK); split("", LL); split("", LE)
}
function b(h, c) {
    gsub(/ /, "", h); h = toupper(h)
    LH[n] = h; LC[n] = c; LK[n] = 0; n++
    off += length(h) / 2
}
function rel(op, lab, c) {                 # opcode bytes + rel32 to a named label (resolved in finish)
    gsub(/ /, "", op); op = toupper(op)
    LH[n] = op; LC[n] = c; LK[n] = 1; LL[n] = lab
    off += length(op) / 2 + 4
    LE[n] = off; n++
}
function relo(op, tgt, c) {                # opcode bytes + rel32 to an absolute code offset
    gsub(/ /, "", op); op = toupper(op)
    LH[n] = op; LC[n] = c; LK[n] = 2; LL[n] = tgt
    off += length(op) / 2 + 4
    LE[n] = off; n++
}
function label(name) {
    if (name in LAB) { print "duplicate label " name " in " cname > "/dev/stderr"; exit 1 }
    LAB[name] = off
}
function finish(   i, hx, cm, tgt, path) {
    path = outdir "/" cname ".vtra"
    printf "%s", csrc > path
    close(path)
    path = outdir "/" cname ".hex"
    printf "" > path
    for (i = 0; i < n; i++) {
        if (LK[i] == 0) { hx = LH[i]; cm = LC[i] }
        else {
            if (LK[i] == 1) {
                if (!(LL[i] in LAB)) { print "unknown label " LL[i] " in " cname > "/dev/stderr"; exit 1 }
                tgt = LAB[LL[i]]
            } else tgt = LL[i]
            hx = LH[i] le32(tgt - LE[i])
            cm = LC[i] " (-> " LL[i] ")"
        }
        printf "%-40s # %s\n", hx, cm >> path
    }
    close(path)
    ncases++
}

# ---- construct fragments (seed contract table A/B)
function pro(slots,   fr) {
    fr = int((8 * slots + 15) / 16) * 16
    b("55", "push rbp")
    b("4889E5", "mov rbp, rsp")
    b("4881EC" le32(fr), sprintf("sub rsp, %d", fr))
}
function spill(i, slot,   pre, reg) {      # slots 0..15 only (disp8)
    split("487D 4875 4855 484D 4C45 4C4D", SP_PRE, " ")
    split("rdi rsi rdx rcx r8 r9", SP_REG, " ")
    pre = SP_PRE[i + 1]; reg = SP_REG[i + 1]
    b(substr(pre, 1, 2) "89" substr(pre, 3, 2) d8(slot), sprintf("mov [rbp%d], %s", -8 * (1 + slot), reg))
}
function narrow(ty) {
    if (ty == "uint8") b("0FB6C0", "movzx eax, al   (narrow to uint8)")
    else if (ty == "bool") {
        b("4885C0", "test rax, rax   (narrow to bool)")
        b("0F95C0 0FB6C0", "setne al ; movzx eax, al")
    }
}
function loadl(s) { b(s <= 15 ? "488B45" d8(s) : "488B85" d32(s), sprintf("mov rax, [rbp%d]", -8 * (1 + s))) }
function storel(s) { b(s <= 15 ? "488945" d8(s) : "488985" d32(s), sprintf("mov [rbp%d], rax", -8 * (1 + s))) }
function leal(s) { b(s <= 15 ? "488D45" d8(s) : "488D85" d32(s), sprintf("lea rax, [rbp%d]", -8 * (1 + s))) }
function spill_typed(i, slot, ty) {
    spill(i, slot)
    if (ty == "uint8" || ty == "bool") { loadl(slot); narrow(ty); storel(slot) }
}
function imm(v) { b("B8" le32(v), sprintf("mov eax, %.0f", v)) }     # values below 2^32
function push() { b("50", "push rax") }
function pop() { b("58", "pop rax") }
function movrbx() { b("4889C3", "mov rbx, rax") }
function epi() { b("C9C3", "leave ; ret") }
function test() { b("4885C0", "test rax, rax") }
function voidret() { b("31C0", "xor eax, eax   (void functions return 0)") }
function retjmp(lab) { rel("E9", lab == "" ? "epi" : lab, "jmp epilogue") }
function ret_epilogue() { label("epi"); epi() }

# operator specs: "HEX~comment|HEX~comment" ; DIVS DIVU MODS MODU are the division blocks
function SET(code, nm) { return "4839D8~cmp rax, rbx|" sprintf("0F%02XC0 0FB6C0", 144 + code) "~set" nm " al ; movzx eax, al" }
function trap(site_end) { return le32(TRAP_OFF - site_end) }
function divblock(signed,   s) {
    s = off
    if (signed) {
        b("4885DB", "test rbx, rbx")
        b("0F84" trap(s + 3 + 6), "jz rt_trap")
        b("4883FBFF", "cmp rbx, -1")
        b("7513", "jne .go (+19)")
        b("48B90000000000000080", "mov rcx, 0x8000000000000000")
        b("4839C8", "cmp rax, rcx")
        b("0F84" trap(s + 3 + 6 + 4 + 2 + 10 + 3 + 6), "je rt_trap")
        b("4899 48F7FB", ".go: cqo ; idiv rbx")
        b("4885D2", "test rdx, rdx")
        b("740E", "jz .done (+14)")
        b("4889D1", "mov rcx, rdx")
        b("4831D9", "xor rcx, rbx")
        b("7906", "jns .done (+6)")
        b("48FFC8", "dec rax")
        b("4801DA", "add rdx, rbx")
    } else {
        b("4885DB", "test rbx, rbx")
        b("0F84" trap(s + 3 + 6), "jz rt_trap")
        b("31D2", "xor edx, edx")
        b("48F7F3", "div rbx")
    }
}
function apply_op(spec,   np, i, P, Q) {
    if (spec == "DIVS") { divblock(1); return }
    if (spec == "DIVU") { divblock(0); return }
    if (spec == "MODS") { divblock(1); b("4889D0", "mov rax, rdx"); return }
    if (spec == "MODU") { divblock(0); b("4889D0", "mov rax, rdx"); return }
    np = split(spec, P, "|")
    for (i = 1; i <= np; i++) { split(P[i], Q, "~"); b(Q[1], Q[2]) }
}
# binary operation = left, push, right, mov rbx rax, pop rax, op ; the tails below do everything after `left`
function tail_l(s, spec) { push(); loadl(s); movrbx(); pop(); apply_op(spec) }
function tail_i(v, spec) { push(); imm(v); movrbx(); pop(); apply_op(spec) }
function bin_ll(x, y, spec) { loadl(x); tail_l(y, spec) }
function bin_li(x, v, spec) { loadl(x); tail_i(v, spec) }
function bin_il(v, y, spec) { imm(v); tail_l(y, spec) }

function lit(name) { start(name, S[name]); pro(0) }
function lit_end() { retjmp(""); ret_epilogue(); finish() }
function binary(name, ty, spec) {
    start(name, S[name]); pro(2); spill_typed(0, 0, ty); spill_typed(1, 1, ty)
    bin_ll(0, 1, spec); retjmp(""); ret_epilogue(); finish()
}
function layout(user_len, rodata_len,   text, rodata_off, seg1) {
    text = PRELUDE_LEN + user_len
    rodata_off = int((176 + text + 15) / 16) * 16
    seg1 = int((rodata_off + rodata_len + 15) / 16) * 16
    RV = 4194304 + rodata_off
    BV = int((4194304 + seg1 + 4095) / 4096) * 4096 + seg1 % 4096
}
function sysprog(name, argvals, pre, sc,   na, A, i, R, np, P, Q) {
    start(name, S[name]); pro(0)
    na = split(argvals, A, " ")
    for (i = 1; i <= na; i++) { imm(A[i]); push() }
    R[1] = "5F~pop rdi"; R[2] = "5E~pop rsi"; R[3] = "5A~pop rdx"
    for (i = na; i >= 1; i--) apply_op(R[i])
    if (pre != "") apply_op(pre)
    apply_op(sc)
    retjmp(""); ret_epilogue(); finish()
}

BEGIN {
    if (outdir == "") outdir = "."
    PRELUDE_LEN = 93
    TRAP_OFF = 24          # code offset of rt_trap
    ADD = "4801D8~add rax, rbx"; SUB = "4829D8~sub rax, rbx"
    S["lit-zero"]="$fn:\"main\"() -> int64 { $ret 0; }\n"
    S["lit-42"]="$fn:\"main\"() -> int64 { $ret 42; }\n"
    S["lit-u32-max"]="$fn:\"main\"() -> int64 { $ret 0xFFFFFFFF; }\n"
    S["lit-2pow31"]="$fn:\"main\"() -> int64 { $ret 2147483648; }\n"
    S["lit-2pow32"]="$fn:\"main\"() -> int64 { $ret 4294967296; }\n"
    S["lit-all-ones-wraps-to-simm32"]="$fn:\"main\"() -> int64 { $ret 0xFFFFFFFFFFFFFFFF; }\n"
    S["lit-int64-min-simm32-edge"]="$fn:\"main\"() -> int64 { $ret 0xFFFFFFFF80000000; }\n"
    S["lit-just-below-simm32"]="$fn:\"main\"() -> int64 { $ret 0xFFFFFFFF7FFFFFFF; }\n"
    S["lit-int64-max"]="$fn:\"main\"() -> int64 { $ret 0x7FFFFFFFFFFFFFFF; }\n"
    S["lit-binary-and-underscore"]="$fn:\"main\"() -> int64 { $ret 0b1010_1010; }\n"
    S["lit-true-false"]="$fn:\"main\"() -> int64 { $var: bool t <- true; $var: bool f <- false; $ret t; }\n"
    S["unary-neg-literal"]="$fn:\"main\"() -> int64 { $ret -5; }\n"
    S["op-add"]="$fn:\"main\"(int64 a, int64 b) -> int64 { $ret a + b; }\n"
    S["op-sub"]="$fn:\"main\"(int64 a, int64 b) -> int64 { $ret a - b; }\n"
    S["op-mul"]="$fn:\"main\"(int64 a, int64 b) -> int64 { $ret a * b; }\n"
    S["op-and"]="$fn:\"main\"(int64 a, int64 b) -> int64 { $ret a & b; }\n"
    S["op-or"]="$fn:\"main\"(int64 a, int64 b) -> int64 { $ret a | b; }\n"
    S["op-xor"]="$fn:\"main\"(int64 a, int64 b) -> int64 { $ret a ^ b; }\n"
    S["op-shl"]="$fn:\"main\"(int64 a, int64 b) -> int64 { $ret a <&s b; }\n"
    S["op-sar-int64"]="$fn:\"main\"(int64 a, int64 b) -> int64 { $ret a >&s b; }\n"
    S["op-shr-uint64"]="$fn:\"main\"(uint64 a, uint64 b) -> int64 { $ret a >&s b; }\n"
    S["op-shr-uint8"]="$fn:\"main\"(uint8 a, uint8 b) -> int64 { $ret a >&s b; }\n"
    S["op-eq"]="$fn:\"main\"(int64 a, int64 b) -> int64 { $ret a == b; }\n"
    S["op-ne"]="$fn:\"main\"(int64 a, int64 b) -> int64 { $ret a != b; }\n"
    S["op-lt-signed"]="$fn:\"main\"(int64 a, int64 b) -> int64 { $ret a < b; }\n"
    S["op-le-signed"]="$fn:\"main\"(int64 a, int64 b) -> int64 { $ret a <= b; }\n"
    S["op-gt-signed"]="$fn:\"main\"(int64 a, int64 b) -> int64 { $ret a > b; }\n"
    S["op-ge-signed"]="$fn:\"main\"(int64 a, int64 b) -> int64 { $ret a >= b; }\n"
    S["op-lt-unsigned"]="$fn:\"main\"(uint64 a, uint64 b) -> int64 { $ret a < b; }\n"
    S["op-le-unsigned"]="$fn:\"main\"(uint64 a, uint64 b) -> int64 { $ret a <= b; }\n"
    S["op-gt-unsigned"]="$fn:\"main\"(uint64 a, uint64 b) -> int64 { $ret a > b; }\n"
    S["op-ge-unsigned"]="$fn:\"main\"(uint64 a, uint64 b) -> int64 { $ret a >= b; }\n"
    S["op-lt-ptr-unsigned"]="$fn:\"main\"(ptr a, ptr b) -> int64 { $ret a < b; }\n"
    S["op-eq-bool"]="$fn:\"main\"(bool a, bool b) -> int64 { $ret a == b; }\n"
    S["op-floordiv-signed"]="$fn:\"main\"(int64 a, int64 b) -> int64 { $ret a // b; }\n"
    S["op-mod-signed"]="$fn:\"main\"(int64 a, int64 b) -> int64 { $ret a % b; }\n"
    S["op-floordiv-unsigned"]="$fn:\"main\"(uint64 a, uint64 b) -> int64 { $ret a // b; }\n"
    S["op-mod-unsigned"]="$fn:\"main\"(uint64 a, uint64 b) -> int64 { $ret a % b; }\n"
    S["op-andand"]="$fn:\"main\"(int64 a, int64 b) -> int64 { $ret a && b; }\n"
    S["op-oror"]="$fn:\"main\"(int64 a, int64 b) -> int64 { $ret a || b; }\n"
    S["op-precedence-mix"]="$fn:\"main\"(int64 a, int64 b) -> int64 { $ret a + b * 2; }\n"
    S["op-left-assoc-sub"]="$fn:\"main\"(int64 a, int64 b, int64 c) -> int64 { $ret a - b - c; }\n"
    S["unary-neg"]="$fn:\"main\"(int64 a) -> int64 { $ret -a; }\n"
    S["unary-not"]="$fn:\"main\"(int64 a) -> int64 { $ret ~a; }\n"
    S["unary-bang"]="$fn:\"main\"(int64 a) -> int64 { $ret !a; }\n"
    S["local-var-assign"]="$fn:\"main\"() -> int64 { $var: int64 x <- 7; x <- x + 1; $ret x; }\n"
    S["six-params-spill"]="$fn:\"main\"(int64 a, int64 b, int64 c, int64 d, int64 e, int64 f) -> int64 { $ret f; }\n"
    S["slots-17-disp32"]="$fn:\"main\"() -> int64 {\n    $var: int64 v0 <- 1;\n    $var: int64 v1 <- 2;\n    $var: int64 v2 <- 3;\n    $var: int64 v3 <- 4;\n    $var: int64 v4 <- 5;\n    $var: int64 v5 <- 6;\n    $var: int64 v6 <- 7;\n    $var: int64 v7 <- 8;\n    $var: int64 v8 <- 9;\n    $var: int64 v9 <- 10;\n    $var: int64 v10 <- 11;\n    $var: int64 v11 <- 12;\n    $var: int64 v12 <- 13;\n    $var: int64 v13 <- 14;\n    $var: int64 v14 <- 15;\n    $var: int64 v15 <- 16;\n    $var: int64 v16 <- 17;\n    $ret v16;\n}\n"
    S["frame-9-slots-rounds-to-80"]="$fn:\"main\"(int64 a) -> int64 {\n    $var: int64 v0 <- 1;\n    $var: int64 v1 <- 2;\n    $var: int64 v2 <- 3;\n    $var: int64 v3 <- 4;\n    $var: int64 v4 <- 5;\n    $var: int64 v5 <- 6;\n    $var: int64 v6 <- 7;\n    $var: int64 v7 <- 8;\n    $ret a;\n}\n"
    S["ret-void-fn"]="$fn:\"f\"(int64 x) -> void { $if (x) { $ret; } }\n$fn:\"main\"() -> int64 { f(1); $ret 0; }\n"
    S["struct-field-rw"]="$struct: P { int64 x; int64 y; int64 z; }\n$fn:\"main\"(P p) -> int64 { p.z <- p.y + 1; $ret p.x; }\n"
    S["struct-field-disp32"]="$struct: Big {\n    int64 f0;\n    int64 f1;\n    int64 f2;\n    int64 f3;\n    int64 f4;\n    int64 f5;\n    int64 f6;\n    int64 f7;\n    int64 f8;\n    int64 f9;\n    int64 f10;\n    int64 f11;\n    int64 f12;\n    int64 f13;\n    int64 f14;\n    int64 f15;\n    int64 f16;\n    int64 f17;\n    int64 f18;\n    int64 f19;\n}\n$fn:\"main\"(Big p) -> int64 { p.f19 <- 1; $ret p.f16; }\n"
    S["if-no-else"]="$fn:\"main\"(int64 a) -> int64 { $if (a) { $ret 1; } $ret 2; }\n"
    S["if-else"]="$fn:\"main\"(int64 a) -> int64 { $if (a) { $ret 1; } $else { $ret 2; } $ret 3; }\n"
    S["else-if-chain"]="$fn:\"main\"(int64 a) -> int64 {\n    $if (a == 0) { $ret 10; }\n    $else $if (a == 1) { $ret 11; }\n    $else { $ret 12; }\n    $ret 0;\n}\n"
    S["while-loop"]="$fn:\"main\"(int64 n) -> int64 { $while (n > 0) { n <- n - 1; } $ret n; }\n"
    S["while-break-continue"]="$fn:\"main\"(int64 n) -> int64 {\n    $while (1) {\n        $if (n == 0) { $break; }\n        n <- n - 1;\n        $continue;\n    }\n    $ret n;\n}\n"
    S["break-chain-two"]="$fn:\"main\"() -> int64 {\n    $while (1) {\n        $break;\n        $break;\n    }\n    $ret 0;\n}\n"
    S["nested-while-break-inner"]="$fn:\"main\"() -> int64 {\n    $while (1) {\n        $while (1) { $break; }\n        $break;\n    }\n    $ret 0;\n}\n"
    S["call-no-args"]="$fn:\"f\"() -> int64 { $ret 7; }\n$fn:\"main\"() -> int64 { $ret f(); }\n"
    S["call-three-args"]="$fn:\"f\"(int64 a, int64 b, int64 c) -> int64 { $ret c; }\n$fn:\"main\"() -> int64 { $ret f(1, 2, 3); }\n"
    S["call-six-args"]="$fn:\"f\"(int64 a, int64 b, int64 c, int64 d, int64 e, int64 g) -> int64 { $ret g; }\n$fn:\"main\"() -> int64 { $ret f(1, 2, 3, 4, 5, 6); }\n"
    S["call-alignment-pad-odd"]="$fn:\"f\"(int64 a) -> int64 { $ret a; }\n$fn:\"main\"() -> int64 { $ret 1 + f(2); }\n"
    S["call-alignment-no-pad-even"]="$fn:\"f\"(int64 a) -> int64 { $ret a; }\n$fn:\"main\"() -> int64 { $ret 1 + (2 + f(3)); }\n"
    S["call-nested-in-args"]="$fn:\"f\"(int64 a) -> int64 { $ret a; }\n$fn:\"g\"(int64 a, int64 b) -> int64 { $ret b; }\n$fn:\"main\"() -> int64 { $ret g(1, f(2)); }\n"
    S["call-forward"]="$fn:\"main\"() -> int64 { $ret later(5); }\n$fn:\"later\"(int64 a) -> int64 { $ret a; }\n"
    S["call-recursive"]="$fn:\"main\"(int64 n) -> int64 { $if (n == 0) { $ret 0; } $ret main(n - 1); }\n"
    S["expr-stmt-call"]="$fn:\"f\"() -> int64 { $ret 1; }\n$fn:\"main\"() -> int64 { f(); $ret 0; }\n"
    S["intr-load-u8"]="$fn:\"main\"(ptr p) -> int64 { $ret load_u8(p); }\n"
    S["intr-load-i64"]="$fn:\"main\"(ptr p) -> int64 { $ret load_i64(p); }\n"
    S["intr-store-u8"]="$fn:\"main\"(ptr p, int64 v) -> int64 { store_u8(p, v); $ret 0; }\n"
    S["intr-store-i64"]="$fn:\"main\"(ptr p, int64 v) -> int64 { store_i64(p, v); $ret 0; }\n"
    S["intr-addr-of"]="$fn:\"main\"(int64 a, int64 b) -> int64 { $var: ptr p <- addr_of(b); $ret 0; }\n"
    S["sys-read"]="$fn:\"main\"() -> int64 { $ret $sys_read(3, 4, 5); }\n"
    S["sys-write"]="$fn:\"main\"() -> int64 { $ret $sys_write(1, 4, 5); }\n"
    S["sys-close"]="$fn:\"main\"() -> int64 { $ret $sys_close(3); }\n"
    S["sys-exit"]="$fn:\"main\"() -> int64 { $ret $sys_exit(7); }\n"
    S["sys-open"]="$fn:\"main\"() -> int64 { $ret $sys_open(1, 2, 3); }\n"
    S["sys-mmap"]="$fn:\"main\"() -> int64 { $ret $sys_mmap(4096); }\n"
    S["string-literal-address"]="$fn:\"main\"() -> int64 { $var: ptr s <- \"abc\"; $ret 0; }\n"
    S["string-two-literals"]="$fn:\"main\"() -> int64 { $var: ptr s <- \"abc\"; s <- \"de\"; $ret 0; }\n"
    S["buf-address"]="$buf[uint8:10] b1;\n$buf[uint8:5] b2;\n$fn:\"main\"() -> int64 { $var: ptr p <- b1; p <- b2; $ret 0; }\n"
    S["buf-large-offset-align16"]="$buf[uint8:1] a;\n$buf[uint8:17] b;\n$buf[uint8:1] c;\n$fn:\"main\"() -> int64 { $var: ptr p <- c; $ret 0; }\n"
    S["compose-hash-loop"]="$fn:\"hash\"(ptr buf, int64 n) -> int64 {\n    $var: int64 h <- 5;\n    $var: int64 i <- 0;\n    $while (i < n) {\n        h <- (h ^ load_u8(buf + i)) * 3;\n        i <- i + 1;\n    }\n    $ret h;\n}\n$fn:\"main\"() -> int64 { $ret hash(0, 0); }\n"
    S["narrow-uint8-var"]="$fn:\"main\"() -> int64 { $var: uint8 x <- 300; $ret x; }\n"
    S["narrow-bool-var"]="$fn:\"main\"(int64 a) -> int64 { $var: bool b <- a; b <- a + 1; $ret b; }\n"
    S["narrow-ret-uint8"]="$fn:\"f\"(int64 a) -> uint8 { $ret a + 1; }\n$fn:\"main\"() -> int64 { $ret f(255); }\n"
    S["narrow-ret-bool"]="$fn:\"f\"(int64 a) -> bool { $ret a; }\n$fn:\"main\"() -> int64 { $ret f(9); }\n"
    S["narrow-field-uint8"]="$struct: N { int64 x; uint8 b; }\n$fn:\"main\"(N n, int64 v) -> int64 { n.b <- v; $ret n.b; }\n"
    S["narrow-params-uint8-bool"]="$fn:\"main\"(uint8 a, bool b, int64 c) -> int64 { $ret c; }\n"
    S["void-fn-returns-zero"]="$fn:\"main\"() { 77 + 1; }\n"
    S["void-fn-ret-jumps-to-xor"]="$fn:\"main\"(int64 a) { $if (a) { $ret; } a <- 5; }\n"
    S["lit-adopts-unsigned-compare"]="$fn:\"main\"(uint64 big) -> int64 { $ret 5 < big; }\n"
    S["lit-adopts-unsigned-div"]="$fn:\"main\"(uint64 big) -> int64 { $ret 7 // big; }\n"
    S["lit-lit-stays-literal-then-adopts"]="$fn:\"main\"(uint64 big) -> int64 { $ret 1 + 2 < big; }\n"
    S["ptr-difference-is-signed"]="$fn:\"main\"(ptr p, ptr q) -> int64 { $ret (p - q) < 0; }\n"
    S["ptr-compare-unsigned"]="$fn:\"main\"(ptr p, ptr q) -> int64 { $ret p < q; }\n"
    S["unary-neg-bool-is-int64"]="$fn:\"main\"(bool b) -> int64 { $ret (-b) < 0; }\n"
    S["block-scope-slots-not-reused"]="$fn:\"main\"() -> int64 { $if (1) { $var: int64 t <- 1; } $if (1) { $var: int64 t <- 2; } $ret 0; }\n"
    S["fn-name-not-in-rodata"]="$fn:\"main\"() -> int64 { $ret \"x\"; }\n"
    S["buf-declared-after-use-same-offsets"]="$fn:\"main\"() -> int64 { $var: ptr p <- c; $ret 0; }\n$buf[uint8:1] a;\n$buf[uint8:17] b;\n$buf[uint8:1] c;\n"
    S["struct-pointer-difference-is-signed"]="$struct: N { int64 v; }\n$fn:\"main\"(N a, N b) -> int64 { $ret (a - b) < 0; }\n"
    S["struct-compare-unsigned"]="$struct: N { int64 v; }\n$fn:\"main\"(N a, N b) -> int64 { $ret a < b; }\n"

    # ---------------------------------------------------------------------------------------- literals
    lit("lit-zero"); imm(0); lit_end()
    lit("lit-42"); imm(42); lit_end()
    lit("lit-u32-max"); imm(4294967295); lit_end()
    lit("lit-2pow31"); imm(2147483648); lit_end()
    lit("lit-2pow32"); b("48B8" "0000000001000000", "mov rax, 0x100000000"); lit_end()
    lit("lit-all-ones-wraps-to-simm32"); b("48C7C0" "FFFFFFFF", "mov rax, -1"); lit_end()
    lit("lit-int64-min-simm32-edge"); b("48C7C0" "00000080", "mov rax, -2147483648"); lit_end()
    lit("lit-just-below-simm32"); b("48B8" "FFFFFF7FFFFFFFFF", "mov rax, 0xFFFFFFFF7FFFFFFF"); lit_end()
    lit("lit-int64-max"); b("48B8" "FFFFFFFFFFFFFF7F", "mov rax, 0x7FFFFFFFFFFFFFFF"); lit_end()
    lit("lit-binary-and-underscore"); imm(170); lit_end()

    start("lit-true-false", S["lit-true-false"]); pro(2)
    imm(1); narrow("bool"); storel(0); imm(0); narrow("bool"); storel(1); loadl(0); retjmp(""); ret_epilogue(); finish()

    start("unary-neg-literal", S["unary-neg-literal"]); pro(0); imm(5); b("48F7D8", "neg rax"); retjmp(""); ret_epilogue(); finish()

    # ---------------------------------------------------------------------------------------- binary operators
    binary("op-add", "int64", ADD)
    binary("op-sub", "int64", SUB)
    binary("op-mul", "int64", "480FAFC3~imul rax, rbx")
    binary("op-and", "int64", "4821D8~and rax, rbx")
    binary("op-or", "int64", "4809D8~or rax, rbx")
    binary("op-xor", "int64", "4831D8~xor rax, rbx")
    binary("op-shl", "int64", "4889D9~mov rcx, rbx|48D3E0~shl rax, cl")
    binary("op-sar-int64", "int64", "4889D9~mov rcx, rbx|48D3F8~sar rax, cl")
    binary("op-shr-uint64", "uint64", "4889D9~mov rcx, rbx|48D3E8~shr rax, cl")
    binary("op-shr-uint8", "uint8", "4889D9~mov rcx, rbx|48D3E8~shr rax, cl")
    binary("op-eq", "int64", SET(4, "e"))
    binary("op-ne", "int64", SET(5, "ne"))
    binary("op-lt-signed", "int64", SET(12, "l"))
    binary("op-le-signed", "int64", SET(14, "le"))
    binary("op-gt-signed", "int64", SET(15, "g"))
    binary("op-ge-signed", "int64", SET(13, "ge"))
    binary("op-lt-unsigned", "uint64", SET(2, "b"))
    binary("op-le-unsigned", "uint64", SET(6, "be"))
    binary("op-gt-unsigned", "uint64", SET(7, "a"))
    binary("op-ge-unsigned", "uint64", SET(3, "ae"))
    binary("op-lt-ptr-unsigned", "ptr", SET(2, "b"))
    binary("op-eq-bool", "bool", SET(4, "e"))

    binary("op-floordiv-signed", "int64", "DIVS")
    binary("op-mod-signed", "int64", "MODS")
    binary("op-floordiv-unsigned", "uint64", "DIVU")
    binary("op-mod-unsigned", "uint64", "MODU")

    start("op-andand", S["op-andand"]); pro(2); spill(0, 0); spill(1, 1)
    loadl(0); test(); rel("0F84", "end", "jz end"); loadl(1); test(); b("0F95C0 0FB6C0", "setne al ; movzx eax, al")
    label("end"); retjmp(""); ret_epilogue(); finish()

    start("op-oror", S["op-oror"]); pro(2); spill(0, 0); spill(1, 1)
    loadl(0); test(); rel("0F84", "rhs", "jz rhs"); b("B801000000", "mov eax, 1"); rel("E9", "end", "jmp end")
    label("rhs"); loadl(1); test(); b("0F95C0 0FB6C0", "setne al ; movzx eax, al")
    label("end"); retjmp(""); ret_epilogue(); finish()

    start("op-precedence-mix", S["op-precedence-mix"]); pro(2); spill(0, 0); spill(1, 1)
    loadl(0); push()
    loadl(1); push(); imm(2); movrbx(); pop(); b("480FAFC3", "imul rax, rbx")
    movrbx(); pop(); b("4801D8", "add rax, rbx")
    retjmp(""); ret_epilogue(); finish()

    start("op-left-assoc-sub", S["op-left-assoc-sub"]); pro(3); spill(0, 0); spill(1, 1); spill(2, 2)
    loadl(0); push(); loadl(1); movrbx(); pop(); b("4829D8", "sub rax, rbx")
    push(); loadl(2); movrbx(); pop(); b("4829D8", "sub rax, rbx")
    retjmp(""); ret_epilogue(); finish()

    # ---------------------------------------------------------------------------------------- unary
    start("unary-neg", S["unary-neg"]); pro(1); spill(0, 0); loadl(0); b("48F7D8", "neg rax"); retjmp(""); ret_epilogue(); finish()
    start("unary-not", S["unary-not"]); pro(1); spill(0, 0); loadl(0); b("48F7D0", "not rax"); retjmp(""); ret_epilogue(); finish()
    start("unary-bang", S["unary-bang"]); pro(1); spill(0, 0); loadl(0); test(); b("0F94C0 0FB6C0", "sete al ; movzx eax, al"); retjmp(""); ret_epilogue(); finish()

    # ---------------------------------------------------------------------------------------- locals, frame, params
    start("local-var-assign", S["local-var-assign"]); pro(1)
    imm(7); storel(0)
    loadl(0); push(); imm(1); movrbx(); pop(); b("4801D8", "add rax, rbx"); storel(0)
    loadl(0); retjmp(""); ret_epilogue(); finish()

    start("six-params-spill", S["six-params-spill"]); pro(6)
    for (i = 0; i < 6; i++) spill(i, i)
    loadl(5); retjmp(""); ret_epilogue(); finish()

    start("slots-17-disp32", S["slots-17-disp32"]); pro(17)
    for (i = 0; i < 17; i++) { imm(i + 1); storel(i) }
    loadl(16); retjmp(""); ret_epilogue(); finish()

    start("frame-9-slots-rounds-to-80", S["frame-9-slots-rounds-to-80"]); pro(9); spill(0, 0)
    for (i = 0; i < 8; i++) { imm(i + 1); storel(i + 1) }
    loadl(0); retjmp(""); ret_epilogue(); finish()

    start("ret-void-fn", S["ret-void-fn"])
    f = off
    pro(1); spill(0, 0)
    loadl(0); test(); rel("0F84", "f_after", "jz after-if"); rel("E9", "f_epi", "jmp epilogue ($ret;)"); label("f_after")
    label("f_epi"); voidret(); epi()
    pro(0)
    imm(1); push(); b("5F", "pop rdi"); relo("E8", f, "call f")
    imm(0); rel("E9", "m_epi", "jmp epilogue"); label("m_epi"); epi(); finish()

    # ---------------------------------------------------------------------------------------- struct fields
    start("struct-field-rw", S["struct-field-rw"]); pro(1); spill(0, 0)
    loadl(0); b("488B4008", "mov rax, [rax+8]"); push(); imm(1); movrbx(); pop(); b("4801D8", "add rax, rbx")
    b("4889C1", "mov rcx, rax"); loadl(0); b("48894810", "mov [rax+16], rcx")
    loadl(0); b("488B4000", "mov rax, [rax+0]"); retjmp(""); ret_epilogue(); finish()

    start("struct-field-disp32", S["struct-field-disp32"]); pro(1); spill(0, 0)
    imm(1); b("4889C1", "mov rcx, rax"); loadl(0); b("48 8988 98000000", "mov [rax+152], rcx")
    loadl(0); b("488B80 80000000", "mov rax, [rax+128]"); retjmp(""); ret_epilogue(); finish()

    # ---------------------------------------------------------------------------------------- control flow
    start("if-no-else", S["if-no-else"]); pro(1); spill(0, 0)
    loadl(0); test(); rel("0F84", "l1", "jz l1"); imm(1); retjmp(""); label("l1"); imm(2); retjmp(""); ret_epilogue(); finish()

    start("if-else", S["if-else"]); pro(1); spill(0, 0)
    loadl(0); test(); rel("0F84", "lelse", "jz else"); imm(1); retjmp(""); rel("E9", "lend", "jmp end-if")
    label("lelse"); imm(2); retjmp(""); label("lend"); imm(3); retjmp(""); ret_epilogue(); finish()

    start("else-if-chain", S["else-if-chain"]); pro(1); spill(0, 0)
    bin_li(0, 0, SET(4, "e"))
    test(); rel("0F84", "else1", "jz else1"); imm(10); retjmp(""); rel("E9", "end1", "jmp end1")
    label("else1")
    bin_li(0, 1, SET(4, "e"))
    test(); rel("0F84", "else2", "jz else2"); imm(11); retjmp(""); rel("E9", "end2", "jmp end2")
    label("else2"); imm(12); retjmp("")
    label("end2"); label("end1"); imm(0); retjmp(""); ret_epilogue(); finish()

    start("while-loop", S["while-loop"]); pro(1); spill(0, 0)
    label("head")
    bin_li(0, 0, SET(15, "g"))
    test(); rel("0F84", "exit", "jz exit")
    bin_li(0, 1, SUB); storel(0)
    rel("E9", "head", "jmp head")
    label("exit"); loadl(0); retjmp(""); ret_epilogue(); finish()

    start("while-break-continue", S["while-break-continue"]); pro(1); spill(0, 0)
    label("head"); imm(1); test(); rel("0F84", "exit", "jz exit")
    bin_li(0, 0, SET(4, "e"))
    test(); rel("0F84", "noif", "jz after-if"); rel("E9", "exit", "jmp exit ($break)"); label("noif")
    bin_li(0, 1, SUB); storel(0)
    rel("E9", "head", "jmp head ($continue)")
    rel("E9", "head", "jmp head (loop back edge)")
    label("exit"); loadl(0); retjmp(""); ret_epilogue(); finish()

    start("break-chain-two", S["break-chain-two"]); pro(0)
    label("head"); imm(1); test(); rel("0F84", "exit", "jz exit")
    rel("E9", "exit", "jmp exit ($break 1)"); rel("E9", "exit", "jmp exit ($break 2)"); rel("E9", "head", "jmp head (back edge)")
    label("exit"); imm(0); retjmp(""); ret_epilogue(); finish()

    start("nested-while-break-inner", S["nested-while-break-inner"]); pro(0)
    label("h1"); imm(1); test(); rel("0F84", "x1", "jz x1")
    label("h2"); imm(1); test(); rel("0F84", "x2", "jz x2")
    rel("E9", "x2", "jmp x2 (inner $break)"); rel("E9", "h2", "jmp h2 (inner back edge)")
    label("x2"); rel("E9", "x1", "jmp x1 (outer $break)"); rel("E9", "h1", "jmp h1 (outer back edge)")
    label("x1"); imm(0); retjmp(""); ret_epilogue(); finish()

    # ---------------------------------------------------------------------------------------- calls
    start("call-no-args", S["call-no-args"]); f = off
    pro(0); imm(7); retjmp("f_epi"); label("f_epi"); epi()
    pro(0); relo("E8", f, "call f"); retjmp("m_epi"); label("m_epi"); epi(); finish()

    start("call-three-args", S["call-three-args"]); f = off
    pro(3); spill(0, 0); spill(1, 1); spill(2, 2); loadl(2); retjmp("f_epi"); label("f_epi"); epi()
    pro(0)
    imm(1); push(); imm(2); push(); imm(3); push()
    b("5A", "pop rdx"); b("5E", "pop rsi"); b("5F", "pop rdi"); relo("E8", f, "call f")
    retjmp("m_epi"); label("m_epi"); epi(); finish()

    start("call-six-args", S["call-six-args"]); f = off
    pro(6)
    for (i = 0; i < 6; i++) spill(i, i)
    loadl(5); retjmp("f_epi"); label("f_epi"); epi()
    pro(0)
    for (v = 1; v <= 6; v++) { imm(v); push() }
    b("4159", "pop r9"); b("4158", "pop r8"); b("59", "pop rcx"); b("5A", "pop rdx"); b("5E", "pop rsi"); b("5F", "pop rdi")
    relo("E8", f, "call f"); retjmp("m_epi"); label("m_epi"); epi(); finish()

    start("call-alignment-pad-odd", S["call-alignment-pad-odd"]); f = off
    pro(1); spill(0, 0); loadl(0); retjmp("f_epi"); label("f_epi"); epi()
    pro(0); imm(1); push()
    imm(2); push(); b("5F", "pop rdi"); b("4883EC08", "sub rsp, 8 (alignment pad: depth is odd)")
    relo("E8", f, "call f"); b("4883C408", "add rsp, 8")
    movrbx(); pop(); b("4801D8", "add rax, rbx"); retjmp("m_epi"); label("m_epi"); epi(); finish()

    start("call-alignment-no-pad-even", S["call-alignment-no-pad-even"]); f = off
    pro(1); spill(0, 0); loadl(0); retjmp("f_epi"); label("f_epi"); epi()
    pro(0); imm(1); push(); imm(2); push()
    imm(3); push(); b("5F", "pop rdi"); relo("E8", f, "call f (depth 2: no pad)")
    movrbx(); pop(); b("4801D8", "add rax, rbx")
    movrbx(); pop(); b("4801D8", "add rax, rbx"); retjmp("m_epi"); label("m_epi"); epi(); finish()

    start("call-nested-in-args", S["call-nested-in-args"]); f = off
    pro(1); spill(0, 0); loadl(0); retjmp("f_epi"); label("f_epi"); epi()
    g = off
    pro(2); spill(0, 0); spill(1, 1); loadl(1); retjmp("g_epi"); label("g_epi"); epi()
    pro(0)
    imm(1); push()                      # depth 1
    imm(2); push(); b("5F", "pop rdi"); b("4883EC08", "sub rsp, 8 (pad: depth 1)")
    relo("E8", f, "call f"); b("4883C408", "add rsp, 8"); push()
    b("5E", "pop rsi"); b("5F", "pop rdi"); relo("E8", g, "call g (depth 0)")
    retjmp("m_epi"); label("m_epi"); epi(); finish()

    start("call-forward", S["call-forward"])
    pro(0); imm(5); push(); b("5F", "pop rdi"); rel("E8", "later", "call later (forward, patched at its definition)")
    retjmp("m_epi"); label("m_epi"); epi()
    label("later"); pro(1); spill(0, 0); loadl(0); retjmp("l_epi"); label("l_epi"); epi(); finish()

    start("call-recursive", S["call-recursive"]); m = off
    pro(1); spill(0, 0)
    bin_li(0, 0, SET(4, "e"))
    test(); rel("0F84", "l1", "jz l1"); imm(0); retjmp(""); label("l1")
    bin_li(0, 1, SUB); push(); b("5F", "pop rdi")
    relo("E8", m, "call main (self)"); retjmp(""); ret_epilogue(); finish()

    start("expr-stmt-call", S["expr-stmt-call"]); f = off
    pro(0); imm(1); retjmp("f_epi"); label("f_epi"); epi()
    pro(0); relo("E8", f, "call f"); imm(0); retjmp("m_epi"); label("m_epi"); epi(); finish()

    # ---------------------------------------------------------------------------------------- intrinsics
    start("intr-load-u8", S["intr-load-u8"]); pro(1); spill(0, 0); loadl(0); b("0FB600", "movzx eax, byte ptr [rax]"); retjmp(""); ret_epilogue(); finish()
    start("intr-load-i64", S["intr-load-i64"]); pro(1); spill(0, 0); loadl(0); b("488B00", "mov rax, [rax]"); retjmp(""); ret_epilogue(); finish()

    start("intr-store-u8", S["intr-store-u8"]); pro(2); spill(0, 0); spill(1, 1)
    loadl(0); push(); loadl(1); b("4889C2", "mov rdx, rax"); pop(); b("8810", "mov [rax], dl")
    imm(0); retjmp(""); ret_epilogue(); finish()

    start("intr-store-i64", S["intr-store-i64"]); pro(2); spill(0, 0); spill(1, 1)
    loadl(0); push(); loadl(1); b("4889C2", "mov rdx, rax"); pop(); b("488910", "mov [rax], rdx")
    imm(0); retjmp(""); ret_epilogue(); finish()

    start("intr-addr-of", S["intr-addr-of"]); pro(3); spill(0, 0); spill(1, 1)
    leal(1); storel(2); imm(0); retjmp(""); ret_epilogue(); finish()

    sysprog("sys-read", "3 4 5", "", "B800000000~mov eax, 0|0F05~syscall")
    sysprog("sys-write", "1 4 5", "", "B801000000~mov eax, 1|0F05~syscall")
    sysprog("sys-close", "3", "", "B803000000~mov eax, 3|0F05~syscall")
    sysprog("sys-exit", "7", "", "B8E7000000~mov eax, 231|0F05~syscall")
    sysprog("sys-open", "1 2 3", "4989D2~mov r10, rdx|4889F2~mov rdx, rsi|4889FE~mov rsi, rdi",
            "48C7C79CFFFFFF~mov rdi, -100|B801010000~mov eax, 257|0F05~syscall")
    sysprog("sys-mmap", "4096", "4889FE~mov rsi, rdi",
            "B809000000~mov eax, 9|31FF~xor edi, edi|BA03000000~mov edx, 3|41BA22000000~mov r10d, 0x22|49C7C0FFFFFFFF~mov r8, -1|4531C9~xor r9d, r9d|0F05~syscall")

    # ---------------------------------------------------------------------------------------- string / buf addresses
    # NOTE: function-name literals ($fn:"main") are given back to the data region, so the first program string literal
    # starts at data offset 0.  The movabs placeholder keeps the user length independent of the address value.
    start("string-literal-address", S["string-literal-address"]); pro(1)
    b("48B8" le64(0), "mov rax, <rodata vaddr + 0>  [FIX_RODATA]")
    storel(0); imm(0); retjmp(""); ret_epilogue()
    layout(off - PRELUDE_LEN, 4)
    LH[3] = "48B8" le64(RV + 0)
    finish()

    start("string-two-literals", S["string-two-literals"]); pro(1)
    b("48B8" le64(0), "mov rax, <rodata vaddr + 0> [FIX_RODATA]"); storel(0)
    b("48B8" le64(0), "mov rax, <rodata vaddr + 4> [FIX_RODATA]"); storel(0)
    imm(0); retjmp(""); ret_epilogue()
    layout(off - PRELUDE_LEN, 4 + 3)
    LH[3] = "48B8" le64(RV + 0)
    LH[5] = "48B8" le64(RV + 4)
    finish()

    start("buf-address", S["buf-address"]); pro(1)
    b("48B8" le64(0), "mov rax, <bss vaddr + 0> [FIX_BSS]"); storel(0)
    b("48B8" le64(0), "mov rax, <bss vaddr + 16> [FIX_BSS]"); storel(0)
    imm(0); retjmp(""); ret_epilogue()
    layout(off - PRELUDE_LEN, 0)
    LH[3] = "48B8" le64(BV + 0)
    LH[5] = "48B8" le64(BV + 16)
    finish()

    start("buf-large-offset-align16", S["buf-large-offset-align16"]); pro(1)
    b("48B8" le64(0), "mov rax, <bss vaddr + 48> [FIX_BSS]"); storel(0)
    imm(0); retjmp(""); ret_epilogue()
    layout(off - PRELUDE_LEN, 0)
    LH[3] = "48B8" le64(BV + 48)
    finish()

    # ---------------------------------------------------------------------------------------- composite shapes
    start("compose-hash-loop", S["compose-hash-loop"]); f = off
    pro(4); spill(0, 0); spill(1, 1)
    imm(5); storel(2); imm(0); storel(3)
    label("head")
    bin_ll(3, 1, SET(12, "l"))
    test(); rel("0F84", "exit", "jz exit")
    # (h ^ load_u8(buf + i)) * 3
    loadl(2); push()
    bin_ll(0, 3, ADD); b("0FB600", "movzx eax, byte ptr [rax]")
    movrbx(); pop(); b("4831D8", "xor rax, rbx")
    tail_i(3, "480FAFC3~imul rax, rbx"); storel(2)
    bin_li(3, 1, ADD); storel(3)
    rel("E9", "head", "jmp head")
    label("exit"); loadl(2); retjmp("h_epi"); label("h_epi"); epi()
    pro(0); imm(0); push(); imm(0); push(); b("5E", "pop rsi"); b("5F", "pop rdi"); relo("E8", f, "call hash")
    retjmp("m_epi"); label("m_epi"); epi(); finish()

    # ---------------------------------------------------------------------------------------- narrowing, typing, void return, block scope
    start("narrow-uint8-var", S["narrow-uint8-var"]); pro(1); imm(300); narrow("uint8"); storel(0); loadl(0); retjmp(""); ret_epilogue(); finish()

    start("narrow-bool-var", S["narrow-bool-var"]); pro(2); spill(0, 0)
    loadl(0); narrow("bool"); storel(1)
    bin_li(0, 1, ADD); narrow("bool"); storel(1)
    loadl(1); retjmp(""); ret_epilogue(); finish()

    start("narrow-ret-uint8", S["narrow-ret-uint8"]); f = off
    pro(1); spill(0, 0)
    bin_li(0, 1, ADD); narrow("uint8"); retjmp("f_epi"); label("f_epi"); epi()
    pro(0); imm(255); push(); b("5F", "pop rdi"); relo("E8", f, "call f"); retjmp("m_epi"); label("m_epi"); epi(); finish()

    start("narrow-ret-bool", S["narrow-ret-bool"]); f = off
    pro(1); spill(0, 0); loadl(0); narrow("bool"); retjmp("f_epi"); label("f_epi"); epi()
    pro(0); imm(9); push(); b("5F", "pop rdi"); relo("E8", f, "call f"); retjmp("m_epi"); label("m_epi"); epi(); finish()

    start("narrow-field-uint8", S["narrow-field-uint8"]); pro(2); spill(0, 0); spill(1, 1)
    loadl(1); narrow("uint8"); b("4889C1", "mov rcx, rax"); loadl(0); b("48894808", "mov [rax+8], rcx")
    loadl(0); b("488B4008", "mov rax, [rax+8]"); retjmp(""); ret_epilogue(); finish()

    start("narrow-params-uint8-bool", S["narrow-params-uint8-bool"]); pro(3)
    spill(0, 0); loadl(0); narrow("uint8"); storel(0)
    spill(1, 1); loadl(1); narrow("bool"); storel(1)
    spill(2, 2)
    loadl(2); retjmp(""); ret_epilogue(); finish()

    start("void-fn-returns-zero", S["void-fn-returns-zero"]); pro(0)
    imm(77); tail_i(1, ADD)
    label("epi"); voidret(); epi(); finish()

    start("void-fn-ret-jumps-to-xor", S["void-fn-ret-jumps-to-xor"]); pro(1); spill(0, 0)
    loadl(0); test(); rel("0F84", "after", "jz after-if"); rel("E9", "epi", "jmp epilogue ($ret;)"); label("after")
    imm(5); storel(0)
    label("epi"); voidret(); epi(); finish()

    start("lit-adopts-unsigned-compare", S["lit-adopts-unsigned-compare"]); pro(1); spill(0, 0)
    bin_il(5, 0, SET(2, "b")); retjmp(""); ret_epilogue(); finish()

    start("lit-adopts-unsigned-div", S["lit-adopts-unsigned-div"]); pro(1); spill(0, 0)
    bin_il(7, 0, "DIVU"); retjmp(""); ret_epilogue(); finish()

    start("lit-lit-stays-literal-then-adopts", S["lit-lit-stays-literal-then-adopts"]); pro(1); spill(0, 0)
    imm(1); tail_i(2, ADD)
    tail_l(0, SET(2, "b")); retjmp(""); ret_epilogue(); finish()

    start("ptr-difference-is-signed", S["ptr-difference-is-signed"]); pro(2); spill(0, 0); spill(1, 1)
    bin_ll(0, 1, SUB)
    tail_i(0, SET(12, "l")); retjmp(""); ret_epilogue(); finish()

    start("ptr-compare-unsigned", S["ptr-compare-unsigned"]); pro(2); spill(0, 0); spill(1, 1)
    bin_ll(0, 1, SET(2, "b")); retjmp(""); ret_epilogue(); finish()

    start("unary-neg-bool-is-int64", S["unary-neg-bool-is-int64"]); pro(1); spill_typed(0, 0, "bool")
    loadl(0); b("48F7D8", "neg rax")
    tail_i(0, SET(12, "l")); retjmp(""); ret_epilogue(); finish()

    start("block-scope-slots-not-reused", S["block-scope-slots-not-reused"]); pro(2)
    imm(1); test(); rel("0F84", "l1", "jz l1"); imm(1); storel(0); label("l1")
    imm(1); test(); rel("0F84", "l2", "jz l2"); imm(2); storel(1); label("l2")
    imm(0); retjmp(""); ret_epilogue(); finish()

    start("fn-name-not-in-rodata", S["fn-name-not-in-rodata"]); pro(0)
    b("48B8" le64(0), "mov rax, <rodata vaddr + 0> [FIX_RODATA]"); retjmp(""); ret_epilogue()
    layout(off - PRELUDE_LEN, 2)
    LH[3] = "48B8" le64(RV + 0)
    finish()

    start("buf-declared-after-use-same-offsets", S["buf-declared-after-use-same-offsets"]); pro(1)
    b("48B8" le64(0), "mov rax, <bss vaddr + 48> [FIX_BSS]"); storel(0)
    imm(0); retjmp(""); ret_epilogue()
    layout(off - PRELUDE_LEN, 0)
    LH[3] = "48B8" le64(BV + 48)
    finish()

    start("struct-pointer-difference-is-signed", S["struct-pointer-difference-is-signed"]); pro(2); spill(0, 0); spill(1, 1)
    bin_ll(0, 1, SUB)
    tail_i(0, SET(12, "l")); retjmp(""); ret_epilogue(); finish()

    start("struct-compare-unsigned", S["struct-compare-unsigned"]); pro(2); spill(0, 0); spill(1, 1)
    bin_ll(0, 1, SET(2, "b")); retjmp(""); ret_epilogue(); finish()

    print ncases, "cases"
}
