# =============================================================================
# intrinsics.inc : memory intrinsics and the six $sys_* calls (master 2.1, 16.1; seed contract table B)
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
# Local labels .Lintr_*.
# =============================================================================
.text

# ---------------------------------------------------------------------------------------------
# prim_intrinsic_lookup : RDI = identifier pointer, RSI = length  ->  EAX = intrinsic id
#   (1 load_u8, 2 load_i64, 3 store_u8, 4 store_i64, 5 addr_of) or 0 when the name is not an intrinsic.
# ---------------------------------------------------------------------------------------------
prim_intrinsic_lookup:
    push  rbx
    push  r12
    push  r13
    mov   r12, rdi
    mov   r13, rsi
    lea   rbx, [rip + .Lintr_names]
.Lintr_il_loop:
    cmp   byte ptr [rbx], 0
    je    .Lintr_il_none
    lea   rdi, [rbx + 1]
    mov   rsi, r12
    mov   rdx, r13
    call  prim_str_is
    test  eax, eax
    jnz   .Lintr_il_hit
    lea   rdi, [rbx + 1]
    call  prim_strlen
    lea   rbx, [rbx + rax + 2]
    jmp   .Lintr_il_loop
.Lintr_il_hit:
    movzx eax, byte ptr [rbx]
    jmp   .Lintr_il_ret
.Lintr_il_none:
    xor   eax, eax
.Lintr_il_ret:
    pop   r13
    pop   r12
    pop   rbx
    ret

# ---------------------------------------------------------------------------------------------
# prim_parse_intrinsic : EDI = intrinsic id (prim_intrinsic_lookup); the current token is '('.  Parses the argument list,
#   emits the code  ->  RAX = type, RDX = 0.  Errors: wrong argument count / bad addr_of operand -> ERR_BOOT_001.
# ---------------------------------------------------------------------------------------------
prim_parse_intrinsic:
    push  rbx
    mov   ebx, edi
    cmp   ebx, 5
    je    .Lintr_addr_of
    cmp   ebx, 3
    jae   .Lintr_store
    # ---- load_u8 / load_i64
    mov   edi, T_OP_LPAREN
    call  prim_expect
    call  prim_parse_expr
    LDS   rax, ST_tok_kind
    cmp   eax, T_OP_RPAREN
    jne   .Lintr_arity
    mov   edi, T_OP_RPAREN
    call  prim_expect
    cmp   ebx, 1
    jne   .Lintr_load_i64
    lea   rsi, [rip + .Lintr_b_load_u8]
    mov   ecx, 3
    call  prim_emit_bytes
    mov   eax, TY_UINT8
    jmp   .Lintr_ret
.Lintr_load_i64:
    call  prim_e_load_i64_ptr
    mov   eax, TY_INT64
    jmp   .Lintr_ret
.Lintr_store:
    mov   edi, T_OP_LPAREN
    call  prim_expect
    call  prim_parse_expr
    call  prim_e_push_rax
    inc   qword ptr [rip + STATE + ST_push_depth]
    LDS   rax, ST_tok_kind
    cmp   eax, T_OP_COMMA
    jne   .Lintr_arity
    call  prim_lex_next
    call  prim_parse_expr
    LDS   rax, ST_tok_kind
    cmp   eax, T_OP_RPAREN
    jne   .Lintr_arity
    lea   rsi, [rip + .Lintr_b_mov_rdx_rax]
    mov   ecx, 3
    call  prim_emit_bytes
    call  prim_e_pop_rax
    dec   qword ptr [rip + STATE + ST_push_depth]
    mov   edi, T_OP_RPAREN
    call  prim_expect
    cmp   ebx, 3
    jne   .Lintr_store_i64
    lea   rsi, [rip + .Lintr_b_store_u8]
    mov   ecx, 2
    call  prim_emit_bytes
    jmp   .Lintr_void
.Lintr_store_i64:
    call  prim_e_store_i64_ptr
.Lintr_void:
    mov   eax, TY_VOID
    jmp   .Lintr_ret
.Lintr_addr_of:
    mov   edi, T_OP_LPAREN
    call  prim_expect
    LDS   rax, ST_tok_kind
    cmp   eax, T_IDENT
    jne   .Lintr_addr_bad
    LDS   rdi, ST_tok_value
    LDS   rsi, ST_tok_ptr
    LDS   rdx, ST_tok_len
    call  prim_lookup_var
    test  rax, rax
    jz    .Lintr_addr_bad
    mov   rcx, qword ptr [rax + SYM_KIND]
    cmp   rcx, SYM_LOCAL
    je    .Lintr_addr_ok
    cmp   rcx, SYM_PARAM
    jne   .Lintr_addr_bad
.Lintr_addr_ok:
    mov   rbx, qword ptr [rax + SYM_ADDR]
    call  prim_lex_next
    mov   edi, T_OP_RPAREN
    call  prim_expect
    mov   rdi, rbx
    call  prim_e_lea_local
    mov   eax, TY_PTR
    jmp   .Lintr_ret
.Lintr_addr_bad:
    SYNTAX "addr_of needs the name of a local variable or parameter"
.Lintr_arity:
    SYNTAX "wrong number of arguments for an intrinsic"
.Lintr_ret:
    xor   edx, edx
    pop   rbx
    ret

# ---------------------------------------------------------------------------------------------
# prim_parse_sys_call : EDI = token kind T_KW_SYS_* (the current token).  Consumes it, parses the argument list, checks
#   the arity (open 3, read 3, write 3, close 1, mmap 1, exit 1), emits the pops and the syscall sequence
#   ->  RAX = TY_INT64, RDX = 0.
# ---------------------------------------------------------------------------------------------
prim_parse_sys_call:
    push  rbx
    push  r12
    mov   ebx, edi
    call  prim_lex_next
    call  prim_parse_call_args
    mov   r12d, eax
    lea   rax, [rip + .Lintr_sys_arity]
    mov   ecx, ebx
    sub   ecx, T_KW_SYS_OPEN
    movzx eax, byte ptr [rax + rcx]
    cmp   eax, r12d
    jne   .Lintr_sys_arity_bad
    mov   edi, r12d
    call  prim_pop_args
    cmp   ebx, T_KW_SYS_OPEN
    jne   .Lintr_s1
    lea   rsi, [rip + .Lintr_b_open_shift]
    mov   ecx, 9
    call  prim_emit_bytes
    call  prim_e_sys_open
    jmp   .Lintr_sys_done
.Lintr_s1:
    cmp   ebx, T_KW_SYS_READ
    jne   .Lintr_s2
    call  prim_e_sys_read
    jmp   .Lintr_sys_done
.Lintr_s2:
    cmp   ebx, T_KW_SYS_WRITE
    jne   .Lintr_s3
    call  prim_e_sys_write
    jmp   .Lintr_sys_done
.Lintr_s3:
    cmp   ebx, T_KW_SYS_CLOSE
    jne   .Lintr_s4
    call  prim_e_sys_close
    jmp   .Lintr_sys_done
.Lintr_s4:
    cmp   ebx, T_KW_SYS_MMAP
    jne   .Lintr_s5
    lea   rsi, [rip + .Lintr_b_mov_rsi_rdi]
    mov   ecx, 3
    call  prim_emit_bytes
    call  prim_e_sys_mmap
    jmp   .Lintr_sys_done
.Lintr_s5:
    call  prim_e_sys_exit
.Lintr_sys_done:
    mov   eax, TY_INT64
    xor   edx, edx
    pop   r12
    pop   rbx
    ret
.Lintr_sys_arity_bad:
    SYNTAX "wrong number of arguments for an intrinsic"

.section .rodata
.Lintr_names:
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
.Lintr_sys_arity:  .byte 3, 3, 3, 1, 1, 1          # open read write close mmap exit
.Lintr_b_load_u8:      .byte 0x0F, 0xB6, 0x00      # movzx eax, byte ptr [rax]
.Lintr_b_mov_rdx_rax:  .byte 0x48, 0x89, 0xC2      # mov rdx, rax
.Lintr_b_store_u8:     .byte 0x88, 0x10            # mov byte ptr [rax], dl
.Lintr_b_mov_rsi_rdi:  .byte 0x48, 0x89, 0xFE      # mov rsi, rdi
.Lintr_b_open_shift:   .byte 0x49, 0x89, 0xD2, 0x48, 0x89, 0xF2, 0x48, 0x89, 0xFE   # mov r10,rdx ; mov rdx,rsi ; mov rsi,rdi
.text
