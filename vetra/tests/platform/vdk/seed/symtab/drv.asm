# =============================================================================
# drv.asm : private test driver for symbols.inc / emitter.inc (layers tests/platform/vdk/seed/symtab and tests/platform/vdk/seed/bytes).
# Independent of the other modules: it supplies stub prim_fatal / prim_fail_region (same output contract as diagnostics.inc:
# "[ERR_BOOT_00n] <message>\n" on fd 2, exit 1) and its own scratch memory.  Usage:  drv <scenario>
#   selftest      run prim_selftest_main (the in-binary prim_st_emit; needs -defsym SELFTEST=1)
#   code-full | code-full-straddle | fix-full | sym-full | sym-exact | patch-overflow | patch-bad-site |
#   unresolved-fn | unresolved-main | frame-big | field-big | spill-bad | dump
# Build: as --64 -defsym DEBUG=1 [-defsym SELFTEST=1] -I <primitive>/src -I <this dir> -I <tests/platform/vdk/seed/bytes> drv.asm
# =============================================================================
.intel_syntax noprefix
.include "definitions.inc"
.include "hash.inc"
.include "symbols.inc"
.include "emitter.inc"
.ifdef SELFTEST
.include "selftest.inc"
.endif

.text
# prim_fatal (stub): EDI = tag, RSI = message -> "[ERR_BOOT_00n] <msg>\n" to fd 2, exit(1)
prim_fatal:
    mov   r12d, edi
    mov   r13, rsi
    lea   rsi, [rip + .Ldrv_pre]
    mov   edx, 12
    mov   edi, 2
    mov   eax, SYS_write
    syscall
    lea   rsi, [rip + .Ldrv_digits]
    mov   edx, 1
    add   rsi, r12
    mov   edi, 2
    mov   eax, SYS_write
    syscall
    lea   rsi, [rip + .Ldrv_close]
    mov   edx, 2                           # "] "
    mov   edi, 2
    mov   eax, SYS_write
    syscall
    xor   edx, edx
.Ldrv_fl:
    cmp   byte ptr [r13 + rdx], 0
    je    .Ldrv_fe
    inc   rdx
    jmp   .Ldrv_fl
.Ldrv_fe:
    mov   rsi, r13
    mov   edi, 2
    mov   eax, SYS_write
    syscall
    lea   rsi, [rip + .Ldrv_nl]
    mov   edx, 1
    mov   edi, 2
    mov   eax, SYS_write
    syscall
    mov   edi, 1
    mov   eax, SYS_exit_group
    syscall

# prim_fail_region (stub): EDI = REG_* -> "[ERR_BOOT_002] <region> full; --arena-mb hint"
prim_fail_region:
    lea   rax, [rip + .Ldrv_regmsgs]
    mov   rsi, qword ptr [rax + rdi*8]
    mov   edi, 2
    jmp   prim_fatal

.section .rodata
.Ldrv_pre:    .ascii "[ERR_BOOT_00"
.Ldrv_digits: .ascii "0123456789"
.Ldrv_close:  .ascii "] "
.Ldrv_nl:     .ascii "\n"
.Ldrv_regmsgs: .quad .Ldrv_r0, .Ldrv_r1, .Ldrv_r2, .Ldrv_r3, .Ldrv_r4
.Ldrv_r0: .asciz "source buffer full; --arena-mb hint"
.Ldrv_r1: .asciz "symbol table full; --arena-mb hint"
.Ldrv_r2: .asciz "codegen buffer full; --arena-mb hint"
.Ldrv_r3: .asciz "patch table full; --arena-mb hint"
.Ldrv_r4: .asciz "data region full; --arena-mb hint"
.Ldrv_ok: .asciz "ok\n"

.section .rodata
.Ldrv_sn0: .asciz "selftest"
.Ldrv_sn1: .asciz "code-full"
.Ldrv_sn2: .asciz "code-full-straddle"
.Ldrv_sn3: .asciz "fix-full"
.Ldrv_sn4: .asciz "sym-full"
.Ldrv_sn5: .asciz "sym-exact"
.Ldrv_sn6: .asciz "patch-overflow"
.Ldrv_sn7: .asciz "patch-bad-site"
.Ldrv_sn8: .asciz "unresolved-fn"
.Ldrv_sn9: .asciz "unresolved-main"
.Ldrv_sn10: .asciz "frame-big"
.Ldrv_sn11: .asciz "field-big"
.Ldrv_sn12: .asciz "spill-bad"
.Ldrv_sn13: .asciz "dump"
.balign 8
.Ldrv_tab_start:
    .quad .Ldrv_sn0, .Ldrv_selftest
    .quad .Ldrv_sn1, .Ldrv_code_full
    .quad .Ldrv_sn2, .Ldrv_code_straddle
    .quad .Ldrv_sn3, .Ldrv_fix_full
    .quad .Ldrv_sn4, .Ldrv_sym_full
    .quad .Ldrv_sn5, .Ldrv_sym_exact
    .quad .Ldrv_sn6, .Ldrv_patch_ovf
    .quad .Ldrv_sn7, .Ldrv_patch_bad
    .quad .Ldrv_sn8, .Ldrv_unres_fn
    .quad .Ldrv_sn9, .Ldrv_unres_main
    .quad .Ldrv_sn10, .Ldrv_frame_big
    .quad .Ldrv_sn11, .Ldrv_field_big
    .quad .Ldrv_sn12, .Ldrv_spill_bad
    .quad .Ldrv_sn13, .Ldrv_dump
    .quad 0, 0
.text

.globl _start
_start:
    cmp   qword ptr [rsp], 2
    jb    .Ldrv_usage
    mov   r13, qword ptr [rsp + 16]        # argv[1]
    lea   r14, [rip + .Ldrv_tab_start]
.Ldrv_find:
    mov   rsi, qword ptr [r14]
    test  rsi, rsi
    jz    .Ldrv_usage
    xor   ecx, ecx
.Ldrv_cmp:
    movzx eax, byte ptr [rsi + rcx]
    cmp   al, byte ptr [r13 + rcx]
    jne   .Ldrv_nx
    test  al, al
    jz    .Ldrv_go
    inc   rcx
    jmp   .Ldrv_cmp
.Ldrv_nx:
    add   r14, 16
    jmp   .Ldrv_find
.Ldrv_go:
    call  qword ptr [r14 + 8]
    # scenario returned: success
    mov   edi, 1
    lea   rsi, [rip + .Ldrv_ok]
    mov   edx, 3
    mov   eax, SYS_write
    syscall
    xor   edi, edi
    mov   eax, SYS_exit_group
    syscall
.Ldrv_usage:
    mov   edi, 2
    mov   eax, SYS_exit_group
    syscall

# ---- scratch memory and setup ------------------------------------------------------------------------------------
.bss
.balign 4096
.Ldrv_sym:   .skip 32768 * 64
.Ldrv_patch: .skip 65536 * 16
.Ldrv_code:  .skip 65536
.Ldrv_src:   .skip 4096
.balign 8
.Ldrv_S0save: .skip 8
.text

# .Ldrv_init : RDI = code buffer size in bytes.  Points STATE at the scratch regions (symbols 32768 slots, patch 65536).
.Ldrv_init:
    lea   rax, [rip + .Ldrv_code]
    STS   ST_code_base, rax
    STS   ST_code_cur, rax
    add   rax, rdi
    STS   ST_code_end, rax
    lea   rax, [rip + .Ldrv_sym]
    STS   ST_sym_base, rax
    mov   eax, 32768
    STS   ST_sym_cap, rax
    lea   rax, [rip + .Ldrv_patch]
    STS   ST_patch_base, rax
    mov   eax, 65536
    STS   ST_patch_cap, rax
    lea   rax, [rip + .Ldrv_src]
    STS   ST_src_base, rax
    ret

# .Ldrv_ins : EDI = kind, ESI = source offset of the name, EDX = length, ECX = scope -> RAX = record (hash = FNV of text)
.Ldrv_ins:
    push  rbx
    push  r12
    push  r13
    push  r14
    mov   r12d, edi
    mov   r13d, esi
    mov   r14d, edx
    mov   ebx, ecx
    lea   rdi, [rip + .Ldrv_src]
    add   rdi, r13
    mov   rsi, r14
    call  prim_fnv1a64
    mov   rsi, rax
    mov   edi, r12d
    mov   edx, ebx
    lea   rcx, [rip + .Ldrv_src]
    add   rcx, r13
    mov   r8, r14
    call  prim_sym_insert
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret

.Ldrv_selftest:
.ifdef SELFTEST
    jmp   prim_selftest_main
.else
    mov   edi, 3
    mov   eax, SYS_exit_group
    syscall
.endif

# code buffer of 16 bytes: two u64 fit, a third byte does not
.Ldrv_code_full:
    mov   edi, 16
    call  .Ldrv_init
    xor   edi, edi
    call  prim_emit_u64
    xor   edi, edi
    call  prim_emit_u64
    xor   edi, edi
    call  prim_emit_u8                       # fatal: ERR_BOOT_002
    ret

# 3 bytes of room, a 10-byte mov rax, imm64 does not fit (nothing is partially written)
.Ldrv_code_straddle:
    mov   edi, 3
    call  .Ldrv_init
    mov   rdi, -1
    call  prim_e_mov_rax_imm64
    ret

.Ldrv_fix_full:
    mov   edi, 4096
    call  .Ldrv_init
    xor   r12d, r12d
.Ldrv_ff:
    lea   rdi, [rip + .Ldrv_code]
    mov   esi, 1
    call  prim_fix_add
    inc   r12d
    cmp   r12d, 65536
    jb    .Ldrv_ff
    lea   rdi, [rip + .Ldrv_code]
    mov   esi, 1
    call  prim_fix_add                       # the 65,537th: fatal ERR_BOOT_002
    ret

# 16,384 inserts are fine
.Ldrv_sym_exact:
    mov   edi, 64
    call  .Ldrv_init
    xor   r12d, r12d
.Ldrv_se:
    mov   edi, SYM_BUF
    mov   rsi, r12
    xor   edx, edx
    lea   rcx, [rip + .Ldrv_src]
    mov   r8d, 1
    call  prim_sym_insert
    inc   r12d
    cmp   r12d, 16384
    jb    .Ldrv_se
    ret

# the 16,385th insert is fatal
.Ldrv_sym_full:
    call  .Ldrv_sym_exact
    mov   edi, SYM_BUF
    mov   esi, 99999
    xor   edx, edx
    lea   rcx, [rip + .Ldrv_src]
    mov   r8d, 1
    call  prim_sym_insert
    ret

.Ldrv_patch_ovf:
    mov   edi, 64
    call  .Ldrv_init
    call  prim_e_call_rel32
    mov   rdi, rax
    mov   rsi, 0x80000000
    lea   rsi, [rdi + 4 + rsi]
    call  prim_patch_rel32
    ret

.Ldrv_patch_bad:
    mov   edi, 64
    call  .Ldrv_init
    call  prim_e_call_rel32
    lea   rdi, [rax + 100]                 # site beyond the emitted code
    mov   rsi, rax
    call  prim_patch_rel32
    ret

.Ldrv_unres_fn:
    mov   edi, 64
    call  .Ldrv_init
    lea   rax, [rip + .Ldrv_src]
    mov   dword ptr [rax], 0x006f6f66      # "foo"
    mov   edi, SYM_FN
    xor   esi, esi
    mov   edx, 3
    xor   ecx, ecx
    call  .Ldrv_ins
    mov   qword ptr [rax + SYM_ADDR], -1
    mov   rdi, rax
    call  prim_sym_index_of
    mov   r12, rax
    call  prim_e_call_rel32
    mov   rdi, rax
    mov   rsi, r12
    call  prim_fix_add
    call  prim_fix_resolve_all
    ret

.Ldrv_unres_main:
    mov   edi, 64
    call  .Ldrv_init
    call  prim_e_call_rel32
    mov   rdi, rax
    mov   esi, LABEL_MAIN
    call  prim_fix_add
    call  prim_fix_resolve_all
    ret

.Ldrv_frame_big:
    mov   edi, 64
    call  .Ldrv_init
    mov   edi, 0x10000000
    call  prim_e_load_local
    ret

.Ldrv_field_big:
    mov   edi, 64
    call  .Ldrv_init
    mov   edi, 0x10000000
    call  prim_e_load_field
    ret

.Ldrv_spill_bad:
    mov   edi, 64
    call  .Ldrv_init
    mov   edi, 6
    xor   esi, esi
    call  prim_e_spill_param
    ret

# dump: main(fn, addr 16, 2 params, type 1), struct P {x, y}, buf "buf" (addr 4096 size 64), local "loc" in scope 1
.Ldrv_dump:
    mov   edi, 64
    call  .Ldrv_init
    lea   rax, [rip + .Ldrv_src]
    mov   dword ptr [rax], 0x6e69616d      # "main"
    mov   byte ptr [rax + 4], 'P'
    mov   byte ptr [rax + 5], 'x'
    mov   byte ptr [rax + 6], 'y'
    mov   dword ptr [rax + 7], 0x00667562  # "buf"
    mov   dword ptr [rax + 10], 0x00636f6c # "loc"
    mov   edi, SYM_FN
    xor   esi, esi
    mov   edx, 4
    xor   ecx, ecx
    call  .Ldrv_ins
    mov   qword ptr [rax + SYM_ADDR], 16
    mov   qword ptr [rax + SYM_NPARAM], 2
    mov   qword ptr [rax + SYM_TYPE], TY_INT64
    mov   edi, SYM_STRUCT
    mov   esi, 4
    mov   edx, 1
    xor   ecx, ecx
    call  .Ldrv_ins
    mov   r12, rax
    lea   rax, [rip + .Ldrv_src]
    lea   rdi, [rax + 5]
    mov   esi, 1
    call  prim_fnv1a64
    mov   rsi, rax
    mov   rdi, r12
    lea   rdx, [rip + .Ldrv_src + 5]
    mov   ecx, 1
    call  prim_struct_add_field
    lea   rdi, [rip + .Ldrv_src + 6]
    mov   esi, 1
    call  prim_fnv1a64
    mov   rsi, rax
    mov   rdi, r12
    lea   rdx, [rip + .Ldrv_src + 6]
    mov   ecx, 1
    call  prim_struct_add_field
    mov   edi, SYM_BUF
    mov   esi, 7
    mov   edx, 3
    xor   ecx, ecx
    call  .Ldrv_ins
    mov   qword ptr [rax + SYM_ADDR], 4096
    mov   qword ptr [rax + SYM_SIZE], 64
    mov   edi, SYM_LOCAL
    mov   esi, 10
    mov   edx, 3
    mov   ecx, 1
    call  .Ldrv_ins
    mov   qword ptr [rax + SYM_ADDR], 2
    mov   qword ptr [rax + SYM_TYPE], TY_INT64
    call  prim_dump_symbols
    ret

.bss
.balign 4096
.globl STATE
STATE:  .skip ST_SIZE
