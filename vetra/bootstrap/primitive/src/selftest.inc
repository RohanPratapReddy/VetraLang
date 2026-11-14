# =============================================================================
# selftest.inc : in-binary self-test driver (only assembled with -defsym SELFTEST=1)
# Each module defines, inside its own file under `.ifdef SELFTEST`, a routine
#     prim_st_<module>: runs its known-answer tests, prints one line per test through prim_st_report,
#                     returns EAX = number of FAILED tests.
# Modules: base (02..06,15), lex (07), emit (08,09), parse (10..14).  Missing modules are skipped.
# prim_st_report: RDI = pointer to NUL-terminated test name, ESI = 1 pass / 0 fail. Prints "PASS name\n" / "FAIL name\n" to fd 1.
# prim_selftest_main: runs all modules, prints "SELFTEST <failures> failures", exits 0 if none else 1.
# =============================================================================
.text
prim_st_report:
    push rbx
    push r12
    mov  r12, rdi
    mov  ebx, esi
    xor  edx, edx
.Lstr_len:
    cmp  byte ptr [r12 + rdx], 0
    je   .Lstr_have
    inc  rdx
    jmp  .Lstr_len
.Lstr_have:
    push rdx
    mov  edi, 1
    test ebx, ebx
    lea  rsi, [rip + .Lst_pass]
    lea  rax, [rip + .Lst_fail]
    cmovz rsi, rax
    mov  edx, 5
    mov  eax, SYS_write
    syscall
    pop  rdx
    mov  edi, 1
    mov  rsi, r12
    mov  eax, SYS_write
    syscall
    mov  edi, 1
    lea  rsi, [rip + .Lst_nl]
    mov  edx, 1
    mov  eax, SYS_write
    syscall
    pop  r12
    pop  rbx
    ret

prim_selftest_main:
    xor  r12d, r12d
.ifdef prim_st_base
    call prim_st_base
    add  r12d, eax
.endif
.ifdef prim_st_lex
    call prim_st_lex
    add  r12d, eax
.endif
.ifdef prim_st_emit
    call prim_st_emit
    add  r12d, eax
.endif
.ifdef prim_st_parse
    call prim_st_parse
    add  r12d, eax
.endif
    mov  edi, 1
    lea  rsi, [rip + .Lst_total]
    mov  edx, 9
    mov  eax, SYS_write
    syscall
    lea  rsi, [rip + .Lst_buf]
    mov  eax, r12d
    cmp  eax, 99
    jbe  .Lst_clamped
    mov  eax, 99                          # clamp: the summary prints two digits ("99" means 99 or more failures)
.Lst_clamped:
    mov  ecx, 10
    xor  edx, edx
    div  ecx
    add  al, '0'
    add  dl, '0'
    mov  byte ptr [rsi], al
    mov  byte ptr [rsi + 1], dl
    mov  edi, 1
    mov  edx, 2
    mov  eax, SYS_write
    syscall
    mov  edi, 1
    lea  rsi, [rip + .Lst_tail]
    mov  edx, 10
    mov  eax, SYS_write
    syscall
    xor  edi, edi
    test r12d, r12d
    setnz dil
    mov  eax, SYS_exit_group
    syscall

.section .rodata
.Lst_pass:  .ascii "PASS "
.Lst_fail:  .ascii "FAIL "
.Lst_nl:    .ascii "\n"
.Lst_total: .ascii "SELFTEST "
.Lst_tail:  .ascii " failures\n"
.bss
.Lst_buf:   .skip 8
