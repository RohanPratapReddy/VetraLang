# =============================================================================
# syscalls.inc : raw Linux syscall wrappers and whole-file I/O loops (contract: docs/.vetra/platform/vdk/seed/INTERFACES.md syscalls)
# Reused/tested source: docs/vetra/x86_64/4-std-core-file-others.md snippet 4 (vt_io_*), snippet 5 (vt_fs_*),
#                       docs/vetra/x86_64/3-engines-non-std.md snippet 3 (sys_write_all).
# Every wrapper returns RAX = result or -errno (value in [-4095,-1]). The kernel clobbers RCX and R11.
# Syscalls issued by the release binary (strace gate): read write openat close mmap fchmod exit_group.
# =============================================================================
.text

# ---------------------------------------------------------------------------------------------
# prim_sys_read: RDI = fd, RSI = buf, RDX = n  ->  RAX = bytes read or -errno.  Clobbers RCX, R11. No retry (see prim_read_all).
# ---------------------------------------------------------------------------------------------
prim_sys_read:
    mov   eax, SYS_read
    syscall
    ret

# ---------------------------------------------------------------------------------------------
# prim_sys_write: RDI = fd, RSI = buf, RDX = n  ->  RAX = bytes written or -errno.  Clobbers RCX, R11. No retry (see prim_write_all).
# ---------------------------------------------------------------------------------------------
prim_sys_write:
    mov   eax, SYS_write
    syscall
    ret

# ---------------------------------------------------------------------------------------------
# prim_sys_openat: RDI = NUL-terminated path, RSI = flags, RDX = mode  ->  RAX = fd or -errno.
# dirfd is fixed to AT_FDCWD. Clobbers RCX, RDX, RSI, RDI, R10, R11. No retry (see prim_open_file).
# ---------------------------------------------------------------------------------------------
prim_sys_openat:
    mov   r10, rdx
    mov   rdx, rsi
    mov   rsi, rdi
    mov   edi, AT_FDCWD
    mov   eax, SYS_openat
    syscall
    ret

# ---------------------------------------------------------------------------------------------
# prim_sys_close: RDI = fd  ->  RAX = 0 or -errno.  Clobbers RCX, R11. (Never retried: after EINTR the fd state is unspecified.)
# ---------------------------------------------------------------------------------------------
prim_sys_close:
    mov   eax, SYS_close
    syscall
    ret

# ---------------------------------------------------------------------------------------------
# prim_sys_mmap: RDI = length  ->  RAX = address or -errno. Anonymous, private, PROT_READ|PROT_WRITE (never PROT_EXEC).
# Clobbers RCX, RDX, RSI, RDI, R8, R9, R10, R11.
# ---------------------------------------------------------------------------------------------
prim_sys_mmap:
    mov   rsi, rdi
    xor   edi, edi
    mov   edx, PROT_RW
    mov   r10d, MAP_PRIVATE_ANON
    mov   r8, -1
    xor   r9d, r9d
    mov   eax, SYS_mmap
    syscall
    ret

# ---------------------------------------------------------------------------------------------
# prim_sys_fchmod: RDI = fd, RSI = mode  ->  RAX = 0 or -errno.  Clobbers RCX, R11.
# ---------------------------------------------------------------------------------------------
prim_sys_fchmod:
    mov   eax, SYS_fchmod
    syscall
    ret

# ---------------------------------------------------------------------------------------------
# prim_sys_exit: RDI = exit status. exit_group; never returns.
# ---------------------------------------------------------------------------------------------
prim_sys_exit:
    mov   eax, SYS_exit_group
    syscall
    ud2

# ---------------------------------------------------------------------------------------------
# prim_open_file: RDI = path, RSI = flags, RDX = mode  ->  RAX = fd or -errno. Like prim_sys_openat but retries -EINTR
# (opening a FIFO or a slow device can be interrupted by a signal). Clobbers RCX, RDX, RSI, RDI, R10, R11 (and R8 = scratch copies).
# ---------------------------------------------------------------------------------------------
prim_open_file:
    push  rbx
    push  r12
    push  r13
    mov   rbx, rdi
    mov   r12, rsi
    mov   r13, rdx
.Lsys_open_again:
    mov   rdi, rbx
    mov   rsi, r12
    mov   rdx, r13
    call  prim_sys_openat
    cmp   rax, -EINTR
    je    .Lsys_open_again
    pop   r13
    pop   r12
    pop   rbx
    ret

# ---------------------------------------------------------------------------------------------
# prim_read_all: RDI = fd, RSI = buf, RDX = cap  ->  RAX = bytes read (until EOF) or -errno, or -4096 when more input
# remains after `cap` bytes were stored (the caller reports ERR_BOOT_002, source region full).
# Loops over short reads, retries -EINTR. Never stores more than `cap` bytes (bounds check = the read length is
# always cap - got). After the buffer is exactly full one byte is read into a stack scratch to tell EOF from overflow.
# A read that returns 0 means EOF. Clobbers RCX, RDX, RSI, RDI, R8-R11.
# ---------------------------------------------------------------------------------------------
prim_read_all:
    push  rbx
    push  r12
    push  r13
    mov   rbx, rdi                      # fd
    mov   r12, rsi                      # buf
    mov   r13, rdx                      # cap
    xor   r8d, r8d                      # bytes stored so far
.Lsys_ra_loop:
    mov   rdx, r13
    sub   rdx, r8
    jz    .Lsys_ra_probe
    lea   rsi, [r12 + r8]
    mov   rdi, rbx
    xor   eax, eax
    syscall
    cmp   rax, -EINTR
    je    .Lsys_ra_loop
    cmp   rax, -4095
    jae   .Lsys_ra_ret
    test  rax, rax
    jz    .Lsys_ra_eof
    add   r8, rax
    jmp   .Lsys_ra_loop
.Lsys_ra_eof:
    mov   rax, r8
    jmp   .Lsys_ra_ret
.Lsys_ra_probe:
    sub   rsp, 16
.Lsys_ra_probe_again:
    mov   rdi, rbx
    mov   rsi, rsp
    mov   edx, 1
    xor   eax, eax
    syscall
    cmp   rax, -EINTR
    je    .Lsys_ra_probe_again
    add   rsp, 16
    cmp   rax, -4095
    jae   .Lsys_ra_ret                  # real read error
    test  rax, rax
    mov   rax, r8
    jz    .Lsys_ra_ret                  # EOF exactly at the limit: success
    mov   rax, -4096                    # more input remains: does not fit
.Lsys_ra_ret:
    pop   r13
    pop   r12
    pop   rbx
    ret

# ---------------------------------------------------------------------------------------------
# prim_write_all: RDI = fd, RSI = buf, RDX = n  ->  RAX = 0 or -errno. Retries -EINTR, continues after short writes.
# A write returning 0 for n > 0 is reported as -5 (EIO) so the loop cannot spin. Clobbers RCX, RDX, RSI, RDI, R11.
# ---------------------------------------------------------------------------------------------
prim_write_all:
.Lsys_wa_loop:
    test  rdx, rdx
    jz    .Lsys_wa_ok
    mov   eax, SYS_write
    syscall
    cmp   rax, -EINTR
    je    .Lsys_wa_loop
    cmp   rax, -4095
    jae   .Lsys_wa_ret
    test  rax, rax
    jz    .Lsys_wa_eio
    add   rsi, rax
    sub   rdx, rax
    jmp   .Lsys_wa_loop
.Lsys_wa_ok:
    xor   eax, eax
.Lsys_wa_ret:
    ret
.Lsys_wa_eio:
    mov   rax, -5
    ret

.ifdef SELFTEST
# ---------------------------------------------------------------------------------------------
# Selftest helpers (shared by every prim_stb_* routine; the failure counter lives in R12D of the running routine).
# STB_ZF "name": reports PASS when ZF = 1 (e.g. right after cmp/test of equal values), else FAIL; counts failures in R12D.
# Does not alter flags before the report. Clobbers RAX, RCX, RDX, RSI, RDI, R11.
# ---------------------------------------------------------------------------------------------
.macro STB_ZF name
    lea   rdi, [rip + .Lstbn\@]
    mov   esi, 0
    mov   eax, 1
    cmovz esi, eax
    call  .Lstb_note
    .pushsection .rodata
.Lstbn\@: .asciz "\name"
    .popsection
.endm
# STB_EQ reg_or_mem, imm64, "name": passes when RAX-style value equals imm (uses RDX as scratch for the immediate)
.macro STB_EQ val, imm, name
    mov   rdx, \imm
    cmp   \val, rdx
    STB_ZF "\name"
.endm
.Lstb_note:
    push  rbx
    mov   ebx, esi
    call  prim_st_report
    xor   ebx, 1
    add   r12d, ebx
    pop   rbx
    ret

# prim_stb_sys: selftest of the I/O loops over a pipe: write_all/read_all exact fit, overflow (-4096), EOF, bad fd error. Returns EAX = failures.
prim_stb_sys:
    push  rbx
    push  r12
    push  r13
    sub   rsp, 48                       # [rsp] = pipe fds, [rsp+16] = scratch buffer (24 bytes)
    xor   r12d, r12d
    # --- case 1: 10 bytes through a pipe, read with cap 16 -> 10
    mov   rdi, rsp
    xor   esi, esi
    mov   eax, 293                      # pipe2
    syscall
    test  rax, rax
    STB_ZF "sys.pipe2"
    mov   r13d, dword ptr [rsp + 4]     # write end
    mov   ebx, dword ptr [rsp]          # read end
    mov   edi, r13d
    lea   rsi, [rip + .Lstb_digits]
    mov   edx, 10
    call  prim_write_all
    test  rax, rax
    STB_ZF "sys.write_all.ok"
    mov   edi, r13d
    call  prim_sys_close
    mov   edi, ebx
    lea   rsi, [rsp + 16]
    mov   edx, 16
    call  prim_read_all
    STB_EQ rax, 10, "sys.read_all.eof_10"
    lea   rdi, [rsp + 16]
    lea   rsi, [rip + .Lstb_digits]
    mov   edx, 10
    call  prim_mem_eq
    cmp   eax, 1
    STB_ZF "sys.read_all.bytes"
    mov   edi, ebx
    call  prim_sys_close
    # --- case 2: 10 bytes, cap exactly 10 -> 10 (no overflow)
    mov   rdi, rsp
    xor   esi, esi
    mov   eax, 293
    syscall
    mov   r13d, dword ptr [rsp + 4]
    mov   ebx, dword ptr [rsp]
    mov   edi, r13d
    lea   rsi, [rip + .Lstb_digits]
    mov   edx, 10
    call  prim_write_all
    mov   edi, r13d
    call  prim_sys_close
    mov   edi, ebx
    lea   rsi, [rsp + 16]
    mov   edx, 10
    call  prim_read_all
    STB_EQ rax, 10, "sys.read_all.exact_cap"
    mov   edi, ebx
    call  prim_sys_close
    # --- case 3: 10 bytes, cap 4 -> -4096, and no byte stored beyond cap (canary at [rsp+16+4])
    mov   rdi, rsp
    xor   esi, esi
    mov   eax, 293
    syscall
    mov   r13d, dword ptr [rsp + 4]
    mov   ebx, dword ptr [rsp]
    mov   edi, r13d
    lea   rsi, [rip + .Lstb_digits]
    mov   edx, 10
    call  prim_write_all
    mov   edi, r13d
    call  prim_sys_close
    mov   byte ptr [rsp + 16 + 4], 0x5A
    mov   edi, ebx
    lea   rsi, [rsp + 16]
    mov   edx, 4
    call  prim_read_all
    STB_EQ rax, -4096, "sys.read_all.overflow"
    cmp   byte ptr [rsp + 16 + 4], 0x5A
    STB_ZF "sys.read_all.no_store_past_cap"
    mov   edi, ebx
    call  prim_sys_close
    # --- case 4: empty input -> 0 ; cap 0 + empty -> 0
    mov   rdi, rsp
    xor   esi, esi
    mov   eax, 293
    syscall
    mov   r13d, dword ptr [rsp + 4]
    mov   ebx, dword ptr [rsp]
    mov   edi, r13d
    call  prim_sys_close
    mov   edi, ebx
    lea   rsi, [rsp + 16]
    xor   edx, edx
    call  prim_read_all
    STB_EQ rax, 0, "sys.read_all.empty_cap0"
    mov   edi, ebx
    call  prim_sys_close
    # --- case 5: closed fd -> -EBADF (9) from both loops
    mov   edi, 999
    lea   rsi, [rsp + 16]
    mov   edx, 4
    call  prim_read_all
    STB_EQ rax, -9, "sys.read_all.ebadf"
    mov   edi, 999
    lea   rsi, [rsp + 16]
    mov   edx, 4
    call  prim_write_all
    STB_EQ rax, -9, "sys.write_all.ebadf"
    # --- case 6: n = 0 write is a no-op success even on a bad fd
    mov   edi, 999
    lea   rsi, [rsp + 16]
    xor   edx, edx
    call  prim_write_all
    test  rax, rax
    STB_ZF "sys.write_all.zero_len"
    mov   eax, r12d
    add   rsp, 48
    pop   r13
    pop   r12
    pop   rbx
    ret
.section .rodata
.Lstb_digits: .ascii "0123456789"
.text
.endif
