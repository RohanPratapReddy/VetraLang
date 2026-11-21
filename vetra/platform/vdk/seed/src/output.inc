# =============================================================================
# output.inc : output file creation (contract: docs/.vetra/platform/vdk/seed/INTERFACES.md output)
# Reused/tested source: docs/vetra/x86_64/4-std-core-file-others.md snippet 5 (vt_fs_write_file), master 15.4 rule 4.
# Also hosts prim_st_base, the selftest entry of the base layer (02..06, 15).
# =============================================================================
.text

# ---------------------------------------------------------------------------------------------
# prim_out_file: RDI = ptr, RSI = len  ->  RAX = 0. Writes the bytes to the file named ST_outname:
#   openat(AT_FDCWD, name, O_WRONLY|O_CREAT|O_TRUNC = 0x241, 0600) (EINTR retried), prim_write_all (EINTR/short writes),
#   fchmod(fd, 0755) so the final mode does not depend on the umask, close. ST_outfd holds the fd while open.
# Errors, all ERR_BOOT_006 with the errno in the message: "cannot create output file", "cannot write output file",
# "cannot chmod output file", "cannot close output file". A partial file stays on disk after a write failure.
# len = 0 creates an empty 0755 file. Clobbers all scratch registers.
# ---------------------------------------------------------------------------------------------
prim_out_file:
    push  rbx
    push  r12
    push  r13
    mov   r12, rdi                      # data
    mov   r13, rsi                      # length
    LDS   rdi, ST_outname
    mov   esi, O_WRONLY_CREAT_TRUNC
    mov   edx, 0600
    call  prim_open_file
    test  rax, rax
    js    .Lout_open_fail
    mov   ebx, eax
    STS   ST_outfd, rax
    mov   edi, ebx
    mov   rsi, r12
    mov   rdx, r13
    call  prim_write_all
    test  rax, rax
    js    .Lout_write_fail
    mov   edi, ebx
    mov   esi, 0755
    call  prim_sys_fchmod
    test  rax, rax
    js    .Lout_chmod_fail
    mov   edi, ebx
    call  prim_sys_close
    test  rax, rax
    js    .Lout_close_fail
    pop   r13
    pop   r12
    pop   rbx
    xor   eax, eax
    ret
.Lout_open_fail:
    lea   rsi, [rip + .Lout_m_open]
    jmp   .Lout_fail
.Lout_write_fail:
    lea   rsi, [rip + .Lout_m_write]
    jmp   .Lout_fail
.Lout_chmod_fail:
    lea   rsi, [rip + .Lout_m_chmod]
    jmp   .Lout_fail
.Lout_close_fail:
    lea   rsi, [rip + .Lout_m_close]
.Lout_fail:
    neg   rax
    mov   rdx, rax
    mov   edi, ERR_BOOT_006
    jmp   prim_fatal_errno

.section .rodata
.Lout_m_open:  .asciz "cannot create output file"
.Lout_m_write: .asciz "cannot write output file"
.Lout_m_chmod: .asciz "cannot chmod output file"
.Lout_m_close: .asciz "cannot close output file"
.text

.ifdef SELFTEST
# ---------------------------------------------------------------------------------------------
# prim_stb_hash: FNV-1a 64 known answers: "" -> 0xCBF29CE484222325, "a" -> 0xAF63DC4C8601EC8C, "foobar" -> 0x85944171F73967E8,
# streaming update equals one-shot, hash_mix with scope 0 is the identity. Returns EAX = failures.
# ---------------------------------------------------------------------------------------------
prim_stb_hash:
    push  rbx
    push  r12
    push  r13
    xor   r12d, r12d
    lea   rdi, [rip + .Lstb_empty]
    xor   esi, esi
    call  prim_fnv1a64
    STB_EQ rax, 0xCBF29CE484222325, "hash.fnv1a64.empty"
    lea   rdi, [rip + .Lstb_a]
    mov   esi, 1
    call  prim_fnv1a64
    STB_EQ rax, 0xAF63DC4C8601EC8C, "hash.fnv1a64.a"
    lea   rdi, [rip + .Lstb_foobar]
    mov   esi, 6
    call  prim_fnv1a64
    STB_EQ rax, 0x85944171F73967E8, "hash.fnv1a64.foobar"
    mov   rdi, 0xCBF29CE484222325
    lea   rsi, [rip + .Lstb_foobar]
    mov   edx, 3
    call  prim_fnv1a64_update
    mov   rdi, rax
    lea   rsi, [rip + .Lstb_foobar + 3]
    mov   edx, 3
    call  prim_fnv1a64_update
    STB_EQ rax, 0x85944171F73967E8, "hash.fnv1a64.update_split"
    mov   rdi, 0x1234
    xor   esi, esi
    call  prim_hash_mix
    STB_EQ rax, 0x1234, "hash.mix.scope0_identity"
    mov   eax, r12d
    pop   r13
    pop   r12
    pop   rbx
    ret
.section .rodata
.Lstb_a:      .ascii "a"
.Lstb_foobar: .ascii "foobar"
.text

# ---------------------------------------------------------------------------------------------
# prim_st_base: selftest entry of the base layer: sys, strings, hash, arena. Returns EAX = number of failed tests.
# Preserves RBX, R12-R15 (the caller keeps its failure counter in R12D).
# ---------------------------------------------------------------------------------------------
prim_st_base:
    push  rbx
    push  r12
    xor   ebx, ebx
    call  prim_stb_sys
    add   ebx, eax
    call  prim_stb_strings
    add   ebx, eax
    call  prim_stb_hash
    add   ebx, eax
    call  prim_stb_arena
    add   ebx, eax
    mov   eax, ebx
    pop   r12
    pop   rbx
    ret
.endif
