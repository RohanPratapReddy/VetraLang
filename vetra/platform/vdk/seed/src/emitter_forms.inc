# =============================================================================
# emitter_forms.inc : construct emitters of the instruction classes (loads and stores of all widths, integer/float
# conversions, scalar and vector arithmetic, atomics, fences, bit counting, system instructions) on top of the encoder.
#
# The classes are the rows of emitter_forms_data.inc (GENERATED from platform/vdk/tools/encoder_classes.table): each one is a
# fixed instruction with a fixed register convention (integer rax/rcx/rdx/rbx, vector 0..2, memory operand [rax]).
#   prim_ef_emit(EDI = class id EF_<name>)  appends the instruction to the code buffer (bounds checked) -> RAX = first byte.
#   prim_ef_emit_ops(EDI = form id, RSI = operand block) is prim_enc_emit; any form of encoder_tables.inc can be emitted
#   with an operand block built by the caller (layout in encoder.inc).
# Local labels .Lef_*.
# =============================================================================
.text
prim_ef_emit:
    sub   rsp, 40
    cmp   edi, EF_COUNT
    jae   .Lef_bad
    mov   eax, edi
    shl   eax, 4
    lea   rcx, [rip + prim_ef_rows]
    add   rcx, rax
    xor   eax, eax
    mov   qword ptr [rsp], rax
    mov   qword ptr [rsp + 8], rax
    mov   qword ptr [rsp + 16], rax
    mov   qword ptr [rsp + 24], rax
    mov   al, byte ptr [rcx + 4]
    mov   byte ptr [rsp], al
    mov   al, byte ptr [rcx + 5]
    mov   byte ptr [rsp + 1], al
    mov   al, byte ptr [rcx + 6]
    mov   byte ptr [rsp + 2], al
    mov   al, byte ptr [rcx + 7]
    mov   byte ptr [rsp + 3], al
    mov   al, byte ptr [rcx + 8]
    mov   byte ptr [rsp + 4], al
    mov   al, byte ptr [rcx + 9]
    mov   byte ptr [rsp + 5], al
    mov   al, byte ptr [rcx + 10]
    mov   byte ptr [rsp + 6], al
    mov   al, byte ptr [rcx + 11]
    mov   byte ptr [rsp + 7], al
    mov   eax, dword ptr [rcx + 12]
    mov   qword ptr [rsp + 16], rax
    mov   edi, dword ptr [rcx]
    mov   rsi, rsp
    call  prim_enc_emit
    add   rsp, 40
    ret
.Lef_bad:
    FAIL  ERR_BOOT_001, "internal error: unknown emitter class"
