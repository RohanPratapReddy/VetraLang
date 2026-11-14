# =============================================================================
# 13_intrinsics.inc : memory intrinsics and the six $sys_* calls (plan 5.7; master 2.1, 16.1; seed contract table B)
#
#   load_u8(p)        -> eval p ; movzx eax, byte ptr [rax]                    (0F B6 00)   type uint8
#   load_i64(p)       -> eval p ; mov rax, qword ptr [rax]                     (48 8B 00)   type int64
#   store_u8(p, v)    -> eval p ; push ; eval v ; mov rdx,rax ; pop rax ; mov byte ptr [rax], dl   (88 10)   type void
#   store_i64(p, v)   -> same shape, mov qword ptr [rax], rdx                  (48 89 10)   type void
#   addr_of(name)     -> lea rax, [rbp - 8*(1+slot)]  (name must be a local or a parameter)   type ptr
#   $sys_read/$sys_write/$sys_close/$sys_exit : arguments popped into RDI,RSI,RDX then  mov eax,N ; syscall
#   $sys_open(path, flags, mode) : openat shifted form  mov r10,rdx ; mov rdx,rsi ; mov rsi,rdi ; mov rdi,-100 ; mov eax,257 ; syscall
#   $sys_mmap(len) : mov rsi,rdi ; xor edi,edi ; mov edx,3 ; mov r10d,0x22 ; mov r8,-1 ; xor r9d,r9d ; mov eax,9 ; syscall
#   Results of the $sys_* calls (RAX, -errno on failure) have type int64 and are returned unchanged.
# Local labels .L13_*.
# =============================================================================
.text

# ---------------------------------------------------------------------------------------------
# s0_intrinsic_lookup : RDI = identifier pointer, RSI = length  ->  EAX = intrinsic id
#   (1 load_u8, 2 load_i64, 3 store_u8, 4 store_i64, 5 addr_of) or 0 when the name is not an intrinsic.
# ---------------------------------------------------------------------------------------------
s0_intrinsic_lookup:
    push  rbx
    push  r12
    push  r13
    mov   r12, rdi
    mov   r13, rsi
    lea   rbx, [rip + .L13_names]
.L13_il_loop:
    cmp   byte ptr [rbx], 0
    je    .L13_il_none
    lea   rdi, [rbx + 1]
    mov   rsi, r12
    mov   rdx, r13
    call  s0_str_is
    test  eax, eax
    jnz   .L13_il_hit
    lea   rdi, [rbx + 1]
    call  s0_strlen
    lea   rbx, [rbx + rax + 2]
    jmp   .L13_il_loop
.L13_il_hit:
    movzx eax, byte ptr [rbx]
    jmp   .L13_il_ret
.L13_il_none:
    xor   eax, eax
.L13_il_ret:
    pop   r13
    pop   r12
    pop   rbx
    ret

# ---------------------------------------------------------------------------------------------
# s0_parse_intrinsic : EDI = intrinsic id (s0_intrinsic_lookup); the current token is '('.  Parses the argument list,
#   emits the code  ->  RAX = type, RDX = 0.  Errors: wrong argument count / bad addr_of operand -> ERR_BOOT_001.
# ---------------------------------------------------------------------------------------------
s0_parse_intrinsic:
    push  rbx
    mov   ebx, edi
    cmp   ebx, 5
    je    .L13_addr_of
    cmp   ebx, 3
    jae   .L13_store
    # ---- load_u8 / load_i64
    mov   edi, T_OP_LPAREN
    call  s0_expect
    call  s0_parse_expr
    LDS   rax, S0_tok_kind
    cmp   eax, T_OP_RPAREN
    jne   .L13_arity
    mov   edi, T_OP_RPAREN
    call  s0_expect
    cmp   ebx, 1
    jne   .L13_load_i64
    lea   rsi, [rip + .L13_b_load_u8]
    mov   ecx, 3
    call  s0_emit_bytes
    mov   eax, TY_UINT8
    jmp   .L13_ret
.L13_load_i64:
    call  s0_e_load_i64_ptr
    mov   eax, TY_INT64
    jmp   .L13_ret
.L13_store:
    mov   edi, T_OP_LPAREN
    call  s0_expect
    call  s0_parse_expr
    call  s0_e_push_rax
    inc   qword ptr [rip + S0 + S0_push_depth]
    LDS   rax, S0_tok_kind
    cmp   eax, T_OP_COMMA
    jne   .L13_arity
    call  s0_lex_next
    call  s0_parse_expr
    LDS   rax, S0_tok_kind
    cmp   eax, T_OP_RPAREN
    jne   .L13_arity
    lea   rsi, [rip + .L13_b_mov_rdx_rax]
    mov   ecx, 3
    call  s0_emit_bytes
    call  s0_e_pop_rax
    dec   qword ptr [rip + S0 + S0_push_depth]
    mov   edi, T_OP_RPAREN
    call  s0_expect
    cmp   ebx, 3
    jne   .L13_store_i64
    lea   rsi, [rip + .L13_b_store_u8]
    mov   ecx, 2
    call  s0_emit_bytes
    jmp   .L13_void
.L13_store_i64:
    call  s0_e_store_i64_ptr
.L13_void:
    mov   eax, TY_VOID
    jmp   .L13_ret
.L13_addr_of:
    mov   edi, T_OP_LPAREN
    call  s0_expect
    LDS   rax, S0_tok_kind
    cmp   eax, T_IDENT
    jne   .L13_addr_bad
    LDS   rdi, S0_tok_value
    LDS   rsi, S0_tok_ptr
    LDS   rdx, S0_tok_len
    call  s0_lookup_var
    test  rax, rax
    jz    .L13_addr_bad
    mov   rcx, qword ptr [rax + SYM_KIND]
    cmp   rcx, SYM_LOCAL
    je    .L13_addr_ok
    cmp   rcx, SYM_PARAM
    jne   .L13_addr_bad
.L13_addr_ok:
    mov   rbx, qword ptr [rax + SYM_ADDR]
    call  s0_lex_next
    mov   edi, T_OP_RPAREN
    call  s0_expect
    mov   rdi, rbx
    call  s0_e_lea_local
    mov   eax, TY_PTR
    jmp   .L13_ret
.L13_addr_bad:
    SYNTAX "addr_of needs the name of a local variable or parameter"
.L13_arity:
    SYNTAX "wrong number of arguments for an intrinsic"
.L13_ret:
    xor   edx, edx
    pop   rbx
    ret

# ---------------------------------------------------------------------------------------------
# s0_parse_sys_call : EDI = token kind T_KW_SYS_* (the current token).  Consumes it, parses the argument list, checks
#   the arity (open 3, read 3, write 3, close 1, mmap 1, exit 1), emits the pops and the syscall sequence
#   ->  RAX = TY_INT64, RDX = 0.
# ---------------------------------------------------------------------------------------------
s0_parse_sys_call:
    push  rbx
    push  r12
    mov   ebx, edi
    call  s0_lex_next
    call  s0_parse_call_args
    mov   r12d, eax
    lea   rax, [rip + .L13_sys_arity]
    mov   ecx, ebx
    sub   ecx, T_KW_SYS_OPEN
    movzx eax, byte ptr [rax + rcx]
    cmp   eax, r12d
    jne   .L13_sys_arity_bad
    mov   edi, r12d
    call  s0_pop_args
    cmp   ebx, T_KW_SYS_OPEN
    jne   .L13_s1
    lea   rsi, [rip + .L13_b_open_shift]
    mov   ecx, 9
    call  s0_emit_bytes
    call  s0_e_sys_open
    jmp   .L13_sys_done
.L13_s1:
    cmp   ebx, T_KW_SYS_READ
    jne   .L13_s2
    call  s0_e_sys_read
    jmp   .L13_sys_done
.L13_s2:
    cmp   ebx, T_KW_SYS_WRITE
    jne   .L13_s3
    call  s0_e_sys_write
    jmp   .L13_sys_done
.L13_s3:
    cmp   ebx, T_KW_SYS_CLOSE
    jne   .L13_s4
    call  s0_e_sys_close
    jmp   .L13_sys_done
.L13_s4:
    cmp   ebx, T_KW_SYS_MMAP
    jne   .L13_s5
    lea   rsi, [rip + .L13_b_mov_rsi_rdi]
    mov   ecx, 3
    call  s0_emit_bytes
    call  s0_e_sys_mmap
    jmp   .L13_sys_done
.L13_s5:
    call  s0_e_sys_exit
.L13_sys_done:
    mov   eax, TY_INT64
    xor   edx, edx
    pop   r12
    pop   rbx
    ret
.L13_sys_arity_bad:
    SYNTAX "wrong number of arguments for an intrinsic"

.section .rodata
.L13_names:
    .byte 1
    .asciz "load_u8"
    .byte 2
    .asciz "load_i64"
    .byte 3
    .asciz "store_u8"
    .byte 4
    .asciz "store_i64"
    .byte 5
    .asciz "addr_of"
    .byte 0
.L13_sys_arity:  .byte 3, 3, 3, 1, 1, 1          # open read write close mmap exit
.L13_b_load_u8:      .byte 0x0F, 0xB6, 0x00      # movzx eax, byte ptr [rax]
.L13_b_mov_rdx_rax:  .byte 0x48, 0x89, 0xC2      # mov rdx, rax
.L13_b_store_u8:     .byte 0x88, 0x10            # mov byte ptr [rax], dl
.L13_b_mov_rsi_rdi:  .byte 0x48, 0x89, 0xFE      # mov rsi, rdi
.L13_b_open_shift:   .byte 0x49, 0x89, 0xD2, 0x48, 0x89, 0xF2, 0x48, 0x89, 0xFE   # mov r10,rdx ; mov rdx,rsi ; mov rsi,rdi
.text
