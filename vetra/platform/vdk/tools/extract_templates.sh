#!/bin/sh
# extract_templates.sh : derive the code-generation template table of the primitive compiler.
#
# For every Vetra-0 construct (all rows of sections A and B of docs/vetra/x86_64/1-seed-contract.md plus the statement forms:
# if, else, while, break, continue, ret, calls with zero to six arguments with and without the alignment pad, struct field
# load and store, buffer and string addresses, intrinsic sequences, void and non-void epilogues, narrowing, signed and
# unsigned comparisons, division blocks) a micro-program is compiled with the DEBUG primitive compiler and --dump-code. The
# bytes emitted after the fixed runtime prelude are recorded in platform/vdk/compiler/spec/primitive_templates.table, with the
# disassembly (objdump) beside each row as comment lines. The table is the oracle of the bootstrap compiler's code generator.
#
# Usage:  sh extract_templates.sh [--check] [--out FILE] [--stdout]
#   (no option)  regenerate platform/vdk/compiler/spec/primitive_templates.table
#   --check      regenerate into a scratch file and require its data lines to equal the committed table (disassembly
#                comment lines may differ between binutils versions and are only reported)
#   --out FILE / --stdout   as in extract_messages.sh
#   env PRIMITIVE_DEBUG=<debug binary>   default: built with platform/vdk/seed/build.sh debug into a scratch directory
# Determinism: every micro-program is compiled twice (the second time under env -i from another directory); any difference
# between the two runs, or a program that does not compile, is an error. POSIX sh + awk + binutils (objdump) only.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
DEFAULT_OUT=$VETRA/platform/vdk/compiler/spec/primitive_templates.table
MODE=write
OUT=$DEFAULT_OUT
while [ $# -gt 0 ]; do
    case $1 in
        --check) MODE=check ;;
        --stdout) MODE=stdout ;;
        --out) shift; OUT=$1 ;;
        *) echo "usage: extract_templates.sh [--check] [--out FILE] [--stdout]" >&2; exit 2 ;;
    esac
    shift
done
case ${TMPDIR:-} in "") TMPDIR=/tmp ;; esac
W=$(mktemp -d "$TMPDIR/extract-templates.XXXXXX") || exit 99
trap 'rm -rf "$W"' EXIT
trap 'exit 130' INT TERM
export LC_ALL=C

if [ -z "${PRIMITIVE_DEBUG:-}" ]; then
    PRIMITIVE_DEBUG=$(sh "$VETRA/platform/vdk/seed/build.sh" debug "$W/build") || { echo "extract_templates: debug build failed" >&2; exit 99; }
fi
[ -x "$PRIMITIVE_DEBUG" ] || { echo "extract_templates: no debug compiler at $PRIMITIVE_DEBUG" >&2; exit 99; }
command -v objdump >/dev/null 2>&1 || { echo "extract_templates: objdump not found" >&2; exit 99; }

# the runtime prelude every program starts with (start stub + trap routine); checked on every row
PRELUDE=488b3c24488d742408e8________4889c7b8e70000000f05bf02000000488d3518000000ba21000000b8010000000f05bf01000000b8e70000000f0576657472613a2072756e74696d652074726170202861726974686d65746963290a
PRELUDE_BYTES=93

# ============================================================================================================
# construct definitions
#   "## name" starts a row; optional header lines:  seed: HEX (seed-table bytes, xx = any byte; '-' = none)
#   base: row name (the delta column is the part of the row that differs from that row's bytes)   note: text
#   everything after the header lines up to the next "##" is the micro-program
# ============================================================================================================
cat > "$W/constructs.def" <<'DEFS_EOF'
## prelude_only_minimal
note: smallest program: prologue, zero return, epilogue; the bytes before this are the fixed runtime prelude
$fn:"main"() -> int64 { $ret 0; }

## literal_imm64
seed: 48 B8 88 77 66 55 44 33 22 11
base: literal_zero
note: literal above 2^32 (or a negative one that does not fit simm32) is mov rax,imm64; the 8 value bytes are little endian
$fn:"main"() -> int64 { $ret 0x1122334455667788; }

## literal_imm32
seed: B8 78 56 34 12
base: literal_zero
note: literal 0..2^32-1 is mov eax,imm32 (zero extends); 4 value bytes little endian
$fn:"main"() -> int64 { $ret 0x12345678; }

## literal_zero
seed: B8 00 00 00 00
note: zero literal is mov eax,0 (not xor)
$fn:"main"() -> int64 { $ret 0; }

## literal_simm32_wrapped_hex
seed: 48 C7 C0 FB FF FF FF
base: literal_zero
note: a value that wraps to a negative number inside the int32 range is mov rax,simm32 (sign extended); 4 value bytes little endian
$fn:"main"() -> int64 { $ret 0xFFFFFFFFFFFFFFFB; }

## literal_simm32_negative
base: literal_zero
note: the source form -5 is the literal 5 followed by unary minus (mov eax,5; neg rax), not the simm32 form of the seed table
$fn:"main"() -> int64 { $ret -5; }

## literal_u32_max
base: literal_zero
note: 0xFFFFFFFF is the largest value of the imm32 form
$fn:"main"() -> int64 { $ret 0xFFFFFFFF; }

## literal_two_pow_32
base: literal_zero
note: first value that needs the imm64 form
$fn:"main"() -> int64 { $ret 0x100000000; }

## literal_all_ones
base: literal_zero
note: 0xFFFFFFFFFFFFFFFF wraps to -1 and uses the simm32 form
$fn:"main"() -> int64 { $ret 0xFFFFFFFFFFFFFFFF; }

## literal_int64_min
base: literal_zero
note: 0x8000000000000000 needs the imm64 form
$fn:"main"() -> int64 { $ret 0x8000000000000000; }

## literal_true_false
base: literal_zero
note: true is mov eax,1 and false mov eax,0
$fn:"main"() -> int64 { $var: bool t <- true; $var: bool f <- false; $ret 0; }

## two_params_first
base: prelude_only_minimal
note: two parameters spilled to slots 0 and 1, the first returned; common base of the binary operator rows
$fn:"main"(int64 a, int64 b) -> int64 { $ret a; }

## param_return
base: prelude_only_minimal
note: first parameter spilled to slot 0 (mov [rbp-8],rdi) and loaded back; slot disp = -8*(1+slot) as disp8; prologue imm32 = frame size rounded up to 16
$fn:"main"(int64 a) -> int64 { $ret a; }

## binary_add
seed: 48 01 D8
base: two_params_first
note: left operand pushed, right evaluated into rax then mov rbx,rax, left popped into rax, op rax,rbx; slots only change the disp8 bytes
$fn:"main"(int64 a, int64 b) -> int64 { $ret a + b; }

## binary_sub
seed: 48 29 D8
base: two_params_first
note: as binary_add with sub
$fn:"main"(int64 a, int64 b) -> int64 { $ret a - b; }

## binary_mul
seed: 48 0F AF C3
base: two_params_first
note: as binary_add with imul rax,rbx
$fn:"main"(int64 a, int64 b) -> int64 { $ret a * b; }

## binary_and
seed: 48 21 D8
base: two_params_first
note: as binary_add with and
$fn:"main"(int64 a, int64 b) -> int64 { $ret a & b; }

## binary_or
seed: 48 09 D8
base: two_params_first
note: as binary_add with or
$fn:"main"(int64 a, int64 b) -> int64 { $ret a | b; }

## binary_xor
seed: 48 31 D8
base: two_params_first
note: as binary_add with xor
$fn:"main"(int64 a, int64 b) -> int64 { $ret a ^ b; }

## shift_left
seed: 48 D3 E0
base: two_params_first
note: count moved from rbx to rcx (mov rcx,rbx) then shl rax,cl; the operand sequence is that of binary_add
$fn:"main"(int64 a, int64 b) -> int64 { $ret a <&s b; }

## shift_right_logical_uint64
seed: 48 D3 E8
base: two_params_first
note: as shift_left with shr rax,cl (uint64 left operand)
$fn:"main"(uint64 a, uint64 b) -> int64 { $ret a >&s b; }

## shift_right_logical_uint8
seed: 48 D3 E8
base: two_params_first
note: as shift_left with shr rax,cl (uint8 left operand); the uint8 parameters are narrowed after their spills
$fn:"main"(uint8 a, uint8 b) -> int64 { $ret a >&s b; }

## shift_right_arithmetic_int64
seed: 48 D3 F8
base: two_params_first
note: as shift_left with sar rax,cl (int64 left operand)
$fn:"main"(int64 a, int64 b) -> int64 { $ret a >&s b; }

## unary_neg
seed: 48 F7 D8
base: param_return
note: neg rax
$fn:"main"(int64 a) -> int64 { $ret -a; }

## unary_not
seed: 48 F7 D0
base: param_return
note: not rax
$fn:"main"(int64 a) -> int64 { $ret ~a; }

## unary_logical_not
seed: 48 85 C0 0F 94 C0 0F B6 C0
base: param_return
note: test rax,rax; sete al; movzx eax,al
$fn:"main"(int64 a) -> int64 { $ret !a; }

## unary_neg_bool_is_int64
base: param_return
note: unary minus on bool or uint8 yields int64 (signed compare follows)
$fn:"main"(bool b) -> int64 { $ret (-b) < 0; }

## compare_equal
seed: 48 39 D8 0F 94 C0 0F B6 C0
base: two_params_first
note: cmp rax,rbx then sete al; movzx eax,al
$fn:"main"(int64 a, int64 b) -> int64 { $ret a == b; }

## compare_not_equal
seed: 48 39 D8 0F 95 C0 0F B6 C0
base: two_params_first
note: setne
$fn:"main"(int64 a, int64 b) -> int64 { $ret a != b; }

## compare_less_signed
seed: 0F 9C C0 0F B6 C0
base: two_params_first
note: setl
$fn:"main"(int64 a, int64 b) -> int64 { $ret a < b; }

## compare_less_equal_signed
seed: 0F 9E C0 0F B6 C0
base: two_params_first
note: setle
$fn:"main"(int64 a, int64 b) -> int64 { $ret a <= b; }

## compare_greater_signed
seed: 0F 9F C0 0F B6 C0
base: two_params_first
note: setg
$fn:"main"(int64 a, int64 b) -> int64 { $ret a > b; }

## compare_greater_equal_signed
seed: 0F 9D C0 0F B6 C0
base: two_params_first
note: setge
$fn:"main"(int64 a, int64 b) -> int64 { $ret a >= b; }

## compare_less_unsigned
seed: 0F 92 C0 0F B6 C0
base: two_params_first
note: setb for uint64 left operands
$fn:"main"(uint64 a, uint64 b) -> int64 { $ret a < b; }

## compare_less_equal_unsigned
base: two_params_first
note: setbe
$fn:"main"(uint64 a, uint64 b) -> int64 { $ret a <= b; }

## compare_greater_unsigned
base: two_params_first
note: seta
$fn:"main"(uint64 a, uint64 b) -> int64 { $ret a > b; }

## compare_greater_equal_unsigned
seed: 0F 93 C0 0F B6 C0
base: two_params_first
note: setae
$fn:"main"(uint64 a, uint64 b) -> int64 { $ret a >= b; }

## compare_less_pointer_unsigned
base: two_params_first
note: ptr operands compare unsigned
$fn:"main"(ptr a, ptr b) -> int64 { $ret a < b; }

## compare_less_uint8_unsigned
base: two_params_first
note: uint8 operands compare unsigned
$fn:"main"(uint8 a, uint8 b) -> int64 { $ret a < b; }

## compare_equal_bool
base: two_params_first
note: bool operands compare equal like integers
$fn:"main"(bool a, bool b) -> int64 { $ret a == b; }

## compare_literal_adopts_unsigned
base: param_return
note: a literal adopts the unsigned type of the other operand, so the compare is setb
$fn:"main"(uint64 a) -> int64 { $ret 5 < a; }

## compare_negative_literal_with_uint8_unsigned
base: param_return
note: a negative literal compared with uint8 compares unsigned
$fn:"main"(uint8 a) -> int64 { $ret a < -1; }

## pointer_difference_signed
base: two_params_first
note: ptr - ptr is an int64 distance, so a following compare is signed
$fn:"main"(ptr a, ptr b) -> int64 { $ret (a - b) < 0; }

## pointer_plus_integer
base: two_params_first
note: ptr + int is an ordinary add
$fn:"main"(ptr a, int64 n) -> ptr { $ret a + n; }

## logical_and
seed: 48 85 C0
base: two_params_first
note: test rax,rax then forced near jcc rel32 (target = end of the right operand); value normalised to 0/1
$fn:"main"(int64 a, int64 b) -> int64 { $ret a && b; }

## logical_or
seed: 48 85 C0
base: two_params_first
note: test rax,rax then forced near jcc rel32 over the right operand
$fn:"main"(int64 a, int64 b) -> int64 { $ret a || b; }

## divide_floor_signed
seed: 48 99 48 F7 FB
base: two_params_first
note: zero-divisor and INT64_MIN//-1 checks (jcc to rt_trap, rel32 depends on the distance to the trap routine), cqo; idiv rbx, floor fix-up
$fn:"main"(int64 a, int64 b) -> int64 { $ret a // b; }

## divide_floor_fixup_sign_test
seed: 48 85 D2 48 89 D1 48 31 D9
note: sub-sequence of divide_floor_signed: the compiler puts a jz (74 rel8) between the test and the xor/jns, the seed table lists the three instructions back to back
$fn:"main"(int64 a, int64 b) -> int64 { $ret a // b; }

## divide_floor_fixup_adjust
seed: 48 FF C8 48 01 DA
note: quotient decrement and remainder adjust of the floor fix-up, inside divide_floor_signed (the modulo form follows it with mov rax,rdx)
$fn:"main"(int64 a, int64 b) -> int64 { $ret a % b; }

## divide_unsigned
base: two_params_first
note: uint64 left operand: xor edx,edx; div rbx with only the zero-divisor check
$fn:"main"(uint64 a, uint64 b) -> int64 { $ret a // b; }

## modulo_signed
base: two_params_first
note: same block as divide_floor_signed, result taken from rdx
$fn:"main"(int64 a, int64 b) -> int64 { $ret a % b; }

## modulo_unsigned
base: two_params_first
note: div with remainder from rdx
$fn:"main"(uint64 a, uint64 b) -> int64 { $ret a % b; }

## divide_by_literal
base: param_return
note: no special casing of literal divisors: the same checks are emitted
$fn:"main"(int64 a) -> int64 { $ret a // 2; }

## intrinsic_load_u8
seed: 0F B6 04 08
base: two_params_first
note: p + i form is add rax,rbx then movzx eax,byte ptr [rax] (0F B6 00); the seed table lists the [rax+rcx] form, which the compiler does not use
$fn:"main"(ptr p, int64 i) -> int64 { $ret load_u8(p + i); }

## intrinsic_store_u8
seed: 88 14 08
base: two_params_first
note: value moved to rdx (mov rdx,rax), pointer popped into rax, mov byte ptr [rax],dl (88 10); the seed table lists the [rax+rcx] form 88 14 08, which the compiler does not use
$fn:"main"(ptr p, int64 v) -> int64 { store_u8(p, v); $ret 0; }

## intrinsic_load_i64
seed: 48 8B 00
base: param_return
note: mov rax,qword ptr [rax]
$fn:"main"(ptr p) -> int64 { $ret load_i64(p); }

## intrinsic_store_i64
seed: 48 89 10
base: two_params_first
note: mov qword ptr [rax],rdx
$fn:"main"(ptr p, int64 v) -> int64 { store_i64(p, v); $ret 0; }

## intrinsic_addr_of
seed: 48 8D 45 F0
base: two_params_first
note: lea rax,[rbp-disp]; disp = -8*(1+slot) of the named local
$fn:"main"(int64 a, int64 b) -> int64 { $var: ptr p <- addr_of(b); $ret 0; }

## local_load_disp8
seed: 48 8B 45 F8
base: prelude_only_minimal
note: mov rax,[rbp-8*(1+slot)] with disp8 for slots 0..15
$fn:"main"(int64 a) -> int64 { $ret a; }

## local_store_disp8
seed: 48 89 45 F8
base: param_return
note: mov [rbp-8*(1+slot)],rax with disp8
$fn:"main"(int64 a) -> int64 { a <- 5; $ret a; }

## local_variable_declaration
base: prelude_only_minimal
note: declaration with initialiser evaluates the expression and stores it into the next free slot
$fn:"main"() -> int64 { $var: int64 x <- 7; $ret x; }

## local_load_disp32
seed: 48 8B 85 xx FF FF FF
note: slots from 16 up use disp32 (-8*(1+slot) as 32-bit, here slot 16 = -136); the seed table shows the same form for slot 24 (-200), so the seed bytes are matched with a wildcard displacement byte
$fn:"main"() -> int64 {
    $var: int64 v0 <- 1; $var: int64 v1 <- 2; $var: int64 v2 <- 3; $var: int64 v3 <- 4;
    $var: int64 v4 <- 5; $var: int64 v5 <- 6; $var: int64 v6 <- 7; $var: int64 v7 <- 8;
    $var: int64 v8 <- 9; $var: int64 v9 <- 10; $var: int64 v10 <- 11; $var: int64 v11 <- 12;
    $var: int64 v12 <- 13; $var: int64 v13 <- 14; $var: int64 v14 <- 15; $var: int64 v15 <- 16;
    $var: int64 v16 <- 17;
    $ret v16;
}

## local_store_disp32
note: store form of slot 16 and above
$fn:"main"() -> int64 {
    $var: int64 v0 <- 1; $var: int64 v1 <- 2; $var: int64 v2 <- 3; $var: int64 v3 <- 4;
    $var: int64 v4 <- 5; $var: int64 v5 <- 6; $var: int64 v6 <- 7; $var: int64 v7 <- 8;
    $var: int64 v8 <- 9; $var: int64 v9 <- 10; $var: int64 v10 <- 11; $var: int64 v11 <- 12;
    $var: int64 v12 <- 13; $var: int64 v13 <- 14; $var: int64 v14 <- 15; $var: int64 v15 <- 16;
    $var: int64 v16 <- 17;
    v16 <- 99;
    $ret 0;
}

## frame_nine_slots_rounds_to_eighty
note: nine slots = 72 bytes, the prologue imm32 is rounded up to 80 (16-byte alignment)
$fn:"main"() -> int64 {
    $var: int64 v0 <- 1; $var: int64 v1 <- 2; $var: int64 v2 <- 3; $var: int64 v3 <- 4;
    $var: int64 v4 <- 5; $var: int64 v5 <- 6; $var: int64 v6 <- 7; $var: int64 v7 <- 8;
    $var: int64 v8 <- 9;
    $ret v8;
}

## block_scope_slots_not_reused
note: a name declared in a closed block is gone but its slot is not reused (the next declaration takes a fresh slot)
$fn:"main"() -> int64 { $if (1) { $var: int64 a <- 1; } $if (1) { $var: int64 b <- 2; } $ret 0; }

## buffer_address
seed: 49 8D 44 0D 00
note: a $buf name is mov rax,imm64 with a bss fix-up; the imm64 is the final bss address of that buffer (depends on code size and on the sizes of earlier buffers, 16-byte aligned); the seed table lists a lea off r13 which the compiler does not use
$buf[uint8:10] b1;
$buf[uint8:5] b2;
$fn:"main"() -> int64 { $var: ptr p <- b1; p <- b2; $ret 0; }

## buffer_declared_after_use
note: buffers may be used before their declaration; offsets are by declaration order
$fn:"main"() -> int64 { $var: ptr p <- later; $ret 0; }
$buf[uint8:32] later;

## buffer_large_offset_aligned
note: buffer offsets are aligned to 16 bytes
$buf[uint8:17] first;
$buf[uint8:1] second;
$fn:"main"() -> int64 { $var: ptr p <- second; $ret 0; }

## string_literal_address
note: a string literal is mov rax,imm64 with a rodata fix-up; the imm64 is the final address of the NUL-terminated bytes (depends on code size and on the literals before it)
$fn:"main"() -> int64 { $var: ptr s <- "abc"; $ret 0; }

## string_two_literals
note: literals are laid out in lexing order
$fn:"main"() -> int64 { $var: ptr a <- "abc"; $var: ptr b <- "de"; $ret 0; }

## struct_field_load
seed: 48 8B 40 18
base: param_return
note: mov rax,qword ptr [rax+8*index] with disp8 for small indexes
$struct: P { int64 x; int64 y; int64 z; int64 w; }
$fn:"main"(P p) -> int64 { $ret p.w; }

## struct_field_store
base: param_return
note: value moved to rcx (mov rcx,rax), struct pointer loaded into rax, mov [rax+8*index],rcx; disp8 for small field indexes
$struct: P { int64 x; int64 y; int64 z; }
$fn:"main"(P p) -> int64 { p.z <- 5; $ret 0; }

## struct_field_read_write
base: param_return
note: read of one field combined with a write of another
$struct: P { int64 x; int64 y; int64 z; }
$fn:"main"(P p) -> int64 { p.z <- p.y + 1; $ret p.x; }

## struct_field_disp32
note: field index 16 and above uses a disp32 field displacement
$struct: Big { int64 f0; int64 f1; int64 f2; int64 f3; int64 f4; int64 f5; int64 f6; int64 f7; int64 f8; int64 f9; int64 f10; int64 f11; int64 f12; int64 f13; int64 f14; int64 f15; int64 f16; int64 f17; int64 f18; int64 f19; }
$fn:"main"(Big p) -> int64 { p.f19 <- 1; $ret p.f16; }

## function_prologue_epilogue_nonvoid
seed: 55 48 89 E5 48 83 EC 40
note: push rbp; mov rbp,rsp; sub rsp,imm32 (always the 7-byte form 48 81 EC imm32 with the frame size rounded up to 16, patched at the end of the function); every $ret is the value in rax then jmp rel32 to the epilogue (rel32 is zero when the epilogue follows); epilogue leave; ret; the seed table lists sub rsp,imm8
$fn:"main"() -> int64 { $ret 1; }

## function_epilogue_leave_ret
seed: C9 C3
$fn:"main"() -> int64 { $ret 1; }

## function_void_end
base: prelude_only_minimal
note: a void function (including main) falls off the end into xor eax,eax and returns 0
$fn:"main"() { 77 + 1; }

## function_void_ret_jumps_to_zeroing
note: $ret; in a void function is a jmp rel32 to the xor eax,eax before the epilogue
$fn:"main"(int64 a) { $if (a) { $ret; } a <- 5; }

## argument_spill_one
note: parameters are spilled in SysV order into consecutive slots
$fn:"main"(int64 a) -> int64 { $ret 0; }

## argument_spill_three
seed: 48 89 7D F8 48 89 75 F0 48 89 55 E8
note: rdi, rsi, rdx to slots 0, 1, 2
$fn:"main"(int64 a, int64 b, int64 c) -> int64 { $ret 0; }

## argument_spill_six
note: rdi rsi rdx rcx r8 r9 (r8 and r9 need the REX.R form 4C 89 ..)
$fn:"main"(int64 a, int64 b, int64 c, int64 d, int64 e, int64 f) -> int64 { $ret f; }

## push_pop_temporary
seed: 50 59
base: two_params_first
note: operand temporaries use push rax / pop rax with mov rbx,rax; pop rcx is used for shift counts and call arguments pop into rdi..r9
$fn:"main"(int64 a, int64 b) -> int64 { $ret (a + b) * (a - b); }

## call_no_arguments
seed: E8 xx xx xx xx
base: prelude_only_minimal
note: call rel32 (target - (site + 4)); callee defined earlier or later changes only the rel32 value
$fn:"f"() -> int64 { $ret 7; }
$fn:"main"() -> int64 { $ret f(); }

## call_one_argument
note: argument evaluated, pushed, popped into rdi
$fn:"f"(int64 a) -> int64 { $ret a; }
$fn:"main"() -> int64 { $ret f(5); }

## call_two_arguments
$fn:"f"(int64 a, int64 b) -> int64 { $ret a; }
$fn:"main"() -> int64 { $ret f(1, 2); }

## call_three_arguments
$fn:"f"(int64 a, int64 b, int64 c) -> int64 { $ret a; }
$fn:"main"() -> int64 { $ret f(1, 2, 3); }

## call_four_arguments
$fn:"f"(int64 a, int64 b, int64 c, int64 d) -> int64 { $ret a; }
$fn:"main"() -> int64 { $ret f(1, 2, 3, 4); }

## call_five_arguments
$fn:"f"(int64 a, int64 b, int64 c, int64 d, int64 e) -> int64 { $ret a; }
$fn:"main"() -> int64 { $ret f(1, 2, 3, 4, 5); }

## call_six_arguments
note: arguments are evaluated left to right and popped in reverse into r9, r8, rcx, rdx, rsi, rdi
$fn:"f"(int64 a, int64 b, int64 c, int64 d, int64 e, int64 g) -> int64 { $ret g; }
$fn:"main"() -> int64 { $ret f(1, 2, 3, 4, 5, 6); }

## call_alignment_no_pad_even_depth
note: even push depth at the call: no pad
$fn:"f"(int64 a) -> int64 { $ret a; }
$fn:"main"() -> int64 { $ret f(2); }

## call_alignment_pad_odd_depth
note: a call evaluated while one temporary is pushed is bracketed by sub rsp,8 / add rsp,8 (compile-time push-depth pad)
$fn:"f"(int64 a) -> int64 { $ret a; }
$fn:"main"() -> int64 { $ret 1 + f(2); }

## call_forward_target
note: a call before the definition: rel32 patched when the callee is defined
$fn:"main"() -> int64 { $ret later(5); }
$fn:"later"(int64 a) -> int64 { $ret a; }

## call_recursive
note: call to the function being compiled
$fn:"main"(int64 n) -> int64 { $if (n == 0) { $ret 0; } $ret main(n - 1); }

## call_nested_in_arguments
note: the pad changes with the number of pending argument temporaries
$fn:"g"(int64 a, int64 b) -> int64 { $ret a; }
$fn:"f"(int64 a) -> int64 { $ret a; }
$fn:"main"() -> int64 { $ret g(f(1), f(2)); }

## call_as_statement
note: the result of an expression statement is discarded
$fn:"f"(int64 a) -> int64 { $ret a; }
$fn:"main"() -> int64 { f(1); $ret 0; }

## call_void_function
note: calling a void function as a statement
$fn:"f"(int64 a) { a <- 1; }
$fn:"main"() -> int64 { f(1); $ret 0; }

## statement_if
seed: 0F 84 xx xx xx xx
note: condition, test rax,rax, jz rel32 over the block (forced near form 0F 84 rel32; rel32 = block length)
$fn:"main"(int64 a) -> int64 { $if (a) { a <- 1; } $ret a; }

## statement_if_else
note: jz over the then-block, jmp rel32 (E9) over the else-block
$fn:"main"(int64 a) -> int64 { $if (a) { $ret 1; } $else { $ret 2; } $ret 3; }

## statement_else_if_chain
note: chained conditions, each with its own jz and jmp to the end
$fn:"main"(int64 a) -> int64 {
    $if (a == 0) { $ret 10; }
    $else $if (a == 1) { $ret 11; }
    $else { $ret 12; }
    $ret 0;
}

## statement_while
seed: E9 xx xx xx xx
note: loop head, condition, jz rel32 to the exit, body, jmp rel32 back to the head (negative rel32)
$fn:"main"(int64 n) -> int64 { $while (n > 0) { n <- n - 1; } $ret n; }

## statement_break_continue
note: $break is jmp rel32 to the loop exit (patched), $continue is jmp rel32 to the loop head
$fn:"main"(int64 n) -> int64 {
    $while (1) {
        $if (n == 0) { $break; }
        n <- n - 1;
        $continue;
    }
    $ret n;
}

## statement_break_chain_two
note: two breaks in one loop both patch to the exit
$fn:"main"(int64 n) -> int64 { $while (1) { $if (n) { $break; } $if (n + 1) { $break; } } $ret 0; }

## statement_nested_while_break_inner
note: break leaves only the innermost loop; the loop stack restores the outer targets
$fn:"main"(int64 n) -> int64 {
    $while (n) { $while (1) { $break; } n <- n - 1; }
    $ret n;
}

## statement_assignment_to_local
base: param_return
note: assignment evaluates the right side then stores to the slot
$fn:"main"(int64 a) -> int64 { a <- a + 1; $ret a; }

## statement_return_value
note: $ret expr is mov to rax (expression result already in rax) then jmp rel32 to the epilogue
$fn:"main"(int64 a) -> int64 { $ret a; }

## statement_expression
note: expression statement leaves the value in rax and discards it
$fn:"main"() -> int64 { 77 + 1; $ret 0; }

## narrow_uint8_variable
base: param_return
note: a store into a uint8 variable narrows with movzx eax,al before the store; intermediate results are not narrowed
$fn:"main"(int64 a) -> int64 { $var: uint8 b <- a; $ret b; }

## narrow_bool_variable
base: param_return
note: a store into a bool variable normalises with test rax,rax; setne al; movzx eax,al
$fn:"main"(int64 a) -> int64 { $var: bool b <- a; b <- a + 1; $ret b; }

## narrow_uint8_field
note: a store into a uint8 struct field narrows (movzx eax,al), moves the value to rcx and stores through the struct pointer
$struct: N { int64 x; uint8 b; }
$fn:"main"(N n, int64 v) -> int64 { n.b <- v; $ret n.b; }

## narrow_parameters
note: a uint8 parameter is narrowed in place right after its spill (load, movzx eax,al, store back); a bool parameter the same way with test rax,rax; setne al; movzx eax,al
$fn:"main"(uint8 a, bool b, int64 c) -> int64 { $ret c; }

## narrow_return_uint8
note: return value of a uint8 function is narrowed before the jump to the epilogue
$fn:"f"(int64 a) -> uint8 { $ret a + 1; }
$fn:"main"() -> int64 { $ret f(255); }

## narrow_return_bool
note: return value of a bool function is normalised
$fn:"f"(int64 a) -> bool { $ret a; }
$fn:"main"() -> int64 { $ret f(2); }

## system_call_read
seed: B8 00 00 00 00 0F 05
note: arguments pushed in order and popped in reverse into rdx, rsi, rdi; then mov eax,0; syscall
$fn:"main"() -> int64 { $ret $sys_read(3, 4, 5); }

## system_call_write
seed: B8 01 00 00 00 0F 05
note: as system_call_read with mov eax,1; syscall
$fn:"main"() -> int64 { $ret $sys_write(1, 4, 5); }

## system_call_close
seed: B8 03 00 00 00 0F 05
note: one argument popped into rdi; mov eax,3; syscall
$fn:"main"() -> int64 { $ret $sys_close(3); }

## system_call_mmap
seed: B8 09 00 00 00 31 FF BA 03 00 00 00 41 BA 22 00 00 00 49 C7 C0 FF FF FF FF 45 31 C9 0F 05
note: length popped into rdi then moved to rsi (mov rsi,rdi); then eax=9, xor edi,edi, edx=3, r10d=0x22, r8=-1, xor r9d,r9d, syscall (fixed address, protection, flags, fd, offset)
$fn:"main"() -> int64 { $ret $sys_mmap(4096); }

## system_call_open
seed: 48 C7 C7 9C FF FF FF B8 01 01 00 00 0F 05
note: arguments popped in reverse into rdx, rsi, rdi, then shifted up (mov r10,rdx; mov rdx,rsi; mov rsi,rdi) and rdi = -100 (AT_FDCWD) before mov eax,257; syscall: openat is used, the seed row shows only the tail
$fn:"main"() -> int64 { $ret $sys_open(1, 2, 3); }

## system_call_exit
seed: B8 E7 00 00 00 0F 05
note: argument popped into rdi; mov eax,231; syscall
$fn:"main"() -> int64 { $ret $sys_exit(7); }

## eintr_retry_test
seed: 48 83 F8 FC 74 00
note: seed row of the compiler's own input loop; not a construct of generated programs (the generated read is the raw syscall); recorded for completeness with no micro-program
-
DEFS_EOF

# ---- parse the definitions into per-row files ---------------------------------------------------------------------------
mkdir -p "$W/rows"
awk -v dir="$W/rows" '
    /^## / { name = $2; order[++n] = name; list = list name "\n"; inprog = 0; next }
    name == "" { next }
    !inprog && /^seed: / { sub(/^seed: /, ""); print > (dir "/" name ".seed"); next }
    !inprog && /^base: / { sub(/^base: /, ""); print > (dir "/" name ".base"); next }
    !inprog && /^note: / { sub(/^note: /, ""); print > (dir "/" name ".note"); next }
    /^$/ && !inprog { next }
    { inprog = 1; print > (dir "/" name ".vtra") }
    END { for (i = 1; i <= n; i++) printf "%s\n", order[i] > (dir "/ORDER") }
' "$W/constructs.def"
# a row without a program: "-" marks "no micro-program"
for n in $(cat "$W/rows/ORDER"); do
    if [ -f "$W/rows/$n.vtra" ] && [ "$(cat "$W/rows/$n.vtra")" = "-" ]; then rm "$W/rows/$n.vtra"; : > "$W/rows/$n.none"; fi
    [ -f "$W/rows/$n.vtra" ] || [ -f "$W/rows/$n.none" ] || { echo "extract_templates: row $n has no program" >&2; exit 1; }
done

# ---- compile every program twice -------------------------------------------------------------------------------------
fail=0
mkdir -p "$W/run1" "$W/run2"
for n in $(cat "$W/rows/ORDER"); do
    [ -f "$W/rows/$n.vtra" ] || continue
    ( cd "$W/rows" && "$PRIMITIVE_DEBUG" "$n.vtra" -o "$W/run1/$n.bin" --dump-code ) > "$W/run1/$n.hex" 2> "$W/run1/$n.err" </dev/null
    rc=$?
    if [ $rc -ne 0 ]; then echo "extract_templates: $n does not compile (rc=$rc): $(head -c 200 "$W/run1/$n.err")" >&2; fail=1; continue; fi
    # second run: other working directory content, empty environment, source copied under another directory
    mkdir -p "$W/other"
    cp "$W/rows/$n.vtra" "$W/other/$n.vtra"
    ( cd "$W/other" && env -i "$PRIMITIVE_DEBUG" "$n.vtra" -o "$W/run2/$n.bin" --dump-code ) > "$W/run2/$n.hex" 2> "$W/run2/$n.err" </dev/null
    if ! cmp -s "$W/run1/$n.hex" "$W/run2/$n.hex" || ! cmp -s "$W/run1/$n.bin" "$W/run2/$n.bin"; then
        echo "extract_templates: NOT DETERMINISTIC: $n" >&2; fail=1
    fi
done
[ $fail -eq 0 ] || exit 1

# ---- hex helpers: strip prelude, delta against base, seed search -------------------------------------------------------
{
    for n in $(cat "$W/rows/ORDER"); do
        [ -f "$W/run1/$n.hex" ] || continue
        h=$(tr -d '\n ' < "$W/run1/$n.hex" | tr 'a-f' 'A-F')
        printf '%s\t%s\n' "$n" "$h"
    done
} > "$W/hex.all"

# the prelude: taken from the first row; the call rel32 inside it depends on nothing but the program (checked as prefix shape)
awk -F'\t' -v plen=$((PRELUDE_BYTES * 2)) -v pre="$(printf '%s' "$PRELUDE" | tr 'a-f' 'A-F')" '
    BEGIN { # pre has "____" where the _start call rel32 is
        for (i = 1; i <= length(pre); i++) { c = substr(pre, i, 1); mask[i] = (c == "_") ? 0 : 1 }
    }
    {
        p = substr($2, 1, plen)
        ok = (length(p) == plen)
        for (i = 1; ok && i <= plen; i++) if (mask[i] && substr(p, i, 1) != substr(pre, i, 1)) ok = 0
        if (!ok) { printf "extract_templates: row %s does not start with the runtime prelude\n", $1 > "/dev/stderr"; bad = 1 }
    }
    END { exit bad }
' "$W/hex.all" || exit 1

# ---- assemble rows -------------------------------------------------------------------------------------------------------
awk -F'\t' -v dir="$W/rows" -v plen=$((PRELUDE_BYTES * 2)) '
function readfile(p,   l, s) { s = ""; while ((getline l < p) > 0) s = (s == "" ? l : s "\n" l); close(p); return s }
function seedmatch(h, seed,   n, i, j, ok, k, sp, hb, nb) {
    # seed: space separated byte tokens (hex pair or xx wildcard); true when the byte string occurs at a byte boundary
    n = split(seed, sp, " "); nb = length(h) / 2
    for (i = 0; i + n <= nb; i++) {
        ok = 1
        for (j = 1; j <= n; j++) {
            if (tolower(sp[j]) == "xx") continue
            if (toupper(sp[j]) != substr(h, (i + j - 1) * 2 + 1, 2)) { ok = 0; break }
        }
        if (ok) return 1
    }
    return 0
}
function delta(h, b,   lh, lb, p, s, mh) {
    # bytes of h not shared with b as a common prefix and common suffix (byte aligned)
    lh = length(h); lb = length(b)
    p = 0
    while (p + 2 <= lh && p + 2 <= lb && substr(h, p + 1, 2) == substr(b, p + 1, 2)) p += 2
    s = 0
    while (s + 2 <= lh - p && s + 2 <= lb - p && substr(h, lh - s - 1, 2) == substr(b, lb - s - 1, 2)) s += 2
    mh = substr(h, p + 1, lh - p - s)
    return mh
}
{ body[$1] = substr($2, plen + 1); nrows++; names[nrows] = $1 }
END {
    for (i = 1; i <= nrows; i++) {
        n = names[i]
        prog = readfile(dir "/" n ".vtra"); sub(/\n+$/, "", prog); gsub(/\n/, "\\n", prog); gsub(/\t/, "\\t", prog)
        note = readfile(dir "/" n ".note")
        seed = readfile(dir "/" n ".seed")
        base = readfile(dir "/" n ".base")
        d = "-"; sc = "-"
        if (base != "") {
            if (!(base in body)) { printf "extract_templates: base %s of %s unknown\n", base, n > "/dev/stderr"; exit 1 }
            d = delta(body[n], body[base]); if (d == "") d = "-"
            if (base == n) { printf "extract_templates: row %s is its own base\n", n > "/dev/stderr"; exit 1 }
        } else base = "-"
        if (seed != "") sc = seedmatch(body[n], seed) ? "match" : "differs"
        if (note == "") note = "-"
        if (seed == "") seed = "-"
        printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", n, body[n], base, d, seed, sc, prog, note
    }
    # rows without a program (documentation only)
    }' "$W/hex.all" > "$W/data.partial"

# rows without micro-program: append in definition order position-independent (after the compiled rows)
: > "$W/data.none"
for n in $(cat "$W/rows/ORDER"); do
    [ -f "$W/rows/$n.none" ] || continue
    note=$(cat "$W/rows/$n.note" 2>/dev/null); seed=$(cat "$W/rows/$n.seed" 2>/dev/null)
    printf '%s\t-\t-\t-\t%s\tnot-emitted\t-\t%s\n' "$n" "${seed:--}" "${note:--}" >> "$W/data.none"
done

# ---- disassembly of every row, as comment lines after the row -------------------------------------------------------------
hex2bin() { # $1 = hex string, $2 = output file
    awk -v h="$1" 'BEGIN { for (i = 1; i <= length(h); i += 2) { v = substr(h, i, 2); printf "\\%03o", (index("0123456789ABCDEF", substr(v,1,1)) - 1) * 16 + index("0123456789ABCDEF", substr(v,2,1)) - 1 } }' > "$W/octal.txt"
    printf "$(cat "$W/octal.txt")" > "$2"
}
{
cat <<'HDR'
# primitive_templates.table : the code the primitive compiler emits for every Vetra-0 construct (generated by
# platform/vdk/tools/extract_templates.sh; do not edit). It is the oracle of the bootstrap compiler's code generator.
#
# Data lines are tab separated, one per construct, in a fixed order:
#   name      construct name (descriptive, stable)
#   hex       exact bytes of the micro-program's code, after the fixed 93-byte runtime prelude, upper case hex, no spaces:
#             every function in definition order, as printed by the debug compiler with --dump-code (relocations of the
#             output file are already resolved, internal jumps and calls patched; $buf and string addresses are the final
#             addresses of the micro-program's own layout)
#   base      name of the row this row is compared with ('-' none)
#   delta     the bytes of this row that differ from the base row: common prefix and common suffix (byte aligned) removed;
#             the construct's own bytes plus whatever the construct shifts (frame size, rel32 values) ('-' none or identical)
#   seed      the bytes the seed contract table (docs/vetra/x86_64/1-seed-contract.md, sections A and B) lists for the
#             construct, 'xx' = any byte ('-' none)
#   seedcheck match      the seed bytes occur in the emitted bytes
#             differs    they do not: the compiler emits another encoding, the compiler is the authority (listed by the tool)
#             not-emitted  the seed row is not a construct of generated programs
#             -          no seed row for this construct
#   program   the micro-program text, newline written \n, tab written \t
#   notes     which bytes depend on the frame slot, field offset, call or jump target, or layout, and the encoding rule
# Each data line is followed by comment lines '# <offset>: <bytes> | <instruction>' from
# objdump -b binary -m i386:x86-64 -M intel -D of the row's bytes (offset 0 = first byte after the prelude), for review.
# Position-dependent values: rel32 = target - (address after the field); frame slot disp = -8*(1+slot), one byte for slots
# below 16 and four bytes from slot 16; prologue 'sub rsp, imm32' = frame bytes rounded up to 16 (patched at function end);
# $buf and string addresses = layout of the final image of the micro-program (code size dependent).
# Determinism: every micro-program was compiled twice (second run under env -i from another directory) with equal output.
#
HDR
awk -F'\t' '{ print }' "$W/data.partial" "$W/data.none" | while IFS="$(printf '\t')" read -r name hex base delta seed sc prog note; do
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$name" "$hex" "$base" "$delta" "$seed" "$sc" "$prog" "$note"
    if [ "$hex" != "-" ] && [ -n "$hex" ]; then
        hex2bin "$hex" "$W/row.bin"
        objdump -b binary -m i386:x86-64 -M intel -D "$W/row.bin" | awk -F'\t' '
            /^ *[0-9a-f]+:\t/ {
                off = $1; gsub(/ /, "", off); sub(/:$/, "", off)
                bytes = $2; gsub(/ +$/, "", bytes)
                ins = $3; for (i = 4; i <= NF; i++) ins = ins " " $i
                printf "# %s: %s | %s\n", off, bytes, ins
            }'
    fi
done
} > "$W/table"

# ---- the report of rows whose seed bytes differ ------------------------------------------------------------------------------
report_seed() {
    awk -F'\t' '/^#/ { next } $6 == "differs" { printf "seed differs: %s\n", $1 } $6 == "match" { m++ } END { printf "seed rows matching: %d\n", m }' "$1"
}

case $MODE in
    stdout) cat "$W/table"; exit 0 ;;
    check)
        grep -v '^#' "$W/table" > "$W/new.data"
        [ -f "$OUT" ] || { echo "FAIL $OUT missing"; exit 1; }
        grep -v '^#' "$OUT" > "$W/old.data"
        if cmp -s "$W/new.data" "$W/old.data"; then
            if cmp -s "$W/table" "$OUT"; then echo "templates table up to date: $(wc -l < "$W/new.data") rows"
            else echo "templates table data up to date: $(wc -l < "$W/new.data") rows (disassembly comments differ: binutils version?)"; fi
            exit 0
        fi
        echo "FAIL $OUT differs from the regenerated table (data lines)"; exit 1 ;;
    write)
        mkdir -p "$(dirname "$OUT")" && cp "$W/table" "$OUT" || exit 99
        echo "wrote $OUT: $(grep -vc '^#' "$OUT") rows"
        report_seed "$OUT"
        exit 0 ;;
esac
