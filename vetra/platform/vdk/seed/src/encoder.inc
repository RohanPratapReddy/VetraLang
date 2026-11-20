# =============================================================================
# encoder.inc : data driven x86-64 instruction encoder (legacy, REX, VEX, EVEX; ModRM/SIB/disp/imm)
#
# The instruction set lives in encoder_tables.inc (GENERATED from platform/vdk/tools/encoder_forms_*.table by
# encoder_forms.awk): one 16-byte row per instruction FORM.  This file is only the small core that turns a row plus an
# operand block into bytes.  No SSE/AVX is executed by the core, no jump tables, no calls inside the encoder.
#
# Row (16 bytes):  +0 kind (0 legacy, 1 vex, 2 evex)  +1 pp (0 none, 1 66, 2 f3, 3 f2)  +2 map (0 one byte, 1 0F, 2 0F38, 3 0F3A)
#   +3 opcode  +4 modrm mode (0 none, 1 /r, 2 /digit, 3 opcode+reg, 4 fixed second byte)  +5 digit or fixed byte
#   +6 immediate kind (0 none 1 imm8 2 imm16 3 imm32 4 imm64 5 imm16-or-32 by 66 6 rel8 7 rel32 8 is4 9 imm16+imm8)
#   +7 flags (1 W, 2 operand-size 66, 4 L, 8 L1 (512), 0x10 reg field is a byte register, 0x20 rm/opcode register is a byte register,
#      0x40 force a SIB byte)
#   +8 disp8 tuple (0..7 scale 1<<n, 8 full vector, 9 half, 10 quarter, 11 eighth, 12 full with broadcast, 13 half with broadcast,
#      14 scalar by W)  +9 vvvv used  +10 u16 feature id  +12 u32 offset of the mnemonic in prim_enc_names.
# Operand block (32 bytes):  +0 reg field (0..31)  +1 rm register (0..31; also the opcode+reg register)  +2 vvvv (0..31)
#   +3 mode (0 rm is a register, 1 memory)  +4 base (0..15, 0xFE rip, 0xFF none)  +5 index (0xFF none; vector register for VSIB)
#   +6 scale (log2)  +7 flags (1 high8 register: no forced REX, 2 broadcast, 4 zeroing, 8 rounding/sae (+10 = L'L), 0x10 address
#   size 67, 0x20 lock, 0x40 rep, 0x80 repne)  +8 segment prefix byte or 0  +9 mask register aaa  +10 rounding L'L
#   +12 disp32  +16 imm64  +24 second immediate byte (enter).
# Prefix order (as GNU as): segment, 67, 66, lock/rep/repne, mandatory F2/F3, REX/VEX/EVEX, escape bytes, opcode.
# Entry points:
#   prim_enc_encode(EDI=form id, RSI=operand block, RDX=output buffer (>= 16 bytes)) -> RAX = length.  Clobbers scratch only.
#   prim_enc_emit(EDI=form id, RSI=operand block) -> encodes and appends to the code buffer (bounds checked) -> RAX = first byte.
#   prim_enc_find(RDI=name, RSI=length) -> EAX = first form id of the mnemonic or -1.  prim_enc_next(EDI=id) -> next form
#   with the same mnemonic or -1.  prim_enc_feature(EDI=id) -> EAX = feature id.  ENC_FORMS = number of rows.
# Local labels .Lenc_*.
# =============================================================================
.text
.macro PUTB v
    mov   byte ptr [rdi], \v
    inc   rdi
.endm

prim_enc_encode:
    push  rbx
    push  r12
    push  r13
    push  r14
    push  r15
    mov   eax, edi
    shl   rax, 4
    lea   rbx, [rip + prim_enc_rows]
    add   rbx, rax
    mov   r12, rsi
    mov   r13, rdx
    mov   rdi, rdx
    xor   r14d, r14d
    xor   r15d, r15d
    movzx eax, byte ptr [rbx + 4]
    test  eax, eax
    jz    .Lenc_bits_done
    cmp   eax, 4
    je    .Lenc_bits_done
    cmp   eax, 1
    jne   .Lenc_rmside
    movzx ecx, byte ptr [r12]
    mov   edx, ecx
    shr   edx, 3
    and   edx, 1
    or    r14d, edx
    shr   ecx, 4
    and   ecx, 1
    shl   ecx, 3
    or    r14d, ecx
.Lenc_rmside:
    cmp   byte ptr [r12 + 3], 0
    jne   .Lenc_memside
    movzx ecx, byte ptr [r12 + 1]
    mov   edx, ecx
    shr   edx, 3
    and   edx, 1
    shl   edx, 2
    or    r14d, edx
    shr   ecx, 4
    and   ecx, 1
    shl   ecx, 1
    or    r14d, ecx
    jmp   .Lenc_vside
.Lenc_memside:
    movzx ecx, byte ptr [r12 + 4]
    cmp   ecx, 0xFE
    jae   .Lenc_nobase
    shr   ecx, 3
    and   ecx, 1
    shl   ecx, 2
    or    r14d, ecx
.Lenc_nobase:
    movzx ecx, byte ptr [r12 + 5]
    cmp   ecx, 0xFF
    je    .Lenc_vside
    mov   edx, ecx
    shr   edx, 3
    and   edx, 1
    shl   edx, 1
    or    r14d, edx
    shr   ecx, 4
    and   ecx, 1
    shl   ecx, 4
    or    r14d, ecx
.Lenc_vside:
    movzx ecx, byte ptr [r12 + 2]
    shr   ecx, 4
    and   ecx, 1
    shl   ecx, 4
    or    r14d, ecx
.Lenc_bits_done:
    # r14d bits: 0 R, 1 X, 2 B, 3 R', 4 V'.  User prefixes (lock, rep, repne, segment, address size).
    movzx esi, byte ptr [r12 + 7]
    movzx eax, byte ptr [r12 + 8]
    test  eax, eax
    jz    .Lenc_p_noseg
    mov   byte ptr [rdi], al
    inc   rdi
.Lenc_p_noseg:
    test  esi, 0x10
    jz    .Lenc_p_noa32
    PUTB  0x67
.Lenc_p_noa32:
    movzx eax, byte ptr [rbx]
    test  eax, eax
    jz    .Lenc_legacy
    cmp   eax, 1
    je    .Lenc_vex
    cmp   eax, 3
    je    .Lenc_vex
    cmp   eax, 4
    je    .Lenc_apx
    jmp   .Lenc_evex

# ---- legacy: 66 / mandatory prefix, REX, 0F escapes, opcode
.Lenc_legacy:
    movzx ecx, byte ptr [rbx + 7]
    movzx edx, byte ptr [rbx + 1]
    movzx r8d, byte ptr [r12 + 11]       # cpu mode: 0 64-bit, 1 32-bit, 2 16-bit
    cmp   edx, 1
    je    .Lenc_l_66
    test  ecx, 2
    jz    .Lenc_l_sz32
    cmp   r8d, 2                         # 16-bit operand form: 66 unless the mode is 16-bit
    jne   .Lenc_l_66
    jmp   .Lenc_l_no66
.Lenc_l_sz32:
    test  byte ptr [rbx + 9], 2          # 32-bit operand form: 66 only in 16-bit mode
    jz    .Lenc_l_no66
    cmp   r8d, 2
    jne   .Lenc_l_no66
.Lenc_l_66:
    PUTB  0x66
.Lenc_l_no66:
    test  esi, 0x20
    jz    .Lenc_p_nolock
    PUTB  0xF0
.Lenc_p_nolock:
    test  esi, 0x40
    jz    .Lenc_p_norep
    PUTB  0xF3
.Lenc_p_norep:
    test  esi, 0x80
    jz    .Lenc_p_norepne
    PUTB  0xF2
.Lenc_p_norepne:
    cmp   edx, 2
    jne   .Lenc_l_nof3
    PUTB  0xF3
.Lenc_l_nof3:
    cmp   edx, 3
    jne   .Lenc_l_nof2
    PUTB  0xF2
.Lenc_l_nof2:
    test  r8d, r8d
    jnz   .Lenc_l_norex
    # REX2 (D5 payload) when a register number is 16..31: payload M0 R4 X4 B4 W R3 X3 B3
    xor   r15d, r15d
    movzx eax, byte ptr [rbx + 4]
    test  eax, eax
    jz    .Lenc_l_r2_nomod
    cmp   eax, 4
    je    .Lenc_l_r2_nomod
    cmp   eax, 1
    jne   .Lenc_l_r2_rm
    movzx eax, byte ptr [r12]
    mov   edx, eax
    shr   edx, 3
    and   edx, 1
    shl   edx, 2
    or    r15d, edx
    shr   eax, 4
    and   eax, 1
    shl   eax, 6
    or    r15d, eax
.Lenc_l_r2_rm:
    cmp   byte ptr [r12 + 3], 0
    jne   .Lenc_l_r2_mem
    movzx eax, byte ptr [r12 + 1]
    mov   edx, eax
    shr   edx, 3
    and   edx, 1
    or    r15d, edx
    shr   eax, 4
    and   eax, 1
    shl   eax, 4
    or    r15d, eax
    jmp   .Lenc_l_r2_done
.Lenc_l_r2_mem:
    movzx eax, byte ptr [r12 + 4]
    cmp   eax, 0xFE
    jae   .Lenc_l_r2_idx
    mov   edx, eax
    shr   edx, 3
    and   edx, 1
    or    r15d, edx
    shr   eax, 4
    and   eax, 1
    shl   eax, 4
    or    r15d, eax
.Lenc_l_r2_idx:
    movzx eax, byte ptr [r12 + 5]
    cmp   eax, 0xFF
    je    .Lenc_l_r2_done
    mov   edx, eax
    shr   edx, 3
    and   edx, 1
    shl   edx, 1
    or    r15d, edx
    shr   eax, 4
    and   eax, 1
    shl   eax, 5
    or    r15d, eax
.Lenc_l_r2_done:
    test  byte ptr [rbx + 9], 8
    jnz   .Lenc_l_r2_w
    test  r15d, 0x70
    jz    .Lenc_l_rexpath
.Lenc_l_r2_w:
    mov   eax, ecx
    and   eax, 1
    shl   eax, 3
    or    r15d, eax
    cmp   byte ptr [rbx + 2], 1
    jne   .Lenc_l_r2_emit
    or    r15d, 0x80
.Lenc_l_r2_forced:
.Lenc_l_r2_emit:
    PUTB  0xD5
    mov   byte ptr [rdi], r15b
    inc   rdi
    xor   r15d, r15d
    jmp   .Lenc_l_nomap
.Lenc_l_r2_nomod:
    test  byte ptr [rbx + 9], 8
    jnz   .Lenc_l_r2_done
.Lenc_l_rexpath:
    xor   r15d, r15d
    mov   eax, ecx
    and   eax, 1
    shl   eax, 3
    mov   edx, r14d
    and   edx, 1
    shl   edx, 2
    or    eax, edx
    mov   edx, r14d
    and   edx, 2
    or    eax, edx
    mov   edx, r14d
    shr   edx, 2
    and   edx, 1
    or    eax, edx
    xor   r9d, r9d
    test  esi, 1
    jnz   .Lenc_l_noforce
    test  ecx, 0x10
    jz    .Lenc_l_fr
    movzx edx, byte ptr [r12]
    sub   edx, 4
    cmp   edx, 3
    ja    .Lenc_l_fr
    mov   r9d, 1
.Lenc_l_fr:
    test  ecx, 0x20
    jz    .Lenc_l_noforce
    cmp   byte ptr [r12 + 3], 0
    jne   .Lenc_l_noforce
    movzx edx, byte ptr [r12 + 1]
    sub   edx, 4
    cmp   edx, 3
    ja    .Lenc_l_noforce
    mov   r9d, 1
.Lenc_l_noforce:
    or    r9d, eax
    jz    .Lenc_l_norex
    or    eax, 0x40
    mov   byte ptr [rdi], al
    inc   rdi
.Lenc_l_norex:
    movzx edx, byte ptr [rbx + 2]
    test  edx, edx
    jz    .Lenc_l_nomap
    PUTB  0x0F
    cmp   edx, 2
    jne   .Lenc_l_m3
    PUTB  0x38
    xor   r15d, r15d
    jmp   .Lenc_l_nomap
.Lenc_l_m3:
    cmp   edx, 3
    jne   .Lenc_l_nomap
    PUTB  0x3A
.Lenc_l_nomap:
    movzx eax, byte ptr [rbx + 3]
    cmp   byte ptr [rbx + 4], 3
    jne   .Lenc_l_op
    movzx edx, byte ptr [r12 + 1]
    and   edx, 7
    add   eax, edx
.Lenc_l_op:
    mov   byte ptr [rdi], al
    inc   rdi
    jmp   .Lenc_tail

# ---- VEX: two byte (C5) when map 0F, W=0, X=B=0, else three byte (C4)
.Lenc_vex:
    movzx ecx, byte ptr [rbx + 7]
    movzx edx, byte ptr [rbx + 1]
    movzx eax, byte ptr [r12 + 2]
    and   eax, 15
    xor   eax, 15
    shl   eax, 3
    mov   r8d, ecx
    shr   r8d, 2
    and   r8d, 1
    shl   r8d, 2
    or    eax, r8d
    or    eax, edx
    movzx r9d, byte ptr [rbx + 2]
    cmp   byte ptr [rbx], 1
    jne   .Lenc_v3
    cmp   r9d, 1
    jne   .Lenc_v3
    test  ecx, 1
    jnz   .Lenc_v3
    test  r14d, 6
    jnz   .Lenc_v3
    PUTB  0xC5
    mov   edx, r14d
    and   edx, 1
    xor   edx, 1
    shl   edx, 7
    or    eax, edx
    mov   byte ptr [rdi], al
    inc   rdi
    jmp   .Lenc_v_op
.Lenc_v3:
    mov   edx, 0xC4
    cmp   byte ptr [rbx], 3
    jne   .Lenc_v3p
    mov   edx, 0x8F
.Lenc_v3p:
    mov   byte ptr [rdi], dl
    inc   rdi
    mov   edx, r14d
    and   edx, 1
    xor   edx, 1
    shl   edx, 7
    mov   r8d, r14d
    shr   r8d, 1
    and   r8d, 1
    xor   r8d, 1
    shl   r8d, 6
    or    edx, r8d
    mov   r8d, r14d
    shr   r8d, 2
    and   r8d, 1
    xor   r8d, 1
    shl   r8d, 5
    or    edx, r8d
    or    edx, r9d
    mov   byte ptr [rdi], dl
    inc   rdi
    mov   edx, ecx
    and   edx, 1
    shl   edx, 7
    or    eax, edx
    mov   byte ptr [rdi], al
    inc   rdi
.Lenc_v_op:
    mov   al, byte ptr [rbx + 3]
    mov   byte ptr [rdi], al
    inc   rdi
    jmp   .Lenc_tail

# ---- APX promoted EVEX (kind 4): 62 P0 P1 P2 opcode; extended GPRs, new data destination (vvvv), no-flags, ccmp/ctest condition
.Lenc_apx:
    PUTB  0x62
    movzx ecx, byte ptr [rbx + 7]
    xor   r8d, r8d                        # bits: 0 R3, 1 X3, 2 B3, 3 R4, 4 B4, 5 X4, 6 V4
    cmp   byte ptr [rbx + 4], 1
    jne   .Lenc_a_rm
    movzx eax, byte ptr [r12]
    mov   edx, eax
    shr   edx, 3
    and   edx, 1
    or    r8d, edx
    shr   eax, 4
    and   eax, 1
    shl   eax, 3
    or    r8d, eax
.Lenc_a_rm:
    cmp   byte ptr [r12 + 3], 0
    jne   .Lenc_a_mem
    movzx eax, byte ptr [r12 + 1]
    jmp   .Lenc_a_b
.Lenc_a_mem:
    movzx eax, byte ptr [r12 + 4]
    cmp   eax, 0xFE
    jae   .Lenc_a_idx
.Lenc_a_b:
    mov   edx, eax
    shr   edx, 3
    and   edx, 1
    shl   edx, 2
    or    r8d, edx
    shr   eax, 4
    and   eax, 1
    shl   eax, 4
    or    r8d, eax
    cmp   byte ptr [r12 + 3], 0
    je    .Lenc_a_v
.Lenc_a_idx:
    movzx eax, byte ptr [r12 + 5]
    cmp   eax, 0xFF
    je    .Lenc_a_v
    mov   edx, eax
    shr   edx, 3
    and   edx, 1
    shl   edx, 1
    or    r8d, edx
    shr   eax, 4
    and   eax, 1
    shl   eax, 5
    or    r8d, eax
.Lenc_a_v:
    movzx eax, byte ptr [r12 + 2]
    shr   eax, 4
    and   eax, 1
    shl   eax, 6
    or    r8d, eax
    mov   eax, r8d
    and   eax, 1
    xor   eax, 1
    shl   eax, 7
    mov   edx, r8d
    shr   edx, 1
    and   edx, 1
    xor   edx, 1
    shl   edx, 6
    or    eax, edx
    mov   edx, r8d
    shr   edx, 2
    and   edx, 1
    xor   edx, 1
    shl   edx, 5
    or    eax, edx
    mov   edx, r8d
    shr   edx, 3
    and   edx, 1
    xor   edx, 1
    shl   edx, 4
    or    eax, edx
    mov   edx, r8d
    shr   edx, 4
    and   edx, 1
    shl   edx, 3
    or    eax, edx
    movzx edx, byte ptr [rbx + 2]
    and   edx, 7
    or    eax, edx
    mov   byte ptr [rdi], al
    inc   rdi
    mov   eax, ecx
    and   eax, 1
    shl   eax, 7
    test  byte ptr [rbx + 9], 4
    jz    .Lenc_a_vvvv
    movzx edx, byte ptr [r12 + 10]
    and   edx, 15
    jmp   .Lenc_a_p1
.Lenc_a_vvvv:
    movzx edx, byte ptr [r12 + 2]
    and   edx, 15
    xor   edx, 15
.Lenc_a_p1:
    shl   edx, 3
    or    eax, edx
    mov   edx, r8d
    shr   edx, 5
    and   edx, 1
    xor   edx, 1
    shl   edx, 2
    or    eax, edx
    movzx edx, byte ptr [rbx + 1]
    test  ecx, 2
    jz    .Lenc_a_pp
    or    edx, 1
.Lenc_a_pp:
    or    eax, edx
    mov   byte ptr [rdi], al
    inc   rdi
    xor   eax, eax
    test  ecx, 0x80
    jz    .Lenc_a_nond
    or    eax, 0x10
.Lenc_a_nond:
    test  byte ptr [rbx + 9], 4
    jz    .Lenc_a_p2v
    movzx edx, byte ptr [r12 + 9]
    and   edx, 15
    or    eax, edx
    jmp   .Lenc_a_p2
.Lenc_a_p2v:
    mov   edx, r8d
    shr   edx, 6
    and   edx, 1
    xor   edx, 1
    shl   edx, 3
    or    eax, edx
    test  byte ptr [r12 + 10], 0x10
    jz    .Lenc_a_p2
    or    eax, 4
.Lenc_a_p2:
    mov   byte ptr [rdi], al
    inc   rdi
    mov   al, byte ptr [rbx + 3]
    mov   byte ptr [rdi], al
    inc   rdi
    xor   r15d, r15d
    jmp   .Lenc_tail

# ---- EVEX: 62 P0 P1 P2, then the opcode; r15d = log2 of the disp8 compression factor
.Lenc_evex:
    PUTB  0x62
    movzx ecx, byte ptr [rbx + 7]
    movzx esi, byte ptr [r12 + 7]
    mov   eax, r14d
    and   eax, 1
    xor   eax, 1
    shl   eax, 7
    mov   edx, r14d
    shr   edx, 1
    and   edx, 1
    xor   edx, 1
    shl   edx, 6
    or    eax, edx
    mov   edx, r14d
    shr   edx, 2
    and   edx, 1
    xor   edx, 1
    shl   edx, 5
    or    eax, edx
    mov   edx, r14d
    shr   edx, 3
    and   edx, 1
    xor   edx, 1
    shl   edx, 4
    or    eax, edx
    movzx edx, byte ptr [rbx + 2]
    and   edx, 7
    or    eax, edx
    mov   byte ptr [rdi], al
    inc   rdi
    mov   eax, ecx
    and   eax, 1
    shl   eax, 7
    movzx edx, byte ptr [r12 + 2]
    and   edx, 15
    xor   edx, 15
    shl   edx, 3
    or    eax, edx
    or    eax, 4
    movzx edx, byte ptr [rbx + 1]
    or    eax, edx
    mov   byte ptr [rdi], al
    inc   rdi
    xor   eax, eax
    test  esi, 4
    jz    .Lenc_e_noz
    or    eax, 0x80
.Lenc_e_noz:
    mov   edx, ecx
    shr   edx, 2
    and   edx, 3
    test  esi, 8
    jz    .Lenc_e_noerc
    movzx edx, byte ptr [r12 + 10]
    and   edx, 3
.Lenc_e_noerc:
    shl   edx, 5
    or    eax, edx
    test  esi, 10
    jz    .Lenc_e_nob
    or    eax, 0x10
.Lenc_e_nob:
    mov   edx, r14d
    shr   edx, 4
    and   edx, 1
    xor   edx, 1
    shl   edx, 3
    or    eax, edx
    movzx edx, byte ptr [r12 + 9]
    and   edx, 7
    or    eax, edx
    mov   byte ptr [rdi], al
    inc   rdi
    mov   al, byte ptr [rbx + 3]
    mov   byte ptr [rdi], al
    inc   rdi
    movzx edx, byte ptr [rbx + 8]
    mov   r15d, edx
    cmp   edx, 8
    jb    .Lenc_tail
    mov   r8d, ecx
    shr   r8d, 2
    and   r8d, 3
    mov   r9d, ecx
    and   r9d, 1
    cmp   edx, 8
    jne   .Lenc_e_t9
    lea   r15d, [r8 + 4]
    jmp   .Lenc_tail
.Lenc_e_t9:
    cmp   edx, 9
    jne   .Lenc_e_t10
    lea   r15d, [r8 + 3]
    jmp   .Lenc_tail
.Lenc_e_t10:
    cmp   edx, 10
    jne   .Lenc_e_t11
    lea   r15d, [r8 + 2]
    jmp   .Lenc_tail
.Lenc_e_t11:
    cmp   edx, 11
    jne   .Lenc_e_t12
    lea   r15d, [r8 + 1]
    jmp   .Lenc_tail
.Lenc_e_t12:
    cmp   edx, 12
    jne   .Lenc_e_t13
    test  esi, 2
    jz    .Lenc_e_t12f
    lea   r15d, [r9 + 2]
    jmp   .Lenc_tail
.Lenc_e_t12f:
    lea   r15d, [r8 + 4]
    jmp   .Lenc_tail
.Lenc_e_t13:
    cmp   edx, 13
    jne   .Lenc_e_t14
    test  esi, 2
    jz    .Lenc_e_t13h
    mov   r15d, 2
    jmp   .Lenc_tail
.Lenc_e_t13h:
    lea   r15d, [r8 + 3]
    jmp   .Lenc_tail
.Lenc_e_t14:
    cmp   edx, 15
    jne   .Lenc_e_t14b
    test  esi, 2
    jz    .Lenc_e_t15f
    mov   r15d, 1
    jmp   .Lenc_tail
.Lenc_e_t15f:
    lea   r15d, [r8 + 4]
    jmp   .Lenc_tail
.Lenc_e_t14b:
    lea   r15d, [r9 + 2]

# ---- ModRM, SIB, displacement
.Lenc_tail:
    movzx eax, byte ptr [rbx + 4]
    test  eax, eax
    jz    .Lenc_imm
    cmp   eax, 3
    je    .Lenc_imm
    cmp   eax, 4
    jne   .Lenc_modrm
    mov   al, byte ptr [rbx + 5]
    mov   byte ptr [rdi], al
    inc   rdi
    jmp   .Lenc_imm
.Lenc_modrm:
    movzx r8d, byte ptr [rbx + 5]
    cmp   eax, 2
    je    .Lenc_have_reg
    movzx r8d, byte ptr [r12]
    and   r8d, 7
.Lenc_have_reg:
    shl   r8d, 3
    cmp   byte ptr [r12 + 3], 0
    jne   .Lenc_mem
    movzx eax, byte ptr [r12 + 1]
    and   eax, 7
    or    eax, r8d
    or    eax, 0xC0
    mov   byte ptr [rdi], al
    inc   rdi
    jmp   .Lenc_imm
.Lenc_mem:
    movzx ecx, byte ptr [r12 + 4]
    movzx esi, byte ptr [r12 + 5]
    movzx r9d, byte ptr [r12 + 6]
    and   r9d, 3
    movzx eax, byte ptr [r12 + 11]
    cmp   eax, 1
    jne   .Lenc_m_chk2
    test  byte ptr [r12 + 7], 0x10
    jnz   .Lenc_mem16
    jmp   .Lenc_m_awok
.Lenc_m_chk2:
    cmp   eax, 2
    jne   .Lenc_m_awok
    test  byte ptr [r12 + 7], 0x10
    jz    .Lenc_mem16
.Lenc_m_awok:
    cmp   ecx, 0xFE
    jne   .Lenc_m_notrip
    lea   eax, [r8 + 5]
    mov   byte ptr [rdi], al
    inc   rdi
    jmp   .Lenc_disp32
.Lenc_m_notrip:
    cmp   ecx, 0xFF
    jne   .Lenc_m_base
    cmp   esi, 0xFF
    jne   .Lenc_m_nb_sib
    cmp   byte ptr [r12 + 11], 0
    je    .Lenc_m_nb_sib
    lea   eax, [r8 + 5]
    mov   byte ptr [rdi], al
    inc   rdi
    jmp   .Lenc_disp32
.Lenc_m_nb_sib:
    lea   eax, [r8 + 4]
    mov   byte ptr [rdi], al
    inc   rdi
    mov   eax, r9d
    shl   eax, 6
    mov   edx, 4
    cmp   esi, 0xFF
    je    .Lenc_m_nb_noidx
    mov   edx, esi
    and   edx, 7
.Lenc_m_nb_noidx:
    shl   edx, 3
    or    eax, edx
    or    eax, 5
    mov   byte ptr [rdi], al
    inc   rdi
    jmp   .Lenc_disp32
.Lenc_m_base:
    test  byte ptr [rbx + 7], 0x40
    jz    .Lenc_m_nosib
    or    r9d, 0x100
.Lenc_m_nosib:
    cmp   esi, 0xFF
    je    .Lenc_m_chk4
    or    r9d, 0x100
.Lenc_m_chk4:
    mov   eax, ecx
    and   eax, 7
    cmp   eax, 4
    jne   .Lenc_m_nos
    or    r9d, 0x100
.Lenc_m_nos:
    mov   r11d, ecx
    movsxd r10, dword ptr [r12 + 12]
    xor   edx, edx
    test  r10, r10
    jnz   .Lenc_m_dnz
    mov   eax, r11d
    and   eax, 7
    cmp   eax, 5
    jne   .Lenc_m_emit
    mov   edx, 0x40
    jmp   .Lenc_m_emit
.Lenc_m_dnz:
    mov   rax, r10
    mov   ecx, r15d
    mov   edx, 1
    shl   edx, cl
    dec   edx
    test  eax, edx
    jnz   .Lenc_m_d32
    sar   rax, cl
    cmp   rax, -128
    jl    .Lenc_m_d32
    cmp   rax, 127
    jg    .Lenc_m_d32
    mov   r10, rax
    mov   edx, 0x40
    jmp   .Lenc_m_emit
.Lenc_m_d32:
    mov   edx, 0x80
.Lenc_m_emit:
    mov   eax, r11d
    and   eax, 7
    test  r9d, 0x100
    jz    .Lenc_m_rm
    mov   eax, 4
.Lenc_m_rm:
    or    eax, edx
    or    eax, r8d
    mov   byte ptr [rdi], al
    inc   rdi
    test  r9d, 0x100
    jz    .Lenc_m_disp
    mov   eax, r9d
    and   eax, 3
    shl   eax, 6
    mov   ecx, 4
    cmp   esi, 0xFF
    je    .Lenc_m_si
    mov   ecx, esi
    and   ecx, 7
.Lenc_m_si:
    shl   ecx, 3
    or    eax, ecx
    mov   ecx, r11d
    and   ecx, 7
    or    eax, ecx
    mov   byte ptr [rdi], al
    inc   rdi
.Lenc_m_disp:
    cmp   edx, 0x40
    jne   .Lenc_m_d2
    mov   rax, r10
    mov   byte ptr [rdi], al
    inc   rdi
    jmp   .Lenc_imm
.Lenc_m_d2:
    cmp   edx, 0x80
    jne   .Lenc_imm
.Lenc_disp32:
    mov   eax, dword ptr [r12 + 12]
    mov   dword ptr [rdi], eax
    add   rdi, 4
    jmp   .Lenc_imm

# ---- 16-bit addressing: base bx(3) bp(5) si(6) di(7), index si(6) di(7), disp8 or disp16
.Lenc_mem16:
    cmp   ecx, 0xFF
    jne   .Lenc_m16_base
    lea   eax, [r8 + 6]
    mov   byte ptr [rdi], al
    inc   rdi
    jmp   .Lenc_m16_d16
.Lenc_m16_base:
    cmp   ecx, 6
    jae   .Lenc_m16_sidi
    xor   eax, eax
    cmp   ecx, 5
    jne   .Lenc_m16_b1
    mov   eax, 2
.Lenc_m16_b1:
    cmp   esi, 0xFF
    jne   .Lenc_m16_idx
    mov   eax, 7
    cmp   ecx, 5
    jne   .Lenc_m16_rm
    mov   eax, 6
    jmp   .Lenc_m16_rm
.Lenc_m16_idx:
    cmp   esi, 7
    jne   .Lenc_m16_rm
    inc   eax
    jmp   .Lenc_m16_rm
.Lenc_m16_sidi:
    lea   eax, [rcx - 2]
.Lenc_m16_rm:
    movsxd r10, dword ptr [r12 + 12]
    xor   edx, edx
    test  r10, r10
    jnz   .Lenc_m16_dnz
    cmp   eax, 6
    jne   .Lenc_m16_emit
    mov   edx, 0x40
    jmp   .Lenc_m16_emit
.Lenc_m16_dnz:
    mov   edx, 0x80
    cmp   r10, -128
    jl    .Lenc_m16_emit
    cmp   r10, 127
    jg    .Lenc_m16_emit
    mov   edx, 0x40
.Lenc_m16_emit:
    or    eax, edx
    or    eax, r8d
    mov   byte ptr [rdi], al
    inc   rdi
    cmp   edx, 0x40
    jne   .Lenc_m16_d2
    mov   rax, r10
    mov   byte ptr [rdi], al
    inc   rdi
    jmp   .Lenc_imm
.Lenc_m16_d2:
    cmp   edx, 0x80
    jne   .Lenc_imm
.Lenc_m16_d16:
    mov   eax, dword ptr [r12 + 12]
    mov   word ptr [rdi], ax
    add   rdi, 2
    jmp   .Lenc_imm

# ---- immediates
.Lenc_imm:
    movzx eax, byte ptr [rbx + 6]
    test  eax, eax
    jz    .Lenc_done
    mov   ecx, 1
    cmp   eax, 2
    je    .Lenc_i_2
    cmp   eax, 3
    je    .Lenc_i_4
    cmp   eax, 7
    je    .Lenc_i_rel
    cmp   eax, 10
    je    .Lenc_i_rel
    cmp   eax, 4
    je    .Lenc_i_8
    cmp   eax, 5
    je    .Lenc_i_z
    cmp   eax, 11
    je    .Lenc_i_sfx
    cmp   eax, 9
    je    .Lenc_i_2
    jmp   .Lenc_i_emit
.Lenc_i_sfx:
    mov   al, byte ptr [rbx + 5]
    mov   byte ptr [rdi], al
    inc   rdi
    jmp   .Lenc_done
.Lenc_i_rel:
    mov   ecx, 4
    cmp   byte ptr [r12 + 11], 2
    jne   .Lenc_i_emit
    mov   ecx, 2
    jmp   .Lenc_i_emit
.Lenc_i_2:
    mov   ecx, 2
    jmp   .Lenc_i_emit
.Lenc_i_4:
    mov   ecx, 4
    jmp   .Lenc_i_emit
.Lenc_i_8:
    mov   ecx, 8
    jmp   .Lenc_i_emit
.Lenc_i_z:
    mov   ecx, 4
    test  byte ptr [rbx + 7], 2
    jnz   .Lenc_i_z2
    test  byte ptr [rbx + 9], 2
    jnz   .Lenc_i_emit
    cmp   byte ptr [r12 + 11], 2
    jne   .Lenc_i_emit
.Lenc_i_z2:
    mov   ecx, 2
.Lenc_i_emit:
    mov   rdx, qword ptr [r12 + 16]
.Lenc_i_loop:
    mov   byte ptr [rdi], dl
    inc   rdi
    shr   rdx, 8
    dec   ecx
    jnz   .Lenc_i_loop
    cmp   byte ptr [rbx + 6], 9
    jne   .Lenc_i_not9
    mov   al, byte ptr [r12 + 24]
    mov   byte ptr [rdi], al
    inc   rdi
    jmp   .Lenc_done
.Lenc_i_not9:
    cmp   byte ptr [rbx + 6], 10
    jne   .Lenc_done
    mov   ax, word ptr [r12 + 24]
    mov   word ptr [rdi], ax
    add   rdi, 2
.Lenc_done:
    mov   rax, rdi
    sub   rax, r13
    pop   r15
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret

# prim_enc_emit : EDI = form id, RSI = operand block -> appends the encoding to the code buffer.  RAX = address of its first byte.
prim_enc_emit:
    sub   rsp, 40
    mov   rdx, rsp
    call  prim_enc_encode
    mov   rcx, rax
    mov   rsi, rsp
    call  prim_emit_bytes
    add   rsp, 40
    ret

# prim_enc_find : RDI = name pointer, RSI = length -> EAX = first form id with that mnemonic, or -1.
prim_enc_find:
    push  rbx
    push  r12
    push  r13
    mov   r12, rdi
    mov   r13, rsi
    xor   ebx, ebx
.Lenc_f_loop:
    cmp   ebx, ENC_FORMS
    jae   .Lenc_f_none
    mov   eax, ebx
    shl   eax, 4
    lea   rcx, [rip + prim_enc_rows]
    mov   eax, dword ptr [rcx + rax + 12]
    lea   rdi, [rip + prim_enc_names]
    add   rdi, rax
    mov   rsi, r12
    mov   rdx, r13
    call  prim_str_is
    test  eax, eax
    jnz   .Lenc_f_hit
    inc   ebx
    jmp   .Lenc_f_loop
.Lenc_f_hit:
    mov   eax, ebx
    jmp   .Lenc_f_ret
.Lenc_f_none:
    mov   eax, -1
.Lenc_f_ret:
    pop   r13
    pop   r12
    pop   rbx
    ret

# prim_enc_next : EDI = form id -> EAX = the next form id with the same mnemonic, or -1.
prim_enc_next:
    lea   rcx, [rip + prim_enc_rows]
    mov   eax, edi
    shl   eax, 4
    mov   r8d, dword ptr [rcx + rax + 12]
    lea   eax, [rdi + 1]
.Lenc_n_loop:
    cmp   eax, ENC_FORMS
    jae   .Lenc_n_none
    mov   edx, eax
    shl   edx, 4
    cmp   dword ptr [rcx + rdx + 12], r8d
    je    .Lenc_n_ret
    inc   eax
    jmp   .Lenc_n_loop
.Lenc_n_none:
    mov   eax, -1
.Lenc_n_ret:
    ret

# prim_enc_feature : EDI = form id -> EAX = feature id (index into prim_enc_feature_names).
prim_enc_feature:
    lea   rcx, [rip + prim_enc_rows]
    mov   eax, edi
    shl   eax, 4
    movzx eax, word ptr [rcx + rax + 10]
    ret
